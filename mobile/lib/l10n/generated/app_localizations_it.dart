// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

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
  String get homeNewCreator => 'Nuovo creator';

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
    return 'Passare a $account per aprire questo messaggio?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Messaggi diretti';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Mostra una notifica senza il nome del mittente o il testo del messaggio.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Questo messaggio non è disponibile.';

  @override
  String get devOptionsClipRecovery => 'Recupero clip';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Trova registrazioni salvate con un altro account e file video a cui nessuna voce fa più riferimento.';

  @override
  String get devOptionsClipRecoveryScan => 'Analizza';

  @override
  String get devOptionsClipRecoveryFailure =>
      'Ripristino delle clip non riuscito';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clip',
      one: '$clips clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts bozze',
      one: '$drafts bozza',
    );
    return 'Visibili ora: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'Nascosti sotto altri account';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clip',
      one: '$clips clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts bozze',
      one: '$drafts bozza',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Sposta in questo account';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'File non referenziati: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Ricostruisci nella libreria';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nulla da recuperare';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip recuperate',
      one: '$count clip recuperata',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Rapporto di recupero copiato';

  @override
  String get devOptionsStorageFootprint => 'Spazio occupato';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Ogni cartella in cui l\'app scrive. Svuotare la cache ne libera solo una parte.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Misura';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Totale: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied =>
      'Report di archiviazione copiato';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Impossibile misurare lo spazio';

  @override
  String get feedTuningMoreLabel => 'Più contenuti così';

  @override
  String get feedTuningLessLabel => 'Meno contenuti così';

  @override
  String get feedTuningUndo => 'Annulla';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Apri il video di riferimento';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsSecureAccount => 'Metti al sicuro il tuo account';

  @override
  String get settingsSessionExpired => 'Sessione scaduta';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Accedi di nuovo per ripristinare l\'accesso completo';

  @override
  String get settingsAccountRestoreFailed =>
      'Ripristino dell’account non riuscito';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Non siamo riusciti a sbloccare quell’account su questo dispositivo. Accedere di nuovo significa uscire da quello che stai usando ora.';

  @override
  String get settingsCreatorAnalytics => 'Statistiche creator';

  @override
  String get settingsSupportCenter => 'Centro assistenza';

  @override
  String get settingsNotifications => 'Notifiche';

  @override
  String get settingsBlueskyPublishing => 'Pubblicazione su Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Gestisci il crosspost su Bluesky';

  @override
  String get settingsNostrSettings => 'Impostazioni Nostr';

  @override
  String get settingsIntegratedApps => 'App integrate';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'App di terze parti approvate che girano dentro Divine';

  @override
  String get settingsExperimentalFeatures => 'Funzionalità sperimentali';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Chicche che potrebbero fare le bizze—provale se sei curioso.';

  @override
  String get settingsLegal => 'Legale';

  @override
  String get settingsIntegrationPermissions => 'Permessi di integrazione';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Controlla e revoca le approvazioni di integrazione salvate';

  @override
  String settingsVersion(String version) {
    return 'Versione $version';
  }

  @override
  String get settingsVersionEmpty => 'Versione';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'La modalità sviluppatore è già attiva';

  @override
  String get settingsDeveloperModeEnabled => 'Modalità sviluppatore attivata!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Altri $count tap per attivare la modalità sviluppatore';
  }

  @override
  String get settingsShareDivine => 'Condividi Divine con i tuoi amici';

  @override
  String get settingsSwitchAccount => 'Cambia account';

  @override
  String get settingsAddAnotherAccount => 'Aggiungi un altro account';

  @override
  String get settingsAccountSwitchFailed =>
      'Impossibile cambiare account. Riprova.';

  @override
  String get settingsUnsavedDraftsTitle => 'Bozze non salvate';

  @override
  String get settingsUploadInProgressTitle => 'Caricamento in corso';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'video',
      one: 'video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'i tuoi video restano come bozze',
      one: 'il tuo video resta come bozza',
    );
    return 'Hai ancora $count $_temp0 in caricamento. Cambiare account interrompe il caricamento: $_temp1 in questo account.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bozze non salvate',
      one: 'bozza non salvata',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'le tue bozze verranno mantenute',
      one: 'la tua bozza verrà mantenuta',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pubblicarle o rivederle',
      one: 'pubblicarla o rivederla',
    );
    return 'Hai $count $_temp0. Cambiando account $_temp1, ma potresti voler $_temp2 prima.';
  }

  @override
  String get settingsCancel => 'Annulla';

  @override
  String get settingsSwitchAnyway => 'Cambia comunque';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'La sessione di quell\'account è scaduta. Accedere di nuovo significa uscire da quello che stai usando ora.';

  @override
  String get settingsAppVersionLabel => 'Versione dell\'app';

  @override
  String get settingsAppLanguage => 'Lingua dell\'app';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (predefinita del dispositivo)';
  }

  @override
  String get settingsAppLanguageTitle => 'Lingua dell\'app';

  @override
  String get settingsAppLanguageDescription =>
      'Scegli la lingua dell\'interfaccia dell\'app';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Usa la lingua del dispositivo';

  @override
  String get settingsGeneralTitle => 'Impostazioni generali';

  @override
  String get settingsContentSafetyTitle => 'Contenuti e sicurezza';

  @override
  String get settingsPrivacySubtitle => 'Scegli quali dati d\'uso condividi';

  @override
  String get privacySettingsAnalyticsSection => 'Statistiche';

  @override
  String get privacySettingsShareUsage => 'Condividi i dati d\'uso';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Ci aiuta a capire cosa si usa davvero. Se lo disattivi, i dati in coda su questo dispositivo vengono eliminati. I report degli arresti anomali vengono comunque inviati, così possiamo correggere i bug.';

  @override
  String get privacySettingsSaveFailed =>
      'Non siamo riusciti a salvare. I dati di utilizzo restano disattivati per ora.';

  @override
  String get privacySettingsMessagesSection => 'Messaggi';

  @override
  String get privacySettingsTypingIndicators => 'Indicatori di digitazione';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Vedi quando qualcuno ti sta scrivendo. Quando un aggiornamento permetterà a Divine di condividerlo, anche gli altri vedranno quando stai scrivendo tu.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Non siamo riusciti a salvare. Gli indicatori di digitazione restano come prima.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrazioni';

  @override
  String get generalSettingsSectionViewing => 'Visualizzazione';

  @override
  String get generalSettingsSectionCreating => 'Creazione';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Aspetto';

  @override
  String get appearanceSettingsSubtitle =>
      'Scegli come appare Divine su questo dispositivo';

  @override
  String get appearanceSettingsSystem => 'Predefinito di sistema';

  @override
  String get appearanceSettingsLight => 'Chiaro';

  @override
  String get appearanceSettingsDark => 'Scuro';

  @override
  String get appearanceSettingsTextSize => 'Dimensione del testo';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Segue la dimensione del testo impostata sul tuo dispositivo';

  @override
  String get appearanceSettingsTextSizeSmall => 'Piccola';

  @override
  String get appearanceSettingsTextSizeMedium => 'Media';

  @override
  String get appearanceSettingsTextSizeLarge => 'Grande';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Molto grande';

  @override
  String get generalSettingsClosedCaptions => 'Sottotitoli';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Mostra i sottotitoli quando i video li includono';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Solo video quadrati';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Mantieni i feed nel classico formato quadrato';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loop',
      many: 'loop',
      one: 'loop',
    );
    return '$compactCount $_temp0 di sempre';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount di sempre';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Mostra i loop totali';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Il numero di loop su tutti i video di chi li ha creati';

  @override
  String get generalSettingsShowVideoLoops => 'Mostra i loop del video';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Quante volte si è ripetuto il video che stai guardando';

  @override
  String get generalSettingsShowPublishedDate =>
      'Mostra la data di pubblicazione';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Quando è stato pubblicato il video che stai guardando';

  @override
  String get contentPreferencesTitle => 'Preferenze contenuti';

  @override
  String get contentPreferencesContentFilters => 'Filtri contenuti';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Gestisci i filtri per gli avvisi sui contenuti';

  @override
  String get contentPreferencesContentLanguage => 'Lingua dei contenuti';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (predefinita del dispositivo)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Etichetta i tuoi video con una lingua così chi guarda può filtrare i contenuti.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Usa la lingua del dispositivo (predefinita)';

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
      'Rendi disponibile il mio audio per il riutilizzo';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Quando attivo, altri possono usare l\'audio dei tuoi video';

  @override
  String get contentPreferencesMusicMode => 'Modalità musica';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Disattiva la pulizia del rumore che schiaccia gli strumenti. Meglio per la musica, più ruvido sulle voci.';

  @override
  String get contentPreferencesAccountLabels => 'Etichette account';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Auto-etichetta i tuoi contenuti';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Etichette contenuti dell\'account';

  @override
  String get contentPreferencesClearAll => 'Cancella tutto';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Seleziona tutto ciò che vale per il tuo account';

  @override
  String get contentPreferencesDoneNoLabels => 'Fatto (nessuna etichetta)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Fatto ($count selezionate)';
  }

  @override
  String get contentFiltersAdultContent => 'Contenuti per adulti';

  @override
  String get contentFiltersViolenceGore => 'VIOLENZA E SCENE CRUENTE';

  @override
  String get contentFiltersSubstances => 'Sostanze';

  @override
  String get contentFiltersOther => 'Altro';

  @override
  String get contentFiltersShow => 'Mostra';

  @override
  String get contentFiltersWarn => 'Avvisa';

  @override
  String get contentFiltersFilterOut => 'Filtra';

  @override
  String get contentFiltersShowDescription => 'Parte come sempre';

  @override
  String get contentFiltersWarnDescription => 'Prima ti chiede';

  @override
  String get contentFiltersFilterOutDescription => 'Non compare mai';

  @override
  String get contentFiltersAgeGateTitle => 'Conferma di avere almeno 18 anni';

  @override
  String get contentFiltersAgeGateBody =>
      'Così sblocchi i filtri con il lucchetto.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Apri $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Questo account non è disponibile';

  @override
  String get profileInvalidId => 'ID profilo non valido';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName su Divine';
  }

  @override
  String get profileShareFailed =>
      'Impossibile condividere il profilo. Riprova.';

  @override
  String get profileShowLessForYou =>
      'Mostra meno video di questo account in Per te';

  @override
  String get profileRestoreForYou => 'Ripristina questo account in Per te';

  @override
  String get profileCopyPublicKey => 'Copia chiave pubblica (npub)';

  @override
  String get profileGetEmbedCode => 'Ottieni codice embed';

  @override
  String get profilePublicKeyCopied => 'Chiave pubblica copiata negli appunti';

  @override
  String get profileEmbedCodeCopied => 'Codice embed copiato negli appunti';

  @override
  String get profileMoreTooltip => 'Altro';

  @override
  String get profileMoreSemanticLabel => 'Altre opzioni';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Chiudi avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Chiudi anteprima avatar';

  @override
  String get profileFollowingLabel => 'Segui già';

  @override
  String get profileFollowLabel => 'Segui';

  @override
  String get profileBlockedLabel => 'Bloccato';

  @override
  String get profileFollowersLabel => 'Follower';

  @override
  String get profileFollowingStatLabel => 'Seguiti';

  @override
  String get profileVideosLabel => 'Video';

  @override
  String get profileCollabsLabel => 'Collab';

  @override
  String get profileLikedLabel => 'Piaciuti';

  @override
  String get profileRepostsLabel => 'Repost';

  @override
  String get profileListsLabel => 'Liste';

  @override
  String get profileCommentsLabel => 'Commenti';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inviti a collaborare devono ancora essere inviati',
      one: '1 invito a collaborare deve ancora essere inviato',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Abbiamo messo l\'invito in coda. Riprova qui.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Per \"$title\". Riprova qui.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Riprova';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Nuovo tentativo';

  @override
  String get profileSaveFailedTitle =>
      'Le modifiche al tuo profilo non sono state inviate';

  @override
  String get profileSaveFailedDetail =>
      'Le abbiamo conservate. Riprova per inviarle ora.';

  @override
  String get profileSaveRetryAction => 'Riprova';

  @override
  String get profileSaveRetryingAction => 'Nuovo tentativo';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays non hanno risposto, quindi non possiamo controllare se il tuo profilo ha modifiche più recenti. Riprova o rimuovi quei relay.',
      many:
          '$relays non hanno risposto, quindi non possiamo controllare se il tuo profilo ha modifiche più recenti. Riprova o rimuovi quei relay.',
      one:
          '$relays non ha risposto, quindi non possiamo controllare se il tuo profilo ha modifiche più recenti. Riprova o rimuovi quel relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Il relay di Divine non ha risposto, quindi non possiamo controllare se il tuo profilo ha modifiche più recenti. Riprova tra poco.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Il nuovo invio degli inviti a collaborare non è disponibile al momento.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inviti a collaborare devono ancora essere inviati.',
      one: '1 invito a collaborare deve ancora essere inviato.',
      zero: 'Inviti a collaborare inviati.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaboratori non possono ricevere inviti.',
      one: '1 collaboratore non può ricevere inviti.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count utenti';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Bloccare $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Quando blocchi un utente:';

  @override
  String get profileBlockBulletHidePosts =>
      'I suoi post non appariranno nei tuoi feed.';

  @override
  String get profileBlockBulletCantView =>
      'Non potrà vedere il tuo profilo, seguirti o vedere i tuoi post.';

  @override
  String get profileBlockBulletNoNotify =>
      'Non verrà avvisato di questo cambiamento.';

  @override
  String get profileBlockBulletYouCanView =>
      'Tu potrai comunque vedere il suo profilo.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Blocca $displayName';
  }

  @override
  String get profileCancelButton => 'Annulla';

  @override
  String get profileLearnMore => 'Scopri di più';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Sbloccare $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'Quando sblocchi questo utente:';

  @override
  String get profileUnblockBulletShowPosts =>
      'I suoi post appariranno nei tuoi feed.';

  @override
  String get profileUnblockBulletCanView =>
      'Potrà vedere il tuo profilo, seguirti e vedere i tuoi post.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Non verrà avvisato di questo cambiamento.';

  @override
  String get profileLearnMoreAt => 'Scopri di più su ';

  @override
  String get profileUnblockButton => 'Sblocca';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Smetti di seguire $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Blocca $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Sblocca $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Segnala $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Assegna un badge';

  @override
  String get profileCardUnwatched => 'Video che non hai ancora visto';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Assegna un badge a $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Aggiungi $displayName a una lista';
  }

  @override
  String get profileNoCollabsTitle => 'Ancora nessuna collab';

  @override
  String get profileCollabsOwnEmpty =>
      'I video a cui collabori appariranno qui';

  @override
  String get profileCollabsOtherEmpty =>
      'I video a cui collabora appariranno qui';

  @override
  String get profileErrorLoadingCollabs =>
      'Errore nel caricamento dei video collab';

  @override
  String get profileNoSavedVideosTitle => 'Ancora niente di salvato';

  @override
  String get profileSavedOwnEmpty =>
      'Aggiungi i video ai segnalibri dal menu di condivisione e li troverai qui.';

  @override
  String get profileErrorLoadingSaved =>
      'Errore nel caricamento dei video salvati';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Impossibile sbloccare i tuoi segnalibri privati, quindi potrebbe mancarne qualcuno. Trascina verso il basso per riprovare.';

  @override
  String get profileNoCommentsOwnTitle => 'Ancora nessun commento';

  @override
  String get profileNoCommentsOtherTitle => 'Nessun commento';

  @override
  String get profileCommentsOwnEmpty =>
      'I tuoi commenti e le tue risposte appariranno qui';

  @override
  String get profileCommentsOtherEmpty =>
      'I suoi commenti e le sue risposte appariranno qui';

  @override
  String get profileErrorLoadingComments =>
      'Errore nel caricamento dei commenti';

  @override
  String get profileVideoRepliesSection => 'Video risposte';

  @override
  String get profileCommentsSection => 'Commenti';

  @override
  String get profileEditLabel => 'Modifica';

  @override
  String get profileLibraryLabel => 'Libreria';

  @override
  String get profileNoLikedVideosTitle => 'Ancora nessun video piaciuto';

  @override
  String get profileLikedOwnEmpty => 'I video che ti piacciono appariranno qui';

  @override
  String get profileLikedOtherEmpty =>
      'I video che gli piacciono appariranno qui';

  @override
  String get profileErrorLoadingLiked =>
      'Errore nel caricamento dei video piaciuti';

  @override
  String get profileNoRepostsTitle => 'Ancora nessun repost';

  @override
  String get profileRepostsOwnEmpty =>
      'I video che ripubblichi appariranno qui';

  @override
  String get profileRepostsOtherEmpty =>
      'I video che ripubblica appariranno qui';

  @override
  String get profileErrorLoadingReposts =>
      'Errore nel caricamento dei video ripubblicati';

  @override
  String get profileNoVideosTitle => 'Ancora nessun video';

  @override
  String get profileVideoSearchLabel => 'Cerca video';

  @override
  String get profileVideoSearchOwnTitle => 'Cerca nei tuoi video';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Cerca nei video di $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Trova qualsiasi video per titolo, descrizione o hashtag.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Condividi il tuo primo video per vederlo qui';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Questo utente non ha ancora condiviso video';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Miniatura video $number';
  }

  @override
  String get profileVideoPinnedValue => 'Fissato';

  @override
  String get profilePinSuccess => 'Fissato in cima al tuo profilo.';

  @override
  String get profileUnpinSuccess =>
      'Non più fissato. Tornato al suo posto abituale.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Puoi fissare fino a $count video. Rimuovine uno per fare spazio.',
      one: 'Puoi fissare $count video. Rimuovilo per fare spazio.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Impossibile raggiungere la rete. Controlla la connessione e riprova.';

  @override
  String get profilePinFailed =>
      'Non è stato possibile fissare il video. Riprova.';

  @override
  String get profileUnpinFailed =>
      'Non è stato possibile rimuovere il video dai fissati. Riprova.';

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
  String get profileShowMore => 'Mostra di più';

  @override
  String get profileShowLess => 'Mostra di meno';

  @override
  String get dmMessageDisplayLimitReached =>
      'Il resto di questo messaggio non viene mostrato.';

  @override
  String get profileCompleteYourProfile => 'Completa il tuo profilo';

  @override
  String get profileCompleteSubtitle =>
      'Aggiungi nome, bio e foto per iniziare';

  @override
  String get profilePleaseTryAgain => 'Riprova';

  @override
  String get profileSecureYourAccount => 'Metti al sicuro il tuo account';

  @override
  String get profileSecureSubtitle =>
      'Aggiungi email e password per recuperare il tuo account su qualsiasi dispositivo';

  @override
  String get profileRetryButton => 'Riprova';

  @override
  String get profileSessionExpired => 'Sessione scaduta';

  @override
  String get profileSignInToRestore =>
      'Accedi di nuovo per ripristinare l\'accesso completo';

  @override
  String get profileSignInButton => 'Accedi';

  @override
  String get profileMaybeLaterLabel => 'Forse più tardi';

  @override
  String get profileSecurePrimaryButton => 'Aggiungi email e password';

  @override
  String get profileCompletePrimaryButton => 'Aggiorna il tuo profilo';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Mi piace';

  @override
  String get profileMyLibraryLabel => 'La mia libreria';

  @override
  String get profileMessageLabel => 'Messaggio';

  @override
  String get profileShareLabel => 'Condividi profilo';

  @override
  String get profileDeletedAccountName => 'Account eliminato';

  @override
  String get inboxActionReportVanishedAccount => 'Segnala questo account';

  @override
  String get inboxActionBlockVanishedAccount => 'Blocca questo account';

  @override
  String get inboxActionUnblockVanishedAccount => 'Sblocca questo account';

  @override
  String get inboxBlockedVanishedAccount => 'Questo account è stato bloccato';

  @override
  String get inboxUnblockedVanishedAccount =>
      'Questo account è stato sbloccato';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Questo rimuove la conversazione dalla tua posta in arrivo. Se ti scrive di nuovo, inizia una nuova conversazione.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Questo account è stato eliminato';

  @override
  String get profileUserFallback => 'utente';

  @override
  String get profileLinkCopied => 'Link del profilo copiato';

  @override
  String get profileSetupEditProfileTitle => 'Modifica profilo';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Configura il tuo profilo prima di aggiungere un indirizzo NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Crea profilo';

  @override
  String get profileSetupBackLabel => 'Indietro';

  @override
  String get profileSetupAboutNostr => 'Info su Nostr';

  @override
  String get profileSetupProfilePublished => 'Profilo pubblicato con successo!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Salvare le modifiche?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Salva le modifiche prima di uscire, oppure scartale e vai avanti.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Salva le modifiche';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Scarta le modifiche';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Continua a modificare';

  @override
  String get profileSetupCreateNewProfile => 'Creare un nuovo profilo?';

  @override
  String get profileSetupNoExistingProfile =>
      'Non abbiamo trovato un profilo esistente sui tuoi relay. Pubblicando ne creerai uno nuovo. Continuare?';

  @override
  String get profileSetupPublishButton => 'Pubblica';

  @override
  String get profileSetupUsernameTaken =>
      'Il nome utente è appena stato preso. Scegline un altro.';

  @override
  String get profileSetupClaimFailed =>
      'Impossibile rivendicare il nome utente. Riprova.';

  @override
  String get profileSetupPublishFailed =>
      'Impossibile pubblicare il profilo. Riprova.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Impossibile raggiungere la rete. Controlla la connessione e riprova.';

  @override
  String get profileSetupDisplayNameLabel => 'Nome visualizzato';

  @override
  String get profileSetupDisplayNameRequired =>
      'Inserisci un nome visualizzato';

  @override
  String get profileSetupBioLabel => 'Bio (opzionale)';

  @override
  String get profileSetupWebsiteLabel => 'Sito web (facoltativo)';

  @override
  String get profileSetupPublicKeyLabel => 'Chiave pubblica (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nome utente (opzionale)';

  @override
  String get profileSetupUsernameHelper =>
      'Usa solo lettere (a-z), numeri e trattini: diventerà il tuo indirizzo web, tuonome.divine.video. Spazi e simboli vanno bene nel campo \"Nome visualizzato\".';

  @override
  String get profileSetupSaveButton => 'Salva';

  @override
  String get profileSetupSavingButton => 'Salvataggio...';

  @override
  String get profileSetupImageUrlTitle => 'Aggiungi URL immagine';

  @override
  String get profileSetupImageSelectionFailed =>
      'Selezione immagine fallita. Incolla qui sotto l\'URL di un\'immagine.';

  @override
  String get profileSetupImagesTypeGroup => 'immagini';

  @override
  String get cameraPickErrorPermissionDenied =>
      'L\'accesso alla fotocamera è disattivato. Attivalo nelle Impostazioni per scattare una foto.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'L\'accesso alla fotocamera non è consentito su questo dispositivo.';

  @override
  String get cameraPickErrorBusy =>
      'Il selettore è già aperto. Chiudilo e riprova.';

  @override
  String get cameraPickErrorGeneric =>
      'Impossibile aprire la fotocamera. Riprova.';

  @override
  String get profileSetupGotItButton => 'Capito';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Impossibile caricare l\'immagine. Riprova più tardi.';

  @override
  String get profileSetupUploadNetworkError =>
      'Errore di rete: controlla la connessione a internet e riprova.';

  @override
  String get profileSetupUploadAuthError =>
      'Errore di autenticazione: prova a uscire e a rientrare.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'File troppo grande: scegli un\'immagine più piccola (max 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Impossibile caricare l\'immagine. I nostri server sono temporaneamente non disponibili. Riprova tra un attimo.';

  @override
  String get profileSetupBannerClearButton => 'Rimuovi banner';

  @override
  String get profileSetupBannerChangeColor => 'Colore del banner';

  @override
  String get profileSetupChangeBannerTitle => 'Cambia banner';

  @override
  String get profileSetupBannerColorPickerTitle =>
      'Cambia il colore del banner';

  @override
  String get profileSetupBannerColorCustom => 'Personalizzato';

  @override
  String get profileSetupBannerColorNone => 'Nessun colore';

  @override
  String get profileSetupBannerColorLime => 'Lime';

  @override
  String get profileSetupBannerColorYellow => 'Giallo';

  @override
  String get profileSetupBannerColorViolet => 'Violetto';

  @override
  String get profileSetupBannerColorPink => 'Rosa';

  @override
  String get profileSetupBannerColorOrange => 'Arancione';

  @override
  String get profileSetupBannerColorPurple => 'Viola';

  @override
  String get profileSetupAvatarClearButton => 'Rimuovi la foto';

  @override
  String get profileSetupImageTakePhoto => 'Scatta una foto';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Carica dalla galleria';

  @override
  String get profileSetupImagePasteLink => 'Incolla un link immagine';

  @override
  String get profileSetupEditAvatarLabel => 'Modifica foto profilo';

  @override
  String get profileSetupEditBannerLabel => 'Modifica banner';

  @override
  String get profileSetupUsernameChecking => 'Controllo disponibilità...';

  @override
  String get profileSetupUsernameAvailable => 'Nome utente disponibile!';

  @override
  String get profileSetupUsernameTakenIndicator => 'Nome utente già preso';

  @override
  String get profileSetupUsernameReserved => 'Nome utente riservato';

  @override
  String get profileSetupContactSupport => 'Contatta l\'assistenza';

  @override
  String get profileSetupCheckAgain => 'Controlla di nuovo';

  @override
  String get profileSetupUsernameBurned =>
      'Questo nome utente non è più disponibile';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Sono ammessi solo lettere (a-z), numeri e trattini';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Il nome utente non può iniziare o terminare con un trattino';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Il nome utente deve avere da 3 a 63 caratteri';

  @override
  String get profileSetupUsernameNetworkError =>
      'Impossibile verificare la disponibilità. Riprova.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Formato nome utente non valido';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Verifica disponibilità fallita';

  @override
  String get profileSetupUsernameReservedTitle => 'Nome utente riservato';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Il nome $username è riservato. Dicci perché dovrebbe essere tuo.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'es. È il mio brand, nome d\'arte, ecc.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Hai già contattato l\'assistenza? Tocca \"Controlla di nuovo\" per vedere se è stato rilasciato per te.';

  @override
  String get profileSetupSupportRequestSent =>
      'Richiesta di assistenza inviata! Ti risponderemo presto.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Impossibile aprire l\'email. Invia a: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Invia richiesta';

  @override
  String get profileSetupUseOwnNip05 => 'Usa il tuo indirizzo NIP-05';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Un nome tipo tu@tuodominio.it che punta al tuo account Nostr. Non hai un dominio tuo? Salta pure: il tuo nome utente divine.video basta già.';

  @override
  String get profileSetupNip05AddressLabel => 'Indirizzo NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Formato NIP-05 non valido (es. nome@dominio.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Usa il campo nome utente qui sopra per divine.video';

  @override
  String get nostrSettingsNip05Address => 'Indirizzo NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Usa il tuo nome utente divine.video, oppure punta il tuo handle a un indirizzo NIP-05 su un dominio che controlli.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Salva NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 salvato';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Non è stato possibile salvare il NIP-05. Riprova.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Vuoi usare un NIP-05 tuo?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'Il NIP-05 collega un nome tipo tu@tuodominio.it alla tua identità Nostr. Devi controllare il dominio e ospitare un file di verifica nel percorso giusto. Se è sbagliato, le persone non ti trovano e il tuo handle verificato sparisce. Vai avanti solo se hai già configurato tutto.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Continua';

  @override
  String get profileSetupNip05ConfirmCancel => 'Annulla';

  @override
  String get profileSetupProfilePicturePreview => 'Anteprima foto profilo';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine è costruito su Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' un protocollo aperto resistente alla censura che permette alle persone di comunicare online senza dipendere da una singola azienda o piattaforma. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Quando ti iscrivi a Divine, ottieni una nuova identità Nostr.';

  @override
  String get nostrInfoOwnership =>
      'Nostr ti permette di possedere i tuoi contenuti, la tua identità e il tuo grafo sociale, che puoi usare in molte app. Il risultato è più scelta, meno lock-in e un internet sociale più sano e resiliente.';

  @override
  String get nostrInfoLingo => 'Il lessico di Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Il tuo indirizzo Nostr pubblico. È sicuro da condividere e permette ad altri di trovarti, seguirti o scriverti nelle app Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' La tua chiave privata e prova di proprietà. Ti dà il pieno controllo della tua identità Nostr, quindi ';

  @override
  String get nostrInfoNsecWarning => 'tienila sempre segreta!';

  @override
  String get nostrInfoUsernameLabel => 'Nome utente Nostr (indirizzo NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Un nome leggibile (tipo @name.divine.video) che è collegato al tuo npub. Rende la tua identità Nostr più facile da riconoscere e verificare, come un indirizzo email.';

  @override
  String get nostrInfoLearnMoreAt => 'Scopri di più su ';

  @override
  String get nostrInfoGotIt => 'Capito!';

  @override
  String get videoGridRefreshLabel => 'Ricerca di altri video in corso';

  @override
  String get videoGridOptionsTitle => 'Opzioni video';

  @override
  String get videoGridEditVideo => 'Modifica video';

  @override
  String get videoGridPinVideo => 'Fissa video';

  @override
  String get videoGridUnpinVideo => 'Non fissare più';

  @override
  String get videoGridDeleteVideo => 'Elimina video';

  @override
  String get videoGridDeletingContent => 'Eliminazione contenuto...';

  @override
  String get exploreTabFeatured => 'In evidenza';

  @override
  String get exploreTabClassics => 'Classici';

  @override
  String get exploreTabLatest => 'Recenti';

  @override
  String get exploreTabNew => 'Nuovi';

  @override
  String get exploreTabNewDiviners => 'Nuovi Diviners';

  @override
  String get exploreTabPopular => 'Popolari';

  @override
  String get exploreTabCategories => 'Categorie';

  @override
  String get exploreTabForYou => 'Per te';

  @override
  String get exploreTabLists => 'Liste';

  @override
  String get exploreTabIntegratedApps => 'App integrate';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsorizzato da $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsorizzato';
  }

  @override
  String get featuredTabEmpty =>
      'Qui non c\'è ancora niente. Torna a dare un\'occhiata presto.';

  @override
  String get featuredTabLoadFailed =>
      'Non è stato possibile caricare questa raccolta.';

  @override
  String get featuredTabRetry => 'Riprova';

  @override
  String get exploreNoVideosAvailable => 'Nessun video disponibile';

  @override
  String get exploreErrorLoadingLists =>
      'Errore nel caricamento delle liste. Riprova.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuovi video',
      one: '1 nuovo video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Riproduci video';

  @override
  String get videoPlayerMute => 'Disattiva audio video';

  @override
  String get videoPlayerUnmute => 'Riattiva audio video';

  @override
  String get videoPlayerTapHint =>
      'Tocca per riprodurre o mettere in pausa. Doppio tocco per mettere mi piace.';

  @override
  String get videoSettingsMenuOpen => 'Apri impostazioni di riproduzione';

  @override
  String get videoSettingsMenuClose => 'Chiudi impostazioni di riproduzione';

  @override
  String get videoSettingsCaptionsEnable => 'Attiva sottotitoli';

  @override
  String get videoSettingsCaptionsDisable => 'Disattiva sottotitoli';

  @override
  String get videoSettingsAutoAdvanceOn => 'Avanzamento automatico attivo';

  @override
  String get videoSettingsAutoAdvanceOff =>
      'Avanzamento automatico disattivato';

  @override
  String get videoSettingsCaptionsOn => 'Sottotitoli attivi';

  @override
  String get videoSettingsCaptionsOff => 'Sottotitoli disattivati';

  @override
  String get videoSettingsReactionsOn => 'Reazioni attive';

  @override
  String get videoSettingsReactionsOff => 'Reazioni disattivate';

  @override
  String get videoSettingsReactionsEnable => 'Mostra reazioni';

  @override
  String get videoSettingsReactionsDisable => 'Nascondi reazioni';

  @override
  String get feedReactionDismiss => 'Nascondi reazione';

  @override
  String get feedReactionOpenComment => 'Apri nei commenti';

  @override
  String get contentWarningLabel => 'Avviso sui contenuti';

  @override
  String get contentWarningNudity => 'Nudità';

  @override
  String get contentWarningSexualContent => 'Contenuto sessuale';

  @override
  String get contentWarningPornography => 'Pornografia';

  @override
  String get contentWarningGraphicMedia => 'Immagini esplicite';

  @override
  String get contentWarningViolence => 'Violenza';

  @override
  String get contentWarningSelfHarm => 'Autolesionismo';

  @override
  String get contentWarningDrugUse => 'Uso di droghe';

  @override
  String get contentWarningAlcohol => 'Alcol';

  @override
  String get contentWarningTobacco => 'Tabacco';

  @override
  String get contentWarningGambling => 'Gioco d\'azzardo';

  @override
  String get contentWarningProfanity => 'Volgarità';

  @override
  String get contentWarningFlashingLights => 'Luci lampeggianti';

  @override
  String get contentWarningAiGenerated => 'Generato da IA';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Contenuto sensibile';

  @override
  String get contentWarningDescNudity => 'Contiene nudità o nudità parziale';

  @override
  String get contentWarningDescSexual => 'Contiene contenuto sessuale';

  @override
  String get contentWarningDescPorn =>
      'Contiene contenuto pornografico esplicito';

  @override
  String get contentWarningDescGraphicMedia =>
      'Contiene immagini esplicite o disturbanti';

  @override
  String get contentWarningDescViolence => 'Contiene contenuto violento';

  @override
  String get contentWarningDescSelfHarm =>
      'Contiene riferimenti all\'autolesionismo';

  @override
  String get contentWarningDescDrugs => 'Contiene contenuto legato alle droghe';

  @override
  String get contentWarningDescAlcohol =>
      'Contiene contenuto legato all\'alcol';

  @override
  String get contentWarningDescTobacco =>
      'Contiene contenuto legato al tabacco';

  @override
  String get contentWarningDescGambling =>
      'Contiene contenuto legato al gioco d\'azzardo';

  @override
  String get contentWarningDescProfanity => 'Contiene linguaggio forte';

  @override
  String get contentWarningDescFlashingLights =>
      'Contiene luci lampeggianti (avviso per fotosensibilità)';

  @override
  String get contentWarningDescAiGenerated =>
      'Questo contenuto è stato generato da un\'IA';

  @override
  String get contentWarningDescSpoiler => 'Contiene spoiler';

  @override
  String get contentWarningDescContentWarning =>
      'Il creator lo ha segnalato come sensibile';

  @override
  String get contentWarningDescDefault =>
      'Il creator ha segnalato questo contenuto';

  @override
  String get contentWarningDetailsTitle => 'Avvisi sui contenuti';

  @override
  String get contentWarningDetailsSubtitle =>
      'Il creator ha applicato queste etichette:';

  @override
  String get contentWarningManageFilters => 'Gestisci filtri contenuti';

  @override
  String get contentWarningViewAnyway => 'Guarda comunque';

  @override
  String get contentWarningReportContentTooltip => 'Segnala contenuto';

  @override
  String get contentWarningBlockUserTooltip => 'Blocca utente';

  @override
  String get contentWarningBlockedTitle => 'Contenuto bloccato';

  @override
  String get contentWarningBlockedPolicy =>
      'Questo contenuto è stato bloccato per violazione delle policy.';

  @override
  String get contentWarningNoticeTitle => 'Avviso sul contenuto';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Contenuto potenzialmente dannoso';

  @override
  String get contentWarningView => 'Guarda';

  @override
  String get contentWarningReportAction => 'Segnala';

  @override
  String get contentWarningHideAllLikeThis =>
      'Nascondi tutti i contenuti come questo';

  @override
  String get contentWarningNoFilterYet =>
      'Ancora nessun filtro salvato per questo avviso.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Da ora in poi nasconderemo i post come questo.';

  @override
  String get communitySuggestTitle => 'Aiuta a classificare questo video';

  @override
  String get communitySuggestSubtitle =>
      'Manca un avviso sui contenuti? Il tuo suggerimento è pubblico, firmato e non si può ritirare.';

  @override
  String get communitySuggestSubmit => 'Suggerisci';

  @override
  String get communitySuggestSuccess =>
      'Grazie. Il tuo suggerimento è stato inviato.';

  @override
  String get communitySuggestFailure =>
      'Impossibile inviare il tuo suggerimento. Riprova.';

  @override
  String get communitySuggestAlready => 'L\'hai già suggerito';

  @override
  String get videoErrorNotFound => 'Video non trovato';

  @override
  String get videoErrorPlayback => 'Errore di riproduzione video';

  @override
  String get videoErrorAgeRestricted => 'Contenuto con limite d\'età';

  @override
  String get videoErrorUnavailable => 'Video non disponibile';

  @override
  String get videoErrorUnavailableBody =>
      'Questo video non è disponibile al momento.';

  @override
  String get videoErrorRetry => 'Riprova';

  @override
  String get videoErrorContentRestricted => 'Contenuto con restrizioni';

  @override
  String get videoErrorContentRestrictedBody =>
      'Questo video è stato rimosso perché violava le nostre regole sui contenuti.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifica la tua età per vedere questo video.';

  @override
  String get videoErrorSkip => 'Salta';

  @override
  String get videoErrorVerifyAgeButton => 'Verifica età';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Non è stato possibile verificare la tua età. Riprova.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Non siamo riusciti ad avviare questo video. Riprova.';

  @override
  String get videoErrorAdultContentLocked =>
      'Questo video è disponibile solo per adulti.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Verifica scaduta. Controlla la connessione o riprova tra poco.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'I contenuti per adulti sono disattivati';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Attivali nei tuoi filtri contenuti per guardare questo video.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Apri filtri contenuti';

  @override
  String get videoDetailLoadError => 'Impossibile caricare il video';

  @override
  String get videoDetailLoadErrorBody =>
      'Qualcosa è andato storto lungo la strada. Riprova.';

  @override
  String get videoDetailNotFoundBody =>
      'Forse è stato eliminato, non è raggiungibile o è nascosto dalle tue impostazioni.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'I tuoi dati locali si sono rovinati';

  @override
  String get databaseCorruptionBody =>
      'Chiudi Divine e riaprila: sistemiamo tutto in automatico. Salviamo quello che possiamo delle tue bozze e clip, il resto si ricarica.';

  @override
  String get databaseCorruptionCloseButton => 'Chiudi Divine';

  @override
  String get videoDetailContextTitle => 'Video condiviso';

  @override
  String get videoDetailCloseSemanticLabel => 'Chiudi lettore video';

  @override
  String get videoFollowButtonFollow => 'Segui';

  @override
  String get audioAttributionOriginalSound => 'Audio originale';

  @override
  String get audioAttributionUnavailableSound => 'Audio non disponibile';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'con @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'con @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaboratori',
      one: '1 collaboratore',
    );
    return '$_temp0. Tocca per vedere il profilo.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'In attesa';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Collaboratore in attesa';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending in attesa)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Tocca per vedere il profilo.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Tocca per vedere i video con questo hashtag.';
  }

  @override
  String get listAttributionFallback => 'Lista';

  @override
  String get shareVideoLabel => 'Condividi video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Impossibile inviare a $recipientName';
  }

  @override
  String get shareFailedToSend => 'Impossibile inviare il video';

  @override
  String get shareAddedToBookmarks => 'Aggiunto ai segnalibri';

  @override
  String get shareRemovedFromBookmarks => 'Rimosso dai segnalibri';

  @override
  String get shareFailedToAddBookmark => 'Impossibile aggiungere ai segnalibri';

  @override
  String get shareFailedToRemoveBookmark =>
      'Impossibile rimuovere dai segnalibri';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Impossibile sbloccare i tuoi segnalibri privati, quindi non è cambiato nulla. Riprova tra un attimo.';

  @override
  String get shareActionFailed => 'Azione fallita';

  @override
  String get shareWithTitle => 'Condividi con';

  @override
  String get shareFindPeople => 'Trova persone';

  @override
  String get shareFindPeopleMultiline => 'Trova\npersone';

  @override
  String get shareDeliveryFailed => 'Invio non ancora riuscito';

  @override
  String shareDeliveryHeld(String name) {
    return 'Verrà inviato quando $name sarà raggiungibile';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Inviato';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name selezionato';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Invia a $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Tocca per inviare. Tieni premuto per aggiungere un messaggio.';

  @override
  String get shareMessageHint => 'Aggiungi un messaggio opzionale...';

  @override
  String get videoActionUnlike => 'Togli il mi piace al video';

  @override
  String get videoActionLike => 'Metti mi piace al video';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Mi piace';

  @override
  String get videoActionRepostLabel => 'Repost';

  @override
  String get videoActionShareLabel => 'Condividi';

  @override
  String get videoActionReportLabel => 'Segnala';

  @override
  String get videoActionReport => 'Segnala video';

  @override
  String get videoActionSave => 'Salva video';

  @override
  String get videoActionEdit => 'Modifica video';

  @override
  String get videoActionAboutLabel => 'Info';

  @override
  String get videoActionEnableAutoAdvance => 'Attiva avanzamento automatico';

  @override
  String get videoActionDisableAutoAdvance =>
      'Disattiva avanzamento automatico';

  @override
  String get videoActionRemoveRepost => 'Rimuovi repost';

  @override
  String get videoActionRepost => 'Ripubblica video';

  @override
  String get videoActionViewComments => 'Vedi commenti';

  @override
  String get videoActionMoreOptions => 'Altre opzioni';

  @override
  String get videoEngagementLikersTitle => 'Piaciuto a';

  @override
  String get videoEngagementRepostersTitle => 'Repostato da';

  @override
  String get videoEngagementLikersEmpty => 'Ancora nessun mi piace';

  @override
  String get videoEngagementRepostersEmpty => 'Ancora nessun repost';

  @override
  String get videoEngagementLoadFailed => 'Impossibile caricare l\'elenco';

  @override
  String get videoEngagementListIncomplete => 'Impossibile caricare tutti';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Apri dettagli video';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Apri dettagli video';

  @override
  String get videoOverlayCommentBarHint => 'Aggiungi un commento...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Aggiungi un commento';

  @override
  String get videoOverlayCommentBarSendLabel => 'Invia commento';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Commento pubblicato';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Impossibile pubblicare il commento';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loop',
      one: 'loop',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Non Divine';

  @override
  String get metadataBadgeHumanMade => 'Fatto da umani';

  @override
  String get metadataSoundsLabel => 'Suoni';

  @override
  String get metadataLinksLabel => 'Link';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Sticker link, apre $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Sticker playlist, apre $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Sticker sfida, apre $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Sticker menzione, apre il profilo';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Sticker hashtag, apre #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Sticker audio, apre l\'audio';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Sticker luogo, apre $place in una mappa';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Sticker conto alla rovescia, imposta un promemoria';

  @override
  String get videoStickerReplySemanticLabel =>
      'Sticker risposta, apre ciò a cui risponde questo video';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Sticker crew, mostra chi c\'è in questo video';

  @override
  String get videoStickerCrewSheetTitle => 'In questo video';

  @override
  String get videoStickerCrewSheetEmpty => 'Nessuno da mostrare qui.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      many: '$count giorni',
      one: '$count giorno',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Promemoria impostato. Ti avvisiamo quando è il momento.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Promemoria rimosso.';

  @override
  String get videoStickerCountdownOver =>
      'Questo conto alla rovescia è finito.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Attiva le notifiche di Divine per ricevere il promemoria.';

  @override
  String get videoStickerCountdownReminderBody =>
      'È il momento! Il conto alla rovescia che hai salvato è appena finito.';

  @override
  String get videoStickerRsvpButton => 'Ci sono';

  @override
  String get videoStickerRsvpGoingButton => 'Ci sei';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ci saranno',
      many: '$count ci saranno',
      one: '$count ci sarà',
      zero: 'Ancora nessuno',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count ci saranno';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Ci sono: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Accedi per dire che ci sei.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Partecipare agli eventi non è disponibile per il tuo account.';

  @override
  String get videoStickerRsvpFailed => 'Non è arrivato. Riprova.';

  @override
  String get videoStickerRsvpJoined =>
      'Ci sei! Te lo ricordiamo quando inizia.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Sta iniziando. Avevi detto di esserci.';

  @override
  String get videoStickerQuizRightAnswer => 'Risposta giusta';

  @override
  String get videoStickerQuizWrongAnswer => 'Risposta sbagliata';

  @override
  String get videoStickerPollSignInToVote => 'Accedi per votare.';

  @override
  String get videoStickerPollNotReady =>
      'Connessione in corso. Riprova tra un attimo.';

  @override
  String get videoStickerPollVoteFailed =>
      'Il tuo voto non è arrivato. Riprova.';

  @override
  String get videoStickerPollVotesArePublic =>
      'I voti sono pubblici. Chiunque può vedere cosa hai scelto.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voti',
      many: '$count di voti',
      one: '1 voto',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Tocca per rispondere';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Rispondi: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Tocca a te';

  @override
  String get videoStickerAddYoursWatchSeries => 'Guarda la serie';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Guarda la serie: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep. $episode di $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Serie $seriesName, episodio $episode di $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ep. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Episodio $episode';
  }

  @override
  String get seriesStripLabel => 'Episodi';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episodio $episode, visto';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episodio $episode, in riproduzione';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episodio $episode, non ancora visto';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episodio $episode, nuovo';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episodio $episode, non disponibile';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episodi',
      many: '$formatted episodi',
      one: '$formatted episodio',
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
  String get seriesSheetSeriesPage => 'Pagina della serie';

  @override
  String get seriesSheetPlaying => 'In riproduzione';

  @override
  String get seriesSheetNew => 'Nuovo';

  @override
  String get seriesStripShowAllEpisodes => 'Mostra tutti gli episodi';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Parti dall’episodio $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Inizia dall’ep. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Ricevi una notifica quando esce l’episodio $episode';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Ti avviseremo quando usciranno nuovi episodi.';

  @override
  String get seriesShelfTitle => 'Serie';

  @override
  String get seriesShelfSeeAll => 'Vedi tutte';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Fino all’ep. $episode di $total';
  }

  @override
  String get seriesShelfEmpty => 'Ancora nessuna serie';

  @override
  String get exploreTabSeries => 'Serie';

  @override
  String get seriesDiscoveryEmptyTitle => 'Ancora nessuna serie';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Quando i creator inizieranno a pubblicare episodi, le loro serie compariranno qui.';

  @override
  String get seriesDiscoveryErrorTitle => 'Impossibile caricare le serie';

  @override
  String get seriesDiscoveryErrorBody => 'Controlla la connessione e riprova.';

  @override
  String get seriesDiscoveryRetry => 'Riprova';

  @override
  String get seriesDiscoveryLoadingLabel => 'Caricamento serie';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episodio $episode, il prossimo';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Non è stato possibile creare la tua serie. Controlla la connessione e riprova.';

  @override
  String get videoSeriesPartTooShort =>
      'Prima di pubblicare, assicurati che ogni episodio duri almeno mezzo secondo.';

  @override
  String get videoSeriesScheduled =>
      'Una serie 60s esce subito, quindi non può avere un orario di pubblicazione. Imposta l\'orario su «Ora».';

  @override
  String get videoMetadataSeriesLabel => 'Serie';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Scegli una serie';

  @override
  String get videoMetadataSeriesNone => 'Nessuno';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · pubblicato come Ep. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Serie senza titolo';

  @override
  String get videoSeriesPickerTitle => 'Aggiungi a una serie';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodi',
      many: '$count di episodi',
      one: '$count episodio',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'questo video diventa l’Ep. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'sarebbe l’Ep. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Nessuna serie';

  @override
  String get seriesAddEpisodesAction => 'Aggiungi episodi';

  @override
  String get seriesAddEpisodesHint =>
      'Tocca i video nell’ordine in cui vuoi che vengano riprodotti.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aggiungi $count episodi',
      many: 'Aggiungi $count di episodi',
      one: 'Aggiungi $count episodio',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodi aggiunti',
      many: '$count di episodi aggiunti',
      one: '$count episodio aggiunto',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Non è stato possibile aggiungere $count video. Riprova.',
      many: 'Non è stato possibile aggiungere $count di video. Riprova.',
      one: 'Non è stato possibile aggiungere $count video. Riprova.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Nessun altro video da aggiungere';

  @override
  String get seriesCreateNext => 'Avanti';

  @override
  String get seriesCreateSkip => 'Salta';

  @override
  String get seriesCreateEmptyTitle => 'Aggiungere gli episodi più tardi?';

  @override
  String get seriesCreateEmptyBody =>
      'Le serie vuote non compaiono in Esplora o sul tuo profilo pubblico. Chiunque abbia il link può aprirle.';

  @override
  String get seriesManageEpisodesTitle => 'Gestisci episodi';

  @override
  String get seriesManageEpisodesEmpty => 'Nessun episodio rimasto';

  @override
  String get seriesManageEpisodesSuccess => 'Episodi aggiornati';

  @override
  String get seriesManageEpisodesFailure =>
      'Impossibile salvare le modifiche. Riprova.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Pubblicato il $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Rimuovi l’episodio $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Rimuovere l’episodio $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Uscirà dalla serie quando salvi. Il video non verrà eliminato.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Rimuovi';

  @override
  String get seriesMoveEpisodesTitle => 'Spostare in questa serie?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count video sono episodi di un’altra serie. Verranno tolti da quella.',
      many:
          '$count di video sono episodi di un’altra serie. Verranno tolti da quella.',
      one:
          '$count video è un episodio di un’altra serie. Verrà tolto da quella.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Sposta';

  @override
  String get videoSeriesNewSeries => 'Nuova serie';

  @override
  String get videoSeriesNameLabel => 'Nome della serie';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Tag degli episodi';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'I nuovi episodi partono con questi tag. Puoi sempre cambiarli in ogni post.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partecipazioni',
      many: '$count di partecipazioni',
      one: '$count partecipazione',
      zero: 'Inizia tu',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count partecipazioni';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Vedi chi ha partecipato';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Tocca a te: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count risposte',
      many: '$count di risposte',
      one: '$count risposta',
      zero: 'Ancora nessuna risposta',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count risposte';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Guarda $count video risposte',
      many: 'Guarda $count di video risposte',
      one: 'Guarda $count video risposta',
      zero: 'Video risposte, ancora nessuna',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Guarda $count video risposte';
  }

  @override
  String get videoStickerQuestionSignIn => 'Accedi per rispondere.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Rispondere alle domande non è disponibile per il tuo account.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Rispondi';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'La tua risposta';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Solo $name vede la tua risposta. Potrebbe condividerla in un video, senza il tuo nome.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Invia';

  @override
  String get videoStickerQuestionAnswerSent => 'Risposta inviata.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Questa risposta è troppo lunga da inviare.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'La tua risposta non è arrivata. Riprova.';

  @override
  String get videoStickerAddYoursSignIn => 'Accedi per partecipare.';

  @override
  String get videoStickerRepliesManageTitle => 'Video risposte';

  @override
  String get videoStickerRepliesEmpty => 'Ancora nessuna video risposta.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Impossibile caricare le risposte.';

  @override
  String get videoStickerRepliesRetry => 'Riprova';

  @override
  String get videoStickerRepliesPin => 'Fissa';

  @override
  String get videoStickerRepliesUnpin => 'Non fissare più';

  @override
  String get videoStickerRepliesHide => 'Nascondi';

  @override
  String get videoStickerRepliesShow => 'Mostra';

  @override
  String get videoStickerRepliesPinned => 'Fissata';

  @override
  String get videoStickerRepliesHidden => 'Nascosta';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Salvataggio non riuscito. Riprova.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Guarda la risposta di $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Questo link si apre fuori da Divine. Controlla l\'indirizzo prima di andare.';

  @override
  String get metadataOriginalSound => 'Audio originale';

  @override
  String get metadataVerificationLabel => 'Verifica';

  @override
  String get metadataDeviceAttestation => 'Attestazione del dispositivo';

  @override
  String get metadataPgpSignature => 'Firma PGP';

  @override
  String get metadataC2paCredentials => 'C2PA Content Credentials';

  @override
  String get metadataProofManifest => 'Manifesto di prova';

  @override
  String get metadataVerificationInfoTooltip =>
      'Cosa significano questi controlli?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle =>
      'Cosa significano questi controlli';

  @override
  String get metadataVerificationInfoIntro =>
      'La spunta indica che quella parte della prova ha superato il controllo.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Un\'attestazione valida del dispositivo può dimostrare che è stata la vera app Divine a elaborare questo file. Questo non mostra come sono state girate le immagini.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Una firma PGP valida aiuta a stabilire che il video finito non è cambiato da quando è stato firmato.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Un certificato di provenienza secondo lo standard del settore, che viaggia dentro il file: così può verificarlo anche un\'app diversa da Divine.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Il record ProofMode pubblicato con il video: l\'impronta del file e le prove che la accompagnano.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Se manca una spunta, non abbiamo potuto confermare quella parte. Non significa che il video sia falso.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Scopri di più su $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: controllo superato';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: controllo non confermato';
  }

  @override
  String get metadataCreatorLabel => 'Creator';

  @override
  String get metadataCollaboratorsLabel => 'Collaboratori';

  @override
  String get metadataInspiredByLabel => 'Ispirato da';

  @override
  String get metadataRepostedByLabel => 'Ripubblicato da';

  @override
  String get metadataInListsLabel => 'Nelle liste';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count altre',
      many: '+$count altre',
      one: '+$count altra',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Vedi tutte';

  @override
  String get videoListsTitle => 'Liste con questo video';

  @override
  String get videoListsEmpty => 'Nessuna lista pubblica trovata';

  @override
  String get videoListsIncomplete =>
      'Sono mostrate le liste aggiornate più di recente.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count altri';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loop';
  }

  @override
  String get metadataLikesLabel => 'Mi piace';

  @override
  String get metadataCommentsLabel => 'Commenti';

  @override
  String get metadataRepostsLabel => 'Repost';

  @override
  String get metadataVineStatsLabel => 'Su Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loop · $likes mi piace · $comments commenti · $reposts repost';
  }

  @override
  String get metadataDivineStatsLabel => 'Su Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views visualizzazioni · $likes mi piace · $comments commenti · $reposts repost';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes mi piace · $comments commenti · $reposts repost';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Pubblicato il $date';
  }

  @override
  String get devOptionsTitle => 'Opzioni sviluppatore';

  @override
  String get devOptionsDisableDeveloperMode =>
      'Disattiva modalità sviluppatore';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Nascondi le opzioni sviluppatore dalle impostazioni';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Modalità sviluppatore disattivata';

  @override
  String get devOptionsShorebirdTitle => 'Patch Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Patch attiva';

  @override
  String get devOptionsShorebirdNoPatch => 'Nessuna patch installata';

  @override
  String get devOptionsShorebirdUnavailable =>
      'Non disponibile in questa build';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Le patch funzionano solo in una build creata con shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Lettura dello stato della patch…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Canale di staging non ancora controllato.';

  @override
  String get devOptionsShorebirdCheck => 'Controlla il canale di staging';

  @override
  String get devOptionsShorebirdApply => 'Applica la patch di staging';

  @override
  String get devOptionsShorebirdUseStable => 'Torna agli aggiornamenti stabili';

  @override
  String get devOptionsShorebirdChecking => 'Controllo del canale di staging…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Una patch di staging è pronta per essere applicata.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Nessuna patch di staging per questa versione.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Scaricata. Riavvia l’app per caricarla.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'È pronto un rollback. Riavvia per tornare alla versione base.';

  @override
  String get devOptionsShorebirdApplying => 'Download e installazione…';

  @override
  String get devOptionsShorebirdApplied =>
      'Installata. Riavvia l’app per caricarla.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Non è stato installato nulla. Controlla il canale di staging e riprova.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Selezione del canale stabile…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Canale stabile selezionato. Riavvia l’app per cercare una patch stabile.';

  @override
  String get devOptionsShorebirdFailure =>
      'Non ha funzionato. Controlla i log per i dettagli.';

  @override
  String get devOptionsPageLoadTimes => 'Tempi di caricamento pagina';

  @override
  String get devOptionsNoPageLoads =>
      'Ancora nessun caricamento di pagina registrato.\nNaviga nell\'app per vedere i dati sui tempi.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Visibile: ${visibleMs}ms  |  Dati: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Schermate più lente';

  @override
  String get devOptionsVideoPlaybackFormat => 'Formato riproduzione video';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Cambiare ambiente?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Passare a $envName?\n\nQuesto cancellerà i dati video in cache e si riconnetterà al nuovo relay.';
  }

  @override
  String get devOptionsCancel => 'Annulla';

  @override
  String get devOptionsSwitch => 'Cambia';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Passato a $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Passato a $formatName — cache svuotata';
  }

  @override
  String get featureFlagTitle => 'Feature flag';

  @override
  String get featureFlagResetAllTooltip =>
      'Ripristina tutti i flag ai valori predefiniti';

  @override
  String get featureFlagError => 'Errore';

  @override
  String get relaySettingsTitle => 'Relay';

  @override
  String get relaySettingsInfoTitle =>
      'Divine è un sistema aperto - tu controlli le tue connessioni';

  @override
  String get relaySettingsInfoDescription =>
      'Questi relay distribuiscono i tuoi contenuti sulla rete Nostr decentralizzata. Puoi aggiungere o rimuovere relay come preferisci.';

  @override
  String get relaySettingsLearnMoreNostr => 'Scopri di più su Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Trova relay pubblici su nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'App non funzionante';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine richiede almeno un relay per caricare video, pubblicare contenuti e sincronizzare i dati.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Ripristina relay predefinito';

  @override
  String get relaySettingsAddCustomRelay => 'Aggiungi relay personalizzato';

  @override
  String get relaySettingsAddRelay => 'Aggiungi relay';

  @override
  String get relaySettingsRetry => 'Riprova';

  @override
  String get relaySettingsNoStats => 'Nessuna statistica ancora disponibile';

  @override
  String get relaySettingsConnection => 'Connessione';

  @override
  String get relaySettingsConnected => 'Connesso';

  @override
  String get relaySettingsDisconnected => 'Disconnesso';

  @override
  String get relaySettingsSessionDuration => 'Durata sessione';

  @override
  String get relaySettingsLastConnected => 'Ultima connessione';

  @override
  String get relaySettingsDisconnectedLabel => 'Disconnesso';

  @override
  String get relaySettingsReason => 'Motivo';

  @override
  String get relaySettingsActiveSubscriptions => 'Sottoscrizioni attive';

  @override
  String get relaySettingsTotalSubscriptions => 'Sottoscrizioni totali';

  @override
  String get relaySettingsEventsReceived => 'Eventi ricevuti';

  @override
  String get relaySettingsEventsSent => 'Eventi inviati';

  @override
  String get relaySettingsRequestsThisSession => 'Richieste in questa sessione';

  @override
  String get relaySettingsFailedRequests => 'Richieste fallite';

  @override
  String get relaySettingsLoadingRelayInfo => 'Caricamento info relay...';

  @override
  String get relaySettingsAboutRelay => 'Info sul relay';

  @override
  String get relaySettingsSupportedNips => 'NIP supportati';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Visita il sito';

  @override
  String get relaySettingsRemoveRelayTitle => 'Rimuovere il relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Sei sicuro di voler rimuovere questo relay?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Rimuovere il relay di Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Rimuovere il relay di Divine peggiorerà l\'esperienza nell\'app. Video, pubblicazione e sincronizzazione potrebbero essere meno affidabili. Fallo solo se sei un utente Nostr esperto.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Rimuovi relay';

  @override
  String get relaySettingsCancel => 'Annulla';

  @override
  String get relaySettingsRemove => 'Rimuovi';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay rimosso: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay =>
      'Impossibile rimuovere il relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Forzatura riconnessione relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Connesso a $count relay!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Impossibile connettersi ai relay. Controlla la connessione di rete.';

  @override
  String get relaySettingsStillConnecting =>
      'Connessione ai relay ancora in corso. Aspetta un attimo.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Salvato su questo dispositivo. Lo sincronizzeremo con il tuo account quando la pubblicazione tornerà a funzionare.';

  @override
  String get relaySettingsAddRelayTitle => 'Aggiungi relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Inserisci l\'URL WebSocket del relay che vuoi aggiungere:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Sfoglia relay pubblici su nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Aggiungi';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay aggiunto: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Impossibile aggiungere il relay. Controlla l\'URL e riprova.';

  @override
  String get relaySettingsInvalidUrl =>
      'L\'URL del relay deve iniziare con wss:// o ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'L\'URL del relay deve usare wss:// (ws:// è ammesso solo per localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay predefinito ripristinato: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Impossibile ripristinare il relay predefinito. Controlla la connessione di rete.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'Impossibile aprire il browser';

  @override
  String get relaySettingsFailedToOpenLink => 'Impossibile aprire il link';

  @override
  String get relaySettingsExternalRelay => 'Relay esterno';

  @override
  String get relaySettingsNotConnected => 'Non connesso';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Disconnesso $duration fa';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count sub';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count eventi';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration fa';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine usa il protocollo Nostr per la pubblicazione decentralizzata. I tuoi contenuti vivono sui relay che scegli e le tue chiavi sono la tua identità.';

  @override
  String get nostrSettingsSectionNetwork => 'Rete';

  @override
  String get nostrSettingsSectionAccount => 'Account';

  @override
  String get nostrSettingsSectionDangerZone => 'Zona pericolosa';

  @override
  String get nostrSettingsRelays => 'Relay';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Gestisci le connessioni ai relay Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnostica relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Controlla la connettività dei relay e i problemi di rete';

  @override
  String get nostrSettingsMediaServers => 'Server multimediali';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configura i server di upload Blossom';

  @override
  String get settingsDeveloperOptions => 'Opzioni sviluppatore';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Selettore ambiente e impostazioni di debug';

  @override
  String get nostrSettingsKeyManagement => 'Gestione chiavi';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Esporta, fai il backup e ripristina le tue chiavi Nostr';

  @override
  String get nostrSettingsClientAttribution => 'Attribuzione del client';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Includi un tag client Divine negli eventi che pubblichi, così le altre app Nostr possono attribuirli correttamente. Senza, le segnalazioni che invii pesano meno quando i nostri moderatori le esaminano. Le liste che salvi senza tag non compaiono in Esplora.';

  @override
  String get nostrSettingsMoveAccount => 'Sposta il tuo account';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Scarica il tuo archivio e sposta post e video su un altro relay o server multimediale.';

  @override
  String get nostrSettingsRemoveKeys => 'Rimuovi le chiavi dal dispositivo';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Elimina la tua chiave privata solo da questo dispositivo. I tuoi contenuti restano sui relay, ma ti servirà il backup della nsec per accedere di nuovo al tuo account.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Impossibile rimuovere questo account da questo dispositivo. Riprova.';

  @override
  String get nostrSettingsDeleteAccount => 'Elimina account e dati';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Invia richieste di eliminazione per i tuoi contenuti e ti disconnette su questo dispositivo. Relay, client, indici di ricerca e altri dispositivi con l\'accesso effettuato potrebbero conservare copie.';

  @override
  String get relayDiagnosticTitle => 'Diagnostica relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Aggiorna diagnostica';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Ultimo aggiornamento: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Stato relay';

  @override
  String get relayDiagnosticInitialized => 'Inizializzato';

  @override
  String get relayDiagnosticReady => 'Pronto';

  @override
  String get relayDiagnosticNotInitialized => 'Non inizializzato';

  @override
  String get relayDiagnosticDatabaseEvents => 'Eventi del database';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Sottoscrizioni attive';

  @override
  String get relayDiagnosticExternalRelays => 'Relay esterni';

  @override
  String get relayDiagnosticConfigured => 'Configurato';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Connesso';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Eventi video';

  @override
  String get relayDiagnosticHomeFeed => 'Feed home';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video';
  }

  @override
  String get relayDiagnosticDiscovery => 'Scoperta';

  @override
  String get relayDiagnosticLoading => 'Caricamento';

  @override
  String get relayDiagnosticYes => 'Sì';

  @override
  String get relayDiagnosticNo => 'No';

  @override
  String get relayDiagnosticTestDirectQuery => 'Test query diretta';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Connettività di rete';

  @override
  String get relayDiagnosticRunNetworkTest => 'Esegui test di rete';

  @override
  String get relayDiagnosticBlossomServer => 'Server Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Testa tutti gli endpoint';

  @override
  String get relayDiagnosticStatus => 'Stato';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Errore';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'URL base';

  @override
  String get relayDiagnosticSummary => 'Riepilogo';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (media ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Ritesta tutto';

  @override
  String get relayDiagnosticRetrying => 'Nuovo tentativo...';

  @override
  String get relayDiagnosticRetryConnection => 'Riprova connessione';

  @override
  String get relayDiagnosticTroubleshooting => 'Risoluzione problemi';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Stato verde = connesso e funzionante\n• Stato rosso = connessione fallita\n• Se il test di rete fallisce, controlla la connessione internet\n• Se i relay sono configurati ma non connessi, tocca \"Riprova connessione\"\n• Fai uno screenshot di questa schermata per il debug';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Tutti gli endpoint REST sono in salute!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Alcuni endpoint REST hanno fallito - vedi i dettagli sopra';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Trovati $count eventi video nel database';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Query fallita. Riprova.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Connesso a $count relay!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Impossibile connettersi ad alcun relay';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Nuovo tentativo di connessione fallito. Riprova.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Connesso e autenticato';

  @override
  String get relayDiagnosticConnectedOnly => 'Connesso';

  @override
  String get relayDiagnosticNotConnected => 'Non connesso';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Nessun relay configurato';

  @override
  String get relayDiagnosticFailed => 'Fallito';

  @override
  String get notificationSettingsTitle => 'Notifiche';

  @override
  String get notificationSettingsResetTooltip => 'Ripristina predefiniti';

  @override
  String get notificationSettingsDelivery => 'Consegna';

  @override
  String get notificationSettingsDeliveryInstant => 'Istantanea';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Ogni notifica, nel momento in cui succede';

  @override
  String get notificationSettingsDeliverySummarized => 'Riassunta';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Meno avvisi: raggruppiamo mi piace e repost e restiamo in silenzio di notte';

  @override
  String get notificationSettingsTypes => 'Tipi di notifica';

  @override
  String get notificationSettingsLikes => 'Mi piace';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Quando qualcuno mette mi piace ai tuoi video';

  @override
  String get notificationSettingsComments => 'Commenti';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Quando qualcuno commenta i tuoi video';

  @override
  String get notificationSettingsFollows => 'Follow';

  @override
  String get notificationSettingsFollowsSubtitle => 'Quando qualcuno ti segue';

  @override
  String get notificationSettingsMentions => 'Menzioni';

  @override
  String get notificationSettingsMentionsSubtitle => 'Quando vieni menzionato';

  @override
  String get notificationSettingsReposts => 'Repost';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Quando qualcuno ripubblica i tuoi video';

  @override
  String get notificationSettingsNewPosts => 'Nuovi vine';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Quando qualcuno che segui pubblica';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Mostra l\'attività del nuovo post nella schermata di blocco';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Visualizzazioni, like e commenti della prima ora del tuo post';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Le Attività in tempo reale sono disattivate per Divine nelle Impostazioni di iPhone';

  @override
  String get notificationSettingsActions => 'Azioni';

  @override
  String get notificationSettingsMarkAllAsRead => 'Segna tutto come letto';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Segna tutte le notifiche come lette';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Tutte le notifiche segnate come lette';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Impossibile segnare tutte come lette';

  @override
  String get notificationSettingsResetToDefaults =>
      'Impostazioni ripristinate ai valori predefiniti';

  @override
  String get notificationSettingsAbout => 'Info sulle notifiche';

  @override
  String get notificationSettingsAboutDescription =>
      'Le notifiche sono alimentate dal protocollo Nostr. Gli aggiornamenti in tempo reale dipendono dalla tua connessione ai relay Nostr. Alcune notifiche potrebbero subire ritardi.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Mostra solo video ospitati su Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Nascondi i video serviti da altri host multimediali';

  @override
  String get safetySettingsModeration => 'Moderazione';

  @override
  String get safetySettingsBlockedUsers => 'Utenti bloccati';

  @override
  String get safetySettingsAgeVerification => 'Verifica età';

  @override
  String get safetySettingsAgeConfirmation => 'Confermo di avere 18 anni o più';

  @override
  String get safetySettingsAgeRequired =>
      'Richiesto per vedere contenuti per adulti';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Sblocca i filtri per alcol, tabacco, droghe, linguaggio volgare e gioco d’azzardo. Le impostazioni dei contenuti NSFW sono gestite su divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Bloccato per il tuo account';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Il tuo account non è ancora confermato, quindi questa impostazione è in sospeso.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Riprova';

  @override
  String get safetySettingsAgeCheckInProgress => 'Controllo...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Impossibile controllare il tuo account adesso. Riprova tra poco.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Servizio di moderazione ufficiale (attivo di default)';

  @override
  String get safetySettingsPeopleIFollow => 'Persone che seguo';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Iscriviti alle etichette delle persone che segui';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler =>
      'Aggiungi labeler personalizzato';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Inserisci npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Aggiungi labeler personalizzato';

  @override
  String get safetySettingsRemoveLabeler => 'Rimuovi labeler';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Inserisci indirizzo npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Nessun utente bloccato';

  @override
  String get safetySettingsUnblock => 'Sblocca';

  @override
  String get safetySettingsUserUnblocked => 'Utente sbloccato';

  @override
  String get safetySettingsCancel => 'Annulla';

  @override
  String get safetySettingsAdd => 'Aggiungi';

  @override
  String get analyticsTitle => 'Statistiche creator';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostica';

  @override
  String get analyticsDiagnosticsSemanticLabel =>
      'Attiva/disattiva diagnostica';

  @override
  String get analyticsRetry => 'Riprova';

  @override
  String get analyticsUnableToLoad => 'Impossibile caricare le statistiche.';

  @override
  String get analyticsServerUnavailable =>
      'Le statistiche creator hanno un problema con il server. Riprova tra un momento.';

  @override
  String get analyticsConnectionIssue =>
      'Le statistiche creator non riescono a connettersi. Controlla la connessione e riprova.';

  @override
  String get analyticsSignInRequired =>
      'Accedi per vedere le statistiche creator.';

  @override
  String get analyticsViewDataUnavailable =>
      'Le visualizzazioni al momento non sono disponibili dal relay per questi post. Mi piace/commenti/repost sono comunque accurati.';

  @override
  String get analyticsViewDataTitle => 'Dati visualizzazioni';

  @override
  String get analyticsOlderVideosMissing =>
      'Qui sono conteggiati solo i tuoi video più recenti. Quelli più vecchi non sono stati caricati.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Aggiornato $time • I punteggi usano mi piace, commenti, repost e visualizzazioni/loop da Funnelcake quando disponibili.';
  }

  @override
  String get analyticsVideos => 'Video';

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
  String get analyticsViews => 'Visualizzazioni';

  @override
  String get analyticsUniqueViewers => 'Spettatori unici';

  @override
  String get analyticsInteractions => 'Interazioni';

  @override
  String get analyticsEngagement => 'Coinvolgimento';

  @override
  String get analyticsFollowers => 'Follower';

  @override
  String get analyticsAvgPerPost => 'Media/post';

  @override
  String get analyticsInteractionMix => 'Mix interazioni';

  @override
  String get analyticsLikes => 'Mi piace';

  @override
  String get analyticsComments => 'Commenti';

  @override
  String get analyticsReposts => 'Repost';

  @override
  String get analyticsPerformanceHighlights => 'Highlight performance';

  @override
  String get analyticsMostViewed => 'Più visto';

  @override
  String get analyticsMostDiscussed => 'Più commentato';

  @override
  String get analyticsMostReposted => 'Più ripubblicato';

  @override
  String get analyticsNoVideosYet => 'Ancora nessun video';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Dati visualizzazioni non disponibili';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count visualizzazioni';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count commenti';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count repost';
  }

  @override
  String get analyticsTopContent => 'Contenuti top';

  @override
  String get analyticsPublishPrompt =>
      'Pubblica qualche video per vedere le classifiche.';

  @override
  String get analyticsYourSounds => 'I tuoi suoni';

  @override
  String get analyticsYourSoundsExplainer =>
      'Video che usano ciascuno dei tuoi suoni, da sempre. I più usati per primi.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Ancora nessun suono. Caricane uno o rendi il tuo audio riutilizzabile, poi guarda fin dove arriva.';

  @override
  String get analyticsEngagementRateExplainer =>
      'La % a destra = tasso di coinvolgimento (interazioni divise per visualizzazioni).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Il tasso di coinvolgimento richiede dati sulle visualizzazioni; i valori sono N/D finché non sono disponibili.';

  @override
  String get analyticsEngagementLabel => 'Coinvolgimento';

  @override
  String get analyticsViewsUnavailable => 'visualizzazioni non disponibili';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interazioni';
  }

  @override
  String get analyticsPostAnalytics => 'Statistiche post';

  @override
  String get analyticsOpenPost => 'Apri post';

  @override
  String get analyticsStatsOnTheirWay => 'Le statistiche stanno arrivando';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Ancora nessuna visualizzazione · online da $minutes min',
      many: 'Ancora nessuna visualizzazione · online da $minutes min',
      one: 'Ancora nessuna visualizzazione · online da $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Non troviamo le statistiche di questo post';

  @override
  String get analyticsViewPost => 'Vedi post';

  @override
  String get analyticsStopLiveActivity =>
      'Interrompi l\'attività nella schermata di blocco';

  @override
  String get analyticsRecentDailyInteractions =>
      'Interazioni giornaliere recenti';

  @override
  String get analyticsNoActivityYet =>
      'Ancora nessuna attività in questo intervallo.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interazioni = mi piace + commenti + repost per data di post.';

  @override
  String get analyticsDailyBarExplainer =>
      'La lunghezza della barra è relativa al tuo giorno migliore in questo periodo.';

  @override
  String get analyticsAudienceSnapshot => 'Istantanea audience';

  @override
  String analyticsFollowersCount(String count) {
    return 'Follower: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Seguiti: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'I dettagli su sorgente/area geografica/tempo dell\'audience arriveranno quando Funnelcake aggiungerà gli endpoint di analytics dell\'audience.';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'Informazioni sul tuo numero di follower';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'Informazioni sul tuo numero di follower';

  @override
  String get analyticsFollowerCountsBody =>
      'Il tuo numero di follower indica le persone che ti seguono su Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Scopri di più';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Scopri di più su $url';
  }

  @override
  String get analyticsRetention => 'Retention';

  @override
  String get analyticsRetentionWithViews =>
      'La curva di retention e la ripartizione del tempo di visione appariranno quando arriverà la retention per secondo/per bucket da Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Dati di retention non disponibili finché Funnelcake non restituirà le analytics di visualizzazioni+tempo di visione.';

  @override
  String get analyticsDiagnostics => 'Diagnostica';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Video totali: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Con visualizzazioni: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Senza visualizzazioni: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Idratati (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Idratati (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Sorgenti: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Fonti non riuscite: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Usa dati fixture';

  @override
  String get analyticsNa => 'N/D';

  @override
  String get authCreateNewAccount => 'Crea un nuovo account Divine';

  @override
  String get authCreateNewAccountShort => 'Crea un nuovo account';

  @override
  String get authSignInDifferentAccount => 'Accedi con un account diverso';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Questa chiave è già collegata a un account Divine. Accedi con la tua email per recuperarlo.';

  @override
  String get authUseAnotherAccount => 'Usa un altro account';

  @override
  String authContinueAs(String displayName) {
    return 'Continua come $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Le tue bozze e i tuoi clip sono salvati per questo account';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Accedere qui nasconderà quelle bozze e quei clip';

  @override
  String get authWatchClassicsAsGuest => 'Guarda i classici come ospite';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Termini di servizio';

  @override
  String get authPrivacyPolicy => 'Informativa sulla privacy';

  @override
  String get authTermsAnd => ' e gli ';

  @override
  String get authSafetyStandards => 'Standard di sicurezza';

  @override
  String get authAmberNotInstalled => 'L\'app Amber non è installata';

  @override
  String get authAmberConnectionFailed => 'Impossibile connettersi con Amber';

  @override
  String get authPasswordResetSent =>
      'Se esiste un account con quell\'email, abbiamo inviato un link per reimpostare la password.';

  @override
  String get authSignInTitle => 'Accedi';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Conferma password';

  @override
  String get authEmailRequired => 'L\'email è obbligatoria';

  @override
  String get authEmailInvalid => 'Inserisci un\'email valida';

  @override
  String get authPasswordRequired => 'La password è obbligatoria';

  @override
  String get authConfirmPasswordRequired => 'Conferma la tua password';

  @override
  String get authPasswordsDoNotMatch => 'Le password non corrispondono';

  @override
  String get authForgotPassword => 'Password dimenticata?';

  @override
  String get authImportNostrKey => 'Importa chiave Nostr';

  @override
  String get authConnectSignerApp => 'Connettiti con un\'app signer';

  @override
  String get authSignInWithAmber => 'Accedi con Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Accedi con estensione del browser';

  @override
  String get authNip07ConnectionFailed =>
      'Impossibile connettersi alla tua estensione del browser.';

  @override
  String get authNip07ExtensionNotFound =>
      'Nessuna estensione del browser trovata. Installa Alby, nos2x o un\'altra estensione compatibile con NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Opzioni di accesso';

  @override
  String get authInfoEmailPasswordTitle => 'Email e password';

  @override
  String get authInfoEmailPasswordDescription =>
      'Accedi con il tuo account Divine. Se ti sei registrato con email e password, usale qui.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Hai già un\'identità Nostr? Importa la tua chiave privata nsec da un altro client.';

  @override
  String get authInfoSignerAppTitle => 'App signer';

  @override
  String get authInfoSignerAppDescription =>
      'Connettiti usando un signer remoto compatibile NIP-46 come nsecBunker per una maggiore sicurezza della chiave.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Usa l\'app signer Amber su Android per gestire le tue chiavi Nostr in modo sicuro.';

  @override
  String get authInfoBrowserExtensionTitle => 'Estensione del Browser';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Accedi con un\'estensione del browser NIP-07 come Alby o nos2x. Le tue chiavi restano nell\'estensione — Divine non le vede mai.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Email o password errati. Riprova.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifica la tua email prima di accedere: controlla la posta in arrivo per il link.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Non sembra un indirizzo email valido.';

  @override
  String get authSignInErrorNetwork =>
      'Impossibile raggiungere il server. Controlla la connessione e riprova.';

  @override
  String get authSignInErrorGeneric => 'Qualcosa è andato storto. Riprova.';

  @override
  String get authContinueWithApple => 'Continua con Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Continua con Google o Apple';

  @override
  String get authContinueWithGoogle => 'Continua con Google';

  @override
  String get authContinueWithNostr => 'Continua con Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Questo metodo di accesso non è disponibile su questo dispositivo.';

  @override
  String get authSocialMailboxCodeTitle => 'Controlla la tua email';

  @override
  String get authSocialMailboxCodeBody =>
      'Ti abbiamo appena inviato un codice via email per confermare che questo indirizzo è tuo. Inseriscilo per completare l\'accesso. È valido per 5 minuti.';

  @override
  String get authSocialMailboxCodeLabel => 'Codice';

  @override
  String get authSocialMailboxCodeSubmit => 'Continua';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Il codice non è valido o è scaduto. Controllalo, oppure torna indietro e ricomincia.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Esiste già un account Divine con questa email. Accedi con email e password.';

  @override
  String get authSocialSignInEmailMissing =>
      'Ci serve la tua email per creare l\'account. Condividila quando accedi, oppure usa email e password.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Questa email non è ancora verificata. Verificala prima con Google o Apple, poi riprova.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Non sai come hai effettuato l\'accesso l\'ultima volta? ';

  @override
  String get authSignInOptionsHintCta => 'Vedi tutte le opzioni di accesso';

  @override
  String get authCreateAccountTitle => 'Crea account';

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
  String get authContinueWithEmail => 'Continua con email';

  @override
  String get authSkipConfirmTitle => 'Account senza backup';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Se perdi questo dispositivo o cancelli i dati dell’app o del browser, potresti perdere per sempre l’accesso al tuo account.';

  @override
  String get authRecoveryReminder =>
      'Finché hai accesso a questo dispositivo, puoi aggiungere email e password nelle impostazioni.';

  @override
  String get authAddEmailPassword => 'Aggiungi email e password';

  @override
  String get authUseThisDeviceOnly => 'Usa solo questo dispositivo';

  @override
  String get authCompleteRegistration => 'Completa la registrazione';

  @override
  String get authVerifying => 'Verifica in corso...';

  @override
  String get authVerificationLinkSent =>
      'Abbiamo inviato un link di verifica a:';

  @override
  String get authClickVerificationLink =>
      'Clicca sul link nella tua email per\ncompletare la registrazione.';

  @override
  String get authPleaseWaitVerifying =>
      'Aspetta mentre verifichiamo la tua email...';

  @override
  String get authWaitingForVerification => 'In attesa di verifica';

  @override
  String get authOpenEmailApp => 'Apri app email';

  @override
  String get authVerificationPinPrompt =>
      'Oppure inserisci il codice a 6 cifre dalla tua email';

  @override
  String get authVerificationPinFieldLabel => 'Codice a 6 cifre';

  @override
  String get authVerificationPinSubmit => 'Verifica codice';

  @override
  String get authVerificationResendPrompt => 'Non ti è arrivato?';

  @override
  String get authVerificationResend => 'Invia di nuovo';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Invia di nuovo tra $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Non siamo riusciti a reinviare l\'email. Riprova.';

  @override
  String get authVerificationResendExpired =>
      'Quella registrazione è scaduta. Ricomincia per ricevere un codice nuovo.';

  @override
  String get authVerificationResendUnavailable =>
      'Ora non è possibile inviare di nuovo. Usa il codice a 6 cifre dell\'email che ti abbiamo già mandato.';

  @override
  String get authVerificationPollingStopped =>
      'Abbiamo smesso di controllare per te. Inserisci il codice a 6 cifre della tua email per completare l\'accesso.';

  @override
  String get authWelcomeToDivine => 'Benvenuto su Divine!';

  @override
  String get authEmailVerified => 'La tua email è stata verificata.';

  @override
  String get authSigningYouIn => 'Accesso in corso';

  @override
  String get authErrorTitle => 'Ops.';

  @override
  String get authVerificationFailed =>
      'Non siamo riusciti a verificare la tua email.\nRiprova.';

  @override
  String get authStartOver => 'Ricomincia';

  @override
  String get authEmailVerifiedLogin =>
      'Email verificata! Accedi per continuare.';

  @override
  String get authVerificationLinkExpired =>
      'Questo link di verifica non è più valido.';

  @override
  String get authVerificationConnectionError =>
      'Impossibile verificare l\'email. Controlla la connessione e riprova.';

  @override
  String get authTryAgain => 'Riprova';

  @override
  String get authContactSupport => 'Contatta l\'assistenza';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Impossibile aprire $email';
  }

  @override
  String get authGeneratingConnection => 'Generazione connessione...';

  @override
  String get authConnectedAuthenticating => 'Connesso! Autenticazione...';

  @override
  String get authConnectionTimedOut => 'Connessione scaduta';

  @override
  String get authApproveConnection =>
      'Assicurati di aver approvato la connessione nella tua app signer.';

  @override
  String get authConnectionCancelled => 'Connessione annullata';

  @override
  String get authConnectionCancelledMessage =>
      'La connessione è stata annullata.';

  @override
  String get authConnectionFailed => 'Connessione fallita';

  @override
  String get authUnknownError => 'Si è verificato un errore sconosciuto.';

  @override
  String get authNostrConnectStartFailed =>
      'Impossibile raggiungere il signer. Controlla la connessione e riprova.';

  @override
  String get authNostrConnectInvalidSession =>
      'Questo link di connessione non è più valido. Avviane uno nuovo.';

  @override
  String get authNostrConnectSetupFailed =>
      'Ci siamo quasi — non siamo riusciti a completare l\'accesso. Riprova.';

  @override
  String get authUrlCopied => 'URL copiato negli appunti';

  @override
  String get authConnectToDivine => 'Connettiti a Divine';

  @override
  String get authPasteBunkerUrl => 'Incolla URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker non valido. Deve iniziare con bunker://';

  @override
  String get authScanSignerApp =>
      'Scansiona con la tua\napp signer per connetterti.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'In attesa di connessione... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Copia URL';

  @override
  String get authShare => 'Condividi';

  @override
  String get authAddBunker => 'Aggiungi bunker';

  @override
  String get authCompatibleSignerApps => 'App signer compatibili';

  @override
  String get authFailedToConnect => 'Connessione fallita';

  @override
  String get authResetPasswordTitle => 'Reimposta password';

  @override
  String get authResetPasswordSubtitle =>
      'Inserisci la tua nuova password. Deve essere di almeno 8 caratteri.';

  @override
  String get authNewPasswordLabel => 'Nuova password';

  @override
  String get authConfirmNewPasswordLabel => 'Conferma nuova password';

  @override
  String get authPasswordTooShort =>
      'La password deve avere almeno 8 caratteri';

  @override
  String get authPasswordTooWeak =>
      'Questa password è troppo facile da indovinare. Usa almeno 8 caratteri ed evita le password comuni.';

  @override
  String get authPasswordResetSuccess => 'Password reimpostata. Accedi.';

  @override
  String get authPasswordResetFailed => 'Reimpostazione password fallita';

  @override
  String get authUnexpectedError =>
      'Si è verificato un errore imprevisto. Riprova.';

  @override
  String get authUpdatePassword => 'Aggiorna password';

  @override
  String get authSecureAccountTitle => 'Metti al sicuro l\'account';

  @override
  String get authUnableToAccessKeys =>
      'Impossibile accedere alle tue chiavi. Riprova.';

  @override
  String get authRegistrationFailed => 'Registrazione fallita';

  @override
  String get authRegistrationComplete =>
      'Registrazione completata. Controlla la tua email.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Impossibile inviare l\'email di reimpostazione.';

  @override
  String get authSending => 'Invio...';

  @override
  String get authSignInButton => 'Accedi';

  @override
  String get authVerificationErrorTimeout =>
      'Verifica scaduta. Prova a registrarti di nuovo.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verifica fallita — codice di autorizzazione mancante.';

  @override
  String get authVerificationErrorPollFailed => 'Verifica fallita. Riprova.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Errore di rete durante l\'accesso. Riprova.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verifica fallita. Prova a registrarti di nuovo.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Accesso fallito. Prova ad accedere manualmente.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Questa email è già registrata. Accedi invece.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Il codice non corrisponde. Ricontrollalo e riprova.';

  @override
  String get authVerificationErrorPinExpired =>
      'Il codice è scaduto. Tocca Invia di nuovo per riceverne uno nuovo.';

  @override
  String get authVerificationErrorPinLocked =>
      'Troppi tentativi. Tocca Invia di nuovo per ricevere un nuovo codice.';

  @override
  String get authVerificationErrorPinFailed =>
      'Non siamo riusciti a verificare il codice. Riprova.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'L\'inserimento del codice non è disponibile al momento. Tocca il link nella tua email, o invia di nuovo per riceverne uno nuovo.';

  @override
  String get shareSheetSave => 'Salva';

  @override
  String get shareSheetRemoveFromSaved => 'Rimuovi dai salvati';

  @override
  String get shareSheetSaveToGallery => 'Salva in galleria';

  @override
  String get shareSheetSaveWithWatermark => 'Salva con filigrana';

  @override
  String get dmVideoUnavailable => 'Impossibile aprire questo video';

  @override
  String get dmVideoSent => 'Video inviato';

  @override
  String get dmVideoSendFailed => 'Impossibile inviare il video';

  @override
  String get dmVideoSendConnectionLost =>
      'La connessione si è interrotta durante l’invio. Riprova.';

  @override
  String get dmDraftSendConnectionLost =>
      'La connessione si è interrotta durante l’invio della bozza. Riprova.';

  @override
  String get dmVideoSendServerError =>
      'Il nostro server ha avuto un intoppo. Riprova tra poco.';

  @override
  String get dmDraftSendServerError =>
      'Il nostro server ha avuto un intoppo durante l’invio della bozza. Riprova tra poco.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Questo video è troppo grande da inviare. Scegline uno sotto i $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip dalla tua libreria';

  @override
  String get dmAttachVideoFromGallery => 'Video dalla tua galleria';

  @override
  String get dmAttachDraftFromLibrary => 'Bozza dalla tua libreria';

  @override
  String get dmDraftPickerTitle => 'Aggiungi una bozza';

  @override
  String get dmComposerShowEmoji => 'Mostra emoji';

  @override
  String get dmComposerShowKeyboard => 'Mostra tastiera';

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
  String get dmAttachRecordVideo => 'Registra un video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Bozza';

  @override
  String get dmAttachSticker => 'Aggiungi uno sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Può usare ciò che invii';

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
      'Controlliamo che questo clip sia stato girato con Divine…';

  @override
  String get dmClipNotVerified =>
      'Non abbiamo potuto confermare che sia stato girato con la fotocamera di Divine, quindi non è stato aggiunto ai tuoi clip.';

  @override
  String get dmClipCheckUnavailable =>
      'Impossibile controllare questo clip adesso. Riprova tra poco.';

  @override
  String get dmPendingVideoWaiting => 'In attesa…';

  @override
  String get dmPendingVideoPreparing => 'Preparazione…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Caricamento $percent';
  }

  @override
  String get dmPendingVideoSending => 'Invio…';

  @override
  String get dmPendingVideoRemove => 'Rimuovi';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Invio del video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Invio del video non riuscito';

  @override
  String get dmClipNotVerifiedWarning =>
      'Non abbiamo potuto confermare che questo clip sia stato girato con la fotocamera di Divine, quindi non potrà aggiungerlo alle sue clip.';

  @override
  String get dmClipSendAnyway => 'Invia comunque';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Non è stato possibile verificare un clip. Apri la chat per inviarlo comunque.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clip non ancora inviato';

  @override
  String get dmAttachReuseNotice =>
      'Può aggiungere ciò che invii alle sue clip e pubblicarlo, citandoti.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Inviate $sent su $total clip. Le altre non sono partite.',
      many: 'Inviate $sent su $total di clip. Le altre non sono partite.',
      one: 'Inviate $sent su $total clip. Le altre non sono partite.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Salva video';

  @override
  String get shareSheetAddToClips => 'Aggiungi ai clip';

  @override
  String get shareSheetNameClipTitle => 'Dai un nome a questo clip';

  @override
  String get shareSheetNameClipSubtitle =>
      'Scegli un nome che riconoscerai nella tua libreria.';

  @override
  String get shareSheetClipTitleLabel => 'Titolo del clip';

  @override
  String get shareSheetSaveClip => 'Salva clip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" salvato nei clip';
  }

  @override
  String get shareSheetUntitledClip => 'Clip senza titolo';

  @override
  String get shareSheetAddToClipsFailed => 'Impossibile aggiungere ai clip';

  @override
  String get remixBlockedByCreator => 'Questa persona non consente i remix.';

  @override
  String get remixConsentCheckFailed =>
      'Impossibile verificare se questo video si può remixare. Riprova.';

  @override
  String get remixStartFailed => 'Impossibile avviare il remix. Riprova.';

  @override
  String get remixNoCameraProofTitle => 'Manca la prova della fotocamera';

  @override
  String get remixNoCameraProofBody =>
      'Non abbiamo trovato una prova C2PA che questo video sia stato girato con la fotocamera di Divine. Senza questa prova, non puoi remixarlo né aggiungerlo ai tuoi clip.';

  @override
  String get libraryClipNoCameraProof =>
      'Non abbiamo trovato una prova C2PA che questo clip sia stato girato con la fotocamera di Divine. Senza questa prova, non puoi usarlo. Resta nella tua libreria.';

  @override
  String get libraryClipsNoCameraProof =>
      'Non abbiamo trovato una prova C2PA che alcuni di questi clip siano stati girati con la fotocamera di Divine. Li abbiamo tolti dalla selezione. Restano nella tua libreria.';

  @override
  String get remixSettingSaveFailed =>
      'Impossibile aggiornare la tua impostazione per i remix. Riprova.';

  @override
  String get remixSettingAllowTitle =>
      'Permetti ad altri di remixare i miei video';

  @override
  String get remixSettingAllowSubtitle =>
      'Altri possono usare i tuoi video come clip nei propri post.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Usa una clip di $name';
  }

  @override
  String get metadataRemixAction => 'Remixa';

  @override
  String get remixWebAppNudge => 'I remix si fanno nell\'app Divine.';

  @override
  String get remixWebGetTheApp => 'Scarica l\'app';

  @override
  String get metadataRemixesLabel => 'Remix';

  @override
  String get metadataReportRemix => 'Segnala questo remix';

  @override
  String get shareSheetAddToList => 'Aggiungi a lista';

  @override
  String get shareSheetCopy => 'Copia';

  @override
  String get shareSheetShareVia => 'Condividi tramite';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON evento';

  @override
  String get shareSheetEventId => 'ID evento';

  @override
  String get shareSheetMoreActions => 'Altre azioni';

  @override
  String get shareSheetCrosspost => 'Crosspost';

  @override
  String get crosspostSheetTitle => 'Fai crosspost di questo video';

  @override
  String get crosspostSheetSubtitle =>
      'Invialo alle tue piattaforme collegate. La pubblicazione può richiedere qualche minuto.';

  @override
  String get crosspostStarted =>
      'Pubblicazione sulle altre piattaforme in background.';

  @override
  String get crosspostSubmit => 'Crosspost';

  @override
  String get crosspostStatusQueued => 'In coda';

  @override
  String get crosspostStatusUploading => 'Caricamento';

  @override
  String get crosspostStatusProcessing => 'Elaborazione';

  @override
  String get crosspostStatusPosted => 'Pubblicato';

  @override
  String get crosspostStatusFailed => 'Fallito';

  @override
  String get crosspostStatusSkipped => 'Saltato';

  @override
  String get crosspostStatusNeedsReauth => 'Riconnessione necessaria';

  @override
  String get crosspostViewPost => 'Vedi post';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Ricollega $platform nelle impostazioni di crosspost per continuare a pubblicare.';
  }

  @override
  String get crosspostReconnect => 'Ricollega';

  @override
  String get crosspostErrorNotOwner =>
      'Puoi fare crosspost solo dei tuoi video.';

  @override
  String get crosspostErrorNotEligible =>
      'Questo video non è idoneo per il crosspost.';

  @override
  String get crosspostErrorNotConnected =>
      'Quella piattaforma non è collegata.';

  @override
  String get crosspostErrorUnauthorized =>
      'Ricollega il tuo account, poi riprova.';

  @override
  String get crosspostErrorNetwork =>
      'Impossibile raggiungere il crossposter. Riprova tra un attimo.';

  @override
  String get crosspostFailedGeneric => 'Crosspost non riuscito.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Ancora in corso. Puoi chiudere — la pubblicazione continua in background.';

  @override
  String get crosspostDone => 'Fatto';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Salvato nel rullino';

  @override
  String get watermarkDownloadShare => 'Condividi';

  @override
  String get watermarkDownloadDone => 'Fatto';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Accesso a Foto necessario';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Per salvare i video, consenti l\'accesso a Foto nelle Impostazioni.';

  @override
  String get watermarkDownloadOpenSettings => 'Apri impostazioni';

  @override
  String get watermarkDownloadNotNow => 'Non ora';

  @override
  String get watermarkDownloadFailed => 'Download fallito';

  @override
  String get watermarkDownloadDismiss => 'Ignora';

  @override
  String get watermarkDownloadStageDownloading => 'Download video';

  @override
  String get watermarkDownloadStageWatermarking => 'Aggiunta filigrana';

  @override
  String get watermarkDownloadStageSaving => 'Salvataggio nel rullino';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Recupero del video dalla rete...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Applicazione della filigrana Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Salvataggio del video con filigrana nel tuo rullino...';

  @override
  String get instagramStoryShareOpening => 'Apertura di Instagram';

  @override
  String get instagramStoryShareFailed => 'Condivisione su Instagram fallita';

  @override
  String get shareMenuBookmarks => 'Segnalibri';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count set di follow disponibili';
  }

  @override
  String get peopleListsAddToList => 'Aggiungi alla lista';

  @override
  String get peopleListsEmptyTitle => 'Ancora nessuna lista';

  @override
  String get peopleListsEmptySubtitle =>
      'Crea una lista per iniziare a raggruppare le persone.';

  @override
  String get peopleListsNewListTitle => 'Nuova lista';

  @override
  String get peopleListsRouteTitle => 'Lista persone';

  @override
  String get peopleListsListNameLabel => 'Nome lista';

  @override
  String get peopleListsListNameHint => 'Amici stretti';

  @override
  String get peopleListsCreateButton => 'Crea';

  @override
  String get peopleListsAddPeopleTitle => 'Aggiungi persone';

  @override
  String get peopleListsAddPeopleTooltip => 'Aggiungi persone';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Aggiungi persone alla lista';

  @override
  String get peopleListsListNotFoundTitle => 'Lista non trovata';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Lista non trovata. Potrebbe essere stata eliminata.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Questa lista potrebbe essere stata eliminata.';

  @override
  String get peopleListsNoPeopleTitle => 'Nessuna persona in questa lista';

  @override
  String get peopleListsNoPeopleSubtitle => 'Aggiungi persone per iniziare';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Ancora nessun video';

  @override
  String get peopleListsNoVideosSubtitle =>
      'I video dei membri della lista appariranno qui';

  @override
  String get peopleListsFailedToLoadVideos => 'Impossibile caricare i video';

  @override
  String get peopleListsVideoNotAvailable => 'Video non disponibile';

  @override
  String get peopleListsErrorLoadingVideos =>
      'Errore nel caricamento dei video';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Nessuna persona disponibile da aggiungere.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Aggiungi a $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Impossibile caricare le persone. Riprova.';

  @override
  String get peopleListsAddPeopleRetry => 'Riprova';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count liste',
      one: 'In 1 lista',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Rimuovere $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'Verrà rimosso/a da questa lista.';

  @override
  String get peopleListsRemove => 'Rimuovi';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name rimosso/a dalla lista';
  }

  @override
  String get peopleListsUndo => 'Annulla';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profilo di $name. Tieni premuto per rimuovere.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Visualizza profilo di $name';
  }

  @override
  String get shareMenuEditVideo => 'Modifica video';

  @override
  String get shareMenuDeleteVideo => 'Elimina video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count video';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Questo eliminerà definitivamente questo video da Divine. Potrebbe ancora comparire su client Nostr di terze parti che usano altri relay.';

  @override
  String get shareMenuCancel => 'Annulla';

  @override
  String get shareMenuDelete => 'Elimina';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'L\'eliminazione non è ancora pronta. Riprova tra un attimo.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Puoi eliminare solo i tuoi video.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Accedi di nuovo, poi riprova a eliminare.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Non è stato possibile firmare la richiesta di eliminazione. Riprova.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Il relay non ha accettato questa richiesta di eliminazione. Riprova tra poco.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Non è stato possibile raggiungere il relay. Controlla la connessione e riprova.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Eliminato. Non tutti i relay hanno confermato, quindi potrebbe comparire ancora in altre app.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Non è stato possibile eliminare questo video. Riprova.';

  @override
  String get shareMenuUpdate => 'Aggiorna';

  @override
  String get shareMenuChangeCover => 'Cambia copertina';

  @override
  String get shareMenuVideoUpdated => 'Video aggiornato con successo';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inviti ai collaboratori non sono stati inviati.',
      one: '1 invito ai collaboratori non è stato inviato.',
    );
    return 'Video aggiornato, ma $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Accedi di nuovo, poi riprova.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Questo video non ha una sorgente riproducibile, quindi non può essere modificato.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Impossibile firmare la modifica. Riprova.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Il relay non ha accettato la modifica. Riprova tra poco.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Questo video è stato modificato su un altro dispositivo e ora ha troppi tag o troppe persone che collaborano. Riaprilo e fai un po\' di pulizia.';

  @override
  String get videoUpdateErrorGeneric =>
      'Impossibile aggiornare questo video. Riprova.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Eliminare il video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Rimozione del video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video eliminato.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video eliminato. Potrebbe volerci un po’ prima che scompaia ovunque.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video eliminato. Alcune copie potrebbero essere ancora disponibili.';

  @override
  String get authSessionExpired =>
      'La tua sessione è scaduta. Accedi di nuovo.';

  @override
  String get authAccountRestoreFailed =>
      'Non siamo riusciti a sbloccare quell’account su questo dispositivo. Accedi di nuovo.';

  @override
  String get authSignInFailed => 'Accesso fallito. Riprova.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Autenticazione web non supportata in modalità sicura. Usa l\'app mobile per una gestione sicura delle chiavi.';

  @override
  String get webAuthEnterBunkerUri => 'Inserisci un URI bunker';

  @override
  String get webAuthConnectTitle => 'Connettiti a Divine';

  @override
  String get webAuthChooseMethod =>
      'Scegli il tuo metodo di autenticazione Nostr preferito';

  @override
  String get webAuthBrowserExtension => 'Estensione browser';

  @override
  String get webAuthRecommended => 'CONSIGLIATO';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Connettiti a un signer remoto';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Incolla dagli appunti';

  @override
  String get webAuthConnectToBunker => 'Connettiti al bunker';

  @override
  String get webAuthNewToNostr => 'Nuovo su Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Installa un\'estensione browser come Alby o nos2x per l\'esperienza più semplice, o usa nsec bunker per la firma remota sicura.';

  @override
  String get soundsTitle => 'Suoni';

  @override
  String get soundsSearchHint => 'Cerca suoni...';

  @override
  String get soundsSearchResults => 'Risultati ricerca';

  @override
  String get soundsNoSoundsFound => 'Nessun suono trovato';

  @override
  String get soundsNoSoundsFoundDescription =>
      'Prova un termine di ricerca diverso';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suoni trovati',
      many: '$count di suoni trovati',
      one: '$count suono trovato',
      zero: 'Nessun suono trovato',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Salvato in Suoni';

  @override
  String get soundsAlreadySavedToLibrary => 'Già in Suoni';

  @override
  String get soundsSavedEmptyTitle => 'Nessun suono salvato';

  @override
  String get soundsSavedEmptyDescription =>
      'Apri il suono di un video e tocca Salva per tenerlo qui.';

  @override
  String get soundsAddSound => 'Aggiungi suono';

  @override
  String get soundsAddSoundHint => 'Importa un file o registrane uno';

  @override
  String get soundsAddSharePublicly => 'Condividi pubblicamente';

  @override
  String get soundsAddPromptDescription =>
      'Scegli un file audio o registra un suono. Tienilo privato in I miei suoni o condividilo perché chiunque su Divine possa usarlo.';

  @override
  String get soundsRecordAction => 'Registra un suono';

  @override
  String get soundsRecordAgainAction => 'Registra di nuovo';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Registrazione $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Consenti l’accesso al microfono per registrare un suono.';

  @override
  String get soundsRecordFailed => 'Non è stato possibile registrare. Riprova.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Dai un titolo al tuo suono per condividerlo.';

  @override
  String get soundsShareCoverLabel => 'Copertina';

  @override
  String get soundsShareCoverDescription =>
      'Facoltativa. Le persone la vedono accanto al tuo suono quando ne scelgono uno.';

  @override
  String get soundsShareCoverAdd => 'Aggiungi copertina';

  @override
  String get soundsShareCoverReplace => 'Sostituisci';

  @override
  String get soundsShareCoverRemove => 'Rimuovi la copertina';

  @override
  String get soundsShareCoverSheetTitle => 'Copertina del suono';

  @override
  String get soundsImportUnsupportedFormat =>
      'Questo tipo di file non è supportato. Prova con MP3, M4A, AAC, WAV o FLAC.';

  @override
  String get soundsImportUnreadable => 'Impossibile leggere questo file audio.';

  @override
  String get soundsAddSilent =>
      'In questo suono non si sente nulla, quindi non può essere aggiunto.';

  @override
  String get soundsImportAccountChanged =>
      'Hai cambiato account, quindi questo suono non è stato aggiunto.';

  @override
  String get soundsRemoveSavedSound => 'Rimuovi suono';

  @override
  String get savedSoundSaveAction => 'Salva';

  @override
  String get savedSoundPausePreviewAction => 'Metti in pausa l\'anteprima';

  @override
  String get savedSoundResumePreviewAction => 'Riprendi anteprima';

  @override
  String get savedSoundDetailsSheetTitle => 'Dettagli del suono';

  @override
  String get savedSoundRemoveConfirmTitle => 'Vuoi rimuovere questo suono?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Sparisce dalla tua libreria, ma puoi salvarlo di nuovo da qualsiasi video che lo usa.';

  @override
  String get soundsRemovedFromLibrary => 'Rimosso da Suoni';

  @override
  String get soundsSaveFailed =>
      'Non è stato possibile salvare quel suono. Riprova.';

  @override
  String get soundsRemoveFailed =>
      'Non è stato possibile rimuovere quel suono. Riprova.';

  @override
  String get soundSyncStatusFailed =>
      'Non siamo riusciti a sincronizzare i tuoi suoni. Riproveremo.';

  @override
  String get soundSyncStatusLocked =>
      'Impossibile sbloccare la tua libreria sincronizzata su questo dispositivo.';

  @override
  String get profileTitle => 'Profilo';

  @override
  String get profileMoreOptions => 'Altre opzioni';

  @override
  String profileBlockedUser(String name) {
    return '$name bloccato';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name sbloccato';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Hai smesso di seguire $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Non è stato possibile caricare i tuoi video';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Non è stato possibile caricare i video';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Controlla la connessione e riprova.';

  @override
  String get profileVideosLoadFailedRetry => 'Riprova';

  @override
  String get profileFeedLoadMoreError =>
      'Non è stato possibile caricare altri video. Trascina per aggiornare.';

  @override
  String get notificationsTabAll => 'Tutte';

  @override
  String get notificationsTabLikes => 'Mi piace';

  @override
  String get notificationsTabComments => 'Commenti';

  @override
  String get notificationsTabFollows => 'Follow';

  @override
  String get notificationsTabReposts => 'Repost';

  @override
  String get notificationsFailedToLoad => 'Impossibile caricare le notifiche';

  @override
  String get notificationsRetry => 'Riprova';

  @override
  String get notificationsRefreshError =>
      'Aggiornamento non riuscito — mostro ciò che hai';

  @override
  String get notificationsUnreadPrefix => 'Notifica non letta';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notifiche non lette',
      one: '1 notifica non letta',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Vedi il profilo di $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Vedi profili';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Anteprima del video $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Anteprima del video';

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
  String get notificationsVideoUnavailable => 'Video non disponibile';

  @override
  String get feedFailedToLoadVideos => 'Impossibile caricare i video';

  @override
  String get feedRetry => 'Riprova';

  @override
  String get feedNoFollowedUsers =>
      'Nessun utente seguito.\nSegui qualcuno per vedere i suoi video qui.';

  @override
  String get feedModeForYou => 'Per te';

  @override
  String get feedModeNew => 'Nuovo';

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
  String get feedModeFollowing => 'Seguiti';

  @override
  String get feedModeClassics => 'Classici';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Modalità feed: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Autore del video: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar dell\'autore';

  @override
  String get userAvatarLabel => 'Avatar del profilo';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar di $name';
  }

  @override
  String get feedFilteredTitle => 'Non ci sono più video da mostrare';

  @override
  String get feedHiddenCamera =>
      'Il tuo filtro mostra solo i video per cui possiamo confermare la ripresa con una videocamera. Per questi non è stato possibile.';

  @override
  String get feedHiddenHost =>
      'Vedi solo i video ospitati su Divine. Questi sono ospitati altrove.';

  @override
  String get feedHiddenShape =>
      'Vedi solo i video quadrati. Questi hanno un altro formato.';

  @override
  String get feedHiddenLabels =>
      'I filtri per i contenuti e la sicurezza hanno nascosto dei video in questo feed.';

  @override
  String get feedHiddenBlocked =>
      'Le impostazioni di blocco o silenziamento hanno nascosto dei video in questo feed.';

  @override
  String get feedHiddenUnavailable =>
      'Questi video non sono più disponibili o non si possono riprodurre su questo dispositivo. Prova un altro feed.';

  @override
  String get feedReviewSettings => 'Controlla le impostazioni';

  @override
  String get feedForYouEmpty =>
      'Il tuo feed Per te è vuoto.\nEsplora i video e segui i creator per personalizzarlo.';

  @override
  String get feedFollowingNothingNew =>
      'Niente di nuovo dalle persone che segui.\nTrova altri creator che ti piacciono e seguili.';

  @override
  String get feedFollowingAllSeen =>
      'Sei in pari.\nHai visto tutti i video delle persone che segui.';

  @override
  String get feedFollowingShowSeen => 'Rivedili';

  @override
  String get feedLatestEmpty =>
      'Ancora nessun nuovo video.\nTorna a controllare a breve.';

  @override
  String get feedClassicEmpty =>
      'Ancora nessun classico.\nTorna a controllare a breve.';

  @override
  String get feedExploreVideos => 'Esplora video';

  @override
  String get feedLoadingMore => 'Caricamento di altri video…';

  @override
  String get feedRefreshed => 'Feed aggiornato';

  @override
  String get uploadUploadingVideo => 'Caricamento video';

  @override
  String get postPublishConfirmationTitle => 'Pubblicato sul tuo profilo';

  @override
  String get postPublishConfirmationView => 'Guarda';

  @override
  String get postPublishConfirmationShare => 'Condividi';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Anteprima del video che hai appena pubblicato';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Mandi questo loop anche su $platforms?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Pubblica una volta, arriva anche su $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Va su $platforms in automatico.';
  }

  @override
  String get userSearchNoResults => 'Nessun utente trovato';

  @override
  String get userPickerFilterByNameHint => 'Filtra per nome...';

  @override
  String get userPickerSearchByNameHint => 'Cerca per nome...';

  @override
  String get userPickerClearSearchSemantics => 'Cancella ricerca';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name già aggiunto';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Seleziona $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Rimuovi $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'La tua crew è là fuori';

  @override
  String get userPickerEmptyFollowListBody =>
      'Segui persone con cui vai d\'accordo. Quando ti seguono a loro volta, potete collaborare.';

  @override
  String get userPickerGoBack => 'Indietro';

  @override
  String get userPickerTypeNameToSearch => 'Digita un nome per cercare';

  @override
  String get userPickerUnavailable =>
      'La ricerca utenti non è disponibile. Riprova più tardi.';

  @override
  String get userPickerSearchFailedTryAgain => 'Ricerca non riuscita. Riprova.';

  @override
  String get forgotPasswordTitle => 'Reimposta password';

  @override
  String get forgotPasswordDescription =>
      'Inserisci il tuo indirizzo email e ti manderemo un link per reimpostare la password.';

  @override
  String get forgotPasswordEmailLabel => 'Indirizzo email';

  @override
  String get forgotPasswordCancel => 'Annulla';

  @override
  String get forgotPasswordSendLink => 'Invia link via email';

  @override
  String get ageVerificationContentWarning => 'Avviso sui contenuti';

  @override
  String get ageVerificationTitle => 'Verifica età';

  @override
  String get ageVerificationAdultDescription =>
      'Questo contenuto è stato segnalato come potenzialmente contenente materiale per adulti. Devi avere 18 anni o più per vederlo.';

  @override
  String get ageVerificationCreationDescription =>
      'Per usare la fotocamera e creare contenuti, devi avere almeno 16 anni.';

  @override
  String get ageVerificationAdultQuestion => 'Hai 18 anni o più?';

  @override
  String get ageVerificationCreationQuestion => 'Hai 16 anni o più?';

  @override
  String get ageVerificationNo => 'No';

  @override
  String get ageVerificationYes => 'Sì';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Esplora';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navProfile => 'Profilo';

  @override
  String get navProfileLongPressHint => 'segnalare un bug';

  @override
  String get navMyProfile => 'Il mio profilo';

  @override
  String get navNotifications => 'Notifiche';

  @override
  String get navOpenCamera => 'Apri fotocamera';

  @override
  String get navExploreClassics => 'Classici';

  @override
  String get navExploreTrending => 'Di tendenza';

  @override
  String get navExploreForYou => 'Per te';

  @override
  String get navExploreLists => 'Liste';

  @override
  String get routeErrorTitle => 'Errore';

  @override
  String get routeInvalidHashtag => 'Hashtag non valido';

  @override
  String get routeInvalidConversationId => 'ID conversazione non valido';

  @override
  String get routeInvalidRequestId => 'ID richiesta non valido';

  @override
  String get routeInvalidListId => 'ID lista non valido';

  @override
  String get routeInvalidUserId => 'ID utente non valido';

  @override
  String get routeInvalidVideoId => 'ID video non valido';

  @override
  String get routeInvalidSoundId => 'ID audio non valido';

  @override
  String get routeInvalidQuestion => 'Link della domanda non valido';

  @override
  String get routeInvalidCategory => 'Categoria non valida';

  @override
  String get routeNoVideosToDisplay => 'Nessun video da mostrare';

  @override
  String get routeGoHome => 'Vai alla home';

  @override
  String get routeInvalidProfileId => 'ID profilo non valido';

  @override
  String get routeUnknownPath => 'Quella pagina non è nell’app.';

  @override
  String get routeDefaultListName => 'Lista';

  @override
  String get supportTitle => 'Centro assistenza';

  @override
  String get supportContactSupport => 'Contatta l\'assistenza';

  @override
  String get supportAppealEmailSubject => 'Ricorso per il mio account';

  @override
  String get supportAppealEmailBody =>
      'Vi chiedo di riesaminare la decisione sul mio account.\n\nIl mio nome utente (facoltativo)\n\nCosa è successo';

  @override
  String get supportContactSupportSubtitle =>
      'Inizia una conversazione o vedi i messaggi passati';

  @override
  String get supportReportBug => 'Segnala un bug';

  @override
  String get supportReportBugSubtitle => 'Problemi tecnici con l\'app';

  @override
  String get supportRequestFeature => 'Richiedi una funzionalità';

  @override
  String get supportRequestFeatureSubtitle =>
      'Suggerisci un miglioramento o una nuova funzionalità';

  @override
  String get supportSaveLogs => 'Salva log';

  @override
  String get supportSaveLogsSubtitle =>
      'Esporta i log in un file per l\'invio manuale';

  @override
  String get supportClearLogs => 'Cancella log';

  @override
  String get supportClearLogsSubtitle =>
      'Cancella i log acquisiti e ricomincia da zero';

  @override
  String get supportClearLogsConfirmTitle => 'Cancellare i log acquisiti?';

  @override
  String get supportClearLogsConfirmButton => 'Cancella';

  @override
  String get supportLogsCleared => 'Log cancellati';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Domande frequenti e risposte';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Aiutiamo genitori e adolescenti a costruire abitudini sane online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Come gestiamo gli account in base all\'età';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Scopri di più su verifica e autenticità';

  @override
  String get supportLoginRequired => 'Accedi per contattare l\'assistenza';

  @override
  String get supportExportingLogs => 'Esportazione log...';

  @override
  String get supportExportLogsFailed => 'Esportazione log fallita';

  @override
  String get supportNoLogsToExport =>
      'Non ci sono ancora log: ripartono da zero a ogni avvio. Riproduci il problema, poi torna qui senza riavviare l’app.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Log passati all’app. Controlla l’app con cui li hai condivisi.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Log salvati in $path';
  }

  @override
  String get supportRevealLogsAction => 'Mostra nella cartella';

  @override
  String get supportCouldNotOpenMessages =>
      'Impossibile aprire i messaggi di assistenza';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Impossibile aprire $pageName';
  }

  @override
  String get reportWhyReporting => 'Perché stai segnalando questo contenuto?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine agirà sulle segnalazioni di contenuti entro 24 ore rimuovendo il contenuto ed espellendo l\'utente che ha fornito il contenuto offensivo.';

  @override
  String get reportPrivateNotice =>
      'Questa segnalazione arriva in privato al team di moderazione di Divine. Non viene pubblicata.';

  @override
  String get reportIncludeMessageTitle => 'Includi questo messaggio';

  @override
  String get reportIncludeMessageDescription =>
      'Il team di moderazione di Divine lo vedrà. Resta privato e non viene pubblicato.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Questo messaggio è troppo lungo da includere. Togli la spunta da «$optionTitle» e riprova.';
  }

  @override
  String get reportDetailsTooLong =>
      'I tuoi dettagli sono troppo lunghi da inviare. Accorciali e riprova.';

  @override
  String get reportBlockUser => 'Blocca questo utente';

  @override
  String get reportCancel => 'Annulla';

  @override
  String get reportSubmit => 'Segnala';

  @override
  String get reportSelectReason =>
      'Seleziona un motivo per segnalare questo contenuto';

  @override
  String get reportOtherRequiresDetails =>
      'Descrivi il problema quando selezioni Altro';

  @override
  String get reportDetailsRequired => 'Descrivi il problema';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Solo testo: qui non puoi allegare foto o GIF.';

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
  String get reportReasonSpam => 'Spam o contenuto indesiderato';

  @override
  String get reportReasonSpamSubtitle => 'Contenuto indesiderato o ripetitivo';

  @override
  String get reportReasonImpersonation => 'Sostituzione di persona';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Si spaccia per qualcun altro';

  @override
  String get reportReasonHarassment => 'Molestie, bullismo o minacce';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Risposte o menzioni dannose e indesiderate';

  @override
  String get reportReasonViolence => 'Contenuto violento o estremista';

  @override
  String get reportReasonViolenceSubtitle =>
      'Contenuto violento, estremista o dannoso';

  @override
  String get reportReasonSexualContent => 'Contenuto sessuale o per adulti';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nudità, pornografia o contenuto esplicito';

  @override
  String get reportReasonCopyright => 'Violazione del copyright';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Uso non autorizzato di proprietà intellettuale';

  @override
  String get reportReasonFalseInfo => 'Informazioni false';

  @override
  String get reportReasonFalseInfoSubtitle => 'Affermazioni fuorvianti o false';

  @override
  String get reportReasonChildSafety => 'Violazione della sicurezza dei minori';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Preoccupazioni generali sulla sicurezza dei minori';

  @override
  String get reportReasonCsam => 'Abuso sessuale su minori';

  @override
  String get reportReasonCsamSubtitle =>
      'Contenuti che raffigurano abusi sessuali su minori';

  @override
  String get reportReasonUnderageUser =>
      'L\'utente sembra avere meno di 16 anni';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Il titolare dell\'account sembra essere minorenne';

  @override
  String get reportReasonAiGenerated => 'Contenuto generato da IA';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Contenuto sospettato di essere generato dall\'IA';

  @override
  String get reportReasonOther => 'Altra violazione delle policy';

  @override
  String get reportReasonOtherSubtitle => 'Violazioni non elencate sopra';

  @override
  String get reportFailed => 'Impossibile segnalare il contenuto. Riprova.';

  @override
  String get reportReceivedTitle => 'Segnalazione salvata';

  @override
  String get reportReceivedThankYou =>
      'Grazie per aiutarci a mantenere Divine sicuro.';

  @override
  String get reportReceivedReviewNotice =>
      'La invieremo automaticamente quando avrai una connessione. Il nostro team esaminerà la tua segnalazione e prenderà i provvedimenti del caso. Potresti ricevere aggiornamenti tramite messaggio diretto.';

  @override
  String get reportContactModeration => 'Scrivi al team di moderazione';

  @override
  String get reportLearnMoreAt => 'Scopri di più su';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Chiudi';

  @override
  String listVideoCount(int count) {
    return '$count video';
  }

  @override
  String listByAuthor(String name) {
    return 'di $name';
  }

  @override
  String get listDone => 'Fatto';

  @override
  String get listErrorLoading => 'Errore nel caricamento delle liste';

  @override
  String get listCreateNewList => 'Crea nuova lista';

  @override
  String get listTypeSheetTitle => 'Nuova lista';

  @override
  String get listTypeVideoList => 'Lista di video';

  @override
  String get listTypePeopleList => 'Lista di persone';

  @override
  String get listNewPeopleList => 'Nuova lista persone';

  @override
  String get listNameLabel => 'Nome lista';

  @override
  String get listDescriptionLabel => 'Descrizione (opzionale)';

  @override
  String get listPrivateListSubtitle =>
      'I video restano privati. Nome, descrizione, tag e copertina restano visibili.';

  @override
  String get listVisibilityPublic => 'Pubblica';

  @override
  String get listVisibilityPrivate => 'Privata';

  @override
  String get profileListsEmpty =>
      'Ancora nessuna lista. Creane una per i loop che vuoi tenere insieme.';

  @override
  String get seriesCoverLabel => 'Copertina';

  @override
  String get seriesCoverPickerTitle => 'Scegli una copertina';

  @override
  String get seriesEditInfoAction => 'Modifica info della serie';

  @override
  String get seriesNameLabel => 'Nome serie';

  @override
  String get seriesMakePublicSubtitle => 'Lascia che altri vedano questa serie';

  @override
  String get seriesSaveVideoAction => 'Salva come un unico video';

  @override
  String get seriesSaveVideoBody =>
      'Tutti i tuoi episodi di seguito, in un unico video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Al momento sono disponibili solo $available episodi su $total. Gli altri non saranno nel video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Download degli episodi: $done di $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Unione dei tuoi episodi';

  @override
  String get seriesSaveVideoKeepOpen => 'Tieni aperto Divine fino alla fine.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Impossibile scaricare tutti gli episodi. Controlla la connessione e riprova.';

  @override
  String get seriesSaveVideoFailed =>
      'Impossibile salvare la tua serie come un unico video. Riprova.';

  @override
  String get seriesEditVideoAction => 'Modifica prima di salvare';

  @override
  String get seriesEditVideoPreparing => 'Preparazione dei tuoi episodi';

  @override
  String get seriesEditVideoFailed =>
      'Impossibile aprire la tua serie nell’editor. Riprova.';

  @override
  String get seriesDeleteAction => 'Elimina serie';

  @override
  String get seriesDeleteConfirmTitle => 'Eliminare la serie?';

  @override
  String get seriesDeleteConfirmBody =>
      'Questo rimuove la serie dai relay. I video nella serie non verranno eliminati.';

  @override
  String get seriesDeleteFailed => 'Impossibile eliminare la serie';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Quando salvi, la copertina che hai scelto viene rimossa. Solo tu puoi vedere l’elenco degli episodi. Nome, descrizione e tag restano visibili.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Quando salvi, la copertina che hai scelto viene rimossa. L’elenco degli episodi viene cifrato così puoi vederlo solo tu. Nome, descrizione e tag restano visibili, e le copie già condivise possono rimanere.';

  @override
  String get seriesEditTitle => 'Modifica serie';

  @override
  String get listEditTitle => 'Modifica lista';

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
  String get listShareButton => 'Condividi';

  @override
  String get listManageButton => 'Gestisci';

  @override
  String get peopleListsManagePeopleButton => 'Gestisci persone';

  @override
  String get listShareFailed =>
      'Impossibile condividere questa lista. Riprova.';

  @override
  String get listSave => 'Salva';

  @override
  String get listContinue => 'Continua';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Impossibile aggiornare questa lista. Riprova.';

  @override
  String get listMakePrivateTitle => 'Rendere privata questa lista?';

  @override
  String get listMakePrivateWarning =>
      'I video vengono cifrati, così puoi vederli solo tu. Nome, descrizione, tag e copertina restano visibili, e le copie già condivise possono rimanere.';

  @override
  String get listMakePublicTitle => 'Rendere pubblica questa lista?';

  @override
  String get listMakePublicWarning =>
      'Chiunque abbia il link può vedere questa lista e i suoi video.';

  @override
  String listShareSubject(String name) {
    return '$name su Divine';
  }

  @override
  String get listCreate => 'Crea';

  @override
  String get listCreateFailed => 'Impossibile creare la lista';

  @override
  String get keyManagementTitle => 'Chiavi Nostr';

  @override
  String get keyManagementWhatAreKeys => 'Cosa sono le chiavi Nostr?';

  @override
  String get keyManagementExplanation =>
      'La tua identità Nostr è una coppia di chiavi crittografiche:\n\n• La tua chiave pubblica (npub) è come il tuo nome utente - condividila liberamente\n• La tua chiave privata (nsec) è come la tua password - tienila segreta!\n\nLa tua nsec ti permette di accedere al tuo account su qualsiasi app Nostr.';

  @override
  String get keyManagementImportTitle => 'Importa chiave esistente';

  @override
  String get keyManagementImportSubtitle =>
      'Hai già un account Nostr? Incolla la tua chiave privata (nsec) per accedervi qui.';

  @override
  String get keyManagementImportButton => 'Importa chiave';

  @override
  String get keyManagementImportWarning =>
      'Questo sostituirà la tua chiave attuale!';

  @override
  String get keyManagementBackupTitle => 'Fai il backup della tua chiave';

  @override
  String get keyManagementBackupSubtitle =>
      'Salva la tua chiave privata (nsec) per usare il tuo account in altre app Nostr.';

  @override
  String get keyManagementCopyNsec => 'Copia la mia chiave privata (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Non condividere mai la tua nsec con nessuno!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'La tua chiave è sul servizio di accesso di Divine, non su questo dispositivo. Conferma la password e la recuperiamo per te.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'La tua chiave è conservata dal servizio di accesso di Divine. Inserisci la password del tuo account e la recuperiamo.';

  @override
  String get keyManagementKeycastCopyKey => 'Copia la chiave';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Il tuo dispositivo ha bloccato la copia, quindi la tua chiave non è arrivata negli appunti.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'La password non corrisponde. Riprova.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Troppi tentativi. Chiudi e ricomincia.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Troppe richieste della chiave. Aspetta qualche minuto e riprova.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'La tua sessione è scaduta. Accedi di nuovo per copiare la chiave.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Verifica il tuo indirizzo email prima di copiare la chiave.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine gestisce le chiavi di questo account, quindi non possono essere copiate qui.';

  @override
  String get keyManagementKeycastNoKey =>
      'Non c\'è nessuna chiave registrata per questo account.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Non è stato possibile raggiungere il servizio di accesso. Riprova.';

  @override
  String get keyManagementRestrictedTitle =>
      'Le tue chiavi sono gestite da Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Per tenere al sicuro il tuo account, il backup della chiave e l\'importazione di un\'altra chiave non sono disponibili qui.';

  @override
  String get keyManagementPasteKey => 'Incolla la tua chiave privata';

  @override
  String get keyManagementInvalidFormat =>
      'Formato chiave non valido. Deve iniziare con \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Importare questa chiave?';

  @override
  String get keyManagementConfirmImportBody =>
      'Questo sostituirà la tua identità attuale con quella importata.\n\nLa tua chiave attuale andrà persa a meno che tu non ne abbia fatto prima il backup.';

  @override
  String get keyManagementImportConfirm => 'Importa';

  @override
  String get keyManagementImportSuccess => 'Chiave importata con successo!';

  @override
  String get keyManagementImportFailed =>
      'Impossibile importare la chiave. Riprova.';

  @override
  String get keyManagementExportSuccess =>
      'Chiave privata copiata negli appunti!\n\nConservala in un posto sicuro.';

  @override
  String get keyManagementExportFailed =>
      'Impossibile esportare la chiave. Riprova.';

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
  String get keyManagementYourPublicKeyLabel => 'La tua chiave pubblica (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Copia chiave pubblica';

  @override
  String get keyManagementPublicKeyCopied => 'Chiave pubblica copiata';

  @override
  String get saveOriginalSavedToCameraRoll => 'Salvato nel rullino';

  @override
  String get saveOriginalShare => 'Condividi';

  @override
  String get saveOriginalDone => 'Fatto';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Accesso a Foto necessario';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Per salvare i video, consenti l\'accesso a Foto nelle Impostazioni.';

  @override
  String get saveOriginalOpenSettings => 'Apri impostazioni';

  @override
  String get saveOriginalNotNow => 'Non ora';

  @override
  String get saveOriginalDownloadFailed => 'Download fallito';

  @override
  String get saveOriginalDismiss => 'Ignora';

  @override
  String get saveOriginalDownloadingVideo => 'Download video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Salvataggio nel rullino';

  @override
  String get saveOriginalFetchingVideo => 'Recupero del video dalla rete...';

  @override
  String get saveOriginalSavingVideo =>
      'Salvataggio del video originale nel tuo rullino...';

  @override
  String get soundTitle => 'Audio';

  @override
  String get soundOriginalSound => 'Audio originale';

  @override
  String get soundSourceVideo => 'Video sorgente';

  @override
  String get soundNoVideosYet => 'Ancora nessun video';

  @override
  String get soundBeFirstToUse => 'Sii il primo a usare questo audio!';

  @override
  String get soundFailedToLoadVideos => 'Impossibile caricare i video';

  @override
  String get soundRetry => 'Riprova';

  @override
  String get soundVideosUnavailable => 'Video non disponibili';

  @override
  String get soundCouldNotLoadDetails =>
      'Impossibile caricare i dettagli del video';

  @override
  String get soundPreview => 'Anteprima';

  @override
  String get soundStop => 'Stop';

  @override
  String get soundUseSound => 'Usa audio';

  @override
  String get soundNoVideoCount => 'Ancora nessun video';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count video';
  }

  @override
  String get soundUnableToPreview =>
      'Impossibile ascoltare l\'anteprima - nessun audio disponibile';

  @override
  String get soundPreviewFailed =>
      'Impossibile riprodurre l\'anteprima. Riprova.';

  @override
  String get soundViewSource => 'Vedi sorgente';

  @override
  String get soundCreditEdited => 'modificato';

  @override
  String get soundCloseTooltip => 'Chiudi';

  @override
  String get legalTitle => 'Legale';

  @override
  String get legalTermsOfService => 'Termini di servizio';

  @override
  String get legalTermsOfServiceSubtitle => 'Termini e condizioni d\'uso';

  @override
  String get legalPrivacyPolicy => 'Informativa sulla privacy';

  @override
  String get legalPrivacyPolicySubtitle => 'Come gestiamo i tuoi dati';

  @override
  String get legalSafetyStandards => 'Standard di sicurezza';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Linee guida della community e sicurezza';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Politica su copyright e rimozioni';

  @override
  String get legalOpenSourceLicenses => 'Licenze open source';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Attribuzioni pacchetti di terze parti';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Impossibile aprire $pageName';
  }

  @override
  String get categoryAction => 'Azione';

  @override
  String get categoryAdventure => 'Avventura';

  @override
  String get categoryAnimals => 'Animali';

  @override
  String get categoryAnimation => 'Animazione';

  @override
  String get categoryArchitecture => 'Architettura';

  @override
  String get categoryArt => 'Arte';

  @override
  String get categoryAutomotive => 'Auto';

  @override
  String get categoryAwardShow => 'Premiazione';

  @override
  String get categoryAwards => 'Premi';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Basket';

  @override
  String get categoryBeauty => 'Bellezza';

  @override
  String get categoryBeverage => 'Bevande';

  @override
  String get categoryCars => 'Auto';

  @override
  String get categoryCelebration => 'Festa';

  @override
  String get categoryCelebrities => 'Celebrità';

  @override
  String get categoryCelebrity => 'Celebrità';

  @override
  String get categoryCityscape => 'Panorama urbano';

  @override
  String get categoryComedy => 'Commedia';

  @override
  String get categoryConcert => 'Concerto';

  @override
  String get categoryCooking => 'Cucina';

  @override
  String get categoryCostume => 'Costume';

  @override
  String get categoryCrafts => 'Fai da te';

  @override
  String get categoryCrime => 'Crimine';

  @override
  String get categoryCulture => 'Cultura';

  @override
  String get categoryDance => 'Danza';

  @override
  String get categoryDiy => 'Fai da te';

  @override
  String get categoryDrama => 'Drammatico';

  @override
  String get categoryEducation => 'Educazione';

  @override
  String get categoryEmotional => 'Emotivo';

  @override
  String get categoryEmotions => 'Emozioni';

  @override
  String get categoryEntertainment => 'Intrattenimento';

  @override
  String get categoryEvent => 'Evento';

  @override
  String get categoryFamily => 'Famiglia';

  @override
  String get categoryFans => 'Fan';

  @override
  String get categoryFantasy => 'Fantasy';

  @override
  String get categoryFashion => 'Moda';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Cibo';

  @override
  String get categoryFootball => 'Football';

  @override
  String get categoryFurniture => 'Arredamento';

  @override
  String get categoryGaming => 'Videogiochi';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Cura personale';

  @override
  String get categoryGuitar => 'Chitarra';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Salute';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Vacanze';

  @override
  String get categoryHome => 'Casa';

  @override
  String get categoryHomeImprovement => 'Ristrutturazione';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Ospedale';

  @override
  String get categoryHumor => 'Umorismo';

  @override
  String get categoryInteriorDesign => 'Interior design';

  @override
  String get categoryInterview => 'Intervista';

  @override
  String get categoryKids => 'Bambini';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryMagic => 'Magia';

  @override
  String get categoryMakeup => 'Trucco';

  @override
  String get categoryMedical => 'Medico';

  @override
  String get categoryMusic => 'Musica';

  @override
  String get categoryMystery => 'Mistero';

  @override
  String get categoryNature => 'Natura';

  @override
  String get categoryNews => 'Notizie';

  @override
  String get categoryOutdoor => 'Outdoor';

  @override
  String get categoryParty => 'Festa';

  @override
  String get categoryPeople => 'Persone';

  @override
  String get categoryPerformance => 'Performance';

  @override
  String get categoryPets => 'Animali domestici';

  @override
  String get categoryPolitics => 'Politica';

  @override
  String get categoryPrank => 'Scherzo';

  @override
  String get categoryPranks => 'Scherzi';

  @override
  String get categoryRealityShow => 'Reality';

  @override
  String get categoryRelationship => 'Relazione';

  @override
  String get categoryRelationships => 'Relazioni';

  @override
  String get categoryRomance => 'Romantico';

  @override
  String get categorySchool => 'Scuola';

  @override
  String get categoryScienceFiction => 'Fantascienza';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categorySkateboarding => 'Skateboard';

  @override
  String get categorySkincare => 'Cura della pelle';

  @override
  String get categorySoccer => 'Calcio';

  @override
  String get categorySocialGathering => 'Ritrovo';

  @override
  String get categorySocialMedia => 'Social media';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talk show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Tecnologia';

  @override
  String get categoryTelevision => 'Televisione';

  @override
  String get categoryToys => 'Giocattoli';

  @override
  String get categoryTransportation => 'Trasporti';

  @override
  String get categoryTravel => 'Viaggi';

  @override
  String get categoryUrban => 'Urbano';

  @override
  String get categoryViolence => 'Violenza';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Wrestling';

  @override
  String get profileSetupUploadStaged => 'Caricata — tocca Salva per applicare';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName bloccato/a';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName sbloccato/a';
  }

  @override
  String get inboxRemovedConversation => 'Conversazione rimossa';

  @override
  String get inboxRestorePausedTitle =>
      'Alcune chat non sono state ripristinate del tutto';

  @override
  String get conversationRestorePausedTitle =>
      'Questa chat non è stata ripristinata del tutto';

  @override
  String get inboxRestoreRetryAction => 'Riprova';

  @override
  String get inboxRestoringMessages => 'Ripristino dei messaggi…';

  @override
  String get inboxEmptyTitle => 'Ancora nessun messaggio';

  @override
  String get inboxEmptySubtitle => 'Il pulsante + non morde.';

  @override
  String get inboxLoadErrorTitle => 'I messaggi non si sono caricati';

  @override
  String get inboxLoadErrorSubtitle => 'Controlla la connessione e riprova.';

  @override
  String get inboxFilterAll => 'Tutti';

  @override
  String get inboxFilterUnread => 'Non letti';

  @override
  String get dmBlockedThreadTitle => 'Hai bloccato questo account';

  @override
  String get dmBlockedThreadBody =>
      'I messaggi restano qui così puoi leggerli o farne uno screenshot. Sblocca per rispondere.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Hai bloccato $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hai bloccato $count persone qui',
      many: 'Hai bloccato $count persone qui',
      one: 'Hai bloccato $count persona qui',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'I messaggi restano qui così puoi leggerli o farne uno screenshot. Per rispondere, sblocca dal profilo.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'I loro messaggi sono nascosti qui. Possono comunque vedere quello che invii.',
      many: 'I loro messaggi sono nascosti qui. Possono comunque vedere quello che invii.',
      one: 'I messaggi di questa persona sono nascosti qui. Può comunque vedere quello che invii.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avvia una nuova chat senza di loro',
      many: 'Avvia una nuova chat senza di loro',
      one: 'Nuova chat senza questa persona',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Messaggio nascosto';

  @override
  String get dmHiddenMessageShowAction => 'Mostra';

  @override
  String get dmUnresolvedThreadTitle =>
      'Impossibile caricare questa conversazione';

  @override
  String get dmUnresolvedThreadBody =>
      'Torna indietro e riaprila. Potrai rispondere non appena si carica.';

  @override
  String get inboxFilterBlocked => 'Bloccati';

  @override
  String get inboxBlockedEmptyTitle => 'Nessuna chat bloccata';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Gli account che blocchi compaiono qui.';

  @override
  String get inboxBlockedNoMessages => 'Nessun messaggio';

  @override
  String get inboxUnreadEmptyTitle => 'Sei in pari';

  @override
  String get inboxUnreadEmptySubtitle =>
      'Nessun messaggio non letto al momento.';

  @override
  String get inboxSearchHint => 'Cerca nei messaggi';

  @override
  String get inboxSupportRowTitle => 'Moderazione Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Bug, moderazione, questioni sull\'account: ti ascoltiamo.';

  @override
  String get inboxSearchEmptyTitle => 'Nessun risultato';

  @override
  String get inboxSearchEmptySubtitle =>
      'Prova con un altro nome o un\'altra parola.';

  @override
  String inboxActionReport(String displayName) {
    return 'Segnala $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Blocca $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Sblocca $displayName';
  }

  @override
  String get inboxActionRemove => 'Rimuovi conversazione';

  @override
  String get inboxRemoveConfirmTitle => 'Rimuovere la conversazione?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Questo rimuove la tua conversazione con $displayName dalla tua posta in arrivo. Se ti scrive di nuovo, inizia una nuova conversazione.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Rimuovi';

  @override
  String get inboxCollabInviteCardTitle => 'Invito a collaborare';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video senza titolo';

  @override
  String get clickableTextViewVideoLink => 'Guarda il video';

  @override
  String get messageExternalLinkDialogTitle => 'Aprire il link esterno?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Questo link porta a un sito esterno e potrebbe non essere sicuro:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Apri';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-pubblica';

  @override
  String get inboxCollabInviteNotMineButton => 'Non è mio';

  @override
  String get inboxCollabInvitePreviewTitle => 'Invito a co-pubblicare';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Invito a co-pubblicare da $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'La co-pubblicazione aggiunge questo video alla tua timeline come collaborazione.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Accettato';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignorato';

  @override
  String get inboxCollabInviteAcceptError => 'Impossibile accettare. Riprova.';

  @override
  String get inboxCollabInviteSentStatus => 'Invito inviato';

  @override
  String get inboxSharedVideoPreview => 'Ha condiviso un video';

  @override
  String get inboxFileMessageFile => 'File';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable =>
      'Divine non può ancora aprire questo contenuto.';

  @override
  String get inboxFilePreviewFile => 'Ha inviato un file';

  @override
  String get inboxFilePreviewPhoto => 'Ha inviato una foto';

  @override
  String get inboxFilePreviewVideo => 'Ha inviato un video';

  @override
  String get inboxFilePreviewAudio => 'Ha inviato un messaggio audio';

  @override
  String get inboxVoiceMessageLabel => 'Messaggio vocale';

  @override
  String get inboxVoiceMessagePlay => 'Riproduci messaggio vocale';

  @override
  String get inboxVoiceMessagePause => 'Metti in pausa il messaggio vocale';

  @override
  String get inboxVoiceMessageLoading => 'Caricamento del messaggio vocale';

  @override
  String get inboxVoiceMessagePosition => 'Posizione nel messaggio vocale';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position di $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Impossibile caricare questo messaggio vocale. Tocca riproduci per riprovare.';

  @override
  String get inboxVoiceMessageGone =>
      'Questo messaggio vocale non è più disponibile.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Questo messaggio vocale non può essere riprodotto qui.';

  @override
  String get inboxConversationCollabInvitePreview => 'Invito a collaborare';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Sei stato invitato a collaborare a $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Sei stato invitato a collaborare a un video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inviti a collaborare non sono stati inviati.',
      one: '1 invito a collaborare non è stato inviato.',
    );
    return 'Video pubblicato, ma $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Non siamo riusciti a capire con chi è questa conversazione. Riaprila dalla posta in arrivo.';

  @override
  String get dmSendBlockedMessage =>
      'Puoi scrivere solo agli account ufficiali Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Nessuno legge questa conversazione. Scrivi a Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage =>
      'Non è stato possibile eliminare per tutti.';

  @override
  String get dmDeleteRefusedDetails =>
      'Alcune persone potrebbero ancora vedere questo messaggio.';

  @override
  String get dmRetiredThreadClosedTitle => 'Questa conversazione è chiusa.';

  @override
  String get dmFormerModerationAccountName =>
      'Account di moderazione precedente';

  @override
  String get dmNoteToSelfName => 'Io';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Questo avviso di Divine Moderation non può essere rimosso.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Abbiamo spostato Divine Moderation su un nuovo account. Questo non lo legge più nessuno.';

  @override
  String get dmRetiredThreadOpenSupport => 'Scrivi a Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Impossibile inviare il messaggio';

  @override
  String get dmResendFailedMessage => 'Ancora impossibile inviare';

  @override
  String get dmSendFailedSubtitle =>
      'Invialo di nuovo ora, oppure smetti di provare.';

  @override
  String get dmSendFailedRetry => 'Riprova';

  @override
  String get dmSendPartialMessage =>
      'Inviato, ma non sincronizzato con gli altri tuoi dispositivi';

  @override
  String get dmConversationLoadError => 'Impossibile caricare i messaggi';

  @override
  String get dmConversationTyping => 'Sta scrivendo…';

  @override
  String get dmMessageInputHint => 'Scrivi qualcosa…';

  @override
  String get dmMessageBubbleSentHint => 'Messaggio inviato';

  @override
  String get dmMessageBubbleReceivedHint => 'Messaggio ricevuto';

  @override
  String get dmMessageBubbleLongPressHint => 'Azioni messaggio';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Invia di nuovo o elimina questo messaggio';

  @override
  String get dmMessageActionCopyText => 'Copia testo';

  @override
  String get dmMessageActionCopyVideoUrl => 'Copia URL del video';

  @override
  String get dmMessageActionDeleteForEveryone => 'Elimina per tutti';

  @override
  String get dmMessageActionReport => 'Segnala';

  @override
  String get dmMessageActionRetrySend => 'Invia di nuovo';

  @override
  String get dmMessageActionCancelSend => 'Smetti di provare';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Aggiungi una reazione emoji personalizzata';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Messaggio a $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Rispondi a te stesso…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Rispondi a questo reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Ha risposto alla tua domanda: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Hai risposto: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Rispondi con un video';

  @override
  String get dmReelReplyViewChat => 'Vedi chat';

  @override
  String get dmReelReplySentAnnouncement => 'Risposta inviata';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Hai reagito $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Invio non riuscito';

  @override
  String get dmReelReplyUnverified => 'Invio non confermato';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'La tua reazione: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name ha reagito con $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Invio della reazione: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Non è stato possibile inviare la tua reazione $emoji. Tocca due volte per riprovare';
  }

  @override
  String get dmReactionChipRetryAnnouncement =>
      'Nuovo tentativo per la reazione';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Completa la rimozione della reazione precedente prima di aggiungerne un\'altra.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reazioni';

  @override
  String get dmReactionsViewA11yLabel => 'Vedi chi ha reagito';

  @override
  String get dmReactionRemoveAction => 'Rimuovi';

  @override
  String get dmReactionRetryAction => 'Riprova';

  @override
  String get dmFormatBold => 'Grassetto';

  @override
  String get dmFormatItalic => 'Corsivo';

  @override
  String get dmFormatStrikethrough => 'Barrato';

  @override
  String get dmFormatCode => 'Codice';

  @override
  String get dmStatusFailed => 'Invio non riuscito';

  @override
  String get dmStatusNotSentToEveryone => 'Non inviato a tutti';

  @override
  String get dmStatusNotSent => 'Non inviato';

  @override
  String get inboxConversationActionsSheetLabel => 'Azioni conversazione';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Conversazione con $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Non letta, conversazione con $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Mostra le azioni della conversazione';

  @override
  String get exploreSearchHint => 'Cerca...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count video';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Impossibile aggiornare l\'abbonamento. Riprova.';

  @override
  String get curatedListEmptyTitle => 'Nessun video in questa lista';

  @override
  String get curatedListEmptySubtitle => 'Aggiungi qualche video per iniziare';

  @override
  String get curatedListLoadingVideos => 'Caricamento video...';

  @override
  String get curatedListFailedToLoad => 'Impossibile caricare la lista';

  @override
  String get curatedListVideoNotAvailable => 'Video non disponibile';

  @override
  String get curatedListActionsTooltip => 'Azioni lista';

  @override
  String get curatedListDeleteConfirmTitle => 'Eliminare la lista?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Questo rimuove la lista dai relay. I video nella lista non verranno eliminati.';

  @override
  String get curatedListDeletedSnack => 'Lista eliminata';

  @override
  String get curatedListDeleteFailed => 'Impossibile eliminare la lista';

  @override
  String get peopleListsActionsTooltip => 'Azioni lista';

  @override
  String get listDeleteAction => 'Elimina lista';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Eliminare la lista?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Questo rimuove la lista per tutti. Le persone al suo interno non verranno rimosse dai tuoi seguiti.';

  @override
  String get peopleListsDeleteFailed => 'Impossibile eliminare la lista';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonSomethingWentWrong => 'Qualcosa è andato storto';

  @override
  String get commonDelete => 'Elimina';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonBack => 'Indietro';

  @override
  String get commonReload => 'Ricarica';

  @override
  String get commonClose => 'Chiudi';

  @override
  String get commonNotNow => 'Non ora';

  @override
  String get commonLoading => 'Caricamento';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Impossibile aggiornare la copertina. Riprova.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement =>
      'Copertina aggiornata';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Pubblicare senza le credenziali di contenuto?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Non è stato possibile aggiungere le credenziali di contenuto a questo video. Rigenera per riprovare oppure pubblicalo così com’è.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Le credenziali di contenuto richiedono una connessione a internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Il servizio delle credenziali di contenuto non ha risposto. Non dipende dalla tua connessione.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Rigenera';

  @override
  String get videoMetadataC2paMissingSkip => 'Salta';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Nessuna credenziale di contenuto in questa versione';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Questa versione di Divine non può incorporare le credenziali di contenuto nei tuoi video. Puoi comunque pubblicarli come sempre.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Installa Divine da Zapstore o Google Play per aggiungere le credenziali di contenuto.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Installa Divine dall’App Store per aggiungere le credenziali di contenuto.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animazione non scaricata';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Non siamo riusciti a scaricare l’animazione di $names. Riprova o continua con la versione statica.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Usa la versione statica';

  @override
  String get videoMetadataLooksMissingTitle => 'Effetto non scaricato';

  @override
  String get videoMetadataLooksMissingBody =>
      'Non siamo riusciti a scaricare un effetto di questo video. Riprova o continua senza.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Continua senza effetto';

  @override
  String get videoMetadataGenerationFailed => 'Generazione non riuscita';

  @override
  String get videoMetadataTags => 'Tag';

  @override
  String get videoMetadataExpiration => 'Scadenza';

  @override
  String get videoMetadataExpirationNotExpire => 'Non scade';

  @override
  String get videoMetadataExpirationOneDay => '1 giorno';

  @override
  String get videoMetadataExpirationOneWeek => '1 settimana';

  @override
  String get videoMetadataExpirationOneMonth => '1 mese';

  @override
  String get videoMetadataExpirationOneYear => '1 anno';

  @override
  String get videoMetadataExpirationOneDecade => '1 decennio';

  @override
  String get videoMetadataContentWarnings => 'Avvisi sui contenuti';

  @override
  String get videoEditorStickers => 'Sticker';

  @override
  String get trendingTitle => 'Di tendenza';

  @override
  String get libraryDeleteConfirm => 'Elimina';

  @override
  String get libraryWebUnavailableHeadline => 'La libreria è nell’app mobile';

  @override
  String get libraryWebUnavailableDescription =>
      'Bozze e clip sono salvate sul dispositivo: apri Divine sul telefono per gestirle.';

  @override
  String get librarySeriesGuideTitle => 'Come funzionano le serie';

  @override
  String get librarySeriesIntro =>
      'Una serie raccoglie i tuoi video per permettere a chi li guarda di seguirli in ordine.';

  @override
  String get librarySeriesVisibility =>
      'Il nome e la descrizione della tua serie sono pubblici anche prima che tu aggiunga il primo episodio.';

  @override
  String get librarySeriesAddHelp =>
      'Scegli i video che hai già pubblicato nell’ordine in cui vuoi che vengano riprodotti. Se sposti un video in un’altra serie, viene rimosso dalla prima.';

  @override
  String get librarySeriesPostHelp =>
      'Scegli una serie in «Dettagli del post». Una bozza diventa un episodio solo quando la pubblichi.';

  @override
  String get librarySeriesManageHelp =>
      'Tocca una serie per modificarne i dettagli. Se rimuovi un episodio da una serie, il video resta sul tuo profilo.';

  @override
  String get librarySeriesOrderHelp =>
      'Trascina i sei puntini accanto a un episodio per spostarlo, poi tocca il segno di spunta per salvare le modifiche. Il primo video è l’episodio 1.';

  @override
  String get librarySeriesSignIn => 'Accedi per creare e gestire le serie.';

  @override
  String get librarySeriesEdit => 'Modifica serie';

  @override
  String get libraryNoDraftsForSeries => 'Nessuna bozza da aggiungere';

  @override
  String get librarySeriesAddDrafts => 'Aggiungi bozze';

  @override
  String get libraryTabDrafts => 'Bozze';

  @override
  String get libraryTabClips => 'Clip';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Da altri';

  @override
  String get libraryScheduledSectionTitle => 'Programmati';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Esce $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'In attesa del server';

  @override
  String get libraryScheduledBadgeFailed => 'Non è uscito';

  @override
  String get libraryScheduledBadgeUploading => 'Caricamento';

  @override
  String get libraryScheduledRemoteTitle =>
      'Programmato su un altro dispositivo';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Altre azioni per $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Cambia orario';

  @override
  String get libraryScheduledActionPublishNow => 'Pubblica ora';

  @override
  String get libraryScheduledActionRetry => 'Riprova';

  @override
  String get libraryScheduledActionCancel => 'Annulla la pubblicazione';

  @override
  String get libraryScheduledCancelTitle => 'Annullare questa pubblicazione?';

  @override
  String get libraryScheduledCancelMessage =>
      'Torna nelle tue bozze. Non viene pubblicato niente.';

  @override
  String get libraryScheduledCancelConfirm => 'Sì, annulla';

  @override
  String get libraryScheduledCancelKeep => 'Tienila';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Annullata. È di nuovo nelle tue bozze.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Spostata al nuovo orario.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Pubblicata.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Nuovo tentativo in corso.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Troppo tardi: quella è già uscita.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Relay irraggiungibile. Riprova tra poco.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Non ha funzionato. Riprova.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Elimina clip selezionate';

  @override
  String get libraryCloseSemanticLabel => 'Chiudi libreria';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Termina selezione clip';

  @override
  String get librarySelectClipsSemanticLabel => 'Seleziona clip';

  @override
  String get libraryGridSizeLabel => 'Dimensioni della griglia';

  @override
  String get libraryDisplayOptionsLabel => 'Ordinamento e dimensione griglia';

  @override
  String get libraryMoreActionsSemanticLabel => 'Altre azioni della libreria';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colonne',
      one: '1 colonna',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Seleziona';

  @override
  String get librarySortNewestCreation => 'Creazione più recente';

  @override
  String get librarySortOldestCreation => 'Creazione più vecchia';

  @override
  String get librarySortLongestClip => 'Clip più lungo';

  @override
  String get librarySortShortestClip => 'Clip più corto';

  @override
  String get librarySortSquareFirst => 'Prima i quadrati';

  @override
  String get librarySortVerticalFirst => 'Prima i verticali';

  @override
  String get libraryDeleteClipsWarning => 'Azione irreversibile.';

  @override
  String get libraryPreparingVideo => 'Preparazione video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Crea video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip',
      one: '1 clip',
    );
    return '$_temp0 salvati in $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount salvati, $failureCount non riusciti';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Impossibile salvare in $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Permesso negato per $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Aggiungi clip dalla tua galleria';

  @override
  String get libraryGalleryImportExplainerTitle => 'Recupera i tuoi clip';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Puoi recuperare solo i clip girati con la fotocamera di Divine. Prima li verifichiamo uno per uno con C2PA, così nei tuoi clip non finisce nient\'altro.';

  @override
  String get libraryGalleryImportExplainerButton => 'Scegli i clip';

  @override
  String get libraryGalleryImportTitle => 'Aggiungi dalla galleria';

  @override
  String get libraryGalleryImportItemWaiting => 'In attesa…';

  @override
  String get libraryGalleryImportItemChecking => 'Controllo in corso…';

  @override
  String get libraryGalleryImportItemAdded => 'Aggiunto ai tuoi clip';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'Già nei tuoi clip';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Impossibile confermare che sia stato girato con Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Impossibile controllare adesso. Riprova più tardi.';

  @override
  String get libraryGalleryImportDone => 'Fatto';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Salva i clip selezionati nella tua galleria';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clip sono stati salvati senza la loro prova, quindi non possono tornare tra i tuoi clip.',
      many:
          '$count clip sono stati salvati senza la loro prova, quindi non possono tornare tra i tuoi clip.',
      one: '1 clip è stato salvato senza la sua prova, quindi non può tornare tra i tuoi clip.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Dettagli';

  @override
  String get libraryGallerySaveWarningTitle => 'Salvati senza prova';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Dalla tua galleria possono tornare solo i clip con la prova che sono stati girati con Divine. Le copie di questi clip sono state salvate senza.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Non è stato possibile aggiungere la sua prova adesso, forse perché eri offline. Riprova per salvare una copia con la prova.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'I clip in stop motion sono fatti di foto, che non possono portare una prova.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Questa versione di Divine non può aggiungere la prova ai clip.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Questo clip non ha una prova, e Divine non può aggiungerla in seguito.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Salvato con la sua prova';

  @override
  String get libraryGallerySaveSigning => 'Aggiunta della prova ai tuoi clip…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Salvataggio del clip $current di $total…',
      many: 'Salvataggio del clip $current di $total…',
      one: 'Salvataggio del tuo clip…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip eliminati',
      one: '1 clip eliminato',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Annulla';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Eliminazione automatica tra $daysLeft giorni',
      one: 'Eliminazione automatica domani',
      zero: 'Eliminazione automatica oggi',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Impossibile caricare le bozze';

  @override
  String get libraryCouldNotLoadClips => 'Impossibile caricare le clip';

  @override
  String get libraryOpenErrorDescription =>
      'Qualcosa è andato storto aprendo la libreria. Riprova.';

  @override
  String get libraryNoDraftsYetTitle => 'Ancora nessuna bozza';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'I video salvati come bozza appariranno qui';

  @override
  String get libraryNoSavedClipsTitle => 'Ancora nessuna clip salvata';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Qui appariranno le clip di altre persone che salvi.';

  @override
  String get libraryNoClipsYetTitle => 'Ancora nessuna clip';

  @override
  String get libraryNoClipsYetSubtitle => 'Le clip registrate appariranno qui';

  @override
  String get libraryDraftDeletedSnackbar => 'Bozza eliminata';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'Eliminazione bozza non riuscita';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Bozza duplicata';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Duplicazione bozza non riuscita';

  @override
  String get libraryDraftInProgressBadge => 'In corso';

  @override
  String get libraryDraftActionPost => 'Pubblica';

  @override
  String get libraryDraftActionEdit => 'Modifica';

  @override
  String get libraryDraftActionDuplicate => 'Duplica';

  @override
  String get libraryDraftActionConvertToClip => 'Converti in clip';

  @override
  String get libraryDraftConvertingToClip => 'Conversione in clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Bozza convertita in clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Conversione bozza non riuscita';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Non è stato possibile preparare testo e sticker di questa bozza. Aprila nell’editor e riprova.';

  @override
  String get libraryDraftActionShare => 'Condividi bozza';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Inviare una bozza modificabile a $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Condividi le clip originali e la cronologia delle modifiche. Chi le riceve può vedere le parti tagliate, modificare la propria copia, pubblicarla o rimandartela.';

  @override
  String get libraryDraftShareFailed =>
      'Non è stato possibile inviare la bozza.';

  @override
  String get libraryDraftShareTooLarge =>
      'La bozza è troppo grande per essere inviata.';

  @override
  String get dmSharedDraft => 'Bozza condivisa';

  @override
  String get dmOpenDraft => 'Importa e modifica';

  @override
  String get dmDraftImportFailed => 'Non è stato possibile importare la bozza.';

  @override
  String get libraryDraftSent => 'Bozza inviata';

  @override
  String get libraryDraftActionDelete => 'Elimina bozza';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (copia $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Elimina bozza';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Vuoi eliminare \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Elimina clip';

  @override
  String get libraryDeleteClipMessage => 'Eliminare questa clip?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Prima finisce nel cestino, quindi puoi ancora ripristinarla.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Registra un video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Clip video, $duration secondi';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Archiviato. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Non ancora nella tua galleria. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Nella tua galleria senza credenziali di contenuto. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Clip in stop-motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Selezionato, numero $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Non selezionato';

  @override
  String get videoClipSemanticHintDisabled => 'Disabilitato';

  @override
  String get videoClipSemanticHintSelect => 'Tocca per selezionare';

  @override
  String get videoClipSemanticHintDeselect => 'Tocca per deselezionare';

  @override
  String get videoClipSemanticHintPreview => 'Tocca per l\'anteprima';

  @override
  String get routerInvalidCreator => 'Creatore non valido';

  @override
  String get routerInvalidHashtagRoute => 'Percorso hashtag non valido';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Impossibile caricare i video';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Nessun video in questa categoria';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Opzioni di ordinamento categoria';

  @override
  String get categoryGallerySortHot => 'Popolari';

  @override
  String get categoryGallerySortNew => 'Nuovi';

  @override
  String get categoryGallerySortClassic => 'Classici';

  @override
  String get categoryGallerySortForYou => 'Per te';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Impossibile caricare le categorie';

  @override
  String get categoriesNoCategoriesAvailable => 'Nessuna categoria disponibile';

  @override
  String get notificationsEmptyTitle => 'Ancora nessuna attività';

  @override
  String get notificationsEmptySubtitle =>
      'Quando le persone interagiranno con i tuoi contenuti, lo vedrai qui';

  @override
  String get appsPermissionsTitle => 'Permessi delle integrazioni';

  @override
  String get appsPermissionsRevoke => 'Revoca';

  @override
  String get appsPermissionsEmptyTitle =>
      'Nessun permesso di integrazione salvato';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Le integrazioni approvate appariranno qui dopo che ricorderai un\'autorizzazione di accesso.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName chiede la tua approvazione';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Questa app sta chiedendo accesso tramite la sandbox verificata di Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Origine';

  @override
  String get nostrAppPermissionMethod => 'Metodo';

  @override
  String get nostrAppPermissionCapability => 'Capacità';

  @override
  String get nostrAppPermissionEventKind => 'Tipo di evento';

  @override
  String get nostrAppPermissionAllow => 'Consenti';

  @override
  String get appsDetailDefaultTitle => 'App integrata';

  @override
  String get appsDetailNotFoundTitle => 'Integrazione non trovata';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Questa integrazione approvata non è più disponibile in Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Come funziona';

  @override
  String get appsDetailHowItWorksBody =>
      'Questa è un\'app di terze parti approvata che funziona all\'interno di Divine. Divine concede solo funzionalità verificate per questa integrazione e blocca la navigazione al di fuori delle sue origini approvate.';

  @override
  String get appsDetailAboutTitle => 'Informazioni';

  @override
  String get appsDetailPrimaryOriginTitle => 'Origine primaria';

  @override
  String get appsDetailApprovedOriginsTitle => 'Origini approvate';

  @override
  String get appsDetailCapabilitiesTitle => 'Funzionalità disponibili';

  @override
  String get appsDetailAskBeforeTitle => 'Chiedi prima';

  @override
  String get appsDetailOpenButton => 'Apri integrazione';

  @override
  String get appsDetailNoneDeclared => 'Nessuna dichiarata ancora';

  @override
  String get appsDirectoryTitle => 'App integrate';

  @override
  String get appsDirectoryIntroTitle => 'App di terze parti approvate';

  @override
  String get appsDirectoryIntroBody =>
      'App di terze parti approvate che funzionano all\'interno di Divine';

  @override
  String get appsDirectoryErrorTitle => 'Impossibile caricare le app integrate';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Tira per riprovare a caricare le integrazioni approvate.';

  @override
  String get appsDirectoryEmptyTitle => 'Ancora nessuna integrazione approvata';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Le app di terze parti approvate appariranno qui man mano che Divine le aggiunge.';

  @override
  String get appsDirectoryRefresh => 'Aggiorna';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Le app integrate funzionano su Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Per ora le integrazioni approvate sono disponibili solo su mobile.';

  @override
  String get appsSandboxUnavailableTitle => 'Integrazione non disponibile';

  @override
  String get appsSandboxUnavailableBody =>
      'Apri le integrazioni approvate dalla scheda App integrate così Divine può applicare la giusta policy di accesso.';

  @override
  String get appsSandboxLoadingTitle => 'Caricamento integrazione';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Verifica dell\'integrazione approvata prima dell\'avvio.';

  @override
  String get appsSandboxBlockedTitle => 'Bloccato per sicurezza';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Questa integrazione ha tentato di uscire dalla sua origine approvata.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Link al post copiato negli appunti';

  @override
  String get shareCopiedEventJson =>
      'JSON dell\'evento Nostr copiato negli appunti';

  @override
  String get shareCopiedEventId =>
      'ID dell\'evento Nostr copiato negli appunti';

  @override
  String get authHeroTaglineAuthentic => 'Momenti autentici.';

  @override
  String get authHeroTaglineHuman => 'Creatività umana.';

  @override
  String get keyImportFailedToImport =>
      'Impossibile importare la chiave o connettersi al bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL bunker non valido';

  @override
  String get keyImportInvalidFormat =>
      'Formato non valido. Usa nsec..., hex, ncryptsec1... o bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Formato nsec non valido. Deve avere 63 caratteri';

  @override
  String get keyImportKeyFieldLabel => 'Chiave privata o URL bunker';

  @override
  String get keyImportKeyRequired =>
      'Inserisci la tua chiave privata o l\'URL bunker';

  @override
  String get keyImportPasswordRequired =>
      'Inserisci la password per questa chiave crittografata';

  @override
  String get keyImportSecurityWarningBody =>
      'Non condividere mai la tua chiave privata con nessuno. Questa chiave dà pieno accesso alla tua identità Nostr.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Tieni al sicuro la tua chiave privata!';

  @override
  String get keyImportSubtitle =>
      'Importa la tua identità Nostr esistente usando la tua chiave privata o un URL bunker.';

  @override
  String get keyImportTitle => 'Importa la tua\nidentità Nostr';

  @override
  String get commentAuthorYouIndicator => 'Tu';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Visualizza il profilo di $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Elimina commento';

  @override
  String get commentOptionsEditSemanticLabel => 'Modifica commento';

  @override
  String get commentOptionsFlagContentLabel => 'Segnala contenuto';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'Segnala questo contenuto';

  @override
  String get commentOptionsTitle => 'Opzioni';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Stiamo ancora importando i vecchi commenti dall\'archivio. Non sono ancora pronti.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Modifica in corso';

  @override
  String get commentsInputSemanticHint => 'Aggiungi un commento';

  @override
  String get commentsInputSemanticHintEdit => 'Modifica commento';

  @override
  String get commentsInputSemanticHintReply => 'Aggiungi una risposta';

  @override
  String get commentsInputSemanticLabel => 'Campo commento';

  @override
  String get commentsInputSemanticLabelEdit => 'Campo di modifica';

  @override
  String get commentsInputSemanticLabelReply => 'Campo risposta';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Visualizza il profilo di $displayName';
  }

  @override
  String get classicsEmptyDescription =>
      'L\'archivio dei Classici è in caricamento';

  @override
  String get classicsEmptyTitle => 'Nessun Classico trovato';

  @override
  String get classicsErrorTitle => 'Impossibile caricare i Classici';

  @override
  String get classicsUnavailableDescription =>
      'I Classici sono disponibili solo quando sei connesso ai relay Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Passa a un relay abilitato per Funnelcake nelle Impostazioni per accedere all\'archivio dei Classici.';

  @override
  String get classicsUnavailableTitle => 'Classici non disponibili';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Sii il primo a pubblicare un video con questo hashtag!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Nessun video trovato per #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle =>
      'Potrebbe richiedere qualche istante';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Caricamento dei video su #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Aggiungi hashtag... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'Torna più tardi per nuovi contenuti';

  @override
  String get newDivinersTabEmptyTitle => 'Nessun video in Nuovi Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Nessun video in Recenti';

  @override
  String get popularVideosContextTitle => 'Video popolari';

  @override
  String get popularVideosEmptySubtitle =>
      'Torna più tardi per nuovi contenuti';

  @override
  String get popularVideosEmptyTitle => 'Nessun video in Video popolari';

  @override
  String get popularVideosErrorTitle =>
      'Impossibile caricare i video di tendenza';

  @override
  String get popularVideosFeedSourceLabel => 'Fonte del feed popolare';

  @override
  String get trendingHashtagsLoading => 'Caricamento hashtag...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Visualizza i video con il tag $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Autore del video: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Descrizione del video: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'La visione di Divine è offrirti una vera scelta algoritmica. Invece di essere vincolato a un unico algoritmo a scatola nera, potrai scegliere tra diversi approcci di raccomandazione:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Timeline cronologica dai creator che segui';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Questo ti mette al controllo della tua attenzione invece di lasciarla alla piattaforma. Dovresti sapere come viene curato il tuo feed e avere il potere di cambiarlo quando vuoi.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Feed personalizzati creati dalla community per temi come musica, comicità o arte';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Feed \"Per te\" personalizzato';

  @override
  String get forYouAlgorithmChoiceTitle => 'Il tuo algoritmo, la tua scelta';

  @override
  String get forYouAlgorithmChoiceTrending =>
      'Contenuti di tendenza e popolari';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Segnale forte: eri abbastanza coinvolto da rispondere';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine presta attenzione a come interagisci con i contenuti per capire cosa ti piace. Ogni volta che guardi un video, gli dai una reazione, lasci un commento o lo ripubblichi, il sistema ne prende nota.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Come funziona';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Azioni diverse segnalano diversi livelli di interesse:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Se non hai ancora costruito una cronologia di visualizzazione, ti mostriamo un mix di ciò che è attualmente popolare e di tendenza insieme ai caricamenti recenti. Questo ti offre un ottimo punto di partenza per esplorare.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Man mano che guardi, metti mi piace e interagisci con i contenuti, le raccomandazioni diventano gradualmente più personalizzate. Col tempo, il tuo feed Per te fa emergere video di creator che forse non avresti mai scoperto da solo.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Nuovo su Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Stiamo costruendo un sistema aperto in cui gli sviluppatori possono implementare i propri algoritmi e tu puoi scegliere quali usare, o rinunciare del tutto.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open source e trasparente';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Segnale medio: un modo rapido per mostrare apprezzamento';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reazioni';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Segnale più forte: condividere con i tuoi follower è un endorsement potente';

  @override
  String get forYouAlgorithmSubtitle =>
      'Basato su Gorse, un motore di raccomandazione open source';

  @override
  String get forYouAlgorithmTitle => 'L\'algoritmo di Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Segnale leggero: indica un interesse di base';

  @override
  String get forYouEmptyDescription =>
      'Guarda e metti mi piace ad alcuni video per ricevere raccomandazioni personalizzate.';

  @override
  String get forYouEmptyTitle => 'Ancora nessuna raccomandazione';

  @override
  String get forYouErrorTitle => 'Impossibile caricare le raccomandazioni';

  @override
  String get forYouUnavailableDescription =>
      'Le raccomandazioni personalizzate richiedono la connessione a Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Per te non disponibile';

  @override
  String get inboxConversationOptionsLabel => 'Opzioni';

  @override
  String get inboxConversationViewProfileButton => 'Visualizza profilo';

  @override
  String get inboxMessageRequestsEmpty => 'Nessuna richiesta di messaggio';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Richieste di messaggio, $count non lette',
      many: 'Richieste di messaggio, $count non lette',
      one: 'Richieste di messaggio, $count non letta',
      zero: 'Richieste di messaggio',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Richieste di messaggio';

  @override
  String get inboxMessagesTab => 'Messaggi';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Richiesta di messaggio di $displayName';
  }

  @override
  String get inboxRequestTileSubtitle =>
      'Ha inviato una richiesta di messaggio';

  @override
  String get inboxRequestsMarkAllRead => 'Segna tutte le richieste come lette';

  @override
  String get inboxRequestsRemoveAll => 'Rimuovi tutte le richieste';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Rifiuta e rimuovi';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Richiesta di $displayName rifiutata';
  }

  @override
  String get messageRequestLoadFailed =>
      'Non è stato possibile caricare questa richiesta.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count follower';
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
      other: '$count messaggi',
      one: '1 messaggio',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Visualizza messaggi';

  @override
  String get messageRequestViewProfileButton => 'Visualizza profilo';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName vuole scriverti, ha inviato $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Questo gruppo vuole scriverti, hanno inviato $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'In questo gruppo';

  @override
  String get deleteAccountAccountChanged =>
      'Hai cambiato account, quindi non è stato eliminato nulla. Riapri l\'eliminazione per l\'account che vuoi rimuovere.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Per confermare, digita:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Per confermare, digita il tuo nome utente:';

  @override
  String get deleteAccountConfirmationHint => 'Digita DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Digita il tuo nome utente';

  @override
  String get deleteAccountDeleteAllContentButton => 'Elimina tutti i contenuti';

  @override
  String get accountDeletionRecoveryTitle => 'Eliminazione del tuo account';

  @override
  String get accountDeletionRecoveryBody =>
      'Non siamo riusciti a completare l\'eliminazione del tuo account. Il tuo nome utente è riservato a te e può ancora essere ripristinato.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Ripristina il mio nome utente';

  @override
  String get accountDeletionProcessingBody =>
      'L\'eliminazione del tuo account può richiedere fino a un giorno. Puoi chiudere l\'app o usare un altro account mentre terminiamo.';

  @override
  String get accountDeletionOverdueBody =>
      'L\'eliminazione del tuo account sta richiedendo più tempo del previsto. Contatta l\'assistenza e la completeremo noi.';

  @override
  String get accountDeletionOtherAccountPending =>
      'L\'eliminazione di un altro account è ancora in corso su questo dispositivo. Attendi che termini prima di eliminare questo account.';

  @override
  String get accountDeletionCancellingBody =>
      'Stiamo annullando la tua eliminazione. Controlla di nuovo prima di uscire da questa schermata.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Non siamo ancora riusciti a ripristinare il tuo nome utente. Controlla la connessione e riprova.';

  @override
  String get accountDeletionUsernameRestored =>
      'Il tuo nome utente è stato ripristinato. Il tuo account non è stato eliminato.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Non siamo riusciti a controllare lo stato dell\'eliminazione. Controlla la connessione e riprova.';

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
      'L\'eliminazione dell\'account non è disponibile al momento. Non è stato eliminato nulla.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Non siamo riusciti a completare l\'eliminazione del tuo account. Riprova.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Conferma finale';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Richieste di eliminazione inviate, ma le tue chiavi potrebbero non essere state rimosse completamente da questo dispositivo. Vai su Impostazioni → Chiavi Nostr → Rimuovi chiavi per riprovare.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Richieste di eliminazione inviate e sei disconnesso, ma non è stato possibile rimuovere alcuni dati locali da questo dispositivo.';

  @override
  String get deleteAccountPreparingDeletion =>
      'Preparazione dell\'eliminazione...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total eventi';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Questo rimuove l\'accesso locale per questo account da questo dispositivo. Non eliminerà il tuo account Divine né la tua identità Nostr.\n\nLe tue bozze e i tuoi clip restano salvati su questo dispositivo per questo account. Se questo è il tuo ultimo account locale, tornerai alla schermata di accesso.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Rimuovi dal dispositivo';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Rimuovere questo account da questo dispositivo?';

  @override
  String get deleteAccountReauthRequired =>
      'Accedi di nuovo per eliminare il tuo account. Non è stato ancora eliminato nulla.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Le richieste di eliminazione dei tuoi post sono state inviate, ma non siamo riusciti a completare l\'eliminazione del tuo account. Riprova tra poco.';

  @override
  String get deleteAccountSuccess =>
      'Il tuo account Divine è stato eliminato. Sono state inviate richieste di eliminazione per i tuoi post su Nostr, ma alcuni relay, client o cache potrebbero conservarne delle copie.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Eliminazione dell\'account richiesta. Per alcuni post esistenti non è stato possibile confermare l\'eliminazione singolarmente.';

  @override
  String get deleteAccountWarningBody =>
      'Questo invia richieste di eliminazione per il tuo account e i tuoi contenuti, elimina il tuo account Divine quando possibile e ti disconnette su questo dispositivo. Alcuni relay, client e indici di ricerca potrebbero conservare copie. Gli altri dispositivi con l\'accesso effettuato restano attivi finché non rimuovi le chiavi lì. Le bozze e i clip salvati su questo dispositivo per questo account vengono eliminati.';

  @override
  String get findPeopleNoContacts =>
      'Nessun contatto trovato.\nInizia a seguire persone per vederle qui.';

  @override
  String get geoBlockedCityLabel => 'Città';

  @override
  String get geoBlockedCountryLabel => 'Paese';

  @override
  String get geoBlockedDefaultReason =>
      'Questo servizio non è disponibile nella tua regione a causa delle normative locali.';

  @override
  String get geoBlockedLegalNotice =>
      'Rispettiamo le tue leggi e normative locali. Questa restrizione si basa sulla posizione del tuo indirizzo IP.';

  @override
  String get geoBlockedRegionLabel => 'Regione';

  @override
  String get geoBlockedTitle => 'Servizio non disponibile';

  @override
  String get uploadFailureSheetRetryingSnackbar =>
      'Nuovo tentativo di caricamento…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Salva nelle bozze';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Salvato nelle bozze';

  @override
  String get uploadFailureSheetTitle => 'Caricamento fallito';

  @override
  String get uploadFailureSheetTryAgainButton => 'Riprova';

  @override
  String get videoEditorAudioImportAudio => 'Importa audio';

  @override
  String get videoEditorAudioImportFailed => 'Importazione audio fallita.';

  @override
  String get publishErrorNotSignedIn => 'Accedi per pubblicare i video.';

  @override
  String get publishErrorNoRetry => 'Nessun caricamento da riprovare.';

  @override
  String get publishErrorNoInternet =>
      'Nessuna connessione a internet. Controlla il Wi-Fi o i dati mobili e riprova.';

  @override
  String get publishErrorServerUnreachable =>
      'Impossibile raggiungere il server. Riprova tra un attimo.';

  @override
  String get publishErrorTimeout =>
      'Il caricamento è scaduto. Prova con una connessione più stabile o un video più piccolo.';

  @override
  String get publishErrorTls =>
      'Connessione sicura non riuscita. Controlla la rete: il Wi-Fi pubblico può bloccare i caricamenti.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Il server multimediale ($serverName) non è disponibile. Puoi sceglierne un altro nelle impostazioni.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Il file video è troppo grande per il server. Prova a tagliarlo o ad abbassare la qualità.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Il server multimediale ($serverName) ha avuto un errore interno. Puoi sceglierne un altro nelle impostazioni.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Il server multimediale ($serverName) è temporaneamente fuori uso. Riprova tra poco o scegline un altro nelle impostazioni.';
  }

  @override
  String get publishErrorForbidden =>
      'Non hai i permessi per caricare su questo server.';

  @override
  String get publishErrorFileNotFound =>
      'Impossibile trovare il file video. Potrebbe essere stato eliminato. Registra di nuovo e riprova.';

  @override
  String get publishErrorLowStorage =>
      'Spazio insufficiente sul dispositivo. Libera un po\' di spazio e riprova.';

  @override
  String get publishErrorThumbnailFailed =>
      'Il video è stato caricato, ma non è stato possibile preparare la miniatura. Riprova.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Il video è stato caricato, ma non è stato possibile pubblicare il post. Controlla le impostazioni dei relay e riprova.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Il video è stato caricato, ma il suo audio non è autorizzato al riutilizzo. Scegli un altro audio per pubblicare.';

  @override
  String get publishErrorInterrupted =>
      'Questo caricamento è stato interrotto. Vuoi riprovare?';

  @override
  String get publishErrorAccountChanged =>
      'Questo video appartiene a un altro account. Torna su quell\'account per pubblicarlo.';

  @override
  String get publishErrorScheduleRejected =>
      'Il relay non è riuscito a tenere questo post per dopo. Scegli un altro orario o pubblicalo ora.';

  @override
  String get publishErrorGeneric => 'Qualcosa è andato storto. Riprova.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Questo episodio è online, ma non è ancora nella tua serie. Riprova per aggiungerlo.';

  @override
  String get publishErrorRateLimited =>
      'Troppi caricamenti in questo momento. Aspetta un attimo e riprova.';

  @override
  String get publishErrorUploadSessionExpired =>
      'La sessione di caricamento è scaduta. Riprova.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine non ha il permesso di caricare. Controlla i permessi dell\'app nelle impostazioni e riprova.';

  @override
  String get publishErrorOutOfMemory =>
      'Memoria insufficiente sul dispositivo. Chiudi alcune app e riprova.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Non è stato possibile preparare testo e sticker di questa bozza. Aprila nell’editor e ripubblica.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Il tuo account non può pubblicare uno sticker con domanda, perché le risposte arrivano come messaggi privati. Rimuovilo e poi pubblica di nuovo.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Il tuo account non può pubblicare uno sticker evento. Rimuovilo e poi pubblica di nuovo.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Il tuo dispositivo non riesce a esportare così tante clip staccate insieme. Rimettine alcune nella timeline e riprova.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Il tuo dispositivo non riesce a esportare così tante clip staccate insieme. Apri la bozza nell’editor, rimettine alcune nella timeline e ripubblica.';

  @override
  String get publishErrorUnknownServer => 'Server sconosciuto';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtro: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Nessun risultato trovato per \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Visualizza i video con il tag $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Audio: $soundName di $creatorName. Tocca per vedere i dettagli dell\'audio.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Audio originale di $creatorName. Tocca per usare questo audio.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Audio: $soundName di $creatorName. Tocca per vedere i dettagli.';
  }

  @override
  String get soundDetailLoadError => 'Impossibile caricare l\'audio. Riprova.';

  @override
  String get soundDetailNotFoundMessage => 'Impossibile trovare questo audio';

  @override
  String get soundDetailNotFoundTitle => 'Audio non trovato';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loop';
  }

  @override
  String get originalSoundUnavailableBody =>
      'L\'audio di questo video non è disponibile separatamente.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Audio originale - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Questa persona ha pubblicato un Vine originale che Divine ha trovato nell\'archivio. Non è un badge di verifica dell\'account.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Spunta del profilo';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine assegna questa spunta agli account del team. È separato da NIP-05, dai link di account verificati e dallo status OG Viner.';

  @override
  String get unfollowConfirmButton => 'Smetti di seguire';

  @override
  String get videoClipSaveFailed => 'Impossibile salvare il clip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Salva in $destination';
  }

  @override
  String get videoClipDelete => 'Elimina clip';

  @override
  String get bugReportSendReport => 'Invia segnalazione';

  @override
  String get supportSubjectRequiredLabel => 'Oggetto *';

  @override
  String get supportPublicSubmissionTitle => 'Post pubblico su GitHub';

  @override
  String get supportPublicSubmissionMessage =>
      'Quello che scrivi qui, insieme a informazioni di base sul dispositivo come il modello del telefono e la versione dell\'app, verrà pubblicato su GitHub così il team potrà lavorare sui problemi nei nostri repository pubblici. Il tuo account e i log diagnostici dell\'app restano privati presso il nostro team di supporto. Non includere nulla che non vorresti rendere pubblico.';

  @override
  String get supportRequiredHelper => 'Obbligatorio';

  @override
  String get supportFieldLimitReached =>
      'Questa è la lunghezza massima. Tutto ciò che va oltre non è stato aggiunto.';

  @override
  String get bugReportSubjectHint => 'Breve riassunto del problema';

  @override
  String get bugReportDescriptionRequiredLabel => 'Cos\'è successo? *';

  @override
  String get bugReportDescriptionHint =>
      'Descrivi il problema che hai riscontrato';

  @override
  String get bugReportStepsLabel => 'Passi per riprodurlo';

  @override
  String get bugReportStepsHint =>
      '1. Vai a...\n2. Tocca su...\n3. Vedi l\'errore';

  @override
  String get bugReportExpectedBehaviorLabel => 'Comportamento atteso';

  @override
  String get bugReportExpectedBehaviorHint => 'Cosa sarebbe dovuto succedere?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Le info sul dispositivo e i log saranno inclusi automaticamente.';

  @override
  String get bugReportProfileHoldTip =>
      'Scorciatoia: quando la barra in basso è visibile, tieni premuta la tua foto profilo per segnalare un bug da qualsiasi schermata.';

  @override
  String get bugReportSuccessMessage =>
      'Grazie! Abbiamo ricevuto la tua segnalazione e la useremo per migliorare Divine.';

  @override
  String get bugReportAttachImages => 'Allega immagini';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count di $max immagini selezionate';
  }

  @override
  String get bugReportRemoveImage => 'Rimuovi immagine';

  @override
  String get bugReportUploadFailed =>
      'Non siamo riusciti a caricare l\'immagine scelta. Riprova o manda la segnalazione senza.';

  @override
  String get bugReportSendFailed =>
      'Impossibile inviare la segnalazione. Riprova più tardi.';

  @override
  String get featureRequestSendRequest => 'Invia richiesta';

  @override
  String get featureRequestSubjectHint => 'Breve riassunto della tua idea';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Cosa vorresti? *';

  @override
  String get featureRequestDescriptionHint =>
      'Descrivi la funzionalità che desideri';

  @override
  String get featureRequestUsefulnessLabel => 'In che modo sarebbe utile?';

  @override
  String get featureRequestUsefulnessHint =>
      'Spiega il vantaggio che porterebbe questa funzionalità';

  @override
  String get featureRequestWhenLabel => 'Quando la useresti?';

  @override
  String get featureRequestWhenHint =>
      'Descrivi le situazioni in cui ti aiuterebbe';

  @override
  String get featureRequestSuccessMessage =>
      'Grazie! Abbiamo ricevuto la tua richiesta e la valuteremo.';

  @override
  String get featureRequestSendFailed =>
      'Impossibile inviare la richiesta. Riprova più tardi.';

  @override
  String get notificationFollowBack => 'Segui a tua volta';

  @override
  String get followingTitle => 'Seguiti';

  @override
  String followingTitleForName(String displayName) {
    return 'Seguiti da $displayName';
  }

  @override
  String get followingFailedToLoadList =>
      'Impossibile caricare la lista dei seguiti';

  @override
  String get followingEmptyTitle => 'Non segui ancora nessuno';

  @override
  String get followersTitle => 'Follower';

  @override
  String followersTitleForName(String displayName) {
    return 'Follower di $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Impossibile caricare la lista dei follower';

  @override
  String get followersEmptyTitle => 'Ancora nessun follower';

  @override
  String get followersUpdateFollowFailed =>
      'Impossibile aggiornare lo stato del follow. Riprova.';

  @override
  String get followersSortSemanticLabel => 'Ordina follower';

  @override
  String get followingSortSemanticLabel => 'Ordina seguiti';

  @override
  String get followSortTitle => 'Ordina per';

  @override
  String get followSortSmart => 'Intelligente';

  @override
  String get followSortNewest => 'Prima i più recenti';

  @override
  String get followSortOldest => 'Prima i meno recenti';

  @override
  String get newMessageTitle => 'Nuovo messaggio';

  @override
  String get newMessageFindPeople => 'Trova persone';

  @override
  String get newMessageNoContacts =>
      'Nessun contatto trovato.\nSegui delle persone per vederle qui.';

  @override
  String get newMessageNoUsersFound => 'Nessun utente trovato';

  @override
  String get newMessageNewGroup => 'Nuovo gruppo';

  @override
  String get newMessageStartChat => 'Avvia chat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'È il massimo: $count persone, contando anche te.',
      many: 'È il massimo: $count persone, contando anche te.',
      one: 'È il massimo: $count persona, contando anche te.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Account non disponibile';

  @override
  String get userNotAvailableBody =>
      'Questo account non è disponibile al momento.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Impossibile salvare le impostazioni. Riprova.';

  @override
  String get blossomValidServerUrl =>
      'Inserisci un URL server valido (es. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Impostazioni Blossom salvate';

  @override
  String get blossomSaveTooltip => 'Salva';

  @override
  String get blossomAboutTitle => 'Info su Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom è un protocollo decentralizzato di archiviazione multimediale che ti permette di caricare video su qualsiasi server compatibile. Di default, i video vengono caricati sul server Blossom di Divine. Attiva l\'opzione qui sotto per usare un server personalizzato.';

  @override
  String get blossomUseCustomServer => 'Usa un server Blossom personalizzato';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'I tuoi video saranno caricati sul tuo server Blossom personalizzato';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'I tuoi video vengono attualmente caricati sul server Blossom di Divine';

  @override
  String get blossomCustomServerUrl => 'URL server Blossom personalizzato';

  @override
  String get blossomCustomServerHelper =>
      'Inserisci l\'URL del tuo server Blossom personalizzato';

  @override
  String get blossomPopularServers => 'Server Blossom popolari';

  @override
  String get blossomServerUrlMustUseHttps =>
      'L\'URL del server Blossom deve usare https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Impossibile aggiornare l\'impostazione di crosspost';

  @override
  String get blueskySignInRequired =>
      'Accedi per gestire le impostazioni di Bluesky';

  @override
  String get blueskyPublishVideos => 'Pubblica i video su Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'I tuoi video saranno pubblicati su Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'I tuoi video non saranno pubblicati su Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Anche i tuoi video passati verranno pubblicati';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Quando lo attivi, Divine inizierà a inviare i tuoi video più vecchi su Bluesky, dal più vecchio, senza forzare il limite giornaliero.';

  @override
  String get blueskyHandle => 'Handle Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Stato';

  @override
  String get blueskyStatusReady => 'Account creato e pronto';

  @override
  String get blueskyStatusPending => 'Creazione account in corso...';

  @override
  String get blueskyStatusFailed => 'Creazione account non riuscita';

  @override
  String get blueskyStatusDisabled => 'Account disattivato';

  @override
  String get blueskyStatusNotLinked => 'Nessun account Bluesky collegato';

  @override
  String get blueskyUsernameRequired =>
      'Configura un handle divine.video prima di pubblicare su Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Per pubblicare su Bluesky serve un handle nomeutente.divine.video già registrato.';

  @override
  String get blueskyUsernameSyncPending =>
      'Il tuo handle Divine è registrato. Lo stiamo collegando a Bluesky: riprova tra poco.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Non siamo riusciti a verificare il tuo handle Divine. Riprova.';

  @override
  String get blueskySetUpHandle => 'Configura';

  @override
  String get blueskyTemporarilyUnavailable =>
      'La pubblicazione su Bluesky non è momentaneamente disponibile. Riprova.';

  @override
  String get searchSomethingWentWrong => 'Qualcosa è andato storto';

  @override
  String get searchTryAgain => 'Riprova';

  @override
  String get searchForLists => 'Cerca liste';

  @override
  String get searchFindCuratedVideoLists => 'Trova liste di video curate';

  @override
  String get searchEnterQuery => 'Inserisci una ricerca';

  @override
  String get searchDiscoverSomethingInteresting =>
      'Scopri qualcosa di interessante';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Persone';

  @override
  String get searchPeopleLoadingLabel =>
      'Caricamento dei risultati sulle persone';

  @override
  String get searchTagsSectionHeader => 'Tag';

  @override
  String get searchTagsLoadingLabel => 'Caricamento dei risultati sui tag';

  @override
  String get searchVideosSectionHeader => 'Video';

  @override
  String get searchVideosLoadingLabel => 'Caricamento dei risultati sui video';

  @override
  String get searchVideosSortOptionsLabel => 'Ordina i risultati video';

  @override
  String get searchVideosSortTrending => 'Di tendenza';

  @override
  String get searchVideosSortLoops => 'Più loop';

  @override
  String get searchVideosSortEngagement => 'Più coinvolgenti';

  @override
  String get searchVideosSortRecent => 'Recenti';

  @override
  String get searchListsSectionHeader => 'Liste';

  @override
  String get searchListsLoadingLabel => 'Caricamento risultati liste';

  @override
  String get cameraAgeRestriction =>
      'Devi avere almeno 16 anni per creare contenuti';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Il relay bunker deve usare wss:// (ws:// è ammesso solo per localhost)';

  @override
  String get timeNow => 'ora';

  @override
  String timeShortMinutes(int count) {
    return '${count}min';
  }

  @override
  String timeShortHours(int count) {
    return '${count}h';
  }

  @override
  String timeShortDays(int count) {
    return '${count}g';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}set';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}me';
  }

  @override
  String timeShortYears(int count) {
    return '${count}a';
  }

  @override
  String get timeVerboseNow => 'Ora';

  @override
  String timeAgo(String time) {
    return '$time fa';
  }

  @override
  String get timeToday => 'Oggi';

  @override
  String get timeYesterday => 'Ieri';

  @override
  String get timeJustNow => 'adesso';

  @override
  String timeMinutesAgo(int count) {
    return '${count}min fa';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h fa';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}g fa';
  }

  @override
  String get draftTimeJustNow => 'Adesso';

  @override
  String get contentLabelNudity => 'Nudità';

  @override
  String get contentLabelSexualContent => 'Contenuto sessuale';

  @override
  String get contentLabelPornography => 'Pornografia';

  @override
  String get contentLabelGraphicMedia => 'Contenuto esplicito';

  @override
  String get contentLabelViolence => 'Violenza';

  @override
  String get contentLabelSelfHarm => 'Autolesionismo/Suicidio';

  @override
  String get contentLabelDrugUse => 'Uso di droghe';

  @override
  String get contentLabelAlcohol => 'Alcol';

  @override
  String get contentLabelTobacco => 'Tabacco/Fumo';

  @override
  String get contentLabelGambling => 'Gioco d\'azzardo';

  @override
  String get contentLabelProfanity => 'Linguaggio volgare';

  @override
  String get contentLabelHateSpeech => 'Incitamento all\'odio';

  @override
  String get contentLabelHarassment => 'Molestie';

  @override
  String get contentLabelFlashingLights => 'Luci lampeggianti';

  @override
  String get contentLabelAiGenerated => 'Generato dall\'IA';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Truffa/Frode';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Fuorviante';

  @override
  String get contentLabelSensitiveContent => 'Contenuto sensibile';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName ha messo like al tuo video';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName ha messo like a un video che ti tagga';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName hanno messo like al tuo commento';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName ha messo like al tuo commento';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName ha commentato il tuo video';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName ha iniziato a seguirti';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName ti ha menzionato';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName ha ricondiviso il tuo video';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName ha pubblicato un nuovo vine';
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
      other: '$count dei tuoi vine',
      one: 'il tuo vine',
    );
    return '$actorName ha aggiunto $_temp0 a $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName ha risposto al tuo commento';
  }

  @override
  String get notificationAndConnector => 'e';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count altri',
      one: '1 altro',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Hai un nuovo aggiornamento';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed =>
      'Non è stato possibile caricare i commenti';

  @override
  String get commentsErrorNotAuthenticatedComment => 'Accedi per commentare';

  @override
  String get commentsErrorPostCommentFailed =>
      'Non è stato possibile pubblicare il commento';

  @override
  String get commentsErrorPostReplyFailed =>
      'Non è stato possibile pubblicare la risposta';

  @override
  String get commentsErrorEditFailed =>
      'Non è stato possibile modificare il commento';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'Accedi per interagire';

  @override
  String get commentsErrorVoteFailed =>
      'Non è stato possibile votare il commento';

  @override
  String get commentsErrorBlockFailed =>
      'Non è stato possibile bloccare l\'utente';

  @override
  String get commentsErrorDeleteFailed =>
      'Non è stato possibile eliminare il commento';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commenti',
      one: '$count commento',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuovi',
      many: '$count nuovi',
      one: '$count nuovo',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Pubblicazione…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'La tua risposta video è in pubblicazione';

  @override
  String get commentsSortRecent => 'Recenti';

  @override
  String get commentsSortTop => 'Migliori';

  @override
  String get commentsSortSemanticLabel => 'Ordinamento dei commenti';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Mostra i commenti nascosti';

  @override
  String get commentsHiddenNotice =>
      'Il creator ha nascosto questi commenti di proposito.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Hai nascosto questi commenti in Divine. Altre app e siti possono ancora mostrarli, quindi segnala tutto ciò che è dannoso.';

  @override
  String get commentHiddenReportPrompt =>
      'Vuoi segnalare anche questo commento?';

  @override
  String get commentHiddenReportAction => 'Segnala';

  @override
  String get commentHiddenByCreator => 'Nascosto dal creator';

  @override
  String get commentHiddenByYou => 'Nascosto da te';

  @override
  String get commentOptionsHideLabel => 'Nascondi commento';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Nascondi questo commento sul tuo video';

  @override
  String get commentOptionsShowLabel => 'Mostra commento';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Mostra di nuovo questo commento sul tuo video';

  @override
  String get commentsErrorModerationFailed =>
      'Non è stato possibile aggiornare i commenti nascosti. Riprova.';

  @override
  String get commentReply => 'Rispondi';

  @override
  String get commentReplySemanticLabel => 'Rispondi al commento';

  @override
  String get commentUpvoteLabel => 'Vota a favore del commento';

  @override
  String get commentRemoveUpvoteLabel => 'Togli il voto a favore';

  @override
  String get commentDownvoteLabel => 'Vota contro il commento';

  @override
  String get commentRemoveDownvoteLabel => 'Togli il voto contrario';

  @override
  String get commentsInputHint => 'Aggiungi un commento...';

  @override
  String get commentsInputHintEdit => 'Modifica il commento...';

  @override
  String get commentsEmptyTitle => 'Ancora nessun commento';

  @override
  String get commentsEmptySubtitle => 'Rompi il ghiaccio!';

  @override
  String get draftUntitled => 'Senza titolo';

  @override
  String get contentWarningNone => 'Nessuno';

  @override
  String get textBackgroundNone => 'Nessuno';

  @override
  String get textBackgroundSolid => 'Pieno';

  @override
  String get textBackgroundHighlight => 'Evidenziato';

  @override
  String get textBackgroundTransparent => 'Trasparente';

  @override
  String get textAlignLeft => 'Sinistra';

  @override
  String get textAlignRight => 'Destra';

  @override
  String get textAlignCenter => 'Centro';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'La fotocamera non è ancora supportata sul web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'L\'acquisizione e la registrazione con fotocamera non sono ancora disponibili nella versione web.';

  @override
  String get cameraPermissionBackToFeed => 'Torna al feed';

  @override
  String get cameraCouldNotStart => 'Impossibile avviare la fotocamera';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine registra solo con la fotocamera del tuo Mac o con il tuo iPhone.\nSe hai un MacBook, aprilo. Altrimenti avvicina l\'iPhone e riprova.';

  @override
  String get cameraUnsupportedPlatform =>
      'La fotocamera non è ancora disponibile su questa piattaforma.\nPuoi comunque sfogliare e guardare i video.';

  @override
  String get cameraPermissionErrorTitle => 'Errore di autorizzazione';

  @override
  String get cameraPermissionErrorDescription =>
      'Si è verificato un errore durante il controllo delle autorizzazioni.';

  @override
  String get cameraPermissionRetry => 'Riprova';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Consenti accesso a fotocamera e microfono';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Questo ti consente di registrare e modificare video direttamente nell\'app, niente di più.';

  @override
  String get cameraPermissionGoToSettings => 'Vai alle impostazioni';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Perché sei secondi?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'I clip brevi lasciano spazio alla spontaneità. Il formato da 6 secondi ti aiuta a catturare momenti autentici mentre accadono.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Capito!';

  @override
  String get videoRecorderUploadTitle => 'Perché niente upload?';

  @override
  String get videoRecorderUploadBody =>
      'Quello che vedi su Divine è fatto dagli umani: grezzo e catturato nel momento. A differenza delle piattaforme che permettono upload molto prodotti o generati dall\'IA, diamo la priorità all\'autenticità dell\'esperienza fotocamera-diretta.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Mantenendo la creazione all\'interno dell\'app, possiamo garantire meglio che i contenuti siano reali e non modificati. Per ora non stiamo aprendo gli upload dalla galleria esterna, per proteggere quella autenticità e mantenere la nostra community libera da contenuti sintetici per quanto possibile.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Passa a Capture o Classic per girare qualcosa di reale.';

  @override
  String get videoRecorderUploadLearnMore => 'Scopri come funziona la verifica';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Abbiamo trovato un lavoro in corso';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Vuoi continuare da dove avevi interrotto?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Sì, continua';

  @override
  String get videoRecorderAutosaveDiscardButton => 'No, inizia un nuovo video';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Impossibile ripristinare la tua bozza';

  @override
  String get videoRecorderStopRecordingTooltip => 'Interrompi registrazione';

  @override
  String get videoRecorderStartRecordingTooltip => 'Avvia registrazione';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Registrazione in corso. Tocca ovunque per fermare';

  @override
  String get videoRecorderTapToStartLabel =>
      'Tocca ovunque per avviare la registrazione';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Elimina ultimo clip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Cambia fotocamera';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Registra con entrambe le fotocamere';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Scambia le fotocamere';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Passa da verticale a quadrato e viceversa';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoom a $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Mostra/nascondi griglia';

  @override
  String get videoRecorderSoundLockedHint =>
      'Le tue clip sono sincronizzate con questo suono. Eliminale per sceglierne un altro.';

  @override
  String get videoRecorderClipDeletedMessage => 'Clip spostato nel cestino';

  @override
  String get videoRecorderClipUndoLabel => 'Annulla';

  @override
  String get libraryTrashEmptyTitle => 'Il cestino è vuoto';

  @override
  String get libraryTrashEmptySubtitle =>
      'I clip eliminati restano qui per 30 giorni prima di essere rimossi definitivamente.';

  @override
  String get libraryTrashRestoreLabel => 'Ripristina';

  @override
  String get libraryTrashDeleteNowLabel => 'Elimina ora';

  @override
  String get libraryTrashEmptyAllLabel => 'Svuota il cestino';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Eliminare subito la clip?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Questo rimuove subito la clip dal cestino.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Svuotare il cestino?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip',
      one: '1 clip',
    );
    return 'Questo elimina definitivamente dal cestino $_temp0 subito.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip ripristinati',
      many: '$count di clip ripristinati',
      one: 'Clip ripristinato',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip eliminati definitivamente',
      many: '$count di clip eliminati definitivamente',
      one: 'Clip eliminato definitivamente',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Chiudi registratore video';

  @override
  String get videoRecorderContinueToEditorLabel => 'Continua all\'editor video';

  @override
  String get videoRecorderCameraPreviewLabel => 'Anteprima fotocamera';

  @override
  String get videoRecorderCameraPreviewFocusHint =>
      'Metti a fuoco la fotocamera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Passa alla modalità $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Impossibile creare il video. Riprova.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count scatti rimasti',
      one: '1 scatto rimasto',
      zero: 'Nessuno scatto rimasto',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Attiva/disattiva flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Cambia timer';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'Cambia rapporto d\'aspetto';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'Capovolgi';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Rapporto d\'aspetto';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Fotogramma fantasma';

  @override
  String get videoRecorderGhostFrameOff => 'Disattivato';

  @override
  String get videoRecorderGhostFrameLastTake => 'Ultima ripresa';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Guarda dove è finita la tua ultima ripresa e riprendi proprio da lì.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Inizio del loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Guarda il primo fotogramma del tuo video e chiudi lì per un loop senza stacchi.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Doppia fotocamera';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Mostra opzioni fotocamera';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Nascondi opzioni fotocamera';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Apri impostazioni fotocamera';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Impostazioni';

  @override
  String get videoRecorderCameraSettingsTitle => 'Impostazioni fotocamera';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Mirino';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Griglia';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Mostra linee che dividono l\'immagine in terzi';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Terzi';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Metà';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Mostra linee al centro per gli schermi divisi';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Quarti';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Mostra linee che dividono l\'immagine in quarti';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Quadretti';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Mostra una griglia fitta di quadretti';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Livella';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Mostra una linea che diventa verde quando la fotocamera è dritta';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Esposizione';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Luminosità';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Blocca esposizione';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Mantiene la stessa luminosità da una clip all\'altra';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Potenziamento in scarsa luce';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Schiarisce le scene buie, ma lì il video può scattare';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Rallentatore';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Velocità normale';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Metà velocità';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Un quarto di velocità';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Un ottavo di velocità';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed a $fps fps, senza audio';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Non disponibile mentre è aggiunto un audio';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manuale';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Esposizione manuale';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Imposta tu ISO e tempo di scatto. Luminosità, potenziamento in scarsa luce e flash automatico si disattivano.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Tempo di scatto';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator di secondo';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Messa a fuoco';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel =>
      'Blocca messa a fuoco';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Mantiene la messa a fuoco alla distanza attuale';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel =>
      'Messa a fuoco manuale';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Imposta tu la messa a fuoco. I bordi nitidi si accendono di rosso mentre trascini.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Distanza';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Vicino';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Lontano';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'Bilanciamento del bianco';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Luce';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Lampadina';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescente';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Luce diurna';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Nuvoloso';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Blocca bilanciamento del bianco';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Mantiene gli stessi colori da una clip all\'altra';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Solo con Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Bilanciamento del bianco manuale';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Imposta tu temperatura colore e tinta.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Stile';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Si vede nell’editor, non nel mirino';

  @override
  String get videoRecorderFilterOriginal => 'Originale';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Mostra filtri';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Scegli un filtro accanto al pulsante di registrazione, o scorri sul mirino';

  @override
  String get videoRecorderNextFilterAction => 'Filtro successivo';

  @override
  String get videoRecorderPreviousFilterAction => 'Filtro precedente';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtro: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Microfono';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatico';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'La fotocamera sceglie il microfono';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Microfono del telefono';

  @override
  String get videoRecorderMicrophoneWired => 'Con filo';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, registra con qualità inferiore';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Ripristina tutto';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Esposizione, messa a fuoco e bilanciamento del bianco tornano in automatico quando capovolgi la fotocamera o la chiudi.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilizzazione';

  @override
  String get videoRecorderStabilizationModeOff => 'Disattivata';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematografica';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematografica estesa';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Ottimizzata per l\'anteprima';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Bassa latenza';

  @override
  String get videoRecorderStabilizationModeAuto => 'Automatica';

  @override
  String get videoRecorderFlashValueOff => 'Disattivato';

  @override
  String get videoRecorderFlashValueOn => 'Attivato';

  @override
  String get videoRecorderFlashValueAuto => 'Automatico';

  @override
  String get videoRecorderTimerValueOff => 'Disattivato';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 secondi';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 secondi';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 secondi';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Quadrato';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Verticale';

  @override
  String get videoRecorderCameraValueFront => 'Fotocamera anteriore';

  @override
  String get videoRecorderCameraValueBack => 'Fotocamera posteriore';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Libreria clip, nessun clip';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Apri libreria clip, $clipCount clip',
      one: 'Apri libreria clip, 1 clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Apri libreria stop-motion, $frameCount fotogrammi',
      one: 'Apri libreria stop-motion, 1 fotogramma',
      zero: 'Apri libreria stop-motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Fotocamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Apri fotocamera';

  @override
  String get videoEditorLibraryLabel => 'Libreria';

  @override
  String get videoEditorTextLabel => 'Testo';

  @override
  String get videoEditorDrawLabel => 'Disegna';

  @override
  String get videoEditorCensorLabel => 'Censura';

  @override
  String get videoEditorBlurLabel => 'Sfocatura';

  @override
  String get videoEditorFilterLabel => 'Filtro';

  @override
  String get videoEditorTuneLabel => 'Regola';

  @override
  String get videoEditorEffectsLabel => 'Effetti';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Apri editor effetti';

  @override
  String get videoEditorEffectNone => 'Nessuno';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixelato';

  @override
  String get videoEditorEffectRgbSplit => 'Split RGB';

  @override
  String get videoEditorEffectTvStatic => 'Interferenze';

  @override
  String get videoEditorEffectPixelPulse => 'Pixel a impulsi';

  @override
  String get videoEditorEffectOldFilm => 'Pellicola d\'epoca';

  @override
  String get videoEditorEffectStrobe => 'Stroboscopio';

  @override
  String get videoEditorEffectNegativeFlash => 'Flash negativo';

  @override
  String get videoEditorEffectVignette => 'Vignettatura';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch a blocchi';

  @override
  String get videoEditorEffectFilmGrain => 'Grana pellicola';

  @override
  String get videoEditorEffectSignalInterference => 'Disturbo di segnale';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Scossa';

  @override
  String get videoEditorEffectZoomPulse => 'Zoom a impulsi';

  @override
  String get videoEditorEffectMirror => 'Specchio';

  @override
  String get videoEditorEffectKaleidoscope => 'Caleidoscopio';

  @override
  String get videoEditorEffectSplitScreen => 'Schermo diviso';

  @override
  String get videoEditorEffectWave => 'Onda';

  @override
  String get videoEditorEffectGlow => 'Bagliore';

  @override
  String get videoEditorEffectEcho => 'Eco';

  @override
  String get videoEditorEffectTimeSplit => 'Tempo diviso';

  @override
  String get videoEditorEffectTimeMirror => 'Specchio temporale';

  @override
  String get videoEditorEffectLenticular => 'Cartolina lenticolare';

  @override
  String get videoEditorEffectLongExposure => 'Lunga esposizione';

  @override
  String get videoEditorEffectMotionOnly => 'Solo movimento';

  @override
  String get videoEditorEffectStutter => 'A scatti';

  @override
  String get videoEditorEffectTimeWarp => 'Distorsione temporale';

  @override
  String get videoEditorEffectCloneTrail => 'Scia di cloni';

  @override
  String get videoEditorEffectTapeRewind => 'Riavvolgimento nastro';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Ordinamento pixel';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Stiramento pixel';

  @override
  String get videoEditorEffectFisheye => 'Occhio di pesce';

  @override
  String get videoEditorEffectPinch => 'Pizzica';

  @override
  String get videoEditorEffectDrops => 'Gocce';

  @override
  String get videoEditorEffectLightLeak => 'Fuga di luce';

  @override
  String get videoEditorEffectLightRays => 'Raggi di luce';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorfico';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Luce dalla finestra';

  @override
  String get videoEditorEffectSpotlight => 'Riflettore';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Fulmine';

  @override
  String get videoEditorEffectLensFlare => 'Riflesso dell\'obiettivo';

  @override
  String get videoEditorEffectPoliceLights => 'Lampeggianti';

  @override
  String get videoEditorEffectAurora => 'Aurora boreale';

  @override
  String get videoEditorEffectFirelight => 'Luce del fuoco';

  @override
  String get videoEditorEffectBlackLight => 'Luce nera';

  @override
  String get videoEditorEffectInstantPhoto => 'Foto istantanea';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Schermo rotto';

  @override
  String get videoEditorEffectDigitalRain => 'Pioggia digitale';

  @override
  String get videoEditorEffectChalkboard => 'Lavagna';

  @override
  String get videoEditorEffectUnderwater => 'Sott\'acqua';

  @override
  String get videoEditorEffectBlackHole => 'Buco nero';

  @override
  String get videoEditorEffectInsectEye => 'Occhio d\'insetto';

  @override
  String get videoEditorEffectStarGlint => 'Scintillio a stella';

  @override
  String get videoEditorEffectTilt3d => 'Inclinazione 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Finestra bloccata';

  @override
  String get videoEditorEffectPixelDust => 'Polvere di pixel';

  @override
  String get videoEditorEffectRobotVision => 'Visione robot';

  @override
  String get videoEditorEffectKnitted => 'Lavoro a maglia';

  @override
  String get videoEditorEffectLineRelief => 'Rilievo di linee';

  @override
  String get videoEditorEffectFunhouseMirror => 'Specchio deformante';

  @override
  String get videoEditorEffectMirrorLake => 'Lago a specchio';

  @override
  String get videoEditorEffectFrost => 'Brina';

  @override
  String get videoEditorEffectNeonFrame => 'Cornice neon';

  @override
  String get videoEditorEffectPassingCar => 'Auto di passaggio';

  @override
  String get videoEditorEffectPhotoRain => 'Pioggia di foto';

  @override
  String get videoEditorEffectScratchArt => 'Disegno graffiato';

  @override
  String get videoEditorEffectVinyl => 'Disco in vinile';

  @override
  String get videoEditorEffectSandstorm => 'Tempesta di sabbia';

  @override
  String get videoEditorEffectSnow => 'Neve';

  @override
  String get videoEditorEffectConfetti => 'Coriandoli';

  @override
  String get videoEditorEffectHearts => 'Cuori';

  @override
  String get videoEditorEffectSparkles => 'Scintille';

  @override
  String get videoEditorEffectRain => 'Pioggia';

  @override
  String get videoEditorEffectLeaves => 'Foglie';

  @override
  String get videoEditorEffectBlossoms => 'Petali';

  @override
  String get videoEditorEffectBubbles => 'Bolle';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Note';

  @override
  String get videoEditorEffectStars => 'Stelle';

  @override
  String get videoEditorEffectFireflies => 'Lucciole';

  @override
  String get videoEditorEffectEmbers => 'Braci';

  @override
  String get videoEditorEffectMoney => 'Soldi';

  @override
  String get videoEditorEffectBalloons => 'Palloncini';

  @override
  String get videoEditorEffectEmojiRain => 'Pioggia di emoji';

  @override
  String get videoEditorEffectFireworks => 'Fuochi d\'artificio';

  @override
  String get videoEditorEffectFog => 'Nebbia';

  @override
  String get videoEditorEffectButterflies => 'Farfalle';

  @override
  String get videoEditorEffectFlames => 'Fiamme';

  @override
  String get videoEditorEffectShootingStars => 'Stelle cadenti';

  @override
  String get videoEditorEffectPaperPlanes => 'Aeroplanini di carta';

  @override
  String get videoEditorEffectStreamers => 'Stelle filanti';

  @override
  String get videoEditorEffectDandelions => 'Soffioni';

  @override
  String get videoEditorEffectBats => 'Pipistrelli';

  @override
  String get videoEditorEffectStarFlight => 'Volo stellare';

  @override
  String get videoEditorEffectColorPowder => 'Polvere colorata';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Sfocatura zoom';

  @override
  String get videoEditorEffectSpinBlur => 'Sfocatura rotatoria';

  @override
  String get videoEditorEffectHandheldSway => 'Camera a mano';

  @override
  String get videoEditorEffectSpeedLines => 'Linee cinetiche';

  @override
  String get videoEditorEffectShockwave => 'Onda d\'urto';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Battito cardiaco';

  @override
  String get videoEditorEffectSlowZoom => 'Zoom lento';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Onda di energia';

  @override
  String get videoEditorEffectSmokeBurst => 'Esplosione di fumo';

  @override
  String get videoEditorEffectComic => 'Fumetto';

  @override
  String get videoEditorEffectSwirl => 'Vortice';

  @override
  String get videoEditorEffectRipple => 'Increspature';

  @override
  String get videoEditorEffectFlutedGlass => 'Vetro cannettato';

  @override
  String get videoEditorEffectFrostedGlass => 'Vetro smerigliato';

  @override
  String get videoEditorEffectTunnel => 'Tunnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Tunnel a spirale';

  @override
  String get videoEditorEffectHeatHaze => 'Tremolio di calore';

  @override
  String get videoEditorEffectShatteredGlass => 'Vetro infranto';

  @override
  String get videoEditorEffectTinyPlanet => 'Piccolo pianeta';

  @override
  String get videoEditorEffectEightBit => '8 bit';

  @override
  String get videoEditorEffectAnaglyph => 'Occhiali 3D';

  @override
  String get videoEditorEffectCamcorder => 'Videocamera';

  @override
  String get videoEditorEffectHandheld => 'Schermo da console portatile';

  @override
  String get videoEditorEffectFilmBurn => 'Pellicola bruciata';

  @override
  String get videoEditorEffectLedWall => 'Maxischermo LED';

  @override
  String get videoEditorEffectCctv => 'Telecamera di sorveglianza';

  @override
  String get videoEditorEffectRiso => 'Risografia';

  @override
  String get videoEditorEffectPopArt => 'Pop art';

  @override
  String get videoEditorEffectPaperCut => 'Carta intagliata';

  @override
  String get videoEditorEffectCrossStitch => 'Punto croce';

  @override
  String get videoEditorEffectBricks => 'Mattoncini';

  @override
  String get videoEditorEffectWatercolor => 'Acquerello';

  @override
  String get videoEditorEffectOilPaint => 'Pittura a olio';

  @override
  String get videoEditorEffectPencilSketch => 'Schizzo a matita';

  @override
  String get videoEditorEffectNeonEdges => 'Contorni neon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Vetrata';

  @override
  String get videoEditorEffectThermal => 'Termocamera';

  @override
  String get videoEditorEffectNightVision => 'Visione notturna';

  @override
  String get videoEditorEffectXRay => 'Raggi X';

  @override
  String get videoEditorEffectHologram => 'Ologramma';

  @override
  String get videoEditorEffectEmboss => 'Rilievo';

  @override
  String get videoEditorEffectBlueprint => 'Cianografia';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Pellicola calda';

  @override
  String get videoEditorEffectSlideFilm => 'Diapositiva';

  @override
  String get videoEditorEffectCoolFilm => 'Pellicola fredda';

  @override
  String get videoEditorEffectMatte => 'Opaco';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Cross process';

  @override
  String get videoEditorEffectGoldenHour => 'Ora d\'oro';

  @override
  String get videoEditorEffectMoonlight => 'Chiaro di luna';

  @override
  String get videoEditorEffectSilver => 'Argento';

  @override
  String get videoEditorEffectInfrared => 'Infrarosso';

  @override
  String get videoEditorEffectHorror => 'Horror';

  @override
  String get videoEditorEffectColorSplash => 'Colore selettivo';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Ciclo arcobaleno';

  @override
  String get videoEditorEffectCategoryRetro => 'Retrò';

  @override
  String get videoEditorEffectCategoryArt => 'Arte';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distorsione';

  @override
  String get videoEditorEffectCategoryLight => 'Luce';

  @override
  String get videoEditorEffectCategoryMotion => 'Movimento';

  @override
  String get videoEditorEffectCategoryTime => 'Tempo';

  @override
  String get videoEditorEffectCategoryParticles => 'Particelle';

  @override
  String get videoEditorEffectCategoryLooks => 'Look';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Preferiti';

  @override
  String get videoEditorEffectCategoryOnVideo => 'In questo video';

  @override
  String get videoEditorEffectCategoryRecent => 'Recenti';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Aggiungi $effect ai preferiti';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Rimuovi $effect dai preferiti';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect aggiunto ai preferiti';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect rimosso dai preferiti';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Non è stato possibile aggiornare i preferiti. Riprova.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Colore della dissolvenza, dal nero al bianco';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Morbidezza del bordo';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Numero di bande';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Numero di pieghe';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Intensità della sfocatura';

  @override
  String get videoEditorEffectShapeTvGlow => 'Dimensione del bagliore';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Usura della pellicola';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Forma dei blocchi, da quadrati a strisce';

  @override
  String get videoEditorEffectShapePixelateSize => 'Dimensione pixel';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Numero di lamelle';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Numero di lamelle';

  @override
  String get videoEditorEffectShapeInkDrops => 'Numero di gocce d\'inchiostro';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Dimensione dei denti';

  @override
  String get videoEditorEffectShapeFogDensity => 'Densità dell\'appannamento';

  @override
  String get videoEditorEffectShapeWipes => 'Numero di passate';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Dimensione dei fiocchi';

  @override
  String get videoEditorEffectShapeCoinSize => 'Dimensione della moneta';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Dimensione dei palloncini';

  @override
  String get videoEditorEffectShapeCloudSize => 'Dimensione delle nuvole';

  @override
  String get videoEditorEffectShapePetalSize => 'Dimensione dei petali';

  @override
  String get videoEditorEffectFadeIn => 'Dissolvenza in entrata';

  @override
  String get videoEditorEffectFadeOut => 'Dissolvenza in uscita';

  @override
  String get videoEditorEffectCircleOpen => 'Apertura a cerchio';

  @override
  String get videoEditorEffectCircleClose => 'Chiusura a cerchio';

  @override
  String get videoEditorEffectCinemaOpen => 'Apertura cinema';

  @override
  String get videoEditorEffectCinemaClose => 'Chiusura cinema';

  @override
  String get videoEditorEffectCurtainOpen => 'Apertura sipario';

  @override
  String get videoEditorEffectCurtainClose => 'Chiusura sipario';

  @override
  String get videoEditorEffectFocusIn => 'Messa a fuoco';

  @override
  String get videoEditorEffectFocusOut => 'Sfocatura in uscita';

  @override
  String get videoEditorEffectTvOn => 'Accensione TV';

  @override
  String get videoEditorEffectTvOff => 'Spegnimento TV';

  @override
  String get videoEditorEffectCountdown => 'Conto alla rovescia';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch in entrata';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch in uscita';

  @override
  String get videoEditorEffectPixelateIn => 'Pixelato in entrata';

  @override
  String get videoEditorEffectPixelateOut => 'Pixelato in uscita';

  @override
  String get videoEditorEffectShutterOpen => 'Apertura otturatore';

  @override
  String get videoEditorEffectShutterClose => 'Chiusura otturatore';

  @override
  String get videoEditorEffectBlindsOpen => 'Apertura veneziana';

  @override
  String get videoEditorEffectBlindsClose => 'Chiusura veneziana';

  @override
  String get videoEditorEffectEyesOpen => 'Occhi che si aprono';

  @override
  String get videoEditorEffectEyesClose => 'Occhi che si chiudono';

  @override
  String get videoEditorEffectInkIn => 'Inchiostro in entrata';

  @override
  String get videoEditorEffectInkOut => 'Inchiostro in uscita';

  @override
  String get videoEditorEffectZipperOpen => 'Apertura cerniera';

  @override
  String get videoEditorEffectZipperClose => 'Chiusura cerniera';

  @override
  String get videoEditorEffectBurnIn => 'Bruciatura in entrata';

  @override
  String get videoEditorEffectBurnOut => 'Bruciatura in uscita';

  @override
  String get videoEditorEffectFoggyGlass => 'Vetro appannato';

  @override
  String get videoEditorEffectFoggedUp => 'Vetro che si appanna';

  @override
  String get videoEditorEffectSnowWiper => 'Tergicristallo';

  @override
  String get videoEditorEffectSnowedIn => 'Coperto di neve';

  @override
  String get videoEditorEffectDayNight => 'Giorno e notte';

  @override
  String get videoEditorEffectFourSeasons => 'Quattro stagioni';

  @override
  String get videoEditorEffectCube => 'Cubo';

  @override
  String get videoEditorEffectBurningMotion => 'Movimento in fiamme';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mosaico di emoji';

  @override
  String get videoEditorEffectSandDrawing => 'Disegno sulla sabbia';

  @override
  String get videoEditorEffectSnowCover => 'Manto di neve';

  @override
  String get videoEditorEffectSparkler => 'Stellina scintillante';

  @override
  String get videoEditorEffectGhosts => 'Fantasmi';

  @override
  String get videoEditorEffectEndlessZoom => 'Zoom infinito';

  @override
  String get videoEditorEffectZoetrope => 'Zootropio';

  @override
  String get videoEditorEffectDoodleNotebook => 'Quaderno di scarabocchi';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh a cuori';

  @override
  String get videoEditorEffectConfettiCannon => 'Cannone di coriandoli';

  @override
  String get videoEditorEffectScratchOff => 'Gratta via';

  @override
  String get videoEditorEffectScratchCard => 'Gratta e vinci';

  @override
  String get videoEditorEffectBalloonsAway => 'Palloncini in volo';

  @override
  String get videoEditorEffectBalloonWall => 'Muro di palloncini';

  @override
  String get videoEditorEffectCloudsPart => 'Nuvole che si aprono';

  @override
  String get videoEditorEffectCloudsClose => 'Nuvole che si chiudono';

  @override
  String get videoEditorEffectPetalsAway => 'Petali al vento';

  @override
  String get videoEditorEffectRosePetals => 'Petali di rosa';

  @override
  String get videoEditorFilterCategoryNatural => 'Naturale';

  @override
  String get videoEditorFilterCategoryVibrant => 'Vivace';

  @override
  String get videoEditorFilterCategoryWarm => 'Caldo';

  @override
  String get videoEditorFilterCategoryCool => 'Freddo';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'B/N';

  @override
  String get videoEditorFilterCategoryTints => 'Tinte';

  @override
  String get videoEditorEffectSearchHint => 'Cerca effetti';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Nessun effetto trovato. Prova un’altra parola.';

  @override
  String get videoEditorFilterSearchHint => 'Cerca filtri';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Nessun filtro trovato. Prova un’altra parola.';

  @override
  String get videoEditorPickerSearchClose => 'Chiudi ricerca';

  @override
  String get videoEditorFilterSettingsOpen => 'Impostazioni filtro';

  @override
  String get videoEditorFilterLightTitle => 'Luce';

  @override
  String get videoEditorFilterLightReset => 'Ripristina luce';

  @override
  String get videoEditorFilterColorReset => 'Ripristina colore';

  @override
  String get videoEditorFilterOverlayTitle => 'Sovrapposizione';

  @override
  String get videoEditorFilterOverlayReset => 'Ripristina sovrapposizione';

  @override
  String get videoEditorFilterCastTitle => 'Dominante di colore';

  @override
  String get videoEditorFilterCastReset => 'Ripristina dominante di colore';

  @override
  String get videoEditorFilterBalanceTitle => 'Bilanciamento colore';

  @override
  String get videoEditorFilterBalanceReset => 'Ripristina bilanciamento colore';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Numero';

  @override
  String get videoEditorDropsSizeLabel => 'Dimensione';

  @override
  String get videoEditorDropsSpeedLabel => 'Velocità';

  @override
  String get videoEditorDropsFrostLabel => 'Smerigliato';

  @override
  String get videoEditorDropsFringesLabel => 'Frange di colore';

  @override
  String get videoEditorDropsShuffle => 'Mescola';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Un solo effetto Tempo o Datamosh alla volta. Due insieme apparirebbero diversi una volta esportati, quindi qui abbiamo sostituito l\'altro.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Un solo effetto Tempo o Datamosh alla volta. Due insieme apparirebbero diversi una volta esportati.';

  @override
  String get videoEditorEffectsOnBeat => 'A tempo';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Ricerca del ritmo…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Nessun ritmo regolare in questo suono';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Aggiungi musica o attiva l\'audio di una clip';

  @override
  String get videoEditorEffectsFollowSound => 'Segui il suono';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Disattivato';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Tutto';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bassi';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Medi';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Alti';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Ascolto del suono…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Impossibile leggere il suono, quindi l\'effetto resta costante';

  @override
  String get videoEditorEffectSettingsOpen => 'Impostazioni effetto';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Impostazioni: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Durata';

  @override
  String get videoEditorEffectHitRepeat => 'Ripeti';

  @override
  String get videoEditorEffectHitOnce =>
      'Una volta, dove l\'effetto inizia sulla timeline';

  @override
  String get videoEditorEffectHitInterval => 'Intervallo';

  @override
  String get videoEditorEffectLookTitle => 'Aspetto';

  @override
  String get videoEditorEffectHitHorizontal => 'Posizione orizzontale';

  @override
  String get videoEditorEffectHitVertical => 'Posizione verticale';

  @override
  String get videoEditorEffectHitReach => 'Portata';

  @override
  String get videoEditorEffectHitShake => 'Scossa';

  @override
  String get videoEditorEffectHitPunch => 'Colpo di zoom';

  @override
  String get videoEditorEffectLookReset => 'Ripristina aspetto';

  @override
  String get videoEditorEffectTimingTitle => 'Tempi';

  @override
  String get videoEditorEffectTimingReset => 'Ripristina tempi';

  @override
  String get videoEditorEffectMotionTitle => 'Movimento';

  @override
  String get videoEditorEffectMotionReset => 'Ripristina movimento';

  @override
  String get videoEditorEffectSettingFocus => 'Messa a fuoco';

  @override
  String get videoEditorEffectSettingWidth => 'Larghezza';

  @override
  String get videoEditorEffectSettingDirection => 'Direzione';

  @override
  String get videoEditorEffectSettingHorizontal => 'Orizzontale';

  @override
  String get videoEditorEffectSettingVertical => 'Verticale';

  @override
  String get videoEditorEffectSettingClockwise => 'Orario';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Antiorario';

  @override
  String get videoEditorEffectSettingZoomIn => 'Zoom avanti';

  @override
  String get videoEditorEffectSettingZoomOut => 'Zoom indietro';

  @override
  String get videoEditorEffectSettingSpacing => 'Spaziatura';

  @override
  String get videoEditorEffectSettingAngle => 'Angolo';

  @override
  String get videoEditorEffectSettingHue => 'Tonalità';

  @override
  String get videoEditorEffectSettingLength => 'Lunghezza';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensibilità';

  @override
  String get videoEditorEffectSettingPosition => 'Posizione';

  @override
  String get videoEditorEffectSettingWind => 'Vento';

  @override
  String get videoEditorEffectSettingDotSize => 'Dimensione dei punti';

  @override
  String get videoEditorEffectSettingOutline => 'Contorno';

  @override
  String get videoEditorEffectSettingDepth => 'Profondità';

  @override
  String get videoEditorEffectSettingLevels => 'Livelli';

  @override
  String get videoEditorEffectSettingPixelSize => 'Dimensione pixel';

  @override
  String get videoEditorEffectSettingOffset => 'Spostamento';

  @override
  String get videoEditorEffectSettingBrushSize => 'Dimensione pennello';

  @override
  String get videoEditorEffectSettingDensity => 'Densità';

  @override
  String get videoEditorEffectSettingGrain => 'Grana';

  @override
  String get videoEditorEffectSettingGrid => 'Griglia';

  @override
  String get videoEditorEffectSettingLayers => 'Strati';

  @override
  String get videoEditorEffectSettingShadow => 'Ombra';

  @override
  String get videoEditorEffectSettingFirstInk => 'Primo inchiostro';

  @override
  String get videoEditorEffectSettingSecondInk => 'Secondo inchiostro';

  @override
  String get videoEditorEffectSettingLeftLight => 'Luce sinistra';

  @override
  String get videoEditorEffectSettingRightLight => 'Luce destra';

  @override
  String get videoEditorEffectSettingColors => 'Colori';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Originali';

  @override
  String get videoEditorEffectSettingSingleColor => 'Un colore';

  @override
  String get videoEditorEffectSettingDelay => 'Ritardo';

  @override
  String get videoEditorEffectSettingDown => 'Verso il basso';

  @override
  String get videoEditorEffectSettingUp => 'Verso l\'alto';

  @override
  String get videoEditorEffectSettingRight => 'Verso destra';

  @override
  String get videoEditorEffectSettingLeft => 'Verso sinistra';

  @override
  String get videoEditorEffectSettingFrequency => 'Frequenza';

  @override
  String get videoEditorEffectSettingDistance => 'Distanza';

  @override
  String get videoEditorEffectSettingScanlines => 'Linee di scansione';

  @override
  String get videoEditorEffectSettingGrainSize => 'Dimensione della grana';

  @override
  String get videoEditorEffectSettingSepia => 'Seppia';

  @override
  String get videoEditorEffectSettingFlicker => 'Sfarfallio';

  @override
  String get videoEditorEffectSettingGlow => 'Bagliore';

  @override
  String get videoEditorEffectSettingVignette => 'Vignettatura';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Lunghezza d\'onda';

  @override
  String get videoEditorEffectSettingRecLight => 'REC lampeggiante';

  @override
  String get videoEditorEffectSettingDateStamp => 'Data in sovrimpressione';

  @override
  String get videoEditorEffectSettingDate => 'Data';

  @override
  String get videoEditorEffectSettingDateFormat => 'Formato';

  @override
  String get videoEditorEffectSettingTime => 'Ora';

  @override
  String get videoEditorEffectSettingLightShade => 'Tonalità chiara';

  @override
  String get videoEditorEffectSettingDarkShade => 'Tonalità scura';

  @override
  String get videoEditorEffectSettingRange => 'Intervallo';

  @override
  String get videoEditorEffectSettingSoftness => 'Morbidezza';

  @override
  String get videoEditorEffectSettingShape => 'Forma';

  @override
  String get videoEditorEffectSettingLoop => 'Infinito';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Altre emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Inclinazione';

  @override
  String get videoEditorEffectSettingStrength => 'Intensità';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect a tempo';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Apri editor regolazioni';

  @override
  String get videoEditorTuneBrightness => 'Luminosità';

  @override
  String get videoEditorTuneContrast => 'Contrasto';

  @override
  String get videoEditorTuneSaturation => 'Saturazione';

  @override
  String get videoEditorTuneExposure => 'Esposizione';

  @override
  String get videoEditorTuneHue => 'Tonalità';

  @override
  String get videoEditorTuneTemperature => 'Temperatura';

  @override
  String get videoEditorTuneTint => 'Tinta';

  @override
  String get videoEditorTuneFade => 'Dissolvenza';

  @override
  String get videoEditorTuneHighlights => 'Luci';

  @override
  String get videoEditorTuneShadows => 'Ombre';

  @override
  String get videoEditorTuneVibrance => 'Vividezza';

  @override
  String get videoEditorTuneSharpen => 'Nitidezza';

  @override
  String get videoEditorTuneColor => 'Colore';

  @override
  String get videoEditorTuneCurve => 'Curva';

  @override
  String get videoEditorTuneLightness => 'Luminanza';

  @override
  String get videoEditorTuneColorRed => 'Rosso';

  @override
  String get videoEditorTuneColorOrange => 'Arancione';

  @override
  String get videoEditorTuneColorYellow => 'Giallo';

  @override
  String get videoEditorTuneColorGreen => 'Verde';

  @override
  String get videoEditorTuneColorAqua => 'Acqua';

  @override
  String get videoEditorTuneColorBlue => 'Blu';

  @override
  String get videoEditorTuneColorPurple => 'Viola';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Neri';

  @override
  String get videoEditorTuneCurveMidtones => 'Mezzitoni';

  @override
  String get videoEditorTuneCurveWhites => 'Bianchi';

  @override
  String get videoEditorTuneChanged => 'Modificato';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Aggiungi';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Apri libreria';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Apri editor audio';

  @override
  String get videoEditorCaptionsLabel => 'Sottotitoli';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Apri l\'editor dei sottotitoli';

  @override
  String get videoEditorCaptionsStyleTab => 'Stile';

  @override
  String get videoEditorCaptionsCcOnly => 'Solo CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Chi guarda può attivare e disattivare i sottotitoli.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'I sottotitoli fanno parte del video e si vedono sempre.';

  @override
  String get videoEditorCaptionsCueStart => 'Inizio';

  @override
  String get videoEditorCaptionsCueEnd => 'Fine';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Posizione nel video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Person.';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Stile personalizzato';

  @override
  String get videoEditorCaptionsCustomApply => 'Applica';

  @override
  String get videoEditorCaptionsCustomFont => 'Font';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Colore testo';

  @override
  String get videoEditorCaptionsCustomBackground => 'Sfondo';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Colore sfondo';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Colore evidenziazione';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animazione';

  @override
  String get videoEditorCaptionsAnimationNone => 'Nessuna';

  @override
  String get videoEditorCaptionsAnimationFade => 'Dissolvenza';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Molla';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Sottotitoli';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'In ascolto…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Trasformiamo il tuo audio in suggerimenti per i sottotitoli.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'I sottotitoli sono pronti';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'Non abbiamo sentito alcuna voce';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Puoi comunque scrivere i sottotitoli tu stesso.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Il riconoscimento vocale non è disponibile su questo dispositivo';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Puoi scrivere i sottotitoli tu stesso.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Il riconoscimento vocale non è consentito';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Attivalo nelle Impostazioni o scrivi i sottotitoli tu stesso.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'La trascrizione non ha funzionato questa volta';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Puoi scrivere i sottotitoli tu stesso.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Scrivo i sottotitoli da solo';

  @override
  String get videoEditorCaptionsAddCue => 'Aggiungi sottotitolo';

  @override
  String get videoEditorCaptionsCueTextHint => 'Testo del sottotitolo';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Rimuovi tutti i sottotitoli';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Rimuovere i sottotitoli?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Tutto il testo e i tempi andranno persi.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Chiudi l\'editor dei sottotitoli';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Conferma i sottotitoli';

  @override
  String get videoEditorCaptionsPresetTitle => 'Stile dei sottotitoli';

  @override
  String get videoEditorCaptionsPresetSaved => 'Salvati';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Stili salvati';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Salva lo stile attuale';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Ancora niente di salvato. Crea uno stile personalizzato, salvalo qui e riusa quel look nel prossimo video.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Impossibile caricare i tuoi stili salvati.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nome dello stile';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Salva stile';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Salva';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Rinomina stile';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Rinomina';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Eliminare «$name»?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'I sottotitoli che usano già questo stile mantengono il loro look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Applica $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Altre opzioni per $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Trascina per riordinare $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Salvato come «$name»';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Impossibile salvare lo stile.';

  @override
  String get videoEditorTitleStylesLabel => 'Stili';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Stili salvati per questo testo';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Ancora niente di salvato. Dai al testo il look che preferisci, salvalo qui e riusalo nel prossimo video.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'I testi che usano già questo stile mantengono il loro look.';

  @override
  String get videoEditorEffectStylesTitle => 'Stili di effetti';

  @override
  String get videoEditorEffectStylesReadyMade => 'Pronti all\'uso';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Video di famiglia';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Film muto';

  @override
  String get videoEditorEffectStyleDaydream => 'Sogno a occhi aperti';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Sera d\'estate';

  @override
  String get videoEditorEffectStyleClubNight => 'Notte in discoteca';

  @override
  String get videoEditorEffectStyleNeonRain => 'Pioggia al neon';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Notte stregata';

  @override
  String get videoEditorEffectStyleComicAction => 'Azione a fumetti';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Salva gli effetti di questo video';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Applicare uno stile sostituisce gli effetti di questo video. Con Annulla li recuperi.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Aggiungi prima un effetto a questo video, poi salva il look qui.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Ancora niente di salvato. Salva qui il tuo mix di effetti e dai lo stesso look al prossimo video con un tocco.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'I video che usano già questo stile mantengono i loro effetti.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Classico';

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
  String get videoEditorCaptionsPresetHeadline => 'Titolo';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Macchina da scrivere';

  @override
  String get videoEditorCaptionsPresetMarker => 'Pennarello';

  @override
  String get videoEditorCaptionsPresetScript => 'Calligrafia';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retrò';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegante';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bolla';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Grassetto';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Sognante';

  @override
  String get videoEditorCaptionsPresetOcean => 'Oceano';

  @override
  String get videoEditorCaptionsPresetSunny => 'Soleggiato';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Scritto a mano';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Timbro';

  @override
  String get videoEditorCaptionsPresetOutline => 'Contorno';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Riflettore';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Evidenziatore';

  @override
  String get videoEditorCaptionsPresetGlow => 'Bagliore';

  @override
  String get videoEditorCaptionsPresetComic => 'Fumetto';

  @override
  String get videoEditorCaptionsPresetCandy => 'Caramella';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Cinema';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Parola nel riquadro';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Parola pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Canta insieme';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Una parola';

  @override
  String get videoEditorCaptionsPresetTyping => 'Digitazione';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Sottotitoli gialli';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminale';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Apri editor testo';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Apri editor disegno';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Sfoca o pixela una parte del video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Apri editor filtri';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Apri editor sticker';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizzatore';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Aggiungi un visualizzatore che si muove con il suono';

  @override
  String get videoEditorAudioVisualizerColorLabel =>
      'Colore del visualizzatore';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Barre';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Specchio';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Onda';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Cerchio';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Voce';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blocchi';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Bolla';

  @override
  String get videoEditorAudioVisualizerAdd => 'Aggiungi visualizzatore';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Densità';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Meno';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Più';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reazione';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Calma';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Vivace';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Larghezza barre';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Sottili';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Larghe';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Ritmo di esempio';

  @override
  String get videoEditorSaveDraftTitle => 'Salvare la bozza?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Conserva le modifiche per dopo, oppure scartale e lascia l\'editor.';

  @override
  String get videoEditorSaveDraftButton => 'Salva bozza';

  @override
  String get videoEditorDiscardChangesButton => 'Scarta modifiche';

  @override
  String get videoEditorKeepEditingButton => 'Continua a modificare';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Area di rilascio per eliminare livello';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Rilascia per eliminare il livello';

  @override
  String get videoEditorDoneLabel => 'Fatto';

  @override
  String get videoEditorPlayPauseSemanticLabel =>
      'Riproduci o metti in pausa il video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Posizione di divisione non valida. Entrambi i clip devono durare almeno $minDurationMs ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Salva clip selezionato';

  @override
  String get videoEditorSaveClip => 'Salva clip';

  @override
  String get videoEditorClipSavedSuccess => 'Clip salvato nella libreria';

  @override
  String get videoEditorClipSaveFailed => 'Impossibile salvare il clip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Selettore colore';

  @override
  String get videoEditorUndoSemanticLabel => 'Annulla';

  @override
  String get videoEditorRedoSemanticLabel => 'Ripristina';

  @override
  String get videoEditorTextColorSemanticLabel => 'Colore testo';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Allineamento testo';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Sfondo testo';

  @override
  String get videoEditorTextDontWrap => 'Non andare a capo';

  @override
  String get videoEditorTextWrapAtEdges => 'A capo ai bordi';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Stile del testo';

  @override
  String get videoEditorTextOutline => 'Contorno';

  @override
  String get videoEditorTextOutlineThickness => 'Spessore del contorno';

  @override
  String get videoEditorTextOutlineColor => 'Colore del contorno';

  @override
  String get videoEditorTextShadow => 'Ombra';

  @override
  String get videoEditorTextShadowStrength => 'Intensità dell\'ombra';

  @override
  String get videoEditorTextShadowColor => 'Colore dell\'ombra';

  @override
  String get videoEditorTextLook => 'Effetto';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Riflesso';

  @override
  String get videoEditorTextLookHollow => 'Vuoto';

  @override
  String get videoEditorTextLookChrome => 'Cromo';

  @override
  String get videoEditorTextLookBreathe => 'Respiro';

  @override
  String get videoEditorTextLookEclipse => 'Eclissi';

  @override
  String get videoEditorTextLookOnFire => 'In fiamme';

  @override
  String get videoEditorTextLookGold => 'Oro';

  @override
  String get videoEditorTextLookFillUp => 'Riempimento';

  @override
  String get videoEditorTextLookDrip => 'Colature';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Gelatina';

  @override
  String get videoEditorTextLookZoomTrail => 'Scia';

  @override
  String get videoEditorTextLookSnowedIn => 'Innevato';

  @override
  String get videoEditorTextLookDancing => 'Danza';

  @override
  String get videoEditorTextLookScramble => 'Decodifica';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Codice';

  @override
  String get videoEditorTextLookSplitFlap => 'Tabellone';

  @override
  String get videoEditorTextLookEarthquake => 'Terremoto';

  @override
  String get videoEditorTextLookShatter => 'Schegge';

  @override
  String get videoEditorTextLookCoinFlip => 'Moneta';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Sui fili';

  @override
  String get videoEditorTextLookRansomNote => 'Ritagli';

  @override
  String get videoEditorTextLookMagnifier => 'Lente';

  @override
  String get videoEditorTextLookLeopard => 'Leopardo';

  @override
  String get videoEditorTextLookDiscoBall => 'Palla disco';

  @override
  String get videoEditorTextLookSprayPaint => 'Vernice spray';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Capitombolo';

  @override
  String get videoEditorTextLookBlownAway => 'Al vento';

  @override
  String get videoEditorTextLookGooglyEyes => 'Occhietti';

  @override
  String get videoEditorTextLookLittleLegs => 'Gambette';

  @override
  String get videoEditorTextLookRedacted => 'Censurato';

  @override
  String get videoEditorTextLookClouds => 'Nuvole';

  @override
  String get videoEditorTextLookWordTiles => 'Tessere';

  @override
  String get videoEditorTextLookSparkler => 'Stellina';

  @override
  String get videoEditorTextLookContourLines => 'Curve di livello';

  @override
  String get videoEditorTextLookSlotMachine => 'Slot machine';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Turbine';

  @override
  String get videoEditorTextLookParachutes => 'Paracadute';

  @override
  String get videoEditorTextLookStrength => 'Intensità dell\'effetto';

  @override
  String get videoEditorTextLineHeight => 'Altezza riga';

  @override
  String get videoEditorTextLetterSpacing => 'Spaziatura lettere';

  @override
  String get videoEditorTextBold => 'Grassetto';

  @override
  String get videoEditorTextItalic => 'Corsivo';

  @override
  String get videoEditorTextUnderline => 'Sottolineato';

  @override
  String get videoEditorTextStrikethrough => 'Barrato';

  @override
  String get videoEditorTextUppercase => 'Maiuscolo';

  @override
  String get videoEditorTextCurve => 'Curvatura';

  @override
  String get videoEditorTextStyleFormat => 'Formato';

  @override
  String get videoEditorTextThickness => 'Spessore';

  @override
  String get videoEditorTextStrength => 'Intensità';

  @override
  String get videoEditorTextStyleInUse => 'In uso';

  @override
  String get videoEditorTextFillSolid => 'Tinta unita';

  @override
  String get videoEditorTextFillGradient => 'Sfumatura';

  @override
  String get videoEditorTextGradientPresets => 'Predefiniti';

  @override
  String get videoEditorTextGradientColors => 'Colori';

  @override
  String get videoEditorTextGradientAddColor => 'Aggiungi colore';

  @override
  String get videoEditorTextGradientRemoveColor => 'Rimuovi l\'ultimo colore';

  @override
  String get videoEditorTextGradientSunset => 'Tramonto';

  @override
  String get videoEditorTextGradientOcean => 'Oceano';

  @override
  String get videoEditorTextGradientRainbow => 'Arcobaleno';

  @override
  String get videoEditorTextGradientMint => 'Menta';

  @override
  String get videoEditorTextGradientCandy => 'Caramella';

  @override
  String get videoEditorTextGradientAurora => 'Aurora';

  @override
  String get videoEditorTextGradientLeftToRight => 'Da sinistra a destra';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Dall\'alto a sinistra al basso a destra';

  @override
  String get videoEditorTextGradientTopToBottom => 'Dall\'alto in basso';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Dall\'alto a destra al basso a sinistra';

  @override
  String get videoEditorTextGradientRightToLeft => 'Da destra a sinistra';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Dal basso a destra all\'alto a sinistra';

  @override
  String get videoEditorTextGradientBottomToTop => 'Dal basso in alto';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Dal basso a sinistra all\'alto a destra';

  @override
  String get videoEditorFontSemanticLabel => 'Carattere';

  @override
  String get videoEditorFontCategorySans => 'Senza grazie';

  @override
  String get videoEditorFontCategoryHeadline => 'Titoli';

  @override
  String get videoEditorFontCategoryScript => 'Calligrafici e a mano';

  @override
  String get videoEditorFontCategorySerif => 'Con grazie';

  @override
  String get videoEditorFontCategoryEffect => 'Contorno ed effetti';

  @override
  String get videoEditorFontCategoryMono => 'Mono e tech';

  @override
  String get videoEditorFontCategoryThemed => 'A tema';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Altri alfabeti';

  @override
  String get videoEditorStickerCategoryParty => 'Festa e musica';

  @override
  String get videoEditorStickerCategoryHands => 'Mani e volti';

  @override
  String get videoEditorStickerCategoryRetro => 'Retrò e tecnologia';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport e viaggi';

  @override
  String get videoEditorStickerCategorySigns => 'Cartelli';

  @override
  String get videoEditorStickerCategoryEveryday => 'Quotidiano e bellezza';

  @override
  String get videoEditorNoStickersFound => 'Nessuno sticker trovato';

  @override
  String get videoEditorNoStickersAvailable => 'Nessuno sticker disponibile';

  @override
  String get videoEditorFailedLoadStickers =>
      'Impossibile caricare gli sticker';

  @override
  String get videoEditorVoiceOverLabel => 'Voce fuori campo';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Registrazione $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel =>
      'Registra una voce fuori campo';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Avvia registrazione';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Ferma registrazione';

  @override
  String get videoEditorVoiceOverHint =>
      'Tocca per registrare. Aggiungi tutte le riprese che vuoi.';

  @override
  String get videoEditorCensorHint => 'Trascina sopra ciò che vuoi nascondere.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registrazioni',
      one: '1 registrazione',
      zero: 'Ancora nessuna registrazione',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Elimina l’ultima registrazione';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Serve l’accesso al microfono';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Consenti l’accesso al microfono per registrare una voce fuori campo.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Apri impostazioni';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Registrazione avviata';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Registrazione salvata';

  @override
  String get videoEditorVoiceOverTooLong =>
      'La registrazione è più lunga del tuo video';

  @override
  String get videoEditorPlaySemanticLabel => 'Riproduci';

  @override
  String get videoEditorPauseSemanticLabel => 'Pausa';

  @override
  String get videoEditorVolumeSemanticLabel => 'Regola volume';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Scorri per regolare';

  @override
  String get videoEditorDetachLabel => 'Stacca';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Stacca la clip selezionata dalla timeline';

  @override
  String get videoEditorDetachTitle => 'Stacca la clip';

  @override
  String get videoEditorDetachDescription =>
      'La clip passa sulla tela, dove puoi metterla dove vuoi. Cosa prende il suo posto sulla timeline?';

  @override
  String get videoEditorDetachReplaceRemove => 'Niente';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Chiudi il vuoto: tutto quello che segue inizia prima.';

  @override
  String get videoEditorDetachReplaceColor => 'Colore';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Tiene un colore pieno per quanto durava la clip.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Scatta una foto che ne tenga il posto.';

  @override
  String get videoEditorDetachedClipLabel => 'Clip staccata';

  @override
  String get videoEditorDetachProgressLabel => 'Sto staccando la clip…';

  @override
  String get videoEditorDetachFailed =>
      'Non è stato possibile staccare quella clip. La timeline resta invariata.';

  @override
  String get videoEditorFreezeFrameLabel => 'Congela';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Congela il fotogramma sotto la testina di riproduzione';

  @override
  String get videoEditorFreezeFrameProgressLabel =>
      'Sto congelando il fotogramma…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Non è stato possibile congelare quel fotogramma. La timeline resta invariata.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Sposta la testina di riproduzione sulla clip selezionata per congelare un fotogramma.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Impossibile caricare quella foto.';

  @override
  String get videoEditorReattachLabel => 'Rimetti';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Rimetti la clip selezionata nella timeline';

  @override
  String get videoEditorBackdropLabel => 'Sfondo';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Cambia lo sfondo che tiene questo posto';

  @override
  String get videoEditorBackdropTitle => 'Cambia sfondo';

  @override
  String get videoEditorBackdropDescription =>
      'Questo posto tiene un fermo immagine per quanto durava la clip che hai staccato. Cosa deve mostrare?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Scegli un colore pieno, o ritocca quello che c\'è.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Scatta una nuova foto per tenere il posto.';

  @override
  String get videoEditorBackdropProgressLabel => 'Sto cambiando lo sfondo…';

  @override
  String get videoEditorBackdropFailed =>
      'Non è stato possibile cambiare quello sfondo. Il posto tiene ancora quello di prima.';

  @override
  String get videoEditorChromaKeyLabel => 'Maschera colore';

  @override
  String get videoEditorChromaKeyTitle => 'Maschera colore';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Imposta una maschera colore per questa clip';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Annulla le modifiche alla maschera colore';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel =>
      'Applica la maschera colore';

  @override
  String get videoEditorOpacityLabel => 'Opacità';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Imposta quanto è trasparente il livello selezionato';

  @override
  String get videoEditorBlendLabel => 'Fusione';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Fondi il livello selezionato con il video sottostante';

  @override
  String get videoEditorBlendModeNormal => 'Normale';

  @override
  String get videoEditorBlendModeMultiply => 'Moltiplica';

  @override
  String get videoEditorBlendModeScreen => 'Scolora';

  @override
  String get videoEditorBlendModeOverlay => 'Sovrapponi';

  @override
  String get videoEditorBlendModeSoftLight => 'Luce soffusa';

  @override
  String get videoEditorBlendModeDarken => 'Scurisci';

  @override
  String get videoEditorBlendModeLighten => 'Schiarisci';

  @override
  String get videoEditorBlendModeAdd => 'Aggiungi';

  @override
  String get videoEditorBlendModeDifference => 'Differenza';

  @override
  String get videoEditorShapeMaskLabel => 'Maschera forma';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Mostra l\'elemento selezionato dentro una forma';

  @override
  String get videoEditorShapeMaskHint =>
      'Trascina per spostare la forma. Pizzica per ridimensionarla o ruotarla, oppure trascina una maniglia per allungarla.';

  @override
  String get videoEditorShapeMaskNone => 'Nessuna';

  @override
  String get videoEditorShapeMaskCustom => 'Personalizzata';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Tocca per posizionare dei punti intorno all\'area.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Tocca il primo punto per chiudere la forma.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Trascina un punto per spostarlo. Trascina un cerchietto per aggiungere un punto.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Elimina punto';

  @override
  String get videoEditorShapeMaskCircle => 'Cerchio';

  @override
  String get videoEditorShapeMaskRectangle => 'Rettangolo';

  @override
  String get videoEditorShapeMaskHeart => 'Cuore';

  @override
  String get videoEditorShapeMaskStar => 'Stella';

  @override
  String get videoEditorShapeMaskTriangle => 'Triangolo';

  @override
  String get videoEditorShapeMaskDiamond => 'Rombo';

  @override
  String get videoEditorShapeMaskHexagon => 'Esagono';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Nuvoletta';

  @override
  String get videoEditorShapeMaskLinear => 'Lineare';

  @override
  String get videoEditorShapeMaskInvert => 'Inverti';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Morbidezza';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Netto';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Morbido';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Angoli';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Squadrati';

  @override
  String get videoEditorShapeMaskCornersRound => 'Arrotondati';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Aggiungi un fotogramma chiave, sposta la testina di riproduzione, poi riapri la maschera per spostare, ridimensionare, ruotare o ammorbidire la forma. Scorre da un fotogramma chiave all\'altro.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Modifica i fotogrammi chiave della maschera forma';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Sfondo';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Rilevamento automatico';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Verde';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Blu';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Colore da mascherare';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Intensità';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Quanto del colore mascherato sparisce';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Bordo morbido';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Ammorbidisce il ritaglio così i capelli non si frastagliano';

  @override
  String get videoEditorChromaKeySpillLabel => 'Togli la tinta';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Toglie la tinta del colore mascherato dal soggetto';

  @override
  String get videoEditorChromaKeyFineTune => 'Regolazione fine';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Sostituisci con';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Niente';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Nero';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Colore';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Quello che c\'è dietro la clip si vede in trasparenza.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Vuoi cambiare sfondo? Va bene un colore acceso o un muro bianco illuminato in modo uniforme, purché riempia tutta l\'inquadratura e tu non indossi lo stesso colore.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Nessun colore uniforme sui bordi dell\'inquadratura. Scegli il colore a mano.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Leggere la clip ha richiesto troppo tempo. Riprova con «Rilevamento automatico» oppure scegli il colore a mano.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Tocca il colore da togliere';

  @override
  String get videoEditorChromaKeyDetecting => 'Cerco il colore da togliere…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Scegli una clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'La tua libreria è vuota. Salva prima una clip, poi usala come sfondo.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Impossibile caricare quell\'immagine.';

  @override
  String get videoEditorChromaKeyRemove => 'Rimuovi la maschera colore';

  @override
  String get videoEditorChromaKeyFailed =>
      'Non è stato possibile applicare la maschera colore. La clip resta invariata.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Non è stato possibile rimuovere la maschera colore. La clip resta invariata.';

  @override
  String get videoEditorChromaKeyApplying => 'Applico la maschera colore…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Questo dispositivo non può mostrare l\'anteprima dal vivo. Le tue impostazioni valgono comunque in esportazione.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Elimina';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Elimina elemento selezionato';

  @override
  String get videoEditorStopMotionFramesPerImageLabel =>
      'Fotogrammi per immagine';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotogrammi',
      one: '1 fotogramma',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Fotogrammi';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count fotogrammi per immagine';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Fotogramma stop-motion $position di $total';
  }

  @override
  String get videoEditorEditLabel => 'Modifica';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Modifica elemento selezionato';

  @override
  String get videoEditorDuplicateLabel => 'Duplica';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplica elemento selezionato';

  @override
  String get videoEditorCombineLabel => 'Unisci';

  @override
  String get videoEditorSeparateLabel => 'Separa';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Separa il disegno nei suoi tratti';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Unisci i disegni selezionati in un unico livello';

  @override
  String get videoEditorSplitLabel => 'Dividi';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Dividi clip selezionato';

  @override
  String get videoEditorExtractAudioLabel => 'Estrai audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Estrai audio dal clip e silenzia l\'originale';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Impossibile estrarre l\'audio: il clip non è disponibile localmente.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Impossibile estrarre l\'audio. Riprova.';

  @override
  String get videoEditorSpeedLabel => 'Velocità';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Imposta la velocità di riproduzione per il clip selezionato';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Imposta la velocità di riproduzione per il suono selezionato';

  @override
  String get videoEditorReverseLabel => 'Inverti';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Attiva o disattiva la riproduzione inversa per il clip selezionato';

  @override
  String get videoEditorReverseProgressLabel =>
      'Un momento, stiamo invertendo la clip';

  @override
  String get videoEditorTransformLabel => 'Trasforma';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Ritaglia, ruota o capovolgi il clip selezionato';

  @override
  String get videoEditorTransformProgressLabel =>
      'Un momento, stiamo trasformando il tuo clip';

  @override
  String get videoEditorTransformFailed =>
      'Impossibile trasformare il clip. Riprova.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Impossibile trasformare: il clip non è disponibile localmente.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Ritaglia, ruota o capovolgi il fotogramma selezionato';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Un attimo, stiamo trasformando il tuo fotogramma';

  @override
  String get videoEditorTransformFrameFailed =>
      'Impossibile trasformare il fotogramma. Riprova.';

  @override
  String get videoEditorTransformRotateLabel => 'Ruota';

  @override
  String get videoEditorTransformFlipLabel => 'Capovolgi';

  @override
  String get videoEditorTransformResetLabel => 'Reimposta';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Applica trasformazione';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Annulla trasformazione';

  @override
  String get videoEditorTransformPlayLabel => 'Riproduci';

  @override
  String get videoEditorTransformPauseLabel => 'Pausa';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Impossibile invertire: il clip non è disponibile localmente.';

  @override
  String get videoEditorReverseFailed =>
      'Impossibile invertire il clip. Riprova.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Attiva o disattiva il boomerang per il clip selezionato';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Trasforma i clip selezionati in un boomerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Un momento, stiamo creando il tuo boomerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Un boomerang riproduce il filmato due volte. Prima accorcialo a $seconds s o meno.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Impossibile creare il boomerang: il clip non è disponibile localmente.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Il filmato originale non c\'è più, quindi questo clip resta un boomerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Impossibile creare il boomerang. Riprova.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilizza';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Attiva o disattiva la stabilizzazione per il clip selezionato';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Un momento, stiamo stabilizzando il tuo clip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Ingrandisce leggermente per stabilizzare l\'inquadratura.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Un momento, stiamo ripristinando l\'originale';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Impossibile stabilizzare: il clip non è disponibile localmente.';

  @override
  String get videoEditorStabilizeFailed =>
      'Impossibile stabilizzare il clip. Riprova.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Il filmato originale non c\'è più, quindi questo clip resta stabilizzato.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Impossibile disattivare la stabilizzazione. Riprova.';

  @override
  String get videoEditorSpeedSheetTitle => 'Velocità del clip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Velocità del suono';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Velocità $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Costante';

  @override
  String get videoEditorSpeedModeCurve => 'Curva';

  @override
  String get videoEditorSpeedSmoothTitle => 'Rallentatore fluido';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Fonde i fotogrammi perché il rallentatore scorra. I movimenti veloci possono lasciare scie.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Rallenta la clip sotto 1× per renderla fluida.';

  @override
  String get videoEditorSpeedCurveCustom => 'Personalizzata';

  @override
  String get videoEditorSpeedCurveMontage => 'Montaggio';

  @override
  String get videoEditorSpeedCurveHero => 'Eroe';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Entrata rapida';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Uscita rapida';

  @override
  String get videoEditorSpeedCurveHint =>
      'Trascina un punto in alto per accelerare, in basso per rallentare';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Punto di velocità $index di $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Dura $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Dissolvenza';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Imposta la dissolvenza in entrata e in uscita del suono selezionato';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Imposta la dissolvenza in entrata e in uscita dell\'effetto selezionato';

  @override
  String get videoEditorFadeSheetTitle => 'Dissolvenza in entrata e in uscita';

  @override
  String get videoEditorFadeInLabel => 'Dissolvenza in entrata';

  @override
  String get videoEditorFadeOutLabel => 'Dissolvenza in uscita';

  @override
  String get videoEditorDuckingLabel => 'Attenuazione';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Abbassa il suono selezionato mentre qualcuno parla';

  @override
  String get videoEditorFitClipsLabel => 'Adatta clip';

  @override
  String get videoEditorFitClipsSemanticLabel => 'Adatta i clip a questo suono';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Sblocca i clip da questo suono';

  @override
  String get videoEditorClipsFitToSound =>
      'I clip seguono il suono. Se ne tagli uno, gli altri si adattano.';

  @override
  String get videoEditorClipsUnlockedFromSound => 'Clip sbloccati dal suono.';

  @override
  String get videoEditorClipsCannotFitSound => 'Troppi clip per questo suono.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clip bloccati su questo suono';

  @override
  String get videoEditorDuckingSheetTitle => 'Spazio alle voci';

  @override
  String get videoEditorDuckingSwitchLabel => 'Abbassa mentre qualcuno parla';

  @override
  String get videoEditorDuckingDescription =>
      'Si abbassa ogni volta che parla la voce fuori campo, poi torna su.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Registra una voce fuori campo e questo suono si abbasserà ogni volta che parli.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Quanto più basso';

  @override
  String get videoEditorVoiceEffectLabel => 'Voce';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Aggiungi un effetto voce al suono selezionato';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Effetti voce';

  @override
  String get videoEditorVoiceEffectOriginal => 'Originale';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Scoiattolo';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Profonda';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Eco';

  @override
  String get videoEditorVoiceEffectReverb => 'Riverbero';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefono';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafono';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Sott\'acqua';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Tonalità';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Proprio come registrata';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Acuta e stridula';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Bassa e possente';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Piatta e metallica';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Rimbalza ancora e ancora';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Risuona come in una grande sala';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Sottile, come in un vecchio telefono';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription =>
      'Forte e gracchiante';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Ovattata e ondeggiante';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Lenta, bassa e sognante';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Meno rumore';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Elimina fruscio, ventole e rumore della stanza';

  @override
  String get videoEditorVoiceEffectApplying =>
      'Applicazione dell\'effetto voce';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Impossibile cambiare la voce. Riprova.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Cambia bassi, medi e alti della clip selezionata';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Cambia bassi, medi e alti del suono selezionato';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizzatore';

  @override
  String get videoEditorEqualizerVoice => 'Voce chiara';

  @override
  String get videoEditorEqualizerBassy => 'Più bassi';

  @override
  String get videoEditorEqualizerBright => 'Più brillante';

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
      'Trascina un punto in alto o in basso';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Abbassa $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Alza $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transizione';

  @override
  String get videoEditorTransitionNone => 'Nessuna';

  @override
  String get videoEditorTransitionDissolve => 'Dissolvenza incrociata';

  @override
  String get videoEditorTransitionFadeToBlack => 'Dissolvenza in nero';

  @override
  String get videoEditorTransitionFadeToWhite => 'Dissolvenza in bianco';

  @override
  String get videoEditorTransitionSlide => 'Scorrimento';

  @override
  String get videoEditorTransitionPush => 'Spinta';

  @override
  String get videoEditorTransitionWipe => 'Tendina';

  @override
  String get videoEditorTransitionZoomIn => 'Zoom avanti';

  @override
  String get videoEditorTransitionZoomOut => 'Zoom indietro';

  @override
  String get videoEditorTransitionSpin => 'Rotazione';

  @override
  String get videoEditorTransitionWhipPan => 'Panoramica a schiaffo';

  @override
  String get videoEditorTransitionBlur => 'Sfocatura';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Lampo';

  @override
  String get videoEditorTransitionIris => 'Iride';

  @override
  String get videoEditorTransitionStretch => 'Allungamento';

  @override
  String get videoEditorTransitionLightLeak => 'Fuga di luce';

  @override
  String get videoEditorTransitionClockWipe => 'Tendina a orologio';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Tendina diagonale';

  @override
  String get videoEditorTransitionFlip => 'Capovolgimento';

  @override
  String get videoEditorTransitionCube => 'Cubo';

  @override
  String get videoEditorTransitionInk => 'Inchiostro';

  @override
  String get videoEditorTransitionGlass => 'Vetro rotto';

  @override
  String get videoEditorTransitionWave => 'Onda d\'acqua';

  @override
  String get videoEditorTransitionSmoke => 'Fumo';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Modifica transizione';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Transizione in loop';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Modifica transizione in loop';

  @override
  String get videoEditorTransitionDuration => 'Durata';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Ridotta per non sovrapporsi alla transizione adiacente.';

  @override
  String get videoEditorTransitionCurve => 'Curva';

  @override
  String get videoEditorTransitionDirection => 'Direzione';

  @override
  String get videoEditorTransitionDirectionLeft => 'Sinistra';

  @override
  String get videoEditorTransitionDirectionRight => 'Destra';

  @override
  String get videoEditorTransitionDirectionUp => 'Su';

  @override
  String get videoEditorTransitionDirectionDown => 'Giù';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'In alto a sinistra';

  @override
  String get videoEditorTransitionDirectionUpRight => 'In alto a destra';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'In basso a sinistra';

  @override
  String get videoEditorTransitionDirectionDownRight => 'In basso a destra';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Curva di animazione $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animazione';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Modifica animazione livello';

  @override
  String get videoEditorKeyframeAdd => 'Aggiungi fotogramma chiave';

  @override
  String get videoEditorKeyframeRemove => 'Rimuovi fotogramma chiave';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Vai al fotogramma chiave a $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Fotogrammi chiave';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Modifica i fotogrammi chiave del livello';

  @override
  String get videoEditorKeyframesHint =>
      'Aggiungi un fotogramma chiave, sposta la testina di riproduzione, poi sposta, ridimensiona o ruota il livello. Scorre da un fotogramma chiave all\'altro.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Aggiungi un fotogramma chiave, sposta la testina di riproduzione, poi trascina, ingrandisci o ruota il video. Scorre da un fotogramma chiave all\'altro.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Sposta, ingrandisci e ruota la clip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Testina di riproduzione nella clip';

  @override
  String get videoEditorTrackLabel => 'Traccia';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Fai seguire al livello qualcosa che si muove';

  @override
  String get videoEditorTrackRegionHint => 'Inquadra ciò che deve seguire';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Ridimensiona il riquadro';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Avvia il tracciamento';

  @override
  String get videoEditorTrackProgressLabel => 'Lo seguo lungo il clip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Il tracciamento non funziona su questo clip.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Impossibile seguirlo. Inquadra qualcosa con più dettagli.';

  @override
  String get videoEditorTrackFailed =>
      'Il tracciamento non è riuscito. Riprova.';

  @override
  String get videoEditorTrackLostPartway =>
      'Perso di vista a metà strada. Da lì il livello resta fermo.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Fai seguire all\'effetto qualcosa che si muove';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Perso di vista a metà strada. Da lì l\'effetto resta fermo.';

  @override
  String get videoEditorEffectFollowsFramed => 'Segue ciò che hai inquadrato';

  @override
  String get videoEditorEffectStopFollowing => 'Smetti di seguire';

  @override
  String get videoEditorLoopLabel => 'Allinea loop';

  @override
  String get videoEditorLoopSemanticLabel => 'Allinea loop';

  @override
  String get videoEditorLoopAlreadySmooth => 'Va già in loop in modo fluido.';

  @override
  String get videoEditorLoopFailed =>
      'Impossibile controllare il loop. Riprova.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Non è possibile allineare questo loop';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Allinea loop fa combaciare la fine del tuo video con l’inizio, così si ripete senza un salto visibile.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Qui l’ultima immagine è troppo diversa dalla prima. Funziona meglio quando il video finisce com’è iniziato.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Servono clip video semplici, senza transizioni, curve di velocità, maschere, fotogrammi chiave, foto o stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Funziona solo con video fino a $seconds secondi.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'La tua ultima modifica è ancora in elaborazione. Riprova tra un momento.';

  @override
  String get videoEditorKeyframeEffect => 'Effetto';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Movimento dal fotogramma chiave $from al $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Entrata';

  @override
  String get videoEditorLayerAnimationLeave => 'Uscita';

  @override
  String get videoEditorLayerAnimationFade => 'Dissolvenza';

  @override
  String get videoEditorLayerAnimationScale => 'Scala';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Scala da';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Ciclo';

  @override
  String get videoEditorLayerAnimationWiggle => 'Oscillazione';

  @override
  String get videoEditorLayerAnimationBounce => 'Rimbalzo';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Macchina da scrivere';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Parola per parola';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Tratto per tratto';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulsazione';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Riduci a';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Inclinazione';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Altezza';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Di lato';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Dall\'alto in basso';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Punto personalizzato';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Tocca il video nel punto da cui deve entrare';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Tocca il video nel punto verso cui deve uscire';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Termina modifica timeline';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Riproduci anteprima';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel =>
      'Metti in pausa anteprima';

  @override
  String get videoEditorAudioUntitledSound => 'Suono senza titolo';

  @override
  String get videoEditorAudioUseSound => 'Usa';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Apri dettagli del suono';

  @override
  String get videoEditorAudioFileMissing =>
      'File audio non più su questo dispositivo';

  @override
  String get videoEditorAudioUntitled => 'Senza titolo';

  @override
  String get videoEditorAudioAddAudio => 'Aggiungi audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'Nessun suono disponibile';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'I suoni appariranno qui quando i creator condivideranno audio';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Impossibile caricare i suoni';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Seleziona il segmento audio per il tuo video';

  @override
  String get videoEditorAudioSnapToBeat => 'Aggancia al ritmo';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count battiti',
      many: '$count battiti',
      one: '1 battito',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Durata del loop';

  @override
  String get videoEditorAudioCategoryCommunity => 'Comunità';

  @override
  String get videoEditorAudioCategoryMySounds => 'I miei suoni';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Effetti';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Strumento gomma';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel =>
      'Strumento evidenziatore';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Strumento matita';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Strumento neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Strumento arcobaleno';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Strumento calligrafia';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Evita di posizionare contenuti dietro queste aree.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originali';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Non siamo riusciti a scaricare l’animazione di $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Non siamo riusciti a scaricare un effetto di questo video. L’anteprima va avanti senza.';

  @override
  String get videoEditorLookBlocked =>
      'Un effetto di questo video non è più disponibile e non viene più mostrato.';

  @override
  String get videoEditorEffectUnsupported =>
      'Un effetto di questo video non funziona su questo dispositivo e non viene mostrato.';

  @override
  String get videoEditorStickersStill => 'Statici';

  @override
  String get videoEditorStickersAnimated => 'Animati';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Sticker statici o animati';

  @override
  String get videoEditorStickerSearchHint => 'Cerca sticker...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Menzione';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Audio';

  @override
  String get videoEditorSocialStickerMentionSample => 'tuonome';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Scegli qualcuno';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Viene menzionato nel tuo post e riceve una notifica.';

  @override
  String get videoEditorSocialStickerCrew => 'Crew';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first e $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count in più',
      many: '+$count in più',
      one: '+$count in più',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Giulia';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Luca';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Aggiungi qualcuno';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Rimuovi $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Trascina per riordinare $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Aggiungi almeno due persone.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Uno sticker non può contenere più persone di così.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Ogni persona viene menzionata nel tuo post e riceve una notifica.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Scrivi un hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Viene aggiunto anche agli hashtag del tuo post.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Una riga del testo (facoltativo)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Indirizzo web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Titolo (facoltativo)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'L\'indirizzo viene aggiunto al tuo post.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Non è ancora un indirizzo web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Tutte le mie ricette';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Titolo';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Scegli una delle tue liste pubbliche. Toccando lo sticker, si apre.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Ancora nessuna lista pubblica. Qui compaiono le liste che rendi pubbliche sul tuo profilo.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Gli altri non vedono le tue liste private. Rendine pubblica una sul tuo profilo per sceglierla qui.';

  @override
  String get videoEditorSocialStickerChallenge => 'Sfida';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Toccandolo, si apre la sfida e si può partecipare.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interattivi';

  @override
  String get videoEditorSocialStickerCountdown => 'Conto alla rovescia';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Estate';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Per cosa stai facendo il conto alla rovescia?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Chi guarda vede il tempo che manca e può impostare un promemoria.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Quel momento è passato. Scegline uno nuovo.';

  @override
  String get videoEditorSocialStickerRsvp => 'Ci sono';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sessione skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Cosa succede?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Chi guarda può dire che ci sarà e ricevere un promemoria all\'inizio.';

  @override
  String get videoEditorSocialStickerReply => 'Risposta';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Toccandolo, si vede a cosa stai rispondendo.';

  @override
  String get videoEditorSocialStickerPoll => 'Sondaggio';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Slider';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Quale?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Sì';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'No';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine è nato nel…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'Quanta fame hai?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Fai una domanda';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Risposta $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Rimuovi la risposta $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Segna la risposta $number come giusta';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Aggiungi risposta';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Chi guarda vede i risultati dopo aver votato. I voti sono pubblici.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Spunta la risposta giusta. Chi guarda la vede dopo aver risposto.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Chi guarda trascina l\'emoji per rispondere e vede dove finisce in media.';

  @override
  String get videoEditorSocialStickerQuestion => 'Domanda';

  @override
  String get videoEditorSocialStickerAddYours => 'Tocca a te';

  @override
  String get videoEditorSocialStickerReplies => 'Risposte';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Chiedimi qualsiasi cosa';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Mostra la tua postazione';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Rispondi con un video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'La tua domanda';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Cosa devono mostrare le persone?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Titolo';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Le risposte ti arrivano come messaggi privati.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Chi guarda risponde con un proprio video. Ogni risposta riceve questo hashtag e rimanda al tuo video.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Mostra chi ha risposto a questo video con un video. Chi guarda lo tocca per vedere le risposte.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Chi può rispondere';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Chiunque';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Chi segui';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Solo io';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Possono partecipare solo le persone che segui. Le altre vedono lo sticker non appena qualcuno ha partecipato.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Lo sticker mostra solo le risposte video delle persone che segui. Le altre persone lo vedono non appena una di loro ha risposto.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Puoi partecipare solo tu. Lo sticker resta invisibile a chiunque altro finché non partecipi.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Lo sticker mostra solo le tue risposte video. Resta invisibile a chiunque altro finché non rispondi.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Questo sticker resta in questo riquadro così chi guarda può toccarlo';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nota';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Vinile';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Cassetta';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizzatore';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Lettore';

  @override
  String get videoEditorInfoStickerTime => 'Ora';

  @override
  String get videoEditorInfoStickerDate => 'Data';

  @override
  String get videoEditorInfoStickerLocation => 'Luogo';

  @override
  String get videoEditorInfoStickerWeather => 'Meteo';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitudine';

  @override
  String get videoEditorInfoStickerBattery => 'Batteria';

  @override
  String get videoEditorInfoStickerStyleLight => 'Chiaro';

  @override
  String get videoEditorInfoStickerStyleDark => 'Scuro';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Verde';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Contorno';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digitale';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analogico';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Vetro';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Giallo';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Semplice';

  @override
  String get videoEditorInfoStickerChangePlace => 'Cambia luogo';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'La ricerca dei luoghi non è disponibile su questo dispositivo.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Registrazione · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Ora · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Oggi · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Contagiorni';

  @override
  String get videoEditorInfoStickerSun => 'Sole';

  @override
  String get videoEditorInfoStickerMoon => 'Luna';

  @override
  String get videoEditorInfoStickerRecTimer => 'Timer REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Pellicola';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Videocamera';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Giorno $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Giorno $day di $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Giorno';

  @override
  String get videoEditorInfoStickerDayTotalLabel =>
      'Giorni totali (facoltativo)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Spillo';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bandiera';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globo';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Mappa';

  @override
  String get videoEditorInfoStickerMoonNew => 'Luna nuova';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Luna crescente';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Primo quarto';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Gibbosa crescente';

  @override
  String get videoEditorInfoStickerMoonFull => 'Luna piena';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Gibbosa calante';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Ultimo quarto';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Luna calante';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Cerca una città o un luogo';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Nessun luogo trovato';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Impossibile cercare i luoghi. Riprova.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Nel tuo video finisce solo il nome del luogo, mai la tua posizione esatta.';

  @override
  String get videoEditorInfoStickerLoading => 'Caricamento…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Impossibile caricare. Riprova.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Dati di MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Per i video più vecchi non c\'è il meteo, quindi questo è il meteo di adesso.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Soleggiato';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Notte serena';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy =>
      'Parzialmente nuvoloso';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Nuvoloso';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Nebbia';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Pioggia';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Rovesci';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Neve';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Temporale';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Gli orari sono nel fuso orario del tuo telefono.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatura';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unità';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Livello batteria';

  @override
  String get videoEditorInfoStickerAdd => 'Aggiungi sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Seleziona carattere';

  @override
  String get videoEditorFontUnknown => 'Sconosciuto';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'La testina di riproduzione deve essere all\'interno del clip selezionato per dividerlo.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Rifila inizio';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Rifila fine';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Trascina le maniglie per regolare la durata del clip';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Trascinamento clip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index di $total, $duration secondi';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Tieni premuto per riordinare';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Sposta a sinistra';

  @override
  String get videoEditorTimelineClipMoveRight => 'Sposta a destra';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index di $total, selezionata';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index di $total, non selezionata';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Seleziona';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Seleziona più clip';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Termina selezione';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip selezionate',
      one: '1 clip selezionata',
      zero: 'Nessuna clip selezionata',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Termina la selezione dei disegni';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Elimina i disegni selezionati';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count disegni selezionati',
      one: '1 disegno selezionato',
      zero: 'Nessun disegno selezionato',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Termina la selezione degli sticker';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Elimina gli sticker selezionati';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sticker selezionati',
      many: '$count di sticker selezionati',
      one: '1 sticker selezionato',
      zero: 'Nessuno sticker selezionato',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Unisci gli sticker selezionati in un unico livello';

  @override
  String get videoEditorCopyStyleLabel => 'Copia stile';

  @override
  String get videoEditorPasteStyleLabel => 'Incolla stile';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Copia lo stile di questa clip';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Copia lo stile di questo livello';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Incolla lo stile copiato su questa clip';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Incolla lo stile copiato su questo livello';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Incolla lo stile copiato sulle clip selezionate';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Incolla lo stile copiato sui livelli selezionati';

  @override
  String get videoEditorStyleCopied => 'Stile copiato';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Non è stato possibile incollare la maschera colore su $count clip. Il resto dello stile è applicato.',
      many:
          'Non è stato possibile incollare la maschera colore su $count di clip. Il resto dello stile è applicato.',
      one:
          'Non è stato possibile incollare la maschera colore su $count clip. Il resto dello stile è applicato.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count livelli selezionati',
      many: '$count di livelli selezionati',
      one: '$count livello selezionato',
      zero: 'Nessun livello selezionato',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Elimina i livelli selezionati';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Termina la selezione dei livelli';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Seleziona più livelli';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sticker',
      many: '$count di sticker',
      one: '1 sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Unisci';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Unisci le clip selezionate';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Elimina le clip selezionate';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Elimina i fotogrammi selezionati';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Inverti i fotogrammi selezionati';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplica i fotogrammi selezionati';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Il tuo video deve durare almeno ${seconds}s: scatta ancora qualche fotogramma.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Un momento, stiamo unendo le tue clip';

  @override
  String get videoEditorMergeFailed => 'Impossibile unire le clip. Riprova.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Un momento, stiamo trasformando i tuoi scatti in una clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Non è stato possibile trasformare quegli scatti in una clip. La timeline resta invariata.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Un momento, stiamo trasformando la tua clip in scatti';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Non è stato possibile trasformare quella clip in scatti. La timeline resta invariata.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Non è stato possibile trovare quegli scatti. La timeline resta invariata.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Tieni premuto per trascinare';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Timeline video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, selezionato';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Chiudi selettore colore';

  @override
  String get videoEditorPickColorTitle => 'Scegli colore';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Conferma colore';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Scegli un colore dal video';

  @override
  String get videoEditorEyedropperHint =>
      'Tocca e trascina per scegliere un colore';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Smetti di scegliere un colore';

  @override
  String get videoEditorHueSemanticLabel => 'Tonalità';

  @override
  String get videoEditorLevelSemanticLabel => 'Livello';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Dimensione del pennello';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Impostazioni animazione';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animazione';

  @override
  String get videoEditorDrawFrameModeLabel =>
      'Disegna fotogramma per fotogramma';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Ogni disegno resta visibile per un istante, poi arriva il successivo, come in un flipbook.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Durata del fotogramma';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Fino alla fine';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Mostra i fotogrammi precedenti';

  @override
  String get videoEditorDrawOnionSkinOff => 'Disattivato';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Fotogramma $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Fotogramma $current di $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel =>
      'Fotogramma precedente';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Fotogramma successivo';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Chiudi dettagli del post';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Chiudi finestra di aiuto';

  @override
  String get videoMetadataGotItButton => 'Capito!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Limite di 64 KB raggiunto. Rimuovi alcuni contenuti per continuare.';

  @override
  String get videoMetadataExpirationLabel => 'Scadenza';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Seleziona tempo di scadenza';

  @override
  String get videoMetadataScheduleLabel => 'Orario di pubblicazione';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Scegli l’orario di pubblicazione';

  @override
  String get videoMetadataScheduleNow => 'Ora';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Stasera alle $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Domani alle $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Scegli data e ora';

  @override
  String get videoMetadataSchedulePickerTitle => 'Quando deve uscire?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Lascia almeno $minutes minuti.',
      one: 'Lascia almeno $minutes minuto.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'È a più di $days giorni. Scegli qualcosa di più vicino.',
      one: 'È a più di $days giorno. Scegli qualcosa di più vicino.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Programma';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Programma questo video per $time';
  }

  @override
  String get videoAudienceLabel => 'Pubblico';

  @override
  String get videoAudienceEveryone => 'Chiunque';

  @override
  String get videoAudienceOnlyMe => 'Solo io';

  @override
  String get videoAudienceLocalHelp =>
      'Si salva nelle bozze solo su questo dispositivo. Scegli Chiunque per pubblicare.';

  @override
  String get videoAudiencePrivateHelp =>
      'Carica il video, ma solo tu puoi vederlo su Divine. Potrai renderlo pubblico più tardi.';

  @override
  String get privateVideoUploaded =>
      'Il tuo video è caricato e solo tu puoi vederlo. Sul tuo profilo ha un lucchetto.';

  @override
  String get privateVideoHideTitle => 'Rendere privato questo video?';

  @override
  String get privateVideoHideMessage =>
      'Sparisce dai feed, dalla ricerca e dal tuo profilo pubblico su Divine. Mi piace, commenti e loop restano salvati e tornano se lo rendi di nuovo pubblico. Le copie fuori da Divine, o quelle salvate da altre persone, possono restare online.';

  @override
  String get privateVideoHideConfirm => 'Rendi privato';

  @override
  String get privateVideoHidden =>
      'Ora su Divine questo video lo vedi solo tu. Sul tuo profilo ha un lucchetto.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Il video ora è nascosto su Divine, ma il file si apre ancora con il link diretto.';

  @override
  String get privateVideoFileOpenTitle => 'Il file del video è ancora aperto';

  @override
  String get privateVideoFileOpenMessage =>
      'Il post è nascosto, ma il file si può ancora riprodurre con il link diretto.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Questo video potrebbe non essere del tutto nascosto';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Altre persone potrebbero ancora vederlo o aprire il file con il link diretto. Se riprovare non basta, aspetta qualche minuto.';

  @override
  String get privateVideoChangeFailed =>
      'Impossibile cambiare chi può vedere questo video. Riprova.';

  @override
  String get privateVideoLimitReached =>
      'Hai raggiunto il limite di video privati. Prima rendine pubblico uno.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine non ha questo video, quindi non si può nascondere. Se l\'hai appena pubblicato, riprova tra qualche minuto.';

  @override
  String get privateVideoShowTitle => 'Rendere pubblico questo video?';

  @override
  String get privateVideoShowMessage =>
      'Tutti possono vederlo di nuovo, con mi piace, commenti e loop. Può volerci fino a 10 minuti prima che compaia ovunque.';

  @override
  String get privateVideoPostMessage =>
      'Verrà pubblicato ora e tutti potranno vederlo.';

  @override
  String get privateVideoShowConfirm => 'Rendi pubblico';

  @override
  String get privateVideoPublicAgain =>
      'Il tuo video è di nuovo pubblico. Può volerci fino a 10 minuti prima che compaia ovunque.';

  @override
  String get privateVideoNotice => 'Su Divine questo video lo vedi solo tu.';

  @override
  String get privateVideoNotFound => 'Questo non è uno dei tuoi video privati.';

  @override
  String get profilePrivateLabel => 'Privato';

  @override
  String get profilePrivateLoadFailed =>
      'Impossibile caricare i tuoi video privati';

  @override
  String get videoMetadataTitleLabel => 'Titolo';

  @override
  String get videoMetadataDescriptionLabel => 'Descrizione';

  @override
  String get videoMetadataTagsLabel => 'Tag';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Elimina tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Avviso contenuto';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Seleziona avvisi contenuto';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Seleziona tutto ciò che si applica ai tuoi contenuti';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Resta attivo: il tuo video ha un effetto lampeggiante';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Resta attivo: il tuo video lampeggia rapidamente';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Controllo dei lampeggiamenti nel tuo video…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Resta attivo: impossibile controllare se il tuo video lampeggia';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Abbiamo aggiunto un avviso di luci lampeggianti';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Il tuo video lampeggia abbastanza velocemente da poter causare problemi alle persone sensibili alla luce lampeggiante.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Lascia che altri salvino e riutilizzino l\'audio di questo video.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Permetti ad altri di usare questo video';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Possono aggiungerlo ai loro clip e pubblicarlo, citandoti.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'La licenza di questo suono non ne consente il riutilizzo.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Il tuo video è online, ma il suono non è stato pubblicato. Modifica il video per condividerlo.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Collaboratori';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Aggiungi collaboratore';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Follower reciproci';

  @override
  String get videoMetadataInspiredByLabel => 'Ispirato da';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Imposta ispirato da';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Non è possibile fare riferimento a questo creator.';

  @override
  String get videoMetadataPostDetailsTitle => 'Dettagli del post';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Salvato in libreria';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Salvataggio non riuscito';

  @override
  String get videoMetadataGoToLibraryButton => 'Vai alla libreria';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Pulsante salva per dopo';

  @override
  String get videoMetadataSavingVideoHint => 'Salvataggio video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Salva video nelle bozze e $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Salva il video nelle bozze. Nessun video renderizzato per ora, quindi nessuna copia in $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Salva per dopo';

  @override
  String get videoMetadataPostSemanticLabel => 'Pulsante pubblica';

  @override
  String get videoMetadataPublishVideoHint => 'Pubblica video nel feed';

  @override
  String get videoMetadataPostingVideoHint => 'Stiamo preparando il tuo video';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Condividi anche nel mio feed';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Se disattivato, questo video resta solo nel thread dei commenti.';

  @override
  String get videoMetadataFormNotReadyHint => 'Compila il modulo per abilitare';

  @override
  String get videoMetadataPostButton => 'Pubblica';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Apri schermata anteprima del post';

  @override
  String get videoMetadataShareTitle => 'Condividi';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Dettagli video';

  @override
  String get videoMetadataClassicDoneButton => 'Fatto';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Riproduci anteprima';

  @override
  String get videoMetadataPausePreviewSemanticLabel =>
      'Metti in pausa anteprima';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Chiudi anteprima video';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Rimuovi';

  @override
  String get fullscreenFeedRemovedMessage => 'Video rimosso';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Qui non c’è più niente da riprodurre';

  @override
  String get settingsBadgesTitle => 'Badge';

  @override
  String get settingsBadgesSubtitle =>
      'Accetta i premi e controlla lo stato dei badge che hai assegnato.';

  @override
  String get badgesTitle => 'Badge';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Segui la comunità';

  @override
  String get badgeSubscribedAction => 'Segui questa comunità';

  @override
  String get badgeAcceptedHoldersTitle => 'Persone in questa comunità';

  @override
  String get badgeSubscriptionLoadError =>
      'Impossibile caricare i tuoi abbonamenti ai badge. Riprova.';

  @override
  String get badgesLoadError => 'Impossibile caricare i badge';

  @override
  String get badgesUpdateError => 'Impossibile aggiornare il badge';

  @override
  String get badgesAwardedEmptyTitle => 'Ancora nessun badge ricevuto';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Quando qualcuno ti assegnerà un badge Nostr, atterrerà qui.';

  @override
  String get badgesStatusAccepted => 'Accettato';

  @override
  String get badgesStatusNotAccepted => 'Non accettato';

  @override
  String get badgesActionRemove => 'Rimuovi';

  @override
  String get badgesActionAccept => 'Accetta';

  @override
  String get badgesActionReject => 'Rifiuta';

  @override
  String get badgesIssuedEmptyTitle => 'Ancora nessun badge rilasciato';

  @override
  String get badgesIssuedEmptySubtitle =>
      'I badge che rilasci mostreranno qui lo stato di accettazione.';

  @override
  String get badgesIssuedNoRecipients =>
      'Nessun destinatario trovato per questo premio.';

  @override
  String get badgesRecipientAcceptedStatus => 'Accettato dal destinatario';

  @override
  String get badgesRecipientWaitingStatus => 'In attesa del destinatario';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nascosti ($count)',
      one: 'Nascosto (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Ripristina';

  @override
  String get badgesHiddenSnackbar => 'Badge nascosto';

  @override
  String get badgesHiddenSnackbarUndo => 'Annulla';

  @override
  String get badgesTabAwarded => 'Ricevuti';

  @override
  String get badgesTabCreated => 'Creati';

  @override
  String get badgesTabIssued => 'Assegnati';

  @override
  String get badgesCreateAction => 'Nuovo badge';

  @override
  String get badgesCreatedEmptyTitle => 'Nessun badge creato';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Creane uno e dallo a chi se lo merita.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assegnato a $count persone',
      one: 'Assegnato a 1 persona',
      zero: 'Non ancora assegnato',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Nuovo badge';

  @override
  String get badgeEditorEditTitle => 'Modifica badge';

  @override
  String get badgeEditorNameLabel => 'Nome';

  @override
  String get badgeEditorNameHint => 'Ruba la scena';

  @override
  String get badgeEditorIdentifierLabel => 'Identificatore';

  @override
  String get badgeEditorIdentifierHelp =>
      'Fa parte dell\'indirizzo del badge, quindi resta fisso una volta creato.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Hai già un badge con questo identificatore. Modifica quello: pubblicare qui lo sostituirebbe.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Ogni badge ha bisogno di un identificatore: scrivilo tu se il nome non l\'ha riempito.';

  @override
  String get badgeEditorDescriptionLabel => 'Descrizione';

  @override
  String get badgeEditorDescriptionHint =>
      'Per chi ruba la scena con un solo loop.';

  @override
  String get badgeEditorArtworkLabel => 'Grafica';

  @override
  String get badgeEditorArtworkAdd => 'Aggiungi grafica';

  @override
  String get badgeEditorArtworkReplace => 'Sostituisci';

  @override
  String get badgeEditorArtworkError =>
      'Non è stato possibile caricare l\'immagine';

  @override
  String get badgeEditorArtworkRequired =>
      'Ogni badge ha bisogno di una grafica.';

  @override
  String get badgeEditorArtworkRemove => 'Rimuovi la grafica';

  @override
  String get badgeEditorArtworkSheetTitle => 'Grafica del badge';

  @override
  String get badgeDetailDeleteAction => 'Elimina badge';

  @override
  String get badgeDetailDeleteTitle => 'Eliminare questo badge?';

  @override
  String get badgeDetailDeleteBody =>
      'Questo chiede ai relay di rimuovere il badge e tutte le assegnazioni che hai fatto. I relay possono rifiutare, e chi lo ha messo sul profilo lo tiene finché non lo toglie.';

  @override
  String get badgeDetailDeleteConfirm => 'Elimina';

  @override
  String get badgeEditorSaveAction => 'Pubblica badge';

  @override
  String get badgeEditorSaveError =>
      'Non è stato possibile pubblicare il badge';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays non hanno risposto, quindi pubblicare potrebbe sostituire un badge che non riusciamo a vedere. Non è stato pubblicato niente. Riprova o rimuovi quei relay.',
      many:
          '$relays non hanno risposto, quindi pubblicare potrebbe sostituire un badge che non riusciamo a vedere. Non è stato pubblicato niente. Riprova o rimuovi quei relay.',
      one:
          '$relays non ha risposto, quindi pubblicare potrebbe sostituire un badge che non riusciamo a vedere. Non è stato pubblicato niente. Riprova o rimuovi quel relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Il relay di Divine non ha risposto, quindi pubblicare potrebbe sostituire un badge che non riusciamo a vedere. Non è stato pubblicato niente. Riprova tra poco.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Non siamo riusciti a raggiungere nessuno dei tuoi relay, quindi non è stato pubblicato niente. Controlla la connessione e riprova.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Questo badge non è più sui tuoi relay, quindi non c\'è niente da aggiornare. Potrebbe essere stato eliminato in un\'altra app.';

  @override
  String get relaysManageAction => 'Gestisci relay';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays non hanno risposto, quindi non è stato cambiato niente. Riprova o rimuovi quei relay.',
      many:
          '$relays non hanno risposto, quindi non è stato cambiato niente. Riprova o rimuovi quei relay.',
      one:
          '$relays non ha risposto, quindi non è stato cambiato niente. Riprova o rimuovi quel relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Il relay di Divine non ha risposto, quindi non è stato cambiato niente. Riprova tra poco.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Non siamo riusciti a raggiungere nessuno dei tuoi relay, quindi non è stato cambiato niente. Controlla la connessione e riprova.';

  @override
  String get badgeEditorLoadError =>
      'Non è stato possibile caricare questo badge';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Creato da';

  @override
  String get badgeDetailWatchSeriesAction =>
      'Guarda la serie dei momenti migliori';

  @override
  String get badgeDetailRecipientsTitle => 'Assegnato a';

  @override
  String get badgeDetailNoRecipients => 'Non ce l\'ha ancora nessuno.';

  @override
  String get badgeDetailAwardAction => 'Assegna questo badge';

  @override
  String get badgeDetailEditAction => 'Modifica badge';

  @override
  String get badgeDetailShareAction => 'Condividi';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Guarda questo badge su Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Riprendi il badge';

  @override
  String get badgeDetailRevokeTitle => 'Riprendere questo badge?';

  @override
  String get badgeDetailRevokeBody =>
      'Questo chiede ai relay di rimuovere l\'assegnazione fatta a questa persona. I relay possono rifiutare, e se ha già messo il badge sul profilo lo tiene finché non lo toglie. In ogni caso non riceve alcun avviso.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Questo chiede ai relay di rimuovere l\'assegnazione che ti sei fatto e toglie il badge dal tuo profilo. Se i relay rifiutano la cancellazione, non cambia nulla.';

  @override
  String get badgeDetailRevokeConfirm => 'Riprendi';

  @override
  String get badgeDetailRevokeSuccess => 'Badge ripreso';

  @override
  String get badgeDetailBlockClaimantsAction => 'Blocca chi ha questo badge';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Blocca chi ha questo badge';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Impossibile caricare chi ha questo badge';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Ora nessuno ha questo badge';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Non abbiamo trovato nessuno da bloccare al momento.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloccare $count account?',
      one: 'Bloccare 1 account?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Questo blocca i $count account che ora tengono questo badge sul profilo. I loro post non appariranno nei tuoi feed e non verranno avvisati.',
      one: 'Questo blocca l\'account che ora tiene questo badge sul profilo. I suoi post non appariranno nei tuoi feed e non verrà avvisato.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blocca $count account',
      one: 'Blocca 1 account',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Blocca chi accetterà il badge';

  @override
  String get badgeAutoBlockHelp =>
      'Questo dispositivo verifica le nuove accettazioni al tuo ritorno. I blocchi si sincronizzano tra i dispositivi. Se disattivi questa opzione in Sicurezza, i blocchi esistenti restano attivi.';

  @override
  String get badgeAutoBlockEnabled =>
      'Blocco automatico attivo per questo badge.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Account con il badge bloccati';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Impossibile bloccare chi ha il badge';

  @override
  String get badgeDetailLoadError =>
      'Non è stato possibile caricare questo badge';

  @override
  String get badgeDetailMissing => 'Non troviamo questo badge su nessun relay.';

  @override
  String get badgeDetailActionError => 'Non ha funzionato';

  @override
  String get badgeAwardTitle => 'Assegna badge';

  @override
  String get badgeAwardPickAction => 'Scegli persone';

  @override
  String get badgeAwardManualLabel => 'Oppure incolla le chiavi';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Scegli almeno una persona.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assegna a $count persone',
      one: 'Assegna a 1 persona',
      zero: 'Assegna il badge',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Assegna';

  @override
  String get badgeAwardToProfileAwarded => 'Assegnato';

  @override
  String get badgeAwardToProfileSuccess => 'Badge assegnato';

  @override
  String get profileBadgeAwardedBy => 'Assegnato da';

  @override
  String get profileBadgeRecipients => 'Destinatari';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count altri';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Badge $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Badge';

  @override
  String get profileBadgeFooterBody =>
      'I badge sono piccoli riconoscimenti che chiunque può creare su Nostr. Regalane uno a un amico, a un creator o a chi ti ha svoltato la giornata.';

  @override
  String get profileBadgeFooterLink => 'Crea il tuo badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Guida per le famiglie';

  @override
  String get minorAccountReviewWelcomeTitle =>
      'Non hai ancora 16 anni? Va bene così.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'Ci serve ancora un passaggio';

  @override
  String get minorAccountReviewModerationBody =>
      'Ci è stato chiesto di guardare più da vicino questo account perché potrebbe appartenere a una persona sotto i 16 anni. Questo percorso mantiene privati i passaggi successivi e ti indica la strada giusta per la tua età.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Le regole non sono uguali ovunque';

  @override
  String get minorAccountReviewRulesBody =>
      'Paesi e regioni trattano in modo diverso l\'uso dei social da parte degli adolescenti. Per questo chiediamo alle famiglie di rallentare, verificare i fatti e scegliere insieme il passo successivo.';

  @override
  String get minorAccountReviewApproachTitle => 'Come la vede Divine';

  @override
  String get minorAccountReviewApproachBody =>
      'Crediamo che le abitudini digitali sane nascano dal fermarsi, riflettere e spostare l\'attenzione verso cose migliori, non dallo spiare i ragazzi o dal trasformare i genitori in sorveglianti. Anche la ricerca lo conferma.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Altro per le famiglie';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Leggi la policy di Divine per i minori';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Visita la guida Divine per le famiglie: consigli pratici, strumenti per parlarne e materiali per aiutare i ragazzi a usare i social in modo più sicuro.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Scopri guide e consigli per le famiglie';

  @override
  String get minorAccountReviewFooter =>
      'Se hai 16 anni o più e sei finito qui per sbaglio, contatta l\'assistenza Divine così che una persona vera possa controllare.';

  @override
  String get minorAccountReviewTitle => 'Revisione dell\'account';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Controllo dello stato dell\'account...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Aspetta mentre confermiamo lo stato attuale della revisione di questo account.';

  @override
  String get minorAccountReviewDefaultTitle =>
      'Serve una revisione dell\'account';

  @override
  String get minorAccountReviewDefaultBody =>
      'Dobbiamo esaminare questo account prima che possa usare Divine normalmente.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ID caso: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ID caso';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Cosa è limitato in questo momento';

  @override
  String get minorAccountReviewRestrictionPosting => 'Pubblicare è sospeso';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Commenti, mi piace, repost e follow sono sospesi';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Iniziare o rispondere ai messaggi normali è sospeso';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'L\'assistenza e il tuo messaggio della moderazione restano disponibili';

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
      'Apri il messaggio della moderazione';

  @override
  String get minorAccountReviewOpenReviewPage => 'Apri la pagina di revisione';

  @override
  String get minorAccountReviewCheckAgain => 'Controlla di nuovo';

  @override
  String get minorAccountReviewLogOut => 'Esci';

  @override
  String get minorAccountReviewNextStepTitle => 'Prossimo passo';

  @override
  String get minorAccountReviewNextStepBody =>
      'Apri il centro assistenza o il messaggio della moderazione se ti serve aiuto con questa revisione.';

  @override
  String get minorAccountReviewInProgressTitle => 'Revisione in corso';

  @override
  String get minorAccountReviewInProgressBody =>
      'Per ora abbiamo quello che ci serve. Il nostro team sta esaminando il caso prima di ripristinare il normale accesso all\'account.';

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
  String get minorAccountReviewUnder13Title => 'Account sotto i 13 anni';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Se questo account appartiene a una persona sotto i 13 anni, un genitore o tutore deve scrivere a $supportEmail indicando l\'ID del caso.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Non possiamo ancora darti un account';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine non è pensato per bambini sotto i 13 anni e le regole sui social nel mondo ci legano le mani.\n\nSu internet tante cose ti spingono a mentire per ottenere quello che vuoi, e questo lo detestiamo. È la lezione sbagliata per la vita, e qui non te la insegneremo.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Cosa può fare la tua famiglia invece';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Un genitore o tutore può tenere l\'account e pubblicare, e tu puoi tranquillamente comparire nei video insieme a loro. Vogliamo che le famiglie si godano Divine nel modo che funziona per loro.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Quando compi 13 anni';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'A seconda delle regole di dove vivi, potresti tornare e chiedere un account tuo. In quel caso, se hai tra i 13 e i 15 anni, servirà il consenso di un genitore o tutore.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Perché non ti diremo semplicemente di tornare indietro';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Gran parte di internet è costruita per premiare chi dice qualsiasi cosa pur di superare il controllo. Non pensiamo sia una bella cosa. Sì, potresti tornare indietro e dire di essere più grande di quanto sei, ma non sarebbe onesto, e non ti spingeremo a mentire per ottenere ciò che vuoi.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Stiamo cercando di aiutare i giovani a usare Divine in modi che siano sani e positivi per loro e per le persone intorno a loro. Dobbiamo anche rispettare leggi che sono diverse da luogo a luogo. Quindi, se hai meno di 13 anni, la risposta è che oggi non puoi avere un tuo account.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Istruzioni di assistenza per i genitori';

  @override
  String get minorAccountReviewErrorTitle =>
      'Non siamo riusciti a caricare lo stato della revisione del tuo account.';

  @override
  String get minorAccountReviewErrorBody => 'Riprova tra poco.';

  @override
  String get minorAccountReviewTryAgain => 'Riprova';

  @override
  String get minorAccountReviewBackToReview =>
      'Torna alla revisione dell\'account';

  @override
  String get minorAccountReviewUnder13SupportTitle =>
      'Assistenza per i genitori';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Un genitore o tutore deve contattare Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Per gli account che sembrano di persone sotto i 13 anni, il passo successivo è il contatto via email di un genitore o tutore.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Email dell\'assistenza';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'Copia l\'email dell\'assistenza';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'Email dell\'assistenza copiata';

  @override
  String get minorAccountReviewCopyCaseId => 'Copia l\'ID del caso';

  @override
  String get minorAccountReviewCaseIdCopied => 'ID del caso copiato';

  @override
  String get minorAccountReviewUnavailable => 'Non disponibile';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Chiedi al genitore o tutore di indicare l\'ID del caso e di spiegare che sta contattando Divine per questa revisione dell\'account.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Revisione account sotto i 13 anni per il caso $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Ciao assistenza Divine,\n\nsono il genitore o tutore di un bambino sotto i 13 anni e vi scrivo per il caso di revisione dell\'account $caseId.\n\nGrazie.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulazione revisione account di minore';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Stato attuale';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Limitato ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Attivo';

  @override
  String get devOptionsMinorReviewStateLoading => 'Caricamento...';

  @override
  String get devOptionsMinorReviewStateError =>
      'Errore nel caricamento dello stato';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Azzera la forzatura della simulazione';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Torna a usare il backend o lo stato attivo predefinito';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Simula caso di revisione 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Account limitato con percorso di contatto del genitore';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simula caso di assistenza sotto i 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Account limitato con istruzioni solo via email del genitore';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulazione revisione account di minore azzerata';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Caso di assistenza simulato sotto i 13 attivato';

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
      'Simulazione minore protetto';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Stato attuale';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Minore protetto (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Non protetto';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Caricamento…';

  @override
  String get devOptionsProtectedMinorStateError =>
      'Errore nella lettura dello stato';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Nessuna forzatura (stato reale dell\'account)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Forzatura: protetto imposto';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Forzatura: non protetto imposto';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simula minore protetto (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Forza lo stato di minore protetto per testare le protezioni #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simula una persona maggiorenne';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Forza non protetto (un no esplicito, diverso dall\'assenza di forzatura)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Azzera la forzatura';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Torna allo stato reale dell\'account gestito da Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Stato di minore protetto forzato';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Stato di minore protetto disattivato';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Forzatura minore protetto azzerata';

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
  String get commentsRecordVideoButtonLabel => 'Registra un commento video';

  @override
  String get commentsOpenVideoLabel => 'Apri il commento video';

  @override
  String get commentsMuteVideoReplyLabel =>
      'Disattiva audio della risposta video';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'Riattiva audio della risposta video';

  @override
  String get commentsOpenReplyParentLabel => 'Apri il video a cui risponde';

  @override
  String get commentsReplyParentSectionTitle => 'In risposta a';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Risposta a $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Risposta al video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Account $platform verificato: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Account verificati';

  @override
  String get profileEditGetVerifiedCta => 'Fatti verificare';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Collega i tuoi profili social così tutti sanno che sei davvero tu.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Vai al sito: $url';
  }

  @override
  String get profileCouldNotOpenWebsite =>
      'Non è stato possibile aprire il sito';

  @override
  String get videoMetadataEditCoverTitle => 'Modifica copertina';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Annulla le modifiche alla copertina';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Usa il fotogramma selezionato come copertina del video';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Scorri il video per selezionare il fotogramma di copertina';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episodio $number di $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Taglia qui';

  @override
  String get videoEditorSeriesRemoveCut => 'Rimuovi taglio';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Taglio tra l’episodio $first e l’episodio $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Serie 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Un minuto, in episodi';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'I video di Divine durano al massimo 6,3 secondi, quindi il tuo minuto viene tagliato in episodi pubblicati in ordine come una serie. Vuoi tagli diversi? Spostali o aggiungine altri nell’editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Cerca o aggiungi tag';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Aggiungi tag per far scoprire il tuo video';

  @override
  String get videoMetadataTagsPickerNoResults => 'Nessun tag corrispondente';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Gli hashtag possono avere fino a $max caratteri.',
      many: 'Gli hashtag possono avere fino a $max di caratteri.',
      one: 'Gli hashtag possono avere fino a $max carattere.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Puoi aggiungere fino a $max hashtag.',
      many: 'Puoi aggiungere fino a $max di hashtag.',
      one: 'Puoi aggiungere fino a $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Puoi aggiungere fino a $max hashtag.',
      many: 'Puoi aggiungere fino a $max di hashtag.',
      one: 'Puoi aggiungere fino a $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rimuovine $count per fare spazio.',
      many: 'Rimuovine $count per fare spazio.',
      one: 'Rimuovine uno per fare spazio.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count di $max caratteri',
      many: '$count di $max di caratteri',
      one: '$count di $max carattere',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Aggiungi «#$tag»';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, da uno sticker nel tuo video';
  }

  @override
  String get authUnder16Prefix => 'Non hai ancora 16 anni? Va bene così. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Ecco perché';

  @override
  String get generalSettingsHoldToRecord => 'Tieni premuto per registrare';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'La registrazione inizia tenendo premuto e si ferma al rilascio';

  @override
  String get settingsBackUpRecordings =>
      'Salva le registrazioni nella galleria';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Salva una copia di ogni nuova registrazione nella tua galleria. Altre app e i backup foto nel cloud possono vederla.';

  @override
  String get settingsMirrorFrontCamera => 'Specchia fotocamera anteriore';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Salva le clip della fotocamera anteriore come le mostra l\'anteprima. Il testo nell\'inquadratura si legge al contrario.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video pubblicati sul tuo profilo',
      one: 'Video pubblicato sul tuo profilo',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Invia il messaggio';

  @override
  String get emojiPickerSearchHint => 'Cerca';

  @override
  String get emojiCategoryRecent => 'Recenti';

  @override
  String get emojiCategorySmileys => 'Faccine e persone';

  @override
  String get emojiCategoryAnimals => 'Animali e natura';

  @override
  String get emojiCategoryFood => 'Cibo e bevande';

  @override
  String get emojiCategoryActivities => 'Attività';

  @override
  String get emojiCategoryTravel => 'Viaggi e luoghi';

  @override
  String get emojiCategoryObjects => 'Oggetti';

  @override
  String get emojiCategorySymbols => 'Simboli';

  @override
  String get emojiCategoryFlags => 'Bandiere';

  @override
  String get videoEditorMarkerLabel => 'Marcatore';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Aggiungi marcatore alla timeline';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Rimuovi marcatore dalla timeline';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Rimuovi marcatore alla testina di riproduzione';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Eliminare il marcatore?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Questo rimuove il marcatore dalla timeline. La tua modifica resta intatta.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Silenzia o riattiva tutte le tracce';

  @override
  String get videoEditorSplitFailed => 'Divisione non riuscita. Riprovare.';

  @override
  String get videoEditEditSubtitles => 'Modifica sottotitoli';

  @override
  String get subtitleEditorTitle => 'Modifica sottotitoli';

  @override
  String get subtitleEditorSave => 'Salva';

  @override
  String get subtitleEditorProcessing =>
      'I sottotitoli sono ancora in fase di generazione. Riprova tra poco.';

  @override
  String get subtitleEditorNoSpeech =>
      'Non è stato rilevato alcun parlato in questo video, quindi non c\'è niente da sottotitolare.';

  @override
  String get subtitleEditorWriteOwn => 'Scrivili tu';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Questo video ha già dei sottotitoli. Se ne scrivi di nuovi, salvando sostituisci quelli vecchi.';

  @override
  String get subtitleEditorAddCue => 'Aggiungi una riga';

  @override
  String get subtitleEditorRemoveCue => 'Rimuovi questa riga';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Il video non si riproduce al momento, ma puoi comunque correggere i sottotitoli.';

  @override
  String get subtitleEditorPlayPreview => 'Riproduci il video';

  @override
  String get subtitleEditorPausePreview => 'Metti in pausa il video';

  @override
  String get subtitleEditorInvalidHint =>
      'Ogni riga ha bisogno di testo e di una fine dopo il suo inizio.';

  @override
  String get subtitleEditorLoadError =>
      'Impossibile caricare i sottotitoli. Riprova.';

  @override
  String get subtitleEditorSaveSuccess => 'Sottotitoli aggiornati';

  @override
  String get subtitleEditorSaveError =>
      'Impossibile salvare i sottotitoli. Riprova.';

  @override
  String get subtitleEditorRetry => 'Riprova';

  @override
  String get subtitleEditorCueHint => 'Testo della didascalia';

  @override
  String get imageCropEditorRotateLabel => 'Ruota';

  @override
  String get imageCropEditorFlipLabel => 'Capovolgi';

  @override
  String get imageCropEditorResetLabel => 'Reimposta';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Annulla ritaglio';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Applica ritaglio';

  @override
  String get imageCropEditorProcessing => 'Applicazione del ritaglio…';

  @override
  String get backgroundUploadNotificationTitle => 'Caricamento del video';

  @override
  String get monetizationSettingsTitle => 'Sostegno ai creator';

  @override
  String get monetizationSettingsSubtitle =>
      'Aggiungi link per mance e abbonamenti';

  @override
  String get monetizationSettingsIntroTitle => 'Solo link esterni';

  @override
  String get monetizationSettingsIntroBody =>
      'Aggiungi destinazioni che gestisci tu. Divine non gestisce mai il pagamento e non sblocca contenuti nell\'app tramite questi link.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count link attivi sul tuo profilo',
      one: '1 link attivo sul tuo profilo',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Manda una mancia';

  @override
  String get monetizationSettingsSubscriptionSection => 'Abbonati / sostieni';

  @override
  String get monetizationSettingsSave => 'Salva i link di sostegno';

  @override
  String get monetizationSettingsSaving => 'Salvataggio...';

  @override
  String get monetizationSettingsSaved => 'Link di sostegno aggiornati';

  @override
  String get monetizationSettingsSaveFailed =>
      'Non è stato possibile salvare i link di sostegno. Controlla la connessione e riprova.';

  @override
  String get monetizationSettingsErrorEmpty => 'Aggiungi un handle o un URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Questo link non sembra corretto.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Usa un link di questo servizio.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag o link cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'Handle o link PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Handle o link Venmo';

  @override
  String get monetizationSettingsHintPatreon => 'Handle o link Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Dominio o link Substack';

  @override
  String get monetizationSettingsHintMedium => 'Handle o link Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Slug o link Open Collective';

  @override
  String get profileSupportSheetTitle => 'Sostieni questo creator';

  @override
  String get profileSupportSheetBody =>
      'Questi link si aprono fuori da Divine. Niente qui sblocca contenuti nell\'app.';

  @override
  String get profileSupportTipSection => 'Manda una mancia';

  @override
  String get profileSupportSubscriptionSection => 'Abbonati / sostieni';

  @override
  String get profileSupportButtonLabel => 'Sostieni';

  @override
  String get monetizationTipsSettingsTitle => 'Mance';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Aggiungi link facoltativi per le mance';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Solo mance facoltative';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Le mance sono regali facoltativi tra persone. Non sbloccano contenuti, abbonamenti, funzioni, posizionamento, visibilità o accessi su Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count link per le mance attivi sul tuo profilo',
      one: '1 link per le mance attivo sul tuo profilo',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Salva i link per le mance';

  @override
  String get monetizationTipsSettingsSaved => 'Link per le mance aggiornati';

  @override
  String get profileTipButtonLabel => 'Mancia';

  @override
  String get profileTipSheetTitle => 'Lascia una mancia a questo creator';

  @override
  String get profileTipSheetBody =>
      'I link per le mance si aprono fuori da Divine. Sono facoltativi e non sbloccano contenuti, abbonamenti, funzioni o accessi su Divine.';

  @override
  String get settingsStorageTitle => 'Archiviazione';

  @override
  String get settingsStorageUsedByDivine => 'Usato da Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Altre app e sistema';

  @override
  String get settingsStorageFreeLegend => 'Spazio libero';

  @override
  String get settingsStorageFreeUpSpace => 'Libera spazio';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Libera $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'I tuoi clip e le bozze restano.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Liberare $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Verranno eliminati i video in cache, le miniature e i file che nessun clip o bozza usa più. I tuoi clip e le bozze restano.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Libera';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Liberati $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Cache video';

  @override
  String get settingsStorageVideoCacheDescription =>
      'I video che guardi vengono conservati per un po\', così la prossima volta partono subito.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatica, fino a $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Fino a $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Risolvi problemi';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Controlla i tuoi clip o azzera i dati dell\'app';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip non possono essere riprodotti',
      many: '$count clip non possono essere riprodotti',
      one: '$count clip non può essere riprodotto',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Il file video non c\'è più. Tocca per rimuoverlo.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip eliminati',
      many: '$count clip eliminati',
      one: '$count clip eliminato',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Ancora $size in uso. Tocca per svuotare il cestino.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Sono inclusi i clip degli altri tuoi account su questo dispositivo.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registrazioni non sono nella tua libreria',
      many: '$count registrazioni non sono nella tua libreria',
      one: '$count registrazione non è nella tua libreria',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size in uso. Tocca per eliminare.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare $count registrazioni?',
      many: 'Eliminare $count registrazioni?',
      one: 'Eliminare $count registrazione?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nessuna clip o bozza usa queste registrazioni, ma sono sempre tuoi video. Eliminarle libera $size. Non si può annullare.',
      many:
          'Nessuna clip o bozza usa queste registrazioni, ma sono sempre tuoi video. Eliminarle libera $size. Non si può annullare.',
      one:
          'Nessuna clip o bozza usa questa registrazione, ma è sempre un tuo video. Eliminarla libera $size. Non si può annullare.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Registrazioni eliminate';

  @override
  String get settingsStorageChecking => 'Controllo in corso…';

  @override
  String get settingsStorageMeasuring => 'Calcolo in corso…';

  @override
  String get settingsStorageContentSectionTitle => 'I tuoi clip e le bozze';

  @override
  String get settingsStorageLibraryDescription =>
      'Cerca clip danneggiate il cui file video è mancante.';

  @override
  String get settingsStorageScanButton => 'Controlla libreria';

  @override
  String get settingsStorageLibraryHealthy =>
      'Nessuna clip danneggiata trovata';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Clip danneggiate rimosse';

  @override
  String get settingsStorageError => 'Qualcosa è andato storto';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Cache video massima';

  @override
  String get settingsStorageAutoCacheTitle =>
      'Regola la dimensione automaticamente';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Si riduce man mano che il telefono si riempie per aiutarti a mantenere spazio libero.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Fino a $size per i video';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Più piccola del solito perché il telefono ha poco spazio';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Rimuovere le clip danneggiate?';

  @override
  String get settingsStorageRepairDescription =>
      'Se l\'app continua a crashare o si comporta in modo strano, azzerare i dati locali di solito risolve. I tuoi clip e le bozze restano.';

  @override
  String get settingsStorageRepairButton => 'Azzera i dati dell\'app';

  @override
  String get settingsStorageRepairConfirmTitle => 'Azzerare i dati dell\'app?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Questo cancella i dati del feed in cache e i file temporanei. I tuoi clip, le bozze, le impostazioni e l\'accesso restano, ma dopo dovrai riavviare l\'app.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Verranno rimossi $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Azzera';

  @override
  String get settingsStorageRepairInProgress => 'Azzeramento…';

  @override
  String get settingsStorageRepairSuccess =>
      'Fatto — riavvia l\'app per completare.';

  @override
  String get settingsStorageRepairFailure =>
      'Non è stato possibile azzerare tutto. Riprova dopo un riavvio.';

  @override
  String get nostrSettingsSignatureVerification => 'Verifica della firma';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Scegli quando Divine controlla le firme degli eventi dei relay. Gli ID evento vengono sempre validati per primi.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Tutti i relay';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Più sicuro. Verifica la firma di ogni evento relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relay non attendibili';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Salta i controlli per i relay già nel tuo pool configurato.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Relay non Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Fidati dei relay Divine, verifica il resto.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Condividi i tuoi video su altre piattaforme';

  @override
  String get crosspostingSignInRequired =>
      'Accedi con Divine per gestire il crossposting';

  @override
  String get crosspostingLoadFailed =>
      'Non è stato possibile caricare le tue impostazioni di crossposting';

  @override
  String get crosspostingNoPlatforms =>
      'Al momento non c’è nessuna piattaforma di crossposting disponibile';

  @override
  String get crosspostingRetry => 'Riprova';

  @override
  String get crosspostingNotConnected => 'Non connesso';

  @override
  String get crosspostingConnected => 'Connesso';

  @override
  String get crosspostingNeedsReconnect => 'Da ricollegare';

  @override
  String get crosspostingConnect => 'Collega';

  @override
  String get crosspostingReconnect => 'Ricollega';

  @override
  String get crosspostingDisconnect => 'Scollega';

  @override
  String get crosspostingModeOff => 'Disattivato';

  @override
  String get crosspostingModeManual => 'Manuale';

  @override
  String get crosspostingModeManualSubtitle => 'Scegli tu per ogni video';

  @override
  String get crosspostingModeAutomatic => 'Automatico';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'I prossimi video vengono pubblicati da soli — solo quelli pubblicati dopo aver attivato questa opzione';

  @override
  String get crosspostingNotConnectedError =>
      'Collega prima questa piattaforma per cambiare come pubblica.';

  @override
  String get crosspostingGenericError => 'Qualcosa è andato storto. Riprova.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'La pagina di accesso non ha mai risposto. Se hai finito lì, aggiorna — il tuo account potrebbe essere già collegato.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform collegato';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Non è stato possibile collegare $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'La connessione è stata annullata su $platform';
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
      'Chi sostiene Divine sblocca altri pacchetti di sticker per video e chat.';

  @override
  String get supporterJoinLabel => 'Sostieni Divine';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name è tra i $badge';
  }

  @override
  String get supporterLightboxBadge => 'Sostenitori Divine';

  @override
  String get supporterLightboxBody =>
      'Sostiene l\'app indipendente per un internet più aperto e creativo.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Aiuta Divine a restare indipendente';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Sostiene nuove funzioni entusiasmanti';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Alimenta una community più creativa';

  @override
  String get supporterLightboxMaybeLater => 'Forse più tardi';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Sostenitori Divine';

  @override
  String get supporterTileSubtitle =>
      'Sostieni Divine con un abbonamento facoltativo.';

  @override
  String get supporterHeroTitle => 'Mantieni Divine in funzione';

  @override
  String get supporterActiveBadge =>
      'Sei un Sostenitore Divine. Grazie per mantenere vivo tutto questo.';

  @override
  String get supporterPreparingCheckout => 'Preparazione del pagamento…';

  @override
  String get supporterPurchasePending =>
      'Il tuo acquisto è in attesa di approvazione.';

  @override
  String get supporterPurchaseConfirming =>
      'Conferma del tuo sostegno in corso…';

  @override
  String get supporterStoreChecking => 'Controllo dello store in corso…';

  @override
  String get supporterUnavailable =>
      'Gli abbonamenti da sostenitore non sono disponibili qui al momento.';

  @override
  String get supporterStoreNotInThisBuild =>
      'In questa versione di Divine gli abbonamenti passano da Google Play o dall\'App Store. Altri modi per sostenere Divine stanno arrivando.';

  @override
  String get supporterPricePerMonth => 'al mese';

  @override
  String get supporterPricePerYear => 'all\'anno';

  @override
  String supporterSavePercent(String percent) {
    return 'Risparmia il $percent';
  }

  @override
  String get supporterRestorePurchases => 'Ripristina gli acquisti';

  @override
  String get supporterTermsOfUse => 'Termini d\'uso';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'I piani si rinnovano automaticamente al prezzo indicato finché non li disdici. Puoi disdire in qualsiasi momento dalle impostazioni degli abbonamenti di App Store, almeno 24 ore prima del prossimo rinnovo.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'I piani si rinnovano automaticamente al prezzo indicato finché non li disdici. Puoi disdire in qualsiasi momento dalle impostazioni degli abbonamenti di Google Play, almeno 24 ore prima del prossimo rinnovo.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation è incluso nell’abbonamento per sostenitori. Dopo aver attivato l’abbonamento per sostenitori, disdici l’abbonamento separato a Divine Confirmation nelle impostazioni di App Store per evitare di pagare entrambi.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation è incluso nell’abbonamento per sostenitori. Dopo aver attivato l’abbonamento per sostenitori, disdici l’abbonamento separato a Divine Confirmation nelle impostazioni di Google Play per evitare di pagare entrambi.';

  @override
  String get supporterDismissError => 'Ignora l\'errore';

  @override
  String get supporterErrorStoreUnavailable =>
      'Lo store non è disponibile su questo dispositivo.';

  @override
  String get supporterErrorPurchaseFailed =>
      'L\'acquisto non è stato completato. Non ti è stato addebitato nulla.';

  @override
  String get supporterErrorOfferChanged =>
      'Il prezzo o l\'offerta è cambiato prima del pagamento. Non ti è stato addebitato nulla. Controlla i piani e riprova.';

  @override
  String get supporterErrorPurchasePending =>
      'Il tuo acquisto è in attesa di approvazione.';

  @override
  String get supporterErrorRestoreFailed =>
      'Nessun abbonamento da sostenitore trovato da ripristinare.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Questo acquisto appartiene a un altro account Divine.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine non ha potuto confermare il tuo stato di sostenitore al momento.';

  @override
  String get supporterErrorUnknown => 'Qualcosa è andato storto. Riprova.';

  @override
  String get profileNotifyBellOff => 'Avvisami dei nuovi vine';

  @override
  String get profileNotifyBellOn => 'Non avvisarmi più dei nuovi vine';

  @override
  String get profileNotifyUpdateFailed =>
      'Salvataggio non riuscito. Riprovare?';

  @override
  String get savedSoundYourLabel => 'La tua etichetta';

  @override
  String get savedSoundAddHashtags => 'Aggiungi hashtag';

  @override
  String get savedSoundDeviceOnly => 'Salvato su questo dispositivo';

  @override
  String get savedSoundDetailsRetry =>
      'Non è stato possibile salvare questi dati. Tocca per riprovare.';

  @override
  String get savedSoundFallbackTitle => 'Suono salvato';

  @override
  String get savedSoundPreviewAction => 'Ascolta il suono';

  @override
  String get savedSoundEditAction => 'Modifica i dati del suono';

  @override
  String get savedSoundRemoveAction => 'Rimuovi il suono salvato';

  @override
  String get savedSoundOpenAction => 'Apri il suono';

  @override
  String get savedSoundReuseUnavailable =>
      'Non si può più usare nei nuovi video';

  @override
  String get savedSoundClearHashtagFilter => 'Azzera il filtro per hashtag';

  @override
  String get soundAllowRemix => 'Permetti ad altri di remixare questo suono';

  @override
  String get soundReuseUnavailable =>
      'Questo suono non si può remixare al momento.';

  @override
  String get soundPublicCredit => 'Credito pubblico del suono';

  @override
  String get soundCreditRequired =>
      'Aggiungi il credito pubblico del suono prima di pubblicare.';

  @override
  String get soundSharedAs => 'Condiviso come';

  @override
  String get soundOwnWork => 'Questo suono l\'ho fatto io';

  @override
  String soundCreatorBy(String creator) {
    return 'Di $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Condiviso da $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remix consentito';

  @override
  String get soundCreditOnly => 'Solo credito';

  @override
  String get soundCreditTitleLabel => 'Titolo del suono';

  @override
  String get soundCreditCreatorLabel => 'Creator';

  @override
  String get soundCreditSourceUrlLabel => 'URL della fonte';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtag pubblici';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Annulla selezione tag';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Applica i tag selezionati';

  @override
  String get userPickerCancelSemanticLabel => 'Annulla selezione utenti';

  @override
  String get userPickerConfirmSemanticLabel => 'Conferma utenti selezionati';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Cancella selezione utenti';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Annulla selezione avvisi sui contenuti';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Applica gli avvisi sui contenuti selezionati';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Chiudi l’editor video';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Continua ai dettagli del post';

  @override
  String get videoEditorWatermarkLabel => 'Filigrana';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Annulla le modifiche in $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Applica le modifiche in $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Rimuovi audio';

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
  String get verifyTitle => 'Account verificati';

  @override
  String get verifySignedOutMessage => 'Accedi per collegare i tuoi account.';

  @override
  String get verifyIntro =>
      'Collega gli account che hai già, così si vede che sei davvero tu.';

  @override
  String get verifyLoadFailed =>
      'Non siamo riusciti a caricare i tuoi collegamenti.';

  @override
  String get verifyRetry => 'Riprova';

  @override
  String get verifyLinkedSectionTitle => 'Collegati';

  @override
  String get verifyVerifierUnreachable =>
      'Il verificatore non era raggiungibile, quindi risultano non controllati.';

  @override
  String get verifyAddSectionTitle => 'Aggiungi un account';

  @override
  String get verifyAllPlatformsLinked =>
      'Hai collegato tutto quello che supportiamo.';

  @override
  String get verifyStatusVerified => 'Verificato';

  @override
  String get verifyStatusUnverified => 'Non verificato';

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
      'Ottieni un segno di spunta sul tuo profilo che mostra gli account collegati. Collega gli account accedendo a ciascuno di essi.';

  @override
  String get verifyConfirmationIncludedTitle => 'Cosa include';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Segno di spunta di conferma sul tuo profilo';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Collega gli account accedendo';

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
  String get verifyGetConfirmation => 'Ottieni Divine Confirmation';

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
    return 'Scollega l\'account $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Scollegare $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity non comparirà più sul tuo profilo. Puoi ricollegarlo più avanti, ma dovrai accedere di nuovo o pubblicare una nuova prova.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Scollega';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Collega il tuo account $platform';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Un tap';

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
    return 'Accedi a $platform e al resto pensiamo noi. Non viene pubblicato niente.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Continua con $platform';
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
  String get verifyConnectProofTitle => 'Oppure pubblica una prova';

  @override
  String get verifyConnectProofExplainer =>
      'Pubblica il tuo npub sul tuo account, poi incolla il link a quel post.';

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
  String get verifyNpubLabel => 'Il tuo npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Copia il tuo npub';

  @override
  String get verifyNpubCopied => 'npub copiato';

  @override
  String get verifyIdentityLabel => 'Nome dell\'account';

  @override
  String get verifyProofLabel => 'Link al tuo post';

  @override
  String get verifyConnectProofCta => 'Controlla e collega';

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
      'Verificatore non raggiungibile. Riprova tra poco.';

  @override
  String get verifyErrorOauthFailed => 'Non è andata. Riprova.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Inserisci prima il tuo handle.';

  @override
  String get verifyErrorPublishFailed =>
      'Verificato, ma nessun relay ha accettato l\'aggiornamento. Riprova.';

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
      'L\'accesso con un tap non è ancora configurato per questa. Usa la prova qui sotto.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Crea un gist pubblico con il tuo npub nel primo file, poi incolla il link del gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Pubblica il tuo npub in un canale Discord che il nostro bot può leggere, poi incolla il link del messaggio. Un invito al server non prova niente.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Twitta il tuo npub da quell\'account, poi incolla il link del tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Pubblica il tuo npub da quell\'account, poi incolla il link. Il nome account deve avere l\'istanza — mastodon.social/@example, non solo example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Viene collegato il canale, non il tuo account Telegram. Serve prima un link pubblico (Telegram crea i nuovi come privati). Pubblica lì il tuo npub e incolla il link del messaggio.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Hai fatto l\'accesso qui sopra? Non serve altro. Altrimenti pubblica il tuo npub e incolla il link del post.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Metti il tuo npub nella didascalia di un video, poi incolla il link di quel video.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Metti il tuo npub nella descrizione di un video, poi incolla il link di quel video.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform è collegato.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Quello è un canale privato o un invito. Dai al canale un link pubblico, poi incolla il link del messaggio.';

  @override
  String get verifyErrorRemoveFailed =>
      'Non siamo riusciti a scollegarlo. Riprova.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Non siamo riusciti a leggere i tuoi collegamenti attuali, quindi non è stato cambiato niente. Controlla la connessione e riprova.';

  @override
  String get verifyChannelLabel => 'Nome del canale';

  @override
  String get verifyHowItWorksTitle => 'Come funziona?';

  @override
  String get verifyHowItWorksIntro =>
      'Pensalo come una stretta di mano tra due account:';

  @override
  String get verifyHowItWorksYourSide =>
      'Il tuo profilo Divine dice: «Sono @example su Twitter».';

  @override
  String get verifyHowItWorksOtherSide =>
      'Il tuo account Twitter conferma: «Sì, quel profilo Divine è mio».';

  @override
  String get verifyHowItWorksBothSides =>
      'Controlliamo entrambi i lati. Se combaciano, sei verificato. Falsificarlo non si può: nome e foto si copiano, postare dal tuo account vero no.';

  @override
  String get verifyHowItWorksOwnership =>
      'I collegamenti stanno sulla tua identità Nostr, quindi puoi rimuoverli da qui quando vuoi.';

  @override
  String get generalSettingsSectionIdentity => 'Identità';

  @override
  String get libraryFilterAll => 'Tutti';

  @override
  String get libraryFilterArchive => 'Archivio';

  @override
  String get libraryFilterDeleted => 'Eliminati';

  @override
  String get libraryCategoryNewChipLabel => 'Nuova';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Crea una categoria';

  @override
  String get libraryCategoryCreateTitle => 'Nuova categoria';

  @override
  String get libraryCategoryCreateAction => 'Crea';

  @override
  String get libraryCategoryRenameTitle => 'Rinomina categoria';

  @override
  String get libraryCategoryRenameAction => 'Rinomina';

  @override
  String get libraryCategoryDeleteAction => 'Elimina categoria';

  @override
  String get libraryCategoryNameLabel => 'Nome della categoria';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Eliminare «$name»?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'I tuoi clip restano. Tornano semplicemente in Tutti.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Rinomina o elimina questa categoria';

  @override
  String get libraryCategoryMoveTitle => 'Sposta in';

  @override
  String get libraryCategoryMoveNone => 'Nessuna categoria';

  @override
  String get libraryCategoryMoveNewCategory => 'Nuova categoria';

  @override
  String get libraryArchiveAction => 'Archivia';

  @override
  String get libraryUnarchiveAction => 'Rimuovi dall’archivio';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tenere in queste categorie?',
      one: 'Tenere in questa categoria?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Tieni in $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Tieni nelle loro categorie';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Rimuovi da $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Rimuovi dalle loro categorie';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Sposta i clip selezionati';

  @override
  String get libraryCategoryEmptyTitle => 'Qui non c\'è ancora niente';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Seleziona qualche clip e spostalo in questa categoria.';

  @override
  String get libraryArchiveEmptyTitle => 'Niente in archivio';

  @override
  String get libraryArchiveEmptySubtitle =>
      'I clip archiviati aspettano qui, fuori dalla libreria principale.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip spostati in $name',
      one: '1 clip spostato in $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip rimossi dalla loro categoria',
      one: '1 clip rimosso dalla sua categoria',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip archiviati',
      one: '1 clip archiviato',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip di nuovo nella libreria',
      one: '1 clip di nuovo nella libreria',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Cambia e-mail';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Sposta il tuo account su un altro indirizzo';

  @override
  String get accountSettingsChangePassword => 'Cambia password';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Scegli una nuova password per accedere';

  @override
  String get accountCredentialsNeedsSignIn =>
      'La sessione è scaduta. Accedi di nuovo per fare questa modifica.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Hai effettuato l\'accesso con Google o Apple, quindi non hai ancora una password. Possiamo mandarti via email un link per impostarne una.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Mandami un link via email';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Controlla la tua email: troverai un link per impostare la password.';

  @override
  String get accountCredentialsRateLimited =>
      'Troppi tentativi. Aspetta qualche minuto.';

  @override
  String get accountCredentialsNetwork =>
      'Non riusciamo a raggiungere Divine. Controlla la connessione e riprova.';

  @override
  String get accountCredentialsUnknown => 'Non ha funzionato. Riprova.';

  @override
  String get changePasswordSubtitle =>
      'Scrivi la password attuale, poi scegline una nuova.';

  @override
  String get changePasswordCurrentLabel => 'Password attuale';

  @override
  String get changePasswordWrongCurrent =>
      'Questa non è la tua password attuale.';

  @override
  String get changePasswordSuccess => 'Password cambiata.';

  @override
  String get changeEmailSubtitle =>
      'Ti manderemo un link al tuo nuovo indirizzo. Se al tuo account è già associato un indirizzo email, manderemo un link anche lì.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Sul tuo account: $email';
  }

  @override
  String get changeEmailNewLabel => 'Nuova e-mail';

  @override
  String get changeEmailPasswordLabel => 'La tua password';

  @override
  String get changeEmailSameAsCurrent => 'È già il tuo indirizzo e-mail.';

  @override
  String get changeEmailWrongPassword => 'Questa non è la tua password.';

  @override
  String get changeEmailSubmit => 'Richiedi conferma';

  @override
  String get changeEmailSentTitle => 'Controlla la tua email';

  @override
  String changeEmailSentMessage(String email) {
    return 'Apri il link ricevuto a $email. Se al tuo account è già associato un indirizzo email, apri anche il link ricevuto lì.';
  }

  @override
  String get changeEmailSentExpiry => 'Ogni link scade dopo 24 ore.';

  @override
  String get changeEmailSentDone => 'Ok, capito';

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
  String get socialProofMutual => 'Reciproco';

  @override
  String get socialProofFollowsYou => 'Ti segue';

  @override
  String get socialProofYouFollow => 'Segui già';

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
      'I video non si caricano al momento.\nDipende da noi, non da te — ci stiamo lavorando.';

  @override
  String get feedOfflineMessage =>
      'Sei offline.\nControlla la connessione e riprova.';

  @override
  String get dbFailureTitle => 'impossibile sbloccare il database locale';

  @override
  String get dbFailureAdviceResettable =>
      'Riavviare non risolverà il problema. Reimpostare il database locale qui sotto dà a Divine un nuovo inizio — il tuo account resta.';

  @override
  String get dbFailureAdviceRestart =>
      'Riavvia Divine dopo aver sbloccato il dispositivo. Se continua a succedere, aggiorna l\'app o contatta l\'assistenza.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Prova a riavviare Divine una volta. Se continua a succedere, aggiorna l’app o contatta l’assistenza. I tuoi dati locali sono ancora presenti.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostica: $code';
  }

  @override
  String get dbFailureCloseApp => 'chiudi Divine';

  @override
  String get dbFailureResetAction => 'reimposta database locale';

  @override
  String get dbFailureConfirmTitle => 'reimpostare il database locale?';

  @override
  String get dbFailureConfirmBody =>
      'Il tuo account resta. Le bozze e le clip salvate su questo dispositivo vengono eliminate — messaggi e feed tornano dalla rete.';

  @override
  String get dbFailureResetConfirm => 'reimposta ora il database locale';

  @override
  String get dbFailureCancel => 'annulla';

  @override
  String get dbFailureResetFailed =>
      'Non ha funzionato. Chiudi Divine e riprova.';

  @override
  String get dbFailureResetDoneTitle => 'database locale reimpostato';

  @override
  String get dbFailureResetDoneBody =>
      'Chiudi Divine e riaprilo — al prossimo avvio verrà creato un nuovo database locale.';

  @override
  String get authSignInOptionsInfo => 'Informazioni sulle opzioni di accesso';

  @override
  String get authShowPassword => 'Mostra password';

  @override
  String get authHidePassword => 'Nascondi password';

  @override
  String get followUserSemanticLabel => 'Segui utente';

  @override
  String get unfollowUserSemanticLabel => 'Smetti di seguire l\'utente';

  @override
  String get commentsLoadingSemanticLabel => 'Caricamento commenti';

  @override
  String get analyticsWindowAll => 'Tutto';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Segui utente $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Smetti di seguire l\'utente $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / mese';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / anno';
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
  String get updateGentleTitle => 'Nuova versione';

  @override
  String updateGentleBody(String version) {
    return 'È uscita la $version';
  }

  @override
  String get updateModerateTitle =>
      'C\'è un aggiornamento dall\'ultima volta che hai controllato';

  @override
  String get updateUrgentTitle => 'Ti mancano correzioni importanti';

  @override
  String get requiredUpdateTitle => 'È ora di aggiornare Divine';

  @override
  String get requiredUpdateBody =>
      'Questa versione ha un problema e non possiamo lasciarla in funzione. Aggiorna per continuare. Le tue bozze e le tue clip restano su questo dispositivo.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Questa versione non si può più usare';

  @override
  String get requiredUpdateUnavailableBody =>
      'Ha un problema e non possiamo lasciarla in funzione, e per ora non troviamo un aggiornamento per questo dispositivo. Riprova più tardi o contatta l\'assistenza. Non eliminare l\'app, o perderai le tue bozze e le tue clip.';

  @override
  String get updateNotNow => 'Non ora';

  @override
  String get updateAction => 'Aggiorna';

  @override
  String get announcementViewContest => 'Vedi il concorso';

  @override
  String get featuredFeedUnavailable =>
      'Questo feed in evidenza non è più disponibile.';

  @override
  String updateNewIn(String version) {
    return 'Novità nella versione $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Aggiornamento disponibile';

  @override
  String get soundUploadChooseFile => 'Scegli un file audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV o FLAC';

  @override
  String get soundUploadChangeFile => 'Cambia';

  @override
  String get soundUploadReuseNotice =>
      'Chiunque su Divine può usare questo suono nei propri video. Vieni sempre accreditato.';

  @override
  String get soundUploadShareAction => 'Condividi suono';

  @override
  String get soundUploadShared => 'Il tuo suono è online e salvato in Suoni.';

  @override
  String get soundUploadFailed =>
      'Non è stato possibile condividere quel suono. Riprova.';

  @override
  String get soundUploadSignInFirst => 'Accedi per condividere un suono.';

  @override
  String get soundUploadAccountRestricted =>
      'Il tuo account è limitato, quindi questo suono non è stato condiviso.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Vuoi eliminare questo suono?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'È tuo, quindi sparisce dalle liste dei suoni e dai crediti di Divine per tutti. Il file audio in sé resta per ora raggiungibile al suo link, e i video che già lo usano mantengono il loro audio.';

  @override
  String get savedSoundDeleteForEveryone => 'Elimina per tutti';

  @override
  String get savedSoundRemoveLocallyOnly => 'Rimuovilo solo da Suoni';

  @override
  String get savedSoundDeleted => 'Suono eliminato';

  @override
  String get savedSoundDeleteFailed =>
      'Non è stato possibile eliminare quel suono. Riprova.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Puoi eliminare solo i suoni che hai condiviso.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Riprova a salvare in Suoni';

  @override
  String get crosspostingBenefitTitle => 'Porta i tuoi loop ovunque';

  @override
  String get crosspostingBenefitBody =>
      'Pubblica una volta su Divine, condividi direttamente su Instagram. La tua gente è già là fuori — vai a conoscerla. Ogni loop che invii porta con sé un piccolo link a casa, così anche il prossimo creator ci trova.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Collega $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Impostalo una volta';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Ogni nuovo loop che pubblichi va a $platform per te — senza tap extra. Vale solo per i loop che pubblichi dopo averlo attivato.';
  }

  @override
  String get crosspostingAutoEnable => 'Attiva automatico';

  @override
  String get settingsAccountTitle => 'Account';

  @override
  String get settingsWhatYouSeeTitle => 'Cosa vedi';

  @override
  String get settingsCreateShareTitle => 'Crea e condividi';

  @override
  String get settingsPrivacySafetyTitle => 'Privacy e sicurezza';

  @override
  String get settingsAppPreferencesTitle => 'Preferenze dell’app';

  @override
  String get settingsConnectionsTitle => 'Connessioni';

  @override
  String get settingsHelpAboutTitle => 'Aiuto e informazioni su Divine';

  @override
  String get settingsCreatorToolsSection => 'Strumenti per creator';

  @override
  String get settingsNostrNetworkSection => 'Rete Nostr';

  @override
  String get settingsAboutDivineSection => 'Informazioni su Divine';

  @override
  String get settingsAdvancedSection => 'Avanzate';

  @override
  String get settingsAccountSubtitle =>
      'Accesso, identità, chiavi e dati dell’account';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Lingua, sottotitoli, formato video e filtri';

  @override
  String get settingsCreateShareSubtitle =>
      'Registrazione, pubblicazione e strumenti per creator';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Dati di utilizzo, moderazione e account bloccati';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Aspetto, lingua, archivio e opzioni avanzate';

  @override
  String get settingsConnectionsSubtitle =>
      'App, relay, server multimediali e autorizzazioni';

  @override
  String get settingsHelpAboutSubtitle =>
      'Assistenza, informazioni legali e dettagli dell’app';

  @override
  String get settingsDiscordTitle => 'Unisciti al nostro server Discord';

  @override
  String get settingsDiscordSubtitle =>
      'Parla con il team e la community di Divine';

  @override
  String get settingsDiscordOpenError => 'Impossibile aprire Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted loop',
      many: '$formatted loop',
      one: '$formatted loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persone',
      many: '$count persone',
      one: '$count persona',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membri',
      many: '$count membri',
      one: '$count membro',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Vedi tutti';

  @override
  String get peopleListsLoadFailed => 'Impossibile caricare questa lista.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Aggiungi persone a una lista e i loro video più recenti finiscono in un unico feed che chiunque può guardare.';

  @override
  String get peopleListsPublicNotice =>
      'Questa lista è pubblica. Chiunque può vederne il nome, la descrizione e le persone incluse.';

  @override
  String get peopleListsPeopleLabel => 'Persone';

  @override
  String get peopleListsPeopleNone => 'Nessuna persona aggiunta';

  @override
  String get peopleListsSessionChanged =>
      'Il tuo account o l’accesso alla lista è cambiato. Riapri questa pagina per continuare.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Privata, $count',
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
          'Ricollega questi account nelle impostazioni di crosspost per continuare a pubblicare: $platforms.',
      many:
          'Ricollega questi account nelle impostazioni di crosspost per continuare a pubblicare: $platforms.',
      one:
          'Ricollega $platforms nelle impostazioni di crosspost per continuare a pubblicare.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Traduzione automatica';

  @override
  String get ideasNeedIdeas => 'Ti servono idee?';

  @override
  String get ideasHide => 'Nascondi idee';

  @override
  String get ideasFromVideo => 'Dal mio video';

  @override
  String get ideasSurprise => 'Sorprendimi';

  @override
  String get ideasPrepare => 'Prepara i suggerimenti sul dispositivo';

  @override
  String get ideasUnavailable =>
      'Le idee dal video non sono disponibili ora. Prova Sorprendimi.';

  @override
  String get ideasSourceVideo => 'Basato sul tuo video';

  @override
  String get ideasSourceTranscript => 'Basato sulla tua trascrizione';

  @override
  String get ideasSourcePremade => 'Un po’ di ispirazione';

  @override
  String get ideasUseBoth => 'Usa entrambi';

  @override
  String get ideasMore => 'Altre idee';

  @override
  String get ideasGenerateTranscript => 'Genera trascrizione';

  @override
  String get ideasEditTranscript => 'Modifica trascrizione';

  @override
  String get ideasTranscript => 'Trascrizione per le idee';

  @override
  String get ideasTranscriptionNotice =>
      'La trascrizione usa il servizio Divine, con il dispositivo come alternativa. I suggerimenti di testo restano sul telefono. Non verranno aggiunti sottotitoli al post.';

  @override
  String get ideasApplied => 'Idea aggiunta. Falla tua.';

  @override
  String get ideasUndo => 'Annulla';

  @override
  String get ideasTitleOne => 'Un piccolo momento';

  @override
  String get ideasDescriptionOne => 'Mi andava di condividerlo.';

  @override
  String get ideasTitleTwo => 'Eccoci';

  @override
  String get ideasDescriptionTwo => 'Un pezzetto della mia giornata.';

  @override
  String get ideasTitleThree => 'Da vedere in loop';

  @override
  String get ideasDescriptionThree => 'Un momento da conservare.';

  @override
  String get ideasTitleFour => 'L’ho fatto io';

  @override
  String get ideasDescriptionFour => 'Un piccolo contributo da parte mia.';

  @override
  String get ideasTitleFive => 'Senza grandi spiegazioni';

  @override
  String get ideasDescriptionFive => 'Volevo solo condividere.';

  @override
  String get ideasTitleSix => 'Un po’ di oggi';

  @override
  String get ideasDescriptionSix => 'Lo lascio qui.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stanze, $displayCount messaggi non letti',
      many: 'Stanze, $displayCount messaggi non letti',
      one: 'Stanze, $displayCount messaggio non letto',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount da leggere',
      many: '$displayCount da leggere',
      one: '$displayCount da leggere',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount messaggi non letti',
      many: '$displayCount messaggi non letti',
      one: '$displayCount messaggio non letto',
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
      other: '$displayCount persone',
      many: '$displayCount persone',
      one: '$displayCount persona',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount messaggi',
      many: '$displayCount messaggi',
      one: '$displayCount messaggio',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Ultime 24 ore';

  @override
  String get messagesRoomLoading => 'Controllo dell’attività…';

  @override
  String get messagesRoomLoadFailed => 'Impossibile caricare l’attività.';

  @override
  String get messagesRoomEmpty => 'Nessun messaggio recente. Di’ ciao.';

  @override
  String get messagesDirect => 'Diretti';

  @override
  String get messagesRooms => 'Stanze';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Stanze ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Stanze di prova pubbliche';

  @override
  String get messagesPublicTestDisclosure =>
      'Queste stanze di prova sono pubbliche. Chiunque abbia accesso può leggere i tuoi messaggi.';

  @override
  String get messagesNoRooms => 'Ancora nessuna stanza';

  @override
  String get messagesRoomConnectionError =>
      'Impossibile raggiungere questa stanza. Controlla la connessione e riprova.';

  @override
  String get followedHashtagsTitle => 'Hashtag seguiti';

  @override
  String get manageHashtags => 'Gestisci hashtag';

  @override
  String get followedHashtagsEmpty =>
      'Segui un hashtag dalla sua pagina per trovarlo qui.';

  @override
  String get soundRequestAction => 'Richiedi questo suono';

  @override
  String get soundRequestTitle => 'Qualcuno vuole usare il tuo suono';

  @override
  String get soundRequestDescription =>
      'Consenti il riutilizzo del suono di questo video, così chiunque potrà creare un remix.';

  @override
  String get soundRequestEnable => 'Consenti il riutilizzo del suono';

  @override
  String get soundRequestSent => 'Suono richiesto';

  @override
  String get soundReadyTitle => 'Il suono che hai richiesto è pronto';

  @override
  String get soundReadyDescription =>
      'Usalo nel tuo prossimo video o salvalo nella tua raccolta di suoni.';

  @override
  String get soundReadyUse => 'Usa questo suono';

  @override
  String get soundReadySave => 'Salva in I miei suoni';

  @override
  String get soundRequestSaved => 'Salvato';

  @override
  String get inboxRequestsMarkAllReadShort => 'Segna tutto come letto';

  @override
  String get inboxRequestsDismissed => 'Accantonate';

  @override
  String get inboxRequestsDismissedEmpty => 'Nessuna conversazione accantonata';

  @override
  String get inboxRequestDismiss => 'Accantona';

  @override
  String get inboxRequestRestore => 'Ripristina';

  @override
  String get inboxThreadMarkRead => 'Segna come letto';

  @override
  String get inboxThreadMarkedRead => 'Segnato come letto';

  @override
  String get videoEditorLayoutLabel => 'Layout';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Disponi le clip in schermo diviso';

  @override
  String get videoEditorMakeSquareLabel => 'Quadrato';

  @override
  String get videoEditorMakeVerticalLabel => 'Verticale';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Rendi il video quadrato';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Rendi il video verticale';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Ora il video è quadrato';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Ora il video è verticale';

  @override
  String get videoEditorLayoutTitle => 'Layout';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Chiudi layout';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Inserisci layout';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Affiancate';

  @override
  String get videoEditorLayoutPresetStacked => 'Sovrapposte';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Tre righe';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Una sopra due';

  @override
  String get videoEditorLayoutPresetGrid => 'Griglia da quattro';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Tre affiancate';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Due sopra una';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Una accanto a due';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Due accanto a una';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Una sopra tre';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Immagine nell\'immagine, in alto a sinistra';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Immagine nell\'immagine, in alto a destra';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Immagine nell\'immagine, in basso a sinistra';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Immagine nell\'immagine, in basso a destra';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Affiancate in diagonale';

  @override
  String get videoEditorLayoutPresetSlantedStacked =>
      'Sovrapposte in diagonale';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Tre righe in diagonale';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Quattro affiancate';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Quattro righe';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Tre sopra una';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Una accanto a tre';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Tre accanto a una';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Finestra rotonda, in alto a sinistra';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Finestra rotonda, in alto a destra';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Finestra rotonda, in basso a sinistra';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Finestra rotonda, in basso a destra';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Due finestre rotonde';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Tre finestre rotonde';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Cella $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Cella $number, vuota';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel =>
      'Sostituisci la clip nella cella';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Rimuovi la clip dalla cella';

  @override
  String get videoEditorLayoutGapLabel => 'Spaziatura';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Colore del bordo';

  @override
  String get videoEditorLayoutApplying => 'Sto disponendo il layout…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Passaggio $step di $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Non è stato possibile inserire il layout. Riprova.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Alcune clip non ci stavano: tutte le celle sono piene.';

  @override
  String userRowPosted(String time) {
    return 'Pubblicato $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Esci dal gruppo';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Membri del gruppo';

  @override
  String get inboxRenameGroup => 'Rinomina il gruppo';

  @override
  String get inboxGroupNameLabel => 'Nome del gruppo';

  @override
  String get inboxRenameGroupSave => 'Salva';

  @override
  String get inboxRenameGroupFailed =>
      'Non è stato possibile rinominare il gruppo. Riprova.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Hai rinominato il gruppo in “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender ha rinominato il gruppo in “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Il gruppo ora si chiama “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Uscire dal gruppo?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Sparisce dalla tua posta in arrivo e i nuovi messaggi non lo riportano indietro. Scrivi di nuovo nel gruppo per rientrare. Nessun altro viene avvisato.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Esci';

  @override
  String get inboxLeftGroup => 'Hai lasciato il gruppo';

  @override
  String get listPrivateConversionTooLarge =>
      'Questa lista è troppo grande per renderla privata. Prima rimuovi alcuni video. Le tue modifiche restano qui e non sono state salvate.';

  @override
  String get listsDiscoveryLoadingLabel => 'Caricamento liste';

  @override
  String get listsDiscoveryEmpty =>
      'Stavolta non è saltata fuori nessuna lista. Trascina per aggiornare.';

  @override
  String get listSearchPeopleUnavailable =>
      'Le liste di persone non sono disponibili al momento.';

  @override
  String get listSearchVideosUnavailable =>
      'Le liste di video non sono disponibili al momento.';

  @override
  String get authAccountCleanupFailed =>
      'Non è stato possibile cancellare i dati dell’account precedente. Riprova.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Cerca persone';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Rimuovi $name dalla lista';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Impossibile aggiornare la lista. Riprova.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Aggiungi $name alla lista';
  }

  @override
  String get listMakePublicLabel => 'Rendi pubblica';

  @override
  String get listMakePublicSubtitle => 'Lascia che altri vedano questa lista';

  @override
  String get listVideoNotAdded =>
      'La tua lista è stata creata, ma questo video non è stato aggiunto.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Rendere questa lista privata rimuove anche i suoi collaboratori.';

  @override
  String get listVideoPendingSync =>
      'La tua lista e il tuo video sono salvati qui. Il video è in attesa di sincronizzazione.';

  @override
  String get listRetrySync => 'Sincronizza ora';

  @override
  String get listRelayBlocked =>
      'Il relay ha rifiutato questa modifica. Le tue modifiche sono salvate su questo dispositivo.';

  @override
  String get listConflictNotice =>
      'Questo elenco è stato modificato altrove. Le tue modifiche locali sono ancora salvate qui.';

  @override
  String get listUseLatestVersion => 'Usa l’ultimo elenco sincronizzato';

  @override
  String get listDiscardDraftConfirmation =>
      'Le tue modifiche locali verranno scartate e sostituite con l’ultimo elenco sincronizzato.';

  @override
  String get listDiscardLocalEdits => 'Scarta le modifiche locali';

  @override
  String get listPermissionsUnconfirmed =>
      'Non è stato possibile confermare questa modifica. Riprova.';

  @override
  String get listRecoveryPending =>
      'Questa lista ha modifiche in attesa di sincronizzazione.';

  @override
  String get listPermissionsRecoveryPending =>
      'La modifica è stata accettata. Tocca Sincronizza ora per completare il salvataggio. Le modifiche sono sospese fino ad allora.';

  @override
  String get listRecoveryReadOnly =>
      'Alcune modifiche salvate alle liste di video devono essere recuperate. Puoi vedere le liste di video, ma la modifica è sospesa.';

  @override
  String get listAddToLists => 'Aggiungi alle liste';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'L’eliminazione del tuo account è in corso, ma non siamo riusciti a completare la disconnessione. Riprova.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Il tuo account Divine è stato eliminato, ma la tua sessione è ancora aperta su questo dispositivo. Riprova.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loop reso più fluido';

  @override
  String get videoEditorLoopRepairProgress => 'Allineamento del loop…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loop reso più fluido. Rimossi $seconds s.';
  }

  @override
  String get notificationFromDivine => 'Da Divine';

  @override
  String get announcementUnavailable =>
      'Questo annuncio non è più disponibile.';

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
  String get creatorHighlightLabel => 'Il tuo momento del giorno';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Video che hai creato oggi: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Giorni creativi questa settimana: $count. Continua così.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visualizzazioni totali finora dei video che hai pubblicato questa settimana: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Il più visto tra i video che hai pubblicato questa settimana';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visualizzazioni finora: $countString, e continuano.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mi piace finora sui video che hai pubblicato questa settimana: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Commenti finora sui video che hai pubblicato questa settimana: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Guarda le tue statistiche';

  @override
  String get creatorHighlightInvite => 'Invita chi conosci';

  @override
  String get inviteFriendsTitle => 'Invita chi conosci';

  @override
  String get inviteFriendsMessageLabel => 'Il tuo messaggio';

  @override
  String get inviteFriendsDefaultMessage =>
      'Ti ricordi Vine? È tornato e hanno vietato l’IA!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Il tuo link viene aggiunto alla fine: $url';
  }

  @override
  String get inviteFriendsShare => 'Condividi';

  @override
  String get inviteFriendsShareFailed =>
      'Impossibile aprire la condivisione. Riprova.';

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
      'Facciamo un video insieme! Apri Divine, entra nella mia stanza e filma la tua parte.';

  @override
  String get collabRoomJoinDmBody =>
      'Ci sono! Non vedo l\'ora di filmare la mia parte.';

  @override
  String get collabRoomDeclineDmBody => 'Stavolta non ci sono. Divertitevi!';

  @override
  String get collabRoomLeaveDmBody => 'Ho lasciato la nostra stanza video.';

  @override
  String get collabRoomStartedDmBody =>
      'Si gira! Apri Divine e filma la tua parte.';

  @override
  String get collabRoomPostedDmBody =>
      'Il nostro video è online! Grazie per averne fatto parte.';

  @override
  String get collabRoomCancelledDmBody =>
      'Ho annullato la nostra stanza video.';

  @override
  String get collabRoomUpdatedDmBody =>
      'La nostra stanza video è cambiata. Apri Divine per vedere le novità.';

  @override
  String get collabRoomCameraMode => 'Insieme';

  @override
  String get collabRoomTitle => 'Fatelo insieme';

  @override
  String get collabRoomMissing => 'Questa stanza non c\'è più.';

  @override
  String get collabRoomYou => 'Tu';

  @override
  String get collabRoomHost => 'Host';

  @override
  String get collabRoomStatusInvited => 'Invitato';

  @override
  String get collabRoomStatusJoined => 'Dentro';

  @override
  String get collabRoomStatusPartIn => 'Parte arrivata';

  @override
  String get collabRoomStatusDeclined => 'Non può';

  @override
  String get collabRoomStatusLeft => 'Uscito';

  @override
  String get collabRoomStatusRemoved => 'Non in questa';

  @override
  String get collabRoomPickLayout => 'Scegli un layout';

  @override
  String get collabRoomStartButton => 'Inizia a girare';

  @override
  String get collabRoomStartHint =>
      'Inizia appena qualcuno entra. Chi non è entrato a quel punto salta questo giro.';

  @override
  String get collabRoomWaitingForHost =>
      'In attesa che l\'host inizi a girare.';

  @override
  String get collabRoomJoinButton => 'Entra';

  @override
  String get collabRoomLeaveButton => 'Lascia la stanza';

  @override
  String get collabRoomFilmPartButton => 'Filma la mia parte';

  @override
  String get collabRoomRefilmPartButton => 'Rifilmala';

  @override
  String get collabRoomFilmHint =>
      'Ognuno filma la propria parte. Viene ritagliata sulla forma della tua cella.';

  @override
  String get collabRoomComposeButton => 'Monta il video';

  @override
  String get collabRoomComposeWaiting => 'In attesa delle parti di tutti.';

  @override
  String get collabRoomSoundHint => 'Tocca una parte per usarne l\'audio.';

  @override
  String get collabRoomSoundSemanticLabel => 'Usa l\'audio di questa parte';

  @override
  String get collabRoomRemoveMember => 'Rimuovi';

  @override
  String get collabRoomCancelButton => 'Annulla';

  @override
  String get collabRoomCancelConfirmTitle => 'Annullare questo video?';

  @override
  String get collabRoomCancelConfirmBody => 'La stanza si chiude per tutti.';

  @override
  String get collabRoomPickNewLayout =>
      'Qualcuno è uscito. Scegli un layout per chi è rimasto.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Si è aggiunto qualcuno. Scegli un layout per tutti.';

  @override
  String get collabRoomComposing => 'Montaggio in corso…';

  @override
  String get collabRoomComposeFailed =>
      'Impossibile montare il video. Riprova.';

  @override
  String get collabRoomPosted => 'Questo video è online. Bel lavoro, tutti!';

  @override
  String get collabRoomCancelled => 'Questa stanza è stata annullata.';

  @override
  String get collabRoomActionFailed =>
      'Non è andata. Controlla la connessione e riprova.';

  @override
  String get collabRoomRemovedYou => 'Non sei in questa.';

  @override
  String get collabRoomDeclinedYou => 'Hai rifiutato questa.';

  @override
  String get collabRoomPartSent =>
      'La tua parte è arrivata. L\'host monta tutto.';

  @override
  String get collabRoomPartTitle => 'La tua parte';

  @override
  String get collabRoomPartRendering => 'Preparo la tua parte…';

  @override
  String get collabRoomPartRenderFailed =>
      'Impossibile preparare la tua parte.';

  @override
  String get collabRoomPartSendButton => 'Invia la mia parte';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Carico la tua parte… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Caricata. Pronta da inviare.';

  @override
  String get collabRoomInviteAgain => 'Invita di nuovo';

  @override
  String get collabRoomLeaveConfirmTitle => 'Lasciare questa stanza?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Solo l\'host può invitarti di nuovo.';

  @override
  String get collabRoomPartSendFailed =>
      'Impossibile inviare la tua parte. Riprova.';

  @override
  String get collabRoomLobbyTitle => 'Fate un video insieme';

  @override
  String get collabRoomLobbyBody =>
      'Invita fino a 3 amici. Ognuno filma la propria parte e tutto si unisce in un video a schermo diviso.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Tu e fino a 3 persone. Un solo video a schermo diviso.';

  @override
  String get collabRoomLobbyInvite => 'Invita amici';

  @override
  String get collabRoomInvitePickerTitle => 'Chi c\'è?';

  @override
  String get collabRoomTileHosting => 'La tua stanza';

  @override
  String get collabRoomTileGuest => 'La stanza di un amico';

  @override
  String collabRoomTileOwner(String name) {
    return 'La stanza di $name';
  }

  @override
  String get collabRoomTileInvited => 'Hai un invito';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Si girano le parti · $done di $total';
  }

  @override
  String get collabRoomPhaseLobby => 'In attesa che entrino persone';

  @override
  String get collabRoomPhaseReady => 'Pronti a girare';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'In attesa che l\'host inizi a girare';

  @override
  String get collabRoomCreateFailed =>
      'Impossibile inviare gli inviti. Riprova.';

  @override
  String get collabRoomInviteCardTitle => 'Facciamo un video insieme';

  @override
  String get collabRoomInviteCardBody =>
      'Entra nella stanza, e ognuno filma la propria parte.';

  @override
  String get collabRoomOpenButton => 'Apri stanza';

  @override
  String get collabRoomCallMute => 'Silenzia';

  @override
  String get collabRoomCallUnmute => 'Riattiva audio';

  @override
  String get collabRoomCallCameraOn => 'Accendi la fotocamera';

  @override
  String get collabRoomCallCameraOff => 'Spegni la fotocamera';

  @override
  String get collabRoomCallConnecting => 'Collegamento della chiamata…';

  @override
  String get collabRoomCallFailed =>
      'Impossibile avviare la chiamata. Controlla che Divine possa usare il microfono.';

  @override
  String get collabRoomCallUnreachable =>
      'Impossibile raggiungere gli altri. Controlla la connessione e riprova.';

  @override
  String get collabRoomCallJoin => 'Entra nella chiamata';

  @override
  String get collabRoomCallCameraFailed =>
      'Impossibile accendere la fotocamera.';

  @override
  String get collabRoomCallMuted => 'Silenziato';

  @override
  String get collabRoomSwapSeatHint =>
      'Tocca due posti nel layout per scambiarli.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Scambia questo posto';

  @override
  String get collabRoomArrangementSideBySide => 'Affiancate';

  @override
  String get collabRoomArrangementSeries => 'Una dopo l\'altra';

  @override
  String get collabRoomPartLengthLabel => 'Ogni parte';

  @override
  String get collabRoomSwapOrderHint =>
      'Tocca due parti per scambiarne l\'ordine.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Ognuno filma la propria parte, fino a $seconds s. Le parti scorrono una dopo l\'altra.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Ci sono tutte le parti. Monta il video!';

  @override
  String get badgeDiscoveryTitle => 'I badge uniscono le persone';

  @override
  String get badgeDiscoveryBody =>
      'Chiunque può creare e assegnare badge. Scegli tu quali mostrare sul tuo profilo. Esplora un badge per conoscere la sua comunità e seguirne le persone.';

  @override
  String get badgeDiscoveryMyBadges => 'I miei badge';

  @override
  String get badgeDiscoveryEmpty =>
      'Nessuna comunità trovata per ora. Trascina verso il basso per riprovare.';

  @override
  String get badgeCommunityFollowHint =>
      'Aggiunge i video della comunità al feed Seguiti. Segui le persone singolarmente.';

  @override
  String get badgeOfficialLabel => 'Ufficiale';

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
    return 'Scopri di più su $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Video di $badgeName';
  }

  @override
  String get menuBarEdit => 'Composizione';

  @override
  String get menuBarUndo => 'Annulla';

  @override
  String get menuBarRedo => 'Ripristina';

  @override
  String get menuBarCut => 'Taglia';

  @override
  String get menuBarCopy => 'Copia';

  @override
  String get menuBarPaste => 'Incolla';

  @override
  String get menuBarSelectAll => 'Seleziona tutto';

  @override
  String get menuBarView => 'Vista';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Video precedente';

  @override
  String get menuBarNextVideo => 'Video successivo';

  @override
  String get menuBarPlayPause => 'Riproduci/Pausa';

  @override
  String get menuBarMute => 'Disattiva audio';

  @override
  String get menuBarUnmute => 'Riattiva audio';

  @override
  String get menuBarWindow => 'Finestra';

  @override
  String get menuBarHelp => 'Aiuto';

  @override
  String get emailConfirmationTitle => 'Conferma la tua email';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Abbiamo inviato un link a $email. Toccalo per sbloccare i messaggi e assicurarti di poter sempre rientrare nel tuo account.';
  }

  @override
  String get emailConfirmationResendButton => 'Invia di nuovo l\'email';

  @override
  String emailConfirmationNotice(String email) {
    return 'Ci sei! Controlla $email per confermare il tuo account.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Conferma richiesta. Controlla la posta in arrivo.';

  @override
  String get emailConfirmationResendFailed =>
      'Invio non riuscito. Riprova tra poco.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Conferma la tua email per iniziare a scrivere messaggi';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Tocca il link che abbiamo inviato a $email. Poi i messaggi sono tutti tuoi.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Cerca il link di conferma nella tua posta in arrivo.';

  @override
  String get emailConfirmationDone => 'Email confermata. Messaggi sbloccati.';

  @override
  String get emailConfirmationLinkConfirmed => 'Email confermata.';

  @override
  String get emailConfirmationAddEmailTitle => 'Aggiungi un\'email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Al momento il tuo account non ha un\'email. Aggiungine una per poter sempre rientrare.';

  @override
  String get emailConfirmationAddEmailButton => 'Aggiungi email';

  @override
  String get emailConfirmationSendBlocked =>
      'Conferma la tua email per inviare messaggi.';

  @override
  String get emailConfirmationCapReached =>
      'Hai raggiunto il limite orario per i nuovi account. Conferma la tua email per toglierlo.';

  @override
  String get findPeopleTitle => 'Trova persone';

  @override
  String get findPeopleDescription =>
      'Segui creator attivi e archivi Vine ripristinati.';

  @override
  String get findPeopleSuggested => 'Suggerito per te';

  @override
  String get findPeopleArchive => 'Archivio Vine ripristinato';

  @override
  String get findPeopleEmpty =>
      'Per ora non ci sono altri suggerimenti. Prova a cercare qualcuno.';

  @override
  String get findPeopleDismiss => 'Nascondi suggerimento';

  @override
  String get findPeopleLoadMore => 'Carica altro';

  @override
  String get findPeopleContinueWatching => 'Continua a guardare';

  @override
  String get settingsSearchHint => 'Cerca nelle impostazioni';

  @override
  String get settingsSearchNoResults =>
      'Nessuna impostazione trovata. Prova un’altra parola.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'dimensione carattere font zoom ingrandire rimpicciolire lettere più grandi più piccole accessibilità';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema modalità scura modalità chiara colori';

  @override
  String get libraryBackupTitle => 'Backup della libreria';

  @override
  String get settingsStorageBackupDescription =>
      'Sposta i tuoi clip e le bozze su un altro dispositivo. Le loro credenziali di contenuto li seguono.';

  @override
  String get settingsStorageBackupButton => 'Esegui o ripristina un backup';

  @override
  String get libraryBackupIntro =>
      'Salva i tuoi clip e le tue bozze in un unico file, poi ripristinalo su un altro dispositivo. Le credenziali di contenuto restano con i tuoi clip.';

  @override
  String get libraryBackupEncryptionNote =>
      'Il file è crittografato. Solo il tuo account può aprirlo.';

  @override
  String get libraryBackupBackUpButton => 'Esegui il backup della libreria';

  @override
  String get libraryBackupRestoreButton => 'Ripristina da backup';

  @override
  String get libraryBackupPreparing => 'Preparo la tua libreria…';

  @override
  String get libraryBackupWriting => 'Salvataggio del backup…';

  @override
  String get libraryBackupReading => 'Apertura del backup…';

  @override
  String get libraryBackupRestoring => 'Ripristino della libreria…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done di $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'Tieni Divine aperta finché non ha finito.';

  @override
  String get libraryBackupSavedTitle => 'Backup salvato';

  @override
  String get libraryBackupRestoredTitle => 'Libreria ripristinata';

  @override
  String get libraryBackupSizeLabel => 'Dimensione';

  @override
  String get libraryBackupLeftOutTitle => 'Alcuni clip restano fuori';

  @override
  String get libraryBackupLeftOutIntro =>
      'Un backup contiene solo clip con credenziali di contenuto e bozze i cui clip le hanno tutti, così tutto ciò che ripristina prova ancora di essere stato girato con Divine. Questi elementi non possono entrarci:';

  @override
  String get libraryBackupLeftOutLabel => 'Clip esclusi';

  @override
  String get libraryBackupBackUpRestButton => 'Esegui il backup del resto';

  @override
  String get libraryBackupNothingLeft =>
      'Ancora niente può entrare in un backup.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Il suo file video non è più su questo dispositivo.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Non è stato possibile aggiungere ora le sue credenziali di contenuto, forse perché sei offline. Rifai il backup più tardi per includerlo.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Questa versione di Divine non può aggiungere credenziali di contenuto.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'I clip in stop motion sono fatti di foto, che non possono avere credenziali di contenuto.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Non ha credenziali di contenuto e Divine non può aggiungerle in seguito.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Le sue credenziali di contenuto non confermano che sia stato girato con Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Bozze escluse';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Uno dei suoi clip non è più su questo dispositivo.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Non è stato possibile aggiungere ora le credenziali di contenuto di uno dei suoi clip, forse perché sei offline. Rifai il backup più tardi per includerla.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Uno dei suoi clip non ha credenziali di contenuto e Divine non può aggiungerle in seguito.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Le credenziali di contenuto di uno dei suoi clip non confermano che sia stato girato con Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Già su questo dispositivo';

  @override
  String get libraryBackupUnreadableLabel => 'Saltati, illeggibili';

  @override
  String get libraryBackupUnprovenLabel =>
      'Saltati, senza credenziali di contenuto valide';

  @override
  String get libraryBackupDoneButton => 'Fatto';

  @override
  String get libraryBackupUnavailable =>
      'Il tuo account non è ancora pronto. Riprova tra un attimo.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Non c\'è ancora niente di cui fare il backup.';

  @override
  String get libraryBackupSignerFailed =>
      'Impossibile raggiungere la chiave del tuo account. Controlla la connessione e riprova.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Impossibile verificare le credenziali di contenuto. Connettiti a internet e riprova.';

  @override
  String get libraryBackupWrongAccount =>
      'Questo backup appartiene a un altro account. Accedi con quell\'account per ripristinarlo.';

  @override
  String get libraryBackupNotABackup =>
      'Questo file non è un backup di Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Questo backup viene da una versione più recente di Divine. Aggiorna l\'app e riprova.';

  @override
  String get libraryBackupDamaged =>
      'Questo backup è danneggiato. Non è stato ripristinato niente.';

  @override
  String get libraryBackupStorageFailed =>
      'Impossibile leggere o scrivere il file. Controlla di avere abbastanza spazio e riprova.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Le impostazioni dei contenuti NSFW sono gestite su divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Questo video è soggetto a limiti di età. Gestisci le impostazioni per i contenuti per adulti su divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine non tollera contenuti inappropriati né utenti abusivi.';

  @override
  String get cameraTipsOpenLabel => 'Consigli in 6 secondi';

  @override
  String get cameraTipsSheetTitle => 'Consigli in 6 secondi';

  @override
  String get cameraTipsAttribution => 'Tutorial di @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Per questo strumento';

  @override
  String get cameraTipsMoreSection => 'Altri consigli in 6 secondi';

  @override
  String get cameraTipsAllSection => 'Guarda i tutorial di 6 secondi';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Impossibile caricare i video tutorial';

  @override
  String get cameraTipsLoadErrorRetry => 'Riprova';

  @override
  String get cameraTipsEmptyMessage =>
      'Torna presto per nuovi tutorial di 6 secondi da @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Riproduci tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'Metti in pausa il tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Chiudi il player del tutorial';

  @override
  String get cameraTipsFullscreenLabel => 'Guarda il tutorial a schermo intero';

  @override
  String get cameraTipsExitFullscreenLabel => 'Esci dallo schermo intero';

  @override
  String get cameraTipsLoadingLabel => 'Caricamento dei tutorial';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Musica: $work di $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Autore';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author su $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licenza';

  @override
  String get cameraTipsCreditEdited => 'Modificata per questo tutorial';

  @override
  String get cameraTipsVideoUnavailable => 'Anteprima non disponibile ora';

  @override
  String get cameraTipsQuickTipCapture =>
      'Tocca o tieni premuto l\'otturatore per registrare clip fino a 6 secondi, poi rifinisci nell\'editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Tocca l\'otturatore per scattare un fotogramma alla volta e creare un\'animazione in loop.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Invita gli amici a girare insieme un loop di 6 secondi a schermo diviso.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Tocca e tieni premuto ovunque sull\'anteprima quadrata per girare loop istantanei di 6 secondi.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Ogni video su Divine viene girato nell\'app per mantenere il feed fatto da persone.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Taglia clip, aggiungi suoni, disegna o inserisci adesivi — la tua bozza resta al sicuro.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Personalizza i testi e trascinali dove vuoi nell\'inquadratura.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Disegna direttamente sul video, evidenzia momenti o copri le aree che vuoi nascondere.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Aggiungi menzioni, spunti o adesivi di risposta così gli altri possono unirsi al tuo loop.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Combina musica, suoni personalizzati o voce fuori campo e sincronizzali con le clip.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Disponi le clip a schermo diviso o staccale come livelli fluttuanti.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Combina effetti visivi, filtri o regolazioni colore per dare al tuo loop uno stile unico.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Tocca o tieni premuto per filmare';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Tocca per catturare un fotogramma';

  @override
  String get videoRecorderShutterHintClassic =>
      'Tocca e tieni premuto ovunque per filmare';

  @override
  String get walletTitle => 'Portafoglio';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu e Zap';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats',
      many: '$count sats',
      one: '$count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage =>
      'Il portafoglio non è disponibile per questo account.';

  @override
  String get walletApprovalNeededTitle => 'Approva configurazione portafoglio';

  @override
  String get walletApprovalNeededBody =>
      'Il tuo firmatario richiede l’autorizzazione per configurare il portafoglio Cashu.';

  @override
  String get walletApprovalNeededAction => 'Riprova';

  @override
  String get walletPendingRecoveryNotice =>
      'Verifica di un pagamento precedente in corso. Aggiorna se il saldo sembra incompleto.';

  @override
  String get walletRefreshTooltip => 'Aggiorna portafoglio';

  @override
  String get walletDepositAction => 'Deposita';

  @override
  String get walletWithdrawAction => 'Preleva';

  @override
  String get walletReceiveTokenAction => 'Ricevi token';

  @override
  String get walletSendTokenAction => 'Invia token';

  @override
  String get walletDepositTitle => 'Deposita via Lightning';

  @override
  String get walletAmountSatsLabel => 'Importo (sats)';

  @override
  String get walletCreateInvoiceAction => 'Crea fattura';

  @override
  String get walletInvoiceReadyTitle => 'Fattura Lightning';

  @override
  String get walletCopyInvoiceAction => 'Copia fattura';

  @override
  String get walletInvoiceCopied => 'Fattura copiata negli appunti';

  @override
  String get walletCheckPaymentAction => 'Verifica pagamento';

  @override
  String get walletDismissAction => 'Chiudi';

  @override
  String get walletWithdrawTitle => 'Paga fattura Lightning';

  @override
  String get walletInvoiceInputLabel => 'Fattura BOLT11';

  @override
  String get walletPayInvoiceAction => 'Paga fattura';

  @override
  String get walletReceiveTokenTitle => 'Riscatta token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Riscatta';

  @override
  String get walletSendTokenTitle => 'Crea token Cashu';

  @override
  String get walletExportTokenAction => 'Crea token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu pronto';

  @override
  String get walletCopyTokenAction => 'Copia token';

  @override
  String get walletTokenCopied => 'Token copiato negli appunti';

  @override
  String get walletLightningAddressCopied => 'Indirizzo Lightning copiato';

  @override
  String get walletMintsSectionTitle => 'Mint';

  @override
  String get walletNoMintsConfigured => 'Nessun mint configurato.';

  @override
  String get walletAddMintAction => 'Aggiungi mint';

  @override
  String get walletAddMintTitle => 'Aggiungi mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL del mint';

  @override
  String get walletHistorySectionTitle => 'Attività recente';

  @override
  String get walletHistoryEmpty => 'Nessuna attività del portafoglio.';

  @override
  String get walletHistoryReceived => 'Ricevuto';

  @override
  String get walletHistorySent => 'Inviato';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aggiunti $count sats al portafoglio',
      many: 'Aggiunti $count sats al portafoglio',
      one: 'Aggiunto $count sat al portafoglio',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Fattura non ancora pagata. Pagala e controlla di nuovo.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Riscattati $count sats',
      many: 'Riscattati $count sats',
      one: 'Riscattato $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Creato token da $count sats',
      many: 'Creato token da $count sats',
      one: 'Creato token da $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pagati $count sats',
      many: 'Pagati $count sats',
      one: 'Pagato $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'Pagamento in attesa di conferma.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Stato del pagamento incerto — i fondi potrebbero essere ancora in transito. Aggiorna il portafoglio prima di riprovare.';

  @override
  String get walletFeedbackMintAdded => 'Mint aggiunto';

  @override
  String get walletPaymentInsufficientBalance =>
      'Non ci sono sats sufficienti per coprire l’importo e le commissioni.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Questa persona non può ricevere Zap.';

  @override
  String get walletGenericError => 'Operazione portafoglio non riuscita';

  @override
  String get walletNotReadyError =>
      'Il portafoglio non è ancora pronto. Apri Portafoglio nelle Impostazioni per completare.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Invia Zap a $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Invia uno Zap';

  @override
  String get zapCustomAmountLabel => 'Importo personalizzato (sats)';

  @override
  String get zapCommentLabel => 'Nota (potrebbe essere pubblica)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Invia $count sats',
      many: 'Invia $count sats',
      one: 'Invia $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Saldo insufficiente. Deposita sats via Lightning per continuare.';

  @override
  String get zapAddSatsAction => 'Aggiungi sats via Lightning';

  @override
  String get zapSendingLabel => 'Invio Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inviati $count sats',
      many: 'Inviati $count sats',
      one: 'Inviato $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap in attesa di conferma';

  @override
  String get zapUncertainTitle => 'Stato Zap incerto';

  @override
  String get zapUncertainBody =>
      'Questo pagamento potrebbe essere ancora in transito. Non riprovare alla cieca — aggiorna il portafoglio prima di inviare di nuovo.';

  @override
  String get zapFailedTitle => 'Zap non riuscito';

  @override
  String get zapDoneAction => 'Fatto';

  @override
  String get zapRetryAction => 'Riprova';

  @override
  String get zapCancelAction => 'Annulla';

  @override
  String get walletPaymentSendingDisabled =>
      'L’invio di Zap è disabilitato per questo account.';

  @override
  String get walletPaymentInvalidInput =>
      'Controlla la fattura o il token e riprova.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Sposta prima i fondi del portafoglio';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Il tuo portafoglio contiene ancora sat ecash. Preleva o esporta il saldo prima di eliminare questo account — le chiavi di firma eliminate non possono essere recuperate.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Un pagamento del portafoglio è ancora in corso in background. Apri il portafoglio e aggiorna finché non termina prima di eliminare questo account.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Hai un token Cashu esportato non ancora riscattato. Controllane lo stato o riprendilo prima di eliminare questo account.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Su questo dispositivo è presente un file locale del portafoglio, ma non è stato possibile leggerne la chiave di crittografia. Controlla il portafoglio prima di eliminare questo account.';

  @override
  String get walletOpenWalletAction => 'Apri portafoglio';

  @override
  String get walletCustodyDisclosure =>
      'I saldi ecash sono custoditi dal tuo mint Cashu, non da Divine. Divine non può recuperare fondi se un mint chiude o smette di onorare i token.';

  @override
  String get walletWithdrawOnlyNotice =>
      'L’invio di Zap e i nuovi depositi sono disabilitati per questo account. Puoi comunque prelevare o esportare il saldo rimanente.';

  @override
  String get walletTakeBackTokenAction => 'Riprendi';

  @override
  String get walletReviewPaymentAction => 'Rivedi pagamento';

  @override
  String get walletReviewTokenAction => 'Rivedi token';

  @override
  String get walletPreviewAmountLabel => 'Importo';

  @override
  String get walletWithdrawFeeReserveLabel => 'Riserva commissione max';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Modifica';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Questo token proviene da un mint sconosciuto ($mintHost). Riscatta solo token da mint di cui ti fidi.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Hai una fattura di deposito Lightning attiva non ancora scaduta. Apri il portafoglio e controlla il pagamento prima di eliminare questo account.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il tuo portafoglio contiene ancora $count sats. Preleva o esporta il saldo prima di eliminare questo account — le chiavi di firma eliminate non possono essere recuperate.',
      many:
          'Il tuo portafoglio contiene ancora $count sats. Preleva o esporta il saldo prima di eliminare questo account — le chiavi di firma eliminate non possono essere recuperate.',
      one:
          'Il tuo portafoglio contiene ancora $count sat. Preleva o esporta il saldo prima di eliminare questo account — le chiavi di firma eliminate non possono essere recuperate.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Elimina comunque';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Perdere definitivamente i fondi del portafoglio?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'L’eliminazione di questo account cancella definitivamente le sue chiavi di firma. Qualsiasi saldo ecash residuo o pagamento in sospeso andrà perso per sempre e non potrà essere recuperato da Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'L’eliminazione di questo account cancella definitivamente le sue chiavi di firma. I tuoi $count sats residui andranno persi per sempre e non potranno essere recuperati da Divine.',
      many:
          'L’eliminazione di questo account cancella definitivamente le sue chiavi di firma. I tuoi $count sats residui andranno persi per sempre e non potranno essere recuperati da Divine.',
      one:
          'L’eliminazione di questo account cancella definitivamente le sue chiavi di firma. Il tuo $count sat residuo andrà perso per sempre e non potrà essere recuperato da Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Elimina e perdi i fondi';

  @override
  String get yearInReviewTitle => '2026 in loop';

  @override
  String get yearInReviewUnavailable => 'Il tuo riepilogo non è disponibile.';

  @override
  String yearInReviewThrough(String date) {
    return 'Fino al $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Mostra le mie statistiche';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La top $countString dei miei video per Mi piace',
      many: 'La top $countString dei miei video per Mi piace',
      one: 'Il mio video con più Mi piace',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Ci vediamo nel prossimo loop.';

  @override
  String get yearInReviewPreview => 'Crea il mio riepilogo';

  @override
  String get yearInReviewSharePost => 'Condividi il post';

  @override
  String get yearInReviewPublicPost =>
      'Chiunque può guardare e condividere questo post.';

  @override
  String get yearInReviewPost => 'Pubblica su Divine';

  @override
  String get yearInReviewCommunity => 'L’anno di Divine in loop';

  @override
  String get yearInReviewPosts => 'Video che ho pubblicato';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Persone che hanno guardato dal $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Alcuni video non erano disponibili e sono rimasti fuori dal riepilogo.';

  @override
  String get watchHistoryTitle => 'Cronologia';

  @override
  String get watchHistorySettingsSubtitle =>
      'I video che hai guardato su questo dispositivo';

  @override
  String get watchHistoryEmptyTitle => 'Ancora niente di guardato';

  @override
  String get watchHistoryEmptyMessage =>
      'I video che guardi compaiono qui, così puoi ritrovarli.';

  @override
  String get watchHistoryClearLabel => 'Cancella cronologia';

  @override
  String get watchHistoryClearConfirmTitle => 'Cancellare la cronologia?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Verrà eliminata da questo dispositivo e non si può annullare. I video che hai già visto possono ricomparire nei tuoi feed.';

  @override
  String get watchHistoryClearConfirmButton => 'Cancella';

  @override
  String get watchHistoryClearFailed =>
      'Non è stato possibile cancellare la cronologia. Riprova.';

  @override
  String get desktopRailActivity => 'Attività';

  @override
  String get desktopRailLibrary => 'Libreria';

  @override
  String get desktopRailCreate => 'Crea';

  @override
  String get desktopToggleAutoAdvance => 'Avanzamento automatico';

  @override
  String get desktopToggleReactions => 'Reazioni';

  @override
  String get desktopAboutMadeWith => 'Creato con';

  @override
  String get desktopProvenanceVerified => 'Verificato';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Registrato con la fotocamera di Divine e firmato sul dispositivo.';

  @override
  String get desktopProvenanceHowWeVerify => 'Come verifichiamo';

  @override
  String get desktopMenuComment => 'Commenta';

  @override
  String get desktopCopyLink => 'Copia link';

  @override
  String get desktopShareTitle => 'Condividi il loop';

  @override
  String get desktopShareSendTo => 'Invia a';

  @override
  String get desktopShareSaveToLibrary => 'Salva in Libreria';

  @override
  String get desktopShareEscToClose => 'Esc per chiudere';

  @override
  String get desktopCreatorLatestLoops => 'Ultimi loop';

  @override
  String get desktopCreatorOpenProfile => 'Apri il profilo';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Seguito da $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Seguito da $first e $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Seguito da $first, $second e altri $count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Profilo confermato';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Scopri come è confermato questo profilo';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Questo profilo ha confermato il controllo degli account qui sotto.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation conferma il controllo degli account collegati, non l\'identità legale.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Apri il profilo $platform di $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Account collegati';
}
