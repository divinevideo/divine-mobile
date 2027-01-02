// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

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
  String get homeNewCreator => 'Neu dabei';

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
    return 'Zu $account wechseln, um diese Nachricht zu öffnen?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Direktnachrichten';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Zeige eine Benachrichtigung ohne Absendernamen oder Nachrichtentext.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Diese Nachricht ist nicht verfügbar.';

  @override
  String get devOptionsClipRecovery => 'Clip-Wiederherstellung';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Findet Aufnahmen unter einem anderen Konto und Videodateien, auf die kein Eintrag mehr verweist.';

  @override
  String get devOptionsClipRecoveryScan => 'Scannen';

  @override
  String get devOptionsClipRecoveryFailure =>
      'Clip-Wiederherstellung fehlgeschlagen';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips Clips',
      one: '$clips Clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts Entwürfe',
      one: '$drafts Entwurf',
    );
    return 'Jetzt sichtbar: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'Unter anderen Konten verborgen';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips Clips',
      one: '$clips Clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts Entwürfe',
      one: '$drafts Entwurf',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Zu diesem Konto verschieben';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Nicht referenzierte Dateien: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'In Bibliothek wiederherstellen';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nichts wiederherzustellen';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips wiederhergestellt',
      one: '$count Clip wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied =>
      'Wiederherstellungsbericht kopiert';

  @override
  String get devOptionsStorageFootprint => 'Speicherverbrauch';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Jedes Verzeichnis, in das die App schreibt. Cache leeren gibt nur einen Teil davon frei.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Messen';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Gesamt: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Speicherbericht kopiert';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Speicher konnte nicht gemessen werden';

  @override
  String get feedTuningMoreLabel => 'Mehr davon';

  @override
  String get feedTuningLessLabel => 'Weniger davon';

  @override
  String get feedTuningUndo => 'Rückgängig';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Referenziertes Video öffnen';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsSecureAccount => 'Konto absichern';

  @override
  String get settingsSessionExpired => 'Sitzung abgelaufen';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Melde dich erneut an, um wieder vollen Zugriff zu haben';

  @override
  String get settingsAccountRestoreFailed =>
      'Konto konnte nicht wiederhergestellt werden';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Wir konnten dieses Konto auf diesem Gerät nicht entsperren. Dich dort neu anzumelden heißt, dich aus dem Konto abzumelden, in dem du gerade bist.';

  @override
  String get settingsCreatorAnalytics => 'Creator-Analytics';

  @override
  String get settingsSupportCenter => 'Support-Center';

  @override
  String get settingsNotifications => 'Benachrichtigungen';

  @override
  String get settingsBlueskyPublishing => 'Bluesky-Veröffentlichung';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Crossposting zu Bluesky verwalten';

  @override
  String get settingsNostrSettings => 'Nostr-Einstellungen';

  @override
  String get settingsIntegratedApps => 'Integrierte Apps';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Genehmigte Drittanbieter-Apps, die in Divine laufen';

  @override
  String get settingsExperimentalFeatures => 'Experimentelle Funktionen';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Spielereien, die noch holpern können—probier sie aus, wenn du neugierig bist.';

  @override
  String get settingsLegal => 'Rechtliches';

  @override
  String get settingsIntegrationPermissions => 'Integrations-Berechtigungen';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Gemerkte Integrations-Freigaben prüfen und widerrufen';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionEmpty => 'Version';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Entwicklermodus ist bereits aktiv';

  @override
  String get settingsDeveloperModeEnabled => 'Entwicklermodus aktiviert!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Noch $count Tippen, um den Entwicklermodus zu aktivieren';
  }

  @override
  String get settingsShareDivine => 'Teile Divine mit deinen Freunden';

  @override
  String get settingsSwitchAccount => 'Konto wechseln';

  @override
  String get settingsAddAnotherAccount => 'Weiteres Konto hinzufügen';

  @override
  String get settingsAccountSwitchFailed =>
      'Konten konnten nicht gewechselt werden. Bitte versuch es erneut.';

  @override
  String get settingsUnsavedDraftsTitle => 'Ungespeicherte Entwürfe';

  @override
  String get settingsUploadInProgressTitle => 'Upload läuft';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Videos',
      one: 'Video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'deine Videos bleiben als Entwürfe',
      one: 'dein Video bleibt als Entwurf',
    );
    return 'Du lädst gerade noch $count $_temp0 hoch. Beim Kontowechsel wird der Upload gestoppt — $_temp1 in diesem Konto.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entwürfe',
      one: 'Entwurf',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entwürfe',
      one: 'Entwurf',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sie',
      one: 'ihn',
    );
    return 'Du hast $count ungespeicherte $_temp0. Beim Kontowechsel bleiben deine $_temp1 erhalten, aber du solltest $_temp2 vorher vielleicht veröffentlichen oder durchgehen.';
  }

  @override
  String get settingsCancel => 'Abbrechen';

  @override
  String get settingsSwitchAnyway => 'Trotzdem wechseln';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Die Sitzung dieses Kontos ist abgelaufen. Dich dort neu anzumelden heißt, dich aus dem Konto abzumelden, in dem du gerade bist.';

  @override
  String get settingsAppVersionLabel => 'App-Version';

  @override
  String get settingsAppLanguage => 'App-Sprache';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (Gerätestandard)';
  }

  @override
  String get settingsAppLanguageTitle => 'App-Sprache';

  @override
  String get settingsAppLanguageDescription =>
      'Wähle die Sprache für die App-Oberfläche';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Gerätesprache verwenden';

  @override
  String get settingsGeneralTitle => 'Allgemeine Einstellungen';

  @override
  String get settingsContentSafetyTitle => 'Inhalte & Sicherheit';

  @override
  String get settingsPrivacySubtitle => 'Wähle, welche Nutzungsdaten du teilst';

  @override
  String get privacySettingsAnalyticsSection => 'Analytics';

  @override
  String get privacySettingsShareUsage => 'Nutzungsdaten teilen';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Hilft uns zu sehen, was wirklich genutzt wird. Schaltest du es aus, werden wartende Daten auf diesem Gerät gelöscht. Absturzberichte werden weiter gesendet, damit wir Fehler beheben können.';

  @override
  String get privacySettingsSaveFailed =>
      'Wir konnten das nicht speichern. Nutzungsdaten bleiben vorerst aus.';

  @override
  String get privacySettingsMessagesSection => 'Nachrichten';

  @override
  String get privacySettingsTypingIndicators => 'Tippanzeigen';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Sieh, wenn dir jemand gerade schreibt. Sobald ein Update es Divine erlaubt, das zu teilen, sehen andere auch, wenn du tippst.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Wir konnten das nicht speichern. Die Tippanzeigen bleiben, wie sie waren.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrationen';

  @override
  String get generalSettingsSectionViewing => 'Ansehen';

  @override
  String get generalSettingsSectionCreating => 'Erstellen';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Erscheinungsbild';

  @override
  String get appearanceSettingsSubtitle =>
      'Wähle, wie Divine auf diesem Gerät aussieht';

  @override
  String get appearanceSettingsSystem => 'Systemstandard';

  @override
  String get appearanceSettingsLight => 'Hell';

  @override
  String get appearanceSettingsDark => 'Dunkel';

  @override
  String get appearanceSettingsTextSize => 'Textgröße';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Folgt der Textgröße deines Geräts';

  @override
  String get appearanceSettingsTextSizeSmall => 'Klein';

  @override
  String get appearanceSettingsTextSizeMedium => 'Mittel';

  @override
  String get appearanceSettingsTextSizeLarge => 'Groß';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Sehr groß';

  @override
  String get generalSettingsClosedCaptions => 'Untertitel';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Untertitel anzeigen, wenn Videos welche haben';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Nur quadratische Videos';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Halt deinen Feed im klassischen Quadratformat';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Loops',
      one: 'Loop',
    );
    return '$compactCount $_temp0 insgesamt';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount insgesamt';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Gesamte Loops anzeigen';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Die Loop-Anzahl über alle Videos der Person, die sie erstellt hat';

  @override
  String get generalSettingsShowVideoLoops => 'Video-Loops anzeigen';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Wie oft das Video, das du gerade ansiehst, in einer Schleife gelaufen ist';

  @override
  String get generalSettingsShowPublishedDate =>
      'Veröffentlichungsdatum anzeigen';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Wann das Video, das du gerade ansiehst, veröffentlicht wurde';

  @override
  String get contentPreferencesTitle => 'Inhaltseinstellungen';

  @override
  String get contentPreferencesContentFilters => 'Inhaltsfilter';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Inhaltswarnungs-Filter verwalten';

  @override
  String get contentPreferencesContentLanguage => 'Inhaltssprache';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (Gerätestandard)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tagge deine Videos mit einer Sprache, damit Zuschauer filtern können.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Gerätesprache verwenden (Standard)';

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
      'Mein Audio zur Wiederverwendung freigeben';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Wenn aktiviert, können andere Audio aus deinen Videos verwenden';

  @override
  String get contentPreferencesMusicMode => 'Musikmodus';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Schaltet die Rauschunterdrückung ab, die Instrumente plattmacht. Besser für Musik, rauer für Stimmen.';

  @override
  String get contentPreferencesAccountLabels => 'Konto-Labels';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Kennzeichne deine Inhalte selbst';

  @override
  String get contentPreferencesAccountContentLabels => 'Konto-Inhalts-Labels';

  @override
  String get contentPreferencesClearAll => 'Alles löschen';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Wähle alles aus, was auf dein Konto zutrifft';

  @override
  String get contentPreferencesDoneNoLabels => 'Fertig (keine Labels)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Fertig ($count ausgewählt)';
  }

  @override
  String get contentFiltersAdultContent => 'Inhalte für Erwachsene';

  @override
  String get contentFiltersViolenceGore => 'GEWALT & BLUT';

  @override
  String get contentFiltersSubstances => 'Substanzen';

  @override
  String get contentFiltersOther => 'Sonstiges';

  @override
  String get contentFiltersShow => 'Anzeigen';

  @override
  String get contentFiltersWarn => 'Warnen';

  @override
  String get contentFiltersFilterOut => 'Ausblenden';

  @override
  String get contentFiltersShowDescription => 'Läuft wie gewohnt';

  @override
  String get contentFiltersWarnDescription => 'Fragt dich vorher';

  @override
  String get contentFiltersFilterOutDescription => 'Taucht nie auf';

  @override
  String get contentFiltersAgeGateTitle =>
      'Bestätige, dass du mindestens 18 bist';

  @override
  String get contentFiltersAgeGateBody =>
      'Das schaltet die Filter mit Schloss frei.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage öffnen';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Dieses Konto ist nicht verfügbar';

  @override
  String get profileInvalidId => 'Ungültige Profil-ID';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName auf Divine';
  }

  @override
  String get profileShareFailed =>
      'Profil konnte nicht geteilt werden. Bitte versuch es nochmal.';

  @override
  String get profileShowLessForYou => 'Weniger von diesem Konto in „Für dich“';

  @override
  String get profileRestoreForYou =>
      'Dieses Konto in „Für dich“ wieder wie bisher anzeigen';

  @override
  String get profileCopyPublicKey => 'Public Key (npub) kopieren';

  @override
  String get profileGetEmbedCode => 'Embed-Code holen';

  @override
  String get profilePublicKeyCopied =>
      'Public Key in die Zwischenablage kopiert';

  @override
  String get profileEmbedCodeCopied =>
      'Embed-Code in die Zwischenablage kopiert';

  @override
  String get profileMoreTooltip => 'Mehr';

  @override
  String get profileMoreSemanticLabel => 'Weitere Optionen';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Avatar schließen';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Avatar-Vorschau schließen';

  @override
  String get profileFollowingLabel => 'Gefolgt';

  @override
  String get profileFollowLabel => 'Folgen';

  @override
  String get profileBlockedLabel => 'Blockiert';

  @override
  String get profileFollowersLabel => 'Follower';

  @override
  String get profileFollowingStatLabel => 'Folgt';

  @override
  String get profileVideosLabel => 'Videos';

  @override
  String get profileCollabsLabel => 'Collabs';

  @override
  String get profileLikedLabel => 'Gefällt mir';

  @override
  String get profileRepostsLabel => 'Reposts';

  @override
  String get profileListsLabel => 'Listen';

  @override
  String get profileCommentsLabel => 'Kommentare';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitwirkenden-Einladungen müssen noch gesendet werden',
      one: '1 Mitwirkenden-Einladung muss noch gesendet werden',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Wir haben die Einladung in der Warteschlange gelassen. Hier erneut versuchen.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Für „$title“. Hier erneut versuchen.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Erneut versuchen';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Wird wiederholt';

  @override
  String get profileSaveFailedTitle =>
      'Deine Profiländerungen wurden nicht gesendet';

  @override
  String get profileSaveFailedDetail =>
      'Wir haben sie behalten. Versuch es erneut, um sie jetzt zu senden.';

  @override
  String get profileSaveRetryAction => 'Erneut versuchen';

  @override
  String get profileSaveRetryingAction => 'Wird wiederholt';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays haben nicht geantwortet. Deshalb können wir nicht prüfen, ob es neuere Änderungen an deinem Profil gibt. Versuch es nochmal oder entferne diese Relays.',
      one:
          '$relays hat nicht geantwortet. Deshalb können wir nicht prüfen, ob es neuere Änderungen an deinem Profil gibt. Versuch es nochmal oder entferne das Relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Das Relay von Divine hat nicht geantwortet. Deshalb können wir nicht prüfen, ob es neuere Änderungen an deinem Profil gibt. Versuch es gleich nochmal.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Das erneute Senden der Mitwirkenden-Einladung ist gerade nicht möglich.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitwirkenden-Einladungen müssen noch gesendet werden.',
      one: '1 Mitwirkenden-Einladung muss noch gesendet werden.',
      zero: 'Mitwirkenden-Einladungen gesendet.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitwirkende können keine Einladungen empfangen.',
      one: '1 Mitwirkender kann keine Einladungen empfangen.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count Nutzer';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '$displayName blockieren?';
  }

  @override
  String get profileBlockExplanation => 'Wenn du einen Nutzer blockierst:';

  @override
  String get profileBlockBulletHidePosts =>
      'Seine Beiträge tauchen nicht mehr in deinen Feeds auf.';

  @override
  String get profileBlockBulletCantView =>
      'Er kann dein Profil nicht mehr ansehen, dir folgen oder deine Beiträge sehen.';

  @override
  String get profileBlockBulletNoNotify =>
      'Er wird nicht über die Änderung informiert.';

  @override
  String get profileBlockBulletYouCanView =>
      'Du kannst sein Profil weiterhin ansehen.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '$displayName blockieren';
  }

  @override
  String get profileCancelButton => 'Abbrechen';

  @override
  String get profileLearnMore => 'Mehr erfahren';

  @override
  String profileUnblockTitle(String displayName) {
    return '$displayName entsperren?';
  }

  @override
  String get profileUnblockExplanation => 'Wenn du diesen Nutzer entsperrst:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Seine Beiträge erscheinen wieder in deinen Feeds.';

  @override
  String get profileUnblockBulletCanView =>
      'Er kann dein Profil sehen, dir folgen und deine Beiträge ansehen.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Er wird nicht über die Änderung informiert.';

  @override
  String get profileLearnMoreAt => 'Mehr erfahren auf ';

  @override
  String get profileUnblockButton => 'Entsperren';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayName entfolgen';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '$displayName blockieren';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '$displayName entsperren';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayName melden';
  }

  @override
  String get profileCardAwardBadge => 'Ein Badge vergeben';

  @override
  String get profileCardUnwatched => 'Videos, die du noch nicht gesehen hast';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayName ein Badge vergeben';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayName zu einer Liste hinzufügen';
  }

  @override
  String get profileNoCollabsTitle => 'Noch keine Collabs';

  @override
  String get profileCollabsOwnEmpty =>
      'Videos, bei denen du mitmachst, erscheinen hier';

  @override
  String get profileCollabsOtherEmpty =>
      'Videos, bei denen er mitmacht, erscheinen hier';

  @override
  String get profileErrorLoadingCollabs =>
      'Fehler beim Laden der Collab-Videos';

  @override
  String get profileNoSavedVideosTitle => 'Noch nichts gespeichert';

  @override
  String get profileSavedOwnEmpty =>
      'Setz im Teilen-Menü ein Lesezeichen für Videos und sie tauchen hier auf.';

  @override
  String get profileErrorLoadingSaved =>
      'Fehler beim Laden gespeicherter Videos';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Deine privaten Lesezeichen lassen sich nicht entsperren, deshalb fehlen vielleicht ein paar. Zieh nach unten, um es noch mal zu versuchen.';

  @override
  String get profileNoCommentsOwnTitle => 'Noch keine Kommentare';

  @override
  String get profileNoCommentsOtherTitle => 'Keine Kommentare';

  @override
  String get profileCommentsOwnEmpty =>
      'Deine Kommentare und Antworten erscheinen hier';

  @override
  String get profileCommentsOtherEmpty =>
      'Seine Kommentare und Antworten erscheinen hier';

  @override
  String get profileErrorLoadingComments => 'Fehler beim Laden der Kommentare';

  @override
  String get profileVideoRepliesSection => 'Video-Antworten';

  @override
  String get profileCommentsSection => 'Kommentare';

  @override
  String get profileEditLabel => 'Bearbeiten';

  @override
  String get profileLibraryLabel => 'Bibliothek';

  @override
  String get profileNoLikedVideosTitle => 'Noch keine gelikten Videos';

  @override
  String get profileLikedOwnEmpty => 'Videos, die du likest, erscheinen hier';

  @override
  String get profileLikedOtherEmpty => 'Videos, die er likest, erscheinen hier';

  @override
  String get profileErrorLoadingLiked =>
      'Fehler beim Laden der gelikten Videos';

  @override
  String get profileNoRepostsTitle => 'Noch keine Reposts';

  @override
  String get profileRepostsOwnEmpty =>
      'Videos, die du repostest, erscheinen hier';

  @override
  String get profileRepostsOtherEmpty =>
      'Videos, die er repostest, erscheinen hier';

  @override
  String get profileErrorLoadingReposts => 'Fehler beim Laden der Reposts';

  @override
  String get profileNoVideosTitle => 'Noch keine Videos';

  @override
  String get profileVideoSearchLabel => 'Videos suchen';

  @override
  String get profileVideoSearchOwnTitle => 'Deine Videos durchsuchen';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Videos von $name durchsuchen';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Finde jedes Video über Titel, Beschreibung oder Hashtags.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Teile dein erstes Video, um es hier zu sehen';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Dieser Nutzer hat noch keine Videos geteilt';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Video-Vorschaubild $number';
  }

  @override
  String get profileVideoPinnedValue => 'Angepinnt';

  @override
  String get profilePinSuccess => 'Oben in deinem Profil angepinnt.';

  @override
  String get profileUnpinSuccess =>
      'Losgelöst. Wieder an seinem gewohnten Platz.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Du kannst bis zu $count Videos anpinnen. Löse eins, um Platz zu machen.',
      one: 'Du kannst $count Video anpinnen. Löse es, um Platz zu machen.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Netzwerk nicht erreichbar. Überprüfe deine Verbindung und versuch es nochmal.';

  @override
  String get profilePinFailed =>
      'Das Video konnte nicht angepinnt werden. Versuch es nochmal.';

  @override
  String get profileUnpinFailed =>
      'Das Video konnte nicht losgelöst werden. Versuch es nochmal.';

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
  String get profileShowMore => 'Mehr anzeigen';

  @override
  String get profileShowLess => 'Weniger anzeigen';

  @override
  String get dmMessageDisplayLimitReached =>
      'Der Rest dieser Nachricht wird nicht angezeigt.';

  @override
  String get profileCompleteYourProfile => 'Profil vervollständigen';

  @override
  String get profileCompleteSubtitle =>
      'Füge Name, Bio und Bild hinzu, um loszulegen';

  @override
  String get profilePleaseTryAgain => 'Bitte versuch es nochmal';

  @override
  String get profileSecureYourAccount => 'Konto absichern';

  @override
  String get profileSecureSubtitle =>
      'Füge E-Mail & Passwort hinzu, um dein Konto auf jedem Gerät wiederherzustellen';

  @override
  String get profileRetryButton => 'Erneut versuchen';

  @override
  String get profileSessionExpired => 'Sitzung abgelaufen';

  @override
  String get profileSignInToRestore =>
      'Melde dich erneut an, um wieder vollen Zugriff zu haben';

  @override
  String get profileSignInButton => 'Anmelden';

  @override
  String get profileMaybeLaterLabel => 'Vielleicht später';

  @override
  String get profileSecurePrimaryButton => 'E-Mail & Passwort hinzufügen';

  @override
  String get profileCompletePrimaryButton => 'Profil aktualisieren';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Likes';

  @override
  String get profileMyLibraryLabel => 'Meine Bibliothek';

  @override
  String get profileMessageLabel => 'Nachricht';

  @override
  String get profileShareLabel => 'Profil teilen';

  @override
  String get profileDeletedAccountName => 'Gelöschtes Konto';

  @override
  String get inboxActionReportVanishedAccount => 'Dieses Konto melden';

  @override
  String get inboxActionBlockVanishedAccount => 'Dieses Konto blockieren';

  @override
  String get inboxActionUnblockVanishedAccount => 'Dieses Konto entblocken';

  @override
  String get inboxBlockedVanishedAccount => 'Dieses Konto wurde blockiert';

  @override
  String get inboxUnblockedVanishedAccount => 'Dieses Konto wurde entblockt';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Dadurch wird die Unterhaltung aus deinem Posteingang entfernt. Wenn dir diese Person wieder schreibt, beginnt eine neue Unterhaltung.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Dieses Konto wurde gelöscht';

  @override
  String get profileUserFallback => 'Nutzer';

  @override
  String get profileLinkCopied => 'Profil-Link kopiert';

  @override
  String get profileSetupEditProfileTitle => 'Profil bearbeiten';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Richte dein Profil ein, bevor du eine NIP-05-Adresse hinzufügst.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Profil erstellen';

  @override
  String get profileSetupBackLabel => 'Zurück';

  @override
  String get profileSetupAboutNostr => 'Über Nostr';

  @override
  String get profileSetupProfilePublished =>
      'Profil erfolgreich veröffentlicht!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Änderungen speichern?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Speichere deine Änderungen, bevor du gehst – oder verwirf sie und mach weiter.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Änderungen speichern';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Änderungen verwerfen';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Weiter bearbeiten';

  @override
  String get profileSetupCreateNewProfile => 'Neues Profil erstellen?';

  @override
  String get profileSetupNoExistingProfile =>
      'Wir haben kein bestehendes Profil auf deinen Relays gefunden. Beim Veröffentlichen wird ein neues Profil erstellt. Weitermachen?';

  @override
  String get profileSetupPublishButton => 'Veröffentlichen';

  @override
  String get profileSetupUsernameTaken =>
      'Der Benutzername wurde gerade vergeben. Bitte wähl einen anderen.';

  @override
  String get profileSetupClaimFailed =>
      'Benutzername konnte nicht reserviert werden. Bitte versuch es nochmal.';

  @override
  String get profileSetupPublishFailed =>
      'Profil konnte nicht veröffentlicht werden. Bitte versuch es nochmal.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Netzwerk nicht erreichbar. Überprüfe deine Verbindung und versuch es nochmal.';

  @override
  String get profileSetupDisplayNameLabel => 'Anzeigename';

  @override
  String get profileSetupDisplayNameRequired =>
      'Bitte gib einen Anzeigenamen ein';

  @override
  String get profileSetupBioLabel => 'Bio (optional)';

  @override
  String get profileSetupWebsiteLabel => 'Website (optional)';

  @override
  String get profileSetupPublicKeyLabel => 'Öffentlicher Schlüssel (npub)';

  @override
  String get profileSetupUsernameLabel => 'Benutzername (optional)';

  @override
  String get profileSetupUsernameHelper =>
      'Bleib bei a-z, Zahlen und Bindestrichen: Daraus wird deine Webadresse, deinname.divine.video. Leerzeichen und Symbole gehen im Feld „Anzeigename“.';

  @override
  String get profileSetupSaveButton => 'Speichern';

  @override
  String get profileSetupSavingButton => 'Wird gespeichert...';

  @override
  String get profileSetupImageUrlTitle => 'Bild-URL hinzufügen';

  @override
  String get profileSetupImageSelectionFailed =>
      'Bildauswahl fehlgeschlagen. Bitte füg stattdessen eine Bild-URL unten ein.';

  @override
  String get profileSetupImagesTypeGroup => 'Bilder';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Der Kamerazugriff ist aus. Schalte ihn in den Einstellungen ein, um ein Foto zu machen.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Der Kamerazugriff ist auf diesem Gerät nicht erlaubt.';

  @override
  String get cameraPickErrorBusy =>
      'Die Auswahl ist schon offen. Schließ sie und versuch es nochmal.';

  @override
  String get cameraPickErrorGeneric =>
      'Die Kamera konnte nicht geöffnet werden. Versuch es nochmal.';

  @override
  String get profileSetupGotItButton => 'Verstanden';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Bild konnte nicht hochgeladen werden. Bitte versuche es später noch einmal.';

  @override
  String get profileSetupUploadNetworkError =>
      'Netzwerkfehler: Bitte prüf deine Internetverbindung und versuch es nochmal.';

  @override
  String get profileSetupUploadAuthError =>
      'Authentifizierungsfehler: Bitte melde dich ab und wieder an.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Datei zu groß: Bitte wähl ein kleineres Bild (max. 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Bild konnte nicht hochgeladen werden. Unsere Server sind vorübergehend nicht verfügbar. Bitte versuche es gleich noch einmal.';

  @override
  String get profileSetupBannerClearButton => 'Banner entfernen';

  @override
  String get profileSetupBannerChangeColor => 'Bannerfarbe';

  @override
  String get profileSetupChangeBannerTitle => 'Banner ändern';

  @override
  String get profileSetupBannerColorPickerTitle => 'Bannerfarbe ändern';

  @override
  String get profileSetupBannerColorCustom => 'Benutzerdefiniert';

  @override
  String get profileSetupBannerColorNone => 'Keine Farbe';

  @override
  String get profileSetupBannerColorLime => 'Limette';

  @override
  String get profileSetupBannerColorYellow => 'Gelb';

  @override
  String get profileSetupBannerColorViolet => 'Violett';

  @override
  String get profileSetupBannerColorPink => 'Pink';

  @override
  String get profileSetupBannerColorOrange => 'Orange';

  @override
  String get profileSetupBannerColorPurple => 'Lila';

  @override
  String get profileSetupAvatarClearButton => 'Foto entfernen';

  @override
  String get profileSetupImageTakePhoto => 'Foto aufnehmen';

  @override
  String get profileSetupImageUploadFromCameraRoll =>
      'Aus der Galerie hochladen';

  @override
  String get profileSetupImagePasteLink => 'Bildlink einfügen';

  @override
  String get profileSetupEditAvatarLabel => 'Profilbild bearbeiten';

  @override
  String get profileSetupEditBannerLabel => 'Banner bearbeiten';

  @override
  String get profileSetupUsernameChecking => 'Verfügbarkeit wird geprüft...';

  @override
  String get profileSetupUsernameAvailable => 'Benutzername verfügbar!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Benutzername bereits vergeben';

  @override
  String get profileSetupUsernameReserved => 'Benutzername ist reserviert';

  @override
  String get profileSetupContactSupport => 'Support kontaktieren';

  @override
  String get profileSetupCheckAgain => 'Erneut prüfen';

  @override
  String get profileSetupUsernameBurned =>
      'Dieser Benutzername ist nicht mehr verfügbar';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Nur a-z, Zahlen und Bindestriche sind erlaubt';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Der Benutzername darf nicht mit einem Bindestrich beginnen oder enden';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Benutzername muss 3-63 Zeichen lang sein';

  @override
  String get profileSetupUsernameNetworkError =>
      'Verfügbarkeit konnte nicht geprüft werden. Bitte versuch es nochmal.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Ungültiges Benutzernamen-Format';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Verfügbarkeit konnte nicht geprüft werden';

  @override
  String get profileSetupUsernameReservedTitle => 'Benutzername reserviert';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Der Name $username ist reserviert. Sag uns, warum er dir gehören sollte.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'z.B. Es ist mein Markenname, Künstlername usw.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Schon den Support kontaktiert? Tippe auf \"Erneut prüfen\", um zu sehen, ob er dir freigegeben wurde.';

  @override
  String get profileSetupSupportRequestSent =>
      'Support-Anfrage gesendet! Wir melden uns bald bei dir.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'E-Mail konnte nicht geöffnet werden. Sende an: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Anfrage senden';

  @override
  String get profileSetupUseOwnNip05 => 'Eigene NIP-05-Adresse verwenden';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Ein Name wie du@deinedomain.de, der auf dein Nostr-Konto verweist. Keine eigene Domain? Überspring das einfach: Dein divine.video-Benutzername macht das schon.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05-Adresse';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Ungültiges NIP-05-Format (z. B. name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Nutz das Nutzernamen-Feld oben für divine.video';

  @override
  String get nostrSettingsNip05Address => 'NIP-05-Adresse';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Nutze deinen divine.video-Nutzernamen oder verweise deinen Handle auf eine NIP-05-Adresse auf einer Domain, die dir gehört.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05 speichern';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 gespeichert';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 konnte nicht gespeichert werden. Bitte versuch es erneut.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Eigene NIP-05 verwenden?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 verknüpft einen Namen wie du@deinedomain.de mit deiner Nostr-Identität. Du musst die Domain kontrollieren und eine Verifizierungsdatei am richtigen Pfad hinterlegen. Stimmt etwas nicht, finden dich Leute nicht mehr und dein verifizierter Handle verschwindet. Mach nur weiter, wenn du das eingerichtet hast.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Weiter';

  @override
  String get profileSetupNip05ConfirmCancel => 'Abbrechen';

  @override
  String get profileSetupProfilePicturePreview => 'Profilbild-Vorschau';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine basiert auf Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' einem zensurresistenten offenen Protokoll, das es Menschen ermöglicht, online zu kommunizieren, ohne von einem einzelnen Unternehmen oder einer Plattform abhängig zu sein. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Wenn du dich bei Divine anmeldest, bekommst du eine neue Nostr-Identität.';

  @override
  String get nostrInfoOwnership =>
      'Mit Nostr gehören dir deine Inhalte, deine Identität und dein soziales Netzwerk, die du in vielen Apps nutzen kannst. Das Ergebnis: mehr Auswahl, weniger Lock-in und ein gesünderes, widerstandsfähigeres soziales Internet.';

  @override
  String get nostrInfoLingo => 'Nostr-Vokabular:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Deine öffentliche Nostr-Adresse. Du kannst sie bedenkenlos teilen—damit finden dich andere, folgen dir oder schreiben dir in Nostr-Apps.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Dein privater Schlüssel und Eigentumsnachweis. Er gibt vollen Zugriff auf deine Nostr-Identität, also ';

  @override
  String get nostrInfoNsecWarning => 'halt ihn immer geheim!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr-Benutzername (NIP-05-Adresse):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Ein lesbarer Name (wie @name.divine.video), der auf deinen npub verweist. Er macht deine Nostr-Identität leichter erkennbar und verifizierbar, ähnlich wie eine E-Mail-Adresse.';

  @override
  String get nostrInfoLearnMoreAt => 'Mehr erfahren auf ';

  @override
  String get nostrInfoGotIt => 'Verstanden!';

  @override
  String get videoGridRefreshLabel => 'Suche nach weiteren Videos';

  @override
  String get videoGridOptionsTitle => 'Video-Optionen';

  @override
  String get videoGridEditVideo => 'Video bearbeiten';

  @override
  String get videoGridPinVideo => 'Video anpinnen';

  @override
  String get videoGridUnpinVideo => 'Video loslösen';

  @override
  String get videoGridDeleteVideo => 'Video löschen';

  @override
  String get videoGridDeletingContent => 'Inhalt wird gelöscht...';

  @override
  String get exploreTabFeatured => 'Empfohlen';

  @override
  String get exploreTabClassics => 'Klassiker';

  @override
  String get exploreTabLatest => 'Aktuell';

  @override
  String get exploreTabNew => 'Neu';

  @override
  String get exploreTabNewDiviners => 'Neue Diviners';

  @override
  String get exploreTabPopular => 'Beliebt';

  @override
  String get exploreTabCategories => 'Kategorien';

  @override
  String get exploreTabForYou => 'Für dich';

  @override
  String get exploreTabLists => 'Listen';

  @override
  String get exploreTabIntegratedApps => 'Integrierte Apps';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Gesponsert von $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, gesponsert';
  }

  @override
  String get featuredTabEmpty =>
      'Hier ist noch nichts. Schau bald wieder rein.';

  @override
  String get featuredTabLoadFailed =>
      'Diese Sammlung konnte nicht geladen werden.';

  @override
  String get featuredTabRetry => 'Erneut versuchen';

  @override
  String get exploreNoVideosAvailable => 'Keine Videos verfügbar';

  @override
  String get exploreErrorLoadingLists =>
      'Fehler beim Laden der Listen. Bitte versuch es nochmal.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Videos',
      one: '1 neues Video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Video abspielen';

  @override
  String get videoPlayerMute => 'Video stummschalten';

  @override
  String get videoPlayerUnmute => 'Video-Ton einschalten';

  @override
  String get videoPlayerTapHint =>
      'Tippe zum Abspielen oder Pausieren. Doppelt tippen zum Liken.';

  @override
  String get videoSettingsMenuOpen => 'Wiedergabeeinstellungen öffnen';

  @override
  String get videoSettingsMenuClose => 'Wiedergabeeinstellungen schließen';

  @override
  String get videoSettingsCaptionsEnable => 'Untertitel aktivieren';

  @override
  String get videoSettingsCaptionsDisable => 'Untertitel deaktivieren';

  @override
  String get videoSettingsAutoAdvanceOn => 'Automatisches Weiterblättern an';

  @override
  String get videoSettingsAutoAdvanceOff => 'Automatisches Weiterblättern aus';

  @override
  String get videoSettingsCaptionsOn => 'Untertitel an';

  @override
  String get videoSettingsCaptionsOff => 'Untertitel aus';

  @override
  String get videoSettingsReactionsOn => 'Reaktionen an';

  @override
  String get videoSettingsReactionsOff => 'Reaktionen aus';

  @override
  String get videoSettingsReactionsEnable => 'Reaktionen anzeigen';

  @override
  String get videoSettingsReactionsDisable => 'Reaktionen ausblenden';

  @override
  String get feedReactionDismiss => 'Reaktion ausblenden';

  @override
  String get feedReactionOpenComment => 'In Kommentaren öffnen';

  @override
  String get contentWarningLabel => 'Inhaltswarnung';

  @override
  String get contentWarningNudity => 'Nacktheit';

  @override
  String get contentWarningSexualContent => 'Sexuelle Inhalte';

  @override
  String get contentWarningPornography => 'Pornografie';

  @override
  String get contentWarningGraphicMedia => 'Explizite Inhalte';

  @override
  String get contentWarningViolence => 'Gewalt';

  @override
  String get contentWarningSelfHarm => 'Selbstverletzung';

  @override
  String get contentWarningDrugUse => 'Drogenkonsum';

  @override
  String get contentWarningAlcohol => 'Alkohol';

  @override
  String get contentWarningTobacco => 'Tabak';

  @override
  String get contentWarningGambling => 'Glücksspiel';

  @override
  String get contentWarningProfanity => 'Vulgäre Sprache';

  @override
  String get contentWarningFlashingLights => 'Blinkende Lichter';

  @override
  String get contentWarningAiGenerated => 'KI-generiert';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Sensible Inhalte';

  @override
  String get contentWarningDescNudity => 'Enthält Nacktheit oder Teilnacktheit';

  @override
  String get contentWarningDescSexual => 'Enthält sexuelle Inhalte';

  @override
  String get contentWarningDescPorn =>
      'Enthält explizite pornografische Inhalte';

  @override
  String get contentWarningDescGraphicMedia =>
      'Enthält explizite oder verstörende Bilder';

  @override
  String get contentWarningDescViolence => 'Enthält gewalttätige Inhalte';

  @override
  String get contentWarningDescSelfHarm =>
      'Enthält Hinweise auf Selbstverletzung';

  @override
  String get contentWarningDescDrugs => 'Enthält drogenbezogene Inhalte';

  @override
  String get contentWarningDescAlcohol => 'Enthält alkoholbezogene Inhalte';

  @override
  String get contentWarningDescTobacco => 'Enthält tabakbezogene Inhalte';

  @override
  String get contentWarningDescGambling =>
      'Enthält glücksspielbezogene Inhalte';

  @override
  String get contentWarningDescProfanity => 'Enthält vulgäre Sprache';

  @override
  String get contentWarningDescFlashingLights =>
      'Enthält blinkende Lichter (Warnung bei Photosensibilität)';

  @override
  String get contentWarningDescAiGenerated =>
      'Dieser Inhalt wurde von KI generiert';

  @override
  String get contentWarningDescSpoiler => 'Enthält Spoiler';

  @override
  String get contentWarningDescContentWarning =>
      'Creator hat dies als sensibel markiert';

  @override
  String get contentWarningDescDefault =>
      'Creator hat diesen Inhalt gekennzeichnet';

  @override
  String get contentWarningDetailsTitle => 'Inhaltswarnungen';

  @override
  String get contentWarningDetailsSubtitle =>
      'Der Creator hat diese Labels gesetzt:';

  @override
  String get contentWarningManageFilters => 'Inhaltsfilter verwalten';

  @override
  String get contentWarningViewAnyway => 'Trotzdem ansehen';

  @override
  String get contentWarningReportContentTooltip => 'Inhalt melden';

  @override
  String get contentWarningBlockUserTooltip => 'Nutzer blockieren';

  @override
  String get contentWarningBlockedTitle => 'Inhalt blockiert';

  @override
  String get contentWarningBlockedPolicy =>
      'Dieser Inhalt wurde wegen Richtlinienverstößen blockiert.';

  @override
  String get contentWarningNoticeTitle => 'Hinweis zum Inhalt';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Potenziell schädlicher Inhalt';

  @override
  String get contentWarningView => 'Anzeigen';

  @override
  String get contentWarningReportAction => 'Melden';

  @override
  String get contentWarningHideAllLikeThis =>
      'Alle Inhalte wie diesen ausblenden';

  @override
  String get contentWarningNoFilterYet =>
      'Noch kein gespeicherter Filter für diese Warnung.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Wir blenden Beiträge wie diesen ab jetzt aus.';

  @override
  String get communitySuggestTitle => 'Hilf mit, das einzuordnen';

  @override
  String get communitySuggestSubtitle =>
      'Fehlt eine Inhaltswarnung? Dein Vorschlag ist öffentlich, signiert und kann nicht zurückgenommen werden.';

  @override
  String get communitySuggestSubmit => 'Vorschlagen';

  @override
  String get communitySuggestSuccess => 'Danke. Dein Vorschlag wurde gesendet.';

  @override
  String get communitySuggestFailure =>
      'Dein Vorschlag konnte nicht gesendet werden. Versuch es erneut.';

  @override
  String get communitySuggestAlready => 'Von dir vorgeschlagen';

  @override
  String get videoErrorNotFound => 'Video nicht gefunden';

  @override
  String get videoErrorPlayback => 'Video-Wiedergabefehler';

  @override
  String get videoErrorAgeRestricted => 'Altersbeschränkter Inhalt';

  @override
  String get videoErrorUnavailable => 'Video nicht verfügbar';

  @override
  String get videoErrorUnavailableBody =>
      'Dieses Video ist gerade nicht verfügbar.';

  @override
  String get videoErrorRetry => 'Erneut versuchen';

  @override
  String get videoErrorContentRestricted => 'Inhalt eingeschränkt';

  @override
  String get videoErrorContentRestrictedBody =>
      'Dieses Video wurde entfernt, weil es gegen unsere Inhaltsregeln verstößt.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifiziere dein Alter, um dieses Video zu sehen.';

  @override
  String get videoErrorSkip => 'Überspringen';

  @override
  String get videoErrorVerifyAgeButton => 'Alter verifizieren';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Wir konnten dein Alter nicht bestätigen. Bitte versuch es nochmal.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Wir konnten dieses Video nicht starten. Bitte versuch es nochmal.';

  @override
  String get videoErrorAdultContentLocked =>
      'Dieses Video ist nur für Erwachsene verfügbar.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Zeitüberschreitung bei der Überprüfung. Prüf deine Verbindung oder versuch es gleich nochmal.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Inhalte für Erwachsene sind ausgeschaltet';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Schalte sie in deinen Inhaltsfiltern ein, um dieses Video zu sehen.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Inhaltsfilter öffnen';

  @override
  String get videoDetailLoadError => 'Video konnte nicht geladen werden';

  @override
  String get videoDetailLoadErrorBody =>
      'Auf dem Weg hierher ist was schiefgelaufen. Probier\'s nochmal.';

  @override
  String get videoDetailNotFoundBody =>
      'Vielleicht ist es gelöscht, gerade nicht erreichbar oder durch deine Einstellungen ausgeblendet.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Deine lokalen Daten sind beschädigt';

  @override
  String get databaseCorruptionBody =>
      'Schließ Divine und öffne es neu — wir reparieren das automatisch. Wir retten so viel wie möglich von deinen Entwürfen und Clips, alles andere lädt neu.';

  @override
  String get databaseCorruptionCloseButton => 'Divine schließen';

  @override
  String get videoDetailContextTitle => 'Geteiltes Video';

  @override
  String get videoDetailCloseSemanticLabel => 'Videoplayer schließen';

  @override
  String get videoFollowButtonFollow => 'Folgen';

  @override
  String get audioAttributionOriginalSound => 'Originalton';

  @override
  String get audioAttributionUnavailableSound => 'Ton nicht verfügbar';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'mit @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'mit @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitwirkende',
      one: '1 Mitwirkender',
    );
    return '$_temp0. Tippe für das Profil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Ausstehend';

  @override
  String get videoCollaboratorPendingSemanticLabel =>
      'Ausstehende Zusammenarbeit';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending ausstehend)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Tippe, um das Profil anzusehen.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Tippen, um Videos mit diesem Hashtag anzusehen.';
  }

  @override
  String get listAttributionFallback => 'Liste';

  @override
  String get shareVideoLabel => 'Video teilen';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Konnte nicht an $recipientName gesendet werden';
  }

  @override
  String get shareFailedToSend => 'Video konnte nicht gesendet werden';

  @override
  String get shareAddedToBookmarks => 'Zu Lesezeichen hinzugefügt';

  @override
  String get shareRemovedFromBookmarks => 'Aus Lesezeichen entfernt';

  @override
  String get shareFailedToAddBookmark =>
      'Lesezeichen konnte nicht hinzugefügt werden';

  @override
  String get shareFailedToRemoveBookmark =>
      'Lesezeichen konnte nicht entfernt werden';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Deine privaten Lesezeichen lassen sich nicht entsperren, deshalb hat sich nichts geändert. Versuch es gleich noch mal.';

  @override
  String get shareActionFailed => 'Aktion fehlgeschlagen';

  @override
  String get shareWithTitle => 'Teilen mit';

  @override
  String get shareFindPeople => 'Leute finden';

  @override
  String get shareFindPeopleMultiline => 'Leute\nfinden';

  @override
  String get shareDeliveryFailed => 'Senden bisher fehlgeschlagen';

  @override
  String shareDeliveryHeld(String name) {
    return 'Wird gesendet, sobald $name erreichbar ist';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Gesendet';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name ausgewählt';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'An $name senden';
  }

  @override
  String get shareRecipientGestureHint =>
      'Tippe zum Senden. Halte gedrückt, um eine Nachricht hinzuzufügen.';

  @override
  String get shareMessageHint => 'Optionale Nachricht hinzufügen...';

  @override
  String get videoActionUnlike => 'Like entfernen';

  @override
  String get videoActionLike => 'Video liken';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Liken';

  @override
  String get videoActionRepostLabel => 'Reposten';

  @override
  String get videoActionShareLabel => 'Teilen';

  @override
  String get videoActionReportLabel => 'Melden';

  @override
  String get videoActionReport => 'Video melden';

  @override
  String get videoActionSave => 'Video speichern';

  @override
  String get videoActionEdit => 'Video bearbeiten';

  @override
  String get videoActionAboutLabel => 'Info';

  @override
  String get videoActionEnableAutoAdvance =>
      'Automatisches Weiterblättern aktivieren';

  @override
  String get videoActionDisableAutoAdvance =>
      'Automatisches Weiterblättern deaktivieren';

  @override
  String get videoActionRemoveRepost => 'Repost entfernen';

  @override
  String get videoActionRepost => 'Video reposten';

  @override
  String get videoActionViewComments => 'Kommentare ansehen';

  @override
  String get videoActionMoreOptions => 'Weitere Optionen';

  @override
  String get videoEngagementLikersTitle => 'Geliket von';

  @override
  String get videoEngagementRepostersTitle => 'Repostet von';

  @override
  String get videoEngagementLikersEmpty => 'Noch keine Likes';

  @override
  String get videoEngagementRepostersEmpty => 'Noch keine Reposts';

  @override
  String get videoEngagementLoadFailed => 'Liste konnte nicht geladen werden';

  @override
  String get videoEngagementListIncomplete =>
      'Nicht alle konnten geladen werden';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Videodetails öffnen';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Videodetails öffnen';

  @override
  String get videoOverlayCommentBarHint => 'Kommentar hinzufügen …';

  @override
  String get videoOverlayCommentBarSemanticLabel =>
      'Einen Kommentar hinzufügen';

  @override
  String get videoOverlayCommentBarSendLabel => 'Kommentar senden';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Kommentar gepostet';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Kommentar konnte nicht gepostet werden';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Loops',
      one: 'Loop',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Nicht Divine';

  @override
  String get metadataBadgeHumanMade => 'Von Menschenhand';

  @override
  String get metadataSoundsLabel => 'Sounds';

  @override
  String get metadataLinksLabel => 'Links';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Link-Sticker, öffnet $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Playlist-Sticker, öffnet $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Challenge-Sticker, öffnet $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Erwähnungs-Sticker, öffnet das Profil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Hashtag-Sticker, öffnet #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Sound-Sticker, öffnet den Sound';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Ort-Sticker, öffnet $place in einer Karte';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Countdown-Sticker, setzt eine Erinnerung';

  @override
  String get videoStickerReplySemanticLabel =>
      'Antwort-Sticker, öffnet, worauf dieses Video antwortet';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Crew-Sticker, zeigt, wer in diesem Video ist';

  @override
  String get videoStickerCrewSheetTitle => 'In diesem Video';

  @override
  String get videoStickerCrewSheetEmpty => 'Hier gibt es niemanden zu zeigen.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '$count Tag',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Erinnerung gesetzt. Wir melden uns, wenn es so weit ist.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Erinnerung entfernt.';

  @override
  String get videoStickerCountdownOver => 'Dieser Countdown ist abgelaufen.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Schalte Mitteilungen für Divine ein, um die Erinnerung zu bekommen.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Es ist so weit! Dein gespeicherter Countdown ist gerade abgelaufen.';

  @override
  String get videoStickerRsvpButton => 'Bin dabei';

  @override
  String get videoStickerRsvpGoingButton => 'Du bist dabei';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sind dabei',
      one: '$count ist dabei',
      zero: 'Noch keine Zusagen',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count sind dabei';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Bin dabei: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Melde dich an, um zuzusagen.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Bei Events mitmachen ist für dein Konto nicht verfügbar.';

  @override
  String get videoStickerRsvpFailed =>
      'Das ist nicht angekommen. Versuch es noch mal.';

  @override
  String get videoStickerRsvpJoined =>
      'Du bist dabei! Wir erinnern dich, wenn es losgeht.';

  @override
  String get videoStickerRsvpReminderBody => 'Es geht los. Du hast zugesagt.';

  @override
  String get videoStickerQuizRightAnswer => 'Richtige Antwort';

  @override
  String get videoStickerQuizWrongAnswer => 'Falsche Antwort';

  @override
  String get videoStickerPollSignInToVote => 'Melde dich an, um abzustimmen.';

  @override
  String get videoStickerPollNotReady =>
      'Verbindung wird noch aufgebaut. Versuch es gleich noch mal.';

  @override
  String get videoStickerPollVoteFailed =>
      'Deine Stimme ist nicht angekommen. Versuch es noch mal.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Stimmen sind öffentlich. Alle können sehen, was du gewählt hast.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stimmen',
      one: '1 Stimme',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Tippen zum Antworten';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Antworten: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Du bist dran';

  @override
  String get videoStickerAddYoursWatchSeries => 'Serie ansehen';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Serie ansehen: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Folge $episode von $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Serie $seriesName, Folge $episode von $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Folge $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Folge $episode';
  }

  @override
  String get seriesStripLabel => 'Folgen';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Folge $episode, angesehen';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Folge $episode, läuft';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Folge $episode, noch nicht angesehen';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Folge $episode, neu';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Folge $episode, nicht verfügbar';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted Folgen',
      one: '$formatted Folge',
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
  String get seriesSheetSeriesPage => 'Serienseite';

  @override
  String get seriesSheetPlaying => 'Läuft';

  @override
  String get seriesSheetNew => 'Neu';

  @override
  String get seriesStripShowAllEpisodes => 'Alle Folgen anzeigen';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Steigst du bei Folge $episode ein?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Ab Folge $first starten';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Benachrichtigen, wenn Folge $episode erscheint';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Wir sagen dir Bescheid, wenn neue Folgen erscheinen.';

  @override
  String get seriesShelfTitle => 'Serien';

  @override
  String get seriesShelfSeeAll => 'Alle anzeigen';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Bei Folge $episode von $total';
  }

  @override
  String get seriesShelfEmpty => 'Noch keine Serien';

  @override
  String get exploreTabSeries => 'Serien';

  @override
  String get seriesDiscoveryEmptyTitle => 'Noch keine Serien';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Sobald Creator Folgen posten, tauchen ihre Serien hier auf.';

  @override
  String get seriesDiscoveryErrorTitle => 'Serien konnten nicht geladen werden';

  @override
  String get seriesDiscoveryErrorBody =>
      'Prüf deine Verbindung und versuch es noch mal.';

  @override
  String get seriesDiscoveryRetry => 'Erneut versuchen';

  @override
  String get seriesDiscoveryLoadingLabel => 'Serien werden geladen';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Folge $episode, als Nächstes';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Die Serie konnte nicht erstellt werden. Prüf deine Verbindung und versuch es noch mal.';

  @override
  String get videoSeriesPartTooShort =>
      'Jede Folge muss vor dem Posten mindestens eine halbe Sekunde lang sein.';

  @override
  String get videoSeriesScheduled =>
      'Eine 60s Serie geht sofort raus, deshalb kann sie keine Post-Zeit haben. Stell die Post-Zeit auf „Jetzt“.';

  @override
  String get videoMetadataSeriesLabel => 'Serie';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Serie auswählen';

  @override
  String get videoMetadataSeriesNone => 'Keine';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · erscheint als Folge $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Serie ohne Titel';

  @override
  String get videoSeriesPickerTitle => 'Zu einer Serie hinzufügen';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Folgen',
      one: '$count Folge',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'dieses Video wird Folge $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'wäre Folge $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Keine Serie';

  @override
  String get seriesAddEpisodesAction => 'Folgen hinzufügen';

  @override
  String get seriesAddEpisodesHint =>
      'Tippe die Videos in der Reihenfolge an, in der sie laufen sollen.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Folgen hinzufügen',
      one: '$count Folge hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Folgen hinzugefügt',
      one: '$count Folge hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Videos konnten nicht hinzugefügt werden. Versuch es noch mal.',
      one: '$count Video konnte nicht hinzugefügt werden. Versuch es noch mal.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Keine weiteren Videos zum Hinzufügen';

  @override
  String get seriesCreateNext => 'Weiter';

  @override
  String get seriesCreateSkip => 'Überspringen';

  @override
  String get seriesCreateEmptyTitle => 'Folgen später hinzufügen?';

  @override
  String get seriesCreateEmptyBody =>
      'Leere Serien erscheinen weder unter „Entdecken“ noch auf deinem öffentlichen Profil. Alle mit dem Link können sie öffnen.';

  @override
  String get seriesManageEpisodesTitle => 'Folgen verwalten';

  @override
  String get seriesManageEpisodesEmpty => 'Keine Folgen mehr';

  @override
  String get seriesManageEpisodesSuccess => 'Folgen aktualisiert';

  @override
  String get seriesManageEpisodesFailure =>
      'Deine Änderungen konnten nicht gespeichert werden. Versuch es noch mal.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Veröffentlicht am $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Folge $episode entfernen';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Folge $episode entfernen?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Sie verlässt die Serie, sobald du speicherst. Das Video wird dabei nicht gelöscht.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Entfernen';

  @override
  String get seriesMoveEpisodesTitle => 'In diese Serie verschieben?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Videos sind Folgen einer anderen Serie und werden dort entfernt.',
      one:
          '$count Video ist eine Folge einer anderen Serie und wird dort entfernt.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Verschieben';

  @override
  String get videoSeriesNewSeries => 'Neue Serie';

  @override
  String get videoSeriesNameLabel => 'Name der Serie';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Folgen-Tags';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Neue Folgen starten mit diesen Tags. Du kannst sie bei jedem Post noch ändern.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count machen mit',
      one: '$count macht mit',
      zero: 'Fang du an',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count machen mit';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Sehen, wer mitmacht';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Du bist dran: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Antworten',
      one: '$count Antwort',
      zero: 'Noch keine Antworten',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count Antworten';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Video-Antworten ansehen',
      one: '$count Video-Antwort ansehen',
      zero: 'Video-Antworten, noch keine',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '$count Video-Antworten ansehen';
  }

  @override
  String get videoStickerQuestionSignIn => 'Melde dich an, um zu antworten.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Fragen beantworten ist für dein Konto nicht verfügbar.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Antworten';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Deine Antwort';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Nur $name sieht deine Antwort. Vielleicht taucht sie in einem Video auf, aber ohne deinen Namen.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Senden';

  @override
  String get videoStickerQuestionAnswerSent => 'Antwort gesendet.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Die Antwort ist zu lang zum Senden.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Deine Antwort ist nicht angekommen. Versuch es noch mal.';

  @override
  String get videoStickerAddYoursSignIn => 'Melde dich an, um mitzumachen.';

  @override
  String get videoStickerRepliesManageTitle => 'Video-Antworten';

  @override
  String get videoStickerRepliesEmpty => 'Noch keine Video-Antworten.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Die Antworten konnten nicht geladen werden.';

  @override
  String get videoStickerRepliesRetry => 'Erneut versuchen';

  @override
  String get videoStickerRepliesPin => 'Anpinnen';

  @override
  String get videoStickerRepliesUnpin => 'Loslösen';

  @override
  String get videoStickerRepliesHide => 'Ausblenden';

  @override
  String get videoStickerRepliesShow => 'Einblenden';

  @override
  String get videoStickerRepliesPinned => 'Angepinnt';

  @override
  String get videoStickerRepliesHidden => 'Ausgeblendet';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Konnte nicht gespeichert werden. Versuch es noch mal.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Antwort von $name ansehen';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Dieser Link öffnet sich außerhalb von Divine. Prüf die Adresse, bevor du weitergehst.';

  @override
  String get metadataOriginalSound => 'Originalton';

  @override
  String get metadataVerificationLabel => 'Verifizierung';

  @override
  String get metadataDeviceAttestation => 'Geräteattestierung';

  @override
  String get metadataPgpSignature => 'PGP-Signatur';

  @override
  String get metadataC2paCredentials => 'C2PA Content Credentials';

  @override
  String get metadataProofManifest => 'Proof-Manifest';

  @override
  String get metadataVerificationInfoTooltip => 'Was bedeuten diese Prüfungen?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Was diese Prüfungen bedeuten';

  @override
  String get metadataVerificationInfoIntro =>
      'Ein Häkchen zeigt, dass dieser Teil des Nachweises die Prüfung bestanden hat.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Eine gültige Geräteattestierung kann belegen, dass die echte Divine-App diese Datei verarbeitet hat. Wie die Aufnahmen entstanden sind, zeigt das nicht.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Eine gültige PGP-Signatur hilft zu belegen, dass das fertige Video seit dem Signieren unverändert ist.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Ein Herkunftsnachweis nach Industriestandard, der in der Datei mitreist – so können ihn auch andere Apps als Divine prüfen.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Der ProofMode-Datensatz, der mit dem Video veröffentlicht wurde: der Fingerabdruck der Datei und die zugehörigen Nachweise.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Fehlt ein Häkchen, konnten wir diesen Teil nicht bestätigen. Das heißt nicht, dass das Video gefälscht ist.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Mehr erfahren auf $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: Prüfung bestanden';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: nicht bestätigt';
  }

  @override
  String get metadataCreatorLabel => 'Creator';

  @override
  String get metadataCollaboratorsLabel => 'Mitwirkende';

  @override
  String get metadataInspiredByLabel => 'Inspiriert von';

  @override
  String get metadataRepostedByLabel => 'Repostet von';

  @override
  String get metadataInListsLabel => 'In Listen';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count weitere',
      one: '+$count weitere',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Alle anzeigen';

  @override
  String get videoListsTitle => 'Listen mit diesem Video';

  @override
  String get videoListsEmpty => 'Keine öffentlichen Listen gefunden';

  @override
  String get videoListsIncomplete =>
      'Angezeigt werden die zuletzt geänderten Listen.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count weitere';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loops';
  }

  @override
  String get metadataLikesLabel => 'Likes';

  @override
  String get metadataCommentsLabel => 'Kommentare';

  @override
  String get metadataRepostsLabel => 'Reposts';

  @override
  String get metadataVineStatsLabel => 'Auf Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops Loops · $likes Likes · $comments Kommentare · $reposts Reposts';
  }

  @override
  String get metadataDivineStatsLabel => 'Auf Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views Aufrufe · $likes Likes · $comments Kommentare · $reposts Reposts';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes Likes · $comments Kommentare · $reposts Reposts';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Veröffentlicht am $date';
  }

  @override
  String get devOptionsTitle => 'Entwickleroptionen';

  @override
  String get devOptionsDisableDeveloperMode => 'Entwicklermodus deaktivieren';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Entwickleroptionen aus den Einstellungen ausblenden';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Entwicklermodus deaktiviert';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird-Patches';

  @override
  String get devOptionsShorebirdPatchLabel => 'Aktiver Patch';

  @override
  String get devOptionsShorebirdNoPatch => 'Kein Patch installiert';

  @override
  String get devOptionsShorebirdUnavailable =>
      'In diesem Build nicht verfügbar';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Patches funktionieren nur in einem mit shorebird release erstellten Build.';

  @override
  String get devOptionsShorebirdLoading => 'Patch-Status wird gelesen…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Staging-Track noch nicht geprüft.';

  @override
  String get devOptionsShorebirdCheck => 'Staging-Track prüfen';

  @override
  String get devOptionsShorebirdApply => 'Staging-Patch anwenden';

  @override
  String get devOptionsShorebirdUseStable => 'Zu stabilen Updates zurückkehren';

  @override
  String get devOptionsShorebirdChecking => 'Staging-Track wird geprüft…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Ein Staging-Patch kann angewendet werden.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Kein Staging-Patch für diese Version.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Heruntergeladen. App neu starten, um ihn zu laden.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Ein Rollback ist bereit. Neu starten, um zur Basisversion zurückzukehren.';

  @override
  String get devOptionsShorebirdApplying =>
      'Wird heruntergeladen und installiert…';

  @override
  String get devOptionsShorebirdApplied =>
      'Installiert. App neu starten, um ihn zu laden.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Nichts wurde installiert. Staging-Track prüfen und erneut versuchen.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Stabiler Kanal wird ausgewählt…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Stabiler Kanal ausgewählt. Starte die App neu, um nach einem stabilen Patch zu suchen.';

  @override
  String get devOptionsShorebirdFailure =>
      'Das hat nicht funktioniert. Details stehen in den Logs.';

  @override
  String get devOptionsPageLoadTimes => 'Seiten-Ladezeiten';

  @override
  String get devOptionsNoPageLoads =>
      'Noch keine Seitenladevorgänge aufgezeichnet.\nNavigiere durch die App, um Timing-Daten zu sehen.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Sichtbar: ${visibleMs}ms  |  Daten: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Langsamste Screens';

  @override
  String get devOptionsVideoPlaybackFormat => 'Video-Wiedergabeformat';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Umgebung wechseln?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Zu $envName wechseln?\n\nDamit werden zwischengespeicherte Videodaten gelöscht und die Verbindung zum neuen Relay aufgebaut.';
  }

  @override
  String get devOptionsCancel => 'Abbrechen';

  @override
  String get devOptionsSwitch => 'Wechseln';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Zu $envName gewechselt';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Zu $formatName gewechselt — Cache geleert';
  }

  @override
  String get featureFlagTitle => 'Feature-Flags';

  @override
  String get featureFlagResetAllTooltip =>
      'Alle Flags auf Standard zurücksetzen';

  @override
  String get featureFlagError => 'Fehler';

  @override
  String get relaySettingsTitle => 'Relays';

  @override
  String get relaySettingsInfoTitle =>
      'Divine ist ein offenes System - du kontrollierst deine Verbindungen';

  @override
  String get relaySettingsInfoDescription =>
      'Diese Relays verteilen deine Inhalte im dezentralen Nostr-Netzwerk. Du kannst Relays nach Belieben hinzufügen oder entfernen.';

  @override
  String get relaySettingsLearnMoreNostr => 'Mehr über Nostr erfahren →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Öffentliche Relays auf nostr.co.uk finden →';

  @override
  String get relaySettingsAppNotFunctional => 'App nicht funktionsfähig';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine benötigt mindestens ein Relay, um Videos zu laden, Inhalte zu posten und Daten zu synchronisieren.';

  @override
  String get relaySettingsRestoreDefaultRelay =>
      'Standard-Relay wiederherstellen';

  @override
  String get relaySettingsAddCustomRelay => 'Eigenes Relay hinzufügen';

  @override
  String get relaySettingsAddRelay => 'Relay hinzufügen';

  @override
  String get relaySettingsRetry => 'Erneut versuchen';

  @override
  String get relaySettingsNoStats => 'Noch keine Statistiken verfügbar';

  @override
  String get relaySettingsConnection => 'Verbindung';

  @override
  String get relaySettingsConnected => 'Verbunden';

  @override
  String get relaySettingsDisconnected => 'Getrennt';

  @override
  String get relaySettingsSessionDuration => 'Sitzungsdauer';

  @override
  String get relaySettingsLastConnected => 'Zuletzt verbunden';

  @override
  String get relaySettingsDisconnectedLabel => 'Getrennt';

  @override
  String get relaySettingsReason => 'Grund';

  @override
  String get relaySettingsActiveSubscriptions => 'Aktive Abonnements';

  @override
  String get relaySettingsTotalSubscriptions => 'Gesamtabonnements';

  @override
  String get relaySettingsEventsReceived => 'Empfangene Events';

  @override
  String get relaySettingsEventsSent => 'Gesendete Events';

  @override
  String get relaySettingsRequestsThisSession => 'Anfragen in dieser Sitzung';

  @override
  String get relaySettingsFailedRequests => 'Fehlgeschlagene Anfragen';

  @override
  String get relaySettingsLoadingRelayInfo => 'Relay-Infos werden geladen...';

  @override
  String get relaySettingsAboutRelay => 'Über Relay';

  @override
  String get relaySettingsSupportedNips => 'Unterstützte NIPs';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Website ansehen';

  @override
  String get relaySettingsRemoveRelayTitle => 'Relay entfernen?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Bist du sicher, dass du dieses Relay entfernen willst?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Divine-Relay entfernen?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Wenn du Divines Relay entfernst, wird die App-Erfahrung schlechter. Videos, Posten und Synchronisierung können unzuverlässiger werden. Das sollten nur erfahrene Nostr-Nutzer tun.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Relay entfernen';

  @override
  String get relaySettingsCancel => 'Abbrechen';

  @override
  String get relaySettingsRemove => 'Entfernen';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay entfernt: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay =>
      'Relay konnte nicht entfernt werden';

  @override
  String get relaySettingsForcingReconnection =>
      'Relay-Verbindung wird erzwungen...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Mit $count Relay(s) verbunden!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Verbindung zu Relays fehlgeschlagen. Bitte prüf deine Netzwerkverbindung.';

  @override
  String get relaySettingsStillConnecting =>
      'Verbindung zu Relays wird noch aufgebaut. Einen Moment noch.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Auf diesem Gerät gespeichert. Wir synchronisieren es mit deinem Konto, sobald das Veröffentlichen wieder funktioniert.';

  @override
  String get relaySettingsAddRelayTitle => 'Relay hinzufügen';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Gib die WebSocket-URL des Relays ein, das du hinzufügen willst:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Öffentliche Relays auf nostr.co.uk durchsuchen';

  @override
  String get relaySettingsAdd => 'Hinzufügen';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay hinzugefügt: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Relay konnte nicht hinzugefügt werden. Bitte prüf die URL und versuch es nochmal.';

  @override
  String get relaySettingsInvalidUrl =>
      'Relay-URL muss mit wss:// oder ws:// beginnen';

  @override
  String get relaySettingsInsecureUrl =>
      'Relay-URL muss wss:// nutzen (ws:// ist nur für localhost erlaubt)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Standard-Relay wiederhergestellt: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Standard-Relay konnte nicht wiederhergestellt werden. Bitte prüf deine Netzwerkverbindung.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'Browser konnte nicht geöffnet werden';

  @override
  String get relaySettingsFailedToOpenLink =>
      'Link konnte nicht geöffnet werden';

  @override
  String get relaySettingsExternalRelay => 'Externes Relay';

  @override
  String get relaySettingsNotConnected => 'Nicht verbunden';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Vor $duration getrennt';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count Subs';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count Events';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'vor $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine nutzt das Nostr-Protokoll für dezentrales Veröffentlichen. Deine Inhalte liegen auf Relays deiner Wahl, und deine Schlüssel sind deine Identität.';

  @override
  String get nostrSettingsSectionNetwork => 'Netzwerk';

  @override
  String get nostrSettingsSectionAccount => 'Konto';

  @override
  String get nostrSettingsSectionDangerZone => 'Gefahrenzone';

  @override
  String get nostrSettingsRelays => 'Relays';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Nostr-Relay-Verbindungen verwalten';

  @override
  String get nostrSettingsRelayDiagnostics => 'Relay-Diagnose';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Relay-Verbindungen und Netzwerkprobleme debuggen';

  @override
  String get nostrSettingsMediaServers => 'Medienserver';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Blossom-Upload-Server konfigurieren';

  @override
  String get settingsDeveloperOptions => 'Entwickleroptionen';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Umgebungswechsler und Debug-Einstellungen';

  @override
  String get nostrSettingsKeyManagement => 'Schlüsselverwaltung';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Deine Nostr-Schlüssel exportieren, sichern und wiederherstellen';

  @override
  String get nostrSettingsClientAttribution => 'Client-Zuordnung';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Füge den Events, die du veröffentlichst, einen Divine-Client-Tag hinzu, damit andere Nostr-Apps sie korrekt zuordnen können. Ohne ihn wiegen deine Meldungen weniger, wenn unsere Moderatoren sie prüfen. Listen, die du ohne ihn speicherst, erscheinen nicht unter Entdecken.';

  @override
  String get nostrSettingsMoveAccount => 'Konto umziehen';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Lade dein Archiv herunter und verschiebe deine Beiträge und Videos zu einem anderen Relay oder Medienserver.';

  @override
  String get nostrSettingsRemoveKeys => 'Schlüssel vom Gerät entfernen';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Lösch deinen privaten Schlüssel nur von diesem Gerät. Deine Inhalte bleiben auf den Relays, aber du brauchst dein nsec-Backup, um wieder auf dein Konto zuzugreifen.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Dieses Konto konnte nicht von diesem Gerät entfernt werden. Versuch es nochmal.';

  @override
  String get nostrSettingsDeleteAccount => 'Konto und Daten löschen';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Sendet Löschanfragen für deine Inhalte und meldet dich auf diesem Gerät ab. Relays, Clients, Suchindizes und andere angemeldete Geräte behalten möglicherweise Kopien.';

  @override
  String get relayDiagnosticTitle => 'Relay-Diagnose';

  @override
  String get relayDiagnosticRefreshTooltip => 'Diagnose aktualisieren';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Letzte Aktualisierung: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Relay-Status';

  @override
  String get relayDiagnosticInitialized => 'Initialisiert';

  @override
  String get relayDiagnosticReady => 'Bereit';

  @override
  String get relayDiagnosticNotInitialized => 'Nicht initialisiert';

  @override
  String get relayDiagnosticDatabaseEvents => 'Datenbank-Events';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Aktive Abonnements';

  @override
  String get relayDiagnosticExternalRelays => 'Externe Relays';

  @override
  String get relayDiagnosticConfigured => 'Konfiguriert';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count Relay(s)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Verbunden';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Video-Events';

  @override
  String get relayDiagnosticHomeFeed => 'Home-Feed';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count Videos';
  }

  @override
  String get relayDiagnosticDiscovery => 'Discovery';

  @override
  String get relayDiagnosticLoading => 'Wird geladen';

  @override
  String get relayDiagnosticYes => 'Ja';

  @override
  String get relayDiagnosticNo => 'Nein';

  @override
  String get relayDiagnosticTestDirectQuery => 'Direkte Abfrage testen';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Netzwerkkonnektivität';

  @override
  String get relayDiagnosticRunNetworkTest => 'Netzwerktest starten';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom-Server';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Alle Endpoints testen';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Fehler';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake-API';

  @override
  String get relayDiagnosticBaseUrl => 'Basis-URL';

  @override
  String get relayDiagnosticSummary => 'Zusammenfassung';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (Durchschn. ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Alle erneut testen';

  @override
  String get relayDiagnosticRetrying => 'Wird erneut versucht...';

  @override
  String get relayDiagnosticRetryConnection => 'Verbindung erneut versuchen';

  @override
  String get relayDiagnosticTroubleshooting => 'Fehlerbehebung';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Grüner Status = Verbunden und funktioniert\n• Roter Status = Verbindung fehlgeschlagen\n• Wenn der Netzwerktest fehlschlägt, prüf deine Internetverbindung\n• Wenn Relays konfiguriert, aber nicht verbunden sind, tippe auf \"Verbindung erneut versuchen\"\n• Mach einen Screenshot dieses Screens zum Debuggen';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Alle REST-Endpoints funktionieren!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Einige REST-Endpoints sind fehlgeschlagen - siehe Details oben';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return '$count Video-Events in der Datenbank gefunden';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Abfrage fehlgeschlagen. Bitte versuch es nochmal.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Mit $count Relay(s) verbunden!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Verbindung zu Relays fehlgeschlagen';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Verbindungsversuch fehlgeschlagen. Bitte versuch es nochmal.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Verbunden & Authentifiziert';

  @override
  String get relayDiagnosticConnectedOnly => 'Verbunden';

  @override
  String get relayDiagnosticNotConnected => 'Nicht verbunden';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Keine Relays konfiguriert';

  @override
  String get relayDiagnosticFailed => 'Fehlgeschlagen';

  @override
  String get notificationSettingsTitle => 'Benachrichtigungen';

  @override
  String get notificationSettingsResetTooltip => 'Auf Standard zurücksetzen';

  @override
  String get notificationSettingsDelivery => 'Zustellung';

  @override
  String get notificationSettingsDeliveryInstant => 'Sofort';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Jede Benachrichtigung, sobald etwas passiert';

  @override
  String get notificationSettingsDeliverySummarized => 'Zusammengefasst';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Weniger Pings: Wir bündeln Likes und Reposts und bleiben nachts still';

  @override
  String get notificationSettingsTypes => 'Benachrichtigungstypen';

  @override
  String get notificationSettingsLikes => 'Likes';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Wenn jemand deine Videos likest';

  @override
  String get notificationSettingsComments => 'Kommentare';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Wenn jemand deine Videos kommentiert';

  @override
  String get notificationSettingsFollows => 'Follower';

  @override
  String get notificationSettingsFollowsSubtitle => 'Wenn dir jemand folgt';

  @override
  String get notificationSettingsMentions => 'Erwähnungen';

  @override
  String get notificationSettingsMentionsSubtitle => 'Wenn du erwähnt wirst';

  @override
  String get notificationSettingsReposts => 'Reposts';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Wenn jemand deine Videos repostet';

  @override
  String get notificationSettingsNewPosts => 'Neue Vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Wenn jemand, den du beobachtest, postet';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Neue Post-Aktivität auf dem Sperrbildschirm zeigen';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Aufrufe, Likes und Kommentare in der ersten Stunde deines Posts';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live-Aktivitäten sind für Divine in den iPhone-Einstellungen ausgeschaltet';

  @override
  String get notificationSettingsActions => 'Aktionen';

  @override
  String get notificationSettingsMarkAllAsRead => 'Alle als gelesen markieren';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Alle Benachrichtigungen als gelesen markieren';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Alle Benachrichtigungen als gelesen markiert';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Konnten nicht alle als gelesen markiert werden';

  @override
  String get notificationSettingsResetToDefaults =>
      'Einstellungen auf Standard zurückgesetzt';

  @override
  String get notificationSettingsAbout => 'Über Benachrichtigungen';

  @override
  String get notificationSettingsAboutDescription =>
      'Benachrichtigungen werden über das Nostr-Protokoll bereitgestellt. Echtzeit-Updates hängen von deiner Verbindung zu den Nostr-Relays ab. Manche Benachrichtigungen können verzögert sein.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Nur Divine-gehostete Videos anzeigen';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Videos von anderen Medien-Hosts ausblenden';

  @override
  String get safetySettingsModeration => 'Moderation';

  @override
  String get safetySettingsBlockedUsers => 'Blockierte Nutzer';

  @override
  String get safetySettingsAgeVerification => 'Altersverifizierung';

  @override
  String get safetySettingsAgeConfirmation =>
      'Ich bestätige, dass ich 18 Jahre oder älter bin';

  @override
  String get safetySettingsAgeRequired =>
      'Erforderlich, um Inhalte für Erwachsene zu sehen';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Schaltet die Filter für Alkohol, Tabak, Drogen, Vulgärsprache und Glücksspiel frei. NSFW-Inhaltseinstellungen werden auf divine.video verwaltet.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Für dein Konto gesperrt';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Dein Konto ist noch nicht bestätigt, deshalb ist diese Einstellung pausiert.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Erneut versuchen';

  @override
  String get safetySettingsAgeCheckInProgress => 'Wird geprüft …';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Dein Konto lässt sich gerade nicht prüfen. Versuch es gleich nochmal.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Offizieller Moderationsdienst (standardmäßig aktiv)';

  @override
  String get safetySettingsPeopleIFollow => 'Leute, denen ich folge';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Labels von Leuten abonnieren, denen du folgst';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Eigenen Labeler hinzufügen';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub eingeben...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Eigenen Labeler hinzufügen';

  @override
  String get safetySettingsRemoveLabeler => 'Labeler entfernen';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'npub-Adresse eingeben';

  @override
  String get safetySettingsNoBlockedUsers => 'Keine blockierten Nutzer';

  @override
  String get safetySettingsUnblock => 'Entsperren';

  @override
  String get safetySettingsUserUnblocked => 'Nutzer entsperrt';

  @override
  String get safetySettingsCancel => 'Abbrechen';

  @override
  String get safetySettingsAdd => 'Hinzufügen';

  @override
  String get analyticsTitle => 'Creator-Analytics';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnose';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Diagnose umschalten';

  @override
  String get analyticsRetry => 'Erneut versuchen';

  @override
  String get analyticsUnableToLoad => 'Analytics konnten nicht geladen werden.';

  @override
  String get analyticsServerUnavailable =>
      'Creator-Analytics hat Serverprobleme. Versuch es bitte gleich noch einmal.';

  @override
  String get analyticsConnectionIssue =>
      'Creator-Analytics konnte keine Verbindung herstellen. Prüfe deine Verbindung und versuch es noch einmal.';

  @override
  String get analyticsSignInRequired =>
      'Melde dich an, um Creator-Analytics zu sehen.';

  @override
  String get analyticsViewDataUnavailable =>
      'Aufrufe sind für diese Beiträge derzeit nicht vom Relay verfügbar. Like-, Kommentar- und Repost-Metriken sind trotzdem korrekt.';

  @override
  String get analyticsViewDataTitle => 'Aufrufdaten';

  @override
  String get analyticsOlderVideosMissing =>
      'Hier zählen nur deine neuesten Videos. Die älteren wurden nicht geladen.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Aktualisiert $time • Scores nutzen Likes, Kommentare, Reposts und Aufrufe/Loops von Funnelcake, sofern verfügbar.';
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
  String get analyticsViews => 'Aufrufe';

  @override
  String get analyticsUniqueViewers => 'Einzigartige Zuschauer';

  @override
  String get analyticsInteractions => 'Interaktionen';

  @override
  String get analyticsEngagement => 'Engagement';

  @override
  String get analyticsFollowers => 'Follower';

  @override
  String get analyticsAvgPerPost => 'Ø/Beitrag';

  @override
  String get analyticsInteractionMix => 'Interaktions-Mix';

  @override
  String get analyticsLikes => 'Likes';

  @override
  String get analyticsComments => 'Kommentare';

  @override
  String get analyticsReposts => 'Reposts';

  @override
  String get analyticsPerformanceHighlights => 'Performance-Highlights';

  @override
  String get analyticsMostViewed => 'Meistgesehen';

  @override
  String get analyticsMostDiscussed => 'Meistdiskutiert';

  @override
  String get analyticsMostReposted => 'Meistrepostet';

  @override
  String get analyticsNoVideosYet => 'Noch keine Videos';

  @override
  String get analyticsViewDataUnavailableShort => 'Aufrufdaten nicht verfügbar';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count Aufrufe';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count Kommentare';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count Reposts';
  }

  @override
  String get analyticsTopContent => 'Top-Inhalte';

  @override
  String get analyticsPublishPrompt =>
      'Veröffentliche ein paar Videos, um Rankings zu sehen.';

  @override
  String get analyticsYourSounds => 'Deine Sounds';

  @override
  String get analyticsYourSoundsExplainer =>
      'Videos, die deine Sounds nutzen, seit Beginn. Die meistgenutzten zuerst.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Noch keine Sounds. Lade einen hoch oder gib dein Audio zur Wiederverwendung frei – dann siehst du, wie weit er kommt.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Rechts in % = Engagement-Rate (Interaktionen geteilt durch Aufrufe).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Die Engagement-Rate braucht Aufrufdaten; Werte erscheinen als N/V, bis Aufrufe verfügbar sind.';

  @override
  String get analyticsEngagementLabel => 'Engagement';

  @override
  String get analyticsViewsUnavailable => 'Aufrufe nicht verfügbar';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count Interaktionen';
  }

  @override
  String get analyticsPostAnalytics => 'Beitrags-Analytics';

  @override
  String get analyticsOpenPost => 'Beitrag öffnen';

  @override
  String get analyticsStatsOnTheirWay => 'Statistiken sind unterwegs';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Noch keine Aufrufe · seit $minutes Min. online',
      one: 'Noch keine Aufrufe · seit $minutes Min. online',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Wir finden keine Statistiken für diesen Post';

  @override
  String get analyticsViewPost => 'Post ansehen';

  @override
  String get analyticsStopLiveActivity =>
      'Aktivität auf dem Sperrbildschirm beenden';

  @override
  String get analyticsRecentDailyInteractions =>
      'Tägliche Interaktionen der letzten Zeit';

  @override
  String get analyticsNoActivityYet =>
      'Noch keine Aktivität in diesem Zeitraum.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interaktionen = Likes + Kommentare + Reposts nach Beitragsdatum.';

  @override
  String get analyticsDailyBarExplainer =>
      'Balkenlänge ist relativ zu deinem besten Tag in diesem Zeitraum.';

  @override
  String get analyticsAudienceSnapshot => 'Publikums-Snapshot';

  @override
  String analyticsFollowersCount(String count) {
    return 'Follower: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Folgt: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Publikums-Aufschlüsselungen nach Quelle/Geo/Zeit werden verfügbar, sobald Funnelcake Publikums-Analytics-Endpoints hinzufügt.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Über deine Followerzahl';

  @override
  String get analyticsSocialCountsInfoTitle => 'Über deine Followerzahl';

  @override
  String get analyticsFollowerCountsBody =>
      'Deine Followerzahl zeigt die Menschen, die dir auf Divine folgen.';

  @override
  String get analyticsSocialCountsLearnMore => 'Mehr erfahren';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Mehr erfahren auf $url';
  }

  @override
  String get analyticsRetention => 'Retention';

  @override
  String get analyticsRetentionWithViews =>
      'Retention-Kurve und Wiedergabezeit-Aufschlüsselung erscheinen, sobald Retention pro Sekunde/Bucket von Funnelcake verfügbar ist.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Retention-Daten nicht verfügbar, bis Aufruf- und Wiedergabezeit-Analytics von Funnelcake zurückgegeben werden.';

  @override
  String get analyticsDiagnostics => 'Diagnose';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Videos insgesamt: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Mit Aufrufen: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Ohne Aufrufe: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hydriert (Bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hydriert (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Quellen: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Fehlgeschlagene Quellen: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Fixture-Daten verwenden';

  @override
  String get analyticsNa => 'N/V';

  @override
  String get authCreateNewAccount => 'Neues Divine-Konto erstellen';

  @override
  String get authCreateNewAccountShort => 'Neues Konto erstellen';

  @override
  String get authSignInDifferentAccount => 'Mit anderem Konto anmelden';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Dieser Schlüssel ist bereits mit einem Divine-Konto verknüpft. Melde dich mit deiner E-Mail-Adresse an, um es wiederherzustellen.';

  @override
  String get authUseAnotherAccount => 'Anderes Konto verwenden';

  @override
  String authContinueAs(String displayName) {
    return 'Weiter als $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Deine Entwürfe und Clips sind für dieses Konto gespeichert';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Hier anmelden verbirgt diese Entwürfe und Clips';

  @override
  String get authWatchClassicsAsGuest => 'Klassiker als Gast ansehen';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Nutzungsbedingungen';

  @override
  String get authPrivacyPolicy => 'Datenschutzrichtlinie';

  @override
  String get authTermsAnd => ' und ';

  @override
  String get authSafetyStandards => 'Sicherheitsstandards';

  @override
  String get authAmberNotInstalled => 'Amber-App ist nicht installiert';

  @override
  String get authAmberConnectionFailed => 'Verbindung zu Amber fehlgeschlagen';

  @override
  String get authPasswordResetSent =>
      'Wenn ein Konto mit dieser E-Mail existiert, wurde ein Link zum Passwort-Zurücksetzen gesendet.';

  @override
  String get authSignInTitle => 'Anmelden';

  @override
  String get authEmailLabel => 'E-Mail';

  @override
  String get authPasswordLabel => 'Passwort';

  @override
  String get authConfirmPasswordLabel => 'Passwort bestätigen';

  @override
  String get authEmailRequired => 'E-Mail ist erforderlich';

  @override
  String get authEmailInvalid => 'Bitte gib eine gültige E-Mail-Adresse ein';

  @override
  String get authPasswordRequired => 'Passwort ist erforderlich';

  @override
  String get authConfirmPasswordRequired => 'Bitte bestätige dein Passwort';

  @override
  String get authPasswordsDoNotMatch => 'Passwörter stimmen nicht überein';

  @override
  String get authForgotPassword => 'Passwort vergessen?';

  @override
  String get authImportNostrKey => 'Nostr-Schlüssel importieren';

  @override
  String get authConnectSignerApp => 'Mit einer Signer-App verbinden';

  @override
  String get authSignInWithAmber => 'Mit Amber anmelden';

  @override
  String get authSignInWithBrowserExtension =>
      'Mit Browser-Erweiterung anmelden';

  @override
  String get authNip07ConnectionFailed =>
      'Verbindung zur Browser-Erweiterung fehlgeschlagen.';

  @override
  String get authNip07ExtensionNotFound =>
      'Keine Browser-Erweiterung gefunden. Installiere Alby, nos2x oder eine andere NIP-07-kompatible Erweiterung.';

  @override
  String get authSignInOptionsTitle => 'Anmeldeoptionen';

  @override
  String get authInfoEmailPasswordTitle => 'E-Mail & Passwort';

  @override
  String get authInfoEmailPasswordDescription =>
      'Melde dich mit deinem Divine-Konto an. Wenn du dich mit einer E-Mail und einem Passwort registriert hast, nutze sie hier.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Du hast bereits eine Nostr-Identität? Importiere deinen nsec-Privatschlüssel von einem anderen Client.';

  @override
  String get authInfoSignerAppTitle => 'Signer-App';

  @override
  String get authInfoSignerAppDescription =>
      'Verbinde dich mit einem NIP-46-kompatiblen Remote-Signer wie nsecBunker für verbesserte Schlüsselsicherheit.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Nutze die Amber-Signer-App auf Android, um deine Nostr-Schlüssel sicher zu verwalten.';

  @override
  String get authInfoBrowserExtensionTitle => 'Browser-Erweiterung';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Melde dich mit einer NIP-07-Browser-Erweiterung wie Alby oder nos2x an. Deine Schlüssel bleiben in der Erweiterung — Divine sieht sie nie.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Falsche E-Mail oder falsches Passwort. Versuch es noch mal.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Bestätige deine E-Mail, bevor du dich anmeldest – schau in deinem Posteingang nach dem Link.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Das sieht nicht nach einer gültigen E-Mail-Adresse aus.';

  @override
  String get authSignInErrorNetwork =>
      'Server nicht erreichbar. Prüf deine Verbindung und versuch es noch mal.';

  @override
  String get authSignInErrorGeneric =>
      'Etwas ist schiefgelaufen. Bitte versuch es noch mal.';

  @override
  String get authContinueWithApple => 'Mit Apple fortfahren';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'Mit Google oder Apple fortfahren';

  @override
  String get authContinueWithGoogle => 'Mit Google fortfahren';

  @override
  String get authContinueWithNostr => 'Mit Nostr fortfahren';

  @override
  String get authSocialSignInUnavailable =>
      'Diese Anmeldung ist auf diesem Gerät nicht verfügbar.';

  @override
  String get authSocialMailboxCodeTitle => 'Schau in dein Postfach';

  @override
  String get authSocialMailboxCodeBody =>
      'Wir haben dir gerade einen Code geschickt, damit klar ist, dass die Adresse dir gehört. Gib ihn ein, um die Anmeldung abzuschließen. Er gilt 5 Minuten.';

  @override
  String get authSocialMailboxCodeLabel => 'Code';

  @override
  String get authSocialMailboxCodeSubmit => 'Weiter';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Der Code passt nicht oder ist abgelaufen. Prüf ihn oder geh zurück und fang neu an.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Zu dieser E-Mail gibt es schon ein Divine-Konto. Melde dich mit E-Mail und Passwort an.';

  @override
  String get authSocialSignInEmailMissing =>
      'Wir brauchen deine E-Mail, um dein Konto einzurichten. Gib sie bei der Anmeldung frei oder nutz E-Mail und Passwort.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Diese E-Mail ist noch nicht bestätigt. Bestätige sie zuerst bei Google oder Apple und versuch es dann noch mal.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Nicht sicher, wie du letztes Mal reingekommen bist? ';

  @override
  String get authSignInOptionsHintCta => 'Alle Anmeldeoptionen ansehen';

  @override
  String get authCreateAccountTitle => 'Konto erstellen';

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
  String get authContinueWithEmail => 'Mit E-Mail fortfahren';

  @override
  String get authSkipConfirmTitle => 'Konto ohne Sicherung';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Wenn du dieses Gerät verlierst oder deine App- oder Browserdaten löschst, kannst du den Zugriff auf dein Konto für immer verlieren.';

  @override
  String get authRecoveryReminder =>
      'Solange du Zugriff auf dieses Gerät hast, kannst du in den Einstellungen eine E-Mail-Adresse und ein Passwort hinzufügen.';

  @override
  String get authAddEmailPassword => 'E-Mail & Passwort hinzufügen';

  @override
  String get authUseThisDeviceOnly => 'Nur dieses Gerät verwenden';

  @override
  String get authCompleteRegistration => 'Registrierung abschließen';

  @override
  String get authVerifying => 'Wird verifiziert...';

  @override
  String get authVerificationLinkSent =>
      'Wir haben einen Verifizierungslink gesendet an:';

  @override
  String get authClickVerificationLink =>
      'Bitte klick auf den Link in deiner E-Mail, um\ndie Registrierung abzuschließen.';

  @override
  String get authPleaseWaitVerifying =>
      'Bitte warte, während wir deine E-Mail verifizieren...';

  @override
  String get authWaitingForVerification => 'Warten auf Verifizierung';

  @override
  String get authOpenEmailApp => 'E-Mail-App öffnen';

  @override
  String get authVerificationPinPrompt =>
      'Oder gib den 6-stelligen Code aus deiner E-Mail ein';

  @override
  String get authVerificationPinFieldLabel => '6-stelliger Code';

  @override
  String get authVerificationPinSubmit => 'Code verifizieren';

  @override
  String get authVerificationResendPrompt => 'Nichts bekommen?';

  @override
  String get authVerificationResend => 'Erneut senden';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Erneut senden in $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Wir konnten die E-Mail nicht erneut senden. Versuch es noch mal.';

  @override
  String get authVerificationResendExpired =>
      'Diese Anmeldung ist abgelaufen. Fang neu an, um einen frischen Code zu bekommen.';

  @override
  String get authVerificationResendUnavailable =>
      'Erneut senden geht gerade nicht. Nimm den 6-stelligen Code aus der E-Mail, die wir dir schon geschickt haben.';

  @override
  String get authVerificationPollingStopped =>
      'Wir prüfen nicht mehr automatisch. Gib den 6-stelligen Code aus deiner E-Mail ein, um die Anmeldung abzuschließen.';

  @override
  String get authWelcomeToDivine => 'Willkommen bei Divine!';

  @override
  String get authEmailVerified => 'Deine E-Mail wurde verifiziert.';

  @override
  String get authSigningYouIn => 'Du wirst angemeldet';

  @override
  String get authErrorTitle => 'Hoppla.';

  @override
  String get authVerificationFailed =>
      'Wir konnten deine E-Mail nicht verifizieren.\nBitte versuch es nochmal.';

  @override
  String get authStartOver => 'Von vorne anfangen';

  @override
  String get authEmailVerifiedLogin =>
      'E-Mail verifiziert! Bitte melde dich an, um fortzufahren.';

  @override
  String get authVerificationLinkExpired =>
      'Dieser Verifizierungslink ist nicht mehr gültig.';

  @override
  String get authVerificationConnectionError =>
      'E-Mail konnte nicht verifiziert werden. Bitte prüf deine Verbindung und versuch es nochmal.';

  @override
  String get authTryAgain => 'Erneut versuchen';

  @override
  String get authContactSupport => 'Support kontaktieren';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email konnte nicht geöffnet werden';
  }

  @override
  String get authGeneratingConnection => 'Verbindung wird erstellt...';

  @override
  String get authConnectedAuthenticating =>
      'Verbunden! Authentifizierung läuft...';

  @override
  String get authConnectionTimedOut => 'Verbindung abgelaufen';

  @override
  String get authApproveConnection =>
      'Stell sicher, dass du die Verbindung in deiner Signer-App bestätigt hast.';

  @override
  String get authConnectionCancelled => 'Verbindung abgebrochen';

  @override
  String get authConnectionCancelledMessage =>
      'Die Verbindung wurde abgebrochen.';

  @override
  String get authConnectionFailed => 'Verbindung fehlgeschlagen';

  @override
  String get authUnknownError => 'Ein unbekannter Fehler ist aufgetreten.';

  @override
  String get authNostrConnectStartFailed =>
      'Die Signer-App ist nicht erreichbar. Prüf deine Verbindung und versuch es nochmal.';

  @override
  String get authNostrConnectInvalidSession =>
      'Dieser Verbindungslink ist nicht mehr gültig. Starte einen neuen.';

  @override
  String get authNostrConnectSetupFailed =>
      'Fast geschafft — wir konnten dich nicht ganz anmelden. Versuch es nochmal.';

  @override
  String get authUrlCopied => 'URL in die Zwischenablage kopiert';

  @override
  String get authConnectToDivine => 'Mit Divine verbinden';

  @override
  String get authPasteBunkerUrl => 'bunker://-URL einfügen';

  @override
  String get authBunkerUrlHint => 'bunker://-URL';

  @override
  String get authInvalidBunkerUrl =>
      'Ungültige Bunker-URL. Sie sollte mit bunker:// beginnen';

  @override
  String get authScanSignerApp =>
      'Scanne mit deiner\nSigner-App, um zu verbinden.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Warte auf Verbindung... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'URL kopieren';

  @override
  String get authShare => 'Teilen';

  @override
  String get authAddBunker => 'Bunker hinzufügen';

  @override
  String get authCompatibleSignerApps => 'Kompatible Signer-Apps';

  @override
  String get authFailedToConnect => 'Verbindung fehlgeschlagen';

  @override
  String get authResetPasswordTitle => 'Passwort zurücksetzen';

  @override
  String get authResetPasswordSubtitle =>
      'Bitte gib dein neues Passwort ein. Es muss mindestens 8 Zeichen lang sein.';

  @override
  String get authNewPasswordLabel => 'Neues Passwort';

  @override
  String get authConfirmNewPasswordLabel => 'Neues Passwort bestätigen';

  @override
  String get authPasswordTooShort =>
      'Passwort muss mindestens 8 Zeichen lang sein';

  @override
  String get authPasswordTooWeak =>
      'Dieses Passwort ist zu leicht zu erraten. Nimm mindestens 8 Zeichen und kein gängiges Passwort.';

  @override
  String get authPasswordResetSuccess =>
      'Passwort erfolgreich zurückgesetzt. Bitte melde dich an.';

  @override
  String get authPasswordResetFailed => 'Passwort-Zurücksetzen fehlgeschlagen';

  @override
  String get authUnexpectedError =>
      'Ein unerwarteter Fehler ist aufgetreten. Bitte versuch es nochmal.';

  @override
  String get authUpdatePassword => 'Passwort aktualisieren';

  @override
  String get authSecureAccountTitle => 'Konto absichern';

  @override
  String get authUnableToAccessKeys =>
      'Zugriff auf deine Schlüssel nicht möglich. Bitte versuch es nochmal.';

  @override
  String get authRegistrationFailed => 'Registrierung fehlgeschlagen';

  @override
  String get authRegistrationComplete =>
      'Registrierung abgeschlossen. Bitte prüf deine E-Mails.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Reset-E-Mail konnte nicht gesendet werden.';

  @override
  String get authSending => 'Wird gesendet...';

  @override
  String get authSignInButton => 'Anmelden';

  @override
  String get authVerificationErrorTimeout =>
      'Verifizierung abgelaufen. Bitte registriere dich erneut.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verifizierung fehlgeschlagen — Autorisierungscode fehlt.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verifizierung fehlgeschlagen. Bitte versuch es nochmal.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Netzwerkfehler bei der Anmeldung. Bitte versuch es nochmal.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verifizierung fehlgeschlagen. Bitte registriere dich erneut.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Anmeldung fehlgeschlagen. Bitte versuch es mit einer manuellen Anmeldung.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Diese E-Mail ist bereits registriert. Melde dich stattdessen an.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Dieser Code stimmt nicht. Prüfe ihn noch mal und versuch es erneut.';

  @override
  String get authVerificationErrorPinExpired =>
      'Dieser Code ist abgelaufen. Tippe auf Erneut senden, um einen neuen zu bekommen.';

  @override
  String get authVerificationErrorPinLocked =>
      'Zu viele Versuche. Tippe auf Erneut senden, um einen neuen Code zu bekommen.';

  @override
  String get authVerificationErrorPinFailed =>
      'Wir konnten diesen Code nicht verifizieren. Bitte versuch es erneut.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Die Code-Eingabe ist gerade nicht verfügbar. Tippe auf den Link in deiner E-Mail oder sende erneut, um einen neuen zu bekommen.';

  @override
  String get shareSheetSave => 'Speichern';

  @override
  String get shareSheetRemoveFromSaved => 'Lesezeichen entfernen';

  @override
  String get shareSheetSaveToGallery => 'In Galerie speichern';

  @override
  String get shareSheetSaveWithWatermark => 'Mit Wasserzeichen speichern';

  @override
  String get dmVideoUnavailable => 'Video konnte nicht geöffnet werden';

  @override
  String get dmVideoSent => 'Video gesendet';

  @override
  String get dmVideoSendFailed => 'Video konnte nicht gesendet werden';

  @override
  String get dmVideoSendConnectionLost =>
      'Deine Verbindung ist beim Senden abgebrochen. Versuch es nochmal.';

  @override
  String get dmDraftSendConnectionLost =>
      'Deine Verbindung ist beim Senden des Entwurfs abgebrochen. Versuch es nochmal.';

  @override
  String get dmVideoSendServerError =>
      'Unser Server hat gehakt. Versuch es gleich nochmal.';

  @override
  String get dmDraftSendServerError =>
      'Unser Server hat beim Senden des Entwurfs gehakt. Versuch es gleich nochmal.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Dieses Video ist zu groß zum Senden. Wähl eins unter $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip aus deiner Mediathek';

  @override
  String get dmAttachVideoFromGallery => 'Video aus deiner Galerie';

  @override
  String get dmAttachDraftFromLibrary => 'Entwurf aus deiner Mediathek';

  @override
  String get dmDraftPickerTitle => 'Entwurf hinzufügen';

  @override
  String get dmComposerShowEmoji => 'Emojis anzeigen';

  @override
  String get dmComposerShowKeyboard => 'Tastatur anzeigen';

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
  String get dmAttachRecordVideo => 'Video aufnehmen';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Entwurf';

  @override
  String get dmAttachSticker => 'Sticker hinzufügen';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle =>
      'Die andere Person kann nutzen, was du schickst';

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
      'Wir prüfen, ob der Clip mit Divine gedreht wurde…';

  @override
  String get dmClipNotVerified =>
      'Wir konnten nicht bestätigen, dass das mit der Divine-Kamera gedreht wurde, deshalb landet es nicht in deinen Clips.';

  @override
  String get dmClipCheckUnavailable =>
      'Der Clip lässt sich gerade nicht prüfen. Versuch es gleich nochmal.';

  @override
  String get dmPendingVideoWaiting => 'Warten…';

  @override
  String get dmPendingVideoPreparing => 'Wird vorbereitet…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Wird hochgeladen: $percent';
  }

  @override
  String get dmPendingVideoSending => 'Wird gesendet…';

  @override
  String get dmPendingVideoRemove => 'Entfernen';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Video wird gesendet, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics =>
      'Video konnte nicht gesendet werden';

  @override
  String get dmClipNotVerifiedWarning =>
      'Wir konnten nicht bestätigen, dass der Clip mit der Divine-Kamera gedreht wurde, deshalb kann die andere Person ihn nicht zu ihren Clips hinzufügen.';

  @override
  String get dmClipSendAnyway => 'Trotzdem senden';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Ein Clip konnte nicht bestätigt werden. Öffne den Chat, um ihn trotzdem zu senden.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clip noch nicht gesendet';

  @override
  String get dmAttachReuseNotice =>
      'Was du schickst, kann die andere Person zu ihren Clips hinzufügen und posten. Du wirst dabei genannt.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$sent von $total Clips gesendet. Der Rest ging nicht raus.',
      one: '$sent von $total Clip gesendet. Der Rest ging nicht raus.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Video speichern';

  @override
  String get shareSheetAddToClips => 'Zu Clips hinzufügen';

  @override
  String get shareSheetNameClipTitle => 'Diesen Clip benennen';

  @override
  String get shareSheetNameClipSubtitle =>
      'Wähle einen Namen, den du in deiner Bibliothek wiedererkennst.';

  @override
  String get shareSheetClipTitleLabel => 'Clip-Titel';

  @override
  String get shareSheetSaveClip => 'Clip speichern';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '„$title“ in Clips gespeichert';
  }

  @override
  String get shareSheetUntitledClip => 'Clip ohne Titel';

  @override
  String get shareSheetAddToClipsFailed => 'Konnte nicht zu Clips hinzufügen';

  @override
  String get remixBlockedByCreator => 'Diese Person erlaubt keine Remixe.';

  @override
  String get remixConsentCheckFailed =>
      'Wir konnten nicht prüfen, ob dieses Video remixt werden darf. Versuch es noch mal.';

  @override
  String get remixStartFailed =>
      'Wir konnten den Remix nicht starten. Versuch es noch mal.';

  @override
  String get remixNoCameraProofTitle => 'Kamera-Nachweis fehlt';

  @override
  String get remixNoCameraProofBody =>
      'Wir haben keinen C2PA-Nachweis gefunden, dass dieses Video mit der Divine-Kamera gedreht wurde. Ohne diesen Nachweis kannst du es nicht remixen oder zu deinen Clips hinzufügen.';

  @override
  String get libraryClipNoCameraProof =>
      'Wir haben keinen C2PA-Nachweis gefunden, dass dieser Clip mit der Divine-Kamera gedreht wurde. Ohne diesen Nachweis kannst du ihn nicht verwenden. Er bleibt in deiner Bibliothek.';

  @override
  String get libraryClipsNoCameraProof =>
      'Bei einigen dieser Clips haben wir keinen C2PA-Nachweis gefunden, dass sie mit der Divine-Kamera gedreht wurden. Wir haben sie aus deiner Auswahl genommen. Sie bleiben in deiner Bibliothek.';

  @override
  String get remixSettingSaveFailed =>
      'Deine Remix-Einstellung konnte nicht aktualisiert werden. Versuch es noch mal.';

  @override
  String get remixSettingAllowTitle =>
      'Anderen erlauben, meine Videos zu remixen';

  @override
  String get remixSettingAllowSubtitle =>
      'Andere können deine Videos als Clips in ihren eigenen Posts verwenden.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Nutzt einen Clip von $name';
  }

  @override
  String get metadataRemixAction => 'Remixen';

  @override
  String get remixWebAppNudge => 'Remixen geht in der Divine-App.';

  @override
  String get remixWebGetTheApp => 'App holen';

  @override
  String get metadataRemixesLabel => 'Remixe';

  @override
  String get metadataReportRemix => 'Diesen Remix melden';

  @override
  String get shareSheetAddToList => 'Zur Liste hinzufügen';

  @override
  String get shareSheetCopy => 'Kopieren';

  @override
  String get shareSheetShareVia => 'Teilen via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Event-JSON';

  @override
  String get shareSheetEventId => 'Event-ID';

  @override
  String get shareSheetMoreActions => 'Weitere Aktionen';

  @override
  String get shareSheetCrosspost => 'Crossposten';

  @override
  String get crosspostSheetTitle => 'Dieses Video crossposten';

  @override
  String get crosspostSheetSubtitle =>
      'Schick es an deine verbundenen Plattformen. Das Posten kann ein paar Minuten dauern.';

  @override
  String get crosspostStarted =>
      'Dein Video wird im Hintergrund auf den anderen Plattformen veröffentlicht.';

  @override
  String get crosspostSubmit => 'Crossposten';

  @override
  String get crosspostStatusQueued => 'In Warteschlange';

  @override
  String get crosspostStatusUploading => 'Wird hochgeladen';

  @override
  String get crosspostStatusProcessing => 'Wird verarbeitet';

  @override
  String get crosspostStatusPosted => 'Veröffentlicht';

  @override
  String get crosspostStatusFailed => 'Fehlgeschlagen';

  @override
  String get crosspostStatusSkipped => 'Übersprungen';

  @override
  String get crosspostStatusNeedsReauth => 'Neu verbinden nötig';

  @override
  String get crosspostViewPost => 'Beitrag ansehen';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Verbinde $platform in den Crossposting-Einstellungen neu, um weiter zu posten.';
  }

  @override
  String get crosspostReconnect => 'Neu verbinden';

  @override
  String get crosspostErrorNotOwner =>
      'Nur deine eigenen Videos können gecrosspostet werden.';

  @override
  String get crosspostErrorNotEligible =>
      'Dieses Video ist nicht zum Crossposten geeignet.';

  @override
  String get crosspostErrorNotConnected =>
      'Diese Plattform ist nicht verbunden.';

  @override
  String get crosspostErrorUnauthorized =>
      'Verbinde dein Konto neu und versuch es dann erneut.';

  @override
  String get crosspostErrorNetwork =>
      'Der Crossposter ist nicht erreichbar. Versuch es gleich noch mal.';

  @override
  String get crosspostFailedGeneric => 'Crosspost fehlgeschlagen.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Läuft noch. Du kannst das hier schließen – das Posten geht im Hintergrund weiter.';

  @override
  String get crosspostDone => 'Fertig';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'In Aufnahmen gespeichert';

  @override
  String get watermarkDownloadShare => 'Teilen';

  @override
  String get watermarkDownloadDone => 'Fertig';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Fotozugriff erforderlich';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Um Videos zu speichern, erlaube den Fotozugriff in den Einstellungen.';

  @override
  String get watermarkDownloadOpenSettings => 'Einstellungen öffnen';

  @override
  String get watermarkDownloadNotNow => 'Nicht jetzt';

  @override
  String get watermarkDownloadFailed => 'Download fehlgeschlagen';

  @override
  String get watermarkDownloadDismiss => 'Schließen';

  @override
  String get watermarkDownloadStageDownloading => 'Video wird heruntergeladen';

  @override
  String get watermarkDownloadStageWatermarking =>
      'Wasserzeichen wird hinzugefügt';

  @override
  String get watermarkDownloadStageSaving => 'Speichern in Aufnahmen';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Video wird aus dem Netzwerk geladen...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Divine-Wasserzeichen wird angewendet...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Video mit Wasserzeichen wird in deinen Aufnahmen gespeichert...';

  @override
  String get instagramStoryShareOpening => 'Instagram wird geöffnet';

  @override
  String get instagramStoryShareFailed => 'Teilen auf Instagram fehlgeschlagen';

  @override
  String get shareMenuBookmarks => 'Lesezeichen';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count Follow-Sets verfügbar';
  }

  @override
  String get peopleListsAddToList => 'Zur Liste hinzufügen';

  @override
  String get peopleListsEmptyTitle => 'Noch keine Listen';

  @override
  String get peopleListsEmptySubtitle =>
      'Erstelle eine Liste, um Personen zu gruppieren.';

  @override
  String get peopleListsNewListTitle => 'Neue Liste';

  @override
  String get peopleListsRouteTitle => 'Personenliste';

  @override
  String get peopleListsListNameLabel => 'Listenname';

  @override
  String get peopleListsListNameHint => 'Enge Freunde';

  @override
  String get peopleListsCreateButton => 'Erstellen';

  @override
  String get peopleListsAddPeopleTitle => 'Personen hinzufügen';

  @override
  String get peopleListsAddPeopleTooltip => 'Personen hinzufügen';

  @override
  String get peopleListsAddPeopleSemanticLabel =>
      'Personen zur Liste hinzufügen';

  @override
  String get peopleListsListNotFoundTitle => 'Liste nicht gefunden';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Liste nicht gefunden. Sie wurde möglicherweise gelöscht.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Diese Liste wurde möglicherweise gelöscht.';

  @override
  String get peopleListsNoPeopleTitle => 'Keine Personen in dieser Liste';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'Füge Personen hinzu, um loszulegen';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Noch keine Videos';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Videos von Listenmitgliedern erscheinen hier';

  @override
  String get peopleListsFailedToLoadVideos =>
      'Videos konnten nicht geladen werden';

  @override
  String get peopleListsVideoNotAvailable => 'Video nicht verfügbar';

  @override
  String get peopleListsErrorLoadingVideos => 'Fehler beim Laden der Videos';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Keine Personen zum Hinzufügen verfügbar.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Zu $name hinzufügen';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Personen konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get peopleListsAddPeopleRetry => 'Erneut versuchen';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count Listen',
      one: 'In 1 Liste',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Sie werden aus dieser Liste entfernt.';

  @override
  String get peopleListsRemove => 'Entfernen';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name aus Liste entfernt';
  }

  @override
  String get peopleListsUndo => 'Rückgängig';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profil von $name. Gedrückt halten zum Entfernen.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Profil von $name anzeigen';
  }

  @override
  String get shareMenuEditVideo => 'Video bearbeiten';

  @override
  String get shareMenuDeleteVideo => 'Video löschen';

  @override
  String shareMenuVideoCount(int count) {
    return '$count Videos';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Dadurch wird dieses Video dauerhaft aus Divine gelöscht. Es kann weiterhin in Nostr-Clients von Drittanbietern erscheinen, die andere Relays verwenden.';

  @override
  String get shareMenuCancel => 'Abbrechen';

  @override
  String get shareMenuDelete => 'Löschen';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Löschen ist noch nicht bereit. Versuch es gleich noch einmal.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Du kannst nur deine eigenen Videos löschen.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Melde dich erneut an und versuch es nochmal.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Die Löschanfrage konnte nicht signiert werden. Versuch es nochmal.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Das Relay hat diese Löschanfrage nicht angenommen. Versuch es gleich noch einmal.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Das Relay war nicht erreichbar. Prüfe deine Verbindung und versuch es erneut.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Gelöscht. Nicht alle Relays haben bestätigt, es kann also noch in anderen Apps auftauchen.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Dieses Video konnte nicht gelöscht werden. Versuch es nochmal.';

  @override
  String get shareMenuUpdate => 'Aktualisieren';

  @override
  String get shareMenuChangeCover => 'Cover ändern';

  @override
  String get shareMenuVideoUpdated => 'Video erfolgreich aktualisiert';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitwirkenden-Einladungen wurden nicht gesendet.',
      one: '1 Mitwirkenden-Einladung wurde nicht gesendet.',
    );
    return 'Video aktualisiert, aber $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Melde dich neu an und versuch es dann nochmal.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Dieses Video hat keine abspielbare Quelle und kann nicht bearbeitet werden.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Die Änderung konnte nicht signiert werden. Versuch es nochmal.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Das Relay hat die Änderung nicht angenommen. Versuch es gleich nochmal.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Dieses Video wurde auf einem anderen Gerät geändert und hat jetzt zu viele Tags oder Mitwirkende. Öffne es noch mal und entferne ein paar.';

  @override
  String get videoUpdateErrorGeneric =>
      'Dieses Video konnte nicht aktualisiert werden. Versuch es nochmal.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Video löschen?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Video wird entfernt…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video gelöscht.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video gelöscht. Es kann etwas dauern, bis es überall verschwindet.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video gelöscht. Einige Kopien sind möglicherweise noch verfügbar.';

  @override
  String get authSessionExpired =>
      'Deine Sitzung ist abgelaufen. Bitte melde dich erneut an.';

  @override
  String get authAccountRestoreFailed =>
      'Wir konnten dieses Konto auf diesem Gerät nicht entsperren. Melde dich erneut an.';

  @override
  String get authSignInFailed =>
      'Anmeldung fehlgeschlagen. Bitte versuch es nochmal.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Web-Authentifizierung wird im sicheren Modus nicht unterstützt. Bitte nutze die mobile App für sichere Schlüsselverwaltung.';

  @override
  String get webAuthEnterBunkerUri => 'Bitte gib eine Bunker-URI ein';

  @override
  String get webAuthConnectTitle => 'Mit Divine verbinden';

  @override
  String get webAuthChooseMethod =>
      'Wähle deine bevorzugte Nostr-Authentifizierungsmethode';

  @override
  String get webAuthBrowserExtension => 'Browser-Erweiterung';

  @override
  String get webAuthRecommended => 'EMPFOHLEN';

  @override
  String get webAuthNsecBunker => 'nsec-Bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Mit einem Remote-Signer verbinden';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Aus Zwischenablage einfügen';

  @override
  String get webAuthConnectToBunker => 'Mit Bunker verbinden';

  @override
  String get webAuthNewToNostr => 'Neu bei Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Installiere eine Browser-Erweiterung wie Alby oder nos2x für das einfachste Erlebnis oder nutze nsec-Bunker für sicheres Remote-Signing.';

  @override
  String get soundsTitle => 'Sounds';

  @override
  String get soundsSearchHint => 'Sounds suchen...';

  @override
  String get soundsSearchResults => 'Suchergebnisse';

  @override
  String get soundsNoSoundsFound => 'Keine Sounds gefunden';

  @override
  String get soundsNoSoundsFoundDescription =>
      'Versuch einen anderen Suchbegriff';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sounds gefunden',
      one: '$count Sound gefunden',
      zero: 'Keine Sounds gefunden',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'In Sounds gespeichert';

  @override
  String get soundsAlreadySavedToLibrary => 'Bereits in Sounds';

  @override
  String get soundsSavedEmptyTitle => 'Noch keine gespeicherten Sounds';

  @override
  String get soundsSavedEmptyDescription =>
      'Öffne den Sound eines Videos und tippe auf Speichern, um ihn hier zu behalten.';

  @override
  String get soundsAddSound => 'Sound hinzufügen';

  @override
  String get soundsAddSoundHint => 'Datei importieren oder selbst aufnehmen';

  @override
  String get soundsAddSharePublicly => 'Öffentlich teilen';

  @override
  String get soundsAddPromptDescription =>
      'Wähle eine Audiodatei oder nimm einen Sound auf. Behalte ihn privat in Meine Sounds oder teile ihn, damit alle auf Divine ihn verwenden können.';

  @override
  String get soundsRecordAction => 'Sound aufnehmen';

  @override
  String get soundsRecordAgainAction => 'Neu aufnehmen';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Aufnahme $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Erlaube den Mikrofonzugriff, um einen Sound aufzunehmen.';

  @override
  String get soundsRecordFailed =>
      'Die Aufnahme hat nicht geklappt. Versuch es erneut.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Gib deinem Sound einen Titel, um ihn zu teilen.';

  @override
  String get soundsShareCoverLabel => 'Cover';

  @override
  String get soundsShareCoverDescription =>
      'Optional. Alle sehen es neben deinem Sound, wenn sie einen auswählen.';

  @override
  String get soundsShareCoverAdd => 'Cover hinzufügen';

  @override
  String get soundsShareCoverReplace => 'Ersetzen';

  @override
  String get soundsShareCoverRemove => 'Cover entfernen';

  @override
  String get soundsShareCoverSheetTitle => 'Sound-Cover';

  @override
  String get soundsImportUnsupportedFormat =>
      'Dieser Dateityp wird nicht unterstützt. Probier MP3, M4A, AAC, WAV oder FLAC.';

  @override
  String get soundsImportUnreadable =>
      'Diese Audiodatei konnte nicht gelesen werden.';

  @override
  String get soundsAddSilent =>
      'In diesem Sound ist nichts zu hören, deshalb kann er nicht hinzugefügt werden.';

  @override
  String get soundsImportAccountChanged =>
      'Du hast das Konto gewechselt, deshalb wurde der Sound nicht hinzugefügt.';

  @override
  String get soundsRemoveSavedSound => 'Sound entfernen';

  @override
  String get savedSoundSaveAction => 'Speichern';

  @override
  String get savedSoundPausePreviewAction => 'Vorschau pausieren';

  @override
  String get savedSoundResumePreviewAction => 'Vorschau fortsetzen';

  @override
  String get savedSoundDetailsSheetTitle => 'Sound-Details';

  @override
  String get savedSoundRemoveConfirmTitle => 'Diesen Sound entfernen?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Er verschwindet aus deiner Bibliothek. Du kannst ihn jederzeit aus einem Video wieder speichern.';

  @override
  String get soundsRemovedFromLibrary => 'Aus Sounds entfernt';

  @override
  String get soundsSaveFailed =>
      'Der Sound konnte nicht gespeichert werden. Versuch es erneut.';

  @override
  String get soundsRemoveFailed =>
      'Der Sound konnte nicht entfernt werden. Versuch es erneut.';

  @override
  String get soundSyncStatusFailed =>
      'Deine Sounds konnten nicht synchronisiert werden. Wir versuchen es erneut.';

  @override
  String get soundSyncStatusLocked =>
      'Deine synchronisierte Bibliothek lässt sich auf diesem Gerät nicht entsperren.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Weitere Optionen';

  @override
  String profileBlockedUser(String name) {
    return '$name blockiert';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name entsperrt';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$name entfolgt';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Deine Videos konnten nicht geladen werden';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Videos konnten nicht geladen werden';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Prüf deine Verbindung und versuch es noch mal.';

  @override
  String get profileVideosLoadFailedRetry => 'Erneut versuchen';

  @override
  String get profileFeedLoadMoreError =>
      'Weitere Videos konnten nicht geladen werden. Zieh nach unten zum Aktualisieren.';

  @override
  String get notificationsTabAll => 'Alle';

  @override
  String get notificationsTabLikes => 'Likes';

  @override
  String get notificationsTabComments => 'Kommentare';

  @override
  String get notificationsTabFollows => 'Follower';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad =>
      'Benachrichtigungen konnten nicht geladen werden';

  @override
  String get notificationsRetry => 'Erneut versuchen';

  @override
  String get notificationsRefreshError =>
      'Aktualisierung fehlgeschlagen – Vorhandenes wird angezeigt';

  @override
  String get notificationsUnreadPrefix => 'Ungelesene Benachrichtigung';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesene Benachrichtigungen',
      one: '1 ungelesene Benachrichtigung',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Profil von $displayName öffnen';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Profile öffnen';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Videovorschaubild für $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Videovorschaubild';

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
  String get notificationsVideoUnavailable => 'Video nicht verfügbar';

  @override
  String get feedFailedToLoadVideos => 'Videos konnten nicht geladen werden';

  @override
  String get feedRetry => 'Erneut versuchen';

  @override
  String get feedNoFollowedUsers =>
      'Keine abonnierten Nutzer.\nFolge jemandem, um hier seine Videos zu sehen.';

  @override
  String get feedModeForYou => 'Für dich';

  @override
  String get feedModeNew => 'Neu';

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
  String get feedModeFollowing => 'Abonniert';

  @override
  String get feedModeClassics => 'Klassiker';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Feed-Modus: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Urheber des Videos: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar des Urhebers';

  @override
  String get userAvatarLabel => 'Avatar';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar von $name';
  }

  @override
  String get feedFilteredTitle => 'Keine Videos mehr übrig';

  @override
  String get feedHiddenCamera =>
      'Du siehst nur Videos, bei denen wir bestätigen konnten, dass sie mit einer Kamera aufgenommen wurden. Hier war das nicht möglich.';

  @override
  String get feedHiddenHost =>
      'Du siehst nur Videos, die Divine hostet. Diese Videos werden woanders gehostet.';

  @override
  String get feedHiddenShape =>
      'Du siehst nur quadratische Videos. Diese haben ein anderes Format.';

  @override
  String get feedHiddenLabels =>
      'Inhalts- und Sicherheitsfilter haben hier Videos ausgeblendet.';

  @override
  String get feedHiddenBlocked =>
      'Blockierungen oder Stummschaltungen haben hier Videos ausgeblendet.';

  @override
  String get feedHiddenUnavailable =>
      'Diese Videos sind nicht mehr verfügbar oder lassen sich auf diesem Gerät nicht abspielen. Probier einen anderen Feed.';

  @override
  String get feedReviewSettings => 'Einstellungen prüfen';

  @override
  String get feedForYouEmpty =>
      'Dein Für-dich-Feed ist leer.\nEntdecke Videos und folge Creator:innen, um ihn zu personalisieren.';

  @override
  String get feedFollowingNothingNew =>
      'Nichts Neues von Personen, denen du folgst.\nFinde weitere Creator:innen, die dir gefallen, und folge ihnen.';

  @override
  String get feedFollowingAllSeen =>
      'Du bist auf dem neuesten Stand.\nDu hast alle Videos von Personen gesehen, denen du folgst.';

  @override
  String get feedFollowingShowSeen => 'Nochmal ansehen';

  @override
  String get feedLatestEmpty =>
      'Noch keine neuen Videos.\nSchau bald wieder vorbei.';

  @override
  String get feedClassicEmpty =>
      'Noch keine Klassiker.\nSchau bald wieder vorbei.';

  @override
  String get feedExploreVideos => 'Videos entdecken';

  @override
  String get feedLoadingMore => 'Weitere Videos werden geladen …';

  @override
  String get feedRefreshed => 'Feed aktualisiert';

  @override
  String get uploadUploadingVideo => 'Video wird hochgeladen';

  @override
  String get postPublishConfirmationTitle => 'In deinem Profil veröffentlicht';

  @override
  String get postPublishConfirmationView => 'Anzeigen';

  @override
  String get postPublishConfirmationShare => 'Teilen';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Vorschaubild des Videos, das du gerade veröffentlicht hast';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Diesen Loop auch auf $platforms posten?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Einmal posten, auch auf $platform auftauchen.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Geht automatisch an $platforms.';
  }

  @override
  String get userSearchNoResults => 'Keine Nutzer gefunden';

  @override
  String get userPickerFilterByNameHint => 'Nach Namen filtern...';

  @override
  String get userPickerSearchByNameHint => 'Nach Namen suchen...';

  @override
  String get userPickerClearSearchSemantics => 'Suche löschen';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name bereits hinzugefügt';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '$name auswählen';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '$name entfernen';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Deine Crew ist da draußen';

  @override
  String get userPickerEmptyFollowListBody =>
      'Folge Leuten, die zu dir passen. Wenn sie zurückfolgen, könnt ihr zusammenarbeiten.';

  @override
  String get userPickerGoBack => 'Zurück';

  @override
  String get userPickerTypeNameToSearch => 'Name zum Suchen eingeben';

  @override
  String get userPickerUnavailable =>
      'Die Nutzersuche ist nicht verfügbar. Bitte versuche es später erneut.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Suche fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get forgotPasswordTitle => 'Passwort zurücksetzen';

  @override
  String get forgotPasswordDescription =>
      'Gib deine E-Mail-Adresse ein, und wir schicken dir einen Link zum Passwort-Zurücksetzen.';

  @override
  String get forgotPasswordEmailLabel => 'E-Mail-Adresse';

  @override
  String get forgotPasswordCancel => 'Abbrechen';

  @override
  String get forgotPasswordSendLink => 'Reset-Link per E-Mail senden';

  @override
  String get ageVerificationContentWarning => 'Inhaltswarnung';

  @override
  String get ageVerificationTitle => 'Altersverifizierung';

  @override
  String get ageVerificationAdultDescription =>
      'Dieser Inhalt wurde als potenziell für Erwachsene markiert. Du musst 18 Jahre oder älter sein, um ihn zu sehen.';

  @override
  String get ageVerificationCreationDescription =>
      'Um die Kamera zu nutzen und Inhalte zu erstellen, musst du mindestens 16 Jahre alt sein.';

  @override
  String get ageVerificationAdultQuestion => 'Bist du 18 Jahre oder älter?';

  @override
  String get ageVerificationCreationQuestion => 'Bist du 16 Jahre oder älter?';

  @override
  String get ageVerificationNo => 'Nein';

  @override
  String get ageVerificationYes => 'Ja';

  @override
  String get navHome => 'Start';

  @override
  String get navExplore => 'Entdecken';

  @override
  String get navInbox => 'Posteingang';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'Melden eines Bugs';

  @override
  String get navMyProfile => 'Mein Profil';

  @override
  String get navNotifications => 'Benachrichtigungen';

  @override
  String get navOpenCamera => 'Kamera öffnen';

  @override
  String get navExploreClassics => 'Klassiker';

  @override
  String get navExploreTrending => 'Angesagt';

  @override
  String get navExploreForYou => 'Für dich';

  @override
  String get navExploreLists => 'Listen';

  @override
  String get routeErrorTitle => 'Fehler';

  @override
  String get routeInvalidHashtag => 'Ungültiger Hashtag';

  @override
  String get routeInvalidConversationId => 'Ungültige Konversations-ID';

  @override
  String get routeInvalidRequestId => 'Ungültige Anfrage-ID';

  @override
  String get routeInvalidListId => 'Ungültige Listen-ID';

  @override
  String get routeInvalidUserId => 'Ungültige Nutzer-ID';

  @override
  String get routeInvalidVideoId => 'Ungültige Video-ID';

  @override
  String get routeInvalidSoundId => 'Ungültige Sound-ID';

  @override
  String get routeInvalidQuestion => 'Ungültiger Fragen-Link';

  @override
  String get routeInvalidCategory => 'Ungültige Kategorie';

  @override
  String get routeNoVideosToDisplay => 'Keine Videos zum Anzeigen';

  @override
  String get routeGoHome => 'Zur Startseite';

  @override
  String get routeInvalidProfileId => 'Ungültige Profil-ID';

  @override
  String get routeUnknownPath => 'Diese Seite gibt es in der App nicht.';

  @override
  String get routeDefaultListName => 'Liste';

  @override
  String get supportTitle => 'Support-Center';

  @override
  String get supportContactSupport => 'Support kontaktieren';

  @override
  String get supportAppealEmailSubject =>
      'Einspruch gegen die Kontoentscheidung';

  @override
  String get supportAppealEmailBody =>
      'Bitte überprüft die Entscheidung zu meinem Konto.\n\nMein Benutzername (optional)\n\nWas passiert ist';

  @override
  String get supportContactSupportSubtitle =>
      'Konversation starten oder vergangene Nachrichten ansehen';

  @override
  String get supportReportBug => 'Bug melden';

  @override
  String get supportReportBugSubtitle => 'Technische Probleme mit der App';

  @override
  String get supportRequestFeature => 'Feature wünschen';

  @override
  String get supportRequestFeatureSubtitle =>
      'Eine Verbesserung oder ein neues Feature vorschlagen';

  @override
  String get supportSaveLogs => 'Logs speichern';

  @override
  String get supportSaveLogsSubtitle =>
      'Logs als Datei exportieren, um sie manuell zu senden';

  @override
  String get supportClearLogs => 'Logs löschen';

  @override
  String get supportClearLogsSubtitle =>
      'Erfasste Logs löschen und neu anfangen';

  @override
  String get supportClearLogsConfirmTitle => 'Erfasste Logs löschen?';

  @override
  String get supportClearLogsConfirmButton => 'Löschen';

  @override
  String get supportLogsCleared => 'Logs gelöscht';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Häufige Fragen & Antworten';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Eltern und Jugendliche beim Aufbau gesunder Online-Gewohnheiten unterstützen';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'Wie wir Konten je nach Alter behandeln';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Mehr über Verifizierung und Authentizität erfahren';

  @override
  String get supportLoginRequired =>
      'Melde dich an, um den Support zu kontaktieren';

  @override
  String get supportExportingLogs => 'Logs werden exportiert...';

  @override
  String get supportExportLogsFailed => 'Logs konnten nicht exportiert werden';

  @override
  String get supportNoLogsToExport =>
      'Noch keine Logs — sie beginnen bei jedem App-Start neu. Stell das Problem nach und komm dann zurück, ohne die App neu zu starten.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logs übergeben. Schau in der App nach, mit der du sie geteilt hast.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Logs gespeichert unter $path';
  }

  @override
  String get supportRevealLogsAction => 'Im Ordner anzeigen';

  @override
  String get supportCouldNotOpenMessages =>
      'Support-Nachrichten konnten nicht geöffnet werden';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageName konnte nicht geöffnet werden';
  }

  @override
  String get reportWhyReporting => 'Warum meldest du diesen Inhalt?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine reagiert innerhalb von 24 Stunden auf Inhaltsmeldungen, indem der Inhalt entfernt und der Nutzer, der den problematischen Inhalt bereitgestellt hat, ausgeschlossen wird.';

  @override
  String get reportPrivateNotice =>
      'Diese Meldung geht privat an das Moderationsteam von Divine. Sie wird nicht veröffentlicht.';

  @override
  String get reportIncludeMessageTitle => 'Diese Nachricht mitsenden';

  @override
  String get reportIncludeMessageDescription =>
      'Das Moderationsteam von Divine bekommt sie zu sehen. Sie bleibt privat und wird nicht veröffentlicht.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Diese Nachricht ist zu lang, um sie mitzusenden. Entferne den Haken bei „$optionTitle“ und versuch es nochmal.';
  }

  @override
  String get reportDetailsTooLong =>
      'Deine Details sind zu lang, um sie zu senden. Kürze sie und versuch es nochmal.';

  @override
  String get reportBlockUser => 'Diesen Nutzer blockieren';

  @override
  String get reportCancel => 'Abbrechen';

  @override
  String get reportSubmit => 'Melden';

  @override
  String get reportSelectReason =>
      'Bitte wähl einen Grund für die Meldung dieses Inhalts';

  @override
  String get reportOtherRequiresDetails =>
      'Bitte beschreib das Problem, wenn du „Sonstiges“ wählst';

  @override
  String get reportDetailsRequired => 'Bitte beschreib das Problem';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Nur Text – Fotos und GIFs können hier nicht angehängt werden.';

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
  String get reportReasonSpam => 'Spam oder unerwünschte Inhalte';

  @override
  String get reportReasonSpamSubtitle =>
      'Unerwünschte oder sich wiederholende Inhalte';

  @override
  String get reportReasonImpersonation => 'Identitätsmissbrauch';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Gibt sich als jemand anderes aus';

  @override
  String get reportReasonHarassment => 'Belästigung, Mobbing oder Drohungen';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Schädliche und unerwünschte Antworten oder Erwähnungen';

  @override
  String get reportReasonViolence => 'Gewalttätige oder extremistische Inhalte';

  @override
  String get reportReasonViolenceSubtitle =>
      'Gewalttätige, extremistische oder schädliche Inhalte';

  @override
  String get reportReasonSexualContent => 'Sexuelle oder Erwachseneninhalte';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nacktheit, Porno oder explizite Inhalte';

  @override
  String get reportReasonCopyright => 'Urheberrechtsverletzung';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Unbefugte Nutzung von geistigem Eigentum';

  @override
  String get reportReasonFalseInfo => 'Falschinformationen';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Irreführende oder falsche Behauptungen';

  @override
  String get reportReasonChildSafety => 'Verstoß gegen den Kinderschutz';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Allgemeine Bedenken zur Sicherheit von Minderjährigen';

  @override
  String get reportReasonCsam => 'Sexueller Kindesmissbrauch';

  @override
  String get reportReasonCsamSubtitle =>
      'Inhalte, die sexuellen Missbrauch von Minderjährigen darstellen';

  @override
  String get reportReasonUnderageUser => 'Nutzer scheint unter 16 zu sein';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Kontoinhaber scheint minderjährig zu sein';

  @override
  String get reportReasonAiGenerated => 'KI-generierter Inhalt';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Mutmaßlich KI-generierte Inhalte';

  @override
  String get reportReasonOther => 'Andere Richtlinienverletzung';

  @override
  String get reportReasonOtherSubtitle =>
      'Verstöße, die oben nicht aufgeführt sind';

  @override
  String get reportFailed =>
      'Inhalt konnte nicht gemeldet werden. Bitte versuch es nochmal.';

  @override
  String get reportReceivedTitle => 'Meldung gespeichert';

  @override
  String get reportReceivedThankYou =>
      'Danke, dass du hilfst, Divine sicher zu halten.';

  @override
  String get reportReceivedReviewNotice =>
      'Wir senden sie automatisch, sobald du verbunden bist. Unser Team prüft deine Meldung und ergreift entsprechende Maßnahmen. Du erhältst möglicherweise Updates per Direktnachricht.';

  @override
  String get reportContactModeration => 'Moderationsteam anschreiben';

  @override
  String get reportLearnMoreAt => 'Mehr erfahren unter';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Schließen';

  @override
  String listVideoCount(int count) {
    return '$count Videos';
  }

  @override
  String listByAuthor(String name) {
    return 'von $name';
  }

  @override
  String get listDone => 'Fertig';

  @override
  String get listErrorLoading => 'Fehler beim Laden der Listen';

  @override
  String get listCreateNewList => 'Neue Liste erstellen';

  @override
  String get listTypeSheetTitle => 'Neue Liste';

  @override
  String get listTypeVideoList => 'Videoliste';

  @override
  String get listTypePeopleList => 'Personenliste';

  @override
  String get listNewPeopleList => 'Neue Personenliste';

  @override
  String get listNameLabel => 'Listenname';

  @override
  String get listDescriptionLabel => 'Beschreibung (optional)';

  @override
  String get listPrivateListSubtitle =>
      'Videos bleiben privat. Name, Beschreibung, Tags und Cover bleiben sichtbar.';

  @override
  String get listVisibilityPublic => 'Öffentlich';

  @override
  String get listVisibilityPrivate => 'Privat';

  @override
  String get profileListsEmpty =>
      'Noch keine Listen. Leg eine an für die Loops, die zusammengehören.';

  @override
  String get seriesCoverLabel => 'Cover';

  @override
  String get seriesCoverPickerTitle => 'Cover auswählen';

  @override
  String get seriesEditInfoAction => 'Serieninfo bearbeiten';

  @override
  String get seriesNameLabel => 'Serienname';

  @override
  String get seriesMakePublicSubtitle => 'Lass andere diese Serie sehen';

  @override
  String get seriesSaveVideoAction => 'Als ein Video speichern';

  @override
  String get seriesSaveVideoBody =>
      'Alle deine Folgen hintereinander, in einem Video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Gerade sind nur $available von $total Folgen verfügbar. Die anderen fehlen im Video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Folgen werden heruntergeladen: $done von $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Deine Folgen werden zusammengefügt';

  @override
  String get seriesSaveVideoKeepOpen => 'Lass Divine offen, bis es fertig ist.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Es konnten nicht alle Folgen heruntergeladen werden. Prüf deine Verbindung und versuch es noch mal.';

  @override
  String get seriesSaveVideoFailed =>
      'Deine Serie konnte nicht als ein Video gespeichert werden. Versuch es noch mal.';

  @override
  String get seriesEditVideoAction => 'Vor dem Speichern bearbeiten';

  @override
  String get seriesEditVideoPreparing => 'Deine Folgen werden vorbereitet';

  @override
  String get seriesEditVideoFailed =>
      'Deine Serie konnte nicht im Editor geöffnet werden. Versuch es noch mal.';

  @override
  String get seriesDeleteAction => 'Serie löschen';

  @override
  String get seriesDeleteConfirmTitle => 'Serie löschen?';

  @override
  String get seriesDeleteConfirmBody =>
      'Dadurch wird die Serie von den Relays entfernt. Videos in der Serie werden nicht gelöscht.';

  @override
  String get seriesDeleteFailed => 'Serie konnte nicht gelöscht werden';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Beim Speichern wird dein gewähltes Cover entfernt. Nur du kannst die Episodenliste sehen. Name, Beschreibung und Tags bleiben sichtbar.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Beim Speichern wird dein gewähltes Cover entfernt. Die Episodenliste wird verschlüsselt, sodass nur du sie sehen kannst. Name, Beschreibung und Tags bleiben sichtbar, und bereits geteilte Kopien können bestehen bleiben.';

  @override
  String get seriesEditTitle => 'Serie bearbeiten';

  @override
  String get listEditTitle => 'Liste bearbeiten';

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
  String get listShareButton => 'Teilen';

  @override
  String get listManageButton => 'Verwalten';

  @override
  String get peopleListsManagePeopleButton => 'Personen verwalten';

  @override
  String get listShareFailed =>
      'Liste konnte nicht geteilt werden. Versuch es nochmal.';

  @override
  String get listSave => 'Speichern';

  @override
  String get listContinue => 'Weiter';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Liste konnte nicht aktualisiert werden. Versuch es nochmal.';

  @override
  String get listMakePrivateTitle => 'Diese Liste privat machen?';

  @override
  String get listMakePrivateWarning =>
      'Die Videos werden verschlüsselt, sodass nur du sie sehen kannst. Name, Beschreibung, Tags und Cover bleiben sichtbar, und bereits geteilte Kopien können bestehen bleiben.';

  @override
  String get listMakePublicTitle => 'Diese Liste öffentlich machen?';

  @override
  String get listMakePublicWarning =>
      'Alle mit dem Link können diese Liste und ihre Videos sehen.';

  @override
  String listShareSubject(String name) {
    return '$name auf Divine';
  }

  @override
  String get listCreate => 'Erstellen';

  @override
  String get listCreateFailed => 'Liste konnte nicht erstellt werden';

  @override
  String get keyManagementTitle => 'Nostr-Schlüssel';

  @override
  String get keyManagementWhatAreKeys => 'Was sind Nostr-Schlüssel?';

  @override
  String get keyManagementExplanation =>
      'Deine Nostr-Identität ist ein kryptografisches Schlüsselpaar:\n\n• Dein Public Key (npub) ist wie dein Benutzername — teil ihn gerne\n• Dein Private Key (nsec) ist wie dein Passwort — halt ihn geheim!\n\nDein nsec erlaubt dir, auf dein Konto in jeder Nostr-App zuzugreifen.';

  @override
  String get keyManagementImportTitle => 'Bestehenden Schlüssel importieren';

  @override
  String get keyManagementImportSubtitle =>
      'Du hast schon ein Nostr-Konto? Füg deinen Private Key (nsec) ein, um hier darauf zuzugreifen.';

  @override
  String get keyManagementImportButton => 'Schlüssel importieren';

  @override
  String get keyManagementImportWarning =>
      'Damit wird dein aktueller Schlüssel ersetzt!';

  @override
  String get keyManagementBackupTitle => 'Schlüssel sichern';

  @override
  String get keyManagementBackupSubtitle =>
      'Sichere deinen Private Key (nsec), um dein Konto in anderen Nostr-Apps zu nutzen.';

  @override
  String get keyManagementCopyNsec => 'Meinen Private Key (nsec) kopieren';

  @override
  String get keyManagementNeverShare =>
      'Teile deinen nsec niemals mit jemandem!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Dein Schlüssel liegt beim Login-Dienst von Divine, nicht auf diesem Gerät. Bestätige dein Passwort, dann holen wir ihn für dich.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Dein Schlüssel wird beim Login-Dienst von Divine aufbewahrt. Gib dein Konto-Passwort ein, dann holen wir ihn.';

  @override
  String get keyManagementKeycastCopyKey => 'Schlüssel kopieren';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Dein Gerät hat das Kopieren blockiert, dein Schlüssel ist also nicht in der Zwischenablage gelandet.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Das Passwort stimmt nicht. Versuch es noch einmal.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Zu viele Versuche. Schließ das und fang neu an.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Zu viele Schlüssel-Anfragen. Warte ein paar Minuten und versuch es erneut.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Deine Sitzung ist abgelaufen. Melde dich erneut an, um deinen Schlüssel zu kopieren.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Bestätige deine E-Mail-Adresse, bevor du deinen Schlüssel kopierst.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine verwaltet die Schlüssel dieses Kontos, daher können sie hier nicht kopiert werden.';

  @override
  String get keyManagementKeycastNoKey =>
      'Für dieses Konto ist kein Schlüssel hinterlegt.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Der Login-Dienst war nicht erreichbar. Bitte versuch es nochmal.';

  @override
  String get keyManagementRestrictedTitle =>
      'Deine Schlüssel werden von Divine verwaltet';

  @override
  String get keyManagementRestrictedBody =>
      'Zur Sicherheit deines Kontos sind Schlüssel-Backup und der Import eines anderen Schlüssels hier nicht verfügbar.';

  @override
  String get keyManagementPasteKey => 'Bitte füg deinen Private Key ein';

  @override
  String get keyManagementInvalidFormat =>
      'Ungültiges Schlüsselformat. Muss mit \"nsec1\" beginnen';

  @override
  String get keyManagementConfirmImportTitle => 'Diesen Schlüssel importieren?';

  @override
  String get keyManagementConfirmImportBody =>
      'Damit wird deine aktuelle Identität durch die importierte ersetzt.\n\nDein aktueller Schlüssel geht verloren, wenn du ihn nicht vorher gesichert hast.';

  @override
  String get keyManagementImportConfirm => 'Importieren';

  @override
  String get keyManagementImportSuccess => 'Schlüssel erfolgreich importiert!';

  @override
  String get keyManagementImportFailed =>
      'Schlüssel konnte nicht importiert werden. Bitte versuch es nochmal.';

  @override
  String get keyManagementExportSuccess =>
      'Private Key in die Zwischenablage kopiert!\n\nBewahre ihn sicher auf.';

  @override
  String get keyManagementExportFailed =>
      'Schlüssel konnte nicht exportiert werden. Bitte versuch es nochmal.';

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
  String get keyManagementYourPublicKeyLabel => 'Dein Public Key (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Public Key kopieren';

  @override
  String get keyManagementPublicKeyCopied => 'Public Key kopiert';

  @override
  String get saveOriginalSavedToCameraRoll => 'In Aufnahmen gespeichert';

  @override
  String get saveOriginalShare => 'Teilen';

  @override
  String get saveOriginalDone => 'Fertig';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Fotozugriff erforderlich';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Um Videos zu speichern, erlaube den Fotozugriff in den Einstellungen.';

  @override
  String get saveOriginalOpenSettings => 'Einstellungen öffnen';

  @override
  String get saveOriginalNotNow => 'Nicht jetzt';

  @override
  String get saveOriginalDownloadFailed => 'Download fehlgeschlagen';

  @override
  String get saveOriginalDismiss => 'Schließen';

  @override
  String get saveOriginalDownloadingVideo => 'Video wird heruntergeladen';

  @override
  String get saveOriginalSavingToCameraRoll => 'Speichern in Aufnahmen';

  @override
  String get saveOriginalFetchingVideo =>
      'Video wird aus dem Netzwerk geladen...';

  @override
  String get saveOriginalSavingVideo =>
      'Original-Video wird in deinen Aufnahmen gespeichert...';

  @override
  String get soundTitle => 'Sound';

  @override
  String get soundOriginalSound => 'Originalton';

  @override
  String get soundSourceVideo => 'Quellvideo';

  @override
  String get soundNoVideosYet => 'Noch keine Videos';

  @override
  String get soundBeFirstToUse =>
      'Sei die/der Erste, die/der diesen Sound nutzt!';

  @override
  String get soundFailedToLoadVideos => 'Videos konnten nicht geladen werden';

  @override
  String get soundRetry => 'Erneut versuchen';

  @override
  String get soundVideosUnavailable => 'Videos nicht verfügbar';

  @override
  String get soundCouldNotLoadDetails =>
      'Video-Details konnten nicht geladen werden';

  @override
  String get soundPreview => 'Vorschau';

  @override
  String get soundStop => 'Stopp';

  @override
  String get soundUseSound => 'Sound verwenden';

  @override
  String get soundNoVideoCount => 'Noch keine Videos';

  @override
  String get soundOneVideo => '1 Video';

  @override
  String soundVideoCount(int count) {
    return '$count Videos';
  }

  @override
  String get soundUnableToPreview =>
      'Vorschau nicht möglich — kein Audio verfügbar';

  @override
  String get soundPreviewFailed =>
      'Vorschau-Wiedergabe fehlgeschlagen. Bitte versuch es nochmal.';

  @override
  String get soundViewSource => 'Quelle ansehen';

  @override
  String get soundCreditEdited => 'bearbeitet';

  @override
  String get soundCloseTooltip => 'Schließen';

  @override
  String get legalTitle => 'Rechtliches';

  @override
  String get legalTermsOfService => 'Nutzungsbedingungen';

  @override
  String get legalTermsOfServiceSubtitle => 'Nutzungsbedingungen';

  @override
  String get legalPrivacyPolicy => 'Datenschutzrichtlinie';

  @override
  String get legalPrivacyPolicySubtitle => 'Wie wir mit deinen Daten umgehen';

  @override
  String get legalSafetyStandards => 'Sicherheitsstandards';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Community-Richtlinien und Sicherheit';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Urheberrechts- und Takedown-Richtlinie';

  @override
  String get legalOpenSourceLicenses => 'Open-Source-Lizenzen';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Angaben zu Drittanbieter-Paketen';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageName konnte nicht geöffnet werden';
  }

  @override
  String get categoryAction => 'Action';

  @override
  String get categoryAdventure => 'Abenteuer';

  @override
  String get categoryAnimals => 'Tiere';

  @override
  String get categoryAnimation => 'Animation';

  @override
  String get categoryArchitecture => 'Architektur';

  @override
  String get categoryArt => 'Kunst';

  @override
  String get categoryAutomotive => 'Autos';

  @override
  String get categoryAwardShow => 'Preisverleihung';

  @override
  String get categoryAwards => 'Auszeichnungen';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Basketball';

  @override
  String get categoryBeauty => 'Beauty';

  @override
  String get categoryBeverage => 'Getränke';

  @override
  String get categoryCars => 'Autos';

  @override
  String get categoryCelebration => 'Feier';

  @override
  String get categoryCelebrities => 'Promis';

  @override
  String get categoryCelebrity => 'Promi';

  @override
  String get categoryCityscape => 'Stadtbild';

  @override
  String get categoryComedy => 'Comedy';

  @override
  String get categoryConcert => 'Konzert';

  @override
  String get categoryCooking => 'Kochen';

  @override
  String get categoryCostume => 'Kostüm';

  @override
  String get categoryCrafts => 'Basteln';

  @override
  String get categoryCrime => 'Krimi';

  @override
  String get categoryCulture => 'Kultur';

  @override
  String get categoryDance => 'Tanz';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Bildung';

  @override
  String get categoryEmotional => 'Emotional';

  @override
  String get categoryEmotions => 'Emotionen';

  @override
  String get categoryEntertainment => 'Unterhaltung';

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
  String get categoryFood => 'Essen';

  @override
  String get categoryFootball => 'American Football';

  @override
  String get categoryFurniture => 'Möbel';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Körperpflege';

  @override
  String get categoryGuitar => 'Gitarre';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Gesundheit';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Urlaub';

  @override
  String get categoryHome => 'Zuhause';

  @override
  String get categoryHomeImprovement => 'Heimwerken';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Krankenhaus';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Inneneinrichtung';

  @override
  String get categoryInterview => 'Interview';

  @override
  String get categoryKids => 'Kinder';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryMagic => 'Magie';

  @override
  String get categoryMakeup => 'Make-up';

  @override
  String get categoryMedical => 'Medizin';

  @override
  String get categoryMusic => 'Musik';

  @override
  String get categoryMystery => 'Mystery';

  @override
  String get categoryNature => 'Natur';

  @override
  String get categoryNews => 'News';

  @override
  String get categoryOutdoor => 'Outdoor';

  @override
  String get categoryParty => 'Party';

  @override
  String get categoryPeople => 'Menschen';

  @override
  String get categoryPerformance => 'Performance';

  @override
  String get categoryPets => 'Haustiere';

  @override
  String get categoryPolitics => 'Politik';

  @override
  String get categoryPrank => 'Streich';

  @override
  String get categoryPranks => 'Streiche';

  @override
  String get categoryRealityShow => 'Reality-Show';

  @override
  String get categoryRelationship => 'Beziehung';

  @override
  String get categoryRelationships => 'Beziehungen';

  @override
  String get categoryRomance => 'Romantik';

  @override
  String get categorySchool => 'Schule';

  @override
  String get categoryScienceFiction => 'Science-Fiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categorySkateboarding => 'Skateboarding';

  @override
  String get categorySkincare => 'Hautpflege';

  @override
  String get categorySoccer => 'Fußball';

  @override
  String get categorySocialGathering => 'Gesellschaft';

  @override
  String get categorySocialMedia => 'Social Media';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talkshow';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Technologie';

  @override
  String get categoryTelevision => 'Fernsehen';

  @override
  String get categoryToys => 'Spielzeug';

  @override
  String get categoryTransportation => 'Verkehr';

  @override
  String get categoryTravel => 'Reisen';

  @override
  String get categoryUrban => 'Urban';

  @override
  String get categoryViolence => 'Gewalt';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Wrestling';

  @override
  String get profileSetupUploadStaged =>
      'Hochgeladen – tippe auf Speichern, um zu übernehmen';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName blockiert';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName entblockt';
  }

  @override
  String get inboxRemovedConversation => 'Unterhaltung entfernt';

  @override
  String get inboxRestorePausedTitle =>
      'Einige Chats sind noch nicht wiederhergestellt';

  @override
  String get conversationRestorePausedTitle =>
      'Dieser Chat ist noch nicht vollständig wiederhergestellt';

  @override
  String get inboxRestoreRetryAction => 'Erneut versuchen';

  @override
  String get inboxRestoringMessages =>
      'Deine Nachrichten werden wiederhergestellt…';

  @override
  String get inboxEmptyTitle => 'Noch keine Nachrichten';

  @override
  String get inboxEmptySubtitle => 'Der + Button beißt nicht.';

  @override
  String get inboxLoadErrorTitle => 'Nachrichten konnten nicht geladen werden';

  @override
  String get inboxLoadErrorSubtitle =>
      'Prüf deine Verbindung und versuch es nochmal.';

  @override
  String get inboxFilterAll => 'Alle';

  @override
  String get inboxFilterUnread => 'Ungelesen';

  @override
  String get dmBlockedThreadTitle => 'Du hast dieses Konto blockiert';

  @override
  String get dmBlockedThreadBody =>
      'Nachrichten bleiben hier, damit du sie lesen oder einen Screenshot machen kannst. Hebe die Blockierung auf, um zu antworten.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Du hast $name blockiert';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du hast hier $count Personen blockiert',
      one: 'Du hast hier 1 Person blockiert',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Nachrichten bleiben hier, damit du sie lesen oder einen Screenshot machen kannst. Hebe die Blockierung im jeweiligen Profil auf, um zu antworten.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Was sie schreiben, ist hier ausgeblendet. Was du sendest, sehen sie weiterhin.',
      one: 'Was diese Person schreibt, ist hier ausgeblendet. Was du sendest, sieht sie weiterhin.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Neuen Chat ohne sie starten',
      one: 'Neuer Chat ohne diese Person',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Ausgeblendete Nachricht';

  @override
  String get dmHiddenMessageShowAction => 'Anzeigen';

  @override
  String get dmUnresolvedThreadTitle =>
      'Diese Unterhaltung konnte nicht geladen werden';

  @override
  String get dmUnresolvedThreadBody =>
      'Geh zurück und öffne sie erneut. Du kannst antworten, sobald sie geladen ist.';

  @override
  String get inboxFilterBlocked => 'Blockiert';

  @override
  String get inboxBlockedEmptyTitle => 'Keine blockierten Chats';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Konten, die du blockierst, erscheinen hier.';

  @override
  String get inboxBlockedNoMessages => 'Keine Nachrichten';

  @override
  String get inboxUnreadEmptyTitle => 'Du bist auf dem Laufenden';

  @override
  String get inboxUnreadEmptySubtitle =>
      'Gerade keine ungelesenen Nachrichten.';

  @override
  String get inboxSearchHint => 'Nachrichten durchsuchen';

  @override
  String get inboxSupportRowTitle => 'Divine-Moderation';

  @override
  String get inboxSupportRowSubtitle =>
      'Bugs, Moderation, Kontofragen — wir hören zu.';

  @override
  String get inboxSearchEmptyTitle => 'Keine Treffer';

  @override
  String get inboxSearchEmptySubtitle =>
      'Versuch einen anderen Namen oder ein anderes Wort.';

  @override
  String inboxActionReport(String displayName) {
    return '$displayName melden';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '$displayName blockieren';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '$displayName entblocken';
  }

  @override
  String get inboxActionRemove => 'Unterhaltung entfernen';

  @override
  String get inboxRemoveConfirmTitle => 'Unterhaltung entfernen?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Dadurch wird deine Unterhaltung mit $displayName aus deinem Posteingang entfernt. Wenn dir diese Person wieder schreibt, beginnt eine neue Unterhaltung.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Entfernen';

  @override
  String get inboxCollabInviteCardTitle => 'Einladung zur Zusammenarbeit';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video ohne Titel';

  @override
  String get clickableTextViewVideoLink => 'Video ansehen';

  @override
  String get messageExternalLinkDialogTitle => 'Externen Link öffnen?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Dieser Link führt zu einer externen Website und ist möglicherweise nicht sicher:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Öffnen';

  @override
  String get inboxCollabInviteCoPostButton => 'Mitposten';

  @override
  String get inboxCollabInviteNotMineButton => 'Nicht meins';

  @override
  String get inboxCollabInvitePreviewTitle => 'Einladung zum Mitposten';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Einladung zum Mitposten von $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Mitposten fügt dieses Video als Zusammenarbeit zu deiner Timeline hinzu.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Angenommen';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignoriert';

  @override
  String get inboxCollabInviteAcceptError =>
      'Annahme fehlgeschlagen. Erneut versuchen.';

  @override
  String get inboxCollabInviteSentStatus => 'Einladung gesendet';

  @override
  String get inboxSharedVideoPreview => 'Hat ein Video geteilt';

  @override
  String get inboxFileMessageFile => 'Datei';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable => 'Divine kann das noch nicht öffnen.';

  @override
  String get inboxFilePreviewFile => 'Hat eine Datei gesendet';

  @override
  String get inboxFilePreviewPhoto => 'Hat ein Foto gesendet';

  @override
  String get inboxFilePreviewVideo => 'Hat ein Video gesendet';

  @override
  String get inboxFilePreviewAudio => 'Hat eine Audionachricht gesendet';

  @override
  String get inboxVoiceMessageLabel => 'Sprachnachricht';

  @override
  String get inboxVoiceMessagePlay => 'Sprachnachricht abspielen';

  @override
  String get inboxVoiceMessagePause => 'Sprachnachricht pausieren';

  @override
  String get inboxVoiceMessageLoading => 'Sprachnachricht wird geladen';

  @override
  String get inboxVoiceMessagePosition => 'Position in der Sprachnachricht';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position von $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Die Sprachnachricht konnte nicht geladen werden. Tippe auf Abspielen, um es erneut zu versuchen.';

  @override
  String get inboxVoiceMessageGone =>
      'Diese Sprachnachricht ist nicht mehr verfügbar.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Diese Sprachnachricht kann hier nicht abgespielt werden.';

  @override
  String get inboxConversationCollabInvitePreview =>
      'Einladung zur Zusammenarbeit';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Du wurdest eingeladen, an $title mitzuarbeiten: $url\n\nÖffne Divine, um sie zu prüfen und anzunehmen.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Du wurdest eingeladen, an einem Video mitzuarbeiten: $url\n\nÖffne Divine, um sie zu prüfen und anzunehmen.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitwirkenden-Einladungen wurden nicht gesendet.',
      one: '1 Mitwirkenden-Einladung wurde nicht gesendet.',
    );
    return 'Video gepostet, aber $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Wir konnten nicht erkennen, mit wem diese Unterhaltung ist. Öffne sie noch mal aus deinem Postfach.';

  @override
  String get dmSendBlockedMessage =>
      'Du kannst nur offiziellen Divine-Konten schreiben';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Diese Unterhaltung liest niemand. Schreib stattdessen an Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage => 'Für alle löschen hat nicht geklappt.';

  @override
  String get dmDeleteRefusedDetails =>
      'Einige Personen können diese Nachricht möglicherweise noch sehen.';

  @override
  String get dmRetiredThreadClosedTitle =>
      'Diese Unterhaltung ist geschlossen.';

  @override
  String get dmFormerModerationAccountName => 'Ehemaliges Moderationskonto';

  @override
  String get dmNoteToSelfName => 'Ich';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Dieser Hinweis von Divine Moderation kann nicht entfernt werden.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Wir haben Divine Moderation auf ein neues Konto umgezogen. Dieses hier liest niemand mehr.';

  @override
  String get dmRetiredThreadOpenSupport => 'Divine Moderation schreiben';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Nachricht konnte nicht gesendet werden';

  @override
  String get dmResendFailedMessage => 'Konnte weiterhin nicht gesendet werden';

  @override
  String get dmSendFailedSubtitle =>
      'Sende sie jetzt erneut oder versuche es nicht mehr.';

  @override
  String get dmSendFailedRetry => 'Erneut versuchen';

  @override
  String get dmSendPartialMessage =>
      'Gesendet, aber nicht mit deinen anderen Geräten synchronisiert';

  @override
  String get dmConversationLoadError =>
      'Nachrichten konnten nicht geladen werden';

  @override
  String get dmConversationTyping => 'Tippt…';

  @override
  String get dmMessageInputHint => 'Sag was …';

  @override
  String get dmMessageBubbleSentHint => 'Gesendete Nachricht';

  @override
  String get dmMessageBubbleReceivedHint => 'Empfangene Nachricht';

  @override
  String get dmMessageBubbleLongPressHint => 'Nachrichtenaktionen';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Nachricht erneut senden oder löschen';

  @override
  String get dmMessageActionCopyText => 'Text kopieren';

  @override
  String get dmMessageActionCopyVideoUrl => 'Video-URL kopieren';

  @override
  String get dmMessageActionDeleteForEveryone => 'Für alle löschen';

  @override
  String get dmMessageActionReport => 'Melden';

  @override
  String get dmMessageActionRetrySend => 'Erneut senden';

  @override
  String get dmMessageActionCancelSend => 'Nicht mehr versuchen';

  @override
  String get dmReactionAddCustomA11yLabel => 'Eigene Emoji-Reaktion hinzufügen';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Nachricht an $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Dir selbst antworten…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Auf dieses Reel antworten';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Hat deine Frage beantwortet: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Du hast geantwortet: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Mit einem Video antworten';

  @override
  String get dmReelReplyViewChat => 'Chat ansehen';

  @override
  String get dmReelReplySentAnnouncement => 'Antwort gesendet';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Mit $emoji reagiert';
  }

  @override
  String get dmReelReplyFailed => 'Senden fehlgeschlagen';

  @override
  String get dmReelReplyUnverified => 'Senden nicht bestätigt';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Deine Reaktion: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name hat mit $emoji reagiert';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Reaktion wird gesendet: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Deine Reaktion $emoji konnte nicht gesendet werden. Doppelt tippen zum Wiederholen';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Reaktion wird wiederholt';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Entferne zuerst deine vorherige Reaktion, bevor du eine neue hinzufügst.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reaktionen';

  @override
  String get dmReactionsViewA11yLabel => 'Sehen, wer reagiert hat';

  @override
  String get dmReactionRemoveAction => 'Entfernen';

  @override
  String get dmReactionRetryAction => 'Erneut versuchen';

  @override
  String get dmFormatBold => 'Fett';

  @override
  String get dmFormatItalic => 'Kursiv';

  @override
  String get dmFormatStrikethrough => 'Durchgestrichen';

  @override
  String get dmFormatCode => 'Code';

  @override
  String get dmStatusFailed => 'Senden fehlgeschlagen';

  @override
  String get dmStatusNotSentToEveryone => 'Nicht an alle gesendet';

  @override
  String get dmStatusNotSent => 'Nicht gesendet';

  @override
  String get inboxConversationActionsSheetLabel => 'Unterhaltungsaktionen';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Unterhaltung mit $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Ungelesen, Unterhaltung mit $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Unterhaltungsaktionen anzeigen';

  @override
  String get exploreSearchHint => 'Suchen...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count Videos';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Abo konnte nicht aktualisiert werden. Bitte versuch es nochmal.';

  @override
  String get curatedListEmptyTitle => 'Keine Videos in dieser Liste';

  @override
  String get curatedListEmptySubtitle =>
      'Füg ein paar Videos hinzu, um loszulegen';

  @override
  String get curatedListLoadingVideos => 'Videos werden geladen...';

  @override
  String get curatedListFailedToLoad => 'Liste konnte nicht geladen werden';

  @override
  String get curatedListVideoNotAvailable => 'Video nicht verfügbar';

  @override
  String get curatedListActionsTooltip => 'Listenaktionen';

  @override
  String get curatedListDeleteConfirmTitle => 'Liste löschen?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Dadurch wird die Liste von den Relays entfernt. Videos in der Liste werden nicht gelöscht.';

  @override
  String get curatedListDeletedSnack => 'Liste gelöscht';

  @override
  String get curatedListDeleteFailed => 'Liste konnte nicht gelöscht werden';

  @override
  String get peopleListsActionsTooltip => 'Listenaktionen';

  @override
  String get listDeleteAction => 'Liste löschen';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Liste löschen?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Dadurch wird die Liste für alle entfernt. Die enthaltenen Personen werden nicht entfolgt.';

  @override
  String get peopleListsDeleteFailed => 'Liste konnte nicht gelöscht werden';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonSomethingWentWrong => 'Etwas ist schiefgelaufen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonBack => 'Zurück';

  @override
  String get commonReload => 'Neu laden';

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonNotNow => 'Nicht jetzt';

  @override
  String get commonLoading => 'Wird geladen';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Cover konnte nicht aktualisiert werden. Versuche es erneut.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Cover aktualisiert';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Ohne Content Credentials posten?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Wir konnten diesem Video keine Content Credentials hinzufügen. Neu generieren, um es erneut zu versuchen, oder so posten.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Content Credentials brauchen eine Internetverbindung.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Der Dienst für Inhaltsnachweise hat nicht geantwortet. Es liegt nicht an deiner Verbindung.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Neu generieren';

  @override
  String get videoMetadataC2paMissingSkip => 'Überspringen';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Keine Content Credentials in dieser Version';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Diese Divine-Version kann keine Content Credentials in deine Videos einbetten. Posten kannst du sie trotzdem wie gewohnt.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Installiere Divine über Zapstore oder Google Play, um Content Credentials hinzuzufügen.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Installiere Divine aus dem App Store, um Content Credentials hinzuzufügen.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animation nicht heruntergeladen';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Wir konnten die Animation für $names nicht herunterladen. Versuch es noch einmal oder mach mit der statischen Version weiter.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Statische Version nehmen';

  @override
  String get videoMetadataLooksMissingTitle => 'Effekt nicht heruntergeladen';

  @override
  String get videoMetadataLooksMissingBody =>
      'Wir konnten einen Effekt in diesem Video nicht herunterladen. Versuch es noch einmal oder mach ohne ihn weiter.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Ohne Effekt weitermachen';

  @override
  String get videoMetadataGenerationFailed => 'Generierung fehlgeschlagen';

  @override
  String get videoMetadataTags => 'Tags';

  @override
  String get videoMetadataExpiration => 'Verfallszeit';

  @override
  String get videoMetadataExpirationNotExpire => 'Läuft nicht ab';

  @override
  String get videoMetadataExpirationOneDay => '1 Tag';

  @override
  String get videoMetadataExpirationOneWeek => '1 Woche';

  @override
  String get videoMetadataExpirationOneMonth => '1 Monat';

  @override
  String get videoMetadataExpirationOneYear => '1 Jahr';

  @override
  String get videoMetadataExpirationOneDecade => '1 Jahrzehnt';

  @override
  String get videoMetadataContentWarnings => 'Inhaltswarnungen';

  @override
  String get videoEditorStickers => 'Sticker';

  @override
  String get trendingTitle => 'Im Trend';

  @override
  String get libraryDeleteConfirm => 'Löschen';

  @override
  String get libraryWebUnavailableHeadline =>
      'Mediathek ist in der mobilen App';

  @override
  String get libraryWebUnavailableDescription =>
      'Entwürfe und Clips werden auf deinem Gerät gespeichert. Öffne Divine auf dem Smartphone, um sie zu verwalten.';

  @override
  String get librarySeriesGuideTitle => 'So funktionieren Serien';

  @override
  String get librarySeriesIntro =>
      'In einer Serie fasst du deine Videos zusammen, damit andere sie der Reihe nach ansehen können.';

  @override
  String get librarySeriesVisibility =>
      'Name und Beschreibung deiner Serie sind schon öffentlich, bevor du die erste Folge hinzufügst.';

  @override
  String get librarySeriesAddHelp =>
      'Wähle deine veröffentlichten Videos in der Reihenfolge aus, in der sie laufen sollen. Wenn du ein Video in eine andere Serie verschiebst, fällt es aus der ersten heraus.';

  @override
  String get librarySeriesPostHelp =>
      'Wähle unter „Beitragsdetails“ eine Serie aus. Ein Entwurf wird erst zur Folge, wenn du ihn postest.';

  @override
  String get librarySeriesManageHelp =>
      'Tippe auf eine Serie, um ihre Details zu bearbeiten. Wenn du eine Folge aus einer Serie entfernst, bleibt das Video auf deinem Profil.';

  @override
  String get librarySeriesOrderHelp =>
      'Zieh an den sechs Punkten neben einer Folge, um sie zu verschieben. Tippe dann auf das Häkchen, um die Änderungen zu speichern. Das erste Video ist Folge 1.';

  @override
  String get librarySeriesSignIn =>
      'Melde dich an, um Serien zu erstellen und zu verwalten.';

  @override
  String get librarySeriesEdit => 'Serie bearbeiten';

  @override
  String get libraryNoDraftsForSeries =>
      'Keine Entwürfe zum Hinzufügen verfügbar';

  @override
  String get librarySeriesAddDrafts => 'Entwürfe hinzufügen';

  @override
  String get libraryTabDrafts => 'Entwürfe';

  @override
  String get libraryTabClips => 'Clips';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Von anderen';

  @override
  String get libraryScheduledSectionTitle => 'Geplant';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Geht raus $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Wartet auf Server';

  @override
  String get libraryScheduledBadgeFailed => 'Nicht rausgegangen';

  @override
  String get libraryScheduledBadgeUploading => 'Wird hochgeladen';

  @override
  String get libraryScheduledRemoteTitle => 'Auf einem anderen Gerät geplant';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Weitere Aktionen für $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Zeit ändern';

  @override
  String get libraryScheduledActionPublishNow => 'Jetzt posten';

  @override
  String get libraryScheduledActionRetry => 'Nochmal versuchen';

  @override
  String get libraryScheduledActionCancel => 'Post abbrechen';

  @override
  String get libraryScheduledCancelTitle => 'Diesen Post abbrechen?';

  @override
  String get libraryScheduledCancelMessage =>
      'Er landet wieder in deinen Entwürfen. Veröffentlicht wird nichts.';

  @override
  String get libraryScheduledCancelConfirm => 'Ja, abbrechen';

  @override
  String get libraryScheduledCancelKeep => 'Behalten';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Abgebrochen. Liegt wieder in deinen Entwürfen.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'Auf die neue Zeit verschoben.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Gepostet.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Wird nochmal versucht.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Zu spät – der ist schon raus.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Relay nicht erreichbar. Versuch es gleich nochmal.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Hat nicht geklappt. Versuch es nochmal.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Ausgewählte Clips löschen';

  @override
  String get libraryCloseSemanticLabel => 'Bibliothek schließen';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Clip-Auswahl beenden';

  @override
  String get librarySelectClipsSemanticLabel => 'Clips auswählen';

  @override
  String get libraryGridSizeLabel => 'Rastergröße';

  @override
  String get libraryDisplayOptionsLabel => 'Sortierung & Rastergröße';

  @override
  String get libraryMoreActionsSemanticLabel => 'Weitere Bibliotheksaktionen';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spalten',
      one: '1 Spalte',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Auswählen';

  @override
  String get librarySortNewestCreation => 'Neueste Aufnahme';

  @override
  String get librarySortOldestCreation => 'Älteste Aufnahme';

  @override
  String get librarySortLongestClip => 'Längster Clip';

  @override
  String get librarySortShortestClip => 'Kürzester Clip';

  @override
  String get librarySortSquareFirst => 'Quadratisch zuerst';

  @override
  String get librarySortVerticalFirst => 'Vertikal zuerst';

  @override
  String get libraryDeleteClipsWarning =>
      'Das kann nicht rückgängig gemacht werden.';

  @override
  String get libraryPreparingVideo => 'Video wird vorbereitet …';

  @override
  String libraryCreateVideo(int count) {
    return 'Video erstellen ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips',
      one: '1 Clip',
    );
    return '$_temp0 in $destination gespeichert';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount gespeichert, $failureCount fehlgeschlagen';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Speichern in $destination fehlgeschlagen';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination: Berechtigung verweigert';
  }

  @override
  String get libraryGalleryImportLabel => 'Clips aus deiner Galerie hinzufügen';

  @override
  String get libraryGalleryImportExplainerTitle => 'Hol deine Clips zurück';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Du kannst nur Clips zurückholen, die du mit der Divine-Kamera gedreht hast. Wir prüfen jeden zuerst per C2PA, damit nichts anderes in deinen Clips landet.';

  @override
  String get libraryGalleryImportExplainerButton => 'Clips auswählen';

  @override
  String get libraryGalleryImportTitle => 'Aus der Galerie hinzufügen';

  @override
  String get libraryGalleryImportItemWaiting => 'Wartet…';

  @override
  String get libraryGalleryImportItemChecking => 'Wird geprüft…';

  @override
  String get libraryGalleryImportItemAdded => 'Zu deinen Clips hinzugefügt';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Schon in deinen Clips';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Nicht als mit Divine gedreht bestätigt';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Gerade nicht prüfbar. Versuch es später nochmal.';

  @override
  String get libraryGalleryImportDone => 'Fertig';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Ausgewählte Clips in deiner Galerie speichern';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Clips wurden ohne ihren Nachweis gespeichert und können deshalb nicht zurück in deine Clips.',
      one: '1 Clip wurde ohne seinen Nachweis gespeichert und kann deshalb nicht zurück in deine Clips.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Details';

  @override
  String get libraryGallerySaveWarningTitle => 'Ohne Nachweis gespeichert';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Aus deiner Galerie kommen nur Clips zurück, die nachweisen, dass sie mit Divine gedreht wurden. Diese Clips wurden ohne diesen Nachweis gespeichert.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Der Nachweis konnte gerade nicht hinzugefügt werden, vielleicht weil du offline warst. Versuch es nochmal, um eine Kopie mit Nachweis zu speichern.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Stop-Motion-Clips bestehen aus Fotos, und die können keinen Nachweis tragen.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Diese Version von Divine kann Clips keinen Nachweis hinzufügen.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Dieser Clip hat keinen Nachweis, und Divine kann ihn nicht nachträglich hinzufügen.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Mit Nachweis gespeichert';

  @override
  String get libraryGallerySaveSigning =>
      'Deine Clips bekommen ihren Nachweis…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Clip $current von $total wird gespeichert…',
      one: 'Dein Clip wird gespeichert…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips gelöscht',
      one: '1 Clip gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Rückgängig';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Wird in $daysLeft Tagen automatisch gelöscht',
      one: 'Wird morgen automatisch gelöscht',
      zero: 'Wird heute automatisch gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts =>
      'Entwürfe konnten nicht geladen werden';

  @override
  String get libraryCouldNotLoadClips => 'Clips konnten nicht geladen werden';

  @override
  String get libraryOpenErrorDescription =>
      'Beim Öffnen deiner Mediathek ist etwas schiefgelaufen. Versuch es noch einmal.';

  @override
  String get libraryNoDraftsYetTitle => 'Noch keine Entwürfe';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Videos, die du als Entwurf speicherst, erscheinen hier';

  @override
  String get libraryNoSavedClipsTitle => 'Noch keine gespeicherten Clips';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Hier erscheinen die Clips von anderen, die du speicherst.';

  @override
  String get libraryNoClipsYetTitle => 'Noch keine Clips';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Deine aufgenommenen Videoclips erscheinen hier';

  @override
  String get libraryDraftDeletedSnackbar => 'Entwurf gelöscht';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'Entwurf konnte nicht gelöscht werden';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Entwurf dupliziert';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Entwurf konnte nicht dupliziert werden';

  @override
  String get libraryDraftInProgressBadge => 'In Arbeit';

  @override
  String get libraryDraftActionPost => 'Posten';

  @override
  String get libraryDraftActionEdit => 'Bearbeiten';

  @override
  String get libraryDraftActionDuplicate => 'Duplizieren';

  @override
  String get libraryDraftActionConvertToClip => 'In Clip umwandeln';

  @override
  String get libraryDraftConvertingToClip => 'Wird in einen Clip umgewandelt …';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Entwurf in Clip umgewandelt';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Entwurf konnte nicht umgewandelt werden';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Text und Sticker dieses Entwurfs konnten nicht vorbereitet werden. Öffne ihn im Editor und versuche es dann erneut.';

  @override
  String get libraryDraftActionShare => 'Entwurf teilen';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Bearbeitbaren Entwurf an $name senden?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Du teilst die Originalclips und den Bearbeitungsverlauf. Die andere Person kann herausgeschnittene Stellen sehen, ihre Kopie bearbeiten, posten oder zurückschicken.';

  @override
  String get libraryDraftShareFailed =>
      'Der Entwurf konnte nicht gesendet werden.';

  @override
  String get libraryDraftShareTooLarge => 'Der Entwurf ist zu groß zum Senden.';

  @override
  String get dmSharedDraft => 'Geteilter Entwurf';

  @override
  String get dmOpenDraft => 'Importieren und bearbeiten';

  @override
  String get dmDraftImportFailed =>
      'Der Entwurf konnte nicht importiert werden.';

  @override
  String get libraryDraftSent => 'Entwurf gesendet';

  @override
  String get libraryDraftActionDelete => 'Entwurf löschen';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (Kopie $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Entwurf löschen';

  @override
  String libraryDeleteDraftMessage(String title) {
    return '„$title“ wirklich löschen?';
  }

  @override
  String get libraryDeleteClipTitle => 'Clip löschen';

  @override
  String get libraryDeleteClipMessage => 'Diesen Clip wirklich löschen?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Der Clip kommt zuerst in den Papierkorb, du kannst ihn also noch wiederherstellen.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds Sek';
  }

  @override
  String get libraryRecordVideo => 'Video aufnehmen';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Videoclip, $duration Sekunden';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Archiviert. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Noch nicht in deiner Galerie. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'In deiner Galerie ohne Content Credentials. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Stop-Motion-Clip, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Ausgewählt, Nummer $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Nicht ausgewählt';

  @override
  String get videoClipSemanticHintDisabled => 'Deaktiviert';

  @override
  String get videoClipSemanticHintSelect => 'Tippen zum Auswählen';

  @override
  String get videoClipSemanticHintDeselect => 'Tippen zum Abwählen';

  @override
  String get videoClipSemanticHintPreview => 'Tippen für Vorschau';

  @override
  String get routerInvalidCreator => 'Ungültiger Ersteller';

  @override
  String get routerInvalidHashtagRoute => 'Ungültige Hashtag-Route';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Videos konnten nicht geladen werden';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Keine Videos in dieser Kategorie';

  @override
  String get categoryGallerySortOptionsLabel => 'Sortieroptionen für Kategorie';

  @override
  String get categoryGallerySortHot => 'Beliebt';

  @override
  String get categoryGallerySortNew => 'Neu';

  @override
  String get categoryGallerySortClassic => 'Klassiker';

  @override
  String get categoryGallerySortForYou => 'Für dich';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Kategorien konnten nicht geladen werden';

  @override
  String get categoriesNoCategoriesAvailable => 'Keine Kategorien verfügbar';

  @override
  String get notificationsEmptyTitle => 'Hier ist noch nichts los';

  @override
  String get notificationsEmptySubtitle =>
      'Sobald Leute mit deinen Inhalten interagieren, siehst du es hier';

  @override
  String get appsPermissionsTitle => 'Integrations-Berechtigungen';

  @override
  String get appsPermissionsRevoke => 'Widerrufen';

  @override
  String get appsPermissionsEmptyTitle =>
      'Keine gespeicherten Integrations-Berechtigungen';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Genehmigte Integrationen tauchen hier auf, sobald du eine Zugriffsfreigabe merkst.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName bittet um deine Freigabe';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Diese App fordert Zugriff über die geprüfte Sandbox von Divine an.';

  @override
  String get nostrAppPermissionOrigin => 'Herkunft';

  @override
  String get nostrAppPermissionMethod => 'Methode';

  @override
  String get nostrAppPermissionCapability => 'Funktion';

  @override
  String get nostrAppPermissionEventKind => 'Event-Kind';

  @override
  String get nostrAppPermissionAllow => 'Erlauben';

  @override
  String get appsDetailDefaultTitle => 'Integrierte App';

  @override
  String get appsDetailNotFoundTitle => 'Integration nicht gefunden';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Diese genehmigte Integration ist in Divine nicht mehr verfügbar.';

  @override
  String get appsDetailHowItWorksTitle => 'So funktioniert’s';

  @override
  String get appsDetailHowItWorksBody =>
      'Dies ist eine genehmigte Drittanbieter-App, die in Divine läuft. Divine gewährt dieser Integration nur geprüfte Funktionen und blockiert die Navigation außerhalb der genehmigten Ursprünge.';

  @override
  String get appsDetailAboutTitle => 'Über';

  @override
  String get appsDetailPrimaryOriginTitle => 'Primärer Ursprung';

  @override
  String get appsDetailApprovedOriginsTitle => 'Genehmigte Ursprünge';

  @override
  String get appsDetailCapabilitiesTitle => 'Verfügbare Funktionen';

  @override
  String get appsDetailAskBeforeTitle => 'Nachfragen vor';

  @override
  String get appsDetailOpenButton => 'Integration öffnen';

  @override
  String get appsDetailNoneDeclared => 'Noch nichts angegeben';

  @override
  String get appsDirectoryTitle => 'Integrierte Apps';

  @override
  String get appsDirectoryIntroTitle => 'Genehmigte Drittanbieter-Apps';

  @override
  String get appsDirectoryIntroBody =>
      'Genehmigte Drittanbieter-Apps, die in Divine laufen';

  @override
  String get appsDirectoryErrorTitle =>
      'Integrierte Apps konnten nicht geladen werden';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Zieh nach unten, um die genehmigten Integrationen erneut zu versuchen.';

  @override
  String get appsDirectoryEmptyTitle => 'Noch keine genehmigten Integrationen';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Genehmigte Drittanbieter-Apps erscheinen hier, sobald Divine sie hinzufügt.';

  @override
  String get appsDirectoryRefresh => 'Aktualisieren';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Integrierte Apps laufen in Divine Mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Genehmigte Integrationen sind vorerst nur auf dem Handy verfügbar.';

  @override
  String get appsSandboxUnavailableTitle => 'Integration nicht verfügbar';

  @override
  String get appsSandboxUnavailableBody =>
      'Öffne genehmigte Integrationen über den Tab „Integrierte Apps“, damit Divine die richtige Zugriffsrichtlinie anwenden kann.';

  @override
  String get appsSandboxLoadingTitle => 'Integration wird geladen';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Die genehmigte Integration wird vor dem Start geprüft.';

  @override
  String get appsSandboxBlockedTitle => 'Aus Sicherheitsgründen blockiert';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Diese Integration hat versucht, ihren genehmigten Ursprung zu verlassen.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Link zum Beitrag in die Zwischenablage kopiert';

  @override
  String get shareCopiedEventJson =>
      'Nostr-Event-JSON in die Zwischenablage kopiert';

  @override
  String get shareCopiedEventId =>
      'Nostr-Event-ID in die Zwischenablage kopiert';

  @override
  String get authHeroTaglineAuthentic => 'Echte Momente.';

  @override
  String get authHeroTaglineHuman => 'Menschliche Kreativität.';

  @override
  String get keyImportFailedToImport =>
      'Schlüssel konnte nicht importiert oder Bunker nicht verbunden werden';

  @override
  String get keyImportInvalidBunkerUrl => 'Ungültige Bunker-URL';

  @override
  String get keyImportInvalidFormat =>
      'Ungültiges Format. Verwende nsec…, hex, ncryptsec1… oder bunker://…';

  @override
  String get keyImportInvalidNsecFormat =>
      'Ungültiges nsec-Format. Sollte 63 Zeichen lang sein';

  @override
  String get keyImportKeyFieldLabel => 'Privater Schlüssel oder Bunker-URL';

  @override
  String get keyImportKeyRequired =>
      'Bitte gib deinen privaten Schlüssel oder deine Bunker-URL ein';

  @override
  String get keyImportPasswordRequired =>
      'Bitte gib das Passwort für diesen verschlüsselten Schlüssel ein';

  @override
  String get keyImportSecurityWarningBody =>
      'Teile deinen privaten Schlüssel niemals mit anderen. Dieser Schlüssel gibt vollen Zugriff auf deine Nostr-Identität.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Halte deinen privaten Schlüssel sicher!';

  @override
  String get keyImportSubtitle =>
      'Importiere deine bestehende Nostr-Identität mit deinem privaten Schlüssel oder einer Bunker-URL.';

  @override
  String get keyImportTitle => 'Importiere deine\nNostr-Identität';

  @override
  String get commentAuthorYouIndicator => 'Du';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Profil von $name ansehen';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Kommentar löschen';

  @override
  String get commentOptionsEditSemanticLabel => 'Kommentar bearbeiten';

  @override
  String get commentOptionsFlagContentLabel => 'Inhalt melden';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Diesen Inhalt melden';

  @override
  String get commentOptionsTitle => 'Optionen';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Wir arbeiten noch daran, alte Kommentare aus dem Archiv zu importieren. Sie sind noch nicht bereit.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Bearbeiten';

  @override
  String get commentsInputSemanticHint => 'Einen Kommentar hinzufügen';

  @override
  String get commentsInputSemanticHintEdit => 'Kommentar bearbeiten';

  @override
  String get commentsInputSemanticHintReply => 'Eine Antwort hinzufügen';

  @override
  String get commentsInputSemanticLabel => 'Kommentareingabe';

  @override
  String get commentsInputSemanticLabelEdit => 'Eingabe bearbeiten';

  @override
  String get commentsInputSemanticLabelReply => 'Antworteingabe';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Profil von $displayName ansehen';
  }

  @override
  String get classicsEmptyDescription => 'Das Klassiker-Archiv wird geladen';

  @override
  String get classicsEmptyTitle => 'Keine Klassiker gefunden';

  @override
  String get classicsErrorTitle => 'Klassiker konnten nicht geladen werden';

  @override
  String get classicsUnavailableDescription =>
      'Klassiker sind nur verfügbar, wenn du mit Funnelcake-Relays verbunden bist.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Wechsle in den Einstellungen zu einem Funnelcake-fähigen Relay, um auf das Klassiker-Archiv zuzugreifen.';

  @override
  String get classicsUnavailableTitle => 'Klassiker nicht verfügbar';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Sei der Erste, der ein Video mit diesem Hashtag postet!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Keine Videos für #$hashtag gefunden';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Das kann einen Moment dauern';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Videos zu #$hashtag werden geladen …';
  }

  @override
  String get hashtagInputHint => 'Hashtags hinzufügen … #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Schau später wieder für neue Inhalte vorbei';

  @override
  String get newDivinersTabEmptyTitle => 'Keine Videos unter „Neue Diviners“';

  @override
  String get latestVideosTabEmptyTitle => 'Keine Videos unter „Aktuell“';

  @override
  String get popularVideosContextTitle => 'Beliebte Videos';

  @override
  String get popularVideosEmptySubtitle =>
      'Schau später wieder für neue Inhalte vorbei';

  @override
  String get popularVideosEmptyTitle => 'Keine Videos unter „Beliebte Videos“';

  @override
  String get popularVideosErrorTitle =>
      'Trending-Videos konnten nicht geladen werden';

  @override
  String get popularVideosFeedSourceLabel => 'Quelle des Beliebt-Feeds';

  @override
  String get trendingHashtagsLoading => 'Hashtags werden geladen …';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Videos mit $hashtag ansehen';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Video-Autor: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Videobeschreibung: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divines Vision ist es, dir echte algorithmische Wahlfreiheit zu geben. Statt an einen einzigen Blackbox-Algorithmus gebunden zu sein, kannst du aus mehreren Empfehlungsansätzen wählen:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Chronologische Timeline von Creators, denen du folgst';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'So hast du die Kontrolle über deine Aufmerksamkeit, statt sie der Plattform zu überlassen. Du solltest wissen, wie dein Feed kuratiert wird, und die Möglichkeit haben, das jederzeit zu ändern.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Von der Community erstellte eigene Feeds zu Themen wie Musik, Comedy oder Kunst';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Personalisierter „Für dich“-Feed';

  @override
  String get forYouAlgorithmChoiceTitle => 'Dein Algorithmus, deine Wahl';

  @override
  String get forYouAlgorithmChoiceTrending => 'Angesagte und beliebte Inhalte';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Starkes Signal – du warst engagiert genug, um zu antworten';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine achtet darauf, wie du mit Inhalten interagierst, um zu verstehen, was dir gefällt. Jedes Mal, wenn du ein Video ansiehst, darauf reagierst, einen Kommentar hinterlässt oder es repostest, merkt sich das System das.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'So funktioniert’s';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Verschiedene Aktionen signalisieren unterschiedliches Interesse:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Wenn du noch keinen Verlauf aufgebaut hast, zeigen wir dir einen Mix aus aktuell Beliebtem und Angesagtem sowie neuen Uploads. Das ist ein guter Ausgangspunkt zum Entdecken.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Während du Inhalte ansiehst, likest und mit ihnen interagierst, werden die Empfehlungen nach und nach persönlicher. Mit der Zeit zeigt dein „Für dich“-Feed Videos von Creators, die du sonst vielleicht nie entdeckt hättest.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Neu bei Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Wir bauen ein offenes System, in dem Entwickler eigene Algorithmen umsetzen können und du wählst, welche du nutzt – oder ganz darauf verzichtest.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open Source & transparent';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Mittleres Signal – eine schnelle Art, Wertschätzung zu zeigen';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reaktionen';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Stärkstes Signal – mit deinen Followern zu teilen ist eine kraftvolle Empfehlung';

  @override
  String get forYouAlgorithmSubtitle =>
      'Angetrieben von Gorse, einer Open-Source-Empfehlungsmaschine';

  @override
  String get forYouAlgorithmTitle => 'Der Divine-Algorithmus';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Leichtes Signal – deutet auf grundlegendes Interesse hin';

  @override
  String get forYouEmptyDescription =>
      'Sieh dir ein paar Videos an und like sie, um personalisierte Empfehlungen zu erhalten.';

  @override
  String get forYouEmptyTitle => 'Noch keine Empfehlungen';

  @override
  String get forYouErrorTitle => 'Empfehlungen konnten nicht geladen werden';

  @override
  String get forYouUnavailableDescription =>
      'Personalisierte Empfehlungen erfordern eine Verbindung zu Funnelcake.';

  @override
  String get forYouUnavailableTitle => '„Für dich“ nicht verfügbar';

  @override
  String get inboxConversationOptionsLabel => 'Optionen';

  @override
  String get inboxConversationViewProfileButton => 'Profil ansehen';

  @override
  String get inboxMessageRequestsEmpty => 'Keine Nachrichtenanfragen';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nachrichtenanfragen, $count ungelesen',
      one: 'Nachrichtenanfragen, $count ungelesen',
      zero: 'Nachrichtenanfragen',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Nachrichtenanfragen';

  @override
  String get inboxMessagesTab => 'Nachrichten';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Nachrichtenanfrage von $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Hat eine Nachrichtenanfrage gesendet';

  @override
  String get inboxRequestsMarkAllRead => 'Alle Anfragen als gelesen markieren';

  @override
  String get inboxRequestsRemoveAll => 'Alle Anfragen entfernen';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Ablehnen und entfernen';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Anfrage von $displayName abgelehnt';
  }

  @override
  String get messageRequestLoadFailed =>
      'Diese Anfrage konnte nicht geladen werden.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count Follower';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count Videos';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Nachrichten',
      one: '1 Nachricht',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Nachrichten ansehen';

  @override
  String get messageRequestViewProfileButton => 'Profil ansehen';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName möchte dir schreiben und hat $messageText gesendet.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Diese Gruppe möchte dir schreiben und hat $messageText gesendet.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'In dieser Gruppe';

  @override
  String get deleteAccountAccountChanged =>
      'Du hast das Konto gewechselt, also wurde nichts gelöscht. Öffne das Löschen erneut für das Konto, das du entfernen willst.';

  @override
  String get deleteAccountConfirmDeletePrompt =>
      'Gib zur Bestätigung Folgendes ein:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Gib zur Bestätigung deinen Benutzernamen ein:';

  @override
  String get deleteAccountConfirmationHint => 'DELETE eingeben';

  @override
  String get deleteAccountConfirmationHintUsername => 'Benutzername eingeben';

  @override
  String get deleteAccountDeleteAllContentButton => 'Alle Inhalte löschen';

  @override
  String get accountDeletionRecoveryTitle => 'Dein Konto wird gelöscht';

  @override
  String get accountDeletionRecoveryBody =>
      'Wir konnten das Löschen deines Kontos nicht abschließen. Dein Benutzername ist für dich reserviert und kann noch zurückgeholt werden.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Benutzernamen zurückholen';

  @override
  String get accountDeletionProcessingBody =>
      'Das Löschen deines Kontos kann bis zu einem Tag dauern. Du kannst die App schließen oder währenddessen ein anderes Konto verwenden.';

  @override
  String get accountDeletionOverdueBody =>
      'Das Löschen deines Kontos dauert länger als erwartet. Kontaktiere den Support, dann schließen wir es ab.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Die Löschung eines anderen Kontos wird auf diesem Gerät noch bearbeitet. Warte, bis sie abgeschlossen ist, bevor du dieses Konto löschst.';

  @override
  String get accountDeletionCancellingBody =>
      'Wir brechen deine Löschung gerade ab. Schau nochmal nach, bevor du diesen Bildschirm verlässt.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Wir konnten deinen Benutzernamen noch nicht zurückholen. Prüfe deine Verbindung und versuch es erneut.';

  @override
  String get accountDeletionUsernameRestored =>
      'Dein Benutzername ist zurück. Dein Konto wurde nicht gelöscht.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Wir konnten den Status deiner Löschung nicht prüfen. Prüfe deine Verbindung und versuch es erneut.';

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
      'Die Kontolöschung ist gerade nicht verfügbar. Es wurde nichts gelöscht.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Wir konnten das Löschen deines Kontos nicht abschließen. Versuch es erneut.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Letzte Bestätigung';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Löschanfragen gesendet, aber deine Schlüssel wurden möglicherweise nicht vollständig von diesem Gerät entfernt. Gehe zu Einstellungen → Nostr-Schlüssel → Schlüssel entfernen, um es erneut zu versuchen.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Löschanfragen gesendet und du bist abgemeldet, aber einige lokale Daten konnten nicht von diesem Gerät entfernt werden.';

  @override
  String get deleteAccountPreparingDeletion => 'Löschung wird vorbereitet …';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total Events';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Dadurch wird der lokale Login für dieses Konto von diesem Gerät entfernt. Dein Divine-Konto oder deine Nostr-Identität werden nicht gelöscht.\n\nDeine Entwürfe und Clips bleiben für dieses Konto auf diesem Gerät gespeichert. Wenn dies dein letztes lokales Konto ist, gelangst du zurück zum Anmeldebildschirm.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Vom Gerät entfernen';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Dieses Konto von diesem Gerät entfernen?';

  @override
  String get deleteAccountReauthRequired =>
      'Melde dich erneut an, um dein Konto zu löschen. Es wurde noch nichts gelöscht.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Löschanfragen für deine Beiträge wurden gesendet, aber wir konnten dein Konto nicht vollständig löschen. Versuch es später noch mal.';

  @override
  String get deleteAccountSuccess =>
      'Dein Divine-Konto wurde gelöscht. Für deine Nostr-Beiträge wurden Löschanfragen gesendet, aber einige Relays, Clients oder Caches behalten möglicherweise Kopien.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Kontolöschung angefragt. Für einige vorhandene Beiträge konnte die Löschung nicht einzeln bestätigt werden.';

  @override
  String get deleteAccountWarningBody =>
      'Das sendet Löschanfragen für dein Konto und deine Inhalte, löscht dein Divine-Konto wenn möglich und meldet dich auf diesem Gerät ab. Einige Relays, Clients und Suchindizes behalten möglicherweise Kopien. Andere angemeldete Geräte bleiben aktiv, bis du dort die Schlüssel entfernst. Entwürfe und Clips, die auf diesem Gerät für dieses Konto gespeichert sind, werden gelöscht.';

  @override
  String get findPeopleNoContacts =>
      'Keine Kontakte gefunden.\nFolge Leuten, um sie hier zu sehen.';

  @override
  String get geoBlockedCityLabel => 'Stadt';

  @override
  String get geoBlockedCountryLabel => 'Land';

  @override
  String get geoBlockedDefaultReason =>
      'Dieser Dienst ist in deiner Region aufgrund lokaler Vorschriften nicht verfügbar.';

  @override
  String get geoBlockedLegalNotice =>
      'Wir respektieren deine lokalen Gesetze und Vorschriften. Diese Einschränkung basiert auf dem Standort deiner IP-Adresse.';

  @override
  String get geoBlockedRegionLabel => 'Region';

  @override
  String get geoBlockedTitle => 'Dienst nicht verfügbar';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Upload wird wiederholt …';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'In Entwürfen speichern';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'In Entwürfen gespeichert';

  @override
  String get uploadFailureSheetTitle => 'Upload fehlgeschlagen';

  @override
  String get uploadFailureSheetTryAgainButton => 'Erneut versuchen';

  @override
  String get videoEditorAudioImportAudio => 'Audio importieren';

  @override
  String get videoEditorAudioImportFailed => 'Audio-Import fehlgeschlagen.';

  @override
  String get publishErrorNotSignedIn =>
      'Melde dich an, um Videos zu veröffentlichen.';

  @override
  String get publishErrorNoRetry => 'Kein Upload zum Wiederholen.';

  @override
  String get publishErrorNoInternet =>
      'Keine Internetverbindung. Prüfe dein WLAN oder deine mobilen Daten und versuch es erneut.';

  @override
  String get publishErrorServerUnreachable =>
      'Server nicht erreichbar. Versuch es gleich noch einmal.';

  @override
  String get publishErrorTimeout =>
      'Zeitüberschreitung beim Upload. Versuch\'s mit einer stabileren Verbindung oder einem kleineren Video.';

  @override
  String get publishErrorTls =>
      'Sichere Verbindung fehlgeschlagen. Prüfe dein Netzwerk – öffentliches WLAN kann Uploads blockieren.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Der Medienserver ($serverName) ist nicht verfügbar. In den Einstellungen kannst du einen anderen auswählen.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Die Videodatei ist zu groß für den Server. Kürze sie oder verringere die Qualität.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Beim Medienserver ($serverName) ist ein interner Fehler aufgetreten. In den Einstellungen kannst du einen anderen auswählen.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Der Medienserver ($serverName) ist vorübergehend nicht erreichbar. Versuch\'s gleich noch einmal oder wähle in den Einstellungen einen anderen.';
  }

  @override
  String get publishErrorForbidden =>
      'Du hast keine Berechtigung, auf diesen Server hochzuladen.';

  @override
  String get publishErrorFileNotFound =>
      'Die Videodatei wurde nicht gefunden. Vielleicht wurde sie gelöscht. Nimm sie neu auf und versuch es erneut.';

  @override
  String get publishErrorLowStorage =>
      'Nicht genug Speicher auf deinem Gerät. Schaffe etwas Platz und versuch es erneut.';

  @override
  String get publishErrorThumbnailFailed =>
      'Das Video wurde hochgeladen, aber das Vorschaubild konnte nicht erstellt werden. Bitte versuch es erneut.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Das Video wurde hochgeladen, aber der Beitrag konnte nicht veröffentlicht werden. Prüfe deine Relay-Einstellungen und versuch es erneut.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Das Video wurde hochgeladen, aber der Sound ist nicht zur Wiederverwendung freigegeben. Wähl einen anderen Sound, um zu posten.';

  @override
  String get publishErrorInterrupted =>
      'Dieser Upload wurde unterbrochen. Möchtest du es erneut versuchen?';

  @override
  String get publishErrorAccountChanged =>
      'Dieses Video gehört zu einem anderen Konto. Wechsle zurück zu diesem Konto, um es zu posten.';

  @override
  String get publishErrorScheduleRejected =>
      'Das Relay konnte diesen Post nicht für später aufheben. Wähl eine andere Zeit oder poste ihn jetzt.';

  @override
  String get publishErrorGeneric =>
      'Etwas ist schiefgelaufen. Bitte versuch es erneut.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Diese Folge ist online, aber noch nicht in deiner Serie. Versuch es noch mal, um sie hinzuzufügen.';

  @override
  String get publishErrorRateLimited =>
      'Zu viele Uploads gerade. Warte einen Moment und versuch es erneut.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Deine Upload-Sitzung ist abgelaufen. Bitte versuch es erneut.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine hat keine Berechtigung zum Hochladen. Prüfe die App-Berechtigungen in den Einstellungen und versuch es erneut.';

  @override
  String get publishErrorOutOfMemory =>
      'Dein Gerät hat wenig Arbeitsspeicher. Schließe ein paar Apps und versuch es erneut.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Text und Sticker dieses Entwurfs konnten nicht vorbereitet werden. Öffne ihn im Editor und poste dann erneut.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Dein Konto kann keinen Frage-Sticker posten, weil die Antworten als private Nachrichten kommen. Entferne ihn und poste dann erneut.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Dein Konto kann keinen Event-Sticker posten. Entferne ihn und poste dann erneut.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Dein Gerät kann so viele abgelöste Clips nicht auf einmal exportieren. Leg ein paar zurück auf die Timeline und versuch es erneut.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Dein Gerät kann so viele abgelöste Clips nicht auf einmal exportieren. Öffne den Entwurf im Editor, leg ein paar zurück auf die Timeline und poste dann erneut.';

  @override
  String get publishErrorUnknownServer => 'Unbekannter Server';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filter: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Keine Ergebnisse für „$query“ gefunden';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Videos mit $tag ansehen';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Sound: $soundName von $creatorName. Tippen, um Sound-Details anzusehen.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Originalton von $creatorName. Tippen, um diesen Sound zu verwenden.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Sound: $soundName von $creatorName. Tippen, um Details anzusehen.';
  }

  @override
  String get soundDetailLoadError =>
      'Sound konnte nicht geladen werden. Bitte versuch es nochmal.';

  @override
  String get soundDetailNotFoundMessage =>
      'Dieser Sound konnte nicht gefunden werden';

  @override
  String get soundDetailNotFoundTitle => 'Sound nicht gefunden';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count Loops';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Der Ton aus diesem Video ist nicht separat verfügbar.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Originalton – $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Diese Person hat ein Original-Vine gepostet, das Divine im Archiv gefunden hat. Das ist kein Verifizierungs-Badge fürs Konto.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Profil-Häkchen';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine vergibt dieses Häkchen an Team-Konten. Das ist unabhängig von NIP-05, verifizierten Konto-Links und dem OG-Viner-Status.';

  @override
  String get unfollowConfirmButton => 'Nicht mehr folgen';

  @override
  String get videoClipSaveFailed => 'Clip konnte nicht gespeichert werden';

  @override
  String videoClipSaveTo(String destination) {
    return 'In $destination speichern';
  }

  @override
  String get videoClipDelete => 'Clip löschen';

  @override
  String get bugReportSendReport => 'Bericht senden';

  @override
  String get supportSubjectRequiredLabel => 'Betreff *';

  @override
  String get supportPublicSubmissionTitle => 'Öffentlicher GitHub-Beitrag';

  @override
  String get supportPublicSubmissionMessage =>
      'Was du hier schreibst, wird zusammen mit grundlegenden Geräteinfos wie deinem Handymodell und der App-Version auf GitHub veröffentlicht, damit das Team in unseren öffentlichen Repositorys an den Problemen arbeiten kann. Dein Konto und die Diagnose-Logs der App bleiben privat bei unserem Support-Team. Schreib nichts hinein, was nicht öffentlich sein soll.';

  @override
  String get supportRequiredHelper => 'Pflichtfeld';

  @override
  String get supportFieldLimitReached =>
      'Das ist die maximale Länge. Alles darüber hinaus wurde nicht übernommen.';

  @override
  String get bugReportSubjectHint => 'Kurze Zusammenfassung des Problems';

  @override
  String get bugReportDescriptionRequiredLabel => 'Was ist passiert? *';

  @override
  String get bugReportDescriptionHint =>
      'Beschreib das Problem, auf das du gestoßen bist';

  @override
  String get bugReportStepsLabel => 'Schritte zum Reproduzieren';

  @override
  String get bugReportStepsHint =>
      '1. Geh zu...\n2. Tipp auf...\n3. Fehler erscheint';

  @override
  String get bugReportExpectedBehaviorLabel => 'Erwartetes Verhalten';

  @override
  String get bugReportExpectedBehaviorHint =>
      'Was hätte stattdessen passieren sollen?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Geräteinfos und Logs werden automatisch beigelegt.';

  @override
  String get bugReportProfileHoldTip =>
      'Shortcut: Wenn die untere Leiste zu sehen ist, halte dein Profilbild gedrückt, um von jedem Screen aus einen Bug zu melden.';

  @override
  String get bugReportSuccessMessage =>
      'Danke! Wir haben deinen Bericht erhalten und nutzen ihn, um Divine besser zu machen.';

  @override
  String get bugReportAttachImages => 'Bilder anhängen';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count von $max Bildern ausgewählt';
  }

  @override
  String get bugReportRemoveImage => 'Bild entfernen';

  @override
  String get bugReportUploadFailed =>
      'Wir konnten das ausgewählte Bild nicht hochladen. Versuch es erneut oder schick den Bericht ohne Bild.';

  @override
  String get bugReportSendFailed =>
      'Bug-Bericht konnte nicht gesendet werden. Versuch es später nochmal.';

  @override
  String get featureRequestSendRequest => 'Anfrage senden';

  @override
  String get featureRequestSubjectHint => 'Kurze Zusammenfassung deiner Idee';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Was wünschst du dir? *';

  @override
  String get featureRequestDescriptionHint =>
      'Beschreib das Feature, das du dir wünschst';

  @override
  String get featureRequestUsefulnessLabel => 'Wofür wäre das nützlich?';

  @override
  String get featureRequestUsefulnessHint =>
      'Erklär, was dieses Feature bringen würde';

  @override
  String get featureRequestWhenLabel => 'Wann würdest du das nutzen?';

  @override
  String get featureRequestWhenHint =>
      'Beschreib die Situationen, in denen das helfen würde';

  @override
  String get featureRequestSuccessMessage =>
      'Danke! Wir haben deinen Feature-Wunsch erhalten und schauen ihn uns an.';

  @override
  String get featureRequestSendFailed =>
      'Feature-Wunsch konnte nicht gesendet werden. Versuch es später nochmal.';

  @override
  String get notificationFollowBack => 'Zurückfolgen';

  @override
  String get followingTitle => 'Folge ich';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName folgt';
  }

  @override
  String get followingFailedToLoadList =>
      'Folge-ich-Liste konnte nicht geladen werden';

  @override
  String get followingEmptyTitle => 'Folgst noch niemandem';

  @override
  String get followersTitle => 'Follower';

  @override
  String followersTitleForName(String displayName) {
    return 'Follower von $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Follower-Liste konnte nicht geladen werden';

  @override
  String get followersEmptyTitle => 'Noch keine Follower';

  @override
  String get followersUpdateFollowFailed =>
      'Follow-Status konnte nicht aktualisiert werden. Versuch es nochmal.';

  @override
  String get followersSortSemanticLabel => 'Follower sortieren';

  @override
  String get followingSortSemanticLabel => 'Gefolgte sortieren';

  @override
  String get followSortTitle => 'Sortieren nach';

  @override
  String get followSortSmart => 'Intelligent';

  @override
  String get followSortNewest => 'Neueste zuerst';

  @override
  String get followSortOldest => 'Älteste zuerst';

  @override
  String get newMessageTitle => 'Neue Nachricht';

  @override
  String get newMessageFindPeople => 'Leute finden';

  @override
  String get newMessageNoContacts =>
      'Keine Kontakte gefunden.\nFolg Leuten, um sie hier zu sehen.';

  @override
  String get newMessageNoUsersFound => 'Keine Nutzer gefunden';

  @override
  String get newMessageNewGroup => 'Neue Gruppe';

  @override
  String get newMessageStartChat => 'Chat starten';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mehr geht nicht: $count Personen, dich eingeschlossen.',
      one: 'Mehr geht nicht: $count Person, dich eingeschlossen.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Konto nicht verfügbar';

  @override
  String get userNotAvailableBody => 'Dieses Konto ist gerade nicht verfügbar.';

  @override
  String get classicVinersTitle => 'OG Viner';

  @override
  String get blossomFailedToSaveSettings =>
      'Einstellungen konnten nicht gespeichert werden. Bitte versuch es nochmal.';

  @override
  String get blossomValidServerUrl =>
      'Bitte gib eine gültige Server-URL ein (z. B. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom-Einstellungen gespeichert';

  @override
  String get blossomSaveTooltip => 'Speichern';

  @override
  String get blossomAboutTitle => 'Über Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom ist ein dezentrales Medienspeicher-Protokoll, mit dem du Videos auf jeden kompatiblen Server hochladen kannst. Standardmäßig werden Videos auf den Blossom-Server von Divine hochgeladen. Aktivier die Option unten, um stattdessen einen eigenen Server zu nutzen.';

  @override
  String get blossomUseCustomServer => 'Eigenen Blossom-Server nutzen';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Videos werden auf deinen eigenen Blossom-Server hochgeladen';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Deine Videos werden gerade auf den Blossom-Server von Divine hochgeladen';

  @override
  String get blossomCustomServerUrl => 'URL des eigenen Blossom-Servers';

  @override
  String get blossomCustomServerHelper =>
      'Gib die URL deines eigenen Blossom-Servers ein';

  @override
  String get blossomPopularServers => 'Beliebte Blossom-Server';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom-Server-URL muss https:// nutzen';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Crosspost-Einstellung konnte nicht aktualisiert werden';

  @override
  String get blueskySignInRequired =>
      'Melde dich an, um Bluesky-Einstellungen zu verwalten';

  @override
  String get blueskyPublishVideos => 'Videos auf Bluesky veröffentlichen';

  @override
  String get blueskyEnabledSubtitle =>
      'Deine Videos werden auf Bluesky veröffentlicht';

  @override
  String get blueskyDisabledSubtitle =>
      'Deine Videos werden nicht auf Bluesky veröffentlicht';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Deine früheren Videos werden auch gepostet';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Wenn du das aktivierst, sendet Divine deine älteren Videos an Bluesky, die ältesten zuerst, ohne das Tageslimit zu überstürzen.';

  @override
  String get blueskyHandle => 'Bluesky-Handle';

  @override
  String get blueskyDid => 'Bluesky-DID';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Konto bereitgestellt und einsatzbereit';

  @override
  String get blueskyStatusPending => 'Konto wird bereitgestellt...';

  @override
  String get blueskyStatusFailed => 'Kontobereitstellung fehlgeschlagen';

  @override
  String get blueskyStatusDisabled => 'Konto deaktiviert';

  @override
  String get blueskyStatusNotLinked => 'Kein Bluesky-Konto verknüpft';

  @override
  String get blueskyUsernameRequired =>
      'Richte einen divine.video-Handle ein, bevor du auf Bluesky veröffentlichst';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Zum Veröffentlichen auf Bluesky brauchst du einen beanspruchten nutzername.divine.video-Handle.';

  @override
  String get blueskyUsernameSyncPending =>
      'Dein Divine-Handle ist beansprucht. Wir verknüpfen ihn gerade mit Bluesky – versuch es gleich noch einmal.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Wir konnten deinen Divine-Handle nicht prüfen. Versuch es erneut.';

  @override
  String get blueskySetUpHandle => 'Einrichten';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Das Veröffentlichen auf Bluesky ist vorübergehend nicht verfügbar. Bitte versuch es erneut.';

  @override
  String get searchSomethingWentWrong => 'Etwas ist schiefgelaufen';

  @override
  String get searchTryAgain => 'Erneut versuchen';

  @override
  String get searchForLists => 'Nach Listen suchen';

  @override
  String get searchFindCuratedVideoLists => 'Kuratierte Videolisten finden';

  @override
  String get searchEnterQuery => 'Suchbegriff eingeben';

  @override
  String get searchDiscoverSomethingInteresting =>
      'Entdecke etwas Interessantes';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Personen';

  @override
  String get searchPeopleLoadingLabel => 'Personenergebnisse werden geladen';

  @override
  String get searchTagsSectionHeader => 'Tags';

  @override
  String get searchTagsLoadingLabel => 'Tag-Ergebnisse werden geladen';

  @override
  String get searchVideosSectionHeader => 'Videos';

  @override
  String get searchVideosLoadingLabel => 'Videoergebnisse werden geladen';

  @override
  String get searchVideosSortOptionsLabel => 'Videoergebnisse sortieren';

  @override
  String get searchVideosSortTrending => 'Angesagt';

  @override
  String get searchVideosSortLoops => 'Meiste Loops';

  @override
  String get searchVideosSortEngagement => 'Meiste Interaktionen';

  @override
  String get searchVideosSortRecent => 'Neueste';

  @override
  String get searchListsSectionHeader => 'Listen';

  @override
  String get searchListsLoadingLabel => 'Listenergebnisse werden geladen';

  @override
  String get cameraAgeRestriction =>
      'Du musst mindestens 16 Jahre alt sein, um Inhalte zu erstellen';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker-Relay muss wss:// nutzen (ws:// ist nur für localhost erlaubt)';

  @override
  String get timeNow => 'jetzt';

  @override
  String timeShortMinutes(int count) {
    return '$count Min';
  }

  @override
  String timeShortHours(int count) {
    return '$count Std';
  }

  @override
  String timeShortDays(int count) {
    return '$count T';
  }

  @override
  String timeShortWeeks(int count) {
    return '$count W';
  }

  @override
  String timeShortMonths(int count) {
    return '$count Mo';
  }

  @override
  String timeShortYears(int count) {
    return '$count J';
  }

  @override
  String get timeVerboseNow => 'Jetzt';

  @override
  String timeAgo(String time) {
    return 'vor $time';
  }

  @override
  String get timeToday => 'Heute';

  @override
  String get timeYesterday => 'Gestern';

  @override
  String get timeJustNow => 'gerade eben';

  @override
  String timeMinutesAgo(int count) {
    return 'vor $count Min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'vor $count Std';
  }

  @override
  String timeDaysAgo(int count) {
    return 'vor $count T';
  }

  @override
  String get draftTimeJustNow => 'Gerade eben';

  @override
  String get contentLabelNudity => 'Nacktheit';

  @override
  String get contentLabelSexualContent => 'Sexueller Inhalt';

  @override
  String get contentLabelPornography => 'Pornografie';

  @override
  String get contentLabelGraphicMedia => 'Verstörende Inhalte';

  @override
  String get contentLabelViolence => 'Gewalt';

  @override
  String get contentLabelSelfHarm => 'Selbstverletzung/Suizid';

  @override
  String get contentLabelDrugUse => 'Drogenkonsum';

  @override
  String get contentLabelAlcohol => 'Alkohol';

  @override
  String get contentLabelTobacco => 'Tabak/Rauchen';

  @override
  String get contentLabelGambling => 'Glücksspiel';

  @override
  String get contentLabelProfanity => 'Vulgärsprache';

  @override
  String get contentLabelHateSpeech => 'Hassrede';

  @override
  String get contentLabelHarassment => 'Belästigung';

  @override
  String get contentLabelFlashingLights => 'Blitzlichter';

  @override
  String get contentLabelAiGenerated => 'KI-generiert';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Betrug';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Irreführend';

  @override
  String get contentLabelSensitiveContent => 'Sensibler Inhalt';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName hat dein Video geliked';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName hat ein Video geliked, in dem du markiert bist';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName haben deinen Kommentar geliked';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName hat deinen Kommentar geliked';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName hat dein Video kommentiert';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName folgt dir jetzt';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName hat dich erwähnt';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName hat dein Video geteilt';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName hat einen neuen Vine gepostet';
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
      other: '$count deiner Vines',
      one: 'deine Vine',
    );
    return '$actorName hat $_temp0 zu $listName hinzugefügt';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName hat auf deinen Kommentar geantwortet';
  }

  @override
  String get notificationAndConnector => 'und';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Personen',
      one: '1 weitere Person',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Du hast eine neue Aktualisierung';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed =>
      'Kommentare konnten nicht geladen werden';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Melde dich an, um zu kommentieren';

  @override
  String get commentsErrorPostCommentFailed =>
      'Kommentar konnte nicht gepostet werden';

  @override
  String get commentsErrorPostReplyFailed =>
      'Antwort konnte nicht gepostet werden';

  @override
  String get commentsErrorEditFailed =>
      'Kommentar konnte nicht bearbeitet werden';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Melde dich an, um mitzumachen';

  @override
  String get commentsErrorVoteFailed =>
      'Abstimmen über den Kommentar fehlgeschlagen';

  @override
  String get commentsErrorBlockFailed => 'Person konnte nicht blockiert werden';

  @override
  String get commentsErrorDeleteFailed =>
      'Kommentar konnte nicht gelöscht werden';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kommentare',
      one: '$count Kommentar',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count neu';
  }

  @override
  String get commentsVideoReplyPending => 'Wird gepostet…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Deine Videoantwort wird gepostet';

  @override
  String get commentsSortRecent => 'Neueste';

  @override
  String get commentsSortTop => 'Top';

  @override
  String get commentsSortSemanticLabel => 'Kommentare sortieren';

  @override
  String get commentsHiddenToggleSemanticLabel =>
      'Ausgeblendete Kommentare anzeigen';

  @override
  String get commentsHiddenNotice =>
      'Der Creator hat diese Kommentare bewusst ausgeblendet.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Du hast diese Kommentare in Divine ausgeblendet. Andere Apps und Websites können sie weiter zeigen, also melde alles, was schadet.';

  @override
  String get commentHiddenReportPrompt =>
      'Willst du den Kommentar auch melden?';

  @override
  String get commentHiddenReportAction => 'Melden';

  @override
  String get commentHiddenByCreator => 'Vom Creator ausgeblendet';

  @override
  String get commentHiddenByYou => 'Von dir ausgeblendet';

  @override
  String get commentOptionsHideLabel => 'Kommentar ausblenden';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Diesen Kommentar auf deinem Video ausblenden';

  @override
  String get commentOptionsShowLabel => 'Kommentar einblenden';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Diesen Kommentar auf deinem Video wieder einblenden';

  @override
  String get commentsErrorModerationFailed =>
      'Die ausgeblendeten Kommentare konnten nicht aktualisiert werden. Versuch es noch mal.';

  @override
  String get commentReply => 'Antworten';

  @override
  String get commentReplySemanticLabel => 'Auf Kommentar antworten';

  @override
  String get commentUpvoteLabel => 'Kommentar hochstufen';

  @override
  String get commentRemoveUpvoteLabel => 'Hochstufung entfernen';

  @override
  String get commentDownvoteLabel => 'Kommentar runterstufen';

  @override
  String get commentRemoveDownvoteLabel => 'Runterstufung entfernen';

  @override
  String get commentsInputHint => 'Kommentar hinzufügen …';

  @override
  String get commentsInputHintEdit => 'Kommentar bearbeiten …';

  @override
  String get commentsEmptyTitle => 'Noch keine Kommentare';

  @override
  String get commentsEmptySubtitle => 'Mach den Anfang!';

  @override
  String get draftUntitled => 'Ohne Titel';

  @override
  String get contentWarningNone => 'Keine';

  @override
  String get textBackgroundNone => 'Keine';

  @override
  String get textBackgroundSolid => 'Deckend';

  @override
  String get textBackgroundHighlight => 'Hervorhebung';

  @override
  String get textBackgroundTransparent => 'Transparent';

  @override
  String get textAlignLeft => 'Links';

  @override
  String get textAlignRight => 'Rechts';

  @override
  String get textAlignCenter => 'Zentriert';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Kamera wird im Web noch nicht unterstützt';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Kameraaufnahme und -aufzeichnung sind in der Webversion noch nicht verfügbar.';

  @override
  String get cameraPermissionBackToFeed => 'Zurück zum Feed';

  @override
  String get cameraCouldNotStart => 'Kamera konnte nicht gestartet werden';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine nimmt nur mit der Kamera deines Mac oder mit deinem iPhone auf.\nWenn du ein MacBook hast, klapp es auf. Wenn nicht, leg dein iPhone in die Nähe und versuch es noch einmal.';

  @override
  String get cameraUnsupportedPlatform =>
      'Die Kamera ist auf dieser Plattform noch nicht verfügbar.\nDu kannst trotzdem Videos ansehen.';

  @override
  String get cameraPermissionErrorTitle => 'Berechtigungsfehler';

  @override
  String get cameraPermissionErrorDescription =>
      'Beim Prüfen der Berechtigungen ist etwas schiefgelaufen.';

  @override
  String get cameraPermissionRetry => 'Erneut versuchen';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Kamera- und Mikrofonzugriff erlauben';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Damit kannst du Videos direkt hier in der App aufnehmen und bearbeiten, sonst nichts.';

  @override
  String get cameraPermissionGoToSettings => 'Zu den Einstellungen';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Warum sechs Sekunden?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Kurze Clips schaffen Raum für Spontanität. Das 6-Sekunden-Format hilft dir, echte Momente festzuhalten, während sie passieren.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Verstanden!';

  @override
  String get videoRecorderUploadTitle => 'Warum kein Upload?';

  @override
  String get videoRecorderUploadBody =>
      'Was du auf Divine siehst, ist von Menschen gemacht: roh und im Moment aufgenommen. Anders als Plattformen, die stark produzierte oder KI-generierte Uploads erlauben, setzen wir auf die Authentizität der Kamera-direkten Erfahrung.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Indem wir die Erstellung in der App halten, können wir besser garantieren, dass die Inhalte echt und unbearbeitet sind. Wir öffnen externe Galerie-Uploads derzeit nicht, um diese Echtheit zu schützen und unsere Community so weit wie möglich frei von synthetischen Inhalten zu halten.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Wechsle zu Capture oder Classic, um etwas Echtes aufzunehmen.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Erfahre, wie die Verifizierung funktioniert';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Wir haben einen Entwurf gefunden';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Möchtest du dort weitermachen, wo du aufgehört hast?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Ja, weiter';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Nein, neues Video starten';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Dein Entwurf konnte nicht wiederhergestellt werden';

  @override
  String get videoRecorderStopRecordingTooltip => 'Aufnahme stoppen';

  @override
  String get videoRecorderStartRecordingTooltip => 'Aufnahme starten';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Aufnahme läuft. Tippe irgendwo, um zu stoppen';

  @override
  String get videoRecorderTapToStartLabel =>
      'Tippe irgendwo, um die Aufnahme zu starten';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Letzten Clip löschen';

  @override
  String get videoRecorderSwitchCameraLabel => 'Kamera wechseln';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Mit beiden Kameras aufnehmen';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Kameras tauschen';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Zwischen Hochformat und Quadrat wechseln';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Auf $zoom× zoomen';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Raster ein-/ausblenden';

  @override
  String get videoRecorderSoundLockedHint =>
      'Deine Clips laufen synchron zu diesem Sound. Lösch sie, um einen anderen auszuwählen.';

  @override
  String get videoRecorderClipDeletedMessage =>
      'Clip in den Papierkorb verschoben';

  @override
  String get videoRecorderClipUndoLabel => 'Rückgängig';

  @override
  String get libraryTrashEmptyTitle => 'Papierkorb ist leer';

  @override
  String get libraryTrashEmptySubtitle =>
      'Gelöschte Clips bleiben 30 Tage hier, bevor sie endgültig entfernt werden.';

  @override
  String get libraryTrashRestoreLabel => 'Wiederherstellen';

  @override
  String get libraryTrashDeleteNowLabel => 'Jetzt löschen';

  @override
  String get libraryTrashEmptyAllLabel => 'Papierkorb leeren';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Clip jetzt löschen?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Dadurch wird der Clip sofort aus dem Papierkorb entfernt.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Papierkorb leeren?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips',
      one: '1 Clip',
    );
    return '$_temp0 werden sofort dauerhaft aus dem Papierkorb gelöscht.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips wiederhergestellt',
      one: 'Clip wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips dauerhaft gelöscht',
      one: 'Clip dauerhaft gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Videorecorder schließen';

  @override
  String get videoRecorderContinueToEditorLabel => 'Zum Videoeditor weiter';

  @override
  String get videoRecorderCameraPreviewLabel => 'Kameravorschau';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Kamera fokussieren';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Zum Modus „$mode“ wechseln';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Video konnte nicht erstellt werden. Bitte erneut versuchen.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noch $count Aufnahmen übrig',
      one: 'Noch 1 Aufnahme übrig',
      zero: 'Keine Aufnahmen mehr übrig',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Blitz ein-/ausschalten';

  @override
  String get videoRecorderCycleTimerLabel => 'Timer wechseln';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Seitenverhältnis wechseln';

  @override
  String get videoRecorderRailFlashLabel => 'Blitz';

  @override
  String get videoRecorderRailFlipLabel => 'Umdrehen';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Seitenverhältnis';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Geisterbild';

  @override
  String get videoRecorderGhostFrameOff => 'Aus';

  @override
  String get videoRecorderGhostFrameLastTake => 'Letzte Aufnahme';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Zeigt, wo deine letzte Aufnahme aufgehört hat, damit du genau dort weitermachst.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Loop-Start';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Zeigt das erste Bild deines Videos, damit du für einen nahtlosen Loop darauf endest.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Beide Kameras';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Kameraoptionen einblenden';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Kameraoptionen ausblenden';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Kameraeinstellungen öffnen';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Einstellungen';

  @override
  String get videoRecorderCameraSettingsTitle => 'Kameraeinstellungen';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Sucher';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Raster';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Zeigt Linien, die das Bild in Drittel teilen';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Drittel';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Hälften';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Zeigt Linien durch die Mitte für Split-Screens';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Viertel';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Zeigt Linien, die das Bild in Viertel teilen';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Kästchen';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Zeigt ein feines Raster aus kleinen Kästchen';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Wasserwaage';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Zeigt eine Linie, die grün wird, wenn die Kamera gerade ist';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Belichtung';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Helligkeit';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Belichtung sperren';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Hält die Helligkeit von Clip zu Clip gleich';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'Low-Light-Boost';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Hellt dunkle Szenen auf, das Video kann dort aber ruckeln';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Zeitlupe';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal =>
      'Normale Geschwindigkeit';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf =>
      'Halbe Geschwindigkeit';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Viertel Geschwindigkeit';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Achtel Geschwindigkeit';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed mit $fps fps, ohne Ton';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Nicht verfügbar, solange Audio hinzugefügt ist';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manuell';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Manuelle Belichtung';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Stell ISO und Verschlusszeit selbst ein. Helligkeit, Low-Light-Boost und Auto-Blitz gehen aus.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Verschlusszeit';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator Sekunde';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Fokus sperren';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Hält den Fokus auf der aktuellen Entfernung';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Manueller Fokus';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Stell den Fokus selbst ein. Scharfe Kanten leuchten beim Ziehen rot auf.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Entfernung';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Nah';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Fern';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Weißabgleich';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Licht';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Glühbirne';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Leuchtstoff';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Tageslicht';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Bewölkt';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Weißabgleich sperren';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Hält die Farben von Clip zu Clip gleich';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Nur mit Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Manueller Weißabgleich';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Stell Farbtemperatur und Tönung selbst ein.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Look';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Zu sehen im Editor, nicht im Sucher';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Filter anzeigen';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Wähl einen Filter am Aufnahmeknopf oder wisch über den Sucher';

  @override
  String get videoRecorderNextFilterAction => 'Nächster Filter';

  @override
  String get videoRecorderPreviousFilterAction => 'Vorheriger Filter';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filter: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikrofon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatisch';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Die Kamera wählt das Mikro';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Handy-Mikrofon';

  @override
  String get videoRecorderMicrophoneWired => 'Kabel';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, nimmt in geringerer Qualität auf';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Alles zurücksetzen';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Belichtung, Fokus und Weißabgleich gehen auf Auto zurück, wenn du die Kamera umdrehst oder schließt.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilisierung';

  @override
  String get videoRecorderStabilizationModeOff => 'Aus';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Filmisch';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematic erweitert';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Vorschau-optimiert';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Niedrige Latenz';

  @override
  String get videoRecorderStabilizationModeAuto => 'Auto';

  @override
  String get videoRecorderFlashValueOff => 'Aus';

  @override
  String get videoRecorderFlashValueOn => 'Ein';

  @override
  String get videoRecorderFlashValueAuto => 'Auto';

  @override
  String get videoRecorderTimerValueOff => 'Aus';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 Sekunden';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 Sekunden';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 Sekunden';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Quadratisch';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Hochformat';

  @override
  String get videoRecorderCameraValueFront => 'Frontkamera';

  @override
  String get videoRecorderCameraValueBack => 'Rückkamera';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Clip-Mediathek, keine Clips';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Clip-Mediathek öffnen, $clipCount Clips',
      one: 'Clip-Mediathek öffnen, 1 Clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Stop-Motion-Mediathek öffnen, $frameCount Frames',
      one: 'Stop-Motion-Mediathek öffnen, 1 Frame',
      zero: 'Stop-Motion-Mediathek öffnen',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Kamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Kamera öffnen';

  @override
  String get videoEditorLibraryLabel => 'Mediathek';

  @override
  String get videoEditorTextLabel => 'Text';

  @override
  String get videoEditorDrawLabel => 'Zeichnen';

  @override
  String get videoEditorCensorLabel => 'Zensieren';

  @override
  String get videoEditorBlurLabel => 'Verwischen';

  @override
  String get videoEditorFilterLabel => 'Filter';

  @override
  String get videoEditorTuneLabel => 'Anpassen';

  @override
  String get videoEditorEffectsLabel => 'Effekte';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Effekte-Editor öffnen';

  @override
  String get videoEditorEffectNone => 'Keiner';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Verpixeln';

  @override
  String get videoEditorEffectRgbSplit => 'RGB-Split';

  @override
  String get videoEditorEffectTvStatic => 'Rauschen';

  @override
  String get videoEditorEffectPixelPulse => 'Pixelpuls';

  @override
  String get videoEditorEffectOldFilm => 'Alter Film';

  @override
  String get videoEditorEffectStrobe => 'Stroboskop';

  @override
  String get videoEditorEffectNegativeFlash => 'Negativ-Blitz';

  @override
  String get videoEditorEffectVignette => 'Vignette';

  @override
  String get videoEditorEffectBlockGlitch => 'Block-Glitch';

  @override
  String get videoEditorEffectFilmGrain => 'Filmkorn';

  @override
  String get videoEditorEffectSignalInterference => 'Störsignal';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Wackeln';

  @override
  String get videoEditorEffectZoomPulse => 'Zoom-Puls';

  @override
  String get videoEditorEffectMirror => 'Spiegel';

  @override
  String get videoEditorEffectKaleidoscope => 'Kaleidoskop';

  @override
  String get videoEditorEffectSplitScreen => 'Splitscreen';

  @override
  String get videoEditorEffectWave => 'Welle';

  @override
  String get videoEditorEffectGlow => 'Leuchten';

  @override
  String get videoEditorEffectEcho => 'Echo';

  @override
  String get videoEditorEffectTimeSplit => 'Zeitversatz';

  @override
  String get videoEditorEffectTimeMirror => 'Zeitspiegel';

  @override
  String get videoEditorEffectLenticular => 'Wackelbild';

  @override
  String get videoEditorEffectLongExposure => 'Langzeitbelichtung';

  @override
  String get videoEditorEffectMotionOnly => 'Nur Bewegung';

  @override
  String get videoEditorEffectStutter => 'Ruckeln';

  @override
  String get videoEditorEffectTimeWarp => 'Zeitkrümmung';

  @override
  String get videoEditorEffectCloneTrail => 'Klonspur';

  @override
  String get videoEditorEffectTapeRewind => 'Bandrücklauf';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Pixelsortierung';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Pixelstreckung';

  @override
  String get videoEditorEffectFisheye => 'Fischauge';

  @override
  String get videoEditorEffectPinch => 'Zusammenziehen';

  @override
  String get videoEditorEffectDrops => 'Tropfen';

  @override
  String get videoEditorEffectLightLeak => 'Lichteinfall';

  @override
  String get videoEditorEffectLightRays => 'Lichtstrahlen';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorph';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Fensterlicht';

  @override
  String get videoEditorEffectSpotlight => 'Spotlight';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Blitz';

  @override
  String get videoEditorEffectLensFlare => 'Lens Flare';

  @override
  String get videoEditorEffectPoliceLights => 'Blaulicht';

  @override
  String get videoEditorEffectAurora => 'Polarlicht';

  @override
  String get videoEditorEffectFirelight => 'Feuerschein';

  @override
  String get videoEditorEffectBlackLight => 'Schwarzlicht';

  @override
  String get videoEditorEffectInstantPhoto => 'Sofortbild';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Kaputtes Display';

  @override
  String get videoEditorEffectDigitalRain => 'Digitalregen';

  @override
  String get videoEditorEffectChalkboard => 'Kreidetafel';

  @override
  String get videoEditorEffectUnderwater => 'Unterwasser';

  @override
  String get videoEditorEffectBlackHole => 'Schwarzes Loch';

  @override
  String get videoEditorEffectInsectEye => 'Insektenauge';

  @override
  String get videoEditorEffectStarGlint => 'Sternglanz';

  @override
  String get videoEditorEffectTilt3d => '3D-Neigung';

  @override
  String get videoEditorEffectFrozenWindow => 'Hängendes Fenster';

  @override
  String get videoEditorEffectPixelDust => 'Pixelstaub';

  @override
  String get videoEditorEffectRobotVision => 'Roboterblick';

  @override
  String get videoEditorEffectKnitted => 'Strickpulli';

  @override
  String get videoEditorEffectLineRelief => 'Linienrelief';

  @override
  String get videoEditorEffectFunhouseMirror => 'Zerrspiegel';

  @override
  String get videoEditorEffectMirrorLake => 'Spiegelsee';

  @override
  String get videoEditorEffectFrost => 'Eisblumen';

  @override
  String get videoEditorEffectNeonFrame => 'Neonrahmen';

  @override
  String get videoEditorEffectPassingCar => 'Vorbeifahrendes Auto';

  @override
  String get videoEditorEffectPhotoRain => 'Fotoregen';

  @override
  String get videoEditorEffectScratchArt => 'Kratzbild';

  @override
  String get videoEditorEffectVinyl => 'Schallplatte';

  @override
  String get videoEditorEffectSandstorm => 'Sandsturm';

  @override
  String get videoEditorEffectSnow => 'Schnee';

  @override
  String get videoEditorEffectConfetti => 'Konfetti';

  @override
  String get videoEditorEffectHearts => 'Herzen';

  @override
  String get videoEditorEffectSparkles => 'Funkeln';

  @override
  String get videoEditorEffectRain => 'Regen';

  @override
  String get videoEditorEffectLeaves => 'Herbstlaub';

  @override
  String get videoEditorEffectBlossoms => 'Kirschblüten';

  @override
  String get videoEditorEffectBubbles => 'Seifenblasen';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Musiknoten';

  @override
  String get videoEditorEffectStars => 'Sterne';

  @override
  String get videoEditorEffectFireflies => 'Glühwürmchen';

  @override
  String get videoEditorEffectEmbers => 'Glut';

  @override
  String get videoEditorEffectMoney => 'Geldregen';

  @override
  String get videoEditorEffectBalloons => 'Ballons';

  @override
  String get videoEditorEffectEmojiRain => 'Emoji-Regen';

  @override
  String get videoEditorEffectFireworks => 'Feuerwerk';

  @override
  String get videoEditorEffectFog => 'Nebel';

  @override
  String get videoEditorEffectButterflies => 'Schmetterlinge';

  @override
  String get videoEditorEffectFlames => 'Flammen';

  @override
  String get videoEditorEffectShootingStars => 'Sternschnuppen';

  @override
  String get videoEditorEffectPaperPlanes => 'Papierflieger';

  @override
  String get videoEditorEffectStreamers => 'Luftschlangen';

  @override
  String get videoEditorEffectDandelions => 'Pusteblumen';

  @override
  String get videoEditorEffectBats => 'Fledermäuse';

  @override
  String get videoEditorEffectStarFlight => 'Sternenflug';

  @override
  String get videoEditorEffectColorPowder => 'Farbpulver';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-Shift';

  @override
  String get videoEditorEffectZoomBlur => 'Zoom-Unschärfe';

  @override
  String get videoEditorEffectSpinBlur => 'Dreh-Unschärfe';

  @override
  String get videoEditorEffectHandheldSway => 'Handkamera';

  @override
  String get videoEditorEffectSpeedLines => 'Tempolinien';

  @override
  String get videoEditorEffectShockwave => 'Druckwelle';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Herzschlag';

  @override
  String get videoEditorEffectSlowZoom => 'Langsamer Zoom';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Energiewelle';

  @override
  String get videoEditorEffectSmokeBurst => 'Rauchexplosion';

  @override
  String get videoEditorEffectComic => 'Comic';

  @override
  String get videoEditorEffectSwirl => 'Strudel';

  @override
  String get videoEditorEffectRipple => 'Wellenringe';

  @override
  String get videoEditorEffectFlutedGlass => 'Riffelglas';

  @override
  String get videoEditorEffectFrostedGlass => 'Milchglas';

  @override
  String get videoEditorEffectTunnel => 'Tunnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Spiraltunnel';

  @override
  String get videoEditorEffectHeatHaze => 'Hitzeflimmern';

  @override
  String get videoEditorEffectShatteredGlass => 'Zersplittertes Glas';

  @override
  String get videoEditorEffectTinyPlanet => 'Mini-Planet';

  @override
  String get videoEditorEffectEightBit => '8-Bit';

  @override
  String get videoEditorEffectAnaglyph => '3D-Brille';

  @override
  String get videoEditorEffectCamcorder => 'Camcorder';

  @override
  String get videoEditorEffectHandheld => 'Handheld-Bildschirm';

  @override
  String get videoEditorEffectFilmBurn => 'Filmbrand';

  @override
  String get videoEditorEffectLedWall => 'LED-Wand';

  @override
  String get videoEditorEffectCctv => 'Überwachungskamera';

  @override
  String get videoEditorEffectRiso => 'Riso-Druck';

  @override
  String get videoEditorEffectPopArt => 'Pop-Art';

  @override
  String get videoEditorEffectPaperCut => 'Papierschnitt';

  @override
  String get videoEditorEffectCrossStitch => 'Kreuzstich';

  @override
  String get videoEditorEffectBricks => 'Bausteine';

  @override
  String get videoEditorEffectWatercolor => 'Aquarell';

  @override
  String get videoEditorEffectOilPaint => 'Ölgemälde';

  @override
  String get videoEditorEffectPencilSketch => 'Bleistiftskizze';

  @override
  String get videoEditorEffectNeonEdges => 'Neonkanten';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Buntglas';

  @override
  String get videoEditorEffectThermal => 'Wärmebild';

  @override
  String get videoEditorEffectNightVision => 'Nachtsicht';

  @override
  String get videoEditorEffectXRay => 'Röntgen';

  @override
  String get videoEditorEffectHologram => 'Hologramm';

  @override
  String get videoEditorEffectEmboss => 'Prägung';

  @override
  String get videoEditorEffectBlueprint => 'Blaupause';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Warmer Film';

  @override
  String get videoEditorEffectSlideFilm => 'Diafilm';

  @override
  String get videoEditorEffectCoolFilm => 'Kühler Film';

  @override
  String get videoEditorEffectMatte => 'Matt';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach Bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Crossentwicklung';

  @override
  String get videoEditorEffectGoldenHour => 'Goldene Stunde';

  @override
  String get videoEditorEffectMoonlight => 'Mondlicht';

  @override
  String get videoEditorEffectSilver => 'Silber';

  @override
  String get videoEditorEffectInfrared => 'Infrarot';

  @override
  String get videoEditorEffectHorror => 'Horror';

  @override
  String get videoEditorEffectColorSplash => 'Farbakzent';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Regenbogenzyklus';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Kunst';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Verzerrung';

  @override
  String get videoEditorEffectCategoryLight => 'Licht';

  @override
  String get videoEditorEffectCategoryMotion => 'Bewegung';

  @override
  String get videoEditorEffectCategoryTime => 'Zeit';

  @override
  String get videoEditorEffectCategoryParticles => 'Partikel';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favoriten';

  @override
  String get videoEditorEffectCategoryOnVideo => 'In diesem Video';

  @override
  String get videoEditorEffectCategoryRecent => 'Zuletzt';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effect zu Favoriten hinzufügen';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effect aus Favoriten entfernen';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect zu Favoriten hinzugefügt';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect aus Favoriten entfernt';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Deine Favoriten konnten nicht gespeichert werden. Versuch es nochmal.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Blendfarbe, Schwarz bis Weiß';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Kantenweichheit';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Anzahl Balken';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Anzahl Falten';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Unschärfe';

  @override
  String get videoEditorEffectShapeTvGlow => 'Größe des Leuchtens';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Abnutzung des Films';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Blockform, Quadrate bis Streifen';

  @override
  String get videoEditorEffectShapePixelateSize => 'Pixelgröße';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Anzahl Lamellen';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Anzahl Lamellen';

  @override
  String get videoEditorEffectShapeInkDrops => 'Anzahl Tintentropfen';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Größe der Zähne';

  @override
  String get videoEditorEffectShapeFogDensity => 'Dichte des Beschlags';

  @override
  String get videoEditorEffectShapeWipes => 'Anzahl der Wischbewegungen';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Größe der Flocken';

  @override
  String get videoEditorEffectShapeCoinSize => 'Größe der Münze';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Größe der Ballons';

  @override
  String get videoEditorEffectShapeCloudSize => 'Größe der Wolken';

  @override
  String get videoEditorEffectShapePetalSize => 'Größe der Blätter';

  @override
  String get videoEditorEffectFadeIn => 'Einblenden';

  @override
  String get videoEditorEffectFadeOut => 'Ausblenden';

  @override
  String get videoEditorEffectCircleOpen => 'Kreis auf';

  @override
  String get videoEditorEffectCircleClose => 'Kreis zu';

  @override
  String get videoEditorEffectCinemaOpen => 'Kino auf';

  @override
  String get videoEditorEffectCinemaClose => 'Kino zu';

  @override
  String get videoEditorEffectCurtainOpen => 'Vorhang auf';

  @override
  String get videoEditorEffectCurtainClose => 'Vorhang zu';

  @override
  String get videoEditorEffectFocusIn => 'Scharfstellen';

  @override
  String get videoEditorEffectFocusOut => 'Verschwimmen';

  @override
  String get videoEditorEffectTvOn => 'TV an';

  @override
  String get videoEditorEffectTvOff => 'TV aus';

  @override
  String get videoEditorEffectCountdown => 'Countdown';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch rein';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch raus';

  @override
  String get videoEditorEffectPixelateIn => 'Entpixeln';

  @override
  String get videoEditorEffectPixelateOut => 'Zerpixeln';

  @override
  String get videoEditorEffectShutterOpen => 'Blende auf';

  @override
  String get videoEditorEffectShutterClose => 'Blende zu';

  @override
  String get videoEditorEffectBlindsOpen => 'Jalousie auf';

  @override
  String get videoEditorEffectBlindsClose => 'Jalousie zu';

  @override
  String get videoEditorEffectEyesOpen => 'Augen auf';

  @override
  String get videoEditorEffectEyesClose => 'Augen zu';

  @override
  String get videoEditorEffectInkIn => 'Tinte rein';

  @override
  String get videoEditorEffectInkOut => 'Tinte raus';

  @override
  String get videoEditorEffectZipperOpen => 'Reißverschluss auf';

  @override
  String get videoEditorEffectZipperClose => 'Reißverschluss zu';

  @override
  String get videoEditorEffectBurnIn => 'Papier verbrennt';

  @override
  String get videoEditorEffectBurnOut => 'Bild verbrennt';

  @override
  String get videoEditorEffectFoggyGlass => 'Beschlagene Scheibe';

  @override
  String get videoEditorEffectFoggedUp => 'Scheibe beschlägt';

  @override
  String get videoEditorEffectSnowWiper => 'Scheibenwischer';

  @override
  String get videoEditorEffectSnowedIn => 'Eingeschneit';

  @override
  String get videoEditorEffectDayNight => 'Tag und Nacht';

  @override
  String get videoEditorEffectFourSeasons => 'Vier Jahreszeiten';

  @override
  String get videoEditorEffectCube => 'Würfel';

  @override
  String get videoEditorEffectBurningMotion => 'Brennende Bewegung';

  @override
  String get videoEditorEffectEmojiMosaic => 'Emoji-Mosaik';

  @override
  String get videoEditorEffectSandDrawing => 'Sandbild';

  @override
  String get videoEditorEffectSnowCover => 'Schneedecke';

  @override
  String get videoEditorEffectSparkler => 'Wunderkerze';

  @override
  String get videoEditorEffectGhosts => 'Geister';

  @override
  String get videoEditorEffectEndlessZoom => 'Endloszoom';

  @override
  String get videoEditorEffectZoetrope => 'Wundertrommel';

  @override
  String get videoEditorEffectDoodleNotebook => 'Kritzelheft';

  @override
  String get videoEditorEffectHeartBokeh => 'Herz-Bokeh';

  @override
  String get videoEditorEffectConfettiCannon => 'Konfettikanone';

  @override
  String get videoEditorEffectScratchOff => 'Freirubbeln';

  @override
  String get videoEditorEffectScratchCard => 'Rubbellos';

  @override
  String get videoEditorEffectBalloonsAway => 'Ballons steigen auf';

  @override
  String get videoEditorEffectBalloonWall => 'Ballonwand';

  @override
  String get videoEditorEffectCloudsPart => 'Wolken auf';

  @override
  String get videoEditorEffectCloudsClose => 'Wolken zu';

  @override
  String get videoEditorEffectPetalsAway => 'Blätter verweht';

  @override
  String get videoEditorEffectRosePetals => 'Rosenblätter';

  @override
  String get videoEditorFilterCategoryNatural => 'Natürlich';

  @override
  String get videoEditorFilterCategoryVibrant => 'Kräftig';

  @override
  String get videoEditorFilterCategoryWarm => 'Warm';

  @override
  String get videoEditorFilterCategoryCool => 'Kühl';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Schwarzweiß';

  @override
  String get videoEditorFilterCategoryTints => 'Farbtöne';

  @override
  String get videoEditorEffectSearchHint => 'Effekte suchen';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Keine Effekte gefunden. Versuch ein anderes Wort.';

  @override
  String get videoEditorFilterSearchHint => 'Filter suchen';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Keine Filter gefunden. Versuch ein anderes Wort.';

  @override
  String get videoEditorPickerSearchClose => 'Suche schließen';

  @override
  String get videoEditorFilterSettingsOpen => 'Filter-Einstellungen';

  @override
  String get videoEditorFilterLightTitle => 'Licht';

  @override
  String get videoEditorFilterLightReset => 'Licht zurücksetzen';

  @override
  String get videoEditorFilterColorReset => 'Farbe zurücksetzen';

  @override
  String get videoEditorFilterOverlayTitle => 'Überlagerung';

  @override
  String get videoEditorFilterOverlayReset => 'Überlagerung zurücksetzen';

  @override
  String get videoEditorFilterCastTitle => 'Farbstich';

  @override
  String get videoEditorFilterCastReset => 'Farbstich zurücksetzen';

  @override
  String get videoEditorFilterBalanceTitle => 'Farbbalance';

  @override
  String get videoEditorFilterBalanceReset => 'Farbbalance zurücksetzen';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Anzahl';

  @override
  String get videoEditorDropsSizeLabel => 'Größe';

  @override
  String get videoEditorDropsSpeedLabel => 'Tempo';

  @override
  String get videoEditorDropsFrostLabel => 'Milchglas';

  @override
  String get videoEditorDropsFringesLabel => 'Farbsäume';

  @override
  String get videoEditorDropsShuffle => 'Neu mischen';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Immer nur ein Zeit-Effekt oder Datamosh. Zwei zusammen sähen nach dem Export anders aus, deshalb haben wir den anderen hier ersetzt.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Immer nur ein Zeit-Effekt oder Datamosh. Zwei zusammen sähen nach dem Export anders aus.';

  @override
  String get videoEditorEffectsOnBeat => 'Im Takt';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Takt wird gesucht…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Kein gleichmäßiger Takt in diesem Sound';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Füg Musik hinzu oder schalte den Ton eines Clips ein';

  @override
  String get videoEditorEffectsFollowSound => 'Dem Ton folgen';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Aus';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Alles';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bass';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Mitten';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Höhen';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Ton wird gelesen…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Ton konnte nicht gelesen werden, der Effekt bleibt gleich stark';

  @override
  String get videoEditorEffectSettingsOpen => 'Effekt-Einstellungen';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Einstellungen: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Dauer';

  @override
  String get videoEditorEffectHitRepeat => 'Wiederholen';

  @override
  String get videoEditorEffectHitOnce =>
      'Einmal, dort wo der Effekt auf der Timeline beginnt';

  @override
  String get videoEditorEffectHitInterval => 'Abstand';

  @override
  String get videoEditorEffectLookTitle => 'Aussehen';

  @override
  String get videoEditorEffectHitHorizontal => 'Position horizontal';

  @override
  String get videoEditorEffectHitVertical => 'Position vertikal';

  @override
  String get videoEditorEffectHitReach => 'Reichweite';

  @override
  String get videoEditorEffectHitShake => 'Erschütterung';

  @override
  String get videoEditorEffectHitPunch => 'Zoom-Stoß';

  @override
  String get videoEditorEffectLookReset => 'Aussehen zurücksetzen';

  @override
  String get videoEditorEffectTimingTitle => 'Timing';

  @override
  String get videoEditorEffectTimingReset => 'Timing zurücksetzen';

  @override
  String get videoEditorEffectMotionTitle => 'Bewegung';

  @override
  String get videoEditorEffectMotionReset => 'Bewegung zurücksetzen';

  @override
  String get videoEditorEffectSettingFocus => 'Fokus';

  @override
  String get videoEditorEffectSettingWidth => 'Breite';

  @override
  String get videoEditorEffectSettingDirection => 'Richtung';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertikal';

  @override
  String get videoEditorEffectSettingClockwise => 'Im Uhrzeigersinn';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Gegen den Uhrzeigersinn';

  @override
  String get videoEditorEffectSettingZoomIn => 'Hineinzoomen';

  @override
  String get videoEditorEffectSettingZoomOut => 'Herauszoomen';

  @override
  String get videoEditorEffectSettingSpacing => 'Abstand';

  @override
  String get videoEditorEffectSettingAngle => 'Winkel';

  @override
  String get videoEditorEffectSettingHue => 'Farbton';

  @override
  String get videoEditorEffectSettingLength => 'Länge';

  @override
  String get videoEditorEffectSettingSensitivity => 'Empfindlichkeit';

  @override
  String get videoEditorEffectSettingPosition => 'Position';

  @override
  String get videoEditorEffectSettingWind => 'Wind';

  @override
  String get videoEditorEffectSettingDotSize => 'Punktgröße';

  @override
  String get videoEditorEffectSettingOutline => 'Kontur';

  @override
  String get videoEditorEffectSettingDepth => 'Tiefe';

  @override
  String get videoEditorEffectSettingLevels => 'Stufen';

  @override
  String get videoEditorEffectSettingPixelSize => 'Pixelgröße';

  @override
  String get videoEditorEffectSettingOffset => 'Versatz';

  @override
  String get videoEditorEffectSettingBrushSize => 'Pinselgröße';

  @override
  String get videoEditorEffectSettingDensity => 'Dichte';

  @override
  String get videoEditorEffectSettingGrain => 'Körnung';

  @override
  String get videoEditorEffectSettingGrid => 'Raster';

  @override
  String get videoEditorEffectSettingLayers => 'Ebenen';

  @override
  String get videoEditorEffectSettingShadow => 'Schatten';

  @override
  String get videoEditorEffectSettingFirstInk => 'Erste Farbe';

  @override
  String get videoEditorEffectSettingSecondInk => 'Zweite Farbe';

  @override
  String get videoEditorEffectSettingLeftLight => 'Licht links';

  @override
  String get videoEditorEffectSettingRightLight => 'Licht rechts';

  @override
  String get videoEditorEffectSettingColors => 'Farben';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Original';

  @override
  String get videoEditorEffectSettingSingleColor => 'Eine Farbe';

  @override
  String get videoEditorEffectSettingDelay => 'Verzögerung';

  @override
  String get videoEditorEffectSettingDown => 'Nach unten';

  @override
  String get videoEditorEffectSettingUp => 'Nach oben';

  @override
  String get videoEditorEffectSettingRight => 'Nach rechts';

  @override
  String get videoEditorEffectSettingLeft => 'Nach links';

  @override
  String get videoEditorEffectSettingFrequency => 'Häufigkeit';

  @override
  String get videoEditorEffectSettingDistance => 'Weite';

  @override
  String get videoEditorEffectSettingScanlines => 'Bildzeilen';

  @override
  String get videoEditorEffectSettingGrainSize => 'Körnungsgröße';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Flackern';

  @override
  String get videoEditorEffectSettingGlow => 'Leuchten';

  @override
  String get videoEditorEffectSettingVignette => 'Vignette';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Wellenlänge';

  @override
  String get videoEditorEffectSettingRecLight => 'Blinkendes REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Datumsstempel';

  @override
  String get videoEditorEffectSettingDate => 'Datum';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Uhrzeit';

  @override
  String get videoEditorEffectSettingLightShade => 'Heller Ton';

  @override
  String get videoEditorEffectSettingDarkShade => 'Dunkler Ton';

  @override
  String get videoEditorEffectSettingRange => 'Bereich';

  @override
  String get videoEditorEffectSettingSoftness => 'Weichheit';

  @override
  String get videoEditorEffectSettingShape => 'Form';

  @override
  String get videoEditorEffectSettingLoop => 'Schleife';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Mehr Emojis';

  @override
  String get videoEditorEffectSettingRoll => 'Neigung';

  @override
  String get videoEditorEffectSettingStrength => 'Stärke';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect im Takt';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Anpassungseditor öffnen';

  @override
  String get videoEditorTuneBrightness => 'Helligkeit';

  @override
  String get videoEditorTuneContrast => 'Kontrast';

  @override
  String get videoEditorTuneSaturation => 'Sättigung';

  @override
  String get videoEditorTuneExposure => 'Belichtung';

  @override
  String get videoEditorTuneHue => 'Farbton';

  @override
  String get videoEditorTuneTemperature => 'Temperatur';

  @override
  String get videoEditorTuneTint => 'Tönung';

  @override
  String get videoEditorTuneFade => 'Verblassen';

  @override
  String get videoEditorTuneHighlights => 'Lichter';

  @override
  String get videoEditorTuneShadows => 'Schatten';

  @override
  String get videoEditorTuneVibrance => 'Farbintensität';

  @override
  String get videoEditorTuneSharpen => 'Schärfe';

  @override
  String get videoEditorTuneColor => 'Farbe';

  @override
  String get videoEditorTuneCurve => 'Kurve';

  @override
  String get videoEditorTuneLightness => 'Luminanz';

  @override
  String get videoEditorTuneColorRed => 'Rot';

  @override
  String get videoEditorTuneColorOrange => 'Orange';

  @override
  String get videoEditorTuneColorYellow => 'Gelb';

  @override
  String get videoEditorTuneColorGreen => 'Grün';

  @override
  String get videoEditorTuneColorAqua => 'Aquamarin';

  @override
  String get videoEditorTuneColorBlue => 'Blau';

  @override
  String get videoEditorTuneColorPurple => 'Lila';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Schwarz';

  @override
  String get videoEditorTuneCurveMidtones => 'Mitteltöne';

  @override
  String get videoEditorTuneCurveWhites => 'Weiß';

  @override
  String get videoEditorTuneChanged => 'Geändert';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Hinzufügen';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Mediathek öffnen';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Audio-Editor öffnen';

  @override
  String get videoEditorCaptionsLabel => 'Untertitel';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'Untertitel-Editor öffnen';

  @override
  String get videoEditorCaptionsStyleTab => 'Style';

  @override
  String get videoEditorCaptionsCcOnly => 'Nur CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Zuschauer können die Untertitel ein- und ausschalten.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Die Untertitel sind fest im Video und immer sichtbar.';

  @override
  String get videoEditorCaptionsCueStart => 'Start';

  @override
  String get videoEditorCaptionsCueEnd => 'Ende';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Position im Video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Eigen';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Eigener Stil';

  @override
  String get videoEditorCaptionsCustomApply => 'Anwenden';

  @override
  String get videoEditorCaptionsCustomFont => 'Schrift';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Textfarbe';

  @override
  String get videoEditorCaptionsCustomBackground => 'Hintergrund';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Hintergrundfarbe';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Hervorhebungsfarbe';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animation';

  @override
  String get videoEditorCaptionsAnimationNone => 'Keine';

  @override
  String get videoEditorCaptionsAnimationFade => 'Einblenden';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Feder';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Untertitel';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Wir hören zu…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Wir machen aus deinem Audio Untertitel-Vorschläge.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Untertitel sind fertig';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'Wir konnten keine Sprache hören';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Du kannst die Untertitel trotzdem selbst schreiben.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Spracherkennung ist auf diesem Gerät nicht verfügbar';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Du kannst die Untertitel selbst schreiben.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Spracherkennung ist nicht erlaubt';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Aktiviere sie in den Einstellungen oder schreib die Untertitel selbst.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Die Transkription hat diesmal nicht geklappt';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Du kannst die Untertitel selbst schreiben.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Untertitel selbst schreiben';

  @override
  String get videoEditorCaptionsAddCue => 'Untertitel hinzufügen';

  @override
  String get videoEditorCaptionsCueTextHint => 'Untertiteltext';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Alle Untertitel entfernen';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Untertitel entfernen?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Alle Texte und Zeiten gehen verloren.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Untertitel-Editor schließen';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Untertitel bestätigen';

  @override
  String get videoEditorCaptionsPresetTitle => 'Untertitel-Style';

  @override
  String get videoEditorCaptionsPresetSaved => 'Gespeichert';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Gespeicherte Styles';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Aktuellen Style speichern';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Noch nichts gespeichert. Stell dir einen eigenen Style zusammen, speichere ihn hier und nutze den Look im nächsten Video wieder.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Deine gespeicherten Styles konnten nicht geladen werden.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Name des Styles';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Style speichern';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Speichern';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Style umbenennen';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Umbenennen';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Untertitel, die diesen Style schon nutzen, behalten ihren Look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name anwenden';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Weitere Optionen für $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return '$name zum Sortieren ziehen';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Als „$name“ gespeichert';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Der Style konnte nicht gespeichert werden.';

  @override
  String get videoEditorTitleStylesLabel => 'Styles';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Gespeicherte Styles für diesen Text';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Noch nichts gespeichert. Gestalte deinen Text so, wie er dir gefällt, speichere den Style hier und nutze den Look im nächsten Video wieder.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Text, der diesen Style schon nutzt, behält seinen Look.';

  @override
  String get videoEditorEffectStylesTitle => 'Effekt-Styles';

  @override
  String get videoEditorEffectStylesReadyMade => 'Fertig gemischt';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Heimvideo';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Stummfilm';

  @override
  String get videoEditorEffectStyleDaydream => 'Tagtraum';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Sommerabend';

  @override
  String get videoEditorEffectStyleClubNight => 'Clubnacht';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neonregen';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Geisterstunde';

  @override
  String get videoEditorEffectStyleComicAction => 'Comic-Action';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Effekte dieses Videos speichern';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Ein Style ersetzt die Effekte dieses Videos. Mit Rückgängig holst du sie zurück.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Füge diesem Video zuerst einen Effekt hinzu und speichere den Look dann hier.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Noch nichts gespeichert. Speichere hier deinen Effekt-Mix und gib deinem nächsten Video mit einem Tipp denselben Look.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Videos, die diesen Style schon nutzen, behalten ihre Effekte.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klassisch';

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
  String get videoEditorCaptionsPresetHeadline => 'Schlagzeile';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Schreibmaschine';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Schreibschrift';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegant';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bubble';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Fett';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Verträumt';

  @override
  String get videoEditorCaptionsPresetOcean => 'Ozean';

  @override
  String get videoEditorCaptionsPresetSunny => 'Sonnig';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Handschrift';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Stempel';

  @override
  String get videoEditorCaptionsPresetOutline => 'Kontur';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Spotlight';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Textmarker';

  @override
  String get videoEditorCaptionsPresetGlow => 'Leuchten';

  @override
  String get videoEditorCaptionsPresetComic => 'Comic';

  @override
  String get videoEditorCaptionsPresetCandy => 'Bonbon';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Kino';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Wort-Kasten';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Wort-Pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Mitsingen';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Ein Wort';

  @override
  String get videoEditorCaptionsPresetTyping => 'Tippen';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Kino gelb';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Text-Editor öffnen';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Zeichen-Editor öffnen';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Einen Teil des Videos verwischen oder verpixeln';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Filter-Editor öffnen';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Sticker-Editor öffnen';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizer';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Visualizer hinzufügen, der sich mit dem Sound bewegt';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Farbe des Visualizers';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Balken';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Spiegel';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Welle';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Kreis';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Stimme';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blöcke';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Blob';

  @override
  String get videoEditorAudioVisualizerAdd => 'Visualizer hinzufügen';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Dichte';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Weniger';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Mehr';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reaktion';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Ruhig';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Lebhaft';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Balkenbreite';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Schmal';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Breit';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Beispiel-Beat';

  @override
  String get videoEditorSaveDraftTitle => 'Entwurf speichern?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Bewahre deine Bearbeitungen für später auf oder verwerfe sie und verlasse den Editor.';

  @override
  String get videoEditorSaveDraftButton => 'Entwurf speichern';

  @override
  String get videoEditorDiscardChangesButton => 'Änderungen verwerfen';

  @override
  String get videoEditorKeepEditingButton => 'Weiter bearbeiten';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Drop-Zone zum Löschen von Ebenen';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Loslassen, um Ebene zu löschen';

  @override
  String get videoEditorDoneLabel => 'Fertig';

  @override
  String get videoEditorPlayPauseSemanticLabel =>
      'Video abspielen oder pausieren';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Ungültige Teilungsposition. Beide Clips müssen mindestens $minDurationMs ms lang sein.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Ausgewählten Clip speichern';

  @override
  String get videoEditorSaveClip => 'Clip speichern';

  @override
  String get videoEditorClipSavedSuccess => 'Clip in Mediathek gespeichert';

  @override
  String get videoEditorClipSaveFailed =>
      'Clip konnte nicht gespeichert werden';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Farbwähler';

  @override
  String get videoEditorUndoSemanticLabel => 'Rückgängig';

  @override
  String get videoEditorRedoSemanticLabel => 'Wiederholen';

  @override
  String get videoEditorTextColorSemanticLabel => 'Textfarbe';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Textausrichtung';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Texthintergrund';

  @override
  String get videoEditorTextDontWrap => 'Nicht umbrechen';

  @override
  String get videoEditorTextWrapAtEdges => 'Am Rand umbrechen';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Textstil';

  @override
  String get videoEditorTextOutline => 'Kontur';

  @override
  String get videoEditorTextOutlineThickness => 'Konturstärke';

  @override
  String get videoEditorTextOutlineColor => 'Konturfarbe';

  @override
  String get videoEditorTextShadow => 'Schatten';

  @override
  String get videoEditorTextShadowStrength => 'Schattenstärke';

  @override
  String get videoEditorTextShadowColor => 'Schattenfarbe';

  @override
  String get videoEditorTextLook => 'Effekt';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Glanz';

  @override
  String get videoEditorTextLookHollow => 'Hohl';

  @override
  String get videoEditorTextLookChrome => 'Chrom';

  @override
  String get videoEditorTextLookBreathe => 'Atmen';

  @override
  String get videoEditorTextLookEclipse => 'Finsternis';

  @override
  String get videoEditorTextLookOnFire => 'Feuer';

  @override
  String get videoEditorTextLookGold => 'Gold';

  @override
  String get videoEditorTextLookFillUp => 'Füllstand';

  @override
  String get videoEditorTextLookDrip => 'Tropfend';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Pudding';

  @override
  String get videoEditorTextLookZoomTrail => 'Zoomspur';

  @override
  String get videoEditorTextLookSnowedIn => 'Verschneit';

  @override
  String get videoEditorTextLookDancing => 'Tanzend';

  @override
  String get videoEditorTextLookScramble => 'Entziffern';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Coderegen';

  @override
  String get videoEditorTextLookSplitFlap => 'Klapptafel';

  @override
  String get videoEditorTextLookEarthquake => 'Erdbeben';

  @override
  String get videoEditorTextLookShatter => 'Splitter';

  @override
  String get videoEditorTextLookCoinFlip => 'Münzwurf';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'An Fäden';

  @override
  String get videoEditorTextLookRansomNote => 'Drohbrief';

  @override
  String get videoEditorTextLookMagnifier => 'Lupe';

  @override
  String get videoEditorTextLookLeopard => 'Leopard';

  @override
  String get videoEditorTextLookDiscoBall => 'Discokugel';

  @override
  String get videoEditorTextLookSprayPaint => 'Sprühfarbe';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Purzelnd';

  @override
  String get videoEditorTextLookBlownAway => 'Verweht';

  @override
  String get videoEditorTextLookGooglyEyes => 'Wackelaugen';

  @override
  String get videoEditorTextLookLittleLegs => 'Beinchen';

  @override
  String get videoEditorTextLookRedacted => 'Geschwärzt';

  @override
  String get videoEditorTextLookClouds => 'Wolken';

  @override
  String get videoEditorTextLookWordTiles => 'Buchstabensteine';

  @override
  String get videoEditorTextLookSparkler => 'Wunderkerze';

  @override
  String get videoEditorTextLookContourLines => 'Höhenlinien';

  @override
  String get videoEditorTextLookSlotMachine => 'Spielautomat';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Wirbelwind';

  @override
  String get videoEditorTextLookParachutes => 'Fallschirme';

  @override
  String get videoEditorTextLookStrength => 'Effektstärke';

  @override
  String get videoEditorTextLineHeight => 'Zeilenhöhe';

  @override
  String get videoEditorTextLetterSpacing => 'Zeichenabstand';

  @override
  String get videoEditorTextBold => 'Fett';

  @override
  String get videoEditorTextItalic => 'Kursiv';

  @override
  String get videoEditorTextUnderline => 'Unterstrichen';

  @override
  String get videoEditorTextStrikethrough => 'Durchgestrichen';

  @override
  String get videoEditorTextUppercase => 'Großbuchstaben';

  @override
  String get videoEditorTextCurve => 'Rundung';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Stärke';

  @override
  String get videoEditorTextStrength => 'Stärke';

  @override
  String get videoEditorTextStyleInUse => 'Aktiv';

  @override
  String get videoEditorTextFillSolid => 'Einfarbig';

  @override
  String get videoEditorTextFillGradient => 'Verlauf';

  @override
  String get videoEditorTextGradientPresets => 'Vorlagen';

  @override
  String get videoEditorTextGradientColors => 'Farben';

  @override
  String get videoEditorTextGradientAddColor => 'Farbe hinzufügen';

  @override
  String get videoEditorTextGradientRemoveColor => 'Letzte Farbe entfernen';

  @override
  String get videoEditorTextGradientSunset => 'Sonnenuntergang';

  @override
  String get videoEditorTextGradientOcean => 'Ozean';

  @override
  String get videoEditorTextGradientRainbow => 'Regenbogen';

  @override
  String get videoEditorTextGradientMint => 'Minze';

  @override
  String get videoEditorTextGradientCandy => 'Bonbon';

  @override
  String get videoEditorTextGradientAurora => 'Polarlicht';

  @override
  String get videoEditorTextGradientLeftToRight => 'Von links nach rechts';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Von oben links nach unten rechts';

  @override
  String get videoEditorTextGradientTopToBottom => 'Von oben nach unten';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Von oben rechts nach unten links';

  @override
  String get videoEditorTextGradientRightToLeft => 'Von rechts nach links';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Von unten rechts nach oben links';

  @override
  String get videoEditorTextGradientBottomToTop => 'Von unten nach oben';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Von unten links nach oben rechts';

  @override
  String get videoEditorFontSemanticLabel => 'Schriftart';

  @override
  String get videoEditorFontCategorySans => 'Serifenlos';

  @override
  String get videoEditorFontCategoryHeadline => 'Headline';

  @override
  String get videoEditorFontCategoryScript => 'Schreib- & Handschrift';

  @override
  String get videoEditorFontCategorySerif => 'Mit Serifen';

  @override
  String get videoEditorFontCategoryEffect => 'Outline & Effekt';

  @override
  String get videoEditorFontCategoryMono => 'Mono & Tech';

  @override
  String get videoEditorFontCategoryThemed => 'Themenschriften';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Andere Schriftsysteme';

  @override
  String get videoEditorStickerCategoryParty => 'Party und Musik';

  @override
  String get videoEditorStickerCategoryHands => 'Hände und Gesichter';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro und Technik';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport und Reisen';

  @override
  String get videoEditorStickerCategorySigns => 'Schilder';

  @override
  String get videoEditorStickerCategoryEveryday => 'Alltag und Beauty';

  @override
  String get videoEditorNoStickersFound => 'Keine Sticker gefunden';

  @override
  String get videoEditorNoStickersAvailable => 'Keine Sticker verfügbar';

  @override
  String get videoEditorFailedLoadStickers =>
      'Sticker konnten nicht geladen werden';

  @override
  String get videoEditorVoiceOverLabel => 'Voiceover';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Aufnahme $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Voiceover aufnehmen';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Aufnahme starten';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Aufnahme stoppen';

  @override
  String get videoEditorVoiceOverHint =>
      'Zum Aufnehmen tippen. Nimm so viele Takes auf, wie du möchtest.';

  @override
  String get videoEditorCensorHint => 'Zieh über das, was du verbergen willst.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufnahmen',
      one: '1 Aufnahme',
      zero: 'Noch keine Aufnahmen',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Letzte Aufnahme löschen';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Mikrofonzugriff erforderlich';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Erlaube den Mikrofonzugriff, um ein Voiceover aufzunehmen.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Einstellungen öffnen';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Aufnahme gestartet';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Aufnahme gespeichert';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Aufnahme ist länger als dein Video';

  @override
  String get videoEditorPlaySemanticLabel => 'Abspielen';

  @override
  String get videoEditorPauseSemanticLabel => 'Pausieren';

  @override
  String get videoEditorVolumeSemanticLabel => 'Lautstärke anpassen';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Lautstärke $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Zum Anpassen schieben';

  @override
  String get videoEditorDetachLabel => 'Ablösen';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Ausgewählten Clip von der Timeline ablösen';

  @override
  String get videoEditorDetachTitle => 'Clip ablösen';

  @override
  String get videoEditorDetachDescription =>
      'Der Clip wandert auf die Leinwand, wo du ihn frei platzieren kannst. Was nimmt seinen Platz auf der Timeline ein?';

  @override
  String get videoEditorDetachReplaceRemove => 'Nichts';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Lücke schließen – alles danach startet früher.';

  @override
  String get videoEditorDetachReplaceColor => 'Farbe';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Hält eine Farbfläche so lange, wie der Clip lief.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Nimm ein Standbild auf, das seinen Platz hält.';

  @override
  String get videoEditorDetachedClipLabel => 'Abgelöster Clip';

  @override
  String get videoEditorDetachProgressLabel => 'Clip wird losgelöst …';

  @override
  String get videoEditorDetachFailed =>
      'Der Clip konnte nicht abgelöst werden. Deine Timeline bleibt unverändert.';

  @override
  String get videoEditorFreezeFrameLabel => 'Einfrieren';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Bild unter dem Abspielkopf einfrieren';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Bild wird eingefroren …';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Das Bild konnte nicht eingefroren werden. Deine Timeline bleibt unverändert.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Setz den Abspielkopf auf den ausgewählten Clip, um ein Bild einzufrieren.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Das Foto konnte nicht geladen werden.';

  @override
  String get videoEditorReattachLabel => 'Zur Timeline';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Ausgewählten Clip zurück auf die Timeline legen';

  @override
  String get videoEditorBackdropLabel => 'Hintergrund';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Den Hintergrund dieses Platzes ändern';

  @override
  String get videoEditorBackdropTitle => 'Hintergrund ändern';

  @override
  String get videoEditorBackdropDescription =>
      'Dieser Platz hält ein Standbild, so lange wie der abgelöste Clip lief. Was soll es zeigen?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Wähle eine Farbfläche – oder ändere die, die gerade da ist.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Nimm ein neues Standbild auf, das den Platz hält.';

  @override
  String get videoEditorBackdropProgressLabel => 'Hintergrund wird geändert …';

  @override
  String get videoEditorBackdropFailed =>
      'Der Hintergrund konnte nicht geändert werden. Der Platz behält den bisherigen.';

  @override
  String get videoEditorChromaKeyLabel => 'Farbmaske';

  @override
  String get videoEditorChromaKeyTitle => 'Farbmaske';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Farbmaske für diesen Clip einrichten';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Farbmasken-Änderungen verwerfen';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Farbmaske anwenden';

  @override
  String get videoEditorOpacityLabel => 'Deckkraft';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Festlegen, wie durchsichtig die ausgewählte Ebene ist';

  @override
  String get videoEditorBlendLabel => 'Mischen';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Ausgewählte Ebene mit dem Video darunter mischen';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Multiplizieren';

  @override
  String get videoEditorBlendModeScreen => 'Negativ multiplizieren';

  @override
  String get videoEditorBlendModeOverlay => 'Ineinanderkopieren';

  @override
  String get videoEditorBlendModeSoftLight => 'Weiches Licht';

  @override
  String get videoEditorBlendModeDarken => 'Abdunkeln';

  @override
  String get videoEditorBlendModeLighten => 'Aufhellen';

  @override
  String get videoEditorBlendModeAdd => 'Addieren';

  @override
  String get videoEditorBlendModeDifference => 'Differenz';

  @override
  String get videoEditorShapeMaskLabel => 'Formmaske';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Ausgewähltes Element in einer Form zeigen';

  @override
  String get videoEditorShapeMaskHint =>
      'Zieh, um die Form zu verschieben. Mit zwei Fingern änderst du ihre Größe oder drehst sie, an einem Griff ziehst du sie in die Länge.';

  @override
  String get videoEditorShapeMaskNone => 'Keine';

  @override
  String get videoEditorShapeMaskCustom => 'Eigene';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Tippe, um Punkte um den Bereich zu setzen.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Tippe auf den ersten Punkt, um die Form zu schließen.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Zieh an Punkten, um sie zu verschieben. Kleine Kreise fügen neue hinzu.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Punkt löschen';

  @override
  String get videoEditorShapeMaskCircle => 'Kreis';

  @override
  String get videoEditorShapeMaskRectangle => 'Rechteck';

  @override
  String get videoEditorShapeMaskHeart => 'Herz';

  @override
  String get videoEditorShapeMaskStar => 'Stern';

  @override
  String get videoEditorShapeMaskTriangle => 'Dreieck';

  @override
  String get videoEditorShapeMaskDiamond => 'Raute';

  @override
  String get videoEditorShapeMaskHexagon => 'Sechseck';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Sprechblase';

  @override
  String get videoEditorShapeMaskLinear => 'Linear';

  @override
  String get videoEditorShapeMaskInvert => 'Umkehren';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Weichheit';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Scharf';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Weich';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Ecken';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Eckig';

  @override
  String get videoEditorShapeMaskCornersRound => 'Rund';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Füge einen Keyframe hinzu, versetz den Abspielkopf und öffne dann die Maske erneut, um die Form zu verschieben, zu skalieren, zu drehen oder weicher zu machen. Sie gleitet von Keyframe zu Keyframe.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Keyframes der Formmaske bearbeiten';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Hintergrund';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Automatisch erkennen';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Grün';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Blau';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Maskierte Farbe';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Stärke';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Wie viel von der maskierten Farbe verschwindet';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Weiche Kante';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Macht den Ausschnitt weicher, damit Haare nicht ausfransen';

  @override
  String get videoEditorChromaKeySpillLabel => 'Farbstich entfernen';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Zieht den Farbstich der maskierten Farbe von deinem Motiv ab';

  @override
  String get videoEditorChromaKeyFineTune => 'Feinabstimmung';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Ersetzen durch';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Nichts';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Schwarz';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Farbe';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Was hinter dem Clip liegt, scheint durch.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Du willst den Hintergrund tauschen? Eine kräftige Farbe oder eine gleichmäßig beleuchtete weiße Wand klappt, solange sie das ganze Bild füllt und du sie nicht trägst.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Am Bildrand war keine einheitliche Farbe zu finden. Wähl die Farbe stattdessen von Hand.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Das Lesen des Clips hat zu lange gedauert. Versuch „Automatisch erkennen“ noch mal – oder wähl die Farbe von Hand.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Tippe auf die Farbe, die verschwinden soll';

  @override
  String get videoEditorChromaKeyDetecting => 'Farbe wird gesucht…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Clip auswählen';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Deine Bibliothek ist leer. Speicher erst einen Clip, dann kannst du ihn als Hintergrund nutzen.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Das Bild konnte nicht geladen werden.';

  @override
  String get videoEditorChromaKeyRemove => 'Farbmaske entfernen';

  @override
  String get videoEditorChromaKeyFailed =>
      'Die Farbmaske konnte nicht angewendet werden. Dein Clip bleibt unverändert.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Die Farbmaske konnte nicht entfernt werden. Dein Clip bleibt unverändert.';

  @override
  String get videoEditorChromaKeyApplying => 'Farbmaske wird angewendet …';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Dieses Gerät kann die Live-Vorschau nicht zeigen. Deine Einstellungen wirken beim Export trotzdem.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Löschen';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Ausgewähltes Element löschen';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Frames pro Bild';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Frames',
      one: '1 Frame',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Frames';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count Frames pro Bild';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Stop-Motion-Bild $position von $total';
  }

  @override
  String get videoEditorEditLabel => 'Bearbeiten';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Ausgewähltes Element bearbeiten';

  @override
  String get videoEditorDuplicateLabel => 'Duplizieren';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Ausgewähltes Element duplizieren';

  @override
  String get videoEditorCombineLabel => 'Zusammenführen';

  @override
  String get videoEditorSeparateLabel => 'Trennen';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Zeichnung in einzelne Striche trennen';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Ausgewählte Zeichnungen zu einer Ebene zusammenführen';

  @override
  String get videoEditorSplitLabel => 'Teilen';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Ausgewählten Clip teilen';

  @override
  String get videoEditorExtractAudioLabel => 'Audio extrahieren';

  @override
  String get videoEditorClipAudioTitle => 'Clip-Audio';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Audio aus Clip extrahieren und Original stummschalten';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Audio kann nicht extrahiert werden: Clip ist lokal nicht verfügbar.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Audio konnte nicht extrahiert werden. Bitte erneut versuchen.';

  @override
  String get videoEditorSpeedLabel => 'Geschwindigkeit';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Wiedergabegeschwindigkeit für ausgewählten Clip festlegen';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Wiedergabegeschwindigkeit für ausgewählten Sound festlegen';

  @override
  String get videoEditorReverseLabel => 'Rückwärts';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Rückwärtswiedergabe für ausgewählten Clip umschalten';

  @override
  String get videoEditorReverseProgressLabel =>
      'Einen Moment, wir drehen deinen Clip rückwärts';

  @override
  String get videoEditorTransformLabel => 'Transformieren';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Ausgewählten Clip zuschneiden, drehen oder spiegeln';

  @override
  String get videoEditorTransformProgressLabel =>
      'Einen Moment, wir transformieren deinen Clip';

  @override
  String get videoEditorTransformFailed =>
      'Clip konnte nicht transformiert werden. Bitte versuche es erneut.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Transformieren nicht möglich: Clip ist nicht lokal verfügbar.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Ausgewähltes Frame zuschneiden, drehen oder spiegeln';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Einen Moment, wir transformieren dein Frame';

  @override
  String get videoEditorTransformFrameFailed =>
      'Frame konnte nicht transformiert werden. Bitte versuche es erneut.';

  @override
  String get videoEditorTransformRotateLabel => 'Drehen';

  @override
  String get videoEditorTransformFlipLabel => 'Spiegeln';

  @override
  String get videoEditorTransformResetLabel => 'Zurücksetzen';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'Transformation anwenden';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Transformation abbrechen';

  @override
  String get videoEditorTransformPlayLabel => 'Abspielen';

  @override
  String get videoEditorTransformPauseLabel => 'Pause';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Rückwärtsdrehen nicht möglich: Clip ist lokal nicht verfügbar.';

  @override
  String get videoEditorReverseFailed =>
      'Clip konnte nicht rückwärts gedreht werden. Bitte erneut versuchen.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Boomerang für ausgewählten Clip umschalten';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Ausgewählte Clips zu einem Boomerang machen';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Einen Moment, wir machen deinen Boomerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Ein Boomerang spielt dein Material zweimal ab. Kürze es zuerst auf $seconds s oder weniger.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Boomerang nicht möglich: Clip ist lokal nicht verfügbar.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Das Originalmaterial ist nicht mehr da, deshalb bleibt dieser Clip ein Boomerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Boomerang konnte nicht erstellt werden. Bitte erneut versuchen.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilisieren';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Stabilisierung für ausgewählten Clip umschalten';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Einen Moment, wir stabilisieren deinen Clip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Zoomt leicht hinein, damit das Bild ruhig bleibt.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Einen Moment, wir holen das Original zurück';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Stabilisieren nicht möglich: Clip ist lokal nicht verfügbar.';

  @override
  String get videoEditorStabilizeFailed =>
      'Clip konnte nicht stabilisiert werden. Bitte erneut versuchen.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Das Originalmaterial ist nicht mehr da, deshalb bleibt dieser Clip stabilisiert.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Stabilisierung konnte nicht ausgeschaltet werden. Bitte erneut versuchen.';

  @override
  String get videoEditorSpeedSheetTitle => 'Clip-Geschwindigkeit';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Sound-Geschwindigkeit';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Geschwindigkeit $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Konstant';

  @override
  String get videoEditorSpeedModeCurve => 'Kurve';

  @override
  String get videoEditorSpeedSmoothTitle => 'Flüssige Zeitlupe';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Mischt Bilder, damit die Zeitlupe fließt. Schnelle Bewegungen können Geisterbilder hinterlassen.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Mach den Clip langsamer als 1×, um ihn zu glätten.';

  @override
  String get videoEditorSpeedCurveCustom => 'Eigene';

  @override
  String get videoEditorSpeedCurveMontage => 'Montage';

  @override
  String get videoEditorSpeedCurveHero => 'Held';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet Time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Schnell rein';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Schnell raus';

  @override
  String get videoEditorSpeedCurveHint =>
      'Zieh einen Punkt nach oben für schneller, nach unten für langsamer';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Geschwindigkeitspunkt $index von $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Dauert $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Ein-/Ausblenden';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Ein- und Ausblenden für ausgewählten Sound festlegen';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Ein- und Ausblenden für ausgewählten Effekt festlegen';

  @override
  String get videoEditorFadeSheetTitle => 'Ein- & Ausblenden';

  @override
  String get videoEditorFadeInLabel => 'Einblenden';

  @override
  String get videoEditorFadeOutLabel => 'Ausblenden';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Ausgewählten Sound leiser machen, während jemand spricht';

  @override
  String get videoEditorFitClipsLabel => 'Clips anpassen';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Clips an diesen Sound anpassen';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Clips von diesem Sound lösen';

  @override
  String get videoEditorClipsFitToSound =>
      'Die Clips passen zum Sound. Trimmst du einen, passen sich die anderen an.';

  @override
  String get videoEditorClipsUnlockedFromSound => 'Clips vom Sound gelöst.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Zu viele Clips für diesen Sound.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clips an diesen Sound gekoppelt';

  @override
  String get videoEditorDuckingSheetTitle => 'Platz für Stimmen';

  @override
  String get videoEditorDuckingSwitchLabel => 'Leiser, während jemand spricht';

  @override
  String get videoEditorDuckingDescription =>
      'Wird leiser, sobald das Voiceover spricht, und kommt danach wieder.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Nimm ein Voiceover auf, dann wird dieser Sound leiser, sobald du sprichst.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Wie viel leiser';

  @override
  String get videoEditorVoiceEffectLabel => 'Stimme';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Stimmeffekt zum ausgewählten Sound hinzufügen';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Stimmeffekte';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Helium';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Tief';

  @override
  String get videoEditorVoiceEffectRobot => 'Roboter';

  @override
  String get videoEditorVoiceEffectEcho => 'Echo';

  @override
  String get videoEditorVoiceEffectReverb => 'Hall';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Unter Wasser';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + Reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Tonhöhe';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Genau wie aufgenommen';

  @override
  String get videoEditorVoiceEffectHighPitchDescription =>
      'Hoch und quietschig';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Tief und mächtig';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Monoton und metallisch';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Kommt immer wieder zurück';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Klingt nach wie in einem großen Saal';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Dünn, wie an einem alten Telefon';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Laut und kratzig';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'Dumpf und wabernd';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Langsam, tief und verträumt';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Weniger Rauschen';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Entfernt Rauschen, Lüfter- und Raumgeräusche';

  @override
  String get videoEditorVoiceEffectApplying => 'Stimmeffekt wird angewendet';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Stimme konnte nicht geändert werden. Versuch es nochmal.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Bässe, Mitten und Höhen des ausgewählten Clips ändern';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Bässe, Mitten und Höhen des ausgewählten Sounds ändern';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Klare Stimme';

  @override
  String get videoEditorEqualizerBassy => 'Mehr Bass';

  @override
  String get videoEditorEqualizerBright => 'Heller';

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
      'Zieh einen Punkt nach oben oder unten';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency absenken';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency anheben';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Übergang';

  @override
  String get videoEditorTransitionNone => 'Kein';

  @override
  String get videoEditorTransitionDissolve => 'Überblenden';

  @override
  String get videoEditorTransitionFadeToBlack => 'Schwarzblende';

  @override
  String get videoEditorTransitionFadeToWhite => 'Weißblende';

  @override
  String get videoEditorTransitionSlide => 'Schieben';

  @override
  String get videoEditorTransitionPush => 'Verdrängen';

  @override
  String get videoEditorTransitionWipe => 'Wischen';

  @override
  String get videoEditorTransitionZoomIn => 'Reinzoomen';

  @override
  String get videoEditorTransitionZoomOut => 'Rauszoomen';

  @override
  String get videoEditorTransitionSpin => 'Drehen';

  @override
  String get videoEditorTransitionWhipPan => 'Reißschwenk';

  @override
  String get videoEditorTransitionBlur => 'Verwischen';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Blitz';

  @override
  String get videoEditorTransitionIris => 'Kreisblende';

  @override
  String get videoEditorTransitionStretch => 'Strecken';

  @override
  String get videoEditorTransitionLightLeak => 'Lichteinfall';

  @override
  String get videoEditorTransitionClockWipe => 'Uhrblende';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Diagonales Wischen';

  @override
  String get videoEditorTransitionFlip => 'Wenden';

  @override
  String get videoEditorTransitionCube => 'Würfel';

  @override
  String get videoEditorTransitionInk => 'Tinte';

  @override
  String get videoEditorTransitionGlass => 'Glasbruch';

  @override
  String get videoEditorTransitionWave => 'Wasserwelle';

  @override
  String get videoEditorTransitionSmoke => 'Rauch';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Übergang bearbeiten';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Loop-Übergang';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Loop-Übergang bearbeiten';

  @override
  String get videoEditorTransitionDuration => 'Dauer';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Gekürzt, damit sie sich nicht mit dem benachbarten Übergang überlappt.';

  @override
  String get videoEditorTransitionCurve => 'Kurve';

  @override
  String get videoEditorTransitionDirection => 'Richtung';

  @override
  String get videoEditorTransitionDirectionLeft => 'Links';

  @override
  String get videoEditorTransitionDirectionRight => 'Rechts';

  @override
  String get videoEditorTransitionDirectionUp => 'Oben';

  @override
  String get videoEditorTransitionDirectionDown => 'Unten';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Oben links';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Oben rechts';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Unten links';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Unten rechts';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Animationskurve $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animation';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Ebenen-Animation bearbeiten';

  @override
  String get videoEditorKeyframeAdd => 'Keyframe hinzufügen';

  @override
  String get videoEditorKeyframeRemove => 'Keyframe entfernen';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Zum Keyframe bei $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Keyframes';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Keyframes der Ebene bearbeiten';

  @override
  String get videoEditorKeyframesHint =>
      'Füge einen Keyframe hinzu, versetz den Abspielkopf und verschieb, skalier oder dreh dann die Ebene. Sie gleitet von Keyframe zu Keyframe.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Füge einen Keyframe hinzu, versetz den Abspielkopf und zieh, zoom oder dreh dann das Video. Es gleitet von Keyframe zu Keyframe.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Clip schwenken, zoomen und drehen';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Abspielkopf im Clip';

  @override
  String get videoEditorTrackLabel => 'Verfolgen';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Ebene etwas Bewegtem folgen lassen';

  @override
  String get videoEditorTrackRegionHint =>
      'Zieh den Rahmen um das, dem es folgen soll';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'Rahmengröße ändern';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Verfolgen starten';

  @override
  String get videoEditorTrackProgressLabel => 'Verfolge es durch den Clip …';

  @override
  String get videoEditorTrackUnavailable =>
      'Auf diesem Clip geht Verfolgen nicht.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Das ließ sich nicht verfolgen. Rahme etwas mit mehr Details ein.';

  @override
  String get videoEditorTrackFailed =>
      'Verfolgen hat nicht geklappt. Versuch es noch mal.';

  @override
  String get videoEditorTrackLostPartway =>
      'Unterwegs aus den Augen verloren. Ab da bleibt die Ebene stehen.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Effekt etwas Bewegtem folgen lassen';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Unterwegs aus den Augen verloren. Ab da bleibt der Effekt stehen.';

  @override
  String get videoEditorEffectFollowsFramed =>
      'Folgt dem, was du eingerahmt hast';

  @override
  String get videoEditorEffectStopFollowing => 'Nicht mehr folgen';

  @override
  String get videoEditorLoopLabel => 'Loop ausrichten';

  @override
  String get videoEditorLoopSemanticLabel => 'Loop ausrichten';

  @override
  String get videoEditorLoopAlreadySmooth => 'Das loopt schon flüssig.';

  @override
  String get videoEditorLoopFailed =>
      'Der Loop konnte nicht geprüft werden. Versuch es noch mal.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Dieser Loop lässt sich nicht ausrichten';

  @override
  String get videoEditorLoopUnavailableBody =>
      '„Loop ausrichten“ passt das Ende deines Videos an den Anfang an, damit es sich ohne sichtbaren Sprung wiederholt.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Hier unterscheidet sich das letzte Bild zu stark vom ersten. Am besten klappt es, wenn dein Video so endet, wie es angefangen hat.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Dafür braucht es einfache Videoclips, ohne Übergänge, Tempokurven, Masken, Keyframes, Fotos oder Stop-Motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Das geht nur bei Videos bis $seconds Sekunden.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Deine letzte Änderung wird noch verarbeitet. Versuch es gleich noch einmal.';

  @override
  String get videoEditorKeyframeEffect => 'Effekt';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Bewegung von Keyframe $from zu $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Eingang';

  @override
  String get videoEditorLayerAnimationLeave => 'Ausgang';

  @override
  String get videoEditorLayerAnimationFade => 'Überblenden';

  @override
  String get videoEditorLayerAnimationScale => 'Skalieren';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Skalieren von';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Loop';

  @override
  String get videoEditorLayerAnimationWiggle => 'Wackeln';

  @override
  String get videoEditorLayerAnimationBounce => 'Hüpfen';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Schreibmaschine';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Wort für Wort';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Strich für Strich';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulsieren';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Schrumpfen auf';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Neigung';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Höhe';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Seitlich';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Kopfüber';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Eigener Punkt';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Tippe im Video an, von wo aus es hereingleiten soll';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Tippe im Video an, wohin es hinausgleiten soll';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Timeline-Bearbeitung abschließen';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Vorschau abspielen';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Vorschau pausieren';

  @override
  String get videoEditorAudioUntitledSound => 'Unbenannter Sound';

  @override
  String get videoEditorAudioUseSound => 'Verwenden';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Sound-Details öffnen';

  @override
  String get videoEditorAudioFileMissing =>
      'Audiodatei nicht mehr auf dem Gerät';

  @override
  String get videoEditorAudioUntitled => 'Unbenannt';

  @override
  String get videoEditorAudioAddAudio => 'Audio hinzufügen';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Keine Sounds verfügbar';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Sounds erscheinen hier, wenn Creator Audio teilen';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Sounds konnten nicht geladen werden';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Wähle den Audiobereich für dein Video aus';

  @override
  String get videoEditorAudioSnapToBeat => 'Im Takt einrasten';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Beats',
      one: '1 Beat',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Loop-Länge';

  @override
  String get videoEditorAudioCategoryCommunity => 'Community';

  @override
  String get videoEditorAudioCategoryMySounds => 'Meine Sounds';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Effekte';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Radiergummi-Werkzeug';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Marker-Werkzeug';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Bleistift-Werkzeug';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Neon-Werkzeug';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Regenbogen-Werkzeug';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Kalligrafie-Werkzeug';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Vermeide es, Inhalte hinter diesen Bereichen zu platzieren.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originale';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Wir konnten die Animation für $names nicht herunterladen.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Wir konnten einen Effekt in diesem Video nicht herunterladen. Die Vorschau läuft ohne ihn.';

  @override
  String get videoEditorLookBlocked =>
      'Ein Effekt in diesem Video ist nicht mehr verfügbar und wird nicht mehr angezeigt.';

  @override
  String get videoEditorEffectUnsupported =>
      'Ein Effekt in diesem Video funktioniert auf diesem Gerät nicht und wird nicht angezeigt.';

  @override
  String get videoEditorStickersStill => 'Statisch';

  @override
  String get videoEditorStickersAnimated => 'Animiert';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Statische oder animierte Sticker';

  @override
  String get videoEditorStickerSearchHint => 'Sticker suchen...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Erwähnung';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Sound';

  @override
  String get videoEditorSocialStickerMentionSample => 'deinname';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Person auswählen';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Die Person wird in deinem Post erwähnt und benachrichtigt.';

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
      other: '+$count weitere',
      one: '+$count weitere',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Lena';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Jonas';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Jemanden hinzufügen';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$name entfernen';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return '$name zum Sortieren ziehen';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Füge mindestens zwei Personen hinzu.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Mehr Personen passen nicht auf einen Sticker.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Alle darauf werden in deinem Post erwähnt und benachrichtigt.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Hashtag eingeben';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Wird auch zu den Hashtags deines Posts hinzugefügt.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Eine Zeile Songtext (optional)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Webadresse';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Titel (optional)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Die Adresse wird deinem Post hinzugefügt.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Das ist noch keine Webadresse.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Alle meine Rezepte';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Titel';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Wähl eine deiner öffentlichen Listen. Zuschauer tippen auf den Sticker und öffnen sie.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Noch keine öffentlichen Listen. Listen, die du in deinem Profil öffentlich machst, erscheinen hier.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Private Listen sehen Zuschauer nicht. Mach eine in deinem Profil öffentlich, dann kannst du sie hier wählen.';

  @override
  String get videoEditorSocialStickerChallenge => 'Challenge';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Zuschauer tippen darauf, öffnen die Challenge und machen mit.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interaktiv';

  @override
  String get videoEditorSocialStickerCountdown => 'Countdown';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Sommer';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Worauf zählst du runter?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Zuschauer sehen die verbleibende Zeit und können sich erinnern lassen.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Dieser Moment ist vorbei. Wähl einen neuen.';

  @override
  String get videoEditorSocialStickerRsvp => 'Bin dabei';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Skate-Session';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Was steht an?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Zuschauer können zusagen und werden zum Start erinnert.';

  @override
  String get videoEditorSocialStickerReply => 'Antwort';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Zuschauer tippen darauf und sehen, worauf du antwortest.';

  @override
  String get videoEditorSocialStickerPoll => 'Umfrage';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Slider';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Welches?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Ja';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Nein';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine startete im Jahr…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Wie hungrig bist du?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Stell eine Frage';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Antwort $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Antwort $number entfernen';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Antwort $number als richtig markieren';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Antwort hinzufügen';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Zuschauer sehen das Ergebnis, sobald sie abgestimmt haben. Stimmen sind öffentlich.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Hak die richtige Antwort ab. Zuschauer sehen sie, sobald sie geantwortet haben.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Zuschauer ziehen das Emoji, um zu antworten, und sehen, wo es im Schnitt landet.';

  @override
  String get videoEditorSocialStickerQuestion => 'Frage';

  @override
  String get videoEditorSocialStickerAddYours => 'Du bist dran';

  @override
  String get videoEditorSocialStickerReplies => 'Antworten';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Frag mich alles';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Zeig dein Schreibtisch-Setup';

  @override
  String get videoEditorSocialStickerRepliesSample =>
      'Antworte mit einem Video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Deine Frage';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Was sollen die Leute zeigen?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Titel';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Antworten kommen bei dir als private Nachrichten an.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Wer zuschaut, antwortet mit einem eigenen Video. Jede Antwort bekommt diesen Hashtag und verlinkt zurück auf dein Video.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Zeigt, wer mit einem Video auf dieses Video geantwortet hat. Ein Tipp darauf öffnet die Antworten.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Wer antworten kann';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Alle';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Freundeskreis';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Nur ich';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Nur Leute, denen du folgst, können mitmachen. Alle anderen sehen den Sticker, sobald jemand mitgemacht hat.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Der Sticker zeigt nur Video-Antworten von Leuten, denen du folgst. Alle anderen sehen ihn, sobald jemand von ihnen geantwortet hat.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Nur du kannst mitmachen. Niemand sonst sieht den Sticker, bis du mitgemacht hast.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Der Sticker zeigt nur deine eigenen Video-Antworten. Niemand sonst sieht ihn, bis du geantwortet hast.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Dieser Sticker bleibt in diesem Rahmen, damit man ihn antippen kann';

  @override
  String get videoEditorSocialStickerSoundNote => 'Note';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Schallplatte';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Kassette';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Player';

  @override
  String get videoEditorInfoStickerTime => 'Uhrzeit';

  @override
  String get videoEditorInfoStickerDate => 'Datum';

  @override
  String get videoEditorInfoStickerLocation => 'Ort';

  @override
  String get videoEditorInfoStickerWeather => 'Wetter';

  @override
  String get videoEditorInfoStickerAltitude => 'Höhe';

  @override
  String get videoEditorInfoStickerBattery => 'Akku';

  @override
  String get videoEditorInfoStickerStyleLight => 'Hell';

  @override
  String get videoEditorInfoStickerStyleDark => 'Dunkel';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Grün';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Umriss';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analog';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Glas';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Gelb';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Schlicht';

  @override
  String get videoEditorInfoStickerChangePlace => 'Ort ändern';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Die Ortssuche ist auf diesem Gerät nicht verfügbar.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Aufnahme · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Jetzt · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Heute · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Tageszähler';

  @override
  String get videoEditorInfoStickerSun => 'Sonne';

  @override
  String get videoEditorInfoStickerMoon => 'Mond';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC-Timer';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Camcorder';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Tag $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Tag $day von $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Tag';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Anzahl Tage (optional)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Flagge';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globus';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Karte';

  @override
  String get videoEditorInfoStickerMoonNew => 'Neumond';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Zunehmende Sichel';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Erstes Viertel';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Zunehmender Mond';

  @override
  String get videoEditorInfoStickerMoonFull => 'Vollmond';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Abnehmender Mond';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Letztes Viertel';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Abnehmende Sichel';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Nach Stadt oder Ort suchen';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Keine Orte gefunden';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Die Ortssuche hat nicht geklappt. Versuch\'s nochmal.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'In dein Video kommt nur der Ortsname, nie dein genauer Standort.';

  @override
  String get videoEditorInfoStickerLoading => 'Lädt…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Das konnte nicht geladen werden. Versuch\'s nochmal.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Daten von MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Für ältere Videos gibt es kein Wetter, das ist das Wetter von jetzt.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Sonnig';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Klare Nacht';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Teils bewölkt';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Bewölkt';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Nebel';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Regen';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Schauer';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Schnee';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Gewitter';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Die Zeiten sind in der Zeitzone deines Handys.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatur';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Einheit';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Akkustand';

  @override
  String get videoEditorInfoStickerAdd => 'Sticker hinzufügen';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Schriftart auswählen';

  @override
  String get videoEditorFontUnknown => 'Unbekannt';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Der Abspielkopf muss innerhalb des ausgewählten Clips liegen, um zu teilen.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Anfang trimmen';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Ende trimmen';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Ziehe die Griffe, um die Clip-Dauer anzupassen';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Clip $index wird gezogen';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index von $total, $duration Sekunden';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Lange drücken zum Neuordnen';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Nach links verschieben';

  @override
  String get videoEditorTimelineClipMoveRight => 'Nach rechts verschieben';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index von $total, ausgewählt';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index von $total, nicht ausgewählt';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Auswählen';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Mehrere Clips auswählen';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Auswahl abschließen';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips ausgewählt',
      one: '1 Clip ausgewählt',
      zero: 'Keine Clips ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Auswahl der Zeichnungen abschließen';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Ausgewählte Zeichnungen löschen';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeichnungen ausgewählt',
      one: '1 Zeichnung ausgewählt',
      zero: 'Keine Zeichnungen ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Auswahl der Sticker abschließen';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Ausgewählte Sticker löschen';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sticker ausgewählt',
      one: '1 Sticker ausgewählt',
      zero: 'Keine Sticker ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Ausgewählte Sticker zu einer Ebene zusammenführen';

  @override
  String get videoEditorCopyStyleLabel => 'Stil kopieren';

  @override
  String get videoEditorPasteStyleLabel => 'Stil einfügen';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Stil dieses Clips kopieren';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Stil dieser Ebene kopieren';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Kopierten Stil auf diesen Clip übertragen';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Kopierten Stil auf diese Ebene übertragen';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Kopierten Stil auf die ausgewählten Clips übertragen';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Kopierten Stil auf die ausgewählten Ebenen übertragen';

  @override
  String get videoEditorStyleCopied => 'Stil kopiert';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die Farbmaske konnte nicht auf $count Clips übertragen werden. Der Rest des Stils ist drauf.',
      one: 'Die Farbmaske konnte nicht auf 1 Clip übertragen werden. Der Rest des Stils ist drauf.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ebenen ausgewählt',
      one: '1 Ebene ausgewählt',
      zero: 'Keine Ebenen ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Ausgewählte Ebenen löschen';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Auswahl der Ebenen abschließen';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Mehrere Ebenen auswählen';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sticker',
      one: '1 Sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Zusammenführen';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Ausgewählte Clips zusammenführen';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Ausgewählte Clips löschen';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Ausgewählte Frames löschen';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Ausgewählte Frames umkehren';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Ausgewählte Frames duplizieren';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Dein Video braucht mindestens ${seconds}s – nimm noch ein paar Frames auf.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Einen Moment, wir führen deine Clips zusammen';

  @override
  String get videoEditorMergeFailed =>
      'Clips konnten nicht zusammengeführt werden. Bitte versuche es erneut.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Einen Moment, wir machen aus deinen Bildern einen Clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Aus den Bildern konnte kein Clip werden. Deine Timeline bleibt unverändert.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Einen Moment, wir machen aus deinem Clip Einzelbilder';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Aus dem Clip konnten keine Einzelbilder werden. Deine Timeline bleibt unverändert.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Die Einzelbilder waren nicht mehr da. Deine Timeline bleibt unverändert.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Lange drücken zum Ziehen';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Video-Timeline';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes Min $seconds Sek';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, ausgewählt';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Farbwähler schließen';

  @override
  String get videoEditorPickColorTitle => 'Farbe auswählen';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Farbe bestätigen';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Farbe aus dem Video wählen';

  @override
  String get videoEditorEyedropperHint =>
      'Tippe und ziehe, um eine Farbe zu wählen';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'Farbauswahl beenden';

  @override
  String get videoEditorHueSemanticLabel => 'Farbton';

  @override
  String get videoEditorLevelSemanticLabel => 'Stufe';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Pinselgröße';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Animationseinstellungen';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animation';

  @override
  String get videoEditorDrawFrameModeLabel => 'Frame für Frame zeichnen';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Jede Zeichnung ist kurz zu sehen, dann übernimmt die nächste – wie bei einem Daumenkino.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Frame-Länge';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Bis zum Ende';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Vorige Frames zeigen';

  @override
  String get videoEditorDrawOnionSkinOff => 'Aus';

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
    return 'Frame $current von $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Voriger Frame';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Nächster Frame';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Beitragsdetails schließen';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Hilfedialog schließen';

  @override
  String get videoMetadataGotItButton => 'Verstanden!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB-Limit erreicht. Entferne einige Inhalte, um fortzufahren.';

  @override
  String get videoMetadataExpirationLabel => 'Verfallszeit';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Verfallszeit auswählen';

  @override
  String get videoMetadataScheduleLabel => 'Post-Zeit';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Post-Zeit wählen';

  @override
  String get videoMetadataScheduleNow => 'Jetzt';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Heute Abend um $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Morgen um $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Datum und Uhrzeit wählen';

  @override
  String get videoMetadataSchedulePickerTitle => 'Wann soll es rausgehen?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Lass mindestens $minutes Minuten Vorlauf.',
      one: 'Lass mindestens $minutes Minute Vorlauf.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Das ist mehr als $days Tage entfernt. Wähl was Früheres.',
      one: 'Das ist mehr als $days Tag entfernt. Wähl was Früheres.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Planen';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Plant dieses Video für $time';
  }

  @override
  String get videoAudienceLabel => 'Zielgruppe';

  @override
  String get videoAudienceEveryone => 'Alle';

  @override
  String get videoAudienceOnlyMe => 'Nur ich';

  @override
  String get videoAudienceLocalHelp =>
      'Wird nur auf diesem Gerät in den Entwürfen gespeichert. Wähle zum Posten „Alle“.';

  @override
  String get videoAudiencePrivateHelp =>
      'Lädt das Video hoch, aber nur du siehst es auf Divine. Du kannst es später öffentlich machen.';

  @override
  String get privateVideoUploaded =>
      'Dein Video ist hochgeladen, und nur du siehst es. In deinem Profil hat es ein Schloss.';

  @override
  String get privateVideoHideTitle => 'Dieses Video privat machen?';

  @override
  String get privateVideoHideMessage =>
      'Es verschwindet auf Divine aus Feeds, Suche und deinem öffentlichen Profil. Likes, Kommentare und Loops bleiben erhalten und sind wieder da, wenn du es wieder öffentlich machst. Kopien außerhalb von Divine oder gespeicherte Kopien können online bleiben.';

  @override
  String get privateVideoHideConfirm => 'Privat machen';

  @override
  String get privateVideoHidden =>
      'Auf Divine siehst jetzt nur noch du dieses Video. In deinem Profil erkennst du es am Schloss.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Das Video ist auf Divine jetzt versteckt, aber mit dem direkten Link lässt sich die Datei weiterhin öffnen.';

  @override
  String get privateVideoFileOpenTitle => 'Die Videodatei ist noch offen';

  @override
  String get privateVideoFileOpenMessage =>
      'Der Post ist versteckt, aber mit dem direkten Link lässt sich die Datei weiterhin abspielen.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Das Video ist vielleicht nicht ganz versteckt';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Andere können es vielleicht noch sehen oder die Datei mit dem direkten Link öffnen. Wenn ein neuer Versuch nicht hilft, warte ein paar Minuten.';

  @override
  String get privateVideoChangeFailed =>
      'Es ließ sich nicht ändern, wer dieses Video sieht. Versuch es noch mal.';

  @override
  String get privateVideoLimitReached =>
      'Du hast das Limit für private Videos erreicht. Mach zuerst eines öffentlich.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine hat dieses Video nicht, deshalb lässt es sich nicht verstecken. Falls du es gerade erst gepostet hast, versuch es in ein paar Minuten noch mal.';

  @override
  String get privateVideoShowTitle => 'Dieses Video öffentlich machen?';

  @override
  String get privateVideoShowMessage =>
      'Alle sehen es wieder, mit Likes, Kommentaren und Loops. Es kann bis zu 10 Minuten dauern, bis es überall auftaucht.';

  @override
  String get privateVideoPostMessage =>
      'Es wird jetzt gepostet, und alle können es sehen.';

  @override
  String get privateVideoShowConfirm => 'Öffentlich machen';

  @override
  String get privateVideoPublicAgain =>
      'Dein Video ist wieder öffentlich. Es kann bis zu 10 Minuten dauern, bis es überall auftaucht.';

  @override
  String get privateVideoNotice => 'Auf Divine siehst nur du dieses Video.';

  @override
  String get privateVideoNotFound => 'Das ist keines deiner privaten Videos.';

  @override
  String get profilePrivateLabel => 'Privat';

  @override
  String get profilePrivateLoadFailed =>
      'Deine privaten Videos ließen sich nicht laden';

  @override
  String get videoMetadataTitleLabel => 'Titel';

  @override
  String get videoMetadataDescriptionLabel => 'Beschreibung';

  @override
  String get videoMetadataTagsLabel => 'Tags';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Tag $tag löschen';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Inhaltswarnung';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Inhaltswarnungen auswählen';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Wähle alles aus, was auf deinen Inhalt zutrifft';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Bleibt an: dein Video hat einen blinkenden Effekt';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Bleibt an: dein Video blinkt schnell';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Dein Video wird auf Blinklichter geprüft…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Bleibt an: dein Video konnte nicht auf Blinklichter geprüft werden';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Wir haben eine Warnung vor Blitzlichtern hinzugefügt';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Dein Video blinkt so schnell, dass es Menschen beeinträchtigen kann, die empfindlich auf Lichtblitze reagieren.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Lass andere den Audio dieses Videos speichern und wiederverwenden.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Anderen erlauben, dieses Video zu verwenden';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Sie können es zu ihren Clips hinzufügen und posten. Du wirst dabei genannt.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Die Lizenz dieses Sounds erlaubt keine Wiederverwendung.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Dein Video ist online, aber der Sound wurde nicht veröffentlicht. Bearbeite das Video, um ihn zu teilen.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Mitwirkende';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Mitwirkende hinzufügen';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Gemeinsame Follower';

  @override
  String get videoMetadataInspiredByLabel => 'Inspiriert von';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      '\"Inspiriert von\" festlegen';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Dieser Creator kann nicht referenziert werden.';

  @override
  String get videoMetadataPostDetailsTitle => 'Beitragsdetails';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'In Mediathek gespeichert';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Speichern fehlgeschlagen';

  @override
  String get videoMetadataGoToLibraryButton => 'Zur Mediathek';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Button \"Für später speichern\"';

  @override
  String get videoMetadataSavingVideoHint => 'Video wird gespeichert...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Video als Entwurf speichern und $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Video als Entwurf speichern. Noch kein gerendertes Video, daher keine Kopie in $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Für später speichern';

  @override
  String get videoMetadataPostSemanticLabel => 'Button \"Posten\"';

  @override
  String get videoMetadataPublishVideoHint => 'Video im Feed veröffentlichen';

  @override
  String get videoMetadataPostingVideoHint => 'Dein Video wird vorbereitet';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Auch in meinem Feed teilen';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Aus bedeutet, dass dieses Video nur im Kommentar-Thread bleibt.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Fülle das Formular aus, um es zu aktivieren';

  @override
  String get videoMetadataPostButton => 'Posten';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Vorschau-Bildschirm des Beitrags öffnen';

  @override
  String get videoMetadataShareTitle => 'Teilen';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Videodetails';

  @override
  String get videoMetadataClassicDoneButton => 'Fertig';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Vorschau abspielen';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Vorschau pausieren';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Videovorschau schließen';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Entfernen';

  @override
  String get fullscreenFeedRemovedMessage => 'Video entfernt';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Hier gibt es nichts mehr abzuspielen';

  @override
  String get settingsBadgesTitle => 'Abzeichen';

  @override
  String get settingsBadgesSubtitle =>
      'Auszeichnungen annehmen und Status vergebener Badges prüfen.';

  @override
  String get badgesTitle => 'Abzeichen';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Community folgen';

  @override
  String get badgeSubscribedAction => 'Du folgst der Community';

  @override
  String get badgeAcceptedHoldersTitle => 'Menschen in dieser Community';

  @override
  String get badgeSubscriptionLoadError =>
      'Deine Abzeichen-Abonnements konnten nicht geladen werden. Versuche es erneut.';

  @override
  String get badgesLoadError => 'Badges konnten nicht geladen werden';

  @override
  String get badgesUpdateError => 'Badge konnte nicht aktualisiert werden';

  @override
  String get badgesAwardedEmptyTitle => 'Noch keine Badge-Auszeichnungen';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Wenn dir jemand ein Nostr-Badge verleiht, landet es hier.';

  @override
  String get badgesStatusAccepted => 'Angenommen';

  @override
  String get badgesStatusNotAccepted => 'Nicht angenommen';

  @override
  String get badgesActionRemove => 'Entfernen';

  @override
  String get badgesActionAccept => 'Annehmen';

  @override
  String get badgesActionReject => 'Ablehnen';

  @override
  String get badgesIssuedEmptyTitle => 'Noch keine vergebenen Badges';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Badges, die du vergibst, zeigen hier ihren Annahmestatus.';

  @override
  String get badgesIssuedNoRecipients =>
      'Keine Empfänger für diese Auszeichnung gefunden.';

  @override
  String get badgesRecipientAcceptedStatus => 'Vom Empfänger angenommen';

  @override
  String get badgesRecipientWaitingStatus => 'Wartet auf Empfänger';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ausgeblendet ($count)',
      one: 'Ausgeblendet (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Wiederherstellen';

  @override
  String get badgesHiddenSnackbar => 'Badge ausgeblendet';

  @override
  String get badgesHiddenSnackbarUndo => 'Rückgängig';

  @override
  String get badgesTabAwarded => 'Erhalten';

  @override
  String get badgesTabCreated => 'Erstellt';

  @override
  String get badgesTabIssued => 'Vergeben';

  @override
  String get badgesCreateAction => 'Neues Badge';

  @override
  String get badgesCreatedEmptyTitle => 'Noch keine Badges gemacht';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Mach eins und gib es jemandem, der es verdient hat.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'An $count Personen vergeben',
      one: 'An 1 Person vergeben',
      zero: 'Noch nicht vergeben',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Neues Badge';

  @override
  String get badgeEditorEditTitle => 'Badge bearbeiten';

  @override
  String get badgeEditorNameLabel => 'Name';

  @override
  String get badgeEditorNameHint => 'Szenendieb';

  @override
  String get badgeEditorIdentifierLabel => 'Kennung';

  @override
  String get badgeEditorIdentifierHelp =>
      'Teil der Badge-Adresse — sie bleibt fest, sobald das Badge existiert.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Du hast schon ein Badge mit dieser Kennung. Bearbeite lieber jenes — hier zu veröffentlichen würde es ersetzen.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Jedes Badge braucht eine Kennung — tipp eine ein, wenn der Name sie nicht gefüllt hat.';

  @override
  String get badgeEditorDescriptionLabel => 'Beschreibung';

  @override
  String get badgeEditorDescriptionHint =>
      'Für alle, die mit einem einzigen Loop die Show stehlen.';

  @override
  String get badgeEditorArtworkLabel => 'Artwork';

  @override
  String get badgeEditorArtworkAdd => 'Artwork hinzufügen';

  @override
  String get badgeEditorArtworkReplace => 'Ersetzen';

  @override
  String get badgeEditorArtworkError => 'Bild konnte nicht hochgeladen werden';

  @override
  String get badgeEditorArtworkRequired => 'Jedes Badge braucht ein Artwork.';

  @override
  String get badgeEditorArtworkRemove => 'Artwork entfernen';

  @override
  String get badgeEditorArtworkSheetTitle => 'Badge-Artwork';

  @override
  String get badgeDetailDeleteAction => 'Badge löschen';

  @override
  String get badgeDetailDeleteTitle => 'Dieses Badge löschen?';

  @override
  String get badgeDetailDeleteBody =>
      'Damit bitten wir die Relays, das Badge und alle Auszeichnungen dafür zu entfernen. Relays können das ablehnen, und wer es angepinnt hat, behält es im Profil, bis er es selbst entfernt.';

  @override
  String get badgeDetailDeleteConfirm => 'Löschen';

  @override
  String get badgeEditorSaveAction => 'Badge veröffentlichen';

  @override
  String get badgeEditorSaveError => 'Badge konnte nicht veröffentlicht werden';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays haben nicht geantwortet. Beim Veröffentlichen könnten wir also ein Badge überschreiben, das wir nicht sehen. Es wurde nichts veröffentlicht. Versuch es nochmal oder entferne diese Relays.',
      one:
          '$relays hat nicht geantwortet. Beim Veröffentlichen könnten wir also ein Badge überschreiben, das wir nicht sehen. Es wurde nichts veröffentlicht. Versuch es nochmal oder entferne das Relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Das Relay von Divine hat nicht geantwortet. Beim Veröffentlichen könnten wir also ein Badge überschreiben, das wir nicht sehen. Es wurde nichts veröffentlicht. Versuch es gleich nochmal.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Keins deiner Relays war erreichbar, deshalb wurde nichts veröffentlicht. Prüf deine Verbindung und versuch es nochmal.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Dieses Badge ist nicht mehr auf deinen Relays, es gibt also nichts zu aktualisieren. Vielleicht wurde es in einer anderen App gelöscht.';

  @override
  String get relaysManageAction => 'Relays verwalten';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays haben nicht geantwortet, deshalb wurde nichts geändert. Versuch es nochmal oder entferne diese Relays.',
      one:
          '$relays hat nicht geantwortet, deshalb wurde nichts geändert. Versuch es nochmal oder entferne das Relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Das Relay von Divine hat nicht geantwortet, deshalb wurde nichts geändert. Versuch es gleich nochmal.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Keins deiner Relays war erreichbar, deshalb wurde nichts geändert. Prüf deine Verbindung und versuch es nochmal.';

  @override
  String get badgeEditorLoadError => 'Dieses Badge konnte nicht geladen werden';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Gemacht von';

  @override
  String get badgeDetailWatchSeriesAction => 'Highlight-Serie ansehen';

  @override
  String get badgeDetailRecipientsTitle => 'Vergeben an';

  @override
  String get badgeDetailNoRecipients => 'Das hat noch niemand.';

  @override
  String get badgeDetailAwardAction => 'Badge vergeben';

  @override
  String get badgeDetailEditAction => 'Badge bearbeiten';

  @override
  String get badgeDetailShareAction => 'Teilen';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Schau dir dieses Badge auf Divine an: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Badge zurücknehmen';

  @override
  String get badgeDetailRevokeTitle => 'Dieses Badge zurücknehmen?';

  @override
  String get badgeDetailRevokeBody =>
      'Damit bitten wir die Relays, die Auszeichnung für diese Person zu entfernen. Relays können das ablehnen, und wer das Badge schon angepinnt hat, behält es im Profil, bis er es selbst entfernt. Eine Benachrichtigung gibt es so oder so nicht.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Damit bitten wir die Relays, die Auszeichnung an dich selbst zu entfernen, und nehmen das Badge von deinem Profil. Lehnen die Relays die Löschung ab, ändert sich nichts.';

  @override
  String get badgeDetailRevokeConfirm => 'Zurücknehmen';

  @override
  String get badgeDetailRevokeSuccess => 'Badge zurückgenommen';

  @override
  String get badgeDetailBlockClaimantsAction => 'Badge-Träger blockieren';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Badge-Träger blockieren';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Wir konnten die Träger dieses Badges nicht laden';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Gerade trägt niemand dieses Badge';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Wir haben gerade niemanden zum Blockieren gefunden.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Konten blockieren?',
      one: '1 Konto blockieren?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Das blockiert die $count Konten, die dieses Badge gerade tragen. Ihre Beiträge tauchen nicht mehr in deinen Feeds auf, und sie werden nicht informiert.',
      one: 'Das blockiert das Konto, das dieses Badge gerade trägt. Seine Beiträge tauchen nicht mehr in deinen Feeds auf, und es wird nicht informiert.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Konten blockieren',
      one: '1 Konto blockieren',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Künftige Badge-Träger blockieren';

  @override
  String get badgeAutoBlockHelp =>
      'Dieses Gerät prüft bei deiner Rückkehr, wer das Badge neu angenommen hat. Blockierungen werden synchronisiert. Beim Ausschalten unter Sicherheit bleiben bestehende Blockierungen erhalten.';

  @override
  String get badgeAutoBlockEnabled =>
      'Automatisches Blockieren ist für dieses Badge aktiv.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Badge-Träger blockiert';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Wir konnten die Badge-Träger nicht blockieren';

  @override
  String get badgeDetailLoadError => 'Dieses Badge konnte nicht geladen werden';

  @override
  String get badgeDetailMissing => 'Wir finden dieses Badge auf keinem Relay.';

  @override
  String get badgeDetailActionError => 'Das hat nicht geklappt';

  @override
  String get badgeAwardTitle => 'Badge vergeben';

  @override
  String get badgeAwardPickAction => 'Leute auswählen';

  @override
  String get badgeAwardManualLabel => 'Oder Schlüssel einfügen';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Wähl mindestens eine Person aus.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'An $count Personen vergeben',
      one: 'An 1 Person vergeben',
      zero: 'Badge vergeben',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Vergeben';

  @override
  String get badgeAwardToProfileAwarded => 'Bereits vergeben';

  @override
  String get badgeAwardToProfileSuccess => 'Badge wurde vergeben';

  @override
  String get profileBadgeAwardedBy => 'Vergeben von';

  @override
  String get profileBadgeRecipients => 'Empfänger';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count weitere';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Badge $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Badge';

  @override
  String get profileBadgeFooterBody =>
      'Badges sind kleine Auszeichnungen, die jeder auf Nostr erstellen kann. Verschenk eins an eine Freundin, einen Creator oder jemanden, der dir den Tag gerettet hat.';

  @override
  String get profileBadgeFooterLink => 'Mach dein eigenes Badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Familien-Guide';

  @override
  String get minorAccountReviewWelcomeTitle => 'Noch nicht 16? Kein Problem.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'Wir brauchen noch einen Schritt';

  @override
  String get minorAccountReviewModerationBody =>
      'Wir wurden gebeten, dieses Konto genauer anzusehen, weil es jemandem unter 16 gehören könnte. Dieser Ablauf hält die nächsten Schritte privat und zeigt dir den richtigen Weg für dein Alter.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Die Regeln sind nicht überall gleich';

  @override
  String get minorAccountReviewRulesBody =>
      'Länder und Regionen gehen unterschiedlich damit um, wie Jugendliche soziale Medien nutzen. Deshalb bitten wir Familien, kurz innezuhalten, die Fakten zu prüfen und den nächsten Schritt gemeinsam zu wählen.';

  @override
  String get minorAccountReviewApproachTitle => 'Wie Divine das sieht';

  @override
  String get minorAccountReviewApproachBody =>
      'Wir glauben, dass gesunde Tech-Gewohnheiten aus Innehalten, Nachdenken und dem Lenken der Aufmerksamkeit auf bessere Dinge entstehen – nicht daraus, Kinder auszuspionieren oder Eltern zu Aufpassern zu machen. Die Forschung sieht das genauso.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Mehr für Familien';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Divines Kinderrichtlinie lesen';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Im Divine-Familien-Guide findest du praktische Tipps, Gesprächshilfen und Materialien, damit Jugendliche soziale Medien sicherer nutzen.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Familien-Guides und Tipps holen';

  @override
  String get minorAccountReviewFooter =>
      'Wenn du 16 oder älter bist und versehentlich hier gelandet bist, wende dich an den Divine-Support – ein echter Mensch schaut sich das an.';

  @override
  String get minorAccountReviewTitle => 'Kontoprüfung';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Kontostatus wird geprüft …';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Bitte warte, während wir den aktuellen Prüfstatus dieses Kontos bestätigen.';

  @override
  String get minorAccountReviewDefaultTitle => 'Kontoprüfung erforderlich';

  @override
  String get minorAccountReviewDefaultBody =>
      'Wir müssen dieses Konto prüfen, bevor es Divine normal nutzen kann.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Fall-ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Fall-ID';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Was gerade eingeschränkt ist';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Posten und Veröffentlichen sind pausiert';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Kommentare, Likes, Reposts und Follows sind pausiert';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Normale Nachrichten zu starten oder zu beantworten ist pausiert';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Support und deine Moderationsnachricht bleiben verfügbar';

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
      'Moderationsnachricht öffnen';

  @override
  String get minorAccountReviewOpenReviewPage => 'Prüfseite öffnen';

  @override
  String get minorAccountReviewCheckAgain => 'Erneut prüfen';

  @override
  String get minorAccountReviewLogOut => 'Abmelden';

  @override
  String get minorAccountReviewNextStepTitle => 'Nächster Schritt';

  @override
  String get minorAccountReviewNextStepBody =>
      'Öffne das Support-Center oder deine Moderationsnachricht, wenn du Hilfe bei dieser Prüfung brauchst.';

  @override
  String get minorAccountReviewInProgressTitle => 'Prüfung läuft';

  @override
  String get minorAccountReviewInProgressBody =>
      'Wir haben erst mal alles, was wir brauchen. Unser Team prüft diesen Fall, bevor der normale Kontozugang wiederhergestellt wird.';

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
  String get minorAccountReviewUnder13Title => 'Konten unter 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Wenn dieses Konto jemandem unter 13 gehört, muss ein Elternteil oder Erziehungsberechtigter eine E-Mail an $supportEmail schicken und die Fall-ID angeben.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Wir können dir noch kein Konto geben';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine ist nicht für Kinder unter 13 gemacht, und die Social-Media-Regeln weltweit binden uns die Hände.\n\nVieles im Internet bringt dich dazu zu lügen, um zu bekommen, was du willst – und das finden wir mies. Das ist die falsche Lektion fürs Leben, und wir bringen sie dir hier nicht bei.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Was deine Familie stattdessen tun kann';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Ein Elternteil oder Erziehungsberechtigter kann das Konto führen und posten – und du darfst natürlich in den Videos dabei sein. Wir wollen, dass Familien Divine so genießen, wie es für sie passt.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Wenn du 13 wirst';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Je nach den Regeln bei dir vor Ort kannst du dann vielleicht wiederkommen und dein eigenes Konto beantragen. Wenn du zwischen 13 und 15 bist, brauchst du dafür die Einwilligung eines Elternteils oder Erziehungsberechtigten.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Warum wir dir nicht einfach sagen, du sollst zurückgehen';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Ein großer Teil des Internets ist so aufgebaut, dass Leute belohnt werden, wenn sie einfach das sagen, was sie durch die Tür bringt. Das finden wir nicht gut. Ja, du könntest zurückgehen und angeben, dass du älter bist, als du bist, aber das wäre nicht ehrlich, und wir werden dir nicht beibringen, zu lügen, um zu bekommen, was du willst.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Wir versuchen, jungen Menschen zu helfen, Divine auf eine Weise zu nutzen, die für sie und ihr Umfeld gesund und positiv ist. Wir müssen uns außerdem an Gesetze halten, die von Ort zu Ort unterschiedlich sind. Wenn du also unter 13 bist, lautet die Antwort, dass du heute noch kein eigenes Konto haben kannst.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Anleitung für Eltern';

  @override
  String get minorAccountReviewErrorTitle =>
      'Wir konnten den Prüfstatus deines Kontos nicht laden.';

  @override
  String get minorAccountReviewErrorBody =>
      'Bitte versuch es gleich noch einmal.';

  @override
  String get minorAccountReviewTryAgain => 'Erneut versuchen';

  @override
  String get minorAccountReviewBackToReview => 'Zurück zur Kontoprüfung';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Eltern-Support';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Ein Elternteil oder Erziehungsberechtigter muss Divine kontaktieren';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Bei Konten, die vermutlich unter 13 sind, ist der nächste Schritt eine E-Mail von einem Elternteil oder Erziehungsberechtigten.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Support-E-Mail';

  @override
  String get minorAccountReviewCopySupportEmail => 'Support-E-Mail kopieren';

  @override
  String get minorAccountReviewSupportEmailCopied => 'Support-E-Mail kopiert';

  @override
  String get minorAccountReviewCopyCaseId => 'Fall-ID kopieren';

  @override
  String get minorAccountReviewCaseIdCopied => 'Fall-ID kopiert';

  @override
  String get minorAccountReviewUnavailable => 'Nicht verfügbar';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Bitte das Elternteil oder den Erziehungsberechtigten, die Fall-ID anzugeben und zu erklären, dass es um diese Kontoprüfung geht.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Kontoprüfung unter 13 für Fall $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Hallo Divine-Support,\n\nich bin das Elternteil bzw. der Erziehungsberechtigte eines Kindes unter 13 und wende mich wegen der Kontoprüfung mit dem Fall $caseId an euch.\n\nDanke.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulation der Minderjährigen-Kontoprüfung';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Aktueller Status';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Eingeschränkt ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktiv';

  @override
  String get devOptionsMinorReviewStateLoading => 'Wird geladen …';

  @override
  String get devOptionsMinorReviewStateError => 'Fehler beim Laden des Status';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Simulations-Override zurücksetzen';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Wieder Backend- oder Standardstatus „aktiv“ verwenden';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Prüffall 13–15 simulieren';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Eingeschränktes Konto mit Elternkontakt-Weg';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Support-Fall unter 13 simulieren';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Eingeschränktes Konto mit Anleitung nur per Eltern-E-Mail';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulation der Minderjährigen-Kontoprüfung zurückgesetzt';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Simulierter Support-Fall unter 13 aktiviert';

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
      'Simulation geschützter Minderjähriger';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Aktueller Status';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Geschützt, minderjährig (13–15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Nicht geschützt';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Wird geladen …';

  @override
  String get devOptionsProtectedMinorStateError =>
      'Fehler beim Lesen des Status';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Kein Override (echter Kontostatus)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Override: geschützt erzwungen';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Override: nicht geschützt erzwungen';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Geschützte Minderjährige simulieren (13–15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Status „geschützt, minderjährig“ erzwingen, um die Schutzmaßnahmen #175/#176 zu testen';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Volljährige simulieren';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Nicht geschützt erzwingen (explizites Nein, nicht dasselbe wie kein Override)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Override zurücksetzen';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Zurück zum echten, von Keycast gesteuerten Kontostatus';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Status „geschützt, minderjährig“ erzwungen';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Status „geschützt, minderjährig“ abgeschaltet';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Override „geschützt, minderjährig“ zurückgesetzt';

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
  String get commentsRecordVideoButtonLabel => 'Videokommentar aufnehmen';

  @override
  String get commentsOpenVideoLabel => 'Videokommentar öffnen';

  @override
  String get commentsMuteVideoReplyLabel => 'Videoantwort stummschalten';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'Stummschaltung der Videoantwort aufheben';

  @override
  String get commentsOpenReplyParentLabel =>
      'Video öffnen, auf das hier geantwortet wird';

  @override
  String get commentsReplyParentSectionTitle => 'Als Antwort auf';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Antwort auf $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Antwort auf Video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Verifiziertes $platform-Konto: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Verifizierte Konten';

  @override
  String get profileEditGetVerifiedCta => 'Lass dich verifizieren';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Verknüpfe deine Social-Media-Konten, damit alle wissen, dass du es bist.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Website besuchen: $url';
  }

  @override
  String get profileCouldNotOpenWebsite =>
      'Website konnte nicht geöffnet werden';

  @override
  String get videoMetadataEditCoverTitle => 'Cover bearbeiten';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Cover-Änderungen verwerfen';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Ausgewählten Frame als Video-Cover verwenden';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Durch Video scrollen, um Cover-Frame auszuwählen';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Folge $number von $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Hier schneiden';

  @override
  String get videoEditorSeriesRemoveCut => 'Schnitt entfernen';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Schnitt zwischen Folge $first und Folge $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s Serie';

  @override
  String get videoRecorderSixtySecondsTitle => 'Eine Minute, in Folgen';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine-Videos dauern höchstens 6,3 Sekunden. Deine Minute wird darum in Folgen geschnitten, die der Reihe nach als Serie erscheinen. Lieber anders schneiden? Verschieb oder ergänze die Schnitte im Editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Tags suchen oder hinzufügen';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Tags hinzufügen, damit andere dein Video entdecken';

  @override
  String get videoMetadataTagsPickerNoResults => 'Keine passenden Tags';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtags dürfen bis zu $max Zeichen lang sein.',
      one: 'Hashtags dürfen bis zu $max Zeichen lang sein.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Du kannst bis zu $max Hashtags hinzufügen.',
      one: 'Du kannst bis zu $max Hashtag hinzufügen.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Du kannst bis zu $max Hashtags hinzufügen.',
      one: 'Du kannst bis zu $max Hashtag hinzufügen.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entferne $count, um Platz zu schaffen.',
      one: 'Entferne einen, um Platz zu schaffen.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count von $max Zeichen',
      one: '$count von $max Zeichen',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '„#$tag\" hinzufügen';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, von einem Sticker in deinem Video';
  }

  @override
  String get authUnder16Prefix => 'Noch keine 16? Das ist okay. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Warum das so ist';

  @override
  String get generalSettingsHoldToRecord => 'Gedrückt halten zum Aufnehmen';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Die Aufnahme beginnt, wenn du gedrückt hältst, und stoppt, wenn du loslässt';

  @override
  String get settingsBackUpRecordings => 'Aufnahmen in der Galerie sichern';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Legt eine Kopie jeder neuen Aufnahme in deiner Galerie ab. Andere Apps und Cloud-Fotobackups können sie dort sehen.';

  @override
  String get settingsMirrorFrontCamera => 'Frontkamera spiegeln';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Speichert Clips der Frontkamera so, wie die Vorschau sie zeigt. Text im Bild erscheint dann spiegelverkehrt.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Videos in deinem Profil veröffentlicht',
      one: 'Video in deinem Profil veröffentlicht',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Nachricht senden';

  @override
  String get emojiPickerSearchHint => 'Suchen';

  @override
  String get emojiCategoryRecent => 'Zuletzt verwendet';

  @override
  String get emojiCategorySmileys => 'Smileys und Menschen';

  @override
  String get emojiCategoryAnimals => 'Tiere und Natur';

  @override
  String get emojiCategoryFood => 'Essen und Trinken';

  @override
  String get emojiCategoryActivities => 'Aktivitäten';

  @override
  String get emojiCategoryTravel => 'Reisen und Orte';

  @override
  String get emojiCategoryObjects => 'Objekte';

  @override
  String get emojiCategorySymbols => 'Symbole';

  @override
  String get emojiCategoryFlags => 'Flaggen';

  @override
  String get videoEditorMarkerLabel => 'Markierung';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Timeline-Markierung hinzufügen';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Timeline-Markierung entfernen';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Markierung an der Abspielposition entfernen';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Markierung löschen?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Das entfernt die Markierung aus der Timeline. Deine Bearbeitung bleibt erhalten.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Alle Spuren stumm schalten oder aktivieren';

  @override
  String get videoEditorSplitFailed =>
      'Teilen fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get videoEditEditSubtitles => 'Untertitel bearbeiten';

  @override
  String get subtitleEditorTitle => 'Untertitel bearbeiten';

  @override
  String get subtitleEditorSave => 'Speichern';

  @override
  String get subtitleEditorProcessing =>
      'Untertitel werden noch erstellt. Schau gleich noch mal vorbei.';

  @override
  String get subtitleEditorNoSpeech =>
      'In diesem Video wurde keine Sprache erkannt – es gibt nichts zu untertiteln.';

  @override
  String get subtitleEditorWriteOwn => 'Selbst schreiben';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Dieses Video hat schon Untertitel. Wenn du neue schreibst, werden die alten beim Speichern ersetzt.';

  @override
  String get subtitleEditorAddCue => 'Zeile hinzufügen';

  @override
  String get subtitleEditorRemoveCue => 'Diese Zeile entfernen';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Das Video lässt sich gerade nicht abspielen — die Untertitel kannst du trotzdem korrigieren.';

  @override
  String get subtitleEditorPlayPreview => 'Video abspielen';

  @override
  String get subtitleEditorPausePreview => 'Video pausieren';

  @override
  String get subtitleEditorInvalidHint =>
      'Jede Zeile braucht Text und ein Ende nach dem Start.';

  @override
  String get subtitleEditorLoadError =>
      'Untertitel konnten nicht geladen werden. Versuch es erneut.';

  @override
  String get subtitleEditorSaveSuccess => 'Untertitel aktualisiert';

  @override
  String get subtitleEditorSaveError =>
      'Untertitel konnten nicht gespeichert werden. Versuch es erneut.';

  @override
  String get subtitleEditorRetry => 'Erneut versuchen';

  @override
  String get subtitleEditorCueHint => 'Untertiteltext';

  @override
  String get imageCropEditorRotateLabel => 'Drehen';

  @override
  String get imageCropEditorFlipLabel => 'Spiegeln';

  @override
  String get imageCropEditorResetLabel => 'Zurücksetzen';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Zuschneiden abbrechen';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Zuschnitt übernehmen';

  @override
  String get imageCropEditorProcessing => 'Zuschnitt wird angewendet…';

  @override
  String get backgroundUploadNotificationTitle => 'Video wird hochgeladen';

  @override
  String get monetizationSettingsTitle => 'Creator unterstützen';

  @override
  String get monetizationSettingsSubtitle =>
      'Trinkgeld- und Abo-Links hinzufügen';

  @override
  String get monetizationSettingsIntroTitle => 'Nur externe Links';

  @override
  String get monetizationSettingsIntroBody =>
      'Füge Ziele hinzu, die du selbst kontrollierst. Divine wickelt keine Zahlungen ab und schaltet über diese Links keine Inhalte in der App frei.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktive Links in deinem Profil',
      one: '1 aktiver Link in deinem Profil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Trinkgeld senden';

  @override
  String get monetizationSettingsSubscriptionSection =>
      'Abonnieren / unterstützen';

  @override
  String get monetizationSettingsSave => 'Support-Links speichern';

  @override
  String get monetizationSettingsSaving => 'Wird gespeichert …';

  @override
  String get monetizationSettingsSaved => 'Support-Links aktualisiert';

  @override
  String get monetizationSettingsSaveFailed =>
      'Die Support-Links konnten nicht gespeichert werden. Prüfe deine Verbindung und versuch es erneut.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Füge einen Handle oder eine URL hinzu.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Dieser Link sieht nicht richtig aus.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Nimm einen Link für diesen Anbieter.';

  @override
  String get monetizationSettingsHintCashApp => '\$Cashtag oder cash.app-Link';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me-Handle oder -Link';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo-Handle oder -Link';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon-Handle oder -Link';

  @override
  String get monetizationSettingsHintSubstack => 'Substack-Domain oder -Link';

  @override
  String get monetizationSettingsHintMedium => 'Medium-Handle oder -Link';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open-Collective-Slug oder -Link';

  @override
  String get profileSupportSheetTitle => 'Diesen Creator unterstützen';

  @override
  String get profileSupportSheetBody =>
      'Diese Links öffnen sich außerhalb von Divine. Nichts davon schaltet Inhalte in der App frei.';

  @override
  String get profileSupportTipSection => 'Trinkgeld senden';

  @override
  String get profileSupportSubscriptionSection => 'Abonnieren / unterstützen';

  @override
  String get profileSupportButtonLabel => 'Unterstützen';

  @override
  String get monetizationTipsSettingsTitle => 'Trinkgeld';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Optionale Trinkgeld-Links hinzufügen';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Nur freiwilliges Trinkgeld';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Trinkgeld ist ein freiwilliges Geschenk von Person zu Person. Es schaltet in Divine keine Inhalte, Abos, Funktionen, Rankings, Sichtbarkeit oder Zugänge frei.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktive Trinkgeld-Links in deinem Profil',
      one: '1 aktiver Trinkgeld-Link in deinem Profil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Trinkgeld-Links speichern';

  @override
  String get monetizationTipsSettingsSaved => 'Trinkgeld-Links aktualisiert';

  @override
  String get profileTipButtonLabel => 'Trinkgeld';

  @override
  String get profileTipSheetTitle => 'Diesem Creator Trinkgeld geben';

  @override
  String get profileTipSheetBody =>
      'Trinkgeld-Links öffnen sich außerhalb von Divine. Trinkgeld ist freiwillig und schaltet in Divine keine Inhalte, Abos, Funktionen oder Zugänge frei.';

  @override
  String get settingsStorageTitle => 'Speicher';

  @override
  String get settingsStorageUsedByDivine => 'Von Divine belegt';

  @override
  String get settingsStorageCacheLegend => 'Zwischenspeicher';

  @override
  String get settingsStorageOtherLegend => 'Andere Apps und System';

  @override
  String get settingsStorageFreeLegend => 'Freier Speicher';

  @override
  String get settingsStorageFreeUpSpace => 'Speicher freigeben';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size freigeben';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Deine Clips und Entwürfe bleiben erhalten.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size freigeben?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Dabei werden zwischengespeicherte Videos, Vorschaubilder und Dateien gelöscht, die kein Clip und kein Entwurf mehr nutzt. Deine Clips und Entwürfe bleiben erhalten.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Freigeben';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size freigegeben';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Video-Cache';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Videos, die du anschaust, werden eine Weile gespeichert, damit sie beim nächsten Mal sofort starten.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatisch, bis zu $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Bis zu $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Probleme beheben';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Clips prüfen oder App-Daten zurücksetzen';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips können nicht abgespielt werden',
      one: '$count Clip kann nicht abgespielt werden',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Die Videodatei fehlt. Tippe zum Entfernen.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gelöschte Clips',
      one: '$count gelöschter Clip',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Noch $size belegt. Tippe, um den Papierkorb zu leeren.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Darunter sind auch Clips aus deinen anderen Konten auf diesem Gerät.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufnahmen sind nicht in deiner Bibliothek',
      one: '$count Aufnahme ist nicht in deiner Bibliothek',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size belegt. Tippe zum Löschen.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufnahmen löschen?',
      one: '$count Aufnahme löschen?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Kein Clip und kein Entwurf nutzt diese Aufnahmen, aber sie sind weiterhin deine Videos. Löschen gibt $size frei. Das lässt sich nicht rückgängig machen.',
      one:
          'Kein Clip und kein Entwurf nutzt diese Aufnahme, aber sie ist weiterhin dein Video. Löschen gibt $size frei. Das lässt sich nicht rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Aufnahmen gelöscht';

  @override
  String get settingsStorageChecking => 'Wird geprüft…';

  @override
  String get settingsStorageMeasuring => 'Wird berechnet…';

  @override
  String get settingsStorageContentSectionTitle => 'Deine Clips und Entwürfe';

  @override
  String get settingsStorageLibraryDescription =>
      'Nach defekten Clips suchen, deren Videodatei fehlt.';

  @override
  String get settingsStorageScanButton => 'Bibliothek prüfen';

  @override
  String get settingsStorageLibraryHealthy => 'Keine defekten Clips gefunden';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Defekte Clips entfernt';

  @override
  String get settingsStorageError => 'Etwas ist schiefgelaufen';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Maximaler Video-Cache';

  @override
  String get settingsStorageAutoCacheTitle => 'Automatisch anpassen';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Schrumpft, wenn dein Handy voller wird, um Speicherplatz freizuhalten.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Bis zu $size für Videos';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Kleiner als sonst, weil dein Handy fast voll ist';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count Videos';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Defekte Clips entfernen?';

  @override
  String get settingsStorageRepairDescription =>
      'Wenn die App ständig abstürzt oder sich seltsam verhält, hilft meist ein Zurücksetzen der lokalen Daten. Deine Clips und Entwürfe bleiben.';

  @override
  String get settingsStorageRepairButton => 'App-Daten zurücksetzen';

  @override
  String get settingsStorageRepairConfirmTitle => 'App-Daten zurücksetzen?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Das löscht zwischengespeicherte Feed-Daten und temporäre Dateien. Deine Clips, Entwürfe, Einstellungen und Anmeldung bleiben, aber du musst die App danach neu starten.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size werden gelöscht';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Zurücksetzen';

  @override
  String get settingsStorageRepairInProgress => 'Wird zurückgesetzt…';

  @override
  String get settingsStorageRepairSuccess =>
      'Fertig — starte die App neu, um abzuschließen.';

  @override
  String get settingsStorageRepairFailure =>
      'Es konnte nicht alles zurückgesetzt werden. Versuch es nach einem Neustart nochmal.';

  @override
  String get nostrSettingsSignatureVerification => 'Signaturprüfung';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Wähle, wann Divine Signaturen von Relay-Events prüft. Event-IDs werden immer zuerst validiert.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Alle Relays';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Am sichersten. Prüft jede Relay-Event-Signatur.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Nicht vertrauenswürdige Relays';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Überspringt Prüfungen für Relays, die bereits in deinem konfigurierten Pool sind.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Nicht-Divine-Relays';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Vertraue Divine-Relays, prüfe den Rest.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Teile deine Videos auf anderen Plattformen';

  @override
  String get crosspostingSignInRequired =>
      'Melde dich mit Divine an, um Crossposting zu verwalten';

  @override
  String get crosspostingLoadFailed =>
      'Deine Crossposting-Einstellungen konnten nicht geladen werden';

  @override
  String get crosspostingNoPlatforms =>
      'Gerade sind keine Crossposting-Plattformen verfügbar';

  @override
  String get crosspostingRetry => 'Erneut versuchen';

  @override
  String get crosspostingNotConnected => 'Nicht verbunden';

  @override
  String get crosspostingConnected => 'Verbunden';

  @override
  String get crosspostingNeedsReconnect => 'Muss neu verbunden werden';

  @override
  String get crosspostingConnect => 'Verbinden';

  @override
  String get crosspostingReconnect => 'Neu verbinden';

  @override
  String get crosspostingDisconnect => 'Trennen';

  @override
  String get crosspostingModeOff => 'Aus';

  @override
  String get crosspostingModeManual => 'Manuell';

  @override
  String get crosspostingModeManualSubtitle => 'Du entscheidest pro Video';

  @override
  String get crosspostingModeAutomatic => 'Automatisch';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Künftige Videos werden automatisch gepostet — nur Videos, die du nach dem Einschalten veröffentlichst';

  @override
  String get crosspostingNotConnectedError =>
      'Verbinde diese Plattform zuerst, um zu ändern, wie sie postet.';

  @override
  String get crosspostingGenericError =>
      'Da ist was schiefgelaufen. Versuch es nochmal.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Von der Anmeldeseite kam nie eine Rückmeldung. Wenn du dort fertig geworden bist, aktualisiere — dein Konto ist vielleicht schon verknüpft.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform verbunden';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform konnte nicht verbunden werden';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Verbindung wurde auf $platform abgebrochen';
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
      'Supporter bekommen extra Stickerpakete für Videos und Chats.';

  @override
  String get supporterJoinLabel => 'Supporter werden';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name ist $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine-Supporter';

  @override
  String get supporterLightboxBody =>
      'Unterstützt die unabhängige App für ein offeneres, kreativeres Internet.';

  @override
  String get supporterLightboxBenefitIndependent => 'Hält Divine unabhängig';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Unterstützt spannende neue Funktionen';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Stärkt eine kreativere Community';

  @override
  String get supporterLightboxMaybeLater => 'Vielleicht später';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine-Supporter';

  @override
  String get supporterTileSubtitle =>
      'Unterstütze Divine mit einem optionalen Abo.';

  @override
  String get supporterHeroTitle => 'Halte Divine am Laufen';

  @override
  String get supporterActiveBadge =>
      'Du bist Divine-Supporter. Danke, dass du das hier am Laufen hältst.';

  @override
  String get supporterPreparingCheckout => 'Zahlung wird vorbereitet…';

  @override
  String get supporterPurchasePending => 'Dein Kauf wartet auf Genehmigung.';

  @override
  String get supporterPurchaseConfirming =>
      'Deine Unterstützung wird bestätigt …';

  @override
  String get supporterStoreChecking => 'Der Store wird geprüft …';

  @override
  String get supporterUnavailable =>
      'Supporter-Abos sind hier gerade nicht verfügbar.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Mitgliedschaften laufen in dieser Divine-Version über Google Play oder den App Store. Weitere Wege, Divine zu unterstützen, sind unterwegs.';

  @override
  String get supporterPricePerMonth => 'pro Monat';

  @override
  String get supporterPricePerYear => 'pro Jahr';

  @override
  String supporterSavePercent(String percent) {
    return '$percent sparen';
  }

  @override
  String get supporterRestorePurchases => 'Käufe wiederherstellen';

  @override
  String get supporterTermsOfUse => 'Nutzungsbedingungen';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Pläne verlängern sich automatisch zum angezeigten Preis, bis du kündigst. Du kannst jederzeit in deinen App-Store-Abo-Einstellungen kündigen, spätestens 24 Stunden vor der nächsten Verlängerung.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Pläne verlängern sich automatisch zum angezeigten Preis, bis du kündigst. Du kannst jederzeit in deinen Google-Play-Abo-Einstellungen kündigen, spätestens 24 Stunden vor der nächsten Verlängerung.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation ist im Supporter-Abo enthalten. Sobald du das Supporter-Abo hast, kündige dein separates Abo für Divine Confirmation in den Einstellungen von App Store, damit du nicht für beide zahlst.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation ist im Supporter-Abo enthalten. Sobald du das Supporter-Abo hast, kündige dein separates Abo für Divine Confirmation in den Einstellungen von Google Play, damit du nicht für beide zahlst.';

  @override
  String get supporterDismissError => 'Fehler ausblenden';

  @override
  String get supporterErrorStoreUnavailable =>
      'Der Store ist auf diesem Gerät nicht verfügbar.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Der Kauf wurde nicht abgeschlossen. Dir wurde nichts berechnet.';

  @override
  String get supporterErrorOfferChanged =>
      'Der Preis oder das Angebot hat sich vor dem Bezahlen geändert. Dir wurde nichts berechnet. Sieh dir die Pläne an und versuch es erneut.';

  @override
  String get supporterErrorPurchasePending =>
      'Dein Kauf wartet auf Genehmigung.';

  @override
  String get supporterErrorRestoreFailed =>
      'Es wurde kein Supporter-Abo zum Wiederherstellen gefunden.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Dieser Kauf gehört zu einem anderen Divine-Konto.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine konnte den Supporter-Status gerade nicht bestätigen.';

  @override
  String get supporterErrorUnknown =>
      'Etwas ist schiefgelaufen. Bitte versuch es erneut.';

  @override
  String get profileNotifyBellOff => 'Über neue Vines benachrichtigen';

  @override
  String get profileNotifyBellOn => 'Keine Benachrichtigungen über neue Vines';

  @override
  String get profileNotifyUpdateFailed =>
      'Konnte nicht gespeichert werden. Nochmal?';

  @override
  String get savedSoundYourLabel => 'Dein Label';

  @override
  String get savedSoundAddHashtags => 'Hashtags hinzufügen';

  @override
  String get savedSoundDeviceOnly => 'Auf diesem Gerät gespeichert';

  @override
  String get savedSoundDetailsRetry =>
      'Die Details konnten nicht gespeichert werden. Tippe, um es erneut zu versuchen.';

  @override
  String get savedSoundFallbackTitle => 'Gespeicherter Sound';

  @override
  String get savedSoundPreviewAction => 'Sound anhören';

  @override
  String get savedSoundEditAction => 'Sound-Details bearbeiten';

  @override
  String get savedSoundRemoveAction => 'Gespeicherten Sound entfernen';

  @override
  String get savedSoundOpenAction => 'Sound öffnen';

  @override
  String get savedSoundReuseUnavailable =>
      'Kann in neuen Videos nicht mehr verwendet werden';

  @override
  String get savedSoundClearHashtagFilter => 'Hashtag-Filter zurücksetzen';

  @override
  String get soundAllowRemix => 'Anderen erlauben, diesen Sound zu remixen';

  @override
  String get soundReuseUnavailable =>
      'Dieser Sound kann gerade nicht remixt werden.';

  @override
  String get soundPublicCredit => 'Öffentlicher Sound-Credit';

  @override
  String get soundCreditRequired =>
      'Füge vor dem Posten einen öffentlichen Sound-Credit hinzu.';

  @override
  String get soundSharedAs => 'Geteilt als';

  @override
  String get soundOwnWork => 'Ich habe diesen Sound gemacht';

  @override
  String soundCreatorBy(String creator) {
    return 'Von $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Geteilt von $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remixen erlaubt';

  @override
  String get soundCreditOnly => 'Nur Credit';

  @override
  String get soundCreditTitleLabel => 'Sound-Titel';

  @override
  String get soundCreditCreatorLabel => 'Creator';

  @override
  String get soundCreditSourceUrlLabel => 'Quell-URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'Öffentliche Hashtags';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Tag-Auswahl abbrechen';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Ausgewählte Tags anwenden';

  @override
  String get userPickerCancelSemanticLabel => 'Nutzerauswahl abbrechen';

  @override
  String get userPickerConfirmSemanticLabel => 'Ausgewählte Nutzer bestätigen';

  @override
  String get userPickerClearSelectionSemanticLabel => 'Nutzerauswahl leeren';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Auswahl der Inhaltswarnungen abbrechen';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Ausgewählte Inhaltswarnungen anwenden';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Videoeditor schließen';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Weiter zu den Beitragsdetails';

  @override
  String get videoEditorWatermarkLabel => 'Wasserzeichen';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Änderungen in „$tool“ verwerfen';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Änderungen in „$tool“ anwenden';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Audio entfernen';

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
  String get verifyTitle => 'Verifizierte Konten';

  @override
  String get verifySignedOutMessage =>
      'Melde dich an, um deine Konten zu verknüpfen.';

  @override
  String get verifyIntro =>
      'Verknüpfe Konten, die du schon hast, damit alle sehen, dass du es wirklich bist.';

  @override
  String get verifyLoadFailed =>
      'Deine Verknüpfungen konnten nicht geladen werden.';

  @override
  String get verifyRetry => 'Nochmal versuchen';

  @override
  String get verifyLinkedSectionTitle => 'Verknüpft';

  @override
  String get verifyVerifierUnreachable =>
      'Der Verifizierer war nicht erreichbar, deshalb steht hier überall „ungeprüft“.';

  @override
  String get verifyAddSectionTitle => 'Konto hinzufügen';

  @override
  String get verifyAllPlatformsLinked =>
      'Du hast alles verknüpft, was wir unterstützen.';

  @override
  String get verifyStatusVerified => 'Verifiziert';

  @override
  String get verifyStatusUnverified => 'Nicht verifiziert';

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
      'Hol dir ein Bestätigungshäkchen für dein Profil, das deine verknüpften Konten zeigt. Verknüpfe Konten, indem du dich bei ihnen anmeldest.';

  @override
  String get verifyConfirmationIncludedTitle => 'Das ist enthalten';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Bestätigungshäkchen in deinem Profil';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Konten durch Anmelden verknüpfen';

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
  String get verifyGetConfirmation => 'Divine Confirmation holen';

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
    return '$platform-Konto $identity trennen';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '$platform trennen?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity wird nicht mehr in deinem Profil angezeigt. Du kannst das Konto später wieder verknüpfen, musst dich dann aber neu anmelden oder einen neuen Nachweis posten.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Trennen';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Dein $platform-Konto verknüpfen';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Ein Tipp';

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
    return 'Melde dich bei $platform an, den Rest übernehmen wir. Es wird nichts gepostet.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Weiter mit $platform';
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
  String get verifyConnectProofTitle => 'Oder einen Nachweis posten';

  @override
  String get verifyConnectProofExplainer =>
      'Poste deinen npub in deinem Konto und füge dann den Link zu diesem Post ein.';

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
  String get verifyNpubLabel => 'Dein npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Deinen npub kopieren';

  @override
  String get verifyNpubCopied => 'npub kopiert';

  @override
  String get verifyIdentityLabel => 'Kontoname';

  @override
  String get verifyProofLabel => 'Link zu deinem Post';

  @override
  String get verifyConnectProofCta => 'Prüfen und verknüpfen';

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
      'Der Verifizierer war nicht erreichbar. Versuch es gleich nochmal.';

  @override
  String get verifyErrorOauthFailed =>
      'Das hat nicht geklappt. Versuch es nochmal.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Gib zuerst dein Handle ein.';

  @override
  String get verifyErrorPublishFailed =>
      'Verifiziert, aber kein Relay hat das Update angenommen. Versuch es nochmal.';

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
      'Ein-Tipp-Anmeldung ist hier noch nicht eingerichtet. Nimm den Nachweis-Post unten.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Leg einen öffentlichen Gist an, mit deinem npub in der ersten Datei, und füge den Gist-Link ein.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Poste deinen npub in einem Discord-Kanal, den unser Bot lesen kann, und füge den Nachrichten-Link ein. Eine Server-Einladung beweist nichts.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweete deinen npub von diesem Konto und füge den Link zum Tweet ein.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Poste deinen npub von diesem Konto und füge den Link ein. Der Kontoname braucht die Instanz — mastodon.social/@example, nicht nur example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Verknüpft wird der Kanal, nicht dein Telegram-Konto. Er braucht zuerst einen öffentlichen Link — Telegram legt neue Kanäle privat an. Poste dort deinen npub und füge den Nachrichten-Link ein.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Oben angemeldet? Dann ist nichts weiter nötig. Sonst poste deinen npub und füge den Link zu dem Post ein.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Schreib deinen npub in eine Video-Caption und füge den Link zu dem Video ein.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Schreib deinen npub in eine Videobeschreibung und füge den Link zu dem Video ein.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform ist verknüpft.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Das ist ein privater Kanal oder eine Einladung. Gib dem Kanal einen öffentlichen Link und füge dann den Nachrichten-Link ein.';

  @override
  String get verifyErrorRemoveFailed =>
      'Konnte nicht getrennt werden. Versuch es nochmal.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Deine aktuellen Verknüpfungen waren nicht lesbar, deshalb wurde nichts geändert. Prüf deine Verbindung und versuch es nochmal.';

  @override
  String get verifyChannelLabel => 'Kanalname';

  @override
  String get verifyHowItWorksTitle => 'Wie funktioniert das?';

  @override
  String get verifyHowItWorksIntro =>
      'Stell es dir als Handschlag zwischen zwei Konten vor:';

  @override
  String get verifyHowItWorksYourSide =>
      'Dein Divine-Profil sagt: „Ich bin @example auf Twitter.“';

  @override
  String get verifyHowItWorksOtherSide =>
      'Dein Twitter-Konto bestätigt: „Ja, dieses Divine-Profil gehört mir.“';

  @override
  String get verifyHowItWorksBothSides =>
      'Wir prüfen beide Seiten. Passt es zusammen, bist du verifiziert. Fälschen geht nicht — Name und Foto kann jemand kopieren, von deinem echten Konto posten nicht.';

  @override
  String get verifyHowItWorksOwnership =>
      'Die Verknüpfungen liegen in deiner eigenen Nostr-Identität, du kannst sie hier jederzeit wieder entfernen.';

  @override
  String get generalSettingsSectionIdentity => 'Identität';

  @override
  String get libraryFilterAll => 'Alle';

  @override
  String get libraryFilterArchive => 'Archiv';

  @override
  String get libraryFilterDeleted => 'Gelöscht';

  @override
  String get libraryCategoryNewChipLabel => 'Neu';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Kategorie erstellen';

  @override
  String get libraryCategoryCreateTitle => 'Neue Kategorie';

  @override
  String get libraryCategoryCreateAction => 'Erstellen';

  @override
  String get libraryCategoryRenameTitle => 'Kategorie umbenennen';

  @override
  String get libraryCategoryRenameAction => 'Umbenennen';

  @override
  String get libraryCategoryDeleteAction => 'Kategorie löschen';

  @override
  String get libraryCategoryNameLabel => 'Name der Kategorie';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Deine Clips bleiben. Sie wandern nur zurück zu „Alle“.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Kategorie umbenennen oder löschen';

  @override
  String get libraryCategoryMoveTitle => 'Verschieben nach';

  @override
  String get libraryCategoryMoveNone => 'Keine Kategorie';

  @override
  String get libraryCategoryMoveNewCategory => 'Neue Kategorie';

  @override
  String get libraryArchiveAction => 'Archivieren';

  @override
  String get libraryUnarchiveAction => 'Aus Archiv holen';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In diesen Kategorien behalten?',
      one: 'In dieser Kategorie behalten?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'In $name behalten';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'In den Kategorien behalten';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Aus $name entfernen';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Aus den Kategorien entfernen';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Ausgewählte Clips verschieben';

  @override
  String get libraryCategoryEmptyTitle => 'Hier ist noch nichts';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Wähl ein paar Clips aus und verschieb sie in diese Kategorie.';

  @override
  String get libraryArchiveEmptyTitle => 'Nichts archiviert';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Archivierte Clips warten hier, außerhalb deiner Hauptbibliothek.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips nach $name verschoben',
      one: '1 Clip nach $name verschoben',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips aus ihrer Kategorie entfernt',
      one: '1 Clip aus der Kategorie entfernt',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips archiviert',
      one: '1 Clip archiviert',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips zurück in deiner Bibliothek',
      one: '1 Clip zurück in deiner Bibliothek',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'E-Mail ändern';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Verschieb dein Konto auf eine andere Adresse';

  @override
  String get accountSettingsChangePassword => 'Passwort ändern';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Wähl ein neues Passwort für die Anmeldung';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Deine Sitzung ist abgelaufen. Melde dich neu an, um das zu ändern.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Du hast dich mit Google oder Apple angemeldet, deshalb gibt es noch kein Passwort. Wir können dir einen Link schicken, mit dem du eins festlegst.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Link per E-Mail schicken';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Schau in deine E-Mails: Mit dem Link darin legst du dein Passwort fest.';

  @override
  String get accountCredentialsRateLimited =>
      'Zu viele Versuche. Warte ein paar Minuten.';

  @override
  String get accountCredentialsNetwork =>
      'Divine ist gerade nicht erreichbar. Prüf deine Verbindung und versuch es erneut.';

  @override
  String get accountCredentialsUnknown =>
      'Das hat nicht geklappt. Bitte versuch es erneut.';

  @override
  String get changePasswordSubtitle =>
      'Gib dein aktuelles Passwort ein und wähl dann ein neues.';

  @override
  String get changePasswordCurrentLabel => 'Aktuelles Passwort';

  @override
  String get changePasswordWrongCurrent =>
      'Das ist nicht dein aktuelles Passwort.';

  @override
  String get changePasswordSuccess => 'Passwort geändert.';

  @override
  String get changeEmailSubtitle =>
      'Wir schicken einen Link an deine neue Adresse. Wenn in deinem Konto schon eine E-Mail-Adresse hinterlegt ist, schicken wir auch dorthin einen Link.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'In deinem Konto: $email';
  }

  @override
  String get changeEmailNewLabel => 'Neue E-Mail';

  @override
  String get changeEmailPasswordLabel => 'Dein Passwort';

  @override
  String get changeEmailSameAsCurrent =>
      'Das ist bereits deine E-Mail-Adresse.';

  @override
  String get changeEmailWrongPassword => 'Das ist nicht dein Passwort.';

  @override
  String get changeEmailSubmit => 'Bestätigung anfordern';

  @override
  String get changeEmailSentTitle => 'Schau in dein Postfach';

  @override
  String changeEmailSentMessage(String email) {
    return 'Öffne den Link in $email. Wenn in deinem Konto schon eine E-Mail-Adresse hinterlegt ist, öffne auch den Link dort.';
  }

  @override
  String get changeEmailSentExpiry => 'Jeder Link läuft nach 24 Stunden ab.';

  @override
  String get changeEmailSentDone => 'Alles klar';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount Videos',
      one: '$formattedCount Video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Gegenseitig';

  @override
  String get socialProofFollowsYou => 'Folgt dir';

  @override
  String get socialProofYouFollow => 'Du folgst';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount Follower',
      one: '$formattedCount Follower',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Videos laden gerade nicht.\nDas liegt an uns, nicht an dir – wir sind dran.';

  @override
  String get feedOfflineMessage =>
      'Du bist offline.\nPrüfe deine Verbindung und versuch es nochmal.';

  @override
  String get dbFailureTitle => 'Lokale Datenbank konnte nicht entsperrt werden';

  @override
  String get dbFailureAdviceResettable =>
      'Ein Neustart hilft hier nicht. Das Zurücksetzen der lokalen Datenbank unten gibt Divine einen sauberen Start — dein Konto bleibt bestehen.';

  @override
  String get dbFailureAdviceRestart =>
      'Starte Divine neu, nachdem du dein Gerät entsperrt hast. Wenn das weiterhin passiert, aktualisiere die App oder wende dich an den Support.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Versuche, Divine einmal neu zu starten. Wenn das weiterhin passiert, aktualisiere die App oder kontaktiere den Support. Deine lokalen Daten sind noch vorhanden.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnose: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divine schließen';

  @override
  String get dbFailureResetAction => 'Lokale Datenbank zurücksetzen';

  @override
  String get dbFailureConfirmTitle => 'Lokale Datenbank zurücksetzen?';

  @override
  String get dbFailureConfirmBody =>
      'Dein Konto bleibt. Auf diesem Gerät gespeicherte Entwürfe und Clips werden gelöscht — Nachrichten und Feeds kommen aus dem Netzwerk zurück.';

  @override
  String get dbFailureResetConfirm => 'Lokale Datenbank jetzt zurücksetzen';

  @override
  String get dbFailureCancel => 'Abbrechen';

  @override
  String get dbFailureResetFailed =>
      'Das hat nicht geklappt. Schließe Divine und versuche es erneut.';

  @override
  String get dbFailureResetDoneTitle => 'Lokale Datenbank zurückgesetzt';

  @override
  String get dbFailureResetDoneBody =>
      'Schließe Divine und öffne es erneut — der nächste Start legt eine frische lokale Datenbank an.';

  @override
  String get authSignInOptionsInfo => 'Über Anmeldeoptionen';

  @override
  String get authShowPassword => 'Passwort anzeigen';

  @override
  String get authHidePassword => 'Passwort ausblenden';

  @override
  String get followUserSemanticLabel => 'Nutzer folgen';

  @override
  String get unfollowUserSemanticLabel => 'Nutzer nicht mehr folgen';

  @override
  String get commentsLoadingSemanticLabel => 'Kommentare werden geladen';

  @override
  String get analyticsWindowAll => 'Alle';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Nutzer folgen $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Nutzer nicht mehr folgen $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / Monat';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / Jahr';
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
  String get updateGentleTitle => 'Frisches Update';

  @override
  String updateGentleBody(String version) {
    return 'Version $version ist da';
  }

  @override
  String get updateModerateTitle =>
      'Seit deinem letzten Besuch gibt es ein Update';

  @override
  String get updateUrgentTitle => 'Dir fehlen wichtige Fehlerbehebungen';

  @override
  String get requiredUpdateTitle => 'Zeit für ein Divine-Update';

  @override
  String get requiredUpdateBody =>
      'Diese Version hat ein Problem, mit dem wir sie nicht weiterlaufen lassen können. Aktualisiere, um weiterzumachen. Deine Entwürfe und Clips bleiben auf diesem Gerät.';

  @override
  String get requiredUpdateUnavailableTitle => 'Diese Version läuft nicht mehr';

  @override
  String get requiredUpdateUnavailableBody =>
      'Sie hat ein Problem, mit dem wir sie nicht weiterlaufen lassen können, und für dieses Gerät finden wir noch kein Update. Versuch es später noch einmal oder kontaktiere den Support. Lösch die App nicht, sonst sind deine Entwürfe und Clips weg.';

  @override
  String get updateNotNow => 'Nicht jetzt';

  @override
  String get updateAction => 'Aktualisieren';

  @override
  String get announcementViewContest => 'Wettbewerb ansehen';

  @override
  String get featuredFeedUnavailable =>
      'Dieser empfohlene Feed ist nicht mehr verfügbar.';

  @override
  String updateNewIn(String version) {
    return 'Neu in $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Update verfügbar';

  @override
  String get soundUploadChooseFile => 'Audiodatei auswählen';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV oder FLAC';

  @override
  String get soundUploadChangeFile => 'Ändern';

  @override
  String get soundUploadReuseNotice =>
      'Alle auf Divine können diesen Sound in ihren Videos verwenden. Du wirst jedes Mal genannt.';

  @override
  String get soundUploadShareAction => 'Sound teilen';

  @override
  String get soundUploadShared =>
      'Dein Sound ist online und in Sounds gespeichert.';

  @override
  String get soundUploadFailed =>
      'Der Sound konnte nicht geteilt werden. Versuch es erneut.';

  @override
  String get soundUploadSignInFirst =>
      'Melde dich an, um einen Sound zu teilen.';

  @override
  String get soundUploadAccountRestricted =>
      'Dein Konto ist eingeschränkt, deshalb konnte der Sound nicht geteilt werden.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Diesen Sound löschen?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Er gehört dir, also verschwindet er für alle aus den Sound-Listen und Credits auf Divine. Die Audiodatei selbst bleibt vorerst unter ihrem Link erreichbar, und Videos, die ihn schon verwenden, behalten ihre Tonspur.';

  @override
  String get savedSoundDeleteForEveryone => 'Für alle löschen';

  @override
  String get savedSoundRemoveLocallyOnly => 'Nur aus Sounds entfernen';

  @override
  String get savedSoundDeleted => 'Sound gelöscht';

  @override
  String get savedSoundDeleteFailed =>
      'Der Sound konnte nicht gelöscht werden. Versuch es erneut.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Du kannst nur Sounds löschen, die du geteilt hast.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Erneut in Sounds speichern';

  @override
  String get crosspostingBenefitTitle => 'Bring deine Loops überall hin';

  @override
  String get crosspostingBenefitBody =>
      'Einmal auf Divine posten, direkt auf Instagram teilen. Deine Leute sind schon dort — geh sie treffen. Jeder Loop, den du sendest, trägt einen kleinen Link nach Hause, damit auch der nächste Creator uns findet.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Mit $platform verbinden';
  }

  @override
  String get crosspostingAutoTitle => 'Einmal einstellen';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Jeder neue Loop, den du postest, geht für dich an $platform — ohne zusätzliche Taps. Gilt nur für Loops, die du veröffentlichst, nachdem du es eingeschaltet hast.';
  }

  @override
  String get crosspostingAutoEnable => 'Automatik einschalten';

  @override
  String get settingsAccountTitle => 'Konto';

  @override
  String get settingsWhatYouSeeTitle => 'Was du siehst';

  @override
  String get settingsCreateShareTitle => 'Erstellen und teilen';

  @override
  String get settingsPrivacySafetyTitle => 'Datenschutz und Sicherheit';

  @override
  String get settingsAppPreferencesTitle => 'App-Einstellungen';

  @override
  String get settingsConnectionsTitle => 'Verbindungen';

  @override
  String get settingsHelpAboutTitle => 'Hilfe und über Divine';

  @override
  String get settingsCreatorToolsSection => 'Creator-Tools';

  @override
  String get settingsNostrNetworkSection => 'Nostr-Netzwerk';

  @override
  String get settingsAboutDivineSection => 'Über Divine';

  @override
  String get settingsAdvancedSection => 'Erweitert';

  @override
  String get settingsAccountSubtitle =>
      'Anmeldung, Identität, Schlüssel und Kontodaten';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Sprache, Untertitel, Videoformat und Filter';

  @override
  String get settingsCreateShareSubtitle =>
      'Aufnehmen, Veröffentlichen und Creator-Tools';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Nutzungsdaten, Moderation und blockierte Konten';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Darstellung, Sprache, Speicher und erweiterte Optionen';

  @override
  String get settingsConnectionsSubtitle =>
      'Apps, Relays, Medienserver und Berechtigungen';

  @override
  String get settingsHelpAboutSubtitle =>
      'Support, Rechtliches und App-Informationen';

  @override
  String get settingsDiscordTitle => 'Tritt unserem Discord-Server bei';

  @override
  String get settingsDiscordSubtitle =>
      'Tausch dich mit dem Divine-Team und der Community aus';

  @override
  String get settingsDiscordOpenError => 'Discord konnte nicht geöffnet werden';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted Loops',
      one: '$formatted Loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '$count Person',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitglieder',
      one: '$count Mitglied',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Alle anzeigen';

  @override
  String get peopleListsLoadFailed =>
      'Diese Liste konnte nicht geladen werden.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Setz Leute auf eine Liste und ihre neuesten Videos landen in einem Feed, den alle anschauen können.';

  @override
  String get peopleListsPublicNotice =>
      'Diese Liste ist öffentlich. Alle können ihren Namen, ihre Beschreibung und die Personen darin sehen.';

  @override
  String get peopleListsPeopleLabel => 'Personen';

  @override
  String get peopleListsPeopleNone => 'Keine Personen hinzugefügt';

  @override
  String get peopleListsSessionChanged =>
      'Dein Konto oder dein Zugriff auf die Liste hat sich geändert. Öffne diese Seite erneut, um fortzufahren.';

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
          'Verbinde diese Konten in den Crossposting-Einstellungen neu, um weiter zu posten: $platforms.',
      one:
          'Verbinde $platforms in den Crossposting-Einstellungen neu, um weiter zu posten.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Maschinell übersetzt';

  @override
  String get ideasNeedIdeas => 'Brauchst du Ideen?';

  @override
  String get ideasHide => 'Ideen ausblenden';

  @override
  String get ideasFromVideo => 'Aus meinem Video';

  @override
  String get ideasSurprise => 'Überrasch mich';

  @override
  String get ideasPrepare => 'Vorschläge auf dem Gerät vorbereiten';

  @override
  String get ideasUnavailable =>
      'Videoideen sind gerade nicht verfügbar. Versuch Überrasch mich.';

  @override
  String get ideasSourceVideo => 'Basierend auf deinem Video';

  @override
  String get ideasSourceTranscript => 'Basierend auf deinem Transkript';

  @override
  String get ideasSourcePremade => 'Ein bisschen Inspiration';

  @override
  String get ideasUseBoth => 'Beides verwenden';

  @override
  String get ideasMore => 'Mehr Ideen';

  @override
  String get ideasGenerateTranscript => 'Transkript erstellen';

  @override
  String get ideasEditTranscript => 'Transkript bearbeiten';

  @override
  String get ideasTranscript => 'Transkript für Ideen';

  @override
  String get ideasTranscriptionNotice =>
      'Die Transkription nutzt den Divine-Dienst und ersatzweise dein Gerät. Textvorschläge bleiben auf deinem Handy. Deinem Beitrag werden dadurch keine Untertitel hinzugefügt.';

  @override
  String get ideasApplied => 'Idee eingefügt. Mach sie zu deiner.';

  @override
  String get ideasUndo => 'Rückgängig';

  @override
  String get ideasTitleOne => 'Ein kleiner Moment';

  @override
  String get ideasDescriptionOne => 'Das wollte ich teilen.';

  @override
  String get ideasTitleTwo => 'Los geht’s';

  @override
  String get ideasDescriptionTwo => 'Ein kleines Stück aus meinem Tag.';

  @override
  String get ideasTitleThree => 'Für die Schleife';

  @override
  String get ideasDescriptionThree => 'Ein Moment zum Festhalten.';

  @override
  String get ideasTitleFour => 'Selbst gemacht';

  @override
  String get ideasDescriptionFour => 'Eine Kleinigkeit von mir.';

  @override
  String get ideasTitleFive => 'Ohne große Erklärung';

  @override
  String get ideasDescriptionFive => 'Wollte ich einfach teilen.';

  @override
  String get ideasTitleSix => 'Ein bisschen Heute';

  @override
  String get ideasDescriptionSix => 'Das lasse ich hier.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Räume, $displayCount ungelesene Nachrichten',
      one: 'Räume, $displayCount ungelesene Nachricht',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount neu',
      one: '$displayCount neu',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount ungelesene Nachrichten',
      one: '$displayCount ungelesene Nachricht',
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
      other: '$displayCount Personen',
      one: '$displayCount Person',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount Nachrichten',
      one: '$displayCount Nachricht',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Letzte 24 Std.';

  @override
  String get messagesRoomLoading => 'Aktivität wird geprüft…';

  @override
  String get messagesRoomLoadFailed =>
      'Die Aktivität konnte nicht geladen werden.';

  @override
  String get messagesRoomEmpty =>
      'Keine Nachrichten in letzter Zeit. Sag Hallo.';

  @override
  String get messagesDirect => 'Direkt';

  @override
  String get messagesRooms => 'Räume';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Räume ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Öffentliche Testräume';

  @override
  String get messagesPublicTestDisclosure =>
      'Diese Testräume sind öffentlich. Alle mit Zugang können deine Nachrichten lesen.';

  @override
  String get messagesNoRooms => 'Noch keine Räume';

  @override
  String get messagesRoomConnectionError =>
      'Dieser Raum ist gerade nicht erreichbar. Überprüfe deine Verbindung und versuch es nochmal.';

  @override
  String get followedHashtagsTitle => 'Abonnierte Hashtags';

  @override
  String get manageHashtags => 'Hashtags verwalten';

  @override
  String get followedHashtagsEmpty =>
      'Folge einem Hashtag auf seiner Seite, um ihn hier zu finden.';

  @override
  String get soundRequestAction => 'Diesen Sound anfragen';

  @override
  String get soundRequestTitle => 'Jemand möchte deinen Sound verwenden';

  @override
  String get soundRequestDescription =>
      'Erlaube die Wiederverwendung des Sounds dieses Videos, damit alle damit remixen können.';

  @override
  String get soundRequestEnable => 'Sound zur Wiederverwendung freigeben';

  @override
  String get soundRequestSent => 'Sound angefragt';

  @override
  String get soundReadyTitle => 'Dein angefragter Sound ist bereit';

  @override
  String get soundReadyDescription =>
      'Nutze ihn in deinem nächsten Video oder speichere ihn in deiner Soundbibliothek.';

  @override
  String get soundReadyUse => 'Diesen Sound verwenden';

  @override
  String get soundReadySave => 'In Meine Sounds speichern';

  @override
  String get soundRequestSaved => 'Gespeichert';

  @override
  String get inboxRequestsMarkAllReadShort => 'Alle als gelesen markieren';

  @override
  String get inboxRequestsDismissed => 'Zurückgelegt';

  @override
  String get inboxRequestsDismissedEmpty => 'Nichts zurückgelegt';

  @override
  String get inboxRequestDismiss => 'Zurücklegen';

  @override
  String get inboxRequestRestore => 'Wiederherstellen';

  @override
  String get inboxThreadMarkRead => 'Als gelesen markieren';

  @override
  String get inboxThreadMarkedRead => 'Als gelesen markiert';

  @override
  String get videoEditorLayoutLabel => 'Layout';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Clips im Split-Screen anordnen';

  @override
  String get videoEditorMakeSquareLabel => 'Quadratisch';

  @override
  String get videoEditorMakeVerticalLabel => 'Hochformat';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Video quadratisch machen';

  @override
  String get videoEditorMakeVerticalSemanticLabel =>
      'Video ins Hochformat bringen';

  @override
  String get videoEditorMadeSquareAnnouncement =>
      'Das Video ist jetzt quadratisch';

  @override
  String get videoEditorMadeVerticalAnnouncement =>
      'Das Video ist jetzt im Hochformat';

  @override
  String get videoEditorLayoutTitle => 'Layout';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Layout schließen';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Layout einfügen';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Nebeneinander';

  @override
  String get videoEditorLayoutPresetStacked => 'Übereinander';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Drei Reihen';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Eins über zwei';

  @override
  String get videoEditorLayoutPresetGrid => 'Vierer-Raster';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Drei nebeneinander';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Zwei über eins';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Eins neben zwei';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Zwei neben eins';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Eins über drei';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Bild im Bild, oben links';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Bild im Bild, oben rechts';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Bild im Bild, unten links';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Bild im Bild, unten rechts';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Schräg nebeneinander';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Schräg übereinander';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Drei schräge Reihen';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Vier nebeneinander';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Vier Reihen';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Drei über eins';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Eins neben drei';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Drei neben eins';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Rundes Fenster, oben links';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Rundes Fenster, oben rechts';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Rundes Fenster, unten links';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Rundes Fenster, unten rechts';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Zwei runde Fenster';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Drei runde Fenster';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Zelle $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Zelle $number, leer';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Clip in der Zelle ersetzen';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Clip aus der Zelle entfernen';

  @override
  String get videoEditorLayoutGapLabel => 'Abstand';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Rahmenfarbe';

  @override
  String get videoEditorLayoutApplying => 'Dein Layout wird angeordnet …';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Schritt $step von $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Das Layout konnte nicht eingefügt werden. Versuch es noch mal.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Nicht alle Clips haben gepasst – alle Zellen sind voll.';

  @override
  String userRowPosted(String time) {
    return 'Gepostet $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Gruppe verlassen';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Gruppenmitglieder';

  @override
  String get inboxRenameGroup => 'Gruppe umbenennen';

  @override
  String get inboxGroupNameLabel => 'Gruppenname';

  @override
  String get inboxRenameGroupSave => 'Speichern';

  @override
  String get inboxRenameGroupFailed =>
      'Die Gruppe konnte nicht umbenannt werden. Versuch es nochmal.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Du hast die Gruppe in „$name“ umbenannt';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender hat die Gruppe in „$name“ umbenannt';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Die Gruppe heißt jetzt „$name“';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Gruppe verlassen?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Sie verschwindet aus deinem Posteingang, und neue Nachrichten holen sie nicht zurück. Schreib wieder in die Gruppe, um zurückzukommen. Die anderen erfahren nichts davon.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Verlassen';

  @override
  String get inboxLeftGroup => 'Du hast die Gruppe verlassen';

  @override
  String get listPrivateConversionTooLarge =>
      'Diese Liste ist zu groß, um sie privat zu machen. Entferne zuerst einige Videos. Deine Änderungen bleiben hier erhalten und wurden noch nicht gespeichert.';

  @override
  String get listsDiscoveryLoadingLabel => 'Listen werden geladen';

  @override
  String get listsDiscoveryEmpty =>
      'Diesmal sind keine Listen aufgetaucht. Zieh nach unten zum Aktualisieren.';

  @override
  String get listSearchPeopleUnavailable =>
      'Personenlisten sind gerade nicht verfügbar.';

  @override
  String get listSearchVideosUnavailable =>
      'Videolisten sind gerade nicht verfügbar.';

  @override
  String get authAccountCleanupFailed =>
      'Die Daten des vorherigen Kontos konnten nicht gelöscht werden. Versuche es erneut.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Personen suchen';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$name aus der Liste entfernen';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Liste konnte nicht aktualisiert werden. Bitte versuch es nochmal.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$name zur Liste hinzufügen';
  }

  @override
  String get listMakePublicLabel => 'Öffentlich machen';

  @override
  String get listMakePublicSubtitle => 'Lass andere diese Liste sehen';

  @override
  String get listVideoNotAdded =>
      'Deine Liste wurde erstellt, aber dieses Video wurde nicht hinzugefügt.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Wenn du diese Liste privat machst, werden auch ihre Mitwirkenden entfernt.';

  @override
  String get listVideoPendingSync =>
      'Deine Liste und dein Video sind hier gespeichert. Das Video wartet auf die Synchronisierung.';

  @override
  String get listRetrySync => 'Jetzt synchronisieren';

  @override
  String get listRelayBlocked =>
      'Das Relay hat diese Änderung abgelehnt. Deine Änderungen sind auf diesem Gerät gespeichert.';

  @override
  String get listConflictNotice =>
      'Diese Liste wurde anderswo geändert. Deine lokalen Änderungen sind hier weiterhin gespeichert.';

  @override
  String get listUseLatestVersion => 'Neueste synchronisierte Liste verwenden';

  @override
  String get listDiscardDraftConfirmation =>
      'Dadurch werden deine lokalen Änderungen verworfen und durch die neueste synchronisierte Liste ersetzt.';

  @override
  String get listDiscardLocalEdits => 'Lokale Änderungen verwerfen';

  @override
  String get listPermissionsUnconfirmed =>
      'Diese Änderung konnte nicht bestätigt werden. Versuch es erneut.';

  @override
  String get listRecoveryPending =>
      'Diese Liste hat Änderungen, die auf die Synchronisierung warten.';

  @override
  String get listPermissionsRecoveryPending =>
      'Deine Änderung wurde angenommen. Tippe auf Jetzt synchronisieren, um das Speichern abzuschließen. Bis dahin ist die Bearbeitung pausiert.';

  @override
  String get listRecoveryReadOnly =>
      'Einige gespeicherte Änderungen an Videolisten müssen wiederhergestellt werden. Du kannst Videolisten ansehen, aber die Bearbeitung ist vorübergehend pausiert.';

  @override
  String get listAddToLists => 'Zu Listen hinzufügen';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Dein Konto wird gerade gelöscht, aber wir konnten dich nicht vollständig abmelden. Versuch es noch einmal.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Dein Divine-Konto wurde gelöscht, aber du bist auf diesem Gerät noch angemeldet. Versuch es noch einmal.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loop geglättet';

  @override
  String get videoEditorLoopRepairProgress => 'Dein Loop wird ausgerichtet…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loop geglättet. $seconds s entfernt.';
  }

  @override
  String get notificationFromDivine => 'Von Divine';

  @override
  String get announcementUnavailable =>
      'Diese Mitteilung ist nicht mehr verfügbar.';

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
  String get creatorHighlightLabel => 'Dein Highlight des Tages';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Heute von dir erstellte Videos: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Kreative Tage diese Woche: $count. Mach weiter.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bisherige Aufrufe insgesamt für die Videos, die du diese Woche gepostet hast: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Das meistgesehene deiner Videos von dieser Woche';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Aufrufe bisher: $countString – und es werden mehr.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bisherige Likes für die Videos, die du diese Woche gepostet hast: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bisherige Kommentare zu den Videos, die du diese Woche gepostet hast: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Sieh dir deine Statistik an';

  @override
  String get creatorHighlightInvite => 'Bring deine Leute mit';

  @override
  String get inviteFriendsTitle => 'Bring deine Leute mit';

  @override
  String get inviteFriendsMessageLabel => 'Deine Nachricht';

  @override
  String get inviteFriendsDefaultMessage =>
      'Kennst du Vine noch? Es ist wieder da und sie haben KI verboten!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Dein Link wird am Ende angehängt: $url';
  }

  @override
  String get inviteFriendsShare => 'Teilen';

  @override
  String get inviteFriendsShareFailed =>
      'Teilen konnte nicht geöffnet werden. Versuch es noch mal.';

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
      'Lass uns zusammen ein Video machen! Öffne Divine, tritt meinem Raum bei und filme deinen Teil.';

  @override
  String get collabRoomJoinDmBody =>
      'Ich bin dabei! Kann\'s kaum erwarten, meinen Teil zu filmen.';

  @override
  String get collabRoomDeclineDmBody => 'Diesmal bin ich raus. Viel Spaß!';

  @override
  String get collabRoomLeaveDmBody => 'Ich hab unseren Videoraum verlassen.';

  @override
  String get collabRoomStartedDmBody =>
      'Wir drehen! Öffne Divine und filme deinen Teil.';

  @override
  String get collabRoomPostedDmBody =>
      'Unser Video ist online! Danke, dass du dabei warst.';

  @override
  String get collabRoomCancelledDmBody => 'Ich hab unseren Videoraum abgesagt.';

  @override
  String get collabRoomUpdatedDmBody =>
      'In unserem Videoraum hat sich was getan. Öffne Divine und schau nach.';

  @override
  String get collabRoomCameraMode => 'Zusammen';

  @override
  String get collabRoomTitle => 'Gemeinsam machen';

  @override
  String get collabRoomMissing => 'Diesen Raum gibt\'s nicht mehr.';

  @override
  String get collabRoomYou => 'Du';

  @override
  String get collabRoomHost => 'Host';

  @override
  String get collabRoomStatusInvited => 'Eingeladen';

  @override
  String get collabRoomStatusJoined => 'Dabei';

  @override
  String get collabRoomStatusPartIn => 'Teil ist da';

  @override
  String get collabRoomStatusDeclined => 'Kann nicht';

  @override
  String get collabRoomStatusLeft => 'Ausgestiegen';

  @override
  String get collabRoomStatusRemoved => 'Diesmal nicht dabei';

  @override
  String get collabRoomPickLayout => 'Layout wählen';

  @override
  String get collabRoomStartButton => 'Dreh starten';

  @override
  String get collabRoomStartHint =>
      'Starte, sobald jemand beigetreten ist. Wer bis dahin nicht dabei ist, setzt diesmal aus.';

  @override
  String get collabRoomWaitingForHost =>
      'Warte, bis der Host den Dreh startet.';

  @override
  String get collabRoomJoinButton => 'Beitreten';

  @override
  String get collabRoomLeaveButton => 'Raum verlassen';

  @override
  String get collabRoomFilmPartButton => 'Meinen Teil filmen';

  @override
  String get collabRoomRefilmPartButton => 'Nochmal filmen';

  @override
  String get collabRoomFilmHint =>
      'Alle filmen ihren eigenen Teil. Er wird auf die Form deiner Zelle zugeschnitten.';

  @override
  String get collabRoomComposeButton => 'Zusammensetzen';

  @override
  String get collabRoomComposeWaiting => 'Warte auf die Teile von allen.';

  @override
  String get collabRoomSoundHint =>
      'Tippe auf einen Teil, um seinen Ton zu nehmen.';

  @override
  String get collabRoomSoundSemanticLabel => 'Ton dieses Teils verwenden';

  @override
  String get collabRoomRemoveMember => 'Entfernen';

  @override
  String get collabRoomCancelButton => 'Absagen';

  @override
  String get collabRoomCancelConfirmTitle => 'Dieses Video absagen?';

  @override
  String get collabRoomCancelConfirmBody => 'Der Raum schließt für alle.';

  @override
  String get collabRoomPickNewLayout =>
      'Jemand ist raus. Wähle ein Layout für alle, die noch da sind.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Jemand ist dazugekommen. Wähle ein Layout, das für alle passt.';

  @override
  String get collabRoomComposing => 'Wird zusammengesetzt…';

  @override
  String get collabRoomComposeFailed =>
      'Das Video ließ sich nicht zusammensetzen. Versuch\'s nochmal.';

  @override
  String get collabRoomPosted =>
      'Das Video ist online. Starke Arbeit, alle zusammen!';

  @override
  String get collabRoomCancelled => 'Dieser Raum wurde abgesagt.';

  @override
  String get collabRoomActionFailed =>
      'Das hat nicht geklappt. Prüf deine Verbindung und versuch\'s nochmal.';

  @override
  String get collabRoomRemovedYou => 'Diesmal bist du nicht dabei.';

  @override
  String get collabRoomDeclinedYou => 'Du hast diesmal abgesagt.';

  @override
  String get collabRoomPartSent =>
      'Dein Teil ist da. Der Host setzt alles zusammen.';

  @override
  String get collabRoomPartTitle => 'Dein Teil';

  @override
  String get collabRoomPartRendering => 'Dein Teil wird vorbereitet…';

  @override
  String get collabRoomPartRenderFailed =>
      'Dein Teil ließ sich nicht vorbereiten.';

  @override
  String get collabRoomPartSendButton => 'Meinen Teil senden';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Dein Teil wird hochgeladen… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Hochgeladen. Bereit zum Senden.';

  @override
  String get collabRoomInviteAgain => 'Erneut einladen';

  @override
  String get collabRoomLeaveConfirmTitle => 'Raum verlassen?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Nur der Host kann dich wieder einladen.';

  @override
  String get collabRoomPartSendFailed =>
      'Dein Teil ließ sich nicht senden. Versuch\'s nochmal.';

  @override
  String get collabRoomLobbyTitle => 'Zusammen ein Video machen';

  @override
  String get collabRoomLobbyBody =>
      'Lade bis zu 3 Leute ein. Alle filmen ihren eigenen Teil, und daraus wird ein Split-Screen-Video.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Du und bis zu 3 Leute. Ein Split-Screen-Video.';

  @override
  String get collabRoomLobbyInvite => 'Leute einladen';

  @override
  String get collabRoomInvitePickerTitle => 'Wer ist dabei?';

  @override
  String get collabRoomTileHosting => 'Dein Raum';

  @override
  String get collabRoomTileGuest => 'Raum von jemandem';

  @override
  String collabRoomTileOwner(String name) {
    return 'Raum von $name';
  }

  @override
  String get collabRoomTileInvited => 'Du bist eingeladen';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Teile werden gefilmt · $done von $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Warte, bis Leute beitreten';

  @override
  String get collabRoomPhaseReady => 'Bereit zum Dreh';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Warte, bis der Host den Dreh startet';

  @override
  String get collabRoomCreateFailed =>
      'Die Einladungen ließen sich nicht senden. Versuch\'s nochmal.';

  @override
  String get collabRoomInviteCardTitle => 'Lass uns zusammen ein Video machen';

  @override
  String get collabRoomInviteCardBody =>
      'Tritt dem Raum bei, und alle filmen ihren eigenen Teil.';

  @override
  String get collabRoomOpenButton => 'Raum öffnen';

  @override
  String get collabRoomCallMute => 'Stumm';

  @override
  String get collabRoomCallUnmute => 'Ton an';

  @override
  String get collabRoomCallCameraOn => 'Kamera an';

  @override
  String get collabRoomCallCameraOff => 'Kamera aus';

  @override
  String get collabRoomCallConnecting => 'Call wird verbunden…';

  @override
  String get collabRoomCallFailed =>
      'Der Call ließ sich nicht starten. Prüf, ob Divine dein Mikrofon nutzen darf.';

  @override
  String get collabRoomCallUnreachable =>
      'Die anderen sind nicht erreichbar. Prüf deine Verbindung und versuch\'s nochmal.';

  @override
  String get collabRoomCallJoin => 'Call beitreten';

  @override
  String get collabRoomCallCameraFailed =>
      'Deine Kamera ließ sich nicht einschalten.';

  @override
  String get collabRoomCallMuted => 'Stumm';

  @override
  String get collabRoomSwapSeatHint =>
      'Tippe zwei Plätze im Layout an, um sie zu tauschen.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Diesen Platz tauschen';

  @override
  String get collabRoomArrangementSideBySide => 'Nebeneinander';

  @override
  String get collabRoomArrangementSeries => 'Nacheinander';

  @override
  String get collabRoomPartLengthLabel => 'Jeder Teil';

  @override
  String get collabRoomSwapOrderHint =>
      'Tippe zwei Teile an, um ihre Reihenfolge zu tauschen.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Alle filmen ihren eigenen Teil, bis zu $seconds s. Die Teile laufen nacheinander.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Alle Teile sind da. Setz sie zusammen!';

  @override
  String get badgeDiscoveryTitle => 'Abzeichen bringen Menschen zusammen';

  @override
  String get badgeDiscoveryBody =>
      'Alle können Abzeichen erstellen und verleihen. Du entscheidest, welche in deinem Profil erscheinen. Entdecke ein Abzeichen, lerne seine Community kennen und folge ihren Mitgliedern.';

  @override
  String get badgeDiscoveryMyBadges => 'Meine Abzeichen';

  @override
  String get badgeDiscoveryEmpty =>
      'Noch keine Communitys gefunden. Zieh nach unten, um es erneut zu versuchen.';

  @override
  String get badgeCommunityFollowHint =>
      'Fügt Community-Videos zu deinem „Folge ich“-Feed hinzu. Personen folgst du einzeln.';

  @override
  String get badgeOfficialLabel => 'Offiziell';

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
    return 'Mehr erfahren auf $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Videos von $badgeName';
  }

  @override
  String get menuBarEdit => 'Bearbeiten';

  @override
  String get menuBarUndo => 'Rückgängig';

  @override
  String get menuBarRedo => 'Wiederholen';

  @override
  String get menuBarCut => 'Ausschneiden';

  @override
  String get menuBarCopy => 'Kopieren';

  @override
  String get menuBarPaste => 'Einsetzen';

  @override
  String get menuBarSelectAll => 'Alles auswählen';

  @override
  String get menuBarView => 'Darstellung';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Vorheriges Video';

  @override
  String get menuBarNextVideo => 'Nächstes Video';

  @override
  String get menuBarPlayPause => 'Abspielen/Pausieren';

  @override
  String get menuBarMute => 'Stummschalten';

  @override
  String get menuBarUnmute => 'Ton einschalten';

  @override
  String get menuBarWindow => 'Fenster';

  @override
  String get menuBarHelp => 'Hilfe';

  @override
  String get emailConfirmationTitle => 'Bestätige deine E-Mail';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Wir haben einen Link an $email geschickt. Tippe darauf, um Nachrichten freizuschalten und sicherzugehen, dass du immer wieder in dein Konto kommst.';
  }

  @override
  String get emailConfirmationResendButton => 'E-Mail erneut senden';

  @override
  String emailConfirmationNotice(String email) {
    return 'Du bist drin! Schau bei $email nach, um dein Konto zu bestätigen.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Bestätigung angefordert. Schau in dein Postfach.';

  @override
  String get emailConfirmationResendFailed =>
      'Das hat nicht geklappt. Versuch es gleich noch mal.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Bestätige deine E-Mail, um Nachrichten zu schreiben';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Tippe auf den Link, den wir an $email geschickt haben. Dann kann\'s mit Nachrichten losgehen.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Schau in deinem Posteingang nach dem Bestätigungslink.';

  @override
  String get emailConfirmationDone =>
      'E-Mail bestätigt. Nachrichten sind freigeschaltet.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-Mail bestätigt.';

  @override
  String get emailConfirmationAddEmailTitle => 'E-Mail hinzufügen';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Dein Konto hat gerade keine E-Mail. Füge eine hinzu, damit du immer wieder in dein Konto kommst.';

  @override
  String get emailConfirmationAddEmailButton => 'E-Mail hinzufügen';

  @override
  String get emailConfirmationSendBlocked =>
      'Bestätige deine E-Mail, um Nachrichten zu senden.';

  @override
  String get emailConfirmationCapReached =>
      'Das ist das Stundenlimit für neue Konten. Bestätige deine E-Mail, um es aufzuheben.';

  @override
  String get findPeopleTitle => 'Leute finden';

  @override
  String get findPeopleDescription =>
      'Folge aktiven Kreativen und wiederhergestellten Vine-Archiven.';

  @override
  String get findPeopleSuggested => 'Für dich vorgeschlagen';

  @override
  String get findPeopleArchive => 'Wiederhergestelltes Vine-Archiv';

  @override
  String get findPeopleEmpty =>
      'Im Moment keine weiteren Vorschläge. Suche nach jemandem.';

  @override
  String get findPeopleDismiss => 'Vorschlag ausblenden';

  @override
  String get findPeopleLoadMore => 'Mehr laden';

  @override
  String get findPeopleContinueWatching => 'Weiterschauen';

  @override
  String get settingsSearchHint => 'Einstellungen durchsuchen';

  @override
  String get settingsSearchNoResults =>
      'Keine Einstellungen gefunden. Versuch ein anderes Wort.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'Schriftgröße Schrift Zoom vergrößern verkleinern größer kleiner Buchstaben Barrierefreiheit';

  @override
  String get settingsSearchAppearanceKeywords =>
      'Thema Design Dunkelmodus Hellmodus Farben';

  @override
  String get libraryBackupTitle => 'Bibliothek-Backup';

  @override
  String get settingsStorageBackupDescription =>
      'Bring deine Clips und Entwürfe auf ein anderes Gerät. Ihre Content Credentials kommen mit.';

  @override
  String get settingsStorageBackupButton => 'Sichern oder wiederherstellen';

  @override
  String get libraryBackupIntro =>
      'Speichere deine Clips und Entwürfe in einer Datei und stell sie auf einem anderen Gerät wieder her. Die Content Credentials bleiben bei deinen Clips.';

  @override
  String get libraryBackupEncryptionNote =>
      'Die Datei ist verschlüsselt. Nur dein Konto kann sie öffnen.';

  @override
  String get libraryBackupBackUpButton => 'Bibliothek sichern';

  @override
  String get libraryBackupRestoreButton => 'Aus Backup wiederherstellen';

  @override
  String get libraryBackupPreparing => 'Deine Bibliothek wird vorbereitet…';

  @override
  String get libraryBackupWriting => 'Backup wird gespeichert…';

  @override
  String get libraryBackupReading => 'Backup wird geöffnet…';

  @override
  String get libraryBackupRestoring => 'Bibliothek wird wiederhergestellt…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done von $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Lass Divine offen, bis es fertig ist.';

  @override
  String get libraryBackupSavedTitle => 'Backup gespeichert';

  @override
  String get libraryBackupRestoredTitle => 'Bibliothek wiederhergestellt';

  @override
  String get libraryBackupSizeLabel => 'Größe';

  @override
  String get libraryBackupLeftOutTitle => 'Einige Clips bleiben draußen';

  @override
  String get libraryBackupLeftOutIntro =>
      'Ein Backup enthält nur Clips mit Content Credentials und Entwürfe, deren Clips alle welche haben, damit alles Wiederhergestellte weiter nachweislich mit Divine gedreht ist. Diese können nicht hinein:';

  @override
  String get libraryBackupLeftOutLabel => 'Ausgelassene Clips';

  @override
  String get libraryBackupBackUpRestButton => 'Den Rest sichern';

  @override
  String get libraryBackupNothingLeft => 'Noch kann nichts in ein Backup.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Seine Videodatei ist nicht mehr auf diesem Gerät.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Seine Content Credentials konnten gerade nicht hinzugefügt werden, vielleicht weil du offline bist. Sichere später nochmal, um ihn mitzunehmen.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Diese Version von Divine kann keine Content Credentials hinzufügen.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Stop-Motion-Clips bestehen aus Fotos, die keine Content Credentials tragen können.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Er hat keine Content Credentials, und Divine kann sie nicht nachträglich hinzufügen.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Seine Content Credentials bestätigen nicht, dass er mit Divine gedreht wurde.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Ausgelassene Entwürfe';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Einer seiner Clips ist nicht mehr auf diesem Gerät.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Einem seiner Clips konnten gerade keine Content Credentials hinzugefügt werden, vielleicht weil du offline bist. Sichere später nochmal, um ihn mitzunehmen.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Einer seiner Clips hat keine Content Credentials, und Divine kann sie nicht nachträglich hinzufügen.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Die Content Credentials eines seiner Clips bestätigen nicht, dass er mit Divine gedreht wurde.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Schon auf diesem Gerät';

  @override
  String get libraryBackupUnreadableLabel => 'Übersprungen, nicht lesbar';

  @override
  String get libraryBackupUnprovenLabel =>
      'Übersprungen, keine gültigen Content Credentials';

  @override
  String get libraryBackupDoneButton => 'Fertig';

  @override
  String get libraryBackupUnavailable =>
      'Dein Konto ist noch nicht bereit. Versuch es gleich nochmal.';

  @override
  String get libraryBackupNothingToBackUp => 'Es gibt noch nichts zu sichern.';

  @override
  String get libraryBackupSignerFailed =>
      'Der Schlüssel deines Kontos ist nicht erreichbar. Prüf deine Verbindung und versuch es nochmal.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Die Content Credentials konnten nicht geprüft werden. Verbinde dich mit dem Internet und versuch es nochmal.';

  @override
  String get libraryBackupWrongAccount =>
      'Dieses Backup gehört zu einem anderen Konto. Melde dich mit diesem Konto an, um es wiederherzustellen.';

  @override
  String get libraryBackupNotABackup => 'Diese Datei ist kein Divine-Backup.';

  @override
  String get libraryBackupNewerVersion =>
      'Dieses Backup stammt aus einer neueren Version von Divine. Aktualisiere die App und versuch es nochmal.';

  @override
  String get libraryBackupDamaged =>
      'Dieses Backup ist beschädigt. Es wurde nichts wiederhergestellt.';

  @override
  String get libraryBackupStorageFailed =>
      'Die Datei konnte nicht gelesen oder geschrieben werden. Prüf, ob genug Speicher frei ist, und versuch es nochmal.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW-Inhaltseinstellungen werden auf divine.video verwaltet.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Dieses Video ist altersbeschränkt. Verwalte Einstellungen für Inhalte für Erwachsene auf divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine toleriert weder anstößige Inhalte noch missbräuchliche Nutzer.';

  @override
  String get cameraTipsOpenLabel => '6-Sekunden-Tipps';

  @override
  String get cameraTipsSheetTitle => '6-Sekunden-Tipps';

  @override
  String get cameraTipsAttribution => 'Tutorials von @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Für dieses Tool';

  @override
  String get cameraTipsMoreSection => 'Weitere 6-Sekunden-Tipps';

  @override
  String get cameraTipsAllSection => '6-Sekunden-Tutorials ansehen';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Video-Tutorials konnten nicht geladen werden';

  @override
  String get cameraTipsLoadErrorRetry => 'Erneut versuchen';

  @override
  String get cameraTipsEmptyMessage =>
      'Schau bald wieder vorbei für neue 6-Sekunden-Tutorials von @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Tutorial abspielen';

  @override
  String get cameraTipsPauseVideoLabel => 'Tutorial pausieren';

  @override
  String get cameraTipsClosePlayerLabel => 'Tutorial-Player schließen';

  @override
  String get cameraTipsFullscreenLabel => 'Tutorial im Vollbild ansehen';

  @override
  String get cameraTipsExitFullscreenLabel => 'Vollbild beenden';

  @override
  String get cameraTipsLoadingLabel => 'Tutorials werden geladen';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Musik: $work von $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Urheber';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author auf $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Lizenz';

  @override
  String get cameraTipsCreditEdited => 'Für dieses Tutorial bearbeitet';

  @override
  String get cameraTipsVideoUnavailable => 'Vorschau gerade nicht verfügbar';

  @override
  String get cameraTipsQuickTipCapture =>
      'Tippe oder halte den Auslöser für Clips bis 6 Sekunden und verfeinere sie im Editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Tippe auf den Auslöser, um Bild für Bild eine Loop-Animation aufzunehmen.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Lade Freunde ein, gemeinsam einen 6-Sekunden-Loop im Split-Screen zu filmen.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Tippe und halte irgendwo auf der quadratischen Vorschau für direkte 6-Sekunden-Loops.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Jedes Divine-Video wird direkt in der App gefilmt, damit der Feed echt und menschlich bleibt.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Clips kürzen, Sounds hinzufügen, zeichnen oder Sticker platzieren — dein Entwurf bleibt sicher.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Gestalte Text-Overlays und ziehe sie an jede Stelle im Bild.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Zeichne direkt aufs Video, hebe Momente hervor oder verdecke Bereiche, die du ausblenden willst.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Füge Erwähnungen, Prompts oder Antwort-Sticker hinzu, damit andere in deinen Loop einsteigen.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Kombiniere Musik, eigene Sounds oder Voiceover und stimme sie auf deine Clips ab.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Ordne Clips im Split-Screen an oder löse Clips als schwebende Overlays heraus.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Kombiniere Effekte, Filter oder Farbanpassungen für deinen eigenen Look.';

  @override
  String get videoRecorderShutterHintCapture => 'Tippen oder halten zum Filmen';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Tippen für das nächste Bild';

  @override
  String get videoRecorderShutterHintClassic =>
      'Irgendwo tippen & halten zum Filmen';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get walletSettingsSubtitle => 'Cashu-Ecash und Zaps';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sats',
      one: '$count Sat',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage =>
      'Wallet ist für dieses Konto nicht verfügbar.';

  @override
  String get walletApprovalNeededTitle => 'Wallet-Einrichtung bestätigen';

  @override
  String get walletApprovalNeededBody =>
      'Dein Signer benötigt eine Berechtigung, um deine Cashu-Wallet einzurichten.';

  @override
  String get walletApprovalNeededAction => 'Erneut versuchen';

  @override
  String get walletPendingRecoveryNotice =>
      'Eine frühere Zahlung wird im Hintergrund geprüft. Aktualisiere, falls dein Guthaben unvollständig wirkt.';

  @override
  String get walletRefreshTooltip => 'Wallet aktualisieren';

  @override
  String get walletDepositAction => 'Einzahlen';

  @override
  String get walletWithdrawAction => 'Auszahlen';

  @override
  String get walletReceiveTokenAction => 'Token empfangen';

  @override
  String get walletSendTokenAction => 'Token senden';

  @override
  String get walletDepositTitle => 'Über Lightning einzahlen';

  @override
  String get walletAmountSatsLabel => 'Betrag (Sats)';

  @override
  String get walletCreateInvoiceAction => 'Rechnung erstellen';

  @override
  String get walletInvoiceReadyTitle => 'Lightning-Rechnung';

  @override
  String get walletCopyInvoiceAction => 'Rechnung kopieren';

  @override
  String get walletInvoiceCopied => 'Rechnung in die Zwischenablage kopiert';

  @override
  String get walletCheckPaymentAction => 'Zahlung prüfen';

  @override
  String get walletDismissAction => 'Schließen';

  @override
  String get walletWithdrawTitle => 'Lightning-Rechnung bezahlen';

  @override
  String get walletInvoiceInputLabel => 'BOLT11-Rechnung';

  @override
  String get walletPayInvoiceAction => 'Rechnung bezahlen';

  @override
  String get walletReceiveTokenTitle => 'Cashu-Token einlösen';

  @override
  String get walletTokenInputLabel => 'Cashu-Token (cashuB...)';

  @override
  String get walletRedeemAction => 'Einlösen';

  @override
  String get walletSendTokenTitle => 'Cashu-Token erstellen';

  @override
  String get walletExportTokenAction => 'Token erstellen';

  @override
  String get walletExportedTokenTitle => 'Cashu-Token bereit';

  @override
  String get walletCopyTokenAction => 'Token kopieren';

  @override
  String get walletTokenCopied => 'Token in die Zwischenablage kopiert';

  @override
  String get walletLightningAddressCopied => 'Lightning-Adresse kopiert';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'Noch keine Mints eingerichtet.';

  @override
  String get walletAddMintAction => 'Mint hinzufügen';

  @override
  String get walletAddMintTitle => 'Cashu-Mint hinzufügen';

  @override
  String get walletMintUrlLabel => 'Mint-URL';

  @override
  String get walletHistorySectionTitle => 'Letzte Aktivitäten';

  @override
  String get walletHistoryEmpty => 'Noch keine Wallet-Aktivitäten.';

  @override
  String get walletHistoryReceived => 'Empfangen';

  @override
  String get walletHistorySent => 'Gesendet';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sats zu deiner Wallet hinzugefügt',
      one: '$count Sat zu deiner Wallet hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Rechnung noch nicht bezahlt. Bezahle sie und prüfe erneut.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sats eingelöst',
      one: '$count Sat eingelöst',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Token über $count Sats erstellt',
      one: 'Token über $count Sat erstellt',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sats bezahlt',
      one: '$count Sat bezahlt',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Zahlung wartet auf Bestätigung.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Zahlungsstatus unklar — Mittel sind möglicherweise noch unterwegs. Aktualisiere deine Wallet vor einem erneuten Versuch.';

  @override
  String get walletFeedbackMintAdded => 'Mint hinzugefügt';

  @override
  String get walletPaymentInsufficientBalance =>
      'Es fehlen Sats für den Betrag und die Gebühren.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Diese Person kann keine Zaps empfangen.';

  @override
  String get walletGenericError => 'Wallet-Vorgang fehlgeschlagen';

  @override
  String get walletNotReadyError =>
      'Wallet ist noch nicht bereit. Öffne Wallet in den Einstellungen, um die Einrichtung abzuschließen.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '$recipient zappen';
  }

  @override
  String get zapSheetTitleFallback => 'Zap senden';

  @override
  String get zapCustomAmountLabel => 'Eigener Betrag (Sats)';

  @override
  String get zapCommentLabel => 'Notiz (kann öffentlich sein)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sats zappen',
      one: '$count Sat zappen',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Nicht genug Guthaben. Zahle Sats über Lightning ein, um fortzufahren.';

  @override
  String get zapAddSatsAction => 'Sats über Lightning hinzufügen';

  @override
  String get zapSendingLabel => 'Zap wird gesendet...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sats gezappt',
      one: '$count Sat gezappt',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap wartet auf Bestätigung';

  @override
  String get zapUncertainTitle => 'Zap-Status unklar';

  @override
  String get zapUncertainBody =>
      'Diese Zahlung ist möglicherweise noch unterwegs. Versuche es nicht blind erneut — aktualisiere zuerst deine Wallet.';

  @override
  String get zapFailedTitle => 'Zap fehlgeschlagen';

  @override
  String get zapDoneAction => 'Fertig';

  @override
  String get zapRetryAction => 'Erneut versuchen';

  @override
  String get zapCancelAction => 'Abbrechen';

  @override
  String get walletPaymentSendingDisabled =>
      'Das Senden von Zaps ist für dieses Konto deaktiviert.';

  @override
  String get walletPaymentInvalidInput =>
      'Bitte prüfe die Rechnung oder den Token und versuche es erneut.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Verschiebe zuerst dein Wallet-Guthaben';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Deine Wallet enthält noch Ecash-Sats. Hebe dein Guthaben ab oder exportiere es, bevor du dieses Konto löschst — gelöschte Signierschlüssel können nicht wiederhergestellt werden.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Eine Wallet-Zahlung wird noch im Hintergrund abgeschlossen. Öffne deine Wallet und aktualisiere sie bis zum Abschluss, bevor du dieses Konto löschst.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Du hast einen exportierten Cashu-Token, der noch nicht eingelöst wurde. Prüfe seinen Status oder hole ihn zurück, bevor du dieses Konto löschst.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Auf diesem Gerät existiert eine lokale Wallet-Datei, aber ihr Verschlüsselungsschlüssel konnte nicht gelesen werden. Prüfe deine Wallet, bevor du dieses Konto löschst.';

  @override
  String get walletOpenWalletAction => 'Wallet öffnen';

  @override
  String get walletCustodyDisclosure =>
      'Ecash-Guthaben werden von deiner Cashu-Mint verwahrt, nicht von Divine. Divine kann keine Mittel wiederherstellen, falls eine Mint schließt oder Token nicht mehr einlöst.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Das Senden von Zaps und neue Einzahlungen sind für dieses Konto deaktiviert. Du kannst dein verbleibendes Guthaben weiterhin abheben oder exportieren.';

  @override
  String get walletTakeBackTokenAction => 'Zurückholen';

  @override
  String get walletReviewPaymentAction => 'Zahlung prüfen';

  @override
  String get walletReviewTokenAction => 'Token prüfen';

  @override
  String get walletPreviewAmountLabel => 'Betrag';

  @override
  String get walletWithdrawFeeReserveLabel => 'Max. Gebührenreserve';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Bearbeiten';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Dieser Token stammt von einer unbekannten Mint ($mintHost). Löse nur Token von Mints ein, denen du vertraust.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Du hast eine aktive Lightning-Einzahlungsrechnung, die noch nicht abgelaufen ist. Öffne deine Wallet und prüfe die Zahlung, bevor du dieses Konto löschst.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Deine Wallet enthält noch $count Sats. Hebe dein Guthaben ab oder exportiere es, bevor du dieses Konto löschst — gelöschte Signierschlüssel können nicht wiederhergestellt werden.',
      one:
          'Deine Wallet enthält noch $count Sat. Hebe dein Guthaben ab oder exportiere es, bevor du dieses Konto löschst — gelöschte Signierschlüssel können nicht wiederhergestellt werden.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Trotzdem löschen';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Wallet-Guthaben dauerhaft verlieren?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Durch das Löschen dieses Kontos werden dessen Signierschlüssel dauerhaft gelöscht. Jedes verbleibende Ecash-Guthaben oder jede ausstehende Zahlung geht unwiderruflich verloren und kann von Divine nicht wiederhergestellt werden.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Durch das Löschen dieses Kontos werden dessen Signierschlüssel dauerhaft gelöscht. Deine verbleibenden $count Sats gehen unwiderruflich verloren und können von Divine nicht wiederhergestellt werden.',
      one:
          'Durch das Löschen dieses Kontos werden dessen Signierschlüssel dauerhaft gelöscht. Dein verbleibender $count Sat geht unwiderruflich verloren und kann von Divine nicht wiederhergestellt werden.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Löschen und Guthaben verlieren';

  @override
  String get yearInReviewTitle => '2026 in Loops';

  @override
  String get yearInReviewUnavailable =>
      'Dein Jahresrückblick ist nicht verfügbar.';

  @override
  String yearInReviewThrough(String date) {
    return 'Bis $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Meine Zahlen zeigen';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Meine $countString Videos mit den meisten Likes',
      one: 'Mein Video mit den meisten Likes',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Wir sehen uns im nächsten Loop.';

  @override
  String get yearInReviewPreview => 'Meinen Rückblick erstellen';

  @override
  String get yearInReviewSharePost => 'Beitrag teilen';

  @override
  String get yearInReviewPublicPost =>
      'Alle können diesen Beitrag ansehen und teilen.';

  @override
  String get yearInReviewPost => 'Auf Divine posten';

  @override
  String get yearInReviewCommunity => 'Divines Jahr in Loops';

  @override
  String get yearInReviewPosts => 'Videos, die ich gepostet habe';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Menschen, die seit $date zugeschaut haben';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Einige Videos waren nicht verfügbar und fehlen in diesem Rückblick.';

  @override
  String get watchHistoryTitle => 'Verlauf';

  @override
  String get watchHistorySettingsSubtitle =>
      'Videos, die du auf diesem Gerät angesehen hast';

  @override
  String get watchHistoryEmptyTitle => 'Noch nichts angesehen';

  @override
  String get watchHistoryEmptyMessage =>
      'Videos, die du dir ansiehst, tauchen hier auf, damit du sie wiederfindest.';

  @override
  String get watchHistoryClearLabel => 'Verlauf löschen';

  @override
  String get watchHistoryClearConfirmTitle => 'Deinen Verlauf löschen?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Er wird von diesem Gerät gelöscht. Das lässt sich nicht rückgängig machen. Videos, die du schon gesehen hast, können wieder in deinen Feeds auftauchen.';

  @override
  String get watchHistoryClearConfirmButton => 'Löschen';

  @override
  String get watchHistoryClearFailed =>
      'Dein Verlauf konnte nicht gelöscht werden. Versuch es erneut.';

  @override
  String get desktopRailActivity => 'Aktivität';

  @override
  String get desktopRailLibrary => 'Bibliothek';

  @override
  String get desktopRailCreate => 'Erstellen';

  @override
  String get desktopToggleAutoAdvance => 'Automatisches Weiterblättern';

  @override
  String get desktopToggleReactions => 'Reaktionen';

  @override
  String get desktopAboutMadeWith => 'Entstanden mit';

  @override
  String get desktopProvenanceVerified => 'Verifiziert';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Mit der Divine-Kamera aufgenommen und auf dem Gerät signiert.';

  @override
  String get desktopProvenanceHowWeVerify => 'So prüfen wir';

  @override
  String get desktopMenuComment => 'Kommentieren';

  @override
  String get desktopCopyLink => 'Link kopieren';

  @override
  String get desktopShareTitle => 'Loop teilen';

  @override
  String get desktopShareSendTo => 'Senden an';

  @override
  String get desktopShareSaveToLibrary => 'In Bibliothek sichern';

  @override
  String get desktopShareEscToClose => 'Esc zum Schließen';

  @override
  String get desktopCreatorLatestLoops => 'Neueste Loops';

  @override
  String get desktopCreatorOpenProfile => 'Profil öffnen';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name folgt';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first und $second folgen';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first, $second und $count weitere folgen';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Bestätigtes Profil';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Sieh dir an, wie dieses Profil bestätigt ist';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Dieses Profil hat die Kontrolle über die folgenden Konten bestätigt.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation bestätigt die Kontrolle über verknüpfte Konten, nicht die rechtliche Identität.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '$platform-Profil für $identity öffnen';
  }

  @override
  String get profileLinkedAccountsHeading => 'Verknüpfte Konten';
}
