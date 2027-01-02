// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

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
  String get homeNewCreator => 'Creator nou';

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
    return 'Treci la contul $account pentru a deschide acest mesaj?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Mesaje directe';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Afișează o notificare fără numele expeditorului sau textul mesajului.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Acest mesaj nu este disponibil.';

  @override
  String get devOptionsClipRecovery => 'Recuperare clipuri';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Găsește înregistrări stocate în alt cont și fișiere video la care nu mai face referire nicio intrare.';

  @override
  String get devOptionsClipRecoveryScan => 'Scanează';

  @override
  String get devOptionsClipRecoveryFailure => 'Recuperarea clipurilor a eșuat';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips de clipuri',
      few: '$clips clipuri',
      one: '$clips clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts de ciorne',
      few: '$drafts ciorne',
      one: '$drafts ciornă',
    );
    return 'Vizibile acum: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Ascunse în alte conturi';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips de clipuri',
      few: '$clips clipuri',
      one: '$clips clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts de ciorne',
      few: '$drafts ciorne',
      one: '$drafts ciornă',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Mută în acest cont';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Fișiere fără referință: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Reconstruiește în bibliotecă';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nimic de recuperat';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri recuperate',
      few: '$count clipuri recuperate',
      one: '$count clip recuperat',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Raport de recuperare copiat';

  @override
  String get devOptionsStorageFootprint => 'Spațiu ocupat';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Fiecare director în care scrie aplicația. Golirea cache-ului eliberează doar o parte.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Măsoară';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Total: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Raport de stocare copiat';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Spațiul nu a putut fi măsurat';

  @override
  String get feedTuningMoreLabel => 'Mai multe ca ăsta';

  @override
  String get feedTuningLessLabel => 'Mai puține ca ăsta';

  @override
  String get feedTuningUndo => 'Anulează';

  @override
  String get dmMessageBubbleVideoReplyHint =>
      'Deschide videoclipul referențiat';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Setări';

  @override
  String get settingsSecureAccount => 'Securizează-ți contul';

  @override
  String get settingsSessionExpired => 'Sesiune expirată';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Autentifică-te din nou ca să recapeți acces complet';

  @override
  String get settingsAccountRestoreFailed => 'Restaurarea contului a eșuat';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Nu am putut debloca acel cont pe acest dispozitiv. Autentificarea din nou în el înseamnă deconectarea din contul pe care îl folosești acum.';

  @override
  String get settingsCreatorAnalytics => 'Statistici pentru creatori';

  @override
  String get settingsSupportCenter => 'Centru de asistență';

  @override
  String get settingsNotifications => 'Notificări';

  @override
  String get settingsBlueskyPublishing => 'Publicare pe Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Gestionează postarea încrucișată pe Bluesky';

  @override
  String get settingsNostrSettings => 'Setări Nostr';

  @override
  String get settingsIntegratedApps => 'Aplicații integrate';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Aplicații terțe aprobate care rulează în Divine';

  @override
  String get settingsExperimentalFeatures => 'Funcții experimentale';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Chestii care s-ar putea să sughițe—încearcă-le dacă ești curios.';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get settingsIntegrationPermissions => 'Permisiuni de integrare';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Verifică și revocă aprobările memorate pentru integrări';

  @override
  String settingsVersion(String version) {
    return 'Versiunea $version';
  }

  @override
  String get settingsVersionEmpty => 'Versiune';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Modul dezvoltator e deja activat';

  @override
  String get settingsDeveloperModeEnabled => 'Mod dezvoltator activat!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de atingeri',
      few: '$count atingeri',
      one: 'o atingere',
    );
    return 'Încă $_temp0 ca să activezi modul dezvoltator';
  }

  @override
  String get settingsShareDivine => 'Distribuie Divine prietenilor tăi';

  @override
  String get settingsSwitchAccount => 'Schimbă contul';

  @override
  String get settingsAddAnotherAccount => 'Adaugă alt cont';

  @override
  String get settingsAccountSwitchFailed =>
      'Nu s-a putut schimba contul. Încearcă din nou.';

  @override
  String get settingsUnsavedDraftsTitle => 'Ciorne nesalvate';

  @override
  String get settingsUploadInProgressTitle => 'Încărcare în curs';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'de videoclipuri',
      few: 'videoclipuri',
      one: 'videoclip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'videoclipurile rămân ca schițe',
      one: 'videoclipul rămâne ca schiță',
    );
    return 'Mai ai $count $_temp0 în curs de încărcare. Schimbarea contului oprește încărcarea — $_temp1 în acest cont.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ciorne',
      one: 'ciornă',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ciornele',
      one: 'ciorna',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'le',
      one: 'o',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'le',
      one: 'o',
    );
    return 'Ai $count $_temp0 nesalvate. Schimbarea contului âți va păstra $_temp1, dar poate vrei să $_temp2 publici sau să $_temp3 revizuiîi întâi.';
  }

  @override
  String get settingsCancel => 'Anulează';

  @override
  String get settingsSwitchAnyway => 'Schimbă oricum';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Sesiunea acelui cont a expirat. Ca să intri din nou în el, ieși din contul pe care îl folosești acum.';

  @override
  String get settingsAppVersionLabel => 'Versiunea aplicației';

  @override
  String get settingsAppLanguage => 'Limba aplicației';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (implicit pe dispozitiv)';
  }

  @override
  String get settingsAppLanguageTitle => 'Limba aplicației';

  @override
  String get settingsAppLanguageDescription =>
      'Alege limba pentru interfața aplicației';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Folosește limba dispozitivului';

  @override
  String get settingsGeneralTitle => 'Setări generale';

  @override
  String get settingsContentSafetyTitle => 'Conținut și siguranță';

  @override
  String get settingsPrivacySubtitle => 'Alege ce date de utilizare partajezi';

  @override
  String get privacySettingsAnalyticsSection => 'Statistici';

  @override
  String get privacySettingsShareUsage => 'Partajează datele de utilizare';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Ne ajută să vedem ce folosesc oamenii cu adevărat. Dacă îl oprești, datele aflate în așteptare pe acest dispozitiv sunt șterse. Rapoartele de blocare sunt trimise în continuare, ca să putem repara erorile.';

  @override
  String get privacySettingsSaveFailed =>
      'Nu am putut salva. Datele de utilizare rămân dezactivate deocamdată.';

  @override
  String get privacySettingsMessagesSection => 'Mesaje';

  @override
  String get privacySettingsTypingIndicators => 'Indicatori de scriere';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Vezi când îți scrie cineva. După ce o actualizare va permite ca Divine să partajeze asta, vor vedea și ei când scrii tu.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Nu am putut salva. Indicatorii de scriere rămân cum erau.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrări';

  @override
  String get generalSettingsSectionViewing => 'Vizionare';

  @override
  String get generalSettingsSectionCreating => 'Creație';

  @override
  String get generalSettingsSectionApp => 'Aplicație';

  @override
  String get appearanceSettingsTitle => 'Aspect';

  @override
  String get appearanceSettingsSubtitle =>
      'Alege cum arată Divine pe acest dispozitiv';

  @override
  String get appearanceSettingsSystem => 'Implicit de sistem';

  @override
  String get appearanceSettingsLight => 'Luminos';

  @override
  String get appearanceSettingsDark => 'Întunecat';

  @override
  String get appearanceSettingsTextSize => 'Mărimea textului';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Urmează mărimea textului setată pe dispozitivul tău';

  @override
  String get appearanceSettingsTextSizeSmall => 'Mică';

  @override
  String get appearanceSettingsTextSizeMedium => 'Medie';

  @override
  String get appearanceSettingsTextSizeLarge => 'Mare';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Foarte mare';

  @override
  String get generalSettingsClosedCaptions => 'Subtitrări';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Afișează subtitrările când videoclipurile le includ';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Doar videoclipuri pătrate';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Păstrează feedurile în formatul clasic pătrat';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'de bucle',
      few: 'bucle',
      one: 'buclă',
    );
    return '$compactCount $_temp0 din toate timpurile';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount din toate timpurile';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Arată totalul buclelor';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Numărul de bucle pentru toate videoclipurile persoanei care le-a creat';

  @override
  String get generalSettingsShowVideoLoops => 'Arată buclele videoclipului';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'De câte ori s-a repetat videoclipul pe care îl urmărești';

  @override
  String get generalSettingsShowPublishedDate => 'Arată data publicării';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Când a fost publicat videoclipul pe care îl urmărești';

  @override
  String get contentPreferencesTitle => 'Preferințe de conținut';

  @override
  String get contentPreferencesContentFilters => 'Filtre de conținut';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Gestionează filtrele pentru atenționări de conținut';

  @override
  String get contentPreferencesContentLanguage => 'Limba conținutului';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (implicit pe dispozitiv)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Etichetează-ți videoclipurile cu o limbă, ca privitorii să poată filtra conținutul.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Folosește limba dispozitivului (implicit)';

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
      'Fă audio-ul meu disponibil pentru refolosire';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Când e activat, alții pot folosi audio din videoclipurile tale';

  @override
  String get contentPreferencesMusicMode => 'Mod muzică';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Dezactivează reducerea zgomotului care turtește instrumentele. Mai bine pentru muzică, mai aspru pentru voci.';

  @override
  String get contentPreferencesAccountLabels => 'Etichete de cont';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Auto-etichetează-ți conținutul';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Etichete de conținut pentru cont';

  @override
  String get contentPreferencesClearAll => 'Șterge tot';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Selectează tot ce se potrivește contului tău';

  @override
  String get contentPreferencesDoneNoLabels => 'Gata (fără etichete)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Gata ($count selectate)';
  }

  @override
  String get contentFiltersAdultContent => 'Conținut pentru adulți';

  @override
  String get contentFiltersViolenceGore => 'VIOLENȚĂ ȘI SÂNGE';

  @override
  String get contentFiltersSubstances => 'Substanțe';

  @override
  String get contentFiltersOther => 'Altele';

  @override
  String get contentFiltersShow => 'Arată';

  @override
  String get contentFiltersWarn => 'Avertizează';

  @override
  String get contentFiltersFilterOut => 'Filtrează';

  @override
  String get contentFiltersShowDescription => 'Rulează ca de obicei';

  @override
  String get contentFiltersWarnDescription => 'Te întreabă întâi';

  @override
  String get contentFiltersFilterOutDescription => 'Nu apare niciodată';

  @override
  String get contentFiltersAgeGateTitle => 'Confirmă că ai cel puțin 18 ani';

  @override
  String get contentFiltersAgeGateBody =>
      'Așa deblochezi filtrele marcate cu un lacăt.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Deschide $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'Acest cont nu e disponibil';

  @override
  String get profileInvalidId => 'ID de profil invalid';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName pe Divine';
  }

  @override
  String get profileShareFailed =>
      'Nu am putut partaja profilul. Încearcă din nou.';

  @override
  String get profileShowLessForYou =>
      'Arată mai puține clipuri din acest cont în Pentru tine';

  @override
  String get profileRestoreForYou => 'Restabilește acest cont în Pentru tine';

  @override
  String get profileCopyPublicKey => 'Copiază cheia publică (npub)';

  @override
  String get profileGetEmbedCode => 'Obține codul de încorporare';

  @override
  String get profilePublicKeyCopied => 'Cheia publică a fost copiată';

  @override
  String get profileEmbedCodeCopied => 'Codul de încorporare a fost copiat';

  @override
  String get profileMoreTooltip => 'Mai multe';

  @override
  String get profileMoreSemanticLabel => 'Mai multe opțiuni';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Închide avatarul';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Închide previzualizarea avatarului';

  @override
  String get profileFollowingLabel => 'Urmărit';

  @override
  String get profileFollowLabel => 'Urmărește';

  @override
  String get profileBlockedLabel => 'Blocat';

  @override
  String get profileFollowersLabel => 'Urmăritori';

  @override
  String get profileFollowingStatLabel => 'Urmăriți';

  @override
  String get profileVideosLabel => 'Videoclipuri';

  @override
  String get profileCollabsLabel => 'Colaborări';

  @override
  String get profileLikedLabel => 'Apreciate';

  @override
  String get profileRepostsLabel => 'Redistribuiri';

  @override
  String get profileListsLabel => 'Liste';

  @override
  String get profileCommentsLabel => 'Comentarii';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de invitații de colaborator încă trebuie trimise',
      few: '$count invitații de colaborator încă trebuie trimise',
      one: '1 invitație de colaborator încă trebuie trimisă',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Am păstrat invitația în coadă. Reîncearcă aici.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Pentru „$title”. Reîncearcă aici.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Reîncearcă';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Se reîncearcă';

  @override
  String get profileSaveFailedTitle =>
      'Modificările profilului tău nu au fost trimise';

  @override
  String get profileSaveFailedDetail =>
      'Le-am păstrat. Reîncearcă pentru a le trimite acum.';

  @override
  String get profileSaveRetryAction => 'Reîncearcă';

  @override
  String get profileSaveRetryingAction => 'Se reîncearcă';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays nu au răspuns, așa că nu putem verifica dacă profilul tău are modificări mai noi. Încearcă din nou sau elimină acele relay-uri.',
      few:
          '$relays nu au răspuns, așa că nu putem verifica dacă profilul tău are modificări mai noi. Încearcă din nou sau elimină acele relay-uri.',
      one:
          '$relays nu a răspuns, așa că nu putem verifica dacă profilul tău are modificări mai noi. Încearcă din nou sau elimină acel relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Relay-ul Divine nu a răspuns, așa că nu putem verifica dacă profilul tău are modificări mai noi. Încearcă din nou în scurt timp.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Reîncercarea invitației de colaborator nu e disponibilă acum.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de invitații de colaborator încă trebuie trimise.',
      few: '$count invitații de colaborator încă trebuie trimise.',
      one: '1 invitație de colaborator încă trebuie trimisă.',
      zero: 'Invitațiile de colaborator au fost trimise.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de colaboratori nu pot primi invitații.',
      few: '$count colaboratori nu pot primi invitații.',
      one: '1 colaborator nu poate primi invitații.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de utilizatori',
      few: '$count utilizatori',
      one: '1 utilizator',
    );
    return '$_temp0';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Blochezi pe $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Când blochezi un utilizator:';

  @override
  String get profileBlockBulletHidePosts =>
      'Postările lui nu vor mai apărea în feedurile tale.';

  @override
  String get profileBlockBulletCantView =>
      'Nu va putea să-ți vadă profilul, să te urmărească sau să-ți vadă postările.';

  @override
  String get profileBlockBulletNoNotify =>
      'Nu va fi notificat despre această schimbare.';

  @override
  String get profileBlockBulletYouCanView =>
      'Tu încă vei putea să-i vezi profilul.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Blochează pe $displayName';
  }

  @override
  String get profileCancelButton => 'Anulează';

  @override
  String get profileLearnMore => 'Află mai multe';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Deblochezi pe $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'Când deblochezi acest utilizator:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Postările lui vor apărea în feedurile tale.';

  @override
  String get profileUnblockBulletCanView =>
      'Va putea să-ți vadă profilul, să te urmărească și să-ți vadă postările.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Nu va fi notificat despre această schimbare.';

  @override
  String get profileLearnMoreAt => 'Află mai multe la ';

  @override
  String get profileUnblockButton => 'Deblochează';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Nu mai urmări pe $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Blochează pe $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Deblochează pe $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Raportează-l pe $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Acordă o insignă';

  @override
  String get profileCardUnwatched => 'Videoclipuri pe care nu le-ai văzut încă';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Acordă o insignă pentru $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Adaugă $displayName la o listă';
  }

  @override
  String get profileNoCollabsTitle => 'Încă nicio colaborare';

  @override
  String get profileCollabsOwnEmpty =>
      'Videoclipurile la care colaborezi vor apărea aici';

  @override
  String get profileCollabsOtherEmpty =>
      'Videoclipurile la care colaborează vor apărea aici';

  @override
  String get profileErrorLoadingCollabs => 'Eroare la încărcarea colaborărilor';

  @override
  String get profileNoSavedVideosTitle => 'Încă nimic salvat';

  @override
  String get profileSavedOwnEmpty =>
      'Salvează videoclipuri din meniul de partajare și vor apărea aici.';

  @override
  String get profileErrorLoadingSaved =>
      'Eroare la încărcarea videoclipurilor salvate';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Nu ți-am putut debloca semnele de carte private, așa că unele ar putea lipsi. Trage în jos ca să încerci din nou.';

  @override
  String get profileNoCommentsOwnTitle => 'Încă niciun comentariu';

  @override
  String get profileNoCommentsOtherTitle => 'Fără comentarii';

  @override
  String get profileCommentsOwnEmpty =>
      'Comentariile și răspunsurile tale vor apărea aici';

  @override
  String get profileCommentsOtherEmpty =>
      'Comentariile și răspunsurile lui vor apărea aici';

  @override
  String get profileErrorLoadingComments =>
      'Eroare la încărcarea comentariilor';

  @override
  String get profileVideoRepliesSection => 'Răspunsuri video';

  @override
  String get profileCommentsSection => 'Comentarii';

  @override
  String get profileEditLabel => 'Editează';

  @override
  String get profileLibraryLabel => 'Bibliotecă';

  @override
  String get profileNoLikedVideosTitle => 'Încă niciun videoclip apreciat';

  @override
  String get profileLikedOwnEmpty =>
      'Videoclipurile pe care le apreciezi vor apărea aici';

  @override
  String get profileLikedOtherEmpty =>
      'Videoclipurile pe care le apreciază vor apărea aici';

  @override
  String get profileErrorLoadingLiked =>
      'Eroare la încărcarea videoclipurilor apreciate';

  @override
  String get profileNoRepostsTitle => 'Încă nicio redistribuire';

  @override
  String get profileRepostsOwnEmpty =>
      'Videoclipurile pe care le redistribui vor apărea aici';

  @override
  String get profileRepostsOtherEmpty =>
      'Videoclipurile pe care le redistribuie vor apărea aici';

  @override
  String get profileErrorLoadingReposts =>
      'Eroare la încărcarea videoclipurilor redistribuite';

  @override
  String get profileNoVideosTitle => 'Încă niciun videoclip';

  @override
  String get profileVideoSearchLabel => 'Caută videoclipuri';

  @override
  String get profileVideoSearchOwnTitle => 'Caută în videoclipurile tale';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Caută în videoclipuri de la $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Găsește orice videoclip după titlu, descriere sau hashtaguri.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Distribuie primul tău videoclip ca să-l vezi aici';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Acest utilizator încă n-a distribuit niciun videoclip';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Miniatură videoclip $number';
  }

  @override
  String get profileVideoPinnedValue => 'Fixat';

  @override
  String get profilePinSuccess => 'Fixat în partea de sus a profilului tău.';

  @override
  String get profileUnpinSuccess =>
      'Nu mai e fixat. S-a întors la locul lui obișnuit.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Poți fixa cel mult $count de videoclipuri. Anulează fixarea unuia ca să faci loc.',
      few:
          'Poți fixa cel mult $count videoclipuri. Anulează fixarea unuia ca să faci loc.',
      one: 'Poți fixa $count videoclip. Anulează-i fixarea ca să faci loc.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Nu s-a putut accesa rețeaua. Verifică conexiunea și încearcă din nou.';

  @override
  String get profilePinFailed =>
      'Nu am putut fixa videoclipul. Încearcă din nou.';

  @override
  String get profileUnpinFailed =>
      'Nu am putut anula fixarea videoclipului. Încearcă din nou.';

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
  String get profileShowMore => 'Arată mai mult';

  @override
  String get profileShowLess => 'Arată mai puțin';

  @override
  String get dmMessageDisplayLimitReached =>
      'Restul acestui mesaj nu este afișat.';

  @override
  String get profileCompleteYourProfile => 'Completează-ți profilul';

  @override
  String get profileCompleteSubtitle =>
      'Adaugă numele, bio și poza ca să începi';

  @override
  String get profilePleaseTryAgain => 'Încearcă din nou';

  @override
  String get profileSecureYourAccount => 'Securizează-ți contul';

  @override
  String get profileSecureSubtitle =>
      'Adaugă email și parolă ca să-ți recuperezi contul pe orice dispozitiv';

  @override
  String get profileRetryButton => 'Reîncearcă';

  @override
  String get profileSessionExpired => 'Sesiune expirată';

  @override
  String get profileSignInToRestore =>
      'Autentifică-te din nou ca să recapeți acces complet';

  @override
  String get profileSignInButton => 'Autentificare';

  @override
  String get profileMaybeLaterLabel => 'Poate mai târziu';

  @override
  String get profileSecurePrimaryButton => 'Adaugă email și parolă';

  @override
  String get profileCompletePrimaryButton => 'Actualizează-ți profilul';

  @override
  String get profileLoopsLabel => 'Bucle';

  @override
  String get profileLikesLabel => 'Aprecieri';

  @override
  String get profileMyLibraryLabel => 'Biblioteca mea';

  @override
  String get profileMessageLabel => 'Mesaj';

  @override
  String get profileShareLabel => 'Partajează profilul';

  @override
  String get profileDeletedAccountName => 'Cont șters';

  @override
  String get inboxActionReportVanishedAccount => 'Raportează acest cont';

  @override
  String get inboxActionBlockVanishedAccount => 'Blochează acest cont';

  @override
  String get inboxActionUnblockVanishedAccount => 'Deblochează acest cont';

  @override
  String get inboxBlockedVanishedAccount => 'Acest cont a fost blocat';

  @override
  String get inboxUnblockedVanishedAccount => 'Acest cont a fost deblocat';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Astfel, conversația este eliminată din inbox. Dacă îți scrie din nou, începe o conversație nouă.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Acest cont a fost șters';

  @override
  String get profileUserFallback => 'utilizator';

  @override
  String get profileLinkCopied => 'Linkul profilului a fost copiat';

  @override
  String get profileSetupEditProfileTitle => 'Editează profilul';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Configurează-ți profilul înainte de a adăuga o adresă NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Creează profil';

  @override
  String get profileSetupBackLabel => 'Înapoi';

  @override
  String get profileSetupAboutNostr => 'Despre Nostr';

  @override
  String get profileSetupProfilePublished => 'Profil publicat cu succes!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Salvezi modificările?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Salvează modificările înainte să pleci sau renunță la ele și mergi mai departe.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Salvează modificările';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Renunță la modificări';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Continuă editarea';

  @override
  String get profileSetupCreateNewProfile => 'Creezi un profil nou?';

  @override
  String get profileSetupNoExistingProfile =>
      'N-am găsit un profil existent pe relay-urile tale. Publicarea va crea un profil nou. Continuăm?';

  @override
  String get profileSetupPublishButton => 'Publică';

  @override
  String get profileSetupUsernameTaken =>
      'Numele tocmai a fost luat. Alege altul.';

  @override
  String get profileSetupClaimFailed =>
      'N-am putut revendica numele. Încearcă din nou.';

  @override
  String get profileSetupPublishFailed =>
      'N-am putut publica profilul. Încearcă din nou.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Nu s-a putut accesa rețeaua. Verifică conexiunea și încearcă din nou.';

  @override
  String get profileSetupDisplayNameLabel => 'Nume afișat';

  @override
  String get profileSetupDisplayNameRequired => 'Introdu un nume afișat';

  @override
  String get profileSetupBioLabel => 'Bio (opțional)';

  @override
  String get profileSetupWebsiteLabel => 'Site web (opțional)';

  @override
  String get profileSetupPublicKeyLabel => 'Cheie publică (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nume de utilizator (opțional)';

  @override
  String get profileSetupUsernameHelper =>
      'Folosește doar litere (a-z), cifre și cratime: numele devine adresa ta web, numeletau.divine.video. În „Nume afișat” poți folosi și spații, și simboluri.';

  @override
  String get profileSetupSaveButton => 'Salvează';

  @override
  String get profileSetupSavingButton => 'Se salvează...';

  @override
  String get profileSetupImageUrlTitle => 'Adaugă URL de imagine';

  @override
  String get profileSetupImageSelectionFailed =>
      'Selectarea imaginii a eșuat. Lipește mai jos un URL de imagine.';

  @override
  String get profileSetupImagesTypeGroup => 'imagini';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Accesul la cameră este dezactivat. Activează-l din Setări ca să faci o poză.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Accesul la cameră nu este permis pe acest dispozitiv.';

  @override
  String get cameraPickErrorBusy =>
      'Selectorul este deja deschis. Închide-l și încearcă din nou.';

  @override
  String get cameraPickErrorGeneric =>
      'N-am putut deschide camera. Încearcă din nou.';

  @override
  String get profileSetupGotItButton => 'Am înțeles';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Încărcarea imaginii a eșuat. Încearcă din nou mai târziu.';

  @override
  String get profileSetupUploadNetworkError =>
      'Eroare de rețea: verifică conexiunea la internet și încearcă din nou.';

  @override
  String get profileSetupUploadAuthError =>
      'Eroare de autentificare: deconectează-te și autentifică-te din nou.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Fișier prea mare: alege o imagine mai mică (maxim 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Încărcarea imaginii a eșuat. Serverele noastre sunt temporar indisponibile. Încearcă din nou imediat.';

  @override
  String get profileSetupBannerClearButton => 'Șterge bannerul';

  @override
  String get profileSetupBannerChangeColor => 'Culoarea bannerului';

  @override
  String get profileSetupChangeBannerTitle => 'Schimbă bannerul';

  @override
  String get profileSetupBannerColorPickerTitle =>
      'Schimbă culoarea bannerului';

  @override
  String get profileSetupBannerColorCustom => 'Personalizată';

  @override
  String get profileSetupBannerColorNone => 'Fără culoare';

  @override
  String get profileSetupBannerColorLime => 'Verde lime';

  @override
  String get profileSetupBannerColorYellow => 'Galben';

  @override
  String get profileSetupBannerColorViolet => 'Violet deschis';

  @override
  String get profileSetupBannerColorPink => 'Roz';

  @override
  String get profileSetupBannerColorOrange => 'Portocaliu';

  @override
  String get profileSetupBannerColorPurple => 'Mov';

  @override
  String get profileSetupAvatarClearButton => 'Elimină fotografia';

  @override
  String get profileSetupImageTakePhoto => 'Fă o fotografie';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Încarcă din galerie';

  @override
  String get profileSetupImagePasteLink => 'Lipește un link de imagine';

  @override
  String get profileSetupEditAvatarLabel => 'Editează poza de profil';

  @override
  String get profileSetupEditBannerLabel => 'Editează bannerul';

  @override
  String get profileSetupUsernameChecking => 'Se verifică disponibilitatea...';

  @override
  String get profileSetupUsernameAvailable => 'Numele e disponibil!';

  @override
  String get profileSetupUsernameTakenIndicator => 'Numele e deja luat';

  @override
  String get profileSetupUsernameReserved => 'Numele e rezervat';

  @override
  String get profileSetupContactSupport => 'Contactează asistența';

  @override
  String get profileSetupCheckAgain => 'Verifică din nou';

  @override
  String get profileSetupUsernameBurned => 'Acest nume nu mai e disponibil';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Sunt permise doar litere (a-z), cifre și cratime';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Numele nu poate începe sau termina cu o cratimă';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Numele trebuie să aibă 3-63 de caractere';

  @override
  String get profileSetupUsernameNetworkError =>
      'N-am putut verifica disponibilitatea. Încearcă din nou.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Format invalid de nume';

  @override
  String get profileSetupUsernameCheckFailed =>
      'N-am putut verifica disponibilitatea';

  @override
  String get profileSetupUsernameReservedTitle => 'Nume rezervat';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Numele $username e rezervat. Spune-ne de ce ar trebui să fie al tău.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'ex. E brandul meu, numele de scenă etc.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Ai contactat deja asistența? Apasă pe \"Verifică din nou\" ca să vezi dacă ți-a fost eliberat.';

  @override
  String get profileSetupSupportRequestSent =>
      'Cerere de asistență trimisă! Revenim la tine curând.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'N-am putut deschide emailul. Trimite la: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Trimite cererea';

  @override
  String get profileSetupUseOwnNip05 => 'Folosește propria ta adresă NIP-05';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Un nume precum tu@domeniultau.ro care duce la contul tău Nostr. Nu ai domeniul tău? Sari peste: numele tău de utilizator divine.video își face deja treaba.';

  @override
  String get profileSetupNip05AddressLabel => 'Adresă NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Format NIP-05 invalid (ex.: nume@domeniu.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Folosește câmpul de nume de utilizator de mai sus pentru divine.video';

  @override
  String get nostrSettingsNip05Address => 'Adresă NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Folosește numele tău de utilizator divine.video sau îndreaptă-ți identificatorul către o adresă NIP-05 de pe un domeniu pe care îl controlezi.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Salvează NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 salvat';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Nu am putut salva NIP-05. Încearcă din nou.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Folosești propriul NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 leagă un nume precum tu@domeniultau.ro de identitatea ta Nostr. Trebuie să controlezi domeniul și să găzduiești un fișier de verificare la calea corectă. Dacă e greșit, oamenii nu te mai găsesc, iar identificatorul verificat dispare. Continuă doar dacă ai configurat asta.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Continuă';

  @override
  String get profileSetupNip05ConfirmCancel => 'Anulează';

  @override
  String get profileSetupProfilePicturePreview =>
      'Previzualizare poză de profil';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine e construit pe Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' un protocol deschis și rezistent la cenzură care permite oamenilor să comunice online fără să depindă de o singură companie sau platformă. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Când te înscrii pe Divine, primești o identitate Nostr nouă.';

  @override
  String get nostrInfoOwnership =>
      'Nostr țiţi lasă în posesie conținutul, identitatea și graful social, pe care le poți folosi în multe aplicații. Rezultă mai multă alegere, mai puțină dependență și un internet social mai sănătos și mai rezilient.';

  @override
  String get nostrInfoLingo => 'Jargon Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Adresa ta publică Nostr. E sigur s-o distribui și le permite altora să te găsească, să te urmărească sau să-ți trimită mesaje pe aplicații Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Cheia ta privată și dovada de proprietate. Îți dă control total asupra identității tale Nostr, așa că ';

  @override
  String get nostrInfoNsecWarning => 'ține-o mereu secretă!';

  @override
  String get nostrInfoUsernameLabel =>
      'Nume de utilizator Nostr (adresă NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Un nume ușor de citit (gen @nume.divine.video) care duce la npub-ul tău. Face identitatea ta Nostr mai ușor de recunoscut și verificat, ca o adresă de email.';

  @override
  String get nostrInfoLearnMoreAt => 'Află mai multe la ';

  @override
  String get nostrInfoGotIt => 'Am înțeles!';

  @override
  String get videoGridRefreshLabel => 'Se caută mai multe videoclipuri';

  @override
  String get videoGridOptionsTitle => 'Opțiuni video';

  @override
  String get videoGridEditVideo => 'Editează videoclipul';

  @override
  String get videoGridPinVideo => 'Fixează videoclipul';

  @override
  String get videoGridUnpinVideo => 'Anulează fixarea';

  @override
  String get videoGridDeleteVideo => 'Șterge videoclipul';

  @override
  String get videoGridDeletingContent => 'Se șterge conținutul...';

  @override
  String get exploreTabFeatured => 'Recomandate';

  @override
  String get exploreTabClassics => 'Clasice';

  @override
  String get exploreTabLatest => 'Recente';

  @override
  String get exploreTabNew => 'Noi';

  @override
  String get exploreTabNewDiviners => 'Diviners noi';

  @override
  String get exploreTabPopular => 'Populare';

  @override
  String get exploreTabCategories => 'Categorii';

  @override
  String get exploreTabForYou => 'Pentru tine';

  @override
  String get exploreTabLists => 'Liste';

  @override
  String get exploreTabIntegratedApps => 'Aplicații integrate';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsorizat de $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsorizat';
  }

  @override
  String get featuredTabEmpty => 'Încă nu e nimic aici. Revino în curând.';

  @override
  String get featuredTabLoadFailed => 'Nu am putut încărca această colecție.';

  @override
  String get featuredTabRetry => 'Încearcă din nou';

  @override
  String get exploreNoVideosAvailable => 'Niciun videoclip disponibil';

  @override
  String get exploreErrorLoadingLists =>
      'Eroare la încărcarea listelor. Încearcă din nou.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videoclipuri noi',
      one: '1 videoclip nou',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Redă videoclipul';

  @override
  String get videoPlayerMute => 'Dezactivează sunetul videoclipului';

  @override
  String get videoPlayerUnmute => 'Activează sunetul videoclipului';

  @override
  String get videoPlayerTapHint =>
      'Atinge pentru a reda sau întrerupe. Atinge de două ori pentru a aprecia.';

  @override
  String get videoSettingsMenuOpen => 'Deschide setările de redare';

  @override
  String get videoSettingsMenuClose => 'Închide setările de redare';

  @override
  String get videoSettingsCaptionsEnable => 'Activează subtitrările';

  @override
  String get videoSettingsCaptionsDisable => 'Dezactivează subtitrările';

  @override
  String get videoSettingsAutoAdvanceOn => 'Avansare automată activată';

  @override
  String get videoSettingsAutoAdvanceOff => 'Avansare automată dezactivată';

  @override
  String get videoSettingsCaptionsOn => 'Subtitrări activate';

  @override
  String get videoSettingsCaptionsOff => 'Subtitrări dezactivate';

  @override
  String get videoSettingsReactionsOn => 'Reacții activate';

  @override
  String get videoSettingsReactionsOff => 'Reacții dezactivate';

  @override
  String get videoSettingsReactionsEnable => 'Afișează reacțiile';

  @override
  String get videoSettingsReactionsDisable => 'Ascunde reacțiile';

  @override
  String get feedReactionDismiss => 'Ascunde reacția';

  @override
  String get feedReactionOpenComment => 'Deschide în comentarii';

  @override
  String get contentWarningLabel => 'Atenționare de conținut';

  @override
  String get contentWarningNudity => 'Nuditate';

  @override
  String get contentWarningSexualContent => 'Conținut sexual';

  @override
  String get contentWarningPornography => 'Pornografie';

  @override
  String get contentWarningGraphicMedia => 'Imagini explicite';

  @override
  String get contentWarningViolence => 'Violență';

  @override
  String get contentWarningSelfHarm => 'Auto-vătămare';

  @override
  String get contentWarningDrugUse => 'Consum de droguri';

  @override
  String get contentWarningAlcohol => 'Alcool';

  @override
  String get contentWarningTobacco => 'Tutun';

  @override
  String get contentWarningGambling => 'Jocuri de noroc';

  @override
  String get contentWarningProfanity => 'Limbaj vulgar';

  @override
  String get contentWarningFlashingLights => 'Lumini care clipesc';

  @override
  String get contentWarningAiGenerated => 'Generat de AI';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Conținut sensibil';

  @override
  String get contentWarningDescNudity =>
      'Conține nuditate sau nuditate parțială';

  @override
  String get contentWarningDescSexual => 'Conține conținut sexual';

  @override
  String get contentWarningDescPorn => 'Conține conținut pornografic explicit';

  @override
  String get contentWarningDescGraphicMedia =>
      'Conține imagini explicite sau tulburătoare';

  @override
  String get contentWarningDescViolence => 'Conține conținut violent';

  @override
  String get contentWarningDescSelfHarm => 'Conține referințe la auto-vătămare';

  @override
  String get contentWarningDescDrugs => 'Conține conținut legat de droguri';

  @override
  String get contentWarningDescAlcohol => 'Conține conținut legat de alcool';

  @override
  String get contentWarningDescTobacco => 'Conține conținut legat de tutun';

  @override
  String get contentWarningDescGambling =>
      'Conține conținut legat de jocuri de noroc';

  @override
  String get contentWarningDescProfanity => 'Conține limbaj vulgar';

  @override
  String get contentWarningDescFlashingLights =>
      'Conține lumini care clipesc (avertisment de fotosensibilitate)';

  @override
  String get contentWarningDescAiGenerated =>
      'Acest conținut a fost generat de AI';

  @override
  String get contentWarningDescSpoiler => 'Conține spoilere';

  @override
  String get contentWarningDescContentWarning =>
      'Creatorul a marcat asta ca sensibil';

  @override
  String get contentWarningDescDefault => 'Creatorul a semnalat acest conținut';

  @override
  String get contentWarningDetailsTitle => 'Atenționări de conținut';

  @override
  String get contentWarningDetailsSubtitle =>
      'Creatorul a aplicat aceste etichete:';

  @override
  String get contentWarningManageFilters => 'Gestionează filtrele de conținut';

  @override
  String get contentWarningViewAnyway => 'Vezi oricum';

  @override
  String get contentWarningReportContentTooltip => 'Raportează conținutul';

  @override
  String get contentWarningBlockUserTooltip => 'Blochează utilizatorul';

  @override
  String get contentWarningBlockedTitle => 'Conținut blocat';

  @override
  String get contentWarningBlockedPolicy =>
      'Acest conținut a fost blocat din cauza încălcărilor politicii.';

  @override
  String get contentWarningNoticeTitle => 'Atenționare de conținut';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Conținut potențial dăunător';

  @override
  String get contentWarningView => 'Vezi';

  @override
  String get contentWarningReportAction => 'Raportează';

  @override
  String get contentWarningHideAllLikeThis =>
      'Ascunde tot conținutul de genul ăsta';

  @override
  String get contentWarningNoFilterYet =>
      'Încă n-ai un filtru salvat pentru această atenționare.';

  @override
  String get contentWarningHiddenConfirmation =>
      'De acum înainte ascundem postările de genul ăsta.';

  @override
  String get communitySuggestTitle => 'Ajută la clasificarea asta';

  @override
  String get communitySuggestSubtitle =>
      'Lipsește o atenționare de conținut? Sugestia ta e publică, semnată și nu poate fi retrasă.';

  @override
  String get communitySuggestSubmit => 'Sugerează';

  @override
  String get communitySuggestSuccess => 'Mulțumim. Sugestia ta a fost trimisă.';

  @override
  String get communitySuggestFailure =>
      'Nu am putut trimite sugestia ta. Încearcă din nou.';

  @override
  String get communitySuggestAlready => 'Ai sugerat asta';

  @override
  String get videoErrorNotFound => 'Videoclipul n-a fost găsit';

  @override
  String get videoErrorPlayback => 'Eroare de redare video';

  @override
  String get videoErrorAgeRestricted => 'Conținut cu restricție de vârstă';

  @override
  String get videoErrorUnavailable => 'Videoclip indisponibil';

  @override
  String get videoErrorUnavailableBody =>
      'Acest videoclip nu este disponibil acum.';

  @override
  String get videoErrorRetry => 'Reîncearcă';

  @override
  String get videoErrorContentRestricted => 'Conținut restricționat';

  @override
  String get videoErrorContentRestrictedBody =>
      'Acest videoclip a fost eliminat pentru încălcarea regulilor noastre de conținut.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifică-ți vârsta ca să vezi acest videoclip.';

  @override
  String get videoErrorSkip => 'Sari peste';

  @override
  String get videoErrorVerifyAgeButton => 'Verifică vârsta';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Nu am putut verifica vârsta. Încearcă din nou.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Nu am putut porni acest videoclip. Încearcă din nou.';

  @override
  String get videoErrorAdultContentLocked =>
      'Acest videoclip este disponibil doar pentru adulți.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Timpul de verificare a expirat. Verifică-ți conexiunea sau încearcă din nou în scurt timp.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Conținutul pentru adulți este dezactivat';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Activează-l în filtrele de conținut ca să vezi acest videoclip.';

  @override
  String get videoErrorAdultContentHiddenAction =>
      'Deschide filtrele de conținut';

  @override
  String get videoDetailLoadError => 'N-am putut încărca videoclipul';

  @override
  String get videoDetailLoadErrorBody =>
      'Ceva a mers prost pe drum. Mai încearcă o dată.';

  @override
  String get videoDetailNotFoundBody =>
      'Poate a fost șters, e în afara razei noastre sau ascuns de setările tale.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Datele tale locale s-au deteriorat';

  @override
  String get databaseCorruptionBody =>
      'Închide Divine și deschide-l din nou — reparăm automat. Salvăm ce putem din ciornele și clipurile tale, restul se reîncarcă.';

  @override
  String get databaseCorruptionCloseButton => 'Închide Divine';

  @override
  String get videoDetailContextTitle => 'Videoclip partajat';

  @override
  String get videoDetailCloseSemanticLabel => 'Închide playerul video';

  @override
  String get videoFollowButtonFollow => 'Urmărește';

  @override
  String get audioAttributionOriginalSound => 'Sunet original';

  @override
  String get audioAttributionUnavailableSound => 'Sunet indisponibil';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'cu @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'cu @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colaboratori',
      one: '1 colaborator',
    );
    return '$_temp0. Atinge pentru a vedea profilul.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'În așteptare';

  @override
  String get videoCollaboratorPendingSemanticLabel =>
      'Colaborator în așteptare';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending în așteptare)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Atinge pentru a vedea profilul.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Atinge ca să vezi videoclipuri cu acest hashtag.';
  }

  @override
  String get listAttributionFallback => 'Listă';

  @override
  String get shareVideoLabel => 'Partajează videoclipul';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Nu am putut trimite către $recipientName';
  }

  @override
  String get shareFailedToSend => 'N-am putut trimite videoclipul';

  @override
  String get shareAddedToBookmarks => 'Adăugat la semne de carte';

  @override
  String get shareRemovedFromBookmarks => 'Eliminat din semne de carte';

  @override
  String get shareFailedToAddBookmark => 'N-am putut adăuga semnul de carte';

  @override
  String get shareFailedToRemoveBookmark =>
      'N-am putut elimina semnul de carte';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Nu ți-am putut debloca semnele de carte private, așa că nu s-a schimbat nimic. Încearcă din nou peste câteva momente.';

  @override
  String get shareActionFailed => 'Acțiunea a eșuat';

  @override
  String get shareWithTitle => 'Partajează cu';

  @override
  String get shareFindPeople => 'Găsește oameni';

  @override
  String get shareFindPeopleMultiline => 'Găsește\noameni';

  @override
  String get shareDeliveryFailed => 'Încă nu s-a putut trimite';

  @override
  String shareDeliveryHeld(String name) {
    return 'Se va trimite când $name poate fi contactat';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Trimis';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name selectat';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Trimite către $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Atinge pentru a trimite. Ține apăsat pentru a adăuga un mesaj.';

  @override
  String get shareMessageHint => 'Adaugă un mesaj opțional...';

  @override
  String get videoActionUnlike => 'Retrage aprecierea';

  @override
  String get videoActionLike => 'Apreciază videoclipul';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Apreciază';

  @override
  String get videoActionRepostLabel => 'Redistribuie';

  @override
  String get videoActionShareLabel => 'Partajează';

  @override
  String get videoActionReportLabel => 'Raportează';

  @override
  String get videoActionReport => 'Raportează videoclipul';

  @override
  String get videoActionSave => 'Salvează videoclipul';

  @override
  String get videoActionEdit => 'Editează videoclipul';

  @override
  String get videoActionAboutLabel => 'Despre';

  @override
  String get videoActionEnableAutoAdvance => 'Activează avansarea automată';

  @override
  String get videoActionDisableAutoAdvance => 'Dezactivează avansarea automată';

  @override
  String get videoActionRemoveRepost => 'Elimină redistribuirea';

  @override
  String get videoActionRepost => 'Redistribuie videoclipul';

  @override
  String get videoActionViewComments => 'Vezi comentariile';

  @override
  String get videoActionMoreOptions => 'Mai multe opțiuni';

  @override
  String get videoEngagementLikersTitle => 'Apreciat de';

  @override
  String get videoEngagementRepostersTitle => 'Repostat de';

  @override
  String get videoEngagementLikersEmpty => 'Niciun like încă';

  @override
  String get videoEngagementRepostersEmpty => 'Niciun repost încă';

  @override
  String get videoEngagementLoadFailed => 'Lista nu a putut fi încărcată';

  @override
  String get videoEngagementListIncomplete => 'Nu i-am putut încărca pe toți';

  @override
  String get videoOverlayOpenMetadataFromTitle =>
      'Deschide detaliile videoclipului';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Deschide detaliile videoclipului';

  @override
  String get videoOverlayCommentBarHint => 'Adaugă un comentariu...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Adaugă un comentariu';

  @override
  String get videoOverlayCommentBarSendLabel => 'Trimite comentariul';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Comentariu publicat';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Nu am putut publica comentariul';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bucle',
      one: 'buclă',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Nu e Divine';

  @override
  String get metadataBadgeHumanMade => 'Făcut de om';

  @override
  String get metadataSoundsLabel => 'Sunete';

  @override
  String get metadataLinksLabel => 'Linkuri';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Sticker cu link, deschide $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Sticker cu playlist, deschide $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Sticker cu provocare, deschide $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Sticker cu menționare, deschide profilul';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Sticker cu hashtag, deschide #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Sticker cu sunet, deschide sunetul';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Sticker cu locație, deschide $place pe o hartă';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Sticker cu numărătoare inversă, setează un memento';

  @override
  String get videoStickerReplySemanticLabel =>
      'Sticker cu răspuns, deschide la ce răspunde acest videoclip';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Sticker cu gașca, arată cine apare în acest videoclip';

  @override
  String get videoStickerCrewSheetTitle => 'În acest videoclip';

  @override
  String get videoStickerCrewSheetEmpty => 'Nu e nimeni de afișat aici.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de zile',
      few: '$count zile',
      one: '$count zi',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Memento setat. Te anunțăm când e momentul.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Memento șters.';

  @override
  String get videoStickerCountdownOver => 'Numărătoarea inversă s-a încheiat.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Activează notificările pentru Divine ca să primești mementoul.';

  @override
  String get videoStickerCountdownReminderBody =>
      'A venit momentul! Numărătoarea inversă pe care ai salvat-o tocmai s-a încheiat.';

  @override
  String get videoStickerRsvpButton => 'Vin';

  @override
  String get videoStickerRsvpGoingButton => 'Vii';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de persoane vin',
      few: '$count persoane vin',
      one: '$count persoană vine',
      zero: 'Încă nimeni',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count de persoane vin';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Vin: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Conectează-te ca să spui că vii.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Participarea la evenimente nu e disponibilă pentru contul tău.';

  @override
  String get videoStickerRsvpFailed => 'Nu a ajuns. Încearcă din nou.';

  @override
  String get videoStickerRsvpJoined => 'Vii! Îți amintim când începe.';

  @override
  String get videoStickerRsvpReminderBody => 'Începe acum. Ai spus că vii.';

  @override
  String get videoStickerQuizRightAnswer => 'Răspuns corect';

  @override
  String get videoStickerQuizWrongAnswer => 'Răspuns greșit';

  @override
  String get videoStickerPollSignInToVote => 'Conectează-te ca să votezi.';

  @override
  String get videoStickerPollNotReady =>
      'Încă se conectează. Încearcă din nou peste o clipă.';

  @override
  String get videoStickerPollVoteFailed =>
      'Votul tău nu a ajuns. Încearcă din nou.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Voturile sunt publice. Oricine poate vedea ce ai ales.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de voturi',
      few: '$count voturi',
      one: '1 vot',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Atinge ca să răspunzi';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Răspunde: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Rândul tău';

  @override
  String get videoStickerAddYoursWatchSeries => 'Urmărește seria';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Urmărește seria: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep. $episode din $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Seria $seriesName, episodul $episode din $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ep. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Episodul $episode';
  }

  @override
  String get seriesStripLabel => 'Episoade';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episodul $episode, vizionat';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episodul $episode, în redare';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episodul $episode, nevizionat încă';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episodul $episode, nou';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episodul $episode, indisponibil';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted de episoade',
      few: '$formatted episoade',
      one: '$formatted episod',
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
  String get seriesSheetSeriesPage => 'Pagina seriei';

  @override
  String get seriesSheetPlaying => 'Se redă';

  @override
  String get seriesSheetNew => 'Nou';

  @override
  String get seriesStripShowAllEpisodes => 'Arată toate episoadele';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Începi cu episodul $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Începe cu ep. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Primește o notificare când apare episodul $episode';
  }

  @override
  String get seriesNotifyBellSubscribed => 'Te anunțăm când apar episoade noi.';

  @override
  String get seriesShelfTitle => 'Serii';

  @override
  String get seriesShelfSeeAll => 'Vezi toate';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Până la ep. $episode din $total';
  }

  @override
  String get seriesShelfEmpty => 'Încă nu există serii';

  @override
  String get exploreTabSeries => 'Serii';

  @override
  String get seriesDiscoveryEmptyTitle => 'Încă nu există serii';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Când creatorii încep să posteze episoade, seriile lor apar aici.';

  @override
  String get seriesDiscoveryErrorTitle => 'Nu am putut încărca seriile';

  @override
  String get seriesDiscoveryErrorBody =>
      'Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get seriesDiscoveryRetry => 'Încearcă din nou';

  @override
  String get seriesDiscoveryLoadingLabel => 'Se încarcă seriile';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episodul $episode, urmează';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Nu ți-am putut crea seria. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get videoSeriesPartTooShort =>
      'Înainte de publicare, asigură-te că fiecare episod durează cel puțin o jumătate de secundă.';

  @override
  String get videoSeriesScheduled =>
      'O serie 60s apare imediat, așa că nu poate avea o oră a postării. Setează ora postării pe „Acum”.';

  @override
  String get videoMetadataSeriesLabel => 'Serie';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Alege o serie';

  @override
  String get videoMetadataSeriesNone => 'Niciunul';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · publicat ca Ep. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Serie fără titlu';

  @override
  String get videoSeriesPickerTitle => 'Adaugă într-o serie';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de episoade',
      few: '$count episoade',
      one: '$count episod',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'acest videoclip devine Ep. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'ar fi Ep. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Fără serie';

  @override
  String get seriesAddEpisodesAction => 'Adaugă episoade';

  @override
  String get seriesAddEpisodesHint =>
      'Atinge videoclipurile în ordinea în care vrei să fie redate.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adaugă $count de episoade',
      few: 'Adaugă $count episoade',
      one: 'Adaugă $count episod',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de episoade adăugate',
      few: '$count episoade adăugate',
      one: '$count episod adăugat',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nu am putut adăuga $count de videoclipuri. Încearcă din nou.',
      few: 'Nu am putut adăuga $count videoclipuri. Încearcă din nou.',
      one: 'Nu am putut adăuga $count videoclip. Încearcă din nou.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty =>
      'Nu mai sunt alte videoclipuri de adăugat';

  @override
  String get seriesCreateNext => 'Înainte';

  @override
  String get seriesCreateSkip => 'Sari peste';

  @override
  String get seriesCreateEmptyTitle => 'Adaugi episoade mai târziu?';

  @override
  String get seriesCreateEmptyBody =>
      'Seriile goale nu apar în Explorează sau pe profilul tău public. Oricine are linkul le poate deschide.';

  @override
  String get seriesManageEpisodesTitle => 'Gestionează episoadele';

  @override
  String get seriesManageEpisodesEmpty => 'Nu a mai rămas niciun episod';

  @override
  String get seriesManageEpisodesSuccess => 'Episoade actualizate';

  @override
  String get seriesManageEpisodesFailure =>
      'Nu am putut salva modificările. Încearcă din nou.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Publicat pe $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Scoate episodul $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Scoți episodul $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Iese din serie când salvezi. Videoclipul nu va fi șters.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Scoate';

  @override
  String get seriesMoveEpisodesTitle => 'Muți în această serie?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count de videoclipuri sunt episoade în altă serie. Vor fi scoase de acolo.',
      few:
          '$count videoclipuri sunt episoade în altă serie. Vor fi scoase de acolo.',
      one: '$count videoclip este episod în altă serie. Va fi scos de acolo.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Mută';

  @override
  String get videoSeriesNewSeries => 'Serie nouă';

  @override
  String get videoSeriesNameLabel => 'Numele seriei';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Etichete pentru episoade';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Episoadele noi pornesc cu aceste etichete. Le poți schimba în continuare la fiecare postare.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de participări',
      few: '$count participări',
      one: '$count participare',
      zero: 'Începe tu',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count de participări';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Vezi cine participă';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Rândul tău: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de răspunsuri',
      few: '$count răspunsuri',
      one: '$count răspuns',
      zero: 'Încă niciun răspuns',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count de răspunsuri';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vezi $count de răspunsuri video',
      few: 'Vezi $count răspunsuri video',
      one: 'Vezi $count răspuns video',
      zero: 'Răspunsuri video, încă niciunul',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Vezi $count de răspunsuri video';
  }

  @override
  String get videoStickerQuestionSignIn => 'Conectează-te ca să răspunzi.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Răspunsul la întrebări nu e disponibil pentru contul tău.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Răspunde';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Răspunsul tău';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Doar $name vede răspunsul tău. L-ar putea arăta într-un videoclip, fără numele tău.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Trimite';

  @override
  String get videoStickerQuestionAnswerSent => 'Răspuns trimis.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Răspunsul e prea lung ca să fie trimis.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Răspunsul tău nu a ajuns. Încearcă din nou.';

  @override
  String get videoStickerAddYoursSignIn => 'Conectează-te ca să participi.';

  @override
  String get videoStickerRepliesManageTitle => 'Răspunsuri video';

  @override
  String get videoStickerRepliesEmpty => 'Încă nu există răspunsuri video.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Nu am putut încărca răspunsurile.';

  @override
  String get videoStickerRepliesRetry => 'Încearcă din nou';

  @override
  String get videoStickerRepliesPin => 'Fixează';

  @override
  String get videoStickerRepliesUnpin => 'Anulează fixarea';

  @override
  String get videoStickerRepliesHide => 'Ascunde';

  @override
  String get videoStickerRepliesShow => 'Arată';

  @override
  String get videoStickerRepliesPinned => 'Fixat';

  @override
  String get videoStickerRepliesHidden => 'Ascuns';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Nu am putut salva. Încearcă din nou.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Vezi răspunsul de la $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Acest link se deschide în afara Divine. Verifică adresa înainte să continui.';

  @override
  String get metadataOriginalSound => 'Sunet original';

  @override
  String get metadataVerificationLabel => 'Verificare';

  @override
  String get metadataDeviceAttestation => 'Atestare de dispozitiv';

  @override
  String get metadataPgpSignature => 'Semnătură PGP';

  @override
  String get metadataC2paCredentials => 'Credentiale de conținut C2PA';

  @override
  String get metadataProofManifest => 'Manifest de dovezi';

  @override
  String get metadataVerificationInfoTooltip =>
      'Ce înseamnă aceste verificări?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Ce înseamnă aceste verificări';

  @override
  String get metadataVerificationInfoIntro =>
      'O bifă indică faptul că acea parte a dovezii a trecut verificarea.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'O atestare validă a dispozitivului poate demonstra că adevărata aplicație Divine a procesat acest fișier. Asta nu arată cum au fost filmate imaginile.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'O semnătură PGP validă ajută la stabilirea faptului că videoclipul finalizat nu s-a schimbat de când a fost semnat.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'O înregistrare a provenienței, conform standardului din industrie, care călătorește în interiorul fișierului — așa că o pot verifica și alte aplicații decât Divine.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Înregistrarea ProofMode publicată odată cu videoclipul: amprenta fișierului și dovezile care o însoțesc.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Dacă lipsește o bifă, nu am putut confirma acea parte. Asta nu înseamnă că videoclipul e fals.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Află mai multe pe $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: verificare reușită';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: verificare neconfirmată';
  }

  @override
  String get metadataCreatorLabel => 'Creator';

  @override
  String get metadataCollaboratorsLabel => 'Colaboratori';

  @override
  String get metadataInspiredByLabel => 'Inspirat de';

  @override
  String get metadataRepostedByLabel => 'Redistribuit de';

  @override
  String get metadataInListsLabel => 'În liste';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'încă $count',
      few: 'încă $count',
      one: 'încă $count',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Vezi toate';

  @override
  String get videoListsTitle => 'Liste cu acest videoclip';

  @override
  String get videoListsEmpty => 'Nu s-au găsit liste publice';

  @override
  String get videoListsIncomplete =>
      'Se afișează listele actualizate cel mai recent.';

  @override
  String metadataMoreReposters(int count) {
    return 'încă $count';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Bucle';
  }

  @override
  String get metadataLikesLabel => 'Aprecieri';

  @override
  String get metadataCommentsLabel => 'Comentarii';

  @override
  String get metadataRepostsLabel => 'Redistribuiri';

  @override
  String get metadataVineStatsLabel => 'Pe Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops bucle · $likes aprecieri · $comments comentarii · $reposts redistribuiri';
  }

  @override
  String get metadataDivineStatsLabel => 'Pe Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views vizualizări · $likes aprecieri · $comments comentarii · $reposts redistribuiri';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes aprecieri · $comments comentarii · $reposts redistribuiri';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Publicat pe $date';
  }

  @override
  String get devOptionsTitle => 'Opțiuni dezvoltator';

  @override
  String get devOptionsDisableDeveloperMode => 'Dezactivează modul dezvoltator';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Ascunde opțiunile de dezvoltator din setări';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Modul dezvoltator a fost dezactivat';

  @override
  String get devOptionsShorebirdTitle => 'Patch-uri Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Patch activ';

  @override
  String get devOptionsShorebirdNoPatch => 'Niciun patch instalat';

  @override
  String get devOptionsShorebirdUnavailable =>
      'Indisponibil în această versiune';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Patch-urile funcționează doar într-o versiune creată cu shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Se citește starea patch-ului…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Canalul de testare nu a fost verificat încă.';

  @override
  String get devOptionsShorebirdCheck => 'Verifică canalul de testare';

  @override
  String get devOptionsShorebirdApply => 'Aplică patch-ul de testare';

  @override
  String get devOptionsShorebirdUseStable => 'Revino la actualizările stabile';

  @override
  String get devOptionsShorebirdChecking => 'Se verifică canalul de testare…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Un patch de testare este gata de aplicat.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Niciun patch de testare pentru această versiune.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Descărcat. Repornește aplicația pentru a-l încărca.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'O revenire este pregătită. Repornește pentru a reveni la versiunea de bază.';

  @override
  String get devOptionsShorebirdApplying => 'Se descarcă și se instalează…';

  @override
  String get devOptionsShorebirdApplied =>
      'Instalat. Repornește aplicația pentru a-l încărca.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Nu s-a instalat nimic. Verifică canalul de testare și încearcă din nou.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Se selectează canalul stabil…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Canal stabil selectat. Repornește aplicația pentru a verifica dacă există un patch stabil.';

  @override
  String get devOptionsShorebirdFailure =>
      'Nu a funcționat. Verifică jurnalele pentru detalii.';

  @override
  String get devOptionsPageLoadTimes => 'Timpi de încărcare a paginilor';

  @override
  String get devOptionsNoPageLoads =>
      'Nicio încărcare de pagină înregistrată încă.\nNavighează prin aplicație ca să vezi datele de timing.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Vizibil: ${visibleMs}ms  |  Date: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Cele mai lente ecrane';

  @override
  String get devOptionsVideoPlaybackFormat => 'Format de redare video';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Schimbi mediul?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Schimbi la $envName?\n\nAsta va șterge datele video din cache și se va reconecta la noul relay.';
  }

  @override
  String get devOptionsCancel => 'Anulează';

  @override
  String get devOptionsSwitch => 'Schimbă';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Schimbat la $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Schimbat la $formatName — cache șters';
  }

  @override
  String get featureFlagTitle => 'Indicatoare de funcții';

  @override
  String get featureFlagResetAllTooltip =>
      'Resetează toate indicatoarele la valorile implicite';

  @override
  String get featureFlagError => 'Eroare';

  @override
  String get relaySettingsTitle => 'Relay-uri';

  @override
  String get relaySettingsInfoTitle =>
      'Divine e un sistem deschis - tu âți controlezi conexiunile';

  @override
  String get relaySettingsInfoDescription =>
      'Aceste relay-uri distribuie conținutul tău prin rețeaua descentralizată Nostr. Poți adăuga sau elimina relay-uri după cum vrei.';

  @override
  String get relaySettingsLearnMoreNostr => 'Află mai multe despre Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Găsește relay-uri publice la nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Aplicația nu e funcțională';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine are nevoie de cel puțin un relay ca să încarce videoclipuri, să publice conținut și să sincronizeze date.';

  @override
  String get relaySettingsRestoreDefaultRelay =>
      'Restabilește relay-ul implicit';

  @override
  String get relaySettingsAddCustomRelay => 'Adaugă relay personalizat';

  @override
  String get relaySettingsAddRelay => 'Adaugă relay';

  @override
  String get relaySettingsRetry => 'Reîncearcă';

  @override
  String get relaySettingsNoStats => 'Încă nicio statistică disponibilă';

  @override
  String get relaySettingsConnection => 'Conexiune';

  @override
  String get relaySettingsConnected => 'Conectat';

  @override
  String get relaySettingsDisconnected => 'Deconectat';

  @override
  String get relaySettingsSessionDuration => 'Durata sesiunii';

  @override
  String get relaySettingsLastConnected => 'Ultima conectare';

  @override
  String get relaySettingsDisconnectedLabel => 'Deconectat';

  @override
  String get relaySettingsReason => 'Motiv';

  @override
  String get relaySettingsActiveSubscriptions => 'Abonări active';

  @override
  String get relaySettingsTotalSubscriptions => 'Total abonări';

  @override
  String get relaySettingsEventsReceived => 'Evenimente primite';

  @override
  String get relaySettingsEventsSent => 'Evenimente trimise';

  @override
  String get relaySettingsRequestsThisSession => 'Cereri în această sesiune';

  @override
  String get relaySettingsFailedRequests => 'Cereri eșuate';

  @override
  String get relaySettingsLoadingRelayInfo =>
      'Se încarcă informațiile despre relay...';

  @override
  String get relaySettingsAboutRelay => 'Despre relay';

  @override
  String get relaySettingsSupportedNips => 'NIP-uri suportate';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Vezi site-ul';

  @override
  String get relaySettingsRemoveRelayTitle => 'Elimini relay-ul?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Sigur vrei să elimini acest relay?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Elimini relay-ul Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Eliminarea relay-ului Divine va înrăutăți experiența în aplicație. Videoclipurile, publicarea și sincronizarea pot deveni mai puțin fiabile. Fă asta doar dacă ești un utilizator Nostr experimentat.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Elimină relay-ul';

  @override
  String get relaySettingsCancel => 'Anulează';

  @override
  String get relaySettingsRemove => 'Elimină';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay eliminat: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'N-am putut elimina relay-ul';

  @override
  String get relaySettingsForcingReconnection =>
      'Se forțează reconectarea la relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de relay-uri',
      few: '$count relay-uri',
      one: '1 relay',
    );
    return 'Conectat la $_temp0!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'N-am putut conecta la relay-uri. Verifică-ți conexiunea la rețea.';

  @override
  String get relaySettingsStillConnecting =>
      'Încă ne conectăm la relay-uri. Mai așteaptă puțin.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Salvat pe acest dispozitiv. Îl vom sincroniza cu contul tău când publicarea funcționează din nou.';

  @override
  String get relaySettingsAddRelayTitle => 'Adaugă relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Introdu URL-ul WebSocket al relay-ului pe care vrei să-l adaugi:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Răsfoiește relay-urile publice la nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Adaugă';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay adăugat: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'N-am putut adăuga relay-ul. Verifică URL-ul și încearcă din nou.';

  @override
  String get relaySettingsInvalidUrl =>
      'URL-ul relay-ului trebuie să înceapă cu wss:// sau ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'URL-ul relay-ului trebuie să folosească wss:// (ws:// e permis doar pentru localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay-ul implicit a fost restabilit: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'N-am putut restabili relay-ul implicit. Verifică-ți conexiunea la rețea.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'N-am putut deschide browserul';

  @override
  String get relaySettingsFailedToOpenLink => 'N-am putut deschide linkul';

  @override
  String get relaySettingsExternalRelay => 'Relay extern';

  @override
  String get relaySettingsNotConnected => 'Neconectat';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Deconectat acum $duration';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de abonări',
      few: '$count abonări',
      one: '1 abonare',
    );
    return '$_temp0';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count evenimente';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'acum $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine folosește protocolul Nostr pentru publicare descentralizată. Conținutul tău trăiește pe relay-urile pe care le alegi, iar cheile tale sunt identitatea ta.';

  @override
  String get nostrSettingsSectionNetwork => 'Rețea';

  @override
  String get nostrSettingsSectionAccount => 'Cont';

  @override
  String get nostrSettingsSectionDangerZone => 'Zonă periculoasă';

  @override
  String get nostrSettingsRelays => 'Relay-uri';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Gestionează conexiunile cu relay-urile Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnostic relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Depanează conectivitatea relay-ului și problemele de rețea';

  @override
  String get nostrSettingsMediaServers => 'Servere media';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configurează serverele de încărcare Blossom';

  @override
  String get settingsDeveloperOptions => 'Opțiuni dezvoltator';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Comutator de mediu și setări de depanare';

  @override
  String get nostrSettingsKeyManagement => 'Gestionare chei';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Exportă, fă backup și restaurează cheile tale Nostr';

  @override
  String get nostrSettingsClientAttribution => 'Atribuirea clientului';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Include o etichetă de client Divine în evenimentele pe care le publici, ca alte aplicații Nostr să le poată atribui corect. Fără ea, raportările pe care le trimiți cântăresc mai puțin când moderatorii noștri le analizează. Listele pe care le salvezi fără ea nu apar în Explorează.';

  @override
  String get nostrSettingsMoveAccount => 'Mută-ți contul';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Descarcă-ți arhiva și mută postările și videoclipurile pe alt relay sau server media.';

  @override
  String get nostrSettingsRemoveKeys => 'Elimină cheile de pe dispozitiv';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Șterge cheia ta privată doar de pe acest dispozitiv. Conținutul tău rămâne pe relay-uri, dar vei avea nevoie de backup-ul nsec ca să-ți accesezi din nou contul.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'N-am putut elimina acest cont de pe acest dispozitiv. Încearcă din nou.';

  @override
  String get nostrSettingsDeleteAccount => 'Șterge contul și datele';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Trimite cereri de ștergere pentru conținutul tău și te deconectează pe acest dispozitiv. Relay-urile, clienții, indexurile de căutare și alte dispozitive conectate pot păstra copii.';

  @override
  String get relayDiagnosticTitle => 'Diagnostice relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Reîncarcă diagnosticele';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Ultima reîncarcare: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Stare relay';

  @override
  String get relayDiagnosticInitialized => 'Inițializat';

  @override
  String get relayDiagnosticReady => 'Gata';

  @override
  String get relayDiagnosticNotInitialized => 'Neinițializat';

  @override
  String get relayDiagnosticDatabaseEvents => 'Evenimente din baza de date';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Abonări active';

  @override
  String get relayDiagnosticExternalRelays => 'Relay-uri externe';

  @override
  String get relayDiagnosticConfigured => 'Configurat';

  @override
  String relayDiagnosticRelayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de relay-uri',
      few: '$count relay-uri',
      one: '1 relay',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Conectat';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Evenimente video';

  @override
  String get relayDiagnosticHomeFeed => 'Feed principal';

  @override
  String relayDiagnosticVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de videoclipuri',
      few: '$count videoclipuri',
      one: '1 videoclip',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticDiscovery => 'Descoperire';

  @override
  String get relayDiagnosticLoading => 'Se încarcă';

  @override
  String get relayDiagnosticYes => 'Da';

  @override
  String get relayDiagnosticNo => 'Nu';

  @override
  String get relayDiagnosticTestDirectQuery => 'Testează interogarea directă';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Conectivitate rețea';

  @override
  String get relayDiagnosticRunNetworkTest => 'Rulează testul de rețea';

  @override
  String get relayDiagnosticBlossomServer => 'Server Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Testează toate endpoint-urile';

  @override
  String get relayDiagnosticStatus => 'Stare';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Eroare';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'URL de bază';

  @override
  String get relayDiagnosticSummary => 'Sumar';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (medie ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Retestează tot';

  @override
  String get relayDiagnosticRetrying => 'Se reîncearcă...';

  @override
  String get relayDiagnosticRetryConnection => 'Reîncearcă conexiunea';

  @override
  String get relayDiagnosticTroubleshooting => 'Depanare';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Stare verde = Conectat și funcțional\n• Stare roșie = Conexiunea a eșuat\n• Dacă testul de rețea eșuează, verifică conexiunea la internet\n• Dacă relay-urile sunt configurate dar neconectate, apasă \"Reîncearcă conexiunea\"\n• Fă o captură de ecran pentru depanare';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Toate endpoint-urile REST sunt sănătoase!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Unele endpoint-uri REST au eșuat - vezi detaliile mai sus';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de evenimente video',
      few: '$count evenimente video',
      one: '1 eveniment video',
    );
    return 'Am găsit $_temp0 în baza de date';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Interogarea a eșuat. Încearcă din nou.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de relay-uri',
      few: '$count relay-uri',
      one: '1 relay',
    );
    return 'Conectat la $_temp0!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'N-am putut conecta la niciun relay';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Reîncercarea conexiunii a eșuat. Încearcă din nou.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Conectat și autentificat';

  @override
  String get relayDiagnosticConnectedOnly => 'Conectat';

  @override
  String get relayDiagnosticNotConnected => 'Neconectat';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Niciun relay configurat';

  @override
  String get relayDiagnosticFailed => 'Eșuat';

  @override
  String get notificationSettingsTitle => 'Notificări';

  @override
  String get notificationSettingsResetTooltip =>
      'Resetează la valorile implicite';

  @override
  String get notificationSettingsDelivery => 'Livrare';

  @override
  String get notificationSettingsDeliveryInstant => 'Imediat';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Fiecare notificare, chiar în momentul în care se întâmplă';

  @override
  String get notificationSettingsDeliverySummarized => 'Rezumat';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Mai puține alerte: grupăm aprecierile și redistribuirile și tăcem noaptea';

  @override
  String get notificationSettingsTypes => 'Tipuri de notificări';

  @override
  String get notificationSettingsLikes => 'Aprecieri';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Când cineva âți apreciază videoclipurile';

  @override
  String get notificationSettingsComments => 'Comentarii';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Când cineva comentează la videoclipurile tale';

  @override
  String get notificationSettingsFollows => 'Urmăriri';

  @override
  String get notificationSettingsFollowsSubtitle => 'Când cineva te urmărește';

  @override
  String get notificationSettingsMentions => 'Menționări';

  @override
  String get notificationSettingsMentionsSubtitle => 'Când ești menționat';

  @override
  String get notificationSettingsReposts => 'Redistribuiri';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Când cineva âți redistribuie videoclipurile';

  @override
  String get notificationSettingsNewPosts => 'Videoclipuri noi';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Când cineva pe care îl urmărești postează';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Arată activitatea noii postări pe ecranul de blocare';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Vizualizări, aprecieri și comentarii din prima oră a postării tale';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Activitățile live sunt dezactivate pentru Divine în Setările iPhone';

  @override
  String get notificationSettingsActions => 'Acțiuni';

  @override
  String get notificationSettingsMarkAllAsRead => 'Marchează toate ca citite';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Marchează toate notificările ca citite';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Toate notificările au fost marcate ca citite';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Marcarea tuturor ca citite a eșuat';

  @override
  String get notificationSettingsResetToDefaults =>
      'Setările au fost resetate la valorile implicite';

  @override
  String get notificationSettingsAbout => 'Despre notificări';

  @override
  String get notificationSettingsAboutDescription =>
      'Notificările sunt alimentate de protocolul Nostr. Actualizările în timp real depind de conexiunea ta la relay-urile Nostr. Unele notificări pot avea întârzieri.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Arată doar videoclipurile găzduite de Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Ascunde videoclipurile servite de alte găzduiri media';

  @override
  String get safetySettingsModeration => 'Moderare';

  @override
  String get safetySettingsBlockedUsers => 'Utilizatori blocați';

  @override
  String get safetySettingsAgeVerification => 'Verificare vârstă';

  @override
  String get safetySettingsAgeConfirmation =>
      'Confirm că am 18 ani sau mai mult';

  @override
  String get safetySettingsAgeRequired =>
      'Necesar pentru a vedea conținut pentru adulți';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Deblochează filtrele pentru alcool, tutun, droguri, limbaj vulgar și jocuri de noroc. Setările de conținut NSFW sunt gestionate pe divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Blocat pentru contul tău';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Contul tău nu a fost confirmat încă, așa că această setare este în așteptare.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Încearcă din nou';

  @override
  String get safetySettingsAgeCheckInProgress => 'Se verifică...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Nu putem verifica contul tău acum. Încearcă din nou puțin mai târziu.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Serviciu oficial de moderare (activat implicit)';

  @override
  String get safetySettingsPeopleIFollow => 'Oameni pe care âi urmăresc';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Abonează-te la etichete de la oameni pe care âi urmărești';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler =>
      'Adaugă etichetator personalizat';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Introdu npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Adaugă etichetator personalizat';

  @override
  String get safetySettingsRemoveLabeler => 'Elimină etichetatorul';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Introdu adresa npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Niciun utilizator blocat';

  @override
  String get safetySettingsUnblock => 'Deblochează';

  @override
  String get safetySettingsUserUnblocked => 'Utilizator deblocat';

  @override
  String get safetySettingsCancel => 'Anulează';

  @override
  String get safetySettingsAdd => 'Adaugă';

  @override
  String get analyticsTitle => 'Statistici creator';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostice';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Comută diagnosticele';

  @override
  String get analyticsRetry => 'Reîncearcă';

  @override
  String get analyticsUnableToLoad => 'Nu am putut încărca statisticile.';

  @override
  String get analyticsServerUnavailable =>
      'Statisticile creatorului au probleme cu serverul. Încearcă din nou peste un moment.';

  @override
  String get analyticsConnectionIssue =>
      'Statisticile creatorului nu s-au putut conecta. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get analyticsSignInRequired =>
      'Autentifică-te ca să vezi statisticile pentru creatori.';

  @override
  String get analyticsViewDataUnavailable =>
      'Vizualizările nu sunt disponibile momentan de la relay pentru aceste postări. Metricile de aprecieri/comentarii/redistribuiri sunt totuși corecte.';

  @override
  String get analyticsViewDataTitle => 'Date vizualizări';

  @override
  String get analyticsOlderVideosMissing =>
      'Aici sunt incluse doar cele mai noi videoclipuri ale tale. Cele mai vechi nu s-au încărcat.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Actualizat $time • Scorurile folosesc aprecieri, comentarii, redistribuiri și vizualizări/bucle de la Funnelcake când sunt disponibile.';
  }

  @override
  String get analyticsVideos => 'Videoclipuri';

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
  String get analyticsViews => 'Vizualizări';

  @override
  String get analyticsUniqueViewers => 'Spectatori unici';

  @override
  String get analyticsInteractions => 'Interacțiuni';

  @override
  String get analyticsEngagement => 'Implicare';

  @override
  String get analyticsFollowers => 'Urmăritori';

  @override
  String get analyticsAvgPerPost => 'Medie/Postare';

  @override
  String get analyticsInteractionMix => 'Mixul interacțiunilor';

  @override
  String get analyticsLikes => 'Aprecieri';

  @override
  String get analyticsComments => 'Comentarii';

  @override
  String get analyticsReposts => 'Redistribuiri';

  @override
  String get analyticsPerformanceHighlights => 'Repere de performanță';

  @override
  String get analyticsMostViewed => 'Cele mai vizualizate';

  @override
  String get analyticsMostDiscussed => 'Cele mai discutate';

  @override
  String get analyticsMostReposted => 'Cele mai redistribuite';

  @override
  String get analyticsNoVideosYet => 'Încă niciun videoclip';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Date de vizualizare indisponibile';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count vizualizări';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count comentarii';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count redistribuiri';
  }

  @override
  String get analyticsTopContent => 'Conținut de top';

  @override
  String get analyticsPublishPrompt =>
      'Publică câteva videoclipuri ca să vezi clasamentele.';

  @override
  String get analyticsYourSounds => 'Sunetele tale';

  @override
  String get analyticsYourSoundsExplainer =>
      'Videoclipuri care folosesc fiecare dintre sunetele tale, de la început. Cele mai folosite sunt primele.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Încă niciun sunet. Încarcă unul sau fă-ți audio-ul disponibil pentru reutilizare și vezi cât de departe ajunge.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Procentul din dreapta = Rata de implicare (interacțiuni împărțite la vizualizări).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Rata de implicare are nevoie de date de vizualizare; valorile apar ca N/A până când sunt disponibile vizualizările.';

  @override
  String get analyticsEngagementLabel => 'Implicare';

  @override
  String get analyticsViewsUnavailable => 'vizualizări indisponibile';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interacțiuni';
  }

  @override
  String get analyticsPostAnalytics => 'Statistici postare';

  @override
  String get analyticsOpenPost => 'Deschide postarea';

  @override
  String get analyticsStatsOnTheirWay => 'Statisticile sunt pe drum';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Încă nicio vizionare · live de $minutes min',
      few: 'Încă nicio vizionare · live de $minutes min',
      one: 'Încă nicio vizionare · live de $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Nu găsim statistici pentru această postare';

  @override
  String get analyticsViewPost => 'Vezi postarea';

  @override
  String get analyticsStopLiveActivity =>
      'Oprește activitatea de pe ecranul de blocare';

  @override
  String get analyticsRecentDailyInteractions => 'Interacțiuni zilnice recente';

  @override
  String get analyticsNoActivityYet =>
      'Încă nicio activitate în acest interval.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interacțiuni = aprecieri + comentarii + redistribuiri după data postării.';

  @override
  String get analyticsDailyBarExplainer =>
      'Lungimea barei e relativă la cea mai bună zi a ta din această fereastră.';

  @override
  String get analyticsAudienceSnapshot => 'Instantaneu audiență';

  @override
  String analyticsFollowersCount(String count) {
    return 'Urmăritori: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Urmăriți: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Detaliile despre sursa/geografia/timpul audienței se vor popula pe măsură ce Funnelcake adaugă endpoint-uri de statistici de audiență.';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'Despre numărul tău de urmăritori';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'Despre numărul tău de urmăritori';

  @override
  String get analyticsFollowerCountsBody =>
      'Numărul tău de urmăritori arată persoanele care te urmăresc pe Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Află mai multe';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Află mai multe pe $url';
  }

  @override
  String get analyticsRetention => 'Retenție';

  @override
  String get analyticsRetentionWithViews =>
      'Curba de retenție și defalcarea timpului de vizionare vor apărea odată ce retenția per secundă/bucketă ajunge de la Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Datele de retenție sunt indisponibile până când statisticile de vizualizări+timp de vizionare sunt returnate de Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostice';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Total videoclipuri: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Cu vizualizări: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Fără vizualizări: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hidratate (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hidratate (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Surse: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Surse care au eșuat: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Folosește date de test';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'Creează un cont Divine nou';

  @override
  String get authCreateNewAccountShort => 'Creează cont nou';

  @override
  String get authSignInDifferentAccount => 'Autentifică-te cu un alt cont';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Această cheie este deja asociată unui cont Divine. Conectează-te cu adresa ta de e-mail pentru a-l recupera.';

  @override
  String get authUseAnotherAccount => 'Folosește alt cont';

  @override
  String authContinueAs(String displayName) {
    return 'Continuă ca $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Ciornele și clipurile tale sunt salvate pentru acest cont';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Autentificarea aici le va ascunde';

  @override
  String get authWatchClassicsAsGuest =>
      'Urmărește clipuri clasice ca vizitator';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Termenii serviciului';

  @override
  String get authPrivacyPolicy => 'Politica de confidențialitate';

  @override
  String get authTermsAnd => ', și ';

  @override
  String get authSafetyStandards => 'Standardele de siguranță';

  @override
  String get authAmberNotInstalled => 'Aplicația Amber nu e instalată';

  @override
  String get authAmberConnectionFailed => 'N-am putut conecta cu Amber';

  @override
  String get authPasswordResetSent =>
      'Dacă există un cont cu acel email, am trimis un link de resetare a parolei.';

  @override
  String get authSignInTitle => 'Autentificare';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Parolă';

  @override
  String get authConfirmPasswordLabel => 'Confirmă parola';

  @override
  String get authEmailRequired => 'Emailul este obligatoriu';

  @override
  String get authEmailInvalid => 'Introdu o adresă de email validă';

  @override
  String get authPasswordRequired => 'Parola este obligatorie';

  @override
  String get authConfirmPasswordRequired => 'Confirmă parola';

  @override
  String get authPasswordsDoNotMatch => 'Parolele nu se potrivesc';

  @override
  String get authForgotPassword => 'Ai uitat parola?';

  @override
  String get authImportNostrKey => 'Importă cheia Nostr';

  @override
  String get authConnectSignerApp => 'Conectează o aplicație de semnare';

  @override
  String get authSignInWithAmber => 'Autentifică-te cu Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Conectare cu extensia browserului';

  @override
  String get authNip07ConnectionFailed =>
      'Nu s-a putut conecta la extensia browserului.';

  @override
  String get authNip07ExtensionNotFound =>
      'Nu a fost găsită nicio extensie de browser. Instalează Alby, nos2x sau altă extensie compatibilă cu NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Opțiuni de autentificare';

  @override
  String get authInfoEmailPasswordTitle => 'Email și parolă';

  @override
  String get authInfoEmailPasswordDescription =>
      'Autentifică-te cu contul tău Divine. Dacă te-ai înregistrat cu email și parolă, folosește-le aici.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Ai deja o identitate Nostr? Importă cheia ta privată nsec dintr-un alt client.';

  @override
  String get authInfoSignerAppTitle => 'Aplicație de semnare';

  @override
  String get authInfoSignerAppDescription =>
      'Conectează-te cu un semnatar la distanță compatibil NIP-46 cum ar fi nsecBunker pentru securitate sporită a cheilor.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Folosește aplicația de semnare Amber pe Android ca să gestionezi cheile tale Nostr în siguranță.';

  @override
  String get authInfoBrowserExtensionTitle => 'Extensie de Browser';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Conectează-te cu o extensie de browser NIP-07 precum Alby sau nos2x. Cheile tale rămân în extensie — Divine nu le vede niciodată.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'E-mail sau parolă greșite. Mai încearcă o dată.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifică-ți e-mailul înainte de a te conecta — caută linkul în inbox.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Nu pare o adresă de e-mail validă.';

  @override
  String get authSignInErrorNetwork =>
      'Serverul nu poate fi contactat. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get authSignInErrorGeneric => 'Ceva n-a mers bine. Încearcă din nou.';

  @override
  String get authContinueWithApple => 'Continuă cu Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Continuă cu Google sau Apple';

  @override
  String get authContinueWithGoogle => 'Continuă cu Google';

  @override
  String get authContinueWithNostr => 'Continuă cu Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Această opțiune de conectare nu e disponibilă pe acest dispozitiv.';

  @override
  String get authSocialMailboxCodeTitle => 'Verifică-ți e-mailul';

  @override
  String get authSocialMailboxCodeBody =>
      'Tocmai ți-am trimis un cod pe e-mail ca să confirmăm că adresa e a ta. Introdu-l ca să termini conectarea. E valabil 5 minute.';

  @override
  String get authSocialMailboxCodeLabel => 'Cod';

  @override
  String get authSocialMailboxCodeSubmit => 'Continuă';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Codul nu a funcționat sau a expirat. Verifică-l sau întoarce-te și începe din nou.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Există deja un cont Divine cu acest e-mail. Conectează-te cu e-mailul și parola.';

  @override
  String get authSocialSignInEmailMissing =>
      'Avem nevoie de e-mailul tău ca să-ți creăm contul. Partajează-l la conectare sau folosește e-mail și parolă.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Acest e-mail nu e încă verificat. Verifică-l mai întâi la Google sau Apple, apoi încearcă din nou.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Nu știi sigur cum te-ai conectat data trecută? ';

  @override
  String get authSignInOptionsHintCta => 'Vezi toate opțiunile de conectare';

  @override
  String get authCreateAccountTitle => 'Creează cont';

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
  String get authContinueWithEmail => 'Continuă cu e-mail';

  @override
  String get authSkipConfirmTitle => 'Cont fără copie de rezervă';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Dacă pierzi acest dispozitiv sau ștergi datele aplicației ori ale browserului, poți pierde definitiv accesul la cont.';

  @override
  String get authRecoveryReminder =>
      'Cât timp mai ai acces la acest dispozitiv, poți adăuga o adresă de e-mail și o parolă în setări.';

  @override
  String get authAddEmailPassword => 'Adaugă email și parolă';

  @override
  String get authUseThisDeviceOnly => 'Folosește doar acest dispozitiv';

  @override
  String get authCompleteRegistration => 'Finalizează-ți înregistrarea';

  @override
  String get authVerifying => 'Se verifică...';

  @override
  String get authVerificationLinkSent => 'Am trimis un link de verificare la:';

  @override
  String get authClickVerificationLink =>
      'Apasă linkul din email ca\nsă finalizezi înregistrarea.';

  @override
  String get authPleaseWaitVerifying =>
      'Te rugăm să aștepți cât âți verificăm emailul...';

  @override
  String get authWaitingForVerification => 'Se așteaptă verificarea';

  @override
  String get authOpenEmailApp => 'Deschide aplicația de email';

  @override
  String get authVerificationPinPrompt =>
      'Sau introdu codul de 6 cifre din email';

  @override
  String get authVerificationPinFieldLabel => 'Cod de 6 cifre';

  @override
  String get authVerificationPinSubmit => 'Verifică codul';

  @override
  String get authVerificationResendPrompt => 'Nu l-ai primit?';

  @override
  String get authVerificationResend => 'Retrimite';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Retrimite în $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Nu am putut retrimite emailul. Încearcă din nou.';

  @override
  String get authVerificationResendExpired =>
      'Înregistrarea a expirat. Începe din nou ca să primești un cod proaspăt.';

  @override
  String get authVerificationResendUnavailable =>
      'Retrimiterea nu e disponibilă acum. Folosește codul din 6 cifre din e-mailul pe care ți l-am trimis deja.';

  @override
  String get authVerificationPollingStopped =>
      'Am oprit verificarea automată. Introdu codul din 6 cifre din e-mail ca să finalizezi autentificarea.';

  @override
  String get authWelcomeToDivine => 'Bun venit pe Divine!';

  @override
  String get authEmailVerified => 'Emailul tău a fost verificat.';

  @override
  String get authSigningYouIn => 'Te autentificăm';

  @override
  String get authErrorTitle => 'Ups.';

  @override
  String get authVerificationFailed =>
      'N-am reușit să-ți verificăm emailul.\nÎncearcă din nou.';

  @override
  String get authStartOver => 'Începe din nou';

  @override
  String get authEmailVerifiedLogin =>
      'Email verificat! Autentifică-te ca să continui.';

  @override
  String get authVerificationLinkExpired =>
      'Acest link de verificare nu mai e valid.';

  @override
  String get authVerificationConnectionError =>
      'Nu am putut verifica emailul. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get authTryAgain => 'Încearcă din nou';

  @override
  String get authContactSupport => 'Contactează asistența';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'N-am putut deschide $email';
  }

  @override
  String get authGeneratingConnection => 'Se generează conexiunea...';

  @override
  String get authConnectedAuthenticating => 'Conectat! Se autentifică...';

  @override
  String get authConnectionTimedOut => 'Conexiunea a expirat';

  @override
  String get authApproveConnection =>
      'Asigură-te că ai aprobat conexiunea în aplicația ta de semnare.';

  @override
  String get authConnectionCancelled => 'Conexiune anulată';

  @override
  String get authConnectionCancelledMessage => 'Conexiunea a fost anulată.';

  @override
  String get authConnectionFailed => 'Conexiunea a eșuat';

  @override
  String get authUnknownError => 'A apărut o eroare necunoscută.';

  @override
  String get authNostrConnectStartFailed =>
      'N-am putut contacta aplicația de semnare. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get authNostrConnectInvalidSession =>
      'Acest link de conexiune nu mai e valid. Începe unul nou.';

  @override
  String get authNostrConnectSetupFailed =>
      'Aproape gata — n-am putut finaliza autentificarea. Încearcă din nou.';

  @override
  String get authUrlCopied => 'URL copiat în clipboard';

  @override
  String get authConnectToDivine => 'Conectează-te la Divine';

  @override
  String get authPasteBunkerUrl => 'Lipește URL-ul bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker invalid. Ar trebui să înceapă cu bunker://';

  @override
  String get authScanSignerApp =>
      'Scanează cu aplicația ta\nde semnare ca să te conectezi.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Se așteaptă conexiunea... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Copiază URL-ul';

  @override
  String get authShare => 'Partajează';

  @override
  String get authAddBunker => 'Adaugă bunker';

  @override
  String get authCompatibleSignerApps => 'Aplicații de semnare compatibile';

  @override
  String get authFailedToConnect => 'N-am putut conecta';

  @override
  String get authResetPasswordTitle => 'Resetează parola';

  @override
  String get authResetPasswordSubtitle =>
      'Introdu parola nouă. Trebuie să aibă cel puțin 8 caractere.';

  @override
  String get authNewPasswordLabel => 'Parolă nouă';

  @override
  String get authConfirmNewPasswordLabel => 'Confirmă noua parolă';

  @override
  String get authPasswordTooShort =>
      'Parola trebuie să aibă cel puțin 8 caractere';

  @override
  String get authPasswordTooWeak =>
      'Parola asta e prea ușor de ghicit. Folosește cel puțin 8 caractere și evită parolele des folosite.';

  @override
  String get authPasswordResetSuccess =>
      'Parola a fost resetată cu succes. Autentifică-te.';

  @override
  String get authPasswordResetFailed => 'Resetarea parolei a eșuat';

  @override
  String get authUnexpectedError =>
      'A apărut o eroare neașteptată. Încearcă din nou.';

  @override
  String get authUpdatePassword => 'Actualizează parola';

  @override
  String get authSecureAccountTitle => 'Securizează contul';

  @override
  String get authUnableToAccessKeys =>
      'Nu am putut accesa cheile tale. Încearcă din nou.';

  @override
  String get authRegistrationFailed => 'Înscrierea a eșuat';

  @override
  String get authRegistrationComplete =>
      'Înscriere finalizată. Verifică-ți emailul.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'N-am putut trimite emailul de resetare.';

  @override
  String get authSending => 'Se trimite...';

  @override
  String get authSignInButton => 'Autentificare';

  @override
  String get authVerificationErrorTimeout =>
      'Verificarea a expirat. Încearcă să te înregistrezi din nou.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verificare eșuată — cod de autorizare lipsă.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verificare eșuată. Încearcă din nou.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Eroare de rețea la autentificare. Încearcă din nou.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verificare eșuată. Încearcă să te înregistrezi din nou.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Autentificarea a eșuat. Încearcă să te conectezi manual.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Acest e-mail este deja înregistrat. Conectează-te în schimb.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Codul nu se potrivește. Verifică-l din nou și încearcă iar.';

  @override
  String get authVerificationErrorPinExpired =>
      'Codul a expirat. Apasă Retrimite pentru a primi unul nou.';

  @override
  String get authVerificationErrorPinLocked =>
      'Prea multe încercări. Apasă Retrimite pentru a primi un cod nou.';

  @override
  String get authVerificationErrorPinFailed =>
      'Nu am putut verifica codul. Încearcă din nou.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Introducerea codului nu e disponibilă acum. Apasă linkul din email sau retrimite pentru a primi unul nou.';

  @override
  String get shareSheetSave => 'Salvează';

  @override
  String get shareSheetRemoveFromSaved => 'Elimină din salvate';

  @override
  String get shareSheetSaveToGallery => 'Salvează în galerie';

  @override
  String get shareSheetSaveWithWatermark => 'Salvează cu filigran';

  @override
  String get dmVideoUnavailable => 'Nu am putut deschide acest videoclip';

  @override
  String get dmVideoSent => 'Videoclip trimis';

  @override
  String get dmVideoSendFailed => 'Nu am putut trimite videoclipul';

  @override
  String get dmVideoSendConnectionLost =>
      'Conexiunea s-a întrerupt în timpul trimiterii. Încearcă din nou.';

  @override
  String get dmDraftSendConnectionLost =>
      'Conexiunea s-a întrerupt în timpul trimiterii ciornei. Încearcă din nou.';

  @override
  String get dmVideoSendServerError =>
      'Serverul nostru a avut o problemă. Încearcă din nou puțin mai târziu.';

  @override
  String get dmDraftSendServerError =>
      'Serverul nostru a avut o problemă la trimiterea ciornei. Încearcă din nou puțin mai târziu.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Acest videoclip e prea mare pentru a fi trimis. Alege unul sub $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip din biblioteca ta';

  @override
  String get dmAttachVideoFromGallery => 'Videoclip din galeria ta';

  @override
  String get dmAttachDraftFromLibrary => 'Ciornă din biblioteca ta';

  @override
  String get dmDraftPickerTitle => 'Adaugă o ciornă';

  @override
  String get dmComposerShowEmoji => 'Arată emoji';

  @override
  String get dmComposerShowKeyboard => 'Arată tastatura';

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
  String get dmAttachRecordVideo => 'Înregistrează un videoclip';

  @override
  String get dmComposerAttachmentVideo => 'Videoclip';

  @override
  String get dmComposerAttachmentDraft => 'Ciornă';

  @override
  String get dmAttachSticker => 'Adaugă un sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Persoana poate folosi ce trimiți';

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
      'Verificăm dacă acest clip a fost filmat cu Divine…';

  @override
  String get dmClipNotVerified =>
      'Nu am putut confirma că a fost filmat cu camera Divine, așa că nu a fost adăugat la clipurile tale.';

  @override
  String get dmClipCheckUnavailable =>
      'Nu putem verifica acest clip acum. Încearcă din nou puțin mai târziu.';

  @override
  String get dmPendingVideoWaiting => 'În așteptare…';

  @override
  String get dmPendingVideoPreparing => 'Se pregătește…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Se încarcă $percent';
  }

  @override
  String get dmPendingVideoSending => 'Se trimite…';

  @override
  String get dmPendingVideoRemove => 'Elimină';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Se trimite videoclipul, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics =>
      'Videoclipul nu a putut fi trimis';

  @override
  String get dmClipNotVerifiedWarning =>
      'Nu am putut confirma că acest clip a fost filmat cu camera Divine, așa că persoana nu îl va putea adăuga la clipurile sale.';

  @override
  String get dmClipSendAnyway => 'Trimite oricum';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Un clip nu a putut fi verificat. Deschide chatul ca să-l trimiți oricum.';

  @override
  String get dmPendingClipNotVerifiedSemantics =>
      'Clipul nu a fost trimis încă';

  @override
  String get dmAttachReuseNotice =>
      'Persoana poate adăuga ce trimiți la clipurile sale și le poate publica, menționându-te.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Trimise $sent din $total de clipuri. Restul nu a plecat.',
      few: 'Trimise $sent din $total clipuri. Restul nu a plecat.',
      one: 'Trimis $sent din $total clip. Restul nu a plecat.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Salvează videoclipul';

  @override
  String get shareSheetAddToClips => 'Adaugă la clipuri';

  @override
  String get shareSheetNameClipTitle => 'Denumește acest clip';

  @override
  String get shareSheetNameClipSubtitle =>
      'Alege un nume pe care îl recunoști în biblioteca ta.';

  @override
  String get shareSheetClipTitleLabel => 'Titlul clipului';

  @override
  String get shareSheetSaveClip => 'Salvează clipul';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '„$title” a fost salvat în clipuri';
  }

  @override
  String get shareSheetUntitledClip => 'Clip fără titlu';

  @override
  String get shareSheetAddToClipsFailed => 'Nu s-a putut adăuga la clipuri';

  @override
  String get remixBlockedByCreator => 'Această persoană nu permite remixuri.';

  @override
  String get remixConsentCheckFailed =>
      'Nu am putut verifica dacă acest videoclip poate fi remixat. Încearcă din nou.';

  @override
  String get remixStartFailed =>
      'Nu am putut începe remixul. Încearcă din nou.';

  @override
  String get remixNoCameraProofTitle => 'Lipsește dovada camerei';

  @override
  String get remixNoCameraProofBody =>
      'Nu am găsit o dovadă C2PA că acest videoclip a fost filmat cu camera Divine. Fără această dovadă, nu îl poți remixa și nici adăuga la clipurile tale.';

  @override
  String get libraryClipNoCameraProof =>
      'Nu am găsit o dovadă C2PA că acest clip a fost filmat cu camera Divine. Fără această dovadă, nu îl poți folosi. Rămâne în biblioteca ta.';

  @override
  String get libraryClipsNoCameraProof =>
      'Nu am găsit o dovadă C2PA că unele dintre aceste clipuri au fost filmate cu camera Divine. Le-am scos din selecția ta. Rămân în biblioteca ta.';

  @override
  String get remixSettingSaveFailed =>
      'Nu s-a putut actualiza setarea ta pentru remixuri. Încearcă din nou.';

  @override
  String get remixSettingAllowTitle =>
      'Permite altora să-mi remixeze videoclipurile';

  @override
  String get remixSettingAllowSubtitle =>
      'Alții îți pot folosi videoclipurile drept clipuri în propriile postări.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Folosește un clip de la $name';
  }

  @override
  String get metadataRemixAction => 'Remixează';

  @override
  String get remixWebAppNudge => 'Remixurile se fac în aplicația Divine.';

  @override
  String get remixWebGetTheApp => 'Descarcă aplicația';

  @override
  String get metadataRemixesLabel => 'Remixuri';

  @override
  String get metadataReportRemix => 'Raportează acest remix';

  @override
  String get shareSheetAddToList => 'Adaugă la listă';

  @override
  String get shareSheetCopy => 'Copiază';

  @override
  String get shareSheetShareVia => 'Partajează prin';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON eveniment';

  @override
  String get shareSheetEventId => 'ID eveniment';

  @override
  String get shareSheetMoreActions => 'Mai multe acțiuni';

  @override
  String get shareSheetCrosspost => 'Crosspostează';

  @override
  String get crosspostSheetTitle => 'Crosspostează acest videoclip';

  @override
  String get crosspostSheetSubtitle =>
      'Trimite-l pe platformele tale conectate. Postarea poate dura câteva minute.';

  @override
  String get crosspostStarted => 'Se publică pe celelalte platforme în fundal.';

  @override
  String get crosspostSubmit => 'Crosspostează';

  @override
  String get crosspostStatusQueued => 'În coadă';

  @override
  String get crosspostStatusUploading => 'Se încarcă';

  @override
  String get crosspostStatusProcessing => 'Se procesează';

  @override
  String get crosspostStatusPosted => 'Postat';

  @override
  String get crosspostStatusFailed => 'Eșuat';

  @override
  String get crosspostStatusSkipped => 'Omis';

  @override
  String get crosspostStatusNeedsReauth => 'Necesită reconectare';

  @override
  String get crosspostViewPost => 'Vezi postarea';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Reconectează $platform în setările de crosspost ca să continui să postezi.';
  }

  @override
  String get crosspostReconnect => 'Reconectează';

  @override
  String get crosspostErrorNotOwner =>
      'Doar propriile videoclipuri pot fi crosspostate.';

  @override
  String get crosspostErrorNotEligible =>
      'Acest videoclip nu e eligibil pentru crosspost.';

  @override
  String get crosspostErrorNotConnected => 'Platforma asta nu e conectată.';

  @override
  String get crosspostErrorUnauthorized =>
      'Reconectează-ți contul, apoi încearcă din nou.';

  @override
  String get crosspostErrorNetwork =>
      'Nu am putut contacta serviciul de crosspost. Încearcă din nou într-o clipă.';

  @override
  String get crosspostFailedGeneric => 'Crosspostarea a eșuat.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Încă lucrăm. Poți închide fereastra asta — postarea continuă în fundal.';

  @override
  String get crosspostDone => 'Gata';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Salvat în galerie';

  @override
  String get watermarkDownloadShare => 'Partajează';

  @override
  String get watermarkDownloadDone => 'Gata';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'E nevoie de acces la Poze';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Pentru a salva videoclipuri, permite accesul la Poze în Setări.';

  @override
  String get watermarkDownloadOpenSettings => 'Deschide setările';

  @override
  String get watermarkDownloadNotNow => 'Nu acum';

  @override
  String get watermarkDownloadFailed => 'Descărcare eșuată';

  @override
  String get watermarkDownloadDismiss => 'Respinge';

  @override
  String get watermarkDownloadStageDownloading => 'Se descarcă videoclipul';

  @override
  String get watermarkDownloadStageWatermarking => 'Se adaugă filigranul';

  @override
  String get watermarkDownloadStageSaving => 'Se salvează în galerie';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Se aduce videoclipul din rețea...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Se aplică filigranul Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Se salvează videoclipul cu filigran în galeria ta...';

  @override
  String get instagramStoryShareOpening => 'Se deschide Instagram';

  @override
  String get instagramStoryShareFailed => 'Partajarea pe Instagram a eșuat';

  @override
  String get shareMenuBookmarks => 'Semne de carte';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de seturi de urmărire disponibile',
      few: '$count seturi de urmărire disponibile',
      one: '1 set de urmărire disponibil',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsAddToList => 'Adaugă la listă';

  @override
  String get peopleListsEmptyTitle => 'Nicio listă încă';

  @override
  String get peopleListsEmptySubtitle =>
      'Creează o listă pentru a începe să grupezi persoane.';

  @override
  String get peopleListsNewListTitle => 'Listă nouă';

  @override
  String get peopleListsRouteTitle => 'Listă de persoane';

  @override
  String get peopleListsListNameLabel => 'Numele listei';

  @override
  String get peopleListsListNameHint => 'Prieteni apropiați';

  @override
  String get peopleListsCreateButton => 'Creează';

  @override
  String get peopleListsAddPeopleTitle => 'Adaugă persoane';

  @override
  String get peopleListsAddPeopleTooltip => 'Adaugă persoane';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Adaugă persoane la listă';

  @override
  String get peopleListsListNotFoundTitle => 'Lista nu a fost găsită';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Lista nu a fost găsită. Poate a fost ștearsă.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Această listă poate a fost ștearsă.';

  @override
  String get peopleListsNoPeopleTitle => 'Nicio persoană în această listă';

  @override
  String get peopleListsNoPeopleSubtitle => 'Adaugă persoane pentru a începe';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Niciun videoclip încă';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Videoclipurile membrilor listei vor apărea aici';

  @override
  String get peopleListsFailedToLoadVideos =>
      'Încărcarea videoclipurilor a eșuat';

  @override
  String get peopleListsVideoNotAvailable => 'Videoclip indisponibil';

  @override
  String get peopleListsErrorLoadingVideos =>
      'Eroare la încărcarea videoclipurilor';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Nicio persoană disponibilă de adăugat.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Adaugă la $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Nu s-au putut încărca persoanele. Te rugăm să încerci din nou.';

  @override
  String get peopleListsAddPeopleRetry => 'Încearcă din nou';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'În $count liste',
      few: 'În $count liste',
      one: 'Într-o listă',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Elimini $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Va fi eliminat/ă din această listă.';

  @override
  String get peopleListsRemove => 'Elimină';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name eliminat/ă din listă';
  }

  @override
  String get peopleListsUndo => 'Anulează';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profilul lui $name. Apasă lung pentru a elimina.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Vezi profilul lui $name';
  }

  @override
  String get shareMenuEditVideo => 'Editează videoclipul';

  @override
  String get shareMenuDeleteVideo => 'Șterge videoclipul';

  @override
  String shareMenuVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de videoclipuri',
      few: '$count videoclipuri',
      one: '1 videoclip',
    );
    return '$_temp0';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Asta va șterge definitiv acest videoclip din Divine. Poate apărea în continuare în clienți Nostr terți care folosesc alte relay-uri.';

  @override
  String get shareMenuCancel => 'Anulează';

  @override
  String get shareMenuDelete => 'Șterge';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Ștergerea nu e încă gata. Încearcă din nou peste un moment.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Poți șterge doar propriile videoclipuri.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Autentifică-te din nou, apoi încearcă să ștergi.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Nu am putut semna cererea de ștergere. Încearcă din nou.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Releul nu a acceptat această cerere de ștergere. Încearcă din nou în scurt timp.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Nu am putut contacta releul. Verifică conexiunea și încearcă din nou.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Șters. Nu toate releele au confirmat, așa că poate apărea în continuare în alte aplicații.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Nu am putut șterge acest videoclip. Încearcă din nou.';

  @override
  String get shareMenuUpdate => 'Actualizează';

  @override
  String get shareMenuChangeCover => 'Schimbă coperta';

  @override
  String get shareMenuVideoUpdated => 'Videoclip actualizat cu succes';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitații pentru colaboratori nu au fost trimise.',
      one: '1 invitație pentru colaborator nu a fost trimisă.',
    );
    return 'Videoclip actualizat, dar $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Conectează-te din nou, apoi încearcă iar.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Acest videoclip nu are o sursă redabilă, așa că nu poate fi editat.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'N-am putut semna modificarea. Încearcă din nou.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Releul nu a acceptat modificarea. Încearcă din nou în scurt timp.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Acest videoclip s-a schimbat pe alt dispozitiv și acum are prea multe etichete sau prea multe persoane care colaborează. Deschide-l din nou și elimină câteva.';

  @override
  String get videoUpdateErrorGeneric =>
      'N-am putut actualiza acest videoclip. Încearcă din nou.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Ștergi videoclipul?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Se elimină videoclipul…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Videoclip șters.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Videoclip eliminat. Poate dura puțin până dispare de peste tot.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Videoclip eliminat. Unele copii pot fi încă disponibile.';

  @override
  String get authSessionExpired =>
      'Sesiunea ta a expirat. Autentifică-te din nou.';

  @override
  String get authAccountRestoreFailed =>
      'Nu am putut debloca acel cont pe acest dispozitiv. Autentifică-te din nou.';

  @override
  String get authSignInFailed => 'N-am putut autentifica. Încearcă din nou.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Autentificarea web nu e suportată în modul sigur. Folosește aplicația mobilă pentru gestionarea sigură a cheilor.';

  @override
  String get webAuthEnterBunkerUri => 'Introdu un URI bunker';

  @override
  String get webAuthConnectTitle => 'Conectează-te la Divine';

  @override
  String get webAuthChooseMethod =>
      'Alege metoda ta preferată de autentificare Nostr';

  @override
  String get webAuthBrowserExtension => 'Extensie de browser';

  @override
  String get webAuthRecommended => 'RECOMANDAT';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner =>
      'Conectează-te la un semnatar la distanță';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Lipește din clipboard';

  @override
  String get webAuthConnectToBunker => 'Conectează-te la Bunker';

  @override
  String get webAuthNewToNostr => 'Ești nou pe Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Instalează o extensie de browser ca Alby sau nos2x pentru cea mai ușoară experiență, sau folosește nsec bunker pentru semnare la distanță sigură.';

  @override
  String get soundsTitle => 'Sunete';

  @override
  String get soundsSearchHint => 'Caută sunete...';

  @override
  String get soundsSearchResults => 'Rezultatele căutării';

  @override
  String get soundsNoSoundsFound => 'Niciun sunet găsit';

  @override
  String get soundsNoSoundsFoundDescription => 'Încearcă alt termen de căutare';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de sunete găsite',
      few: '$count sunete găsite',
      one: '$count sunet găsit',
      zero: 'Niciun sunet găsit',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Salvat în Sunete';

  @override
  String get soundsAlreadySavedToLibrary => 'Deja în Sunete';

  @override
  String get soundsSavedEmptyTitle => 'Niciun sunet salvat încă';

  @override
  String get soundsSavedEmptyDescription =>
      'Deschide sunetul unui videoclip și atinge Salvează ca să-l păstrezi aici.';

  @override
  String get soundsAddSound => 'Adaugă sunet';

  @override
  String get soundsAddSoundHint => 'Importă un fișier sau înregistrează unul';

  @override
  String get soundsAddSharePublicly => 'Împărtășește public';

  @override
  String get soundsAddPromptDescription =>
      'Alege un fișier audio sau înregistrează un sunet. Păstrează-l privat în Sunetele mele sau împărtășește-l, ca oricine de pe Divine să-l poată folosi.';

  @override
  String get soundsRecordAction => 'Înregistrează un sunet';

  @override
  String get soundsRecordAgainAction => 'Înregistrează din nou';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Înregistrare $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Permite accesul la microfon pentru a înregistra un sunet.';

  @override
  String get soundsRecordFailed => 'Nu am putut înregistra. Încearcă din nou.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Dă-i un titlu sunetului ca să-l poți împărtăși.';

  @override
  String get soundsShareCoverLabel => 'Copertă';

  @override
  String get soundsShareCoverDescription =>
      'Opțional. Oamenii o văd lângă sunetul tău când aleg unul.';

  @override
  String get soundsShareCoverAdd => 'Adaugă copertă';

  @override
  String get soundsShareCoverReplace => 'Înlocuiește';

  @override
  String get soundsShareCoverRemove => 'Elimină coperta';

  @override
  String get soundsShareCoverSheetTitle => 'Coperta sunetului';

  @override
  String get soundsImportUnsupportedFormat =>
      'Acest tip de fișier nu este acceptat. Încearcă MP3, M4A, AAC, WAV sau FLAC.';

  @override
  String get soundsImportUnreadable => 'Fișierul audio nu a putut fi citit.';

  @override
  String get soundsAddSilent =>
      'În acest sunet nu se aude nimic, așa că nu poate fi adăugat.';

  @override
  String get soundsImportAccountChanged =>
      'Ai schimbat contul, așa că sunetul nu a fost adăugat.';

  @override
  String get soundsRemoveSavedSound => 'Elimină sunetul';

  @override
  String get savedSoundSaveAction => 'Salvează';

  @override
  String get savedSoundPausePreviewAction => 'Pune pauză la previzualizare';

  @override
  String get savedSoundResumePreviewAction => 'Reia previzualizarea';

  @override
  String get savedSoundDetailsSheetTitle => 'Detalii despre sunet';

  @override
  String get savedSoundRemoveConfirmTitle => 'Elimini acest sunet?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Dispare din biblioteca ta, dar îl poți salva din nou din orice videoclip care îl folosește.';

  @override
  String get soundsRemovedFromLibrary => 'Eliminat din Sunete';

  @override
  String get soundsSaveFailed =>
      'Nu am putut salva acel sunet. Încearcă din nou.';

  @override
  String get soundsRemoveFailed =>
      'Nu am putut elimina acel sunet. Încearcă din nou.';

  @override
  String get soundSyncStatusFailed =>
      'Nu am putut sincroniza sunetele tale. Vom încerca din nou.';

  @override
  String get soundSyncStatusLocked =>
      'Nu putem debloca biblioteca ta sincronizată pe acest dispozitiv.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Mai multe opțiuni';

  @override
  String profileBlockedUser(String name) {
    return 'L-ai blocat pe $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'L-ai deblocat pe $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Nu-l mai urmărești pe $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Nu am putut încărca videoclipurile tale';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Nu am putut încărca videoclipurile';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get profileVideosLoadFailedRetry => 'Încearcă din nou';

  @override
  String get profileFeedLoadMoreError =>
      'Nu am putut încărca mai multe videoclipuri. Trage în jos pentru reîmprospătare.';

  @override
  String get notificationsTabAll => 'Toate';

  @override
  String get notificationsTabLikes => 'Aprecieri';

  @override
  String get notificationsTabComments => 'Comentarii';

  @override
  String get notificationsTabFollows => 'Urmăriri';

  @override
  String get notificationsTabReposts => 'Redistribuiri';

  @override
  String get notificationsFailedToLoad => 'N-am putut încărca notificările';

  @override
  String get notificationsRetry => 'Reîncearcă';

  @override
  String get notificationsRefreshError =>
      'Actualizare eșuată — se afișează ce există';

  @override
  String get notificationsUnreadPrefix => 'Notificare necitită';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de notificări necitite',
      few: '$count notificări necitite',
      one: '1 notificare necitită',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Vezi profilul $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Vezi profilurile';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Miniatură video pentru $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Miniatură video';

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
  String get notificationsVideoUnavailable => 'Videoclip indisponibil';

  @override
  String get feedFailedToLoadVideos => 'N-am putut încărca videoclipurile';

  @override
  String get feedRetry => 'Reîncearcă';

  @override
  String get feedNoFollowedUsers =>
      'Niciun utilizator urmărit.\nUrmărește pe cineva ca să-i vezi videoclipurile aici.';

  @override
  String get feedModeForYou => 'Pentru tine';

  @override
  String get feedModeNew => 'Nou';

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
  String get feedModeFollowing => 'Urmăresc';

  @override
  String get feedModeClassics => 'Clasice';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Mod flux: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Autor videoclip: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar autor';

  @override
  String get userAvatarLabel => 'Avatar de profil';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar $name';
  }

  @override
  String get feedFilteredTitle => 'Nu mai sunt videoclipuri de afișat';

  @override
  String get feedHiddenCamera =>
      'Vezi doar videoclipuri pentru care am confirmat că au fost filmate cu o cameră. Pentru acestea nu am putut confirma asta.';

  @override
  String get feedHiddenHost =>
      'Vezi doar videoclipuri găzduite de Divine. Acestea sunt găzduite în altă parte.';

  @override
  String get feedHiddenShape =>
      'Vezi doar videoclipuri pătrate. Acestea au alt format.';

  @override
  String get feedHiddenLabels =>
      'Filtrele de conținut și siguranță au ascuns videoclipuri aici.';

  @override
  String get feedHiddenBlocked =>
      'Setările de blocare sau de trecere pe silențios au ascuns videoclipuri aici.';

  @override
  String get feedHiddenUnavailable =>
      'Aceste videoclipuri nu mai sunt disponibile sau nu pot fi redate pe acest dispozitiv. Încearcă alt feed.';

  @override
  String get feedReviewSettings => 'Verifică setările';

  @override
  String get feedForYouEmpty =>
      'Feedul tău Pentru tine este gol.\nExplorează videoclipuri și urmărește creatori pentru a-l modela.';

  @override
  String get feedFollowingNothingNew =>
      'Nimic nou de la persoanele pe care le urmărești.\nGăsește mai mulți creatori care îți plac și urmărește-i.';

  @override
  String get feedFollowingAllSeen =>
      'Ești la zi.\nAi văzut toate videoclipurile de la persoanele pe care le urmărești.';

  @override
  String get feedFollowingShowSeen => 'Revezi-le';

  @override
  String get feedLatestEmpty =>
      'Încă nu există videoclipuri noi.\nRevino curând.';

  @override
  String get feedClassicEmpty => 'Încă nu există clasice.\nRevino curând.';

  @override
  String get feedExploreVideos => 'Explorează videoclipuri';

  @override
  String get feedLoadingMore => 'Se încarcă mai multe videoclipuri…';

  @override
  String get feedRefreshed => 'Feedul a fost reîncărcat';

  @override
  String get uploadUploadingVideo => 'Se încarcă videoclipul';

  @override
  String get postPublishConfirmationTitle => 'Publicat pe profilul tău';

  @override
  String get postPublishConfirmationView => 'Vezi';

  @override
  String get postPublishConfirmationShare => 'Partajează';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniatura videoclipului pe care tocmai l-ai publicat';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Trimiți bucla asta și pe $platforms?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Postează o dată, apari și pe $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Pleacă automat pe $platforms.';
  }

  @override
  String get userSearchNoResults => 'Niciun utilizator găsit';

  @override
  String get userPickerFilterByNameHint => 'Filtrează după nume...';

  @override
  String get userPickerSearchByNameHint => 'Caută după nume...';

  @override
  String get userPickerClearSearchSemantics => 'Șterge căutarea';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name este deja adăugat';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Selectează $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Elimină $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Gașca ta e acolo';

  @override
  String get userPickerEmptyFollowListBody =>
      'Urmărește oameni cu care rezonezi. Când vă urmăriți reciproc, puteți colabora.';

  @override
  String get userPickerGoBack => 'Înapoi';

  @override
  String get userPickerTypeNameToSearch => 'Scrie un nume pentru a căuta';

  @override
  String get userPickerUnavailable =>
      'Căutarea utilizatorilor nu este disponibilă. Te rugăm să încerci din nou mai târziu.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Căutarea a eșuat. Încearcă din nou.';

  @override
  String get forgotPasswordTitle => 'Resetează parola';

  @override
  String get forgotPasswordDescription =>
      'Introdu adresa ta de email și âți trimitem un link de resetare a parolei.';

  @override
  String get forgotPasswordEmailLabel => 'Adresă de email';

  @override
  String get forgotPasswordCancel => 'Anulează';

  @override
  String get forgotPasswordSendLink => 'Trimite linkul de resetare';

  @override
  String get ageVerificationContentWarning => 'Atenționare de conținut';

  @override
  String get ageVerificationTitle => 'Verificare vârstă';

  @override
  String get ageVerificationAdultDescription =>
      'Acest conținut a fost marcat ca putând conține material pentru adulți. Trebuie să ai 18 ani sau mai mult ca să-l vezi.';

  @override
  String get ageVerificationCreationDescription =>
      'Ca să folosești camera și să creezi conținut, trebuie să ai cel puțin 16 ani.';

  @override
  String get ageVerificationAdultQuestion => 'Ai 18 ani sau mai mult?';

  @override
  String get ageVerificationCreationQuestion => 'Ai 16 ani sau mai mult?';

  @override
  String get ageVerificationNo => 'Nu';

  @override
  String get ageVerificationYes => 'Da';

  @override
  String get navHome => 'Acasă';

  @override
  String get navExplore => 'Explorează';

  @override
  String get navInbox => 'Mesaje';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'raportarea unui bug';

  @override
  String get navMyProfile => 'Profilul meu';

  @override
  String get navNotifications => 'Notificări';

  @override
  String get navOpenCamera => 'Deschide camera';

  @override
  String get navExploreClassics => 'Clasice';

  @override
  String get navExploreTrending => 'În trend';

  @override
  String get navExploreForYou => 'Pentru tine';

  @override
  String get navExploreLists => 'Liste';

  @override
  String get routeErrorTitle => 'Eroare';

  @override
  String get routeInvalidHashtag => 'Hashtag invalid';

  @override
  String get routeInvalidConversationId => 'ID de conversație invalid';

  @override
  String get routeInvalidRequestId => 'ID de cerere invalid';

  @override
  String get routeInvalidListId => 'ID de listă invalid';

  @override
  String get routeInvalidUserId => 'ID de utilizator invalid';

  @override
  String get routeInvalidVideoId => 'ID de videoclip invalid';

  @override
  String get routeInvalidSoundId => 'ID de sunet invalid';

  @override
  String get routeInvalidQuestion => 'Link de întrebare invalid';

  @override
  String get routeInvalidCategory => 'Categorie invalidă';

  @override
  String get routeNoVideosToDisplay => 'Niciun videoclip de afișat';

  @override
  String get routeGoHome => 'Mergi acasă';

  @override
  String get routeInvalidProfileId => 'ID de profil invalid';

  @override
  String get routeUnknownPath => 'Această pagină nu e în aplicație.';

  @override
  String get routeDefaultListName => 'Listă';

  @override
  String get supportTitle => 'Centru de asistență';

  @override
  String get supportContactSupport => 'Contactează asistența';

  @override
  String get supportAppealEmailSubject => 'Contestație privind contul';

  @override
  String get supportAppealEmailBody =>
      'Vă rog să reanalizați decizia privind contul meu.\n\nNumele meu de utilizator (opțional)\n\nCe s-a întâmplat';

  @override
  String get supportContactSupportSubtitle =>
      'Începe o conversație sau vezi mesajele trecute';

  @override
  String get supportReportBug => 'Raportează un bug';

  @override
  String get supportReportBugSubtitle => 'Probleme tehnice cu aplicația';

  @override
  String get supportRequestFeature => 'Cere o funcție';

  @override
  String get supportRequestFeatureSubtitle =>
      'Sugerează o îmbunătățire sau o funcție nouă';

  @override
  String get supportSaveLogs => 'Salvează jurnalele';

  @override
  String get supportSaveLogsSubtitle =>
      'Exportă jurnalele într-un fișier pentru trimitere manuală';

  @override
  String get supportClearLogs => 'Șterge jurnalele';

  @override
  String get supportClearLogsSubtitle =>
      'Șterge jurnalele capturate și ia-o de la zero';

  @override
  String get supportClearLogsConfirmTitle => 'Ștergi jurnalele capturate?';

  @override
  String get supportClearLogsConfirmButton => 'Șterge';

  @override
  String get supportLogsCleared => 'Jurnale șterse';

  @override
  String get supportFaq => 'Întrebări frecvente';

  @override
  String get supportFaqSubtitle => 'Întrebări și răspunsuri comune';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Îi ajutăm pe părinți și adolescenți să își formeze obiceiuri sănătoase online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Cum gestionăm conturile în funcție de vârstă';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Află despre verificare și autenticitate';

  @override
  String get supportLoginRequired =>
      'Autentifică-te ca să contactezi asistența';

  @override
  String get supportExportingLogs => 'Se exportă jurnalele...';

  @override
  String get supportExportLogsFailed => 'N-am putut exporta jurnalele';

  @override
  String get supportNoLogsToExport =>
      'Încă nu există jurnale — o iau de la zero la fiecare pornire a aplicației. Reproduce problema, apoi revino fără să repornești aplicația.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Jurnale trimise către aplicație. Verifică aplicația în care le-ai distribuit.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Jurnale salvate în $path';
  }

  @override
  String get supportRevealLogsAction => 'Arată în dosar';

  @override
  String get supportCouldNotOpenMessages =>
      'N-am putut deschide mesajele de asistență';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'N-am putut deschide $pageName';
  }

  @override
  String get reportWhyReporting => 'De ce raportezi acest conținut?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine va acționa asupra rapoartelor de conținut în 24 de ore eliminând conținutul și excluțând utilizatorul care a furnizat conținutul ofensator.';

  @override
  String get reportPrivateNotice =>
      'Acest raport ajunge în mod privat la echipa de moderare Divine. Nu este publicat.';

  @override
  String get reportIncludeMessageTitle => 'Include acest mesaj';

  @override
  String get reportIncludeMessageDescription =>
      'Echipa de moderare Divine îl va vedea. Rămâne privat și nu este publicat.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Mesajul e prea lung ca să fie inclus. Debifează „$optionTitle” și încearcă din nou.';
  }

  @override
  String get reportDetailsTooLong =>
      'Detaliile tale sunt prea lungi ca să fie trimise. Scurtează-le și încearcă din nou.';

  @override
  String get reportBlockUser => 'Blochează acest utilizator';

  @override
  String get reportCancel => 'Anulează';

  @override
  String get reportSubmit => 'Raportează';

  @override
  String get reportSelectReason =>
      'Alege un motiv pentru raportarea acestui conținut';

  @override
  String get reportOtherRequiresDetails =>
      'Descrie problema când alegi „Altele”';

  @override
  String get reportDetailsRequired => 'Descrie problema';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Doar text — fotografiile și GIF-urile nu pot fi atașate aici.';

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
  String get reportReasonSpam => 'Spam sau conținut nedorit';

  @override
  String get reportReasonSpamSubtitle => 'Conținut nedorit sau repetitiv';

  @override
  String get reportReasonImpersonation => 'Uzurparea identității';

  @override
  String get reportReasonImpersonationSubtitle => 'Se dă drept altcineva';

  @override
  String get reportReasonHarassment => 'Hărțuire, bullying sau amenințări';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Răspunsuri sau mențiuni dăunătoare și nedorite';

  @override
  String get reportReasonViolence => 'Conținut violent sau extremist';

  @override
  String get reportReasonViolenceSubtitle =>
      'Conținut violent, extremist sau dăunător';

  @override
  String get reportReasonSexualContent => 'Conținut sexual sau pentru adulți';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nuditate, pornografie sau conținut explicit';

  @override
  String get reportReasonCopyright => 'Încălcarea dreptului de autor';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Utilizarea neautorizată a proprietății intelectuale';

  @override
  String get reportReasonFalseInfo => 'Informații false';

  @override
  String get reportReasonFalseInfoSubtitle => 'Afirmații înșelătoare sau false';

  @override
  String get reportReasonChildSafety => 'Încălcare privind siguranța copiilor';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Îngrijorări generale privind siguranța minorilor';

  @override
  String get reportReasonCsam => 'Abuz sexual asupra copiilor';

  @override
  String get reportReasonCsamSubtitle =>
      'Conținut care înfățișează abuzul sexual asupra minorilor';

  @override
  String get reportReasonUnderageUser => 'Utilizatorul pare să aibă sub 16 ani';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Titularul contului pare să fie minor';

  @override
  String get reportReasonAiGenerated => 'Conținut generat de AI';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Conținut suspectat că este generat de IA';

  @override
  String get reportReasonOther => 'Altă încălcare a politicii';

  @override
  String get reportReasonOtherSubtitle =>
      'Încălcări care nu sunt listate mai sus';

  @override
  String get reportFailed => 'N-am putut raporta conținutul. Încearcă din nou.';

  @override
  String get reportReceivedTitle => 'Raport salvat';

  @override
  String get reportReceivedThankYou =>
      'Mersi că ne ajuți să păstrăm Divine în siguranță.';

  @override
  String get reportReceivedReviewNotice =>
      'Îl vom trimite automat când te conectezi la internet. Echipa noastră âți va revizui raportul și va lua măsuri corespunzătoare. S-ar putea să primești actualizări prin mesaj direct.';

  @override
  String get reportContactModeration => 'Scrie echipei de moderare';

  @override
  String get reportLearnMoreAt => 'Află mai multe la';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Închide';

  @override
  String listVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de videoclipuri',
      few: '$count videoclipuri',
      one: '1 videoclip',
    );
    return '$_temp0';
  }

  @override
  String listByAuthor(String name) {
    return 'de $name';
  }

  @override
  String get listDone => 'Gata';

  @override
  String get listErrorLoading => 'Eroare la încărcarea listelor';

  @override
  String get listCreateNewList => 'Creează o listă nouă';

  @override
  String get listTypeSheetTitle => 'Listă nouă';

  @override
  String get listTypeVideoList => 'Listă de videoclipuri';

  @override
  String get listTypePeopleList => 'Listă de persoane';

  @override
  String get listNewPeopleList => 'Listă nouă de persoane';

  @override
  String get listNameLabel => 'Numele listei';

  @override
  String get listDescriptionLabel => 'Descriere (opțional)';

  @override
  String get listPrivateListSubtitle =>
      'Videoclipurile rămân private. Numele, descrierea, etichetele și coperta rămân vizibile.';

  @override
  String get listVisibilityPublic => 'Publică';

  @override
  String get listVisibilityPrivate => 'Privată';

  @override
  String get profileListsEmpty =>
      'Încă n-ai liste. Fă una pentru buclele pe care vrei să le ții împreună.';

  @override
  String get seriesCoverLabel => 'Copertă';

  @override
  String get seriesCoverPickerTitle => 'Alege o copertă';

  @override
  String get seriesEditInfoAction => 'Editează informațiile seriei';

  @override
  String get seriesNameLabel => 'Numele seriei';

  @override
  String get seriesMakePublicSubtitle =>
      'Lasă-i pe alții să vadă această serie';

  @override
  String get seriesSaveVideoAction => 'Salvează ca un singur videoclip';

  @override
  String get seriesSaveVideoBody =>
      'Toate episoadele tale unul după altul, într-un singur videoclip.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Episoade disponibile acum: $available din $total. Celelalte nu vor fi în videoclip.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Se descarcă episoadele: $done din $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Se unesc episoadele tale';

  @override
  String get seriesSaveVideoKeepOpen => 'Ține Divine deschis până se termină.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Nu am putut descărca toate episoadele. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get seriesSaveVideoFailed =>
      'Nu ți-am putut salva seria ca un singur videoclip. Încearcă din nou.';

  @override
  String get seriesEditVideoAction => 'Editează înainte de salvare';

  @override
  String get seriesEditVideoPreparing => 'Se pregătesc episoadele tale';

  @override
  String get seriesEditVideoFailed =>
      'Nu ți-am putut deschide seria în editor. Încearcă din nou.';

  @override
  String get seriesDeleteAction => 'Șterge seria';

  @override
  String get seriesDeleteConfirmTitle => 'Ștergi seria?';

  @override
  String get seriesDeleteConfirmBody =>
      'Asta elimină seria de pe relay-uri. Videoclipurile din serie nu vor fi șterse.';

  @override
  String get seriesDeleteFailed => 'Nu am putut șterge seria';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'La salvare, coperta aleasă va fi eliminată. Doar tu poți vedea lista de episoade. Numele, descrierea și etichetele rămân vizibile.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'La salvare, coperta aleasă va fi eliminată. Lista de episoade este criptată, așa că doar tu o poți vedea. Numele, descrierea și etichetele rămân vizibile, iar copiile deja distribuite pot rămâne.';

  @override
  String get seriesEditTitle => 'Editează seria';

  @override
  String get listEditTitle => 'Editează lista';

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
  String get listShareButton => 'Partajează';

  @override
  String get listManageButton => 'Gestionează';

  @override
  String get peopleListsManagePeopleButton => 'Gestionează persoanele';

  @override
  String get listShareFailed => 'N-am putut distribui lista. Mai încearcă.';

  @override
  String get listSave => 'Salvează';

  @override
  String get listContinue => 'Continuă';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'N-am putut actualiza lista. Mai încearcă.';

  @override
  String get listMakePrivateTitle => 'Faci lista privată?';

  @override
  String get listMakePrivateWarning =>
      'Videoclipurile sunt criptate, așa că doar tu le poți vedea. Numele, descrierea, etichetele și coperta rămân vizibile, iar copiile deja distribuite pot rămâne.';

  @override
  String get listMakePublicTitle => 'Faci lista publică?';

  @override
  String get listMakePublicWarning =>
      'Oricine are linkul poate vedea lista și videoclipurile din ea.';

  @override
  String listShareSubject(String name) {
    return '$name pe Divine';
  }

  @override
  String get listCreate => 'Creează';

  @override
  String get listCreateFailed => 'N-am putut crea lista';

  @override
  String get keyManagementTitle => 'Chei Nostr';

  @override
  String get keyManagementWhatAreKeys => 'Ce sunt cheile Nostr?';

  @override
  String get keyManagementExplanation =>
      'Identitatea ta Nostr e o pereche de chei criptografice:\n\n• Cheia publică (npub) e ca numele tău de utilizator - distribuie-o liber\n• Cheia privată (nsec) e ca parola ta - păstreaz-o secretă!\n\nNsec-ul âți permite să accesezi contul pe orice aplicație Nostr.';

  @override
  String get keyManagementImportTitle => 'Importă cheie existentă';

  @override
  String get keyManagementImportSubtitle =>
      'Ai deja un cont Nostr? Lipește cheia privată (nsec) ca să-l accesezi aici.';

  @override
  String get keyManagementImportButton => 'Importă cheia';

  @override
  String get keyManagementImportWarning => 'Asta âți va înlocui cheia curentă!';

  @override
  String get keyManagementBackupTitle => 'Fă backup la cheia ta';

  @override
  String get keyManagementBackupSubtitle =>
      'Salvează cheia privată (nsec) ca să-ți folosești contul în alte aplicații Nostr.';

  @override
  String get keyManagementCopyNsec => 'Copiază cheia mea privată (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Nu împărți niciodată nsec-ul cu nimeni!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Cheia ta se află pe serviciul de autentificare Divine, nu pe acest dispozitiv. Confirmă parola și o aducem pentru tine.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Cheia ta este păstrată de serviciul de autentificare Divine. Introdu parola contului și o aducem.';

  @override
  String get keyManagementKeycastCopyKey => 'Copiază cheia';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Dispozitivul tău a blocat copierea, așa că cheia ta nu a ajuns în clipboard.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Parola nu se potrivește. Încearcă din nou.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Prea multe încercări. Închide și ia-o de la capăt.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Prea multe cereri pentru cheie. Așteaptă câteva minute și încearcă din nou.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Sesiunea ta a expirat. Autentifică-te din nou pentru a copia cheia.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Confirmă adresa de e-mail înainte de a copia cheia.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine administrează cheile acestui cont, așa că nu pot fi copiate aici.';

  @override
  String get keyManagementKeycastNoKey =>
      'Nu există nicio cheie înregistrată pentru acest cont.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Serviciul de autentificare nu a putut fi contactat. Încearcă din nou.';

  @override
  String get keyManagementRestrictedTitle =>
      'Cheile tale sunt gestionate de Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Ca să îți păstrăm contul în siguranță, salvarea cheii și importul altei chei nu sunt disponibile aici.';

  @override
  String get keyManagementPasteKey => 'Lipește cheia ta privată';

  @override
  String get keyManagementInvalidFormat =>
      'Format de cheie invalid. Trebuie să înceapă cu \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Importăm această cheie?';

  @override
  String get keyManagementConfirmImportBody =>
      'Asta âți va înlocui identitatea curentă cu cea importată.\n\nCheia ta curentă va fi pierdută dacă n-ai făcut backup mai întâi.';

  @override
  String get keyManagementImportConfirm => 'Importă';

  @override
  String get keyManagementImportSuccess => 'Cheie importată cu succes!';

  @override
  String get keyManagementImportFailed =>
      'N-am putut importa cheia. Încearcă din nou.';

  @override
  String get keyManagementExportSuccess =>
      'Cheia privată a fost copiată în clipboard!\n\nȚine-o într-un loc sigur.';

  @override
  String get keyManagementExportFailed =>
      'N-am putut exporta cheia. Încearcă din nou.';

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
  String get keyManagementYourPublicKeyLabel => 'Cheia ta publică (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Copiază cheia publică';

  @override
  String get keyManagementPublicKeyCopied => 'Cheia publică a fost copiată';

  @override
  String get saveOriginalSavedToCameraRoll => 'Salvat în galerie';

  @override
  String get saveOriginalShare => 'Partajează';

  @override
  String get saveOriginalDone => 'Gata';

  @override
  String get saveOriginalPhotosAccessNeeded => 'E nevoie de acces la Poze';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Pentru a salva videoclipuri, permite accesul la Poze în Setări.';

  @override
  String get saveOriginalOpenSettings => 'Deschide setările';

  @override
  String get saveOriginalNotNow => 'Nu acum';

  @override
  String get saveOriginalDownloadFailed => 'Descărcare eșuată';

  @override
  String get saveOriginalDismiss => 'Respinge';

  @override
  String get saveOriginalDownloadingVideo => 'Se descarcă videoclipul';

  @override
  String get saveOriginalSavingToCameraRoll => 'Se salvează în galerie';

  @override
  String get saveOriginalFetchingVideo => 'Se aduce videoclipul din rețea...';

  @override
  String get saveOriginalSavingVideo =>
      'Se salvează videoclipul original în galeria ta...';

  @override
  String get soundTitle => 'Sunet';

  @override
  String get soundOriginalSound => 'Sunet original';

  @override
  String get soundSourceVideo => 'Videoclip sursă';

  @override
  String get soundNoVideosYet => 'Încă niciun videoclip';

  @override
  String get soundBeFirstToUse => 'Fii primul care folosește acest sunet!';

  @override
  String get soundFailedToLoadVideos => 'N-am putut încărca videoclipurile';

  @override
  String get soundRetry => 'Reîncearcă';

  @override
  String get soundVideosUnavailable => 'Videoclipuri indisponibile';

  @override
  String get soundCouldNotLoadDetails =>
      'N-am putut încărca detaliile videoclipului';

  @override
  String get soundPreview => 'Previzualizare';

  @override
  String get soundStop => 'Oprește';

  @override
  String get soundUseSound => 'Folosește sunetul';

  @override
  String get soundNoVideoCount => 'Încă niciun videoclip';

  @override
  String get soundOneVideo => '1 videoclip';

  @override
  String soundVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de videoclipuri',
      few: '$count videoclipuri',
      one: '1 videoclip',
    );
    return '$_temp0';
  }

  @override
  String get soundUnableToPreview =>
      'Nu pot previzualiza sunetul - niciun audio disponibil';

  @override
  String get soundPreviewFailed =>
      'N-am putut reda previzualizarea. Încearcă din nou.';

  @override
  String get soundViewSource => 'Vezi sursa';

  @override
  String get soundCreditEdited => 'editat';

  @override
  String get soundCloseTooltip => 'Închide';

  @override
  String get legalTitle => 'Legal';

  @override
  String get legalTermsOfService => 'Termenii serviciului';

  @override
  String get legalTermsOfServiceSubtitle => 'Termeni și condiții de utilizare';

  @override
  String get legalPrivacyPolicy => 'Politica de confidențialitate';

  @override
  String get legalPrivacyPolicySubtitle => 'Cum gestionăm datele tale';

  @override
  String get legalSafetyStandards => 'Standarde de siguranță';

  @override
  String get legalSafetyStandardsSubtitle => 'Ghiduri comunitare și siguranță';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle =>
      'Politica de drepturi de autor și de eliminare';

  @override
  String get legalOpenSourceLicenses => 'Licențe open source';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Atribuiri pentru pachetele terțe';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'N-am putut deschide $pageName';
  }

  @override
  String get categoryAction => 'Acțiune';

  @override
  String get categoryAdventure => 'Aventură';

  @override
  String get categoryAnimals => 'Animale';

  @override
  String get categoryAnimation => 'Animație';

  @override
  String get categoryArchitecture => 'Arhitectură';

  @override
  String get categoryArt => 'Artă';

  @override
  String get categoryAutomotive => 'Auto';

  @override
  String get categoryAwardShow => 'Gală de premii';

  @override
  String get categoryAwards => 'Premii';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Baschet';

  @override
  String get categoryBeauty => 'Frumusețe';

  @override
  String get categoryBeverage => 'Băuturi';

  @override
  String get categoryCars => 'Mașini';

  @override
  String get categoryCelebration => 'Sărbătoare';

  @override
  String get categoryCelebrities => 'Vedete';

  @override
  String get categoryCelebrity => 'Vedetă';

  @override
  String get categoryCityscape => 'Peisaj urban';

  @override
  String get categoryComedy => 'Comedie';

  @override
  String get categoryConcert => 'Concert';

  @override
  String get categoryCooking => 'Gătit';

  @override
  String get categoryCostume => 'Costum';

  @override
  String get categoryCrafts => 'Meșteșuguri';

  @override
  String get categoryCrime => 'Crimă';

  @override
  String get categoryCulture => 'Cultură';

  @override
  String get categoryDance => 'Dans';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Dramă';

  @override
  String get categoryEducation => 'Educație';

  @override
  String get categoryEmotional => 'Emoțional';

  @override
  String get categoryEmotions => 'Emoții';

  @override
  String get categoryEntertainment => 'Divertisment';

  @override
  String get categoryEvent => 'Eveniment';

  @override
  String get categoryFamily => 'Familie';

  @override
  String get categoryFans => 'Fani';

  @override
  String get categoryFantasy => 'Fantastic';

  @override
  String get categoryFashion => 'Modă';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Mâncare';

  @override
  String get categoryFootball => 'Fotbal american';

  @override
  String get categoryFurniture => 'Mobilier';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Îngrijire';

  @override
  String get categoryGuitar => 'Chitară';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Sănătate';

  @override
  String get categoryHockey => 'Hochei';

  @override
  String get categoryHoliday => 'Vacanță';

  @override
  String get categoryHome => 'Acasă';

  @override
  String get categoryHomeImprovement => 'Renovări';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Spital';

  @override
  String get categoryHumor => 'Umor';

  @override
  String get categoryInteriorDesign => 'Design interior';

  @override
  String get categoryInterview => 'Interviu';

  @override
  String get categoryKids => 'Copii';

  @override
  String get categoryLifestyle => 'Stil de viață';

  @override
  String get categoryMagic => 'Magie';

  @override
  String get categoryMakeup => 'Machiaj';

  @override
  String get categoryMedical => 'Medical';

  @override
  String get categoryMusic => 'Muzică';

  @override
  String get categoryMystery => 'Mister';

  @override
  String get categoryNature => 'Natură';

  @override
  String get categoryNews => 'Știri';

  @override
  String get categoryOutdoor => 'În aer liber';

  @override
  String get categoryParty => 'Petrecere';

  @override
  String get categoryPeople => 'Oameni';

  @override
  String get categoryPerformance => 'Spectacol';

  @override
  String get categoryPets => 'Animale de companie';

  @override
  String get categoryPolitics => 'Politică';

  @override
  String get categoryPrank => 'Farsă';

  @override
  String get categoryPranks => 'Farse';

  @override
  String get categoryRealityShow => 'Reality show';

  @override
  String get categoryRelationship => 'Relație';

  @override
  String get categoryRelationships => 'Relații';

  @override
  String get categoryRomance => 'Romantic';

  @override
  String get categorySchool => 'Școală';

  @override
  String get categoryScienceFiction => 'Science-fiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Cumpărături';

  @override
  String get categorySkateboarding => 'Skateboarding';

  @override
  String get categorySkincare => 'Îngrijirea pielii';

  @override
  String get categorySoccer => 'Fotbal';

  @override
  String get categorySocialGathering => 'Reuniune';

  @override
  String get categorySocialMedia => 'Social media';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talk show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Tehnologie';

  @override
  String get categoryTelevision => 'Televiziune';

  @override
  String get categoryToys => 'Jucării';

  @override
  String get categoryTransportation => 'Transport';

  @override
  String get categoryTravel => 'Călătorii';

  @override
  String get categoryUrban => 'Urban';

  @override
  String get categoryViolence => 'Violență';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Wrestling';

  @override
  String get profileSetupUploadStaged =>
      'Încărcată — apasă pe Salvează pentru a aplica';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName a fost blocat(ă)';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName a fost deblocat(ă)';
  }

  @override
  String get inboxRemovedConversation => 'Conversație eliminată';

  @override
  String get inboxRestorePausedTitle =>
      'Unele conversații nu s-au restaurat complet';

  @override
  String get conversationRestorePausedTitle =>
      'Această conversație nu s-a restaurat complet';

  @override
  String get inboxRestoreRetryAction => 'Reîncearcă';

  @override
  String get inboxRestoringMessages => 'Se restaurează mesajele tale…';

  @override
  String get inboxEmptyTitle => 'Încă niciun mesaj';

  @override
  String get inboxEmptySubtitle => 'Butonul + nu mușcă.';

  @override
  String get inboxLoadErrorTitle => 'Mesajele nu s-au încărcat';

  @override
  String get inboxLoadErrorSubtitle =>
      'Verifică conexiunea și încearcă din nou.';

  @override
  String get inboxFilterAll => 'Toate';

  @override
  String get inboxFilterUnread => 'Necitite';

  @override
  String get dmBlockedThreadTitle => 'Ai blocat acest cont';

  @override
  String get dmBlockedThreadBody =>
      'Mesajele rămân aici ca să le poți citi sau captura. Deblochează pentru a răspunde.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Ai blocat contul $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ai blocat $count de persoane aici',
      few: 'Ai blocat $count persoane aici',
      one: 'Ai blocat $count persoană aici',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Mesajele rămân aici ca să le poți citi sau captura. Deblochează din profil pentru a răspunde.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mesajele lor sunt ascunse aici. Încă pot vedea ce trimiți.',
      few: 'Mesajele lor sunt ascunse aici. Încă pot vedea ce trimiți.',
      one: 'Mesajele acestei persoane sunt ascunse aici. Încă poate vedea ce trimiți.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Conversație nouă fără aceste persoane',
      few: 'Conversație nouă fără aceste persoane',
      one: 'Conversație nouă fără această persoană',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Mesaj ascuns';

  @override
  String get dmHiddenMessageShowAction => 'Arată';

  @override
  String get dmUnresolvedThreadTitle =>
      'Această conversație nu a putut fi încărcată';

  @override
  String get dmUnresolvedThreadBody =>
      'Revino și deschide-o din nou. Vei putea răspunde imediat ce se încarcă.';

  @override
  String get inboxFilterBlocked => 'Blocate';

  @override
  String get inboxBlockedEmptyTitle => 'Nicio conversație blocată';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Conturile pe care le blochezi apar aici.';

  @override
  String get inboxBlockedNoMessages => 'Niciun mesaj';

  @override
  String get inboxUnreadEmptyTitle => 'Ești la zi';

  @override
  String get inboxUnreadEmptySubtitle => 'Niciun mesaj necitit momentan.';

  @override
  String get inboxSearchHint => 'Caută mesaje';

  @override
  String get inboxSupportRowTitle => 'Moderare Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Buguri, moderare, chestiuni de cont — te ascultăm.';

  @override
  String get inboxSearchEmptyTitle => 'Nicio potrivire';

  @override
  String get inboxSearchEmptySubtitle => 'Încearcă alt nume sau alt cuvânt.';

  @override
  String inboxActionReport(String displayName) {
    return 'Raportează $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Blochează $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Deblochează $displayName';
  }

  @override
  String get inboxActionRemove => 'Elimină conversația';

  @override
  String get inboxRemoveConfirmTitle => 'Elimini conversația?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Astfel, conversația ta cu $displayName este eliminată din inbox. Dacă îți scrie din nou, începe o conversație nouă.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Elimină';

  @override
  String get inboxCollabInviteCardTitle => 'Invitație de colaborare';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Videoclip fără titlu';

  @override
  String get clickableTextViewVideoLink => 'Vezi videoclipul';

  @override
  String get messageExternalLinkDialogTitle => 'Deschizi linkul extern?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Acest link duce la un site extern și s-ar putea să nu fie sigur:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Deschide';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-publică';

  @override
  String get inboxCollabInviteNotMineButton => 'Nu e al meu';

  @override
  String get inboxCollabInvitePreviewTitle => 'Invitație de co-publicare';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Invitație de co-publicare de la $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Co-publicarea adaugă acest videoclip în cronologia ta ca o colaborare.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Acceptată';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignorată';

  @override
  String get inboxCollabInviteAcceptError =>
      'Nu s-a putut accepta. Încearcă din nou.';

  @override
  String get inboxCollabInviteSentStatus => 'Invitație trimisă';

  @override
  String get inboxSharedVideoPreview => 'A distribuit un videoclip';

  @override
  String get inboxFileMessageFile => 'Fișier';

  @override
  String get inboxFileMessagePhoto => 'Fotografie';

  @override
  String get inboxFileMessageUnopenable =>
      'Divine încă nu poate deschide asta.';

  @override
  String get inboxFilePreviewFile => 'A trimis un fișier';

  @override
  String get inboxFilePreviewPhoto => 'A trimis o fotografie';

  @override
  String get inboxFilePreviewVideo => 'A trimis un videoclip';

  @override
  String get inboxFilePreviewAudio => 'A trimis un mesaj audio';

  @override
  String get inboxVoiceMessageLabel => 'Mesaj vocal';

  @override
  String get inboxVoiceMessagePlay => 'Redă mesajul vocal';

  @override
  String get inboxVoiceMessagePause => 'Pune mesajul vocal pe pauză';

  @override
  String get inboxVoiceMessageLoading => 'Se încarcă mesajul vocal';

  @override
  String get inboxVoiceMessagePosition => 'Poziția în mesajul vocal';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position din $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Mesajul vocal nu s-a putut încărca. Atinge redarea ca să încerci din nou.';

  @override
  String get inboxVoiceMessageGone =>
      'Acest mesaj vocal nu mai este disponibil.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Acest mesaj vocal nu poate fi redat aici.';

  @override
  String get inboxConversationCollabInvitePreview => 'Invitație de colaborare';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Ai fost invitat(ă) să colaborezi la $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Ai fost invitat(ă) să colaborezi la un videoclip: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de invitații de colaborator nu au fost trimise.',
      few: '$count invitații de colaborator nu au fost trimise.',
      one: '1 invitație de colaborator nu a fost trimisă.',
    );
    return 'Videoclip publicat, dar $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Nu am putut afla cu cine e această conversație. Deschide-o din nou din inbox.';

  @override
  String get dmSendBlockedMessage =>
      'Poți trimite mesaje doar conturilor oficiale Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Nimeni nu citește această conversație. Scrie către Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage =>
      'Ștergerea pentru toată lumea nu a reușit.';

  @override
  String get dmDeleteRefusedDetails =>
      'Este posibil ca unele persoane să vadă în continuare acest mesaj.';

  @override
  String get dmRetiredThreadClosedTitle => 'Această conversație este închisă.';

  @override
  String get dmFormerModerationAccountName => 'Fost cont de moderare';

  @override
  String get dmNoteToSelfName => 'Eu';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Această notificare de la Divine Moderation nu poate fi eliminată.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Am mutat Divine Moderation pe un cont nou. Acesta nu mai este citit de nimeni.';

  @override
  String get dmRetiredThreadOpenSupport => 'Scrie către Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Mesajul nu a putut fi trimis';

  @override
  String get dmResendFailedMessage => 'Tot nu a putut fi trimis';

  @override
  String get dmSendFailedSubtitle => 'Retrimite-l acum sau nu mai încerca.';

  @override
  String get dmSendFailedRetry => 'Reîncearcă';

  @override
  String get dmSendPartialMessage =>
      'Trimis, dar nu s-a sincronizat cu celelalte dispozitive';

  @override
  String get dmConversationLoadError => 'Mesajele nu au putut fi încărcate';

  @override
  String get dmConversationTyping => 'Scrie…';

  @override
  String get dmMessageInputHint => 'Spune ceva…';

  @override
  String get dmMessageBubbleSentHint => 'Mesaj trimis';

  @override
  String get dmMessageBubbleReceivedHint => 'Mesaj primit';

  @override
  String get dmMessageBubbleLongPressHint => 'Acțiuni pentru mesaj';

  @override
  String get dmMessageBubbleFailedTapHint => 'Retrimite sau șterge acest mesaj';

  @override
  String get dmMessageActionCopyText => 'Copiază textul';

  @override
  String get dmMessageActionCopyVideoUrl => 'Copiază URL-ul videoclipului';

  @override
  String get dmMessageActionDeleteForEveryone => 'Șterge pentru toți';

  @override
  String get dmMessageActionReport => 'Raportează';

  @override
  String get dmMessageActionRetrySend => 'Retrimite';

  @override
  String get dmMessageActionCancelSend => 'Nu mai încerca';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Adaugă o reacție emoji personalizată';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Mesaj pentru $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Răspunde-ți ție…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Răspunde la acest reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'A răspuns la întrebarea ta: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Ai răspuns: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Răspunde cu un videoclip';

  @override
  String get dmReelReplyViewChat => 'Vezi conversația';

  @override
  String get dmReelReplySentAnnouncement => 'Răspuns trimis';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Ai reacționat $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Trimiterea a eșuat';

  @override
  String get dmReelReplyUnverified => 'Trimiterea nu a putut fi confirmată';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Reacția ta: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name a reacționat cu $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Se trimite reacția: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Reacția ta $emoji nu a putut fi trimisă. Atinge de două ori pentru a reîncerca';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Se reîncearcă reacția';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Finalizează eliminarea reacției anterioare înainte de a adăuga alta.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reacții';

  @override
  String get dmReactionsViewA11yLabel => 'Vezi cine a reacționat';

  @override
  String get dmReactionRemoveAction => 'Elimină';

  @override
  String get dmReactionRetryAction => 'Reîncearcă';

  @override
  String get dmFormatBold => 'Aldin';

  @override
  String get dmFormatItalic => 'Cursiv';

  @override
  String get dmFormatStrikethrough => 'Tăiat';

  @override
  String get dmFormatCode => 'Cod';

  @override
  String get dmStatusFailed => 'N-am putut trimite';

  @override
  String get dmStatusNotSentToEveryone => 'Nu a fost trimis tuturor';

  @override
  String get dmStatusNotSent => 'Nu a fost trimis';

  @override
  String get inboxConversationActionsSheetLabel => 'Acțiuni pentru conversație';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Conversație cu $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Necitită, conversație cu $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Arată acțiunile pentru conversație';

  @override
  String get exploreSearchHint => 'Caută...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count videoclipuri';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Nu s-a putut actualiza abonamentul. Încearcă din nou.';

  @override
  String get curatedListEmptyTitle => 'Niciun videoclip în această listă';

  @override
  String get curatedListEmptySubtitle =>
      'Adaugă câteva videoclipuri ca să începi';

  @override
  String get curatedListLoadingVideos => 'Se încarcă videoclipurile...';

  @override
  String get curatedListFailedToLoad => 'N-am putut încărca lista';

  @override
  String get curatedListVideoNotAvailable => 'Videoclip indisponibil';

  @override
  String get curatedListActionsTooltip => 'Acțiuni pentru listă';

  @override
  String get curatedListDeleteConfirmTitle => 'Ștergi lista?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Asta elimină lista de pe relay-uri. Videoclipurile din listă nu vor fi șterse.';

  @override
  String get curatedListDeletedSnack => 'Listă ștearsă';

  @override
  String get curatedListDeleteFailed => 'Nu am putut șterge lista';

  @override
  String get peopleListsActionsTooltip => 'Acțiuni pentru listă';

  @override
  String get listDeleteAction => 'Șterge lista';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Ștergi lista?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Asta elimină lista pentru toți. Persoanele din ea nu vor fi eliminate din urmăriri.';

  @override
  String get peopleListsDeleteFailed => 'Nu am putut șterge lista';

  @override
  String get commonRetry => 'Reîncearcă';

  @override
  String get commonSomethingWentWrong => 'Ceva nu a mers bine';

  @override
  String get commonDelete => 'Șterge';

  @override
  String get commonCancel => 'Anulează';

  @override
  String get commonBack => 'Înapoi';

  @override
  String get commonReload => 'Reîncarcă';

  @override
  String get commonClose => 'Închide';

  @override
  String get commonNotNow => 'Nu acum';

  @override
  String get commonLoading => 'Se încarcă';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Coperta nu a putut fi actualizată. Încearcă din nou.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement =>
      'Coperta a fost actualizată';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Publici fără acreditările de conținut?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Nu am putut adăuga acreditările de conținut la acest videoclip. Regenerează pentru a încerca din nou sau publică-l așa cum este.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Acreditările de conținut necesită o conexiune la internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Serviciul de acreditări de conținut nu a răspuns. Nu e vina conexiunii tale.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Regenerează';

  @override
  String get videoMetadataC2paMissingSkip => 'Omite';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Fără acreditări de conținut în această versiune';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Această versiune Divine nu poate include acreditări de conținut în videoclipurile tale. Le poți publica totuși ca de obicei.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Instalează Divine din Zapstore sau Google Play ca să adaugi acreditări de conținut.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Instalează Divine din App Store ca să adaugi acreditări de conținut.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animația nu s-a descărcat';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Nu am putut descărca animația pentru $names. Încearcă din nou sau continuă cu versiunea statică.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Folosește versiunea statică';

  @override
  String get videoMetadataLooksMissingTitle => 'Efectul nu s-a descărcat';

  @override
  String get videoMetadataLooksMissingBody =>
      'Nu am putut descărca un efect din acest videoclip. Încearcă din nou sau continuă fără el.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Continuă fără efect';

  @override
  String get videoMetadataGenerationFailed => 'Generarea a eșuat';

  @override
  String get videoMetadataTags => 'Etichete';

  @override
  String get videoMetadataExpiration => 'Expirare';

  @override
  String get videoMetadataExpirationNotExpire => 'Nu expiră';

  @override
  String get videoMetadataExpirationOneDay => '1 zi';

  @override
  String get videoMetadataExpirationOneWeek => '1 săptămână';

  @override
  String get videoMetadataExpirationOneMonth => '1 lună';

  @override
  String get videoMetadataExpirationOneYear => '1 an';

  @override
  String get videoMetadataExpirationOneDecade => '1 deceniu';

  @override
  String get videoMetadataContentWarnings => 'Avertismente de conținut';

  @override
  String get videoEditorStickers => 'Stickere';

  @override
  String get trendingTitle => 'În tendințe';

  @override
  String get libraryDeleteConfirm => 'Șterge';

  @override
  String get libraryWebUnavailableHeadline =>
      'Biblioteca e în aplicația mobilă';

  @override
  String get libraryWebUnavailableDescription =>
      'Ciornele și clipurile sunt pe dispozitivul tău — deschide Divine pe telefon ca să le gestionezi.';

  @override
  String get librarySeriesGuideTitle => 'Cum funcționează seriile';

  @override
  String get librarySeriesIntro =>
      'O serie reunește videoclipuri de-ale tale pe care lumea le poate urmări în ordine.';

  @override
  String get librarySeriesVisibility =>
      'Numele și descrierea seriei tale sunt publice chiar înainte să adaugi primul episod.';

  @override
  String get librarySeriesAddHelp =>
      'Alege videoclipurile pe care le-ai publicat deja în ordinea în care vrei să fie redate. Dacă muți un videoclip în altă serie, acesta dispare din prima.';

  @override
  String get librarySeriesPostHelp =>
      'Alege o serie în „Detalii postare”. O ciornă devine episod doar când o publici.';

  @override
  String get librarySeriesManageHelp =>
      'Atinge o serie ca să-i editezi detaliile. Dacă scoți un episod dintr-o serie, videoclipul rămâne pe profilul tău.';

  @override
  String get librarySeriesOrderHelp =>
      'Trage de cele șase puncte de lângă un episod ca să-l muți, apoi atinge bifa ca să salvezi modificările. Primul videoclip este episodul 1.';

  @override
  String get librarySeriesSignIn =>
      'Autentifică-te ca să creezi și să gestionezi serii.';

  @override
  String get librarySeriesEdit => 'Editează seria';

  @override
  String get libraryNoDraftsForSeries => 'Nu ai ciorne pe care să le adaugi';

  @override
  String get librarySeriesAddDrafts => 'Adaugă ciorne';

  @override
  String get libraryTabDrafts => 'Ciorne';

  @override
  String get libraryTabClips => 'Clipuri';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'De la alții';

  @override
  String get libraryScheduledSectionTitle => 'Programate';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Iese $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Așteaptă serverul';

  @override
  String get libraryScheduledBadgeFailed => 'Nu a ieșit';

  @override
  String get libraryScheduledBadgeUploading => 'Se încarcă';

  @override
  String get libraryScheduledRemoteTitle => 'Programat pe alt dispozitiv';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Mai multe acțiuni pentru $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Schimbă ora';

  @override
  String get libraryScheduledActionPublishNow => 'Publică acum';

  @override
  String get libraryScheduledActionRetry => 'Încearcă din nou';

  @override
  String get libraryScheduledActionCancel => 'Anulează postarea';

  @override
  String get libraryScheduledCancelTitle => 'Anulezi postarea asta?';

  @override
  String get libraryScheduledCancelMessage =>
      'Se întoarce în ciorne. Nu se publică nimic.';

  @override
  String get libraryScheduledCancelConfirm => 'Da, anuleaz-o';

  @override
  String get libraryScheduledCancelKeep => 'Păstreaz-o';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Anulată. E înapoi în ciorne.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Mutată la noua oră.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Publicată.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Încercăm din nou.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Prea târziu — aia a ieșit deja.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Nu am ajuns la releu. Încearcă din nou în scurt timp.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Nu a mers. Încearcă din nou.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Șterge clipurile selectate';

  @override
  String get libraryCloseSemanticLabel => 'Închide biblioteca';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Oprește selectarea clipurilor';

  @override
  String get librarySelectClipsSemanticLabel => 'Selectează clipuri';

  @override
  String get libraryGridSizeLabel => 'Dimensiunea grilei';

  @override
  String get libraryDisplayOptionsLabel => 'Sortare și dimensiunea grilei';

  @override
  String get libraryMoreActionsSemanticLabel =>
      'Mai multe acțiuni în bibliotecă';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de coloane',
      few: '$count coloane',
      one: '1 coloană',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Selectează';

  @override
  String get librarySortNewestCreation => 'Cele mai noi create';

  @override
  String get librarySortOldestCreation => 'Cele mai vechi create';

  @override
  String get librarySortLongestClip => 'Cel mai lung clip';

  @override
  String get librarySortShortestClip => 'Cel mai scurt clip';

  @override
  String get librarySortSquareFirst => 'Pătratele mai întâi';

  @override
  String get librarySortVerticalFirst => 'Verticalele mai întâi';

  @override
  String get libraryDeleteClipsWarning => 'Nu se poate anula.';

  @override
  String get libraryPreparingVideo => 'Se pregătește videoclipul...';

  @override
  String libraryCreateVideo(int count) {
    return 'Creează video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipuri',
      one: '1 clip',
    );
    return '$_temp0 salvate în $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount salvate, $failureCount eșuate';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Nu s-a putut salva în $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Permisiune refuzată pentru $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Adaugă clipuri din galeria ta';

  @override
  String get libraryGalleryImportExplainerTitle => 'Adu-ți clipurile înapoi';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Poți aduce înapoi doar clipurile filmate cu camera Divine. Mai întâi verificăm fiecare clip cu C2PA, ca să nu ajungă altceva printre clipurile tale.';

  @override
  String get libraryGalleryImportExplainerButton => 'Alege clipuri';

  @override
  String get libraryGalleryImportTitle => 'Adaugă din galerie';

  @override
  String get libraryGalleryImportItemWaiting => 'În așteptare…';

  @override
  String get libraryGalleryImportItemChecking => 'Se verifică…';

  @override
  String get libraryGalleryImportItemAdded => 'Adăugat la clipurile tale';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Este deja în clipurile tale';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Nu am putut confirma că a fost filmat cu Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Nu se poate verifica acum. Încearcă din nou mai târziu.';

  @override
  String get libraryGalleryImportDone => 'Gata';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Salvează clipurile selectate în galeria ta';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count de clipuri au fost salvate fără dovada lor, așa că nu se pot întoarce printre clipurile tale.',
      few:
          '$count clipuri au fost salvate fără dovada lor, așa că nu se pot întoarce printre clipurile tale.',
      one: '1 clip a fost salvat fără dovada lui, așa că nu se poate întoarce printre clipurile tale.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Detalii';

  @override
  String get libraryGallerySaveWarningTitle => 'Salvate fără dovadă';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Din galeria ta se pot întoarce doar clipurile cu dovada că au fost filmate cu Divine. Copiile acestor clipuri au fost salvate fără ea.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Dovada nu a putut fi adăugată acum, poate pentru că erai offline. Încearcă din nou ca să salvezi o copie cu dovadă.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Clipurile stop-motion sunt făcute din fotografii, care nu pot purta o dovadă.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Această versiune de Divine nu poate adăuga dovezi clipurilor.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Acest clip nu are dovadă, iar Divine nu o mai poate adăuga ulterior.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Salvat cu dovada lui';

  @override
  String get libraryGallerySaveSigning => 'Se adaugă dovada la clipurile tale…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Se salvează clipul $current din $total…',
      few: 'Se salvează clipul $current din $total…',
      one: 'Se salvează clipul tău…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipuri șterse',
      one: '1 clip șters',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Anulează';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Se șterge automat în $daysLeft zile',
      one: 'Se șterge automat mâine',
      zero: 'Se șterge automat azi',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Nu s-au putut încărca ciornele';

  @override
  String get libraryCouldNotLoadClips => 'Nu s-au putut încărca clipurile';

  @override
  String get libraryOpenErrorDescription =>
      'Ceva nu a mers la deschiderea bibliotecii. Poți încerca din nou.';

  @override
  String get libraryNoDraftsYetTitle => 'Încă nu ai ciorne';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Videoclipurile salvate ca ciornă apar aici';

  @override
  String get libraryNoSavedClipsTitle => 'Încă nu ai clipuri salvate';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Aici vor apărea clipurile altor persoane pe care le salvezi.';

  @override
  String get libraryNoClipsYetTitle => 'Încă nu ai clipuri';

  @override
  String get libraryNoClipsYetSubtitle => 'Clipurile înregistrate apar aici';

  @override
  String get libraryDraftDeletedSnackbar => 'Ciornă ștearsă';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Nu s-a putut șterge ciorna';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Ciornă duplicată';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Nu s-a putut duplica ciorna';

  @override
  String get libraryDraftInProgressBadge => 'În lucru';

  @override
  String get libraryDraftActionPost => 'Publică';

  @override
  String get libraryDraftActionEdit => 'Editează';

  @override
  String get libraryDraftActionDuplicate => 'Duplică';

  @override
  String get libraryDraftActionConvertToClip => 'Transformă în clip';

  @override
  String get libraryDraftConvertingToClip => 'Se transformă în clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Ciorna a fost transformată în clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Nu s-a putut transforma ciorna';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Textul și stickerele din această ciornă nu au putut fi pregătite. Deschide-o în editor, apoi încearcă din nou.';

  @override
  String get libraryDraftActionShare => 'Distribuie ciorna';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Trimiți o ciornă editabilă către $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Trimiți clipurile originale și istoricul editărilor. Cine le primește poate vedea ce ai tăiat, își poate edita copia, o poate publica sau ți-o poate trimite înapoi.';

  @override
  String get libraryDraftShareFailed => 'Ciorna nu a putut fi trimisă.';

  @override
  String get libraryDraftShareTooLarge =>
      'Ciorna este prea mare pentru a fi trimisă.';

  @override
  String get dmSharedDraft => 'Ciornă distribuită';

  @override
  String get dmOpenDraft => 'Importă și editează';

  @override
  String get dmDraftImportFailed => 'Ciorna nu a putut fi importată.';

  @override
  String get libraryDraftSent => 'Ciornă trimisă';

  @override
  String get libraryDraftActionDelete => 'Șterge ciorna';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (copie $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Șterge ciorna';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Ștergi „$title”?';
  }

  @override
  String get libraryDeleteClipTitle => 'Șterge clipul';

  @override
  String get libraryDeleteClipMessage => 'Ștergi acest clip?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Clipul ajunge mai întâi în coș, așa că îl poți restaura în continuare.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Înregistrează un video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Clip video, $duration secunde';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Arhivat. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Încă nu e în galeria ta. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'În galeria ta fără acreditări de conținut. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Clip stop-motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Selectat, numărul $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Neselectat';

  @override
  String get videoClipSemanticHintDisabled => 'Dezactivat';

  @override
  String get videoClipSemanticHintSelect => 'Atinge pentru a selecta';

  @override
  String get videoClipSemanticHintDeselect => 'Atinge pentru a deselecta';

  @override
  String get videoClipSemanticHintPreview => 'Atinge pentru previzualizare';

  @override
  String get routerInvalidCreator => 'Creator invalid';

  @override
  String get routerInvalidHashtagRoute => 'Rută hashtag invalidă';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Nu s-au putut încărca videoclipurile';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Niciun videoclip în această categorie';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Opțiuni de sortare a categoriei';

  @override
  String get categoryGallerySortHot => 'În tendințe';

  @override
  String get categoryGallerySortNew => 'Noi';

  @override
  String get categoryGallerySortClassic => 'Clasic';

  @override
  String get categoryGallerySortForYou => 'Pentru tine';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Nu s-au putut încărca categoriile';

  @override
  String get categoriesNoCategoriesAvailable => 'Nicio categorie disponibilă';

  @override
  String get notificationsEmptyTitle => 'Încă nicio activitate';

  @override
  String get notificationsEmptySubtitle =>
      'Când oamenii interacționează cu conținutul tău, vei vedea asta aici';

  @override
  String get appsPermissionsTitle => 'Permisiuni de integrare';

  @override
  String get appsPermissionsRevoke => 'Revocă';

  @override
  String get appsPermissionsEmptyTitle =>
      'Nicio permisiune de integrare salvată';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Integrările aprobate vor apărea aici după ce memorezi o aprobare de acces.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName cere aprobarea ta';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Această aplicație cere acces prin sandbox-ul verificat de Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Origine';

  @override
  String get nostrAppPermissionMethod => 'Metodă';

  @override
  String get nostrAppPermissionCapability => 'Capabilitate';

  @override
  String get nostrAppPermissionEventKind => 'Tip de eveniment';

  @override
  String get nostrAppPermissionAllow => 'Permite';

  @override
  String get appsDetailDefaultTitle => 'Aplicație integrată';

  @override
  String get appsDetailNotFoundTitle => 'Integrare negăsită';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Această integrare aprobată nu mai este disponibilă în Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Cum funcționează';

  @override
  String get appsDetailHowItWorksBody =>
      'Aceasta este o aplicație terță aprobată care rulează în Divine. Divine acordă doar capabilități verificate pentru această integrare și blochează navigarea în afara originilor aprobate.';

  @override
  String get appsDetailAboutTitle => 'Despre';

  @override
  String get appsDetailPrimaryOriginTitle => 'Origine principală';

  @override
  String get appsDetailApprovedOriginsTitle => 'Origini aprobate';

  @override
  String get appsDetailCapabilitiesTitle => 'Capabilități disponibile';

  @override
  String get appsDetailAskBeforeTitle => 'Întreabă înainte de';

  @override
  String get appsDetailOpenButton => 'Deschide integrarea';

  @override
  String get appsDetailNoneDeclared => 'Nimic declarat încă';

  @override
  String get appsDirectoryTitle => 'Aplicații integrate';

  @override
  String get appsDirectoryIntroTitle => 'Aplicații terțe aprobate';

  @override
  String get appsDirectoryIntroBody =>
      'Aplicații terțe aprobate care rulează în Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'Nu am putut încărca aplicațiile integrate';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Trage ca să încerci din nou integrările aprobate.';

  @override
  String get appsDirectoryEmptyTitle => 'Încă nicio integrare aprobată';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Aplicațiile terțe aprobate vor apărea aici pe măsură ce Divine le adaugă.';

  @override
  String get appsDirectoryRefresh => 'Reîmprospătează';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Aplicațiile integrate rulează în Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Integrările aprobate sunt disponibile deocamdată doar pe mobil.';

  @override
  String get appsSandboxUnavailableTitle => 'Integrare indisponibilă';

  @override
  String get appsSandboxUnavailableBody =>
      'Deschide integrările aprobate din fila Aplicații integrate ca Divine să poată aplica politica de acces corectă.';

  @override
  String get appsSandboxLoadingTitle => 'Se încarcă integrarea';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Se verifică integrarea aprobată înainte de lansare.';

  @override
  String get appsSandboxBlockedTitle => 'Blocat pentru siguranță';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Această integrare a încercat să-și părăsească originea aprobată.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Linkul către postare a fost copiat în clipboard';

  @override
  String get shareCopiedEventJson =>
      'JSON-ul evenimentului Nostr a fost copiat în clipboard';

  @override
  String get shareCopiedEventId =>
      'ID-ul evenimentului Nostr a fost copiat în clipboard';

  @override
  String get authHeroTaglineAuthentic => 'Momente autentice.';

  @override
  String get authHeroTaglineHuman => 'Creativitate umană.';

  @override
  String get keyImportFailedToImport =>
      'Nu am putut importa cheia sau conecta bunkerul';

  @override
  String get keyImportInvalidBunkerUrl => 'URL de bunker invalid';

  @override
  String get keyImportInvalidFormat =>
      'Format invalid. Folosește nsec..., hex, ncryptsec1... sau bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Format nsec invalid. Trebuie să aibă 63 de caractere';

  @override
  String get keyImportKeyFieldLabel => 'Cheie privată sau URL de bunker';

  @override
  String get keyImportKeyRequired =>
      'Te rugăm să introduci cheia privată sau URL-ul de bunker';

  @override
  String get keyImportPasswordRequired =>
      'Te rugăm să introduci parola pentru această cheie criptată';

  @override
  String get keyImportSecurityWarningBody =>
      'Nu-ți împărtăși niciodată cheia privată cu nimeni. Această cheie oferă acces complet la identitatea ta Nostr.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Păstrează-ți cheia privată în siguranță!';

  @override
  String get keyImportSubtitle =>
      'Importă-ți identitatea Nostr existentă folosind cheia privată sau un URL de bunker.';

  @override
  String get keyImportTitle => 'Importă-ți\nidentitatea Nostr';

  @override
  String get commentAuthorYouIndicator => 'Tu';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Vezi profilul lui $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Șterge comentariul';

  @override
  String get commentOptionsEditSemanticLabel => 'Editează comentariul';

  @override
  String get commentOptionsFlagContentLabel => 'Semnalează conținutul';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'Semnalează acest conținut';

  @override
  String get commentOptionsTitle => 'Opțiuni';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Încă lucrăm la importarea comentariilor vechi din arhivă. Nu sunt gata încă.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Se editează';

  @override
  String get commentsInputSemanticHint => 'Adaugă un comentariu';

  @override
  String get commentsInputSemanticHintEdit => 'Editează comentariul';

  @override
  String get commentsInputSemanticHintReply => 'Adaugă un răspuns';

  @override
  String get commentsInputSemanticLabel => 'Câmp de comentariu';

  @override
  String get commentsInputSemanticLabelEdit => 'Câmp de editare';

  @override
  String get commentsInputSemanticLabelReply => 'Câmp de răspuns';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Vezi profilul lui $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Arhiva Clasice se încarcă';

  @override
  String get classicsEmptyTitle => 'Nu s-au găsit Clasice';

  @override
  String get classicsErrorTitle => 'Nu am putut încărca Clasicele';

  @override
  String get classicsUnavailableDescription =>
      'Clasicele sunt disponibile doar când ești conectat la relay-uri Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Comută la un relay cu Funnelcake activat în Setări ca să accesezi arhiva Clasice.';

  @override
  String get classicsUnavailableTitle => 'Clasice indisponibile';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Fii primul care postează un videoclip cu acest hashtag!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Niciun videoclip găsit pentru #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Poate dura câteva momente';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Se încarcă videoclipuri despre #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Adaugă hashtaguri... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Revino mai târziu pentru conținut nou';

  @override
  String get newDivinersTabEmptyTitle => 'Niciun videoclip în Diviners noi';

  @override
  String get latestVideosTabEmptyTitle => 'Niciun videoclip în Recente';

  @override
  String get popularVideosContextTitle => 'Videoclipuri populare';

  @override
  String get popularVideosEmptySubtitle =>
      'Revino mai târziu pentru conținut nou';

  @override
  String get popularVideosEmptyTitle =>
      'Niciun videoclip în Videoclipuri populare';

  @override
  String get popularVideosErrorTitle =>
      'Nu am putut încărca videoclipurile în trend';

  @override
  String get popularVideosFeedSourceLabel => 'Sursa feedului Populare';

  @override
  String get trendingHashtagsLoading => 'Se încarcă hashtagurile...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Vezi videoclipuri etichetate cu $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Autorul videoclipului: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Descrierea videoclipului: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Viziunea Divine este să-ți ofere o adevărată alegere algoritmică. În loc să fii blocat într-un singur algoritm de tip cutie neagră, vei putea alege dintre mai multe abordări de recomandare:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Cronologie în ordinea timpului de la creatorii pe care îi urmărești';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Asta îți dă ție controlul asupra atenției tale, în loc să-l lase pe seama platformei. Ar trebui să știi cum îți este curat feedul și să ai puterea de a-l schimba oricând vrei.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Feeduri personalizate create de comunitate pentru subiecte ca muzică, comedie sau artă';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Feed „Pentru tine” personalizat';

  @override
  String get forYouAlgorithmChoiceTitle => 'Algoritmul tău, alegerea ta';

  @override
  String get forYouAlgorithmChoiceTrending => 'Conținut în trend și popular';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Semnal puternic — ai fost destul de implicat cât să răspunzi';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine e atent la modul în care interacționezi cu conținutul ca să înțeleagă ce îți place. De fiecare dată când vizionezi un videoclip, îi dai o reacție, lași un comentariu sau îl redistribui, sistemul ia notă.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Cum funcționează';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Acțiuni diferite semnalează niveluri diferite de interes:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Dacă nu ți-ai construit încă un istoric de vizionare, îți arătăm un amestec de ce este popular și în trend acum, alături de încărcări recente. Asta îți oferă un punct de plecare grozav pentru explorare.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Pe măsură ce vizionezi, apreciezi și interacționezi cu conținut, recomandările devin treptat mai personalizate. În timp, feedul tău Pentru tine scoate la iveală videoclipuri de la creatori pe care poate nu i-ai fi descoperit niciodată de unul singur.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Nou pe Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Construim un sistem deschis în care dezvoltatorii își pot implementa propriii algoritmi, iar tu poți alege pe care să-i folosești — sau poți renunța complet.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open source și transparent';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Semnal mediu — o modalitate rapidă de a arăta apreciere';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reacții';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Cel mai puternic semnal — partajarea cu urmăritorii tăi este o susținere puternică';

  @override
  String get forYouAlgorithmSubtitle =>
      'Susținut de Gorse, un motor de recomandare open source';

  @override
  String get forYouAlgorithmTitle => 'Algoritmul Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Semnal ușor — indică un interes de bază';

  @override
  String get forYouEmptyDescription =>
      'Vizionează și apreciază câteva videoclipuri ca să primești recomandări personalizate.';

  @override
  String get forYouEmptyTitle => 'Încă nicio recomandare';

  @override
  String get forYouErrorTitle => 'Nu am putut încărca recomandările';

  @override
  String get forYouUnavailableDescription =>
      'Recomandările personalizate necesită conexiune la Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Pentru tine indisponibil';

  @override
  String get inboxConversationOptionsLabel => 'Opțiuni';

  @override
  String get inboxConversationViewProfileButton => 'Vezi profilul';

  @override
  String get inboxMessageRequestsEmpty => 'Nicio cerere de mesaj';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cereri de mesaj, $count de cereri necitite',
      few: 'Cereri de mesaj, $count cereri necitite',
      one: 'Cereri de mesaj, $count cerere necitită',
      zero: 'Cereri de mesaj',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Cereri de mesaj';

  @override
  String get inboxMessagesTab => 'Mesaje';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Cerere de mesaj de la $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'A trimis o cerere de mesaj';

  @override
  String get inboxRequestsMarkAllRead => 'Marchează toate cererile ca citite';

  @override
  String get inboxRequestsRemoveAll => 'Elimină toate cererile';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Refuză și elimină';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Cererea lui $displayName a fost refuzată';
  }

  @override
  String get messageRequestLoadFailed => 'Nu am putut încărca această cerere.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count urmăritori';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count videoclipuri';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de mesaje',
      few: '$count mesaje',
      one: '1 mesaj',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Vezi mesajele';

  @override
  String get messageRequestViewProfileButton => 'Vezi profilul';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName vrea să-ți trimită un mesaj, a trimis $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Acest grup vrea să-ți trimită un mesaj, au trimis $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'În acest grup';

  @override
  String get deleteAccountAccountChanged =>
      'Ai schimbat contul, așa că nimic nu a fost șters. Redeschide ștergerea pentru contul pe care vrei să-l elimini.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Pentru a confirma, scrie:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Pentru a confirma, scrie numele tău de utilizator:';

  @override
  String get deleteAccountConfirmationHint => 'Scrie DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Scrie numele tău de utilizator';

  @override
  String get deleteAccountDeleteAllContentButton => 'Șterge tot conținutul';

  @override
  String get accountDeletionRecoveryTitle =>
      'Contul tău este în curs de ștergere';

  @override
  String get accountDeletionRecoveryBody =>
      'Nu am putut finaliza ștergerea contului tău. Numele tău de utilizator îți este rezervat și încă poate fi recuperat.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername =>
      'Recuperează-mi numele de utilizator';

  @override
  String get accountDeletionProcessingBody =>
      'Ștergerea contului tău poate dura până la o zi. Poți închide aplicația sau poți folosi alt cont până terminăm.';

  @override
  String get accountDeletionOverdueBody =>
      'Ștergerea contului tău durează mai mult decât ar trebui. Contactează asistența și o vom finaliza.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Ștergerea altui cont este încă în curs de procesare pe acest dispozitiv. Așteaptă să se termine înainte de a șterge acest cont.';

  @override
  String get accountDeletionCancellingBody =>
      'Anulăm ștergerea ta. Verifică din nou înainte să părăsești acest ecran.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Nu am putut încă recupera numele tău de utilizator. Verifică conexiunea și încearcă din nou.';

  @override
  String get accountDeletionUsernameRestored =>
      'Numele tău de utilizator a fost recuperat. Contul tău nu a fost șters.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Nu am putut verifica starea ștergerii. Verifică conexiunea și încearcă din nou.';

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
      'Ștergerea contului nu este disponibilă momentan. Nu s-a șters nimic.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Nu am putut finaliza ștergerea contului tău. Încearcă din nou.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Confirmare finală';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Cereri de ștergere trimise, dar cheile tale s-ar putea să nu fi fost eliminate complet de pe acest dispozitiv. Mergi la Setări → Chei Nostr → Elimină cheile ca să reîncerci.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Cereri de ștergere trimise și ai fost deconectat, dar unele date locale nu au putut fi eliminate de pe acest dispozitiv.';

  @override
  String get deleteAccountPreparingDeletion => 'Se pregătește ștergerea...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total evenimente';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Asta elimină autentificarea locală pentru acest cont de pe acest dispozitiv. Nu îți va șterge contul Divine sau identitatea Nostr.\n\nCiornele și clipurile tale rămân salvate pe acest dispozitiv pentru acest cont. Dacă acesta este ultimul tău cont local, vei reveni la ecranul de autentificare.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Elimină de pe dispozitiv';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Elimini acest cont de pe acest dispozitiv?';

  @override
  String get deleteAccountReauthRequired =>
      'Conectează-te din nou ca să-ți ștergi contul. Nu a fost șters încă nimic.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Cererile de ștergere pentru postările tale au fost trimise, dar nu am putut finaliza ștergerea contului tău. Încearcă din nou în scurt timp.';

  @override
  String get deleteAccountSuccess =>
      'Contul tău Divine a fost șters. Au fost trimise cereri de ștergere pentru postările tale Nostr, dar unele relee, aplicații client sau memorii cache pot păstra copii.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Ștergerea contului a fost solicitată. Ștergerea unor postări existente nu a putut fi confirmată individual.';

  @override
  String get deleteAccountWarningBody =>
      'Aceasta trimite cereri de ștergere pentru contul și conținutul tău, șterge contul tău Divine când e posibil și te deconectează pe acest dispozitiv. Unele relay-uri, clienți și indexuri de căutare pot păstra copii. Alte dispozitive conectate rămân active până când elimini cheile de pe ele. Ciornele și clipurile salvate pe acest dispozitiv pentru acest cont vor fi șterse.';

  @override
  String get findPeopleNoContacts =>
      'Niciun contact găsit.\nÎncepe să urmărești oameni ca să-i vezi aici.';

  @override
  String get geoBlockedCityLabel => 'Oraș';

  @override
  String get geoBlockedCountryLabel => 'Țară';

  @override
  String get geoBlockedDefaultReason =>
      'Acest serviciu nu este disponibil în regiunea ta din cauza reglementărilor locale.';

  @override
  String get geoBlockedLegalNotice =>
      'Îți respectăm legile și reglementările locale. Această restricție se bazează pe locația adresei tale IP.';

  @override
  String get geoBlockedRegionLabel => 'Regiune';

  @override
  String get geoBlockedTitle => 'Serviciu indisponibil';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Se reîncearcă încărcarea…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Salvează în ciorne';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Salvat în ciorne';

  @override
  String get uploadFailureSheetTitle => 'Încărcarea a eșuat';

  @override
  String get uploadFailureSheetTryAgainButton => 'Încearcă din nou';

  @override
  String get videoEditorAudioImportAudio => 'Importă audio';

  @override
  String get videoEditorAudioImportFailed => 'Importul audio a eșuat.';

  @override
  String get publishErrorNotSignedIn =>
      'Autentifică-te ca să publici videoclipuri.';

  @override
  String get publishErrorNoRetry => 'Nu există nicio încărcare de reîncercat.';

  @override
  String get publishErrorNoInternet =>
      'Nu există conexiune la internet. Verifică Wi-Fi-ul sau datele mobile și încearcă din nou.';

  @override
  String get publishErrorServerUnreachable =>
      'Nu am putut accesa serverul. Încearcă din nou într-o clipă.';

  @override
  String get publishErrorTimeout =>
      'Încărcarea a expirat. Încearcă o conexiune mai bună sau un videoclip mai mic.';

  @override
  String get publishErrorTls =>
      'Conexiunea securizată a eșuat. Verifică-ți rețeaua — Wi-Fi-ul public poate bloca încărcările.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Serverul media ($serverName) nu este disponibil. Poți alege altul în setări.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Fișierul video este prea mare pentru server. Încearcă să-l scurtezi sau să reduci calitatea.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Serverul media ($serverName) a avut o eroare internă. Poți alege altul în setări.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Serverul media ($serverName) este temporar indisponibil. Încearcă din nou în scurt timp sau alege altul în setări.';
  }

  @override
  String get publishErrorForbidden =>
      'Nu ai permisiunea de a încărca pe acest server.';

  @override
  String get publishErrorFileNotFound =>
      'Fișierul video nu a putut fi găsit. Poate a fost șters. Înregistrează din nou și încearcă iar.';

  @override
  String get publishErrorLowStorage =>
      'Nu ai destul spațiu de stocare pe dispozitiv. Eliberează niște spațiu și încearcă din nou.';

  @override
  String get publishErrorThumbnailFailed =>
      'Videoclipul s-a încărcat, dar miniatura nu a putut fi pregătită. Încearcă din nou.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Videoclipul s-a încărcat, dar postarea nu a putut fi publicată. Verifică-ți setările relay-urilor și încearcă din nou.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Videoclipul s-a încărcat, dar sunetul lui nu este permis pentru reutilizare. Alege alt sunet ca să postezi.';

  @override
  String get publishErrorInterrupted =>
      'Această încărcare a fost întreruptă. Vrei să încerci din nou?';

  @override
  String get publishErrorAccountChanged =>
      'Acest videoclip aparține altui cont. Comută înapoi la acel cont ca să îl postezi.';

  @override
  String get publishErrorScheduleRejected =>
      'Releul nu a putut păstra postarea pentru mai târziu. Alege altă oră sau publică acum.';

  @override
  String get publishErrorGeneric => 'Ceva nu a mers bine. Încearcă din nou.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Episodul acesta e publicat, dar nu e încă în seria ta. Încearcă din nou ca să-l adaugi.';

  @override
  String get publishErrorRateLimited =>
      'Prea multe încărcări chiar acum. Așteaptă o clipă și încearcă din nou.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Sesiunea de încărcare a expirat. Încearcă din nou.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine nu are permisiunea de a încărca. Verifică permisiunile aplicației în setări și încearcă din nou.';

  @override
  String get publishErrorOutOfMemory =>
      'Dispozitivul are puțină memorie disponibilă. Închide câteva aplicații și încearcă din nou.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Textul și stickerele din această schiță nu au putut fi pregătite. Deschide-o în editor, apoi postează din nou.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Contul tău nu poate posta un sticker cu întrebare, pentru că răspunsurile vin ca mesaje private. Elimină-l, apoi postează din nou.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Contul tău nu poate posta un sticker de eveniment. Elimină-l, apoi postează din nou.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Dispozitivul tău nu poate exporta atâtea clipuri desprinse deodată. Pune câteva înapoi pe cronologie și încearcă din nou.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Dispozitivul tău nu poate exporta atâtea clipuri desprinse deodată. Deschide schița în editor, pune câteva înapoi pe cronologie, apoi postează din nou.';

  @override
  String get publishErrorUnknownServer => 'Server necunoscut';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtru: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Niciun rezultat găsit pentru „$query”';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Vezi videoclipuri etichetate cu $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Sunet: $soundName de $creatorName. Atinge ca să vezi detaliile sunetului.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Sunet original de $creatorName. Atinge ca să folosești acest sunet.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Sunet: $soundName de $creatorName. Atinge ca să vezi detaliile.';
  }

  @override
  String get soundDetailLoadError =>
      'Nu am putut încărca sunetul. Încearcă din nou.';

  @override
  String get soundDetailNotFoundMessage => 'Acest sunet nu a putut fi găsit';

  @override
  String get soundDetailNotFoundTitle => 'Sunet negăsit';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count bucle';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Sunetul din acest videoclip nu este disponibil separat.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Sunet original - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Persoana asta a postat un Vine original pe care Divine l-a găsit în arhivă. Nu e o insignă de verificare a contului.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Bifa de profil';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine dă bifa asta conturilor echipei. E separat de NIP-05, de linkurile de cont verificate și de statutul OG Viner.';

  @override
  String get unfollowConfirmButton => 'Nu mai urmări';

  @override
  String get videoClipSaveFailed => 'Nu am putut salva clipul';

  @override
  String videoClipSaveTo(String destination) {
    return 'Salvează în $destination';
  }

  @override
  String get videoClipDelete => 'Șterge clipul';

  @override
  String get bugReportSendReport => 'Trimite raportul';

  @override
  String get supportSubjectRequiredLabel => 'Subiect *';

  @override
  String get supportPublicSubmissionTitle => 'Postare publică pe GitHub';

  @override
  String get supportPublicSubmissionMessage =>
      'Ce scrii aici, împreună cu informații de bază despre dispozitiv, precum modelul telefonului și versiunea aplicației, va fi publicat pe GitHub, ca echipa să poată lucra la probleme în depozitele noastre publice. Contul tău și jurnalele de diagnosticare ale aplicației rămân private, la echipa noastră de asistență. Nu include nimic din ce nu vrei să fie public.';

  @override
  String get supportRequiredHelper => 'Obligatoriu';

  @override
  String get supportFieldLimitReached =>
      'Aceasta e lungimea maximă. Ce depășește nu a fost adăugat.';

  @override
  String get bugReportSubjectHint => 'Scurt rezumat al problemei';

  @override
  String get bugReportDescriptionRequiredLabel => 'Ce s-a întâmplat? *';

  @override
  String get bugReportDescriptionHint =>
      'Descrie problema pe care ai întâlnit-o';

  @override
  String get bugReportStepsLabel => 'Pași pentru reproducere';

  @override
  String get bugReportStepsHint =>
      '1. Mergi la...\n2. Apasă pe...\n3. Vezi eroarea';

  @override
  String get bugReportExpectedBehaviorLabel => 'Comportament așteptat';

  @override
  String get bugReportExpectedBehaviorHint =>
      'Ce ar fi trebuit să se întâmple în schimb?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Informațiile despre dispozitiv și jurnalele vor fi incluse automat.';

  @override
  String get bugReportProfileHoldTip =>
      'Scurtătură: când bara de jos este vizibilă, ține apăsată poza ta de profil ca să raportezi un bug din orice ecran.';

  @override
  String get bugReportSuccessMessage =>
      'Mulțumim! Am primit raportul tău și îl vom folosi ca să facem Divine mai bun.';

  @override
  String get bugReportAttachImages => 'Atașează imagini';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count din $max imagini selectate';
  }

  @override
  String get bugReportRemoveImage => 'Elimină imaginea';

  @override
  String get bugReportUploadFailed =>
      'Nu am putut încărca imaginea selectată. Încearcă din nou sau trimite raportul fără ea.';

  @override
  String get bugReportSendFailed =>
      'Trimiterea raportului de bug a eșuat. Încearcă din nou mai târziu.';

  @override
  String get featureRequestSendRequest => 'Trimite cererea';

  @override
  String get featureRequestSubjectHint => 'Scurt rezumat al ideii tale';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Ce ți-ar plăcea? *';

  @override
  String get featureRequestDescriptionHint => 'Descrie funcția pe care o vrei';

  @override
  String get featureRequestUsefulnessLabel => 'Cum ar fi utilă?';

  @override
  String get featureRequestUsefulnessHint =>
      'Explică beneficiul pe care l-ar aduce această funcție';

  @override
  String get featureRequestWhenLabel => 'Când ai folosi-o?';

  @override
  String get featureRequestWhenHint => 'Descrie situațiile în care te-ar ajuta';

  @override
  String get featureRequestSuccessMessage =>
      'Mulțumim! Am primit cererea ta de funcție și o vom analiza.';

  @override
  String get featureRequestSendFailed =>
      'Trimiterea cererii de funcție a eșuat. Încearcă din nou mai târziu.';

  @override
  String get notificationFollowBack => 'Urmărește înapoi';

  @override
  String get followingTitle => 'Urmăriți';

  @override
  String followingTitleForName(String displayName) {
    return 'Urmăriții lui $displayName';
  }

  @override
  String get followingFailedToLoadList =>
      'Nu s-a putut încărca lista de urmăriți';

  @override
  String get followingEmptyTitle => 'Încă nu urmărești pe nimeni';

  @override
  String get followersTitle => 'Urmăritori';

  @override
  String followersTitleForName(String displayName) {
    return 'Urmăritorii lui $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Nu s-a putut încărca lista de urmăritori';

  @override
  String get followersEmptyTitle => 'Încă niciun urmăritor';

  @override
  String get followersUpdateFollowFailed =>
      'Actualizarea stării de urmărire a eșuat. Încearcă din nou.';

  @override
  String get followersSortSemanticLabel => 'Sortează urmăritorii';

  @override
  String get followingSortSemanticLabel => 'Sortează urmăriții';

  @override
  String get followSortTitle => 'Sortează după';

  @override
  String get followSortSmart => 'Inteligent';

  @override
  String get followSortNewest => 'Cei mai noi primii';

  @override
  String get followSortOldest => 'Cei mai vechi primii';

  @override
  String get newMessageTitle => 'Mesaj nou';

  @override
  String get newMessageFindPeople => 'Găsește oameni';

  @override
  String get newMessageNoContacts =>
      'Niciun contact găsit.\nUrmărește oameni ca să-i vezi aici.';

  @override
  String get newMessageNoUsersFound => 'Niciun utilizator găsit';

  @override
  String get newMessageNewGroup => 'Grup nou';

  @override
  String get newMessageStartChat => 'Începe conversația';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Acesta e maximul: $count de persoane, cu tot cu tine.',
      few: 'Acesta e maximul: $count persoane, cu tot cu tine.',
      one: 'Acesta e maximul: $count persoană, cu tot cu tine.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Cont indisponibil';

  @override
  String get userNotAvailableBody => 'Acest cont nu e disponibil acum.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Nu s-au putut salva setările. Încearcă din nou.';

  @override
  String get blossomValidServerUrl =>
      'Introdu un URL valid de server (ex.: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Setările Blossom au fost salvate';

  @override
  String get blossomSaveTooltip => 'Salvează';

  @override
  String get blossomAboutTitle => 'Despre Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom e un protocol descentralizat de stocare media care îți permite să încarci videoclipuri pe orice server compatibil. Implicit, videoclipurile se încarcă pe serverul Blossom al Divine. Activează opțiunea de mai jos ca să folosești în schimb un server personalizat.';

  @override
  String get blossomUseCustomServer =>
      'Folosește un server Blossom personalizat';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Videoclipurile vor fi încărcate pe serverul tău Blossom personalizat';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Videoclipurile tale se încarcă în prezent pe serverul Blossom al Divine';

  @override
  String get blossomCustomServerUrl => 'URL server Blossom personalizat';

  @override
  String get blossomCustomServerHelper =>
      'Introdu URL-ul serverului tău Blossom personalizat';

  @override
  String get blossomPopularServers => 'Servere Blossom populare';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL-ul serverului Blossom trebuie să folosească https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Nu s-a putut actualiza setarea de crosspost';

  @override
  String get blueskySignInRequired =>
      'Autentifică-te ca să gestionezi setările Bluesky';

  @override
  String get blueskyPublishVideos => 'Publică videoclipuri pe Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Videoclipurile tale vor fi publicate pe Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Videoclipurile tale nu vor fi publicate pe Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Și videoclipurile tale vechi vor fi postate';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Când activezi asta, Divine va începe să trimită videoclipurile tale mai vechi pe Bluesky, începând cu cele mai vechi, fără să grăbească limita zilnică.';

  @override
  String get blueskyHandle => 'Handle Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Stare';

  @override
  String get blueskyStatusReady => 'Cont creat și gata';

  @override
  String get blueskyStatusPending => 'Crearea contului e în curs...';

  @override
  String get blueskyStatusFailed => 'Crearea contului a eșuat';

  @override
  String get blueskyStatusDisabled => 'Cont dezactivat';

  @override
  String get blueskyStatusNotLinked => 'Niciun cont Bluesky conectat';

  @override
  String get blueskyUsernameRequired =>
      'Configurează un identificator divine.video înainte să publici pe Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publicarea pe Bluesky necesită un identificator revendicat nume.divine.video.';

  @override
  String get blueskyUsernameSyncPending =>
      'Identificatorul tău Divine e revendicat. Îl legăm de Bluesky – încearcă din nou în scurt timp.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Nu am putut verifica identificatorul tău Divine. Încearcă din nou.';

  @override
  String get blueskySetUpHandle => 'Configurează';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Publicarea pe Bluesky e temporar indisponibilă. Încearcă din nou.';

  @override
  String get searchSomethingWentWrong => 'Ceva nu a mers bine';

  @override
  String get searchTryAgain => 'Încearcă din nou';

  @override
  String get searchForLists => 'Caută liste';

  @override
  String get searchFindCuratedVideoLists =>
      'Găsește liste de videoclipuri selectate';

  @override
  String get searchEnterQuery => 'Introdu un termen de căutare';

  @override
  String get searchDiscoverSomethingInteresting => 'Descoperă ceva interesant';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Persoane';

  @override
  String get searchPeopleLoadingLabel =>
      'Se încarcă rezultatele pentru persoane';

  @override
  String get searchTagsSectionHeader => 'Etichete';

  @override
  String get searchTagsLoadingLabel => 'Se încarcă rezultatele pentru etichete';

  @override
  String get searchVideosSectionHeader => 'Videoclipuri';

  @override
  String get searchVideosLoadingLabel =>
      'Se încarcă rezultatele pentru videoclipuri';

  @override
  String get searchVideosSortOptionsLabel => 'Sortează rezultatele video';

  @override
  String get searchVideosSortTrending => 'În trend';

  @override
  String get searchVideosSortLoops => 'Cele mai multe bucle';

  @override
  String get searchVideosSortEngagement => 'Cea mai mare implicare';

  @override
  String get searchVideosSortRecent => 'Recente';

  @override
  String get searchListsSectionHeader => 'Liste';

  @override
  String get searchListsLoadingLabel => 'Se încarcă rezultatele listelor';

  @override
  String get cameraAgeRestriction =>
      'Trebuie să ai cel puțin 16 ani pentru a crea conținut';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Relay-ul bunker trebuie să folosească wss:// (ws:// e permis doar pentru localhost)';

  @override
  String get timeNow => 'acum';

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
    return '${count}z';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}săpt';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}lu';
  }

  @override
  String timeShortYears(int count) {
    return '${count}a';
  }

  @override
  String get timeVerboseNow => 'Acum';

  @override
  String timeAgo(String time) {
    return 'acum $time';
  }

  @override
  String get timeToday => 'Astăzi';

  @override
  String get timeYesterday => 'Ieri';

  @override
  String get timeJustNow => 'chiar acum';

  @override
  String timeMinutesAgo(int count) {
    return 'acum ${count}min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'acum ${count}h';
  }

  @override
  String timeDaysAgo(int count) {
    return 'acum ${count}z';
  }

  @override
  String get draftTimeJustNow => 'Chiar acum';

  @override
  String get contentLabelNudity => 'Nuditate';

  @override
  String get contentLabelSexualContent => 'Conținut sexual';

  @override
  String get contentLabelPornography => 'Pornografie';

  @override
  String get contentLabelGraphicMedia => 'Conținut grafic';

  @override
  String get contentLabelViolence => 'Violență';

  @override
  String get contentLabelSelfHarm => 'Automutilare/Suicid';

  @override
  String get contentLabelDrugUse => 'Consum de droguri';

  @override
  String get contentLabelAlcohol => 'Alcool';

  @override
  String get contentLabelTobacco => 'Tutun/Fumat';

  @override
  String get contentLabelGambling => 'Jocuri de noroc';

  @override
  String get contentLabelProfanity => 'Limbaj vulgar';

  @override
  String get contentLabelHateSpeech => 'Discurs instigator la ură';

  @override
  String get contentLabelHarassment => 'Hărțuire';

  @override
  String get contentLabelFlashingLights => 'Lumini intermitente';

  @override
  String get contentLabelAiGenerated => 'Generat de AI';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Înșelăciune/Fraudă';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Înșelător';

  @override
  String get contentLabelSensitiveContent => 'Conținut sensibil';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName a apreciat videoclipul tău';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName a apreciat un videoclip care te etichetează';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName au apreciat comentariul tău';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName a apreciat comentariul tău';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName a comentat la videoclipul tău';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName a început să te urmărească';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName te-a menționat';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName a redistribuit videoclipul tău';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName a postat un videoclip nou';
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
      other: '$count de vine-uri ale tale',
      few: '$count vine-uri ale tale',
      one: 'vine-ul tău',
    );
    return '$actorName a adăugat $_temp0 în $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName a răspuns la comentariul tău';
  }

  @override
  String get notificationAndConnector => 'și';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'încă $count persoane',
      one: 'încă 1 persoană',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Ai o actualizare nouă';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'Nu am putut încărca comentariile';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Autentifică-te ca să comentezi';

  @override
  String get commentsErrorPostCommentFailed =>
      'Nu am putut publica comentariul';

  @override
  String get commentsErrorPostReplyFailed => 'Nu am putut publica răspunsul';

  @override
  String get commentsErrorEditFailed => 'Nu am putut edita comentariul';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Autentifică-te ca să interacționezi';

  @override
  String get commentsErrorVoteFailed => 'Nu am putut vota comentariul';

  @override
  String get commentsErrorBlockFailed => 'Nu am putut bloca utilizatorul';

  @override
  String get commentsErrorDeleteFailed => 'Nu am putut șterge comentariul';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de comentarii',
      few: '$count comentarii',
      one: '$count comentariu',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noi',
      few: '$count noi',
      one: '$count nou',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Se publică…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Răspunsul tău video se publică';

  @override
  String get commentsSortRecent => 'Recente';

  @override
  String get commentsSortTop => 'Top';

  @override
  String get commentsSortSemanticLabel => 'Sortarea comentariilor';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Arată comentariile ascunse';

  @override
  String get commentsHiddenNotice =>
      'Creatorul a ascuns intenționat aceste comentarii.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Ai ascuns aceste comentarii în Divine. Alte aplicații și site-uri le pot afișa în continuare, așa că raportează orice e dăunător.';

  @override
  String get commentHiddenReportPrompt =>
      'Vrei să raportezi și acest comentariu?';

  @override
  String get commentHiddenReportAction => 'Raportează';

  @override
  String get commentHiddenByCreator => 'Ascuns de creator';

  @override
  String get commentHiddenByYou => 'Ascuns de tine';

  @override
  String get commentOptionsHideLabel => 'Ascunde comentariul';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Ascunde acest comentariu pe videoclipul tău';

  @override
  String get commentOptionsShowLabel => 'Arată comentariul';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Arată din nou acest comentariu pe videoclipul tău';

  @override
  String get commentsErrorModerationFailed =>
      'Nu am putut actualiza comentariile ascunse. Încearcă din nou.';

  @override
  String get commentReply => 'Răspunde';

  @override
  String get commentReplySemanticLabel => 'Răspunde la comentariu';

  @override
  String get commentUpvoteLabel => 'Votează pozitiv comentariul';

  @override
  String get commentRemoveUpvoteLabel => 'Retrage votul pozitiv';

  @override
  String get commentDownvoteLabel => 'Votează negativ comentariul';

  @override
  String get commentRemoveDownvoteLabel => 'Retrage votul negativ';

  @override
  String get commentsInputHint => 'Adaugă un comentariu...';

  @override
  String get commentsInputHintEdit => 'Editează comentariul...';

  @override
  String get commentsEmptyTitle => 'Încă nu sunt comentarii';

  @override
  String get commentsEmptySubtitle => 'Dă tu startul!';

  @override
  String get draftUntitled => 'Fără titlu';

  @override
  String get contentWarningNone => 'Niciunul';

  @override
  String get textBackgroundNone => 'Niciunul';

  @override
  String get textBackgroundSolid => 'Opac';

  @override
  String get textBackgroundHighlight => 'Evidențiere';

  @override
  String get textBackgroundTransparent => 'Transparent';

  @override
  String get textAlignLeft => 'Stânga';

  @override
  String get textAlignRight => 'Dreapta';

  @override
  String get textAlignCenter => 'Centru';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Camera nu este încă acceptată pe web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Captura și înregistrarea cu camera nu sunt încă disponibile în versiunea web.';

  @override
  String get cameraPermissionBackToFeed => 'Înapoi la feed';

  @override
  String get cameraCouldNotStart => 'Nu s-a putut porni camera';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine filmează doar cu camera Mac-ului tău sau cu iPhone-ul tău.\nDacă ai un MacBook, deschide-i capacul. Dacă nu, apropie iPhone-ul și încearcă din nou.';

  @override
  String get cameraUnsupportedPlatform =>
      'Camera nu este încă disponibilă pe această platformă.\nPoți totuși să explorezi și să vizionezi videoclipuri.';

  @override
  String get cameraPermissionErrorTitle => 'Eroare de permisiuni';

  @override
  String get cameraPermissionErrorDescription =>
      'A apărut o eroare la verificarea permisiunilor.';

  @override
  String get cameraPermissionRetry => 'Încearcă din nou';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Permite accesul la cameră și microfon';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Aceasta îți permite să capturezi și să editezi videoclipuri direct în aplicație, nimic mai mult.';

  @override
  String get cameraPermissionGoToSettings => 'Mergi la setări';

  @override
  String get videoRecorderWhySixSecondsTitle => 'De ce șase secunde?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Clipurile scurte lasă loc pentru spontaneitate. Formatul de 6 secunde te ajută să surprinzi momente autentice exact când se întâmplă.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Am înțeles!';

  @override
  String get videoRecorderUploadTitle => 'De ce fără upload?';

  @override
  String get videoRecorderUploadBody =>
      'Ceea ce vezi pe Divine este făcut de oameni: brut și capturat în moment. Spre deosebire de platformele care permit upload-uri puternic produse sau generate de IA, prioritizăm autenticitatea experienței directe din cameră.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Păstrând crearea în aplicație, putem garanta mai bine că conținutul este real și needitat. Nu deschidem upload-uri din galeria externă în acest moment pentru a proteja acea autenticitate și a menține comunitatea noastră liberă de conținut sintetic pe cât posibil.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Treci la Capture sau Classic ca să filmezi ceva real.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Află cum funcționează verificarea';

  @override
  String get videoRecorderAutosaveFoundTitle => 'Am găsit lucru în desfășurare';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Vrei să continui de unde ai rămas?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Da, continuă';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'Nu, începe un videoclip nou';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Nu am putut restaura schița ta';

  @override
  String get videoRecorderStopRecordingTooltip => 'Oprește înregistrarea';

  @override
  String get videoRecorderStartRecordingTooltip => 'Începe înregistrarea';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Înregistrare în curs. Atinge oriunde pentru a opri';

  @override
  String get videoRecorderTapToStartLabel =>
      'Atinge oriunde pentru a începe înregistrarea';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Șterge ultimul clip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Schimbă camera';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Filmează cu ambele camere';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Inversează camerele';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Comută între vertical și pătrat';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoom la $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Activează/dezactivează grila';

  @override
  String get videoRecorderSoundLockedHint =>
      'Clipurile tale sunt sincronizate cu acest sunet. Șterge-le ca să alegi altul.';

  @override
  String get videoRecorderClipDeletedMessage => 'Clipul a fost mutat în coș';

  @override
  String get videoRecorderClipUndoLabel => 'Anulează';

  @override
  String get libraryTrashEmptyTitle => 'Coșul de gunoi este gol';

  @override
  String get libraryTrashEmptySubtitle =>
      'Clipurile șterse rămân aici timp de 30 de zile înainte de a fi eliminate definitiv.';

  @override
  String get libraryTrashRestoreLabel => 'Restaurează';

  @override
  String get libraryTrashDeleteNowLabel => 'Șterge acum';

  @override
  String get libraryTrashEmptyAllLabel => 'Golește coșul';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Ștergi clipul acum?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Asta scoate clipul din coș imediat.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Golești coșul?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipuri',
      one: '1 clip',
    );
    return 'Asta șterge definitiv din coș $_temp0 imediat.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri restaurate',
      few: '$count clipuri restaurate',
      one: 'Clip restaurat',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri șterse definitiv',
      few: '$count clipuri șterse definitiv',
      one: 'Clip șters definitiv',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Închide înregistratorul video';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Continuă către editorul video';

  @override
  String get videoRecorderCameraPreviewLabel => 'Previzualizare cameră';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Focalizează camera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Comută la modul $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Videoclipul nu a putut fi creat. Încearcă din nou.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Au mai rămas $count de cadre',
      few: 'Au mai rămas $count cadre',
      one: 'A mai rămas 1 cadru',
      zero: 'Nu mai sunt cadre',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Activează/dezactivează blițul';

  @override
  String get videoRecorderCycleTimerLabel => 'Schimbă temporizatorul';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'Schimbă raportul de aspect';

  @override
  String get videoRecorderRailFlashLabel => 'Bliț';

  @override
  String get videoRecorderRailFlipLabel => 'Întoarce';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Raport de aspect';

  @override
  String get videoRecorderRailTimerLabel => 'Temporizator';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Cadru fantomă';

  @override
  String get videoRecorderGhostFrameOff => 'Dezactivat';

  @override
  String get videoRecorderGhostFrameLastTake => 'Ultima filmare';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Vezi unde s-a terminat ultima filmare și continuă exact de acolo.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Începutul buclei';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Vezi primul cadru al videoclipului și termină pe el pentru o buclă fără cusur.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Cameră dublă';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Afișează opțiunile camerei';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Ascunde opțiunile camerei';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Deschide setările camerei';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Setări';

  @override
  String get videoRecorderCameraSettingsTitle => 'Setările camerei';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Vizor';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Grilă';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Afișează linii care împart imaginea în treimi';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Treimi';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Jumătăți';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Afișează linii prin mijloc pentru ecrane împărțite';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Sferturi';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Afișează linii care împart imaginea în sferturi';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Pătrățele';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Afișează o grilă fină de pătrățele';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Nivelă';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Afișează o linie care devine verde când camera e dreaptă';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Expunere';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Luminozitate';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Blochează expunerea';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Păstrează aceeași luminozitate de la un clip la altul';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Amplificare în lumină slabă';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Luminează scenele întunecate, dar acolo video-ul poate sacada';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection =>
      'Reluare încetinită';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Viteză normală';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Jumătate de viteză';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Un sfert de viteză';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'O optime de viteză';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed la $fps fps, fără sunet';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Indisponibil cât timp e adăugat un audio';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Expunere manuală';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Setează manual ISO și viteza obturatorului. Luminozitatea, amplificarea în lumină slabă și blițul automat se opresc.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Viteza obturatorului';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator dintr-o secundă';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Focalizare';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel =>
      'Blochează focalizarea';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Păstrează focalizarea la distanța actuală';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel =>
      'Focalizare manuală';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Setează manual focalizarea. Marginile clare se aprind în roșu cât timp tragi.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Distanță';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Aproape';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Departe';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Balans de alb';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Lumină';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Bec';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescent';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Lumina zilei';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Înnorat';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Blochează balansul de alb';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Păstrează aceleași culori de la un clip la altul';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Doar cu Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Balans de alb manual';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Setează manual temperatura culorii și tenta.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Stil';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Se vede în editor, nu în vizor';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Afișează filtrele';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Alege un filtru lângă butonul de înregistrare sau glisează pe vizor';

  @override
  String get videoRecorderNextFilterAction => 'Filtrul următor';

  @override
  String get videoRecorderPreviousFilterAction => 'Filtrul anterior';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtru: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Microfon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automat';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Camera alege microfonul';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Microfonul telefonului';

  @override
  String get videoRecorderMicrophoneWired => 'Cu fir';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, înregistrează la calitate mai slabă';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Resetează tot';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Expunerea, focalizarea și balansul de alb revin la automat când întorci camera sau o închizi.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilizare';

  @override
  String get videoRecorderStabilizationModeOff => 'Dezactivată';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematică';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematică extinsă';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Optimizată pentru previzualizare';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Latență redusă';

  @override
  String get videoRecorderStabilizationModeAuto => 'Automată';

  @override
  String get videoRecorderFlashValueOff => 'Dezactivat';

  @override
  String get videoRecorderFlashValueOn => 'Activat';

  @override
  String get videoRecorderFlashValueAuto => 'Automat';

  @override
  String get videoRecorderTimerValueOff => 'Dezactivat';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 secunde';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 secunde';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 secunde';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Pătrat';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Vertical';

  @override
  String get videoRecorderCameraValueFront => 'Cameră frontală';

  @override
  String get videoRecorderCameraValueBack => 'Cameră posterioară';

  @override
  String get videoRecorderLibraryEmptyLabel =>
      'Bibliotecă de clipuri, fără clipuri';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Deschide biblioteca de clipuri, $clipCount clipuri',
      one: 'Deschide biblioteca de clipuri, 1 clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Deschide biblioteca stop-motion, $frameCount de cadre',
      few: 'Deschide biblioteca stop-motion, $frameCount cadre',
      one: 'Deschide biblioteca stop-motion, 1 cadru',
      zero: 'Deschide biblioteca stop-motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Cameră';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Deschide camera';

  @override
  String get videoEditorLibraryLabel => 'Bibliotecă';

  @override
  String get videoEditorTextLabel => 'Text';

  @override
  String get videoEditorDrawLabel => 'Desen';

  @override
  String get videoEditorCensorLabel => 'Cenzurare';

  @override
  String get videoEditorBlurLabel => 'Estompare';

  @override
  String get videoEditorFilterLabel => 'Filtru';

  @override
  String get videoEditorTuneLabel => 'Ajustează';

  @override
  String get videoEditorEffectsLabel => 'Efecte';

  @override
  String get videoEditorOpenEffectsSemanticLabel =>
      'Deschide editorul de efecte';

  @override
  String get videoEditorEffectNone => 'Niciunul';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixelare';

  @override
  String get videoEditorEffectRgbSplit => 'Separare RGB';

  @override
  String get videoEditorEffectTvStatic => 'Zgomot';

  @override
  String get videoEditorEffectPixelPulse => 'Puls de pixeli';

  @override
  String get videoEditorEffectOldFilm => 'Film vechi';

  @override
  String get videoEditorEffectStrobe => 'Stroboscop';

  @override
  String get videoEditorEffectNegativeFlash => 'Bliț negativ';

  @override
  String get videoEditorEffectVignette => 'Vinietă';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch pe blocuri';

  @override
  String get videoEditorEffectFilmGrain => 'Granulație de film';

  @override
  String get videoEditorEffectSignalInterference => 'Interferențe';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Tremurat';

  @override
  String get videoEditorEffectZoomPulse => 'Zoom pulsat';

  @override
  String get videoEditorEffectMirror => 'Oglindă';

  @override
  String get videoEditorEffectKaleidoscope => 'Caleidoscop';

  @override
  String get videoEditorEffectSplitScreen => 'Ecran împărțit';

  @override
  String get videoEditorEffectWave => 'Val';

  @override
  String get videoEditorEffectGlow => 'Strălucire';

  @override
  String get videoEditorEffectEcho => 'Ecou';

  @override
  String get videoEditorEffectTimeSplit => 'Timp despicat';

  @override
  String get videoEditorEffectTimeMirror => 'Oglinda timpului';

  @override
  String get videoEditorEffectLenticular => 'Carte lenticulară';

  @override
  String get videoEditorEffectLongExposure => 'Expunere lungă';

  @override
  String get videoEditorEffectMotionOnly => 'Doar mișcare';

  @override
  String get videoEditorEffectStutter => 'Sacadat';

  @override
  String get videoEditorEffectTimeWarp => 'Distorsiune temporală';

  @override
  String get videoEditorEffectCloneTrail => 'Dâră de clone';

  @override
  String get videoEditorEffectTapeRewind => 'Derulare casetă';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Sortare de pixeli';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Întindere de pixeli';

  @override
  String get videoEditorEffectFisheye => 'Ochi de pește';

  @override
  String get videoEditorEffectPinch => 'Ciupire';

  @override
  String get videoEditorEffectDrops => 'Picături';

  @override
  String get videoEditorEffectLightLeak => 'Scurgere de lumină';

  @override
  String get videoEditorEffectLightRays => 'Raze de lumină';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorfic';

  @override
  String get videoEditorEffectPrism => 'Prismă';

  @override
  String get videoEditorEffectWindowLight => 'Lumină de fereastră';

  @override
  String get videoEditorEffectSpotlight => 'Reflector';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Fulger';

  @override
  String get videoEditorEffectLensFlare => 'Reflexie de obiectiv';

  @override
  String get videoEditorEffectPoliceLights => 'Girofaruri';

  @override
  String get videoEditorEffectAurora => 'Aurora boreală';

  @override
  String get videoEditorEffectFirelight => 'Lumina focului';

  @override
  String get videoEditorEffectBlackLight => 'Lumină UV';

  @override
  String get videoEditorEffectInstantPhoto => 'Fotografie instant';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Ecran spart';

  @override
  String get videoEditorEffectDigitalRain => 'Ploaie digitală';

  @override
  String get videoEditorEffectChalkboard => 'Tablă de școală';

  @override
  String get videoEditorEffectUnderwater => 'Sub apă';

  @override
  String get videoEditorEffectBlackHole => 'Gaură neagră';

  @override
  String get videoEditorEffectInsectEye => 'Ochi de insectă';

  @override
  String get videoEditorEffectStarGlint => 'Sclipire de stea';

  @override
  String get videoEditorEffectTilt3d => 'Înclinare 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Fereastră blocată';

  @override
  String get videoEditorEffectPixelDust => 'Praf de pixeli';

  @override
  String get videoEditorEffectRobotVision => 'Vedere de robot';

  @override
  String get videoEditorEffectKnitted => 'Tricotat';

  @override
  String get videoEditorEffectLineRelief => 'Relief din linii';

  @override
  String get videoEditorEffectFunhouseMirror => 'Oglindă strâmbă';

  @override
  String get videoEditorEffectMirrorLake => 'Lac oglindă';

  @override
  String get videoEditorEffectFrost => 'Flori de gheață';

  @override
  String get videoEditorEffectNeonFrame => 'Ramă neon';

  @override
  String get videoEditorEffectPassingCar => 'Mașină în trecere';

  @override
  String get videoEditorEffectPhotoRain => 'Ploaie de poze';

  @override
  String get videoEditorEffectScratchArt => 'Desen răzuit';

  @override
  String get videoEditorEffectVinyl => 'Disc de vinil';

  @override
  String get videoEditorEffectSandstorm => 'Furtună de nisip';

  @override
  String get videoEditorEffectSnow => 'Zăpadă';

  @override
  String get videoEditorEffectConfetti => 'Confetti';

  @override
  String get videoEditorEffectHearts => 'Inimi';

  @override
  String get videoEditorEffectSparkles => 'Sclipiri';

  @override
  String get videoEditorEffectRain => 'Ploaie';

  @override
  String get videoEditorEffectLeaves => 'Frunze';

  @override
  String get videoEditorEffectBlossoms => 'Petale';

  @override
  String get videoEditorEffectBubbles => 'Bule';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Note';

  @override
  String get videoEditorEffectStars => 'Stele';

  @override
  String get videoEditorEffectFireflies => 'Licurici';

  @override
  String get videoEditorEffectEmbers => 'Jar';

  @override
  String get videoEditorEffectMoney => 'Bani';

  @override
  String get videoEditorEffectBalloons => 'Baloane';

  @override
  String get videoEditorEffectEmojiRain => 'Ploaie de emoji';

  @override
  String get videoEditorEffectFireworks => 'Artificii';

  @override
  String get videoEditorEffectFog => 'Ceață';

  @override
  String get videoEditorEffectButterflies => 'Fluturi';

  @override
  String get videoEditorEffectFlames => 'Flăcări';

  @override
  String get videoEditorEffectShootingStars => 'Stele căzătoare';

  @override
  String get videoEditorEffectPaperPlanes => 'Avioane de hârtie';

  @override
  String get videoEditorEffectStreamers => 'Serpentine';

  @override
  String get videoEditorEffectDandelions => 'Păpădii';

  @override
  String get videoEditorEffectBats => 'Lilieci';

  @override
  String get videoEditorEffectStarFlight => 'Zbor printre stele';

  @override
  String get videoEditorEffectColorPowder => 'Pudră colorată';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Estompare zoom';

  @override
  String get videoEditorEffectSpinBlur => 'Estompare rotativă';

  @override
  String get videoEditorEffectHandheldSway => 'Cameră din mână';

  @override
  String get videoEditorEffectSpeedLines => 'Linii de viteză';

  @override
  String get videoEditorEffectShockwave => 'Undă de șoc';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Bătăi de inimă';

  @override
  String get videoEditorEffectSlowZoom => 'Zoom lent';

  @override
  String get videoEditorEffectPlasma => 'Plasmă';

  @override
  String get videoEditorEffectEnergyWave => 'Undă de energie';

  @override
  String get videoEditorEffectSmokeBurst => 'Explozie de fum';

  @override
  String get videoEditorEffectComic => 'Benzi desenate';

  @override
  String get videoEditorEffectSwirl => 'Vârtej';

  @override
  String get videoEditorEffectRipple => 'Ondulații';

  @override
  String get videoEditorEffectFlutedGlass => 'Sticlă striată';

  @override
  String get videoEditorEffectFrostedGlass => 'Sticlă mată';

  @override
  String get videoEditorEffectTunnel => 'Tunel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Tunel în spirală';

  @override
  String get videoEditorEffectHeatHaze => 'Miraj de căldură';

  @override
  String get videoEditorEffectShatteredGlass => 'Sticlă spartă';

  @override
  String get videoEditorEffectTinyPlanet => 'Planetă mică';

  @override
  String get videoEditorEffectEightBit => '8 biți';

  @override
  String get videoEditorEffectAnaglyph => 'Ochelari 3D';

  @override
  String get videoEditorEffectCamcorder => 'Cameră video';

  @override
  String get videoEditorEffectHandheld => 'Ecran de consolă portabilă';

  @override
  String get videoEditorEffectFilmBurn => 'Peliculă arsă';

  @override
  String get videoEditorEffectLedWall => 'Perete LED';

  @override
  String get videoEditorEffectCctv => 'Cameră de supraveghere';

  @override
  String get videoEditorEffectRiso => 'Risografie';

  @override
  String get videoEditorEffectPopArt => 'Pop art';

  @override
  String get videoEditorEffectPaperCut => 'Hârtie decupată';

  @override
  String get videoEditorEffectCrossStitch => 'Cusătură în cruce';

  @override
  String get videoEditorEffectBricks => 'Cuburi';

  @override
  String get videoEditorEffectWatercolor => 'Acuarelă';

  @override
  String get videoEditorEffectOilPaint => 'Pictură în ulei';

  @override
  String get videoEditorEffectPencilSketch => 'Schiță în creion';

  @override
  String get videoEditorEffectNeonEdges => 'Contururi neon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Vitraliu';

  @override
  String get videoEditorEffectThermal => 'Termic';

  @override
  String get videoEditorEffectNightVision => 'Vedere nocturnă';

  @override
  String get videoEditorEffectXRay => 'Raze X';

  @override
  String get videoEditorEffectHologram => 'Hologramă';

  @override
  String get videoEditorEffectEmboss => 'Relief';

  @override
  String get videoEditorEffectBlueprint => 'Plan tehnic';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Film cald';

  @override
  String get videoEditorEffectSlideFilm => 'Diapozitiv';

  @override
  String get videoEditorEffectCoolFilm => 'Film rece';

  @override
  String get videoEditorEffectMatte => 'Mat';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Procesare încrucișată';

  @override
  String get videoEditorEffectGoldenHour => 'Ora de aur';

  @override
  String get videoEditorEffectMoonlight => 'Lumina lunii';

  @override
  String get videoEditorEffectSilver => 'Argint';

  @override
  String get videoEditorEffectInfrared => 'Infraroșu';

  @override
  String get videoEditorEffectHorror => 'Groază';

  @override
  String get videoEditorEffectColorSplash => 'Accent de culoare';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Ciclu curcubeu';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Artă';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distorsiune';

  @override
  String get videoEditorEffectCategoryLight => 'Lumină';

  @override
  String get videoEditorEffectCategoryMotion => 'Mișcare';

  @override
  String get videoEditorEffectCategoryTime => 'Timp';

  @override
  String get videoEditorEffectCategoryParticles => 'Particule';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favorite';

  @override
  String get videoEditorEffectCategoryOnVideo => 'În acest videoclip';

  @override
  String get videoEditorEffectCategoryRecent => 'Recente';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Adaugă $effect la favorite';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Elimină $effect din favorite';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect a fost adăugat la favorite';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect a fost eliminat din favorite';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Nu am putut actualiza favoritele. Încearcă din nou.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Culoarea tranziției, de la negru la alb';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Finețea marginii';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Numărul de benzi';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Numărul de pliuri';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Intensitatea estompării';

  @override
  String get videoEditorEffectShapeTvGlow => 'Mărimea strălucirii';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Uzura peliculei';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Forma blocurilor, de la pătrate la fâșii';

  @override
  String get videoEditorEffectShapePixelateSize => 'Mărimea pixelilor';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Numărul de lamele';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Numărul de lamele';

  @override
  String get videoEditorEffectShapeInkDrops =>
      'Numărul de picături de cerneală';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Mărimea dinților';

  @override
  String get videoEditorEffectShapeFogDensity => 'Densitatea aburului';

  @override
  String get videoEditorEffectShapeWipes => 'Număr de ștergeri';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Mărimea fulgilor';

  @override
  String get videoEditorEffectShapeCoinSize => 'Mărimea monedei';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Mărimea baloanelor';

  @override
  String get videoEditorEffectShapeCloudSize => 'Mărimea norilor';

  @override
  String get videoEditorEffectShapePetalSize => 'Mărimea petalelor';

  @override
  String get videoEditorEffectFadeIn => 'Apariție treptată';

  @override
  String get videoEditorEffectFadeOut => 'Dispariție treptată';

  @override
  String get videoEditorEffectCircleOpen => 'Deschidere în cerc';

  @override
  String get videoEditorEffectCircleClose => 'Închidere în cerc';

  @override
  String get videoEditorEffectCinemaOpen => 'Deschidere cinema';

  @override
  String get videoEditorEffectCinemaClose => 'Închidere cinema';

  @override
  String get videoEditorEffectCurtainOpen => 'Deschiderea cortinei';

  @override
  String get videoEditorEffectCurtainClose => 'Închiderea cortinei';

  @override
  String get videoEditorEffectFocusIn => 'Focalizare';

  @override
  String get videoEditorEffectFocusOut => 'Defocalizare';

  @override
  String get videoEditorEffectTvOn => 'Pornire TV';

  @override
  String get videoEditorEffectTvOff => 'Oprire TV';

  @override
  String get videoEditorEffectCountdown => 'Numărătoare inversă';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch la intrare';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch la ieșire';

  @override
  String get videoEditorEffectPixelateIn => 'Pixelare la intrare';

  @override
  String get videoEditorEffectPixelateOut => 'Pixelare la ieșire';

  @override
  String get videoEditorEffectShutterOpen => 'Deschiderea obturatorului';

  @override
  String get videoEditorEffectShutterClose => 'Închiderea obturatorului';

  @override
  String get videoEditorEffectBlindsOpen => 'Deschiderea jaluzelelor';

  @override
  String get videoEditorEffectBlindsClose => 'Închiderea jaluzelelor';

  @override
  String get videoEditorEffectEyesOpen => 'Deschiderea ochilor';

  @override
  String get videoEditorEffectEyesClose => 'Închiderea ochilor';

  @override
  String get videoEditorEffectInkIn => 'Cerneală la intrare';

  @override
  String get videoEditorEffectInkOut => 'Cerneală la ieșire';

  @override
  String get videoEditorEffectZipperOpen => 'Deschiderea fermoarului';

  @override
  String get videoEditorEffectZipperClose => 'Închiderea fermoarului';

  @override
  String get videoEditorEffectBurnIn => 'Ardere la intrare';

  @override
  String get videoEditorEffectBurnOut => 'Ardere la ieșire';

  @override
  String get videoEditorEffectFoggyGlass => 'Geam aburit';

  @override
  String get videoEditorEffectFoggedUp => 'Geamul se aburește';

  @override
  String get videoEditorEffectSnowWiper => 'Ștergător de parbriz';

  @override
  String get videoEditorEffectSnowedIn => 'Înzăpezit';

  @override
  String get videoEditorEffectDayNight => 'Zi și noapte';

  @override
  String get videoEditorEffectFourSeasons => 'Patru anotimpuri';

  @override
  String get videoEditorEffectCube => 'Cub';

  @override
  String get videoEditorEffectBurningMotion => 'Mișcare în flăcări';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mozaic de emoji';

  @override
  String get videoEditorEffectSandDrawing => 'Desen în nisip';

  @override
  String get videoEditorEffectSnowCover => 'Strat de zăpadă';

  @override
  String get videoEditorEffectSparkler => 'Artificiu de mână';

  @override
  String get videoEditorEffectGhosts => 'Fantome';

  @override
  String get videoEditorEffectEndlessZoom => 'Zoom infinit';

  @override
  String get videoEditorEffectZoetrope => 'Zootrop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Caiet cu mâzgăleli';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh cu inimi';

  @override
  String get videoEditorEffectConfettiCannon => 'Tun de confetti';

  @override
  String get videoEditorEffectScratchOff => 'Răzuire';

  @override
  String get videoEditorEffectScratchCard => 'Loz răzuibil';

  @override
  String get videoEditorEffectBalloonsAway => 'Baloane în zbor';

  @override
  String get videoEditorEffectBalloonWall => 'Perete de baloane';

  @override
  String get videoEditorEffectCloudsPart => 'Norii se deschid';

  @override
  String get videoEditorEffectCloudsClose => 'Norii se închid';

  @override
  String get videoEditorEffectPetalsAway => 'Petale în vânt';

  @override
  String get videoEditorEffectRosePetals => 'Petale de trandafir';

  @override
  String get videoEditorFilterCategoryNatural => 'Natural';

  @override
  String get videoEditorFilterCategoryVibrant => 'Intens';

  @override
  String get videoEditorFilterCategoryWarm => 'Cald';

  @override
  String get videoEditorFilterCategoryCool => 'Rece';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Alb-negru';

  @override
  String get videoEditorFilterCategoryTints => 'Nuanțe';

  @override
  String get videoEditorEffectSearchHint => 'Caută efecte';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Nu am găsit efecte. Încearcă alt cuvânt.';

  @override
  String get videoEditorFilterSearchHint => 'Caută filtre';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Nu am găsit filtre. Încearcă alt cuvânt.';

  @override
  String get videoEditorPickerSearchClose => 'Închide căutarea';

  @override
  String get videoEditorFilterSettingsOpen => 'Setări filtru';

  @override
  String get videoEditorFilterLightTitle => 'Lumină';

  @override
  String get videoEditorFilterLightReset => 'Resetează lumina';

  @override
  String get videoEditorFilterColorReset => 'Resetează culoarea';

  @override
  String get videoEditorFilterOverlayTitle => 'Suprapunere';

  @override
  String get videoEditorFilterOverlayReset => 'Resetează suprapunerea';

  @override
  String get videoEditorFilterCastTitle => 'Dominantă de culoare';

  @override
  String get videoEditorFilterCastReset => 'Resetează dominanta de culoare';

  @override
  String get videoEditorFilterBalanceTitle => 'Balans de culoare';

  @override
  String get videoEditorFilterBalanceReset => 'Resetează balansul de culoare';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Număr';

  @override
  String get videoEditorDropsSizeLabel => 'Mărime';

  @override
  String get videoEditorDropsSpeedLabel => 'Viteză';

  @override
  String get videoEditorDropsFrostLabel => 'Mătuire';

  @override
  String get videoEditorDropsFringesLabel => 'Margini colorate';

  @override
  String get videoEditorDropsShuffle => 'Amestecă';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Un singur efect Timp sau Datamosh odată. Două împreună ar arăta altfel după export, așa că l-am înlocuit aici pe celălalt.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Un singur efect Timp sau Datamosh odată. Două împreună ar arăta altfel după export.';

  @override
  String get videoEditorEffectsOnBeat => 'Pe ritm';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Se caută ritmul…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Sunetul acesta nu are un ritm constant';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Adaugă muzică sau pornește sunetul unui clip';

  @override
  String get videoEditorEffectsFollowSound => 'Urmează sunetul';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Dezactivat';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Tot';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bas';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Medii';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Înalte';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Se ascultă sunetul…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Sunetul nu a putut fi citit, așa că efectul rămâne la fel';

  @override
  String get videoEditorEffectSettingsOpen => 'Setări efect';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Setări: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Durată';

  @override
  String get videoEditorEffectHitRepeat => 'Repetă';

  @override
  String get videoEditorEffectHitOnce =>
      'O dată, unde începe efectul pe cronologie';

  @override
  String get videoEditorEffectHitInterval => 'Interval';

  @override
  String get videoEditorEffectLookTitle => 'Aspect';

  @override
  String get videoEditorEffectHitHorizontal => 'Poziție orizontală';

  @override
  String get videoEditorEffectHitVertical => 'Poziție verticală';

  @override
  String get videoEditorEffectHitReach => 'Rază';

  @override
  String get videoEditorEffectHitShake => 'Zguduire';

  @override
  String get videoEditorEffectHitPunch => 'Lovitură de zoom';

  @override
  String get videoEditorEffectLookReset => 'Resetează aspectul';

  @override
  String get videoEditorEffectTimingTitle => 'Sincronizare';

  @override
  String get videoEditorEffectTimingReset => 'Resetează sincronizarea';

  @override
  String get videoEditorEffectMotionTitle => 'Mișcare';

  @override
  String get videoEditorEffectMotionReset => 'Resetează mișcarea';

  @override
  String get videoEditorEffectSettingFocus => 'Focalizare';

  @override
  String get videoEditorEffectSettingWidth => 'Lățime';

  @override
  String get videoEditorEffectSettingDirection => 'Direcție';

  @override
  String get videoEditorEffectSettingHorizontal => 'Orizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertical';

  @override
  String get videoEditorEffectSettingClockwise => 'În sens orar';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'În sens antiorar';

  @override
  String get videoEditorEffectSettingZoomIn => 'Apropie';

  @override
  String get videoEditorEffectSettingZoomOut => 'Depărtează';

  @override
  String get videoEditorEffectSettingSpacing => 'Spațiere';

  @override
  String get videoEditorEffectSettingAngle => 'Unghi';

  @override
  String get videoEditorEffectSettingHue => 'Nuanță';

  @override
  String get videoEditorEffectSettingLength => 'Lungime';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensibilitate';

  @override
  String get videoEditorEffectSettingPosition => 'Poziție';

  @override
  String get videoEditorEffectSettingWind => 'Vânt';

  @override
  String get videoEditorEffectSettingDotSize => 'Mărimea punctelor';

  @override
  String get videoEditorEffectSettingOutline => 'Contur';

  @override
  String get videoEditorEffectSettingDepth => 'Adâncime';

  @override
  String get videoEditorEffectSettingLevels => 'Niveluri';

  @override
  String get videoEditorEffectSettingPixelSize => 'Mărimea pixelilor';

  @override
  String get videoEditorEffectSettingOffset => 'Decalaj';

  @override
  String get videoEditorEffectSettingBrushSize => 'Mărimea pensulei';

  @override
  String get videoEditorEffectSettingDensity => 'Densitate';

  @override
  String get videoEditorEffectSettingGrain => 'Granulație';

  @override
  String get videoEditorEffectSettingGrid => 'Grilă';

  @override
  String get videoEditorEffectSettingLayers => 'Straturi';

  @override
  String get videoEditorEffectSettingShadow => 'Umbră';

  @override
  String get videoEditorEffectSettingFirstInk => 'Prima cerneală';

  @override
  String get videoEditorEffectSettingSecondInk => 'A doua cerneală';

  @override
  String get videoEditorEffectSettingLeftLight => 'Lumina din stânga';

  @override
  String get videoEditorEffectSettingRightLight => 'Lumina din dreapta';

  @override
  String get videoEditorEffectSettingColors => 'Culori';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Originale';

  @override
  String get videoEditorEffectSettingSingleColor => 'O culoare';

  @override
  String get videoEditorEffectSettingDelay => 'Întârziere';

  @override
  String get videoEditorEffectSettingDown => 'În jos';

  @override
  String get videoEditorEffectSettingUp => 'În sus';

  @override
  String get videoEditorEffectSettingRight => 'Spre dreapta';

  @override
  String get videoEditorEffectSettingLeft => 'Spre stânga';

  @override
  String get videoEditorEffectSettingFrequency => 'Frecvență';

  @override
  String get videoEditorEffectSettingDistance => 'Distanță';

  @override
  String get videoEditorEffectSettingScanlines => 'Linii de scanare';

  @override
  String get videoEditorEffectSettingGrainSize => 'Mărimea granulației';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Pâlpâire';

  @override
  String get videoEditorEffectSettingGlow => 'Strălucire';

  @override
  String get videoEditorEffectSettingVignette => 'Vignetare';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Lungime de undă';

  @override
  String get videoEditorEffectSettingRecLight => 'REC intermitent';

  @override
  String get videoEditorEffectSettingDateStamp => 'Data afișată';

  @override
  String get videoEditorEffectSettingDate => 'Data';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Ora';

  @override
  String get videoEditorEffectSettingLightShade => 'Nuanță deschisă';

  @override
  String get videoEditorEffectSettingDarkShade => 'Nuanță închisă';

  @override
  String get videoEditorEffectSettingRange => 'Interval';

  @override
  String get videoEditorEffectSettingSoftness => 'Estompare';

  @override
  String get videoEditorEffectSettingShape => 'Formă';

  @override
  String get videoEditorEffectSettingLoop => 'Infinit';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Mai multe emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Înclinare';

  @override
  String get videoEditorEffectSettingStrength => 'Intensitate';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect pe ritm';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel =>
      'Deschide editorul de ajustări';

  @override
  String get videoEditorTuneBrightness => 'Luminozitate';

  @override
  String get videoEditorTuneContrast => 'Contrast';

  @override
  String get videoEditorTuneSaturation => 'Saturație';

  @override
  String get videoEditorTuneExposure => 'Expunere';

  @override
  String get videoEditorTuneHue => 'Nuanță';

  @override
  String get videoEditorTuneTemperature => 'Temperatură';

  @override
  String get videoEditorTuneTint => 'Tentă';

  @override
  String get videoEditorTuneFade => 'Estompare';

  @override
  String get videoEditorTuneHighlights => 'Lumini';

  @override
  String get videoEditorTuneShadows => 'Umbre';

  @override
  String get videoEditorTuneVibrance => 'Vivacitate';

  @override
  String get videoEditorTuneSharpen => 'Claritate';

  @override
  String get videoEditorTuneColor => 'Culoare';

  @override
  String get videoEditorTuneCurve => 'Curbă';

  @override
  String get videoEditorTuneLightness => 'Luminanță';

  @override
  String get videoEditorTuneColorRed => 'Roșu';

  @override
  String get videoEditorTuneColorOrange => 'Portocaliu';

  @override
  String get videoEditorTuneColorYellow => 'Galben';

  @override
  String get videoEditorTuneColorGreen => 'Verde';

  @override
  String get videoEditorTuneColorAqua => 'Turcoaz';

  @override
  String get videoEditorTuneColorBlue => 'Albastru';

  @override
  String get videoEditorTuneColorPurple => 'Mov';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Negre';

  @override
  String get videoEditorTuneCurveMidtones => 'Tonuri medii';

  @override
  String get videoEditorTuneCurveWhites => 'Albe';

  @override
  String get videoEditorTuneChanged => 'Modificat';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Adaugă';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Deschide biblioteca';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Deschide editorul audio';

  @override
  String get videoEditorCaptionsLabel => 'Subtitrări';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Deschide editorul de subtitrări';

  @override
  String get videoEditorCaptionsStyleTab => 'Stil';

  @override
  String get videoEditorCaptionsCcOnly => 'Doar CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Spectatorii pot activa și dezactiva subtitrările.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Subtitrările fac parte din videoclip și sunt mereu vizibile.';

  @override
  String get videoEditorCaptionsCueStart => 'Început';

  @override
  String get videoEditorCaptionsCueEnd => 'Sfârșit';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Poziția în videoclip';

  @override
  String get videoEditorCaptionsPresetCustom => 'Person.';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Stil personalizat';

  @override
  String get videoEditorCaptionsCustomApply => 'Aplică';

  @override
  String get videoEditorCaptionsCustomFont => 'Font';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Culoare text';

  @override
  String get videoEditorCaptionsCustomBackground => 'Fundal';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Culoare fundal';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Culoare evidențiere';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animație';

  @override
  String get videoEditorCaptionsAnimationNone => 'Niciuna';

  @override
  String get videoEditorCaptionsAnimationFade => 'Estompare';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Arc';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Subtitrări';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Ascultăm…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Transformăm audio-ul tău în sugestii de subtitrare.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Subtitrările sunt gata';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Nu am auzit nicio voce';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Poți totuși să scrii subtitrările singur.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Recunoașterea vocală nu este disponibilă pe acest dispozitiv';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Poți scrie subtitrările singur.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Recunoașterea vocală nu este permisă';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Activeaz-o din Setări sau scrie subtitrările singur.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Transcrierea nu a funcționat de data asta';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Poți scrie subtitrările singur.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Scriu subtitrările singur';

  @override
  String get videoEditorCaptionsAddCue => 'Adaugă subtitrare';

  @override
  String get videoEditorCaptionsCueTextHint => 'Textul subtitrării';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Elimină toate subtitrările';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Elimini subtitrările?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Tot textul și timpii se vor pierde.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Închide editorul de subtitrări';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Confirmă subtitrările';

  @override
  String get videoEditorCaptionsPresetTitle => 'Stilul subtitrărilor';

  @override
  String get videoEditorCaptionsPresetSaved => 'Salvate';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Stiluri salvate';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Salvează stilul curent';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Nimic salvat încă. Compune un stil personalizat, salvează-l aici și refolosește look-ul în următorul video.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Nu am putut încărca stilurile tale salvate.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Numele stilului';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Salvează stilul';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Salvează';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Redenumește stilul';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Redenumește';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Ștergi „$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Subtitrările care folosesc deja acest stil își păstrează look-ul.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Aplică $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Mai multe opțiuni pentru $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Trage pentru a reordona $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Salvat ca „$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Nu am putut salva stilul.';

  @override
  String get videoEditorTitleStylesLabel => 'Stiluri';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Stiluri salvate pentru acest text';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Nimic salvat încă. Dă textului look-ul care îți place, salvează-l aici și refolosește-l în următorul video.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Textele care folosesc deja acest stil își păstrează look-ul.';

  @override
  String get videoEditorEffectStylesTitle => 'Stiluri de efecte';

  @override
  String get videoEditorEffectStylesReadyMade => 'Gata de folosit';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Video de familie';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Film mut';

  @override
  String get videoEditorEffectStyleDaydream => 'Reverie';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Seară de vară';

  @override
  String get videoEditorEffectStyleClubNight => 'Noapte în club';

  @override
  String get videoEditorEffectStyleNeonRain => 'Ploaie de neon';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Noapte bântuită';

  @override
  String get videoEditorEffectStyleComicAction => 'Bandă desenată';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Salvează efectele acestui video';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Aplicarea unui stil înlocuiește efectele acestui video. Cu Anulează le recuperezi.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Adaugă mai întâi un efect acestui video, apoi salvează look-ul aici.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Nimic salvat încă. Salvează aici mixul tău de efecte și dă-i următorului video același look dintr-o atingere.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Videoclipurile care folosesc deja acest stil își păstrează efectele.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Clasic';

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
  String get videoEditorCaptionsPresetHeadline => 'Titlu';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Mașină de scris';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Caligrafie';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegant';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bulă';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Aldin';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Visător';

  @override
  String get videoEditorCaptionsPresetOcean => 'Ocean';

  @override
  String get videoEditorCaptionsPresetSunny => 'Însorit';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Scris de mână';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Ștampilă';

  @override
  String get videoEditorCaptionsPresetOutline => 'Contur';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Reflector';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Evidențiator';

  @override
  String get videoEditorCaptionsPresetGlow => 'Strălucire';

  @override
  String get videoEditorCaptionsPresetComic => 'Comic';

  @override
  String get videoEditorCaptionsPresetCandy => 'Bomboană';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Cinema';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Cuvânt în casetă';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Cuvânt pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Cântă și tu';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Prompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Un cuvânt';

  @override
  String get videoEditorCaptionsPresetTyping => 'Tastare';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Cinema galben';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Deschide editorul de text';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Deschide editorul de desen';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Estompează sau pixelează o parte din videoclip';

  @override
  String get videoEditorOpenFilterSemanticLabel =>
      'Deschide editorul de filtre';

  @override
  String get videoEditorOpenStickerSemanticLabel =>
      'Deschide editorul de stickere';

  @override
  String get videoEditorAudioVisualizerLabel => 'Vizualizator';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Adaugă un vizualizator care se mișcă după sunet';

  @override
  String get videoEditorAudioVisualizerColorLabel =>
      'Culoarea vizualizatorului';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Bare';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Oglindă';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Undă';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Cerc';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Voce';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blocuri';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Bulă';

  @override
  String get videoEditorAudioVisualizerAdd => 'Adaugă vizualizator';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Densitate';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Mai puține';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Mai multe';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reacție';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Calmă';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Vie';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Lățimea barelor';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Subțiri';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Late';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Ritm de exemplu';

  @override
  String get videoEditorSaveDraftTitle => 'Salvezi schița?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Păstrează editările pentru mai târziu sau renunță la ele și părăsește editorul.';

  @override
  String get videoEditorSaveDraftButton => 'Salvează schița';

  @override
  String get videoEditorDiscardChangesButton => 'Renunță la modificări';

  @override
  String get videoEditorKeepEditingButton => 'Continuă editarea';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Zonă de plasare pentru ștergerea stratului';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Eliberează pentru a șterge stratul';

  @override
  String get videoEditorDoneLabel => 'Gata';

  @override
  String get videoEditorPlayPauseSemanticLabel =>
      'Redă sau pune pe pauză videoclipul';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Poziție de împărțire invalidă. Ambele clipuri trebuie să aibă cel puțin $minDurationMs ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Salvează clipul selectat';

  @override
  String get videoEditorSaveClip => 'Salvează clipul';

  @override
  String get videoEditorClipSavedSuccess => 'Clip salvat în bibliotecă';

  @override
  String get videoEditorClipSaveFailed => 'Nu s-a putut salva clipul';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Selector de culoare';

  @override
  String get videoEditorUndoSemanticLabel => 'Anulează';

  @override
  String get videoEditorRedoSemanticLabel => 'Refă';

  @override
  String get videoEditorTextColorSemanticLabel => 'Culoare text';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Aliniere text';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Fundal text';

  @override
  String get videoEditorTextDontWrap => 'Fără încadrare';

  @override
  String get videoEditorTextWrapAtEdges => 'Încadrare la margini';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Stilul textului';

  @override
  String get videoEditorTextOutline => 'Contur';

  @override
  String get videoEditorTextOutlineThickness => 'Grosimea conturului';

  @override
  String get videoEditorTextOutlineColor => 'Culoarea conturului';

  @override
  String get videoEditorTextShadow => 'Umbră';

  @override
  String get videoEditorTextShadowStrength => 'Intensitatea umbrei';

  @override
  String get videoEditorTextShadowColor => 'Culoarea umbrei';

  @override
  String get videoEditorTextLook => 'Efect';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Luciu';

  @override
  String get videoEditorTextLookHollow => 'Gol';

  @override
  String get videoEditorTextLookChrome => 'Crom';

  @override
  String get videoEditorTextLookBreathe => 'Respirație';

  @override
  String get videoEditorTextLookEclipse => 'Eclipsă';

  @override
  String get videoEditorTextLookOnFire => 'În flăcări';

  @override
  String get videoEditorTextLookGold => 'Aur';

  @override
  String get videoEditorTextLookFillUp => 'Umplere';

  @override
  String get videoEditorTextLookDrip => 'Picurare';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Jeleu';

  @override
  String get videoEditorTextLookZoomTrail => 'Urmă';

  @override
  String get videoEditorTextLookSnowedIn => 'Înzăpezit';

  @override
  String get videoEditorTextLookDancing => 'Dans';

  @override
  String get videoEditorTextLookScramble => 'Descifrare';

  @override
  String get videoEditorTextLookLava => 'Lavă';

  @override
  String get videoEditorTextLookCodeRain => 'Cod';

  @override
  String get videoEditorTextLookSplitFlap => 'Panou';

  @override
  String get videoEditorTextLookEarthquake => 'Cutremur';

  @override
  String get videoEditorTextLookShatter => 'Cioburi';

  @override
  String get videoEditorTextLookCoinFlip => 'Monedă';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Pe sfori';

  @override
  String get videoEditorTextLookRansomNote => 'Decupaje';

  @override
  String get videoEditorTextLookMagnifier => 'Lupă';

  @override
  String get videoEditorTextLookLeopard => 'Leopard';

  @override
  String get videoEditorTextLookDiscoBall => 'Glob disco';

  @override
  String get videoEditorTextLookSprayPaint => 'Spray';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Cădere';

  @override
  String get videoEditorTextLookBlownAway => 'Luat de vânt';

  @override
  String get videoEditorTextLookGooglyEyes => 'Ochișori';

  @override
  String get videoEditorTextLookLittleLegs => 'Piciorușe';

  @override
  String get videoEditorTextLookRedacted => 'Cenzurat';

  @override
  String get videoEditorTextLookClouds => 'Nori';

  @override
  String get videoEditorTextLookWordTiles => 'Piese cu litere';

  @override
  String get videoEditorTextLookSparkler => 'Artificiu';

  @override
  String get videoEditorTextLookContourLines => 'Curbe de nivel';

  @override
  String get videoEditorTextLookSlotMachine => 'Păcănea';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Vârtej';

  @override
  String get videoEditorTextLookParachutes => 'Parașute';

  @override
  String get videoEditorTextLookStrength => 'Intensitatea efectului';

  @override
  String get videoEditorTextLineHeight => 'Înălțimea rândului';

  @override
  String get videoEditorTextLetterSpacing => 'Spațierea literelor';

  @override
  String get videoEditorTextBold => 'Aldin';

  @override
  String get videoEditorTextItalic => 'Cursiv';

  @override
  String get videoEditorTextUnderline => 'Subliniat';

  @override
  String get videoEditorTextStrikethrough => 'Tăiat';

  @override
  String get videoEditorTextUppercase => 'Majuscule';

  @override
  String get videoEditorTextCurve => 'Curbură';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Grosime';

  @override
  String get videoEditorTextStrength => 'Intensitate';

  @override
  String get videoEditorTextStyleInUse => 'În uz';

  @override
  String get videoEditorTextFillSolid => 'Uniformă';

  @override
  String get videoEditorTextFillGradient => 'Gradient';

  @override
  String get videoEditorTextGradientPresets => 'Presetări';

  @override
  String get videoEditorTextGradientColors => 'Culori';

  @override
  String get videoEditorTextGradientAddColor => 'Adaugă culoare';

  @override
  String get videoEditorTextGradientRemoveColor => 'Elimină ultima culoare';

  @override
  String get videoEditorTextGradientSunset => 'Apus';

  @override
  String get videoEditorTextGradientOcean => 'Ocean';

  @override
  String get videoEditorTextGradientRainbow => 'Curcubeu';

  @override
  String get videoEditorTextGradientMint => 'Mentă';

  @override
  String get videoEditorTextGradientCandy => 'Bomboană';

  @override
  String get videoEditorTextGradientAurora => 'Auroră';

  @override
  String get videoEditorTextGradientLeftToRight => 'De la stânga la dreapta';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Din stânga sus în dreapta jos';

  @override
  String get videoEditorTextGradientTopToBottom => 'De sus în jos';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Din dreapta sus în stânga jos';

  @override
  String get videoEditorTextGradientRightToLeft => 'De la dreapta la stânga';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Din dreapta jos în stânga sus';

  @override
  String get videoEditorTextGradientBottomToTop => 'De jos în sus';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Din stânga jos în dreapta sus';

  @override
  String get videoEditorFontSemanticLabel => 'Font';

  @override
  String get videoEditorFontCategorySans => 'Fără serife';

  @override
  String get videoEditorFontCategoryHeadline => 'Titluri';

  @override
  String get videoEditorFontCategoryScript => 'Caligrafice și de mână';

  @override
  String get videoEditorFontCategorySerif => 'Cu serife';

  @override
  String get videoEditorFontCategoryEffect => 'Contur și efecte';

  @override
  String get videoEditorFontCategoryMono => 'Mono și tech';

  @override
  String get videoEditorFontCategoryThemed => 'Tematice';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Alte alfabete';

  @override
  String get videoEditorStickerCategoryParty => 'Petrecere și muzică';

  @override
  String get videoEditorStickerCategoryHands => 'Mâini și fețe';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro și tehnologie';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport și călătorii';

  @override
  String get videoEditorStickerCategorySigns => 'Indicatoare';

  @override
  String get videoEditorStickerCategoryEveryday => 'Cotidian și frumusețe';

  @override
  String get videoEditorNoStickersFound => 'Nu au fost găsite stickere';

  @override
  String get videoEditorNoStickersAvailable => 'Nu sunt disponibile stickere';

  @override
  String get videoEditorFailedLoadStickers =>
      'Nu s-au putut încărca stickerele';

  @override
  String get videoEditorVoiceOverLabel => 'Voce off';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Înregistrarea $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel =>
      'Înregistrează o voce off';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel =>
      'Pornește înregistrarea';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Oprește înregistrarea';

  @override
  String get videoEditorVoiceOverHint =>
      'Atinge pentru a înregistra. Adaugă câte cadre vrei.';

  @override
  String get videoEditorCensorHint => 'Trage peste ce vrei să ascunzi.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count înregistrări',
      one: '1 înregistrare',
      zero: 'Nicio înregistrare încă',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Șterge ultima înregistrare';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Este necesar accesul la microfon';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Permite accesul la microfon pentru a înregistra o voce off.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Deschide setările';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Înregistrare pornită';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Înregistrare salvată';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Înregistrarea este mai lungă decât videoclipul tău';

  @override
  String get videoEditorPlaySemanticLabel => 'Redă';

  @override
  String get videoEditorPauseSemanticLabel => 'Pauză';

  @override
  String get videoEditorVolumeSemanticLabel => 'Reglare volum';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volum $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Glisează pentru ajustare';

  @override
  String get videoEditorDetachLabel => 'Desprinde';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Desprinde clipul selectat de pe cronologie';

  @override
  String get videoEditorDetachTitle => 'Desprinde clipul';

  @override
  String get videoEditorDetachDescription =>
      'Clipul trece pe pânză, unde îl poți așeza oriunde. Ce îi ia locul pe cronologie?';

  @override
  String get videoEditorDetachReplaceRemove => 'Nimic';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Închide golul – tot ce urmează începe mai devreme.';

  @override
  String get videoEditorDetachReplaceColor => 'Culoare';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Ține o culoare plină cât a durat clipul.';

  @override
  String get videoEditorDetachReplaceImage => 'Fotografie';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Fă o fotografie care să îi țină locul.';

  @override
  String get videoEditorDetachedClipLabel => 'Clip desprins';

  @override
  String get videoEditorDetachProgressLabel => 'Se detașează clipul…';

  @override
  String get videoEditorDetachFailed =>
      'Clipul nu a putut fi desprins. Cronologia ta rămâne neschimbată.';

  @override
  String get videoEditorFreezeFrameLabel => 'Îngheață';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Îngheață cadrul de sub capul de redare';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Se îngheață cadrul…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Cadrul nu a putut fi înghețat. Cronologia ta rămâne neschimbată.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Mută capul de redare pe clipul selectat ca să îngheți un cadru.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Fotografia nu a putut fi încărcată.';

  @override
  String get videoEditorReattachLabel => 'Pune înapoi';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Pune clipul selectat înapoi pe cronologie';

  @override
  String get videoEditorBackdropLabel => 'Fundal';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Schimbă fundalul care ține acest loc';

  @override
  String get videoEditorBackdropTitle => 'Schimbă fundalul';

  @override
  String get videoEditorBackdropDescription =>
      'Locul acesta ține un cadru fix cât a durat clipul desprins. Ce să arate?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Alege o culoare plină sau ajusteaz-o pe cea de acum.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Fă o fotografie nouă care să țină locul.';

  @override
  String get videoEditorBackdropProgressLabel => 'Se schimbă fundalul…';

  @override
  String get videoEditorBackdropFailed =>
      'Fundalul nu a putut fi schimbat. Locul rămâne cu cel dinainte.';

  @override
  String get videoEditorChromaKeyLabel => 'Mască de culoare';

  @override
  String get videoEditorChromaKeyTitle => 'Mască de culoare';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Configurează o mască de culoare pentru acest clip';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Renunță la modificările măștii de culoare';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Aplică masca de culoare';

  @override
  String get videoEditorOpacityLabel => 'Opacitate';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Setează cât de transparent e stratul selectat';

  @override
  String get videoEditorBlendLabel => 'Amestec';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Amestecă stratul selectat cu videoclipul de dedesubt';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Multiplicare';

  @override
  String get videoEditorBlendModeScreen => 'Ecran';

  @override
  String get videoEditorBlendModeOverlay => 'Suprapunere';

  @override
  String get videoEditorBlendModeSoftLight => 'Lumină difuză';

  @override
  String get videoEditorBlendModeDarken => 'Întunecare';

  @override
  String get videoEditorBlendModeLighten => 'Luminare';

  @override
  String get videoEditorBlendModeAdd => 'Adunare';

  @override
  String get videoEditorBlendModeDifference => 'Diferență';

  @override
  String get videoEditorShapeMaskLabel => 'Mască de formă';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Arată elementul selectat într-o formă';

  @override
  String get videoEditorShapeMaskHint =>
      'Trage ca să muți forma. Ciupește ca să o redimensionezi sau să o rotești, ori trage de un mâner ca să o întinzi.';

  @override
  String get videoEditorShapeMaskNone => 'Niciuna';

  @override
  String get videoEditorShapeMaskCustom => 'Personalizată';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Atinge ca să pui puncte în jurul zonei.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Atinge primul punct ca să închizi forma.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Trage de un punct ca să-l muți. Trage de un cerc mic ca să adaugi un punct.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Șterge punctul';

  @override
  String get videoEditorShapeMaskCircle => 'Cerc';

  @override
  String get videoEditorShapeMaskRectangle => 'Dreptunghi';

  @override
  String get videoEditorShapeMaskHeart => 'Inimă';

  @override
  String get videoEditorShapeMaskStar => 'Stea';

  @override
  String get videoEditorShapeMaskTriangle => 'Triunghi';

  @override
  String get videoEditorShapeMaskDiamond => 'Romb';

  @override
  String get videoEditorShapeMaskHexagon => 'Hexagon';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Balon';

  @override
  String get videoEditorShapeMaskLinear => 'Liniară';

  @override
  String get videoEditorShapeMaskInvert => 'Inversează';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Moliciune';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Clară';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Moale';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Colțuri';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Drepte';

  @override
  String get videoEditorShapeMaskCornersRound => 'Rotunjite';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Adaugă un cadru cheie, mută capul de redare, apoi deschide din nou masca ca să muți, să redimensionezi, să rotești sau să estompezi forma. Forma alunecă de la un cadru cheie la altul.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Editează cadrele cheie ale măștii de formă';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Fundal';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Detectare automată';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Verde';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Albastru';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Culoarea de mascat';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Intensitate';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Cât din culoarea mascată dispare';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Margine moale';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Înmoaie decupajul ca părul să nu iasă zimțat';

  @override
  String get videoEditorChromaKeySpillLabel => 'Elimină nuanța';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Scoate nuanța culorii mascate de pe subiect';

  @override
  String get videoEditorChromaKeyFineTune => 'Reglaj fin';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Înlocuiește cu';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Nimic';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Negru';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Culoare';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Fotografie';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Ce se află în spatele clipului se vede prin el.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Vrei să schimbi fundalul? Merge o culoare puternică sau un perete alb luminat uniform, atâta timp cât umple tot cadrul și nu porți culoarea respectivă.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Nu am găsit o culoare uniformă pe marginile cadrului. Alege culoarea manual.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Citirea clipului a durat prea mult. Încearcă din nou „Detectare automată” sau alege culoarea manual.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Atinge culoarea pe care vrei s-o elimini';

  @override
  String get videoEditorChromaKeyDetecting => 'Caut culoarea de eliminat…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Alege un clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Biblioteca ta e goală. Salvează întâi un clip, apoi folosește-l ca fundal.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Imaginea nu a putut fi încărcată.';

  @override
  String get videoEditorChromaKeyRemove => 'Elimină masca de culoare';

  @override
  String get videoEditorChromaKeyFailed =>
      'Masca de culoare nu a putut fi aplicată. Clipul tău rămâne neschimbat.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Masca de culoare nu a putut fi eliminată. Clipul tău rămâne neschimbat.';

  @override
  String get videoEditorChromaKeyApplying => 'Se aplică masca de culoare…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Acest dispozitiv nu poate afișa previzualizarea live. Setările tale se aplică oricum la export.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Șterge';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Șterge elementul selectat';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Cadre pe imagine';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cadre',
      one: '1 cadru',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Cadre';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count cadre pe imagine';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Cadru stop-motion $position din $total';
  }

  @override
  String get videoEditorEditLabel => 'Editează';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Editează elementul selectat';

  @override
  String get videoEditorDuplicateLabel => 'Duplichează';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplichează elementul selectat';

  @override
  String get videoEditorCombineLabel => 'Combină';

  @override
  String get videoEditorSeparateLabel => 'Separă';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Separă desenul în liniile sale';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Combină desenele selectate într-un singur strat';

  @override
  String get videoEditorSplitLabel => 'Împarte';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Împarte clipul selectat';

  @override
  String get videoEditorExtractAudioLabel => 'Extrage audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Extrage audio din clip și dezactivează sunetul originalului';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Nu se poate extrage audio: clipul nu este disponibil local.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Nu s-a putut extrage audio. Vă rugăm să încercați din nou.';

  @override
  String get videoEditorSpeedLabel => 'Viteză';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Setați viteza de redare pentru clipul selectat';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Setați viteza de redare pentru sunetul selectat';

  @override
  String get videoEditorReverseLabel => 'Invers';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Activați sau dezactivați redarea inversă pentru clipul selectat';

  @override
  String get videoEditorReverseProgressLabel => 'O clipă, inversăm clipul tău';

  @override
  String get videoEditorTransformLabel => 'Transformă';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Decupează, rotește sau întoarce clipul selectat';

  @override
  String get videoEditorTransformProgressLabel =>
      'O clipă, transformăm clipul tău';

  @override
  String get videoEditorTransformFailed =>
      'Clipul nu a putut fi transformat. Încearcă din nou.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Transformare imposibilă: clipul nu este disponibil local.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Decupează, rotește sau oglindește cadrul selectat';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'O clipă, îți transformăm cadrul';

  @override
  String get videoEditorTransformFrameFailed =>
      'Cadrul nu a putut fi transformat. Încearcă din nou.';

  @override
  String get videoEditorTransformRotateLabel => 'Rotește';

  @override
  String get videoEditorTransformFlipLabel => 'Întoarce';

  @override
  String get videoEditorTransformResetLabel => 'Resetează';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Aplică transformarea';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Anulează transformarea';

  @override
  String get videoEditorTransformPlayLabel => 'Redă';

  @override
  String get videoEditorTransformPauseLabel => 'Pauză';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Nu se poate inversa: clipul nu este disponibil local.';

  @override
  String get videoEditorReverseFailed =>
      'Nu s-a putut inversa clipul. Vă rugăm să încercați din nou.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Activează sau dezactivează bumerangul pentru clipul selectat';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Transformă clipurile selectate într-un bumerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'O clipă, îți facem bumerangul';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Un bumerang redă filmarea de două ori. Scurteaz-o mai întâi la $seconds s sau mai puțin.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Nu se poate face bumerangul: clipul nu este disponibil local.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Filmarea originală nu mai există, așa că acest clip rămâne un bumerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Nu s-a putut face bumerangul. Încearcă din nou.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilizează';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Activează sau dezactivează stabilizarea pentru clipul selectat';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'O clipă, stabilizăm clipul tău';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Mărește puțin imaginea ca să stabilizeze cadrul.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'O clipă, aducem înapoi originalul';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Nu se poate stabiliza: clipul nu este disponibil local.';

  @override
  String get videoEditorStabilizeFailed =>
      'Nu s-a putut stabiliza clipul. Încearcă din nou.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Filmarea originală nu mai există, așa că acest clip rămâne stabilizat.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Nu s-a putut dezactiva stabilizarea. Încearcă din nou.';

  @override
  String get videoEditorSpeedSheetTitle => 'Viteza clipului';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Viteza sunetului';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Viteză $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constantă';

  @override
  String get videoEditorSpeedModeCurve => 'Curbă';

  @override
  String get videoEditorSpeedSmoothTitle => 'Slow-motion fluid';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Amestecă cadrele ca slow-motion-ul să curgă. Mișcările rapide pot lăsa fantome.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Încetinește clipul sub 1× ca să-l netezești.';

  @override
  String get videoEditorSpeedCurveCustom => 'Personalizată';

  @override
  String get videoEditorSpeedCurveMontage => 'Montaj';

  @override
  String get videoEditorSpeedCurveHero => 'Erou';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Intrare rapidă';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Ieșire rapidă';

  @override
  String get videoEditorSpeedCurveHint =>
      'Trage un punct în sus ca să accelerezi, în jos ca să încetinești';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Punct de viteză $index din $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Durează $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Estompare';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Setează intrarea și ieșirea treptată pentru sunetul selectat';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Setează intrarea și ieșirea treptată pentru efectul selectat';

  @override
  String get videoEditorFadeSheetTitle => 'Intrare și ieșire treptată';

  @override
  String get videoEditorFadeInLabel => 'Intrare treptată';

  @override
  String get videoEditorFadeOutLabel => 'Ieșire treptată';

  @override
  String get videoEditorDuckingLabel => 'Atenuare';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Coboară sunetul selectat cât timp vorbește cineva';

  @override
  String get videoEditorFitClipsLabel => 'Potrivește clipurile';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Potrivește clipurile cu acest sunet';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Dezleagă clipurile de acest sunet';

  @override
  String get videoEditorClipsFitToSound =>
      'Clipurile se potrivesc cu sunetul. Dacă tai unul, celelalte se ajustează.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Clipurile au fost dezlegate de sunet.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Prea multe clipuri pentru acest sunet.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clipuri legate de acest sunet';

  @override
  String get videoEditorDuckingSheetTitle => 'Loc pentru voci';

  @override
  String get videoEditorDuckingSwitchLabel =>
      'Coboară cât timp vorbește cineva';

  @override
  String get videoEditorDuckingDescription =>
      'Se aude mai încet de fiecare dată când vorbește vocea off, apoi revine.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Înregistrează o voce off și sunetul acesta se va auzi mai încet când vorbești.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Cu cât mai încet';

  @override
  String get videoEditorVoiceEffectLabel => 'Voce';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Adaugă un efect de voce sunetului selectat';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Efecte de voce';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Veveriță';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Grav';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Ecou';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Sub apă';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Înălțime';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Exact cum a fost înregistrat';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Înalt și pițigăiat';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Grav și puternic';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Monoton și metalic';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'Revine iar și iar';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Răsună ca într-o sală mare';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Subțire, ca la un telefon vechi';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Tare și hârâit';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Înfundat și unduitor';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Lent, grav și visător';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Mai puțin zgomot';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Elimină fâșâitul, ventilatoarele și zgomotul din cameră';

  @override
  String get videoEditorVoiceEffectApplying => 'Se aplică efectul de voce';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Vocea nu a putut fi schimbată. Încearcă din nou.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Schimbă bașii, mediile și înaltele clipului selectat';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Schimbă bașii, mediile și înaltele sunetului selectat';

  @override
  String get videoEditorEqualizerSheetTitle => 'Egalizator';

  @override
  String get videoEditorEqualizerVoice => 'Voce clară';

  @override
  String get videoEditorEqualizerBassy => 'Mai mult bas';

  @override
  String get videoEditorEqualizerBright => 'Mai luminos';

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
      'Trage un punct în sus sau în jos';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Coboară $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Ridică $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Tranziție';

  @override
  String get videoEditorTransitionNone => 'Niciuna';

  @override
  String get videoEditorTransitionDissolve => 'Disolvare';

  @override
  String get videoEditorTransitionFadeToBlack => 'Estompare spre negru';

  @override
  String get videoEditorTransitionFadeToWhite => 'Estompare spre alb';

  @override
  String get videoEditorTransitionSlide => 'Glisare';

  @override
  String get videoEditorTransitionPush => 'Împingere';

  @override
  String get videoEditorTransitionWipe => 'Ștergere';

  @override
  String get videoEditorTransitionZoomIn => 'Apropiere';

  @override
  String get videoEditorTransitionZoomOut => 'Depărtare';

  @override
  String get videoEditorTransitionSpin => 'Rotire';

  @override
  String get videoEditorTransitionWhipPan => 'Panoramare rapidă';

  @override
  String get videoEditorTransitionBlur => 'Estompare';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Bliț';

  @override
  String get videoEditorTransitionIris => 'Iris';

  @override
  String get videoEditorTransitionStretch => 'Întindere';

  @override
  String get videoEditorTransitionLightLeak => 'Scurgere de lumină';

  @override
  String get videoEditorTransitionClockWipe => 'Ștergere tip ceas';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Ștergere diagonală';

  @override
  String get videoEditorTransitionFlip => 'Întoarcere';

  @override
  String get videoEditorTransitionCube => 'Cub';

  @override
  String get videoEditorTransitionInk => 'Cerneală';

  @override
  String get videoEditorTransitionGlass => 'Sticlă spartă';

  @override
  String get videoEditorTransitionWave => 'Val de apă';

  @override
  String get videoEditorTransitionSmoke => 'Fum';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Editează tranziția';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Tranziție în buclă';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Editează tranziția în buclă';

  @override
  String get videoEditorTransitionDuration => 'Durată';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Scurtată pentru a nu se suprapune cu tranziția alăturată.';

  @override
  String get videoEditorTransitionCurve => 'Curbă';

  @override
  String get videoEditorTransitionDirection => 'Direcție';

  @override
  String get videoEditorTransitionDirectionLeft => 'Stânga';

  @override
  String get videoEditorTransitionDirectionRight => 'Dreapta';

  @override
  String get videoEditorTransitionDirectionUp => 'Sus';

  @override
  String get videoEditorTransitionDirectionDown => 'Jos';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Sus stânga';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Sus dreapta';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Jos stânga';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Jos dreapta';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Curbă de animație $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animație';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Editează animația stratului';

  @override
  String get videoEditorKeyframeAdd => 'Adaugă cadru cheie';

  @override
  String get videoEditorKeyframeRemove => 'Elimină cadrul cheie';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Mergi la cadrul cheie de la $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Cadre cheie';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Editează cadrele cheie ale stratului';

  @override
  String get videoEditorKeyframesHint =>
      'Adaugă un cadru cheie, mută capul de redare, apoi mută, redimensionează sau rotește stratul. Stratul alunecă de la un cadru cheie la altul.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Adaugă un cadru cheie, mută capul de redare, apoi trage, apropie sau rotește videoclipul. Alunecă de la un cadru cheie la altul.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Mută, apropie și rotește clipul';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Capul de redare în clip';

  @override
  String get videoEditorTrackLabel => 'Urmărește';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Fă stratul să urmărească ceva ce se mișcă';

  @override
  String get videoEditorTrackRegionHint =>
      'Încadrează ce trebuie să urmărească';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Redimensionează cadrul';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Începe urmărirea';

  @override
  String get videoEditorTrackProgressLabel => 'Îl urmăresc prin clip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Urmărirea nu funcționează pe acest clip.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Nu s-a putut urmări. Încadrează ceva cu mai multe detalii.';

  @override
  String get videoEditorTrackFailed =>
      'Urmărirea nu a reușit. Încearcă din nou.';

  @override
  String get videoEditorTrackLostPartway =>
      'Pierdut din vedere pe parcurs. De acolo, stratul rămâne pe loc.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Fă efectul să urmărească ceva ce se mișcă';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Pierdut din vedere pe parcurs. De acolo, efectul rămâne pe loc.';

  @override
  String get videoEditorEffectFollowsFramed => 'Urmărește ce ai încadrat';

  @override
  String get videoEditorEffectStopFollowing => 'Oprește urmărirea';

  @override
  String get videoEditorLoopLabel => 'Aliniază bucla';

  @override
  String get videoEditorLoopSemanticLabel => 'Aliniază bucla';

  @override
  String get videoEditorLoopAlreadySmooth => 'Se repetă deja fluid în buclă.';

  @override
  String get videoEditorLoopFailed =>
      'Nu am putut verifica bucla. Încearcă din nou.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Bucla asta nu poate fi aliniată';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Aliniază bucla potrivește sfârșitul videoclipului tău cu începutul, ca să se repete fără un salt vizibil.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Aici, ultima imagine e prea diferită de prima. Merge cel mai bine când videoclipul se termină așa cum a început.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Are nevoie de clipuri video simple, fără tranziții, curbe de viteză, măști, cadre cheie, fotografii sau stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Merge doar pentru videoclipuri de până la $seconds secunde.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Ultima ta modificare încă se procesează. Încearcă din nou imediat.';

  @override
  String get videoEditorKeyframeEffect => 'Efect';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Mișcarea de la cadrul cheie $from la $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Intrare';

  @override
  String get videoEditorLayerAnimationLeave => 'Ieșire';

  @override
  String get videoEditorLayerAnimationFade => 'Estompare';

  @override
  String get videoEditorLayerAnimationScale => 'Scalare';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Scalare de la';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Buclă';

  @override
  String get videoEditorLayerAnimationWiggle => 'Legănare';

  @override
  String get videoEditorLayerAnimationBounce => 'Săritură';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Mașină de scris';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Cuvânt cu cuvânt';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Linie cu linie';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulsare';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Micșorare la';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Înclinare';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Înălțime';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Lateral';

  @override
  String get videoEditorLayerAnimationFlipOver => 'De sus în jos';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Punct personalizat';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Atinge videoclipul acolo de unde trebuie să gliseze';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Atinge videoclipul acolo unde trebuie să gliseze';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Finalizează editarea cronologiei';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Redă previzualizarea';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel =>
      'Pune previzualizarea pe pauză';

  @override
  String get videoEditorAudioUntitledSound => 'Sunet fără titlu';

  @override
  String get videoEditorAudioUseSound => 'Folosește';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Deschide detaliile sunetului';

  @override
  String get videoEditorAudioFileMissing =>
      'Fișierul audio nu mai este pe dispozitiv';

  @override
  String get videoEditorAudioUntitled => 'Fără titlu';

  @override
  String get videoEditorAudioAddAudio => 'Adaugă audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'Nu sunt sunete disponibile';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Sunetele vor apărea aici când creatorii vor partaja audio';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Nu s-au putut încărca sunetele';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Alege segmentul audio pentru videoclipul tău';

  @override
  String get videoEditorAudioSnapToBeat => 'Aliniază pe ritm';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de bătăi',
      few: '$count bătăi',
      one: '1 bătaie',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Durata buclei';

  @override
  String get videoEditorAudioCategoryCommunity => 'Comunitate';

  @override
  String get videoEditorAudioCategoryMySounds => 'Sunetele mele';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Efecte';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Instrument radieră';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Instrument marker';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Instrument creion';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Instrument neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Instrument curcubeu';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Instrument caligrafie';

  @override
  String get videoEditorTimelineLabel => 'Cronologie';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Evită să plasezi conținut în spatele acestor zone.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originale';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Nu am putut descărca animația pentru $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Nu am putut descărca un efect din acest videoclip. Previzualizarea rulează fără el.';

  @override
  String get videoEditorLookBlocked =>
      'Un efect din acest videoclip nu mai este disponibil și nu va mai apărea.';

  @override
  String get videoEditorEffectUnsupported =>
      'Un efect din acest videoclip nu funcționează pe acest dispozitiv și nu va apărea.';

  @override
  String get videoEditorStickersStill => 'Statice';

  @override
  String get videoEditorStickersAnimated => 'Animate';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Stickere statice sau animate';

  @override
  String get videoEditorStickerSearchHint => 'Caută stickere...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Menționare';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Sunet';

  @override
  String get videoEditorSocialStickerMentionSample => 'numeletau';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Alege pe cineva';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Persoana e menționată în postarea ta și primește o notificare.';

  @override
  String get videoEditorSocialStickerCrew => 'Gașcă';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first și $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count de persoane',
      few: '+$count persoane',
      one: '+$count persoană',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Ioana';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Andrei';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Adaugă pe cineva';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Elimină $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Trage pentru a reordona $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Adaugă cel puțin două persoane.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Nu mai încap alte persoane pe un sticker.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Fiecare persoană e menționată în postarea ta și primește o notificare.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Scrie un hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Se adaugă și la hashtagurile postării tale.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Un vers din melodie (opțional)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Adresă web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Titlu (opțional)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Adresa se adaugă la postarea ta.';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'Încă nu e o adresă web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Toate rețetele mele';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Titlu';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Alege una dintre listele tale publice. Cei care se uită ating stickerul și o deschid.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Încă n-ai liste publice. Aici apar listele pe care le faci publice în profilul tău.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Cei care se uită nu văd listele private. Fă una publică în profilul tău ca s-o alegi aici.';

  @override
  String get videoEditorSocialStickerChallenge => 'Provocare';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Cei care se uită ating stickerul, deschid provocarea și se pot alătura.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interactive';

  @override
  String get videoEditorSocialStickerCountdown => 'Numărătoare inversă';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Vara';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Pentru ce faci numărătoarea inversă?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Cei care se uită văd cât timp a mai rămas și pot seta un memento.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Momentul a trecut. Alege unul nou.';

  @override
  String get videoEditorSocialStickerRsvp => 'Vin și eu';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sesiune de skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Ce se întâmplă?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Cei care se uită pot spune că vin și primesc un memento când începe.';

  @override
  String get videoEditorSocialStickerReply => 'Răspuns';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Cei care se uită ating stickerul și văd la ce răspunzi.';

  @override
  String get videoEditorSocialStickerPoll => 'Sondaj';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Glisor';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Care?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Da';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Nu';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine s-a lansat în…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Cât de foame ți-e?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Pune o întrebare';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Răspunsul $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Elimină răspunsul $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Marchează răspunsul $number drept corect';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Adaugă un răspuns';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Cei care se uită văd rezultatele după ce votează. Voturile sunt publice.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Bifează răspunsul corect. Cei care se uită îl văd după ce aleg unul.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Cei care se uită trag emoji-ul ca să răspundă și văd unde ajunge în medie.';

  @override
  String get videoEditorSocialStickerQuestion => 'Întrebare';

  @override
  String get videoEditorSocialStickerAddYours => 'Rândul tău';

  @override
  String get videoEditorSocialStickerReplies => 'Răspunsuri';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Întreabă-mă orice';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'Arată-ți biroul';

  @override
  String get videoEditorSocialStickerRepliesSample =>
      'Răspunde cu un videoclip';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Întrebarea ta';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Ce să arate oamenii?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Titlu';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Răspunsurile îți vin ca mesaje private.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Cei care se uită răspund cu un videoclip al lor. Fiecare răspuns primește acest hashtag și trimite înapoi la videoclipul tău.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Arată cine a răspuns la acest videoclip cu un videoclip. Cei care se uită îl ating ca să vadă răspunsurile.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Cine poate răspunde';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Oricine';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Cercul de prieteni';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Doar eu';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Doar persoanele pe care le urmărești pot participa. Restul văd stickerul imediat ce participă cineva.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Stickerul arată doar răspunsurile video ale persoanelor pe care le urmărești. Restul îl văd imediat ce răspunde una dintre ele.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Doar tu poți participa. Nimeni altcineva nu vede stickerul până nu participi.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Stickerul arată doar propriile tale răspunsuri video. Nimeni altcineva nu îl vede până nu răspunzi.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Stickerul rămâne în acest chenar ca să-l poată atinge cei care se uită';

  @override
  String get videoEditorSocialStickerSoundNote => 'Notă';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Vinil';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Casetă';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Egalizator';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Player';

  @override
  String get videoEditorInfoStickerTime => 'Ora';

  @override
  String get videoEditorInfoStickerDate => 'Data';

  @override
  String get videoEditorInfoStickerLocation => 'Locație';

  @override
  String get videoEditorInfoStickerWeather => 'Vremea';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitudine';

  @override
  String get videoEditorInfoStickerBattery => 'Baterie';

  @override
  String get videoEditorInfoStickerStyleLight => 'Luminos';

  @override
  String get videoEditorInfoStickerStyleDark => 'Întunecat';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Verde';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Contur';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analogic';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Sticlă';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Galben';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Simplu';

  @override
  String get videoEditorInfoStickerChangePlace => 'Schimbă locul';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Căutarea locurilor nu este disponibilă pe acest dispozitiv.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Înregistrare · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Acum · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Azi · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Contor de zile';

  @override
  String get videoEditorInfoStickerSun => 'Soare';

  @override
  String get videoEditorInfoStickerMoon => 'Lună';

  @override
  String get videoEditorInfoStickerRecTimer => 'Cronometru REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Cameră video';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Ziua $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Ziua $day din $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Ziua';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Total zile (opțional)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Steag';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Glob';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Hartă';

  @override
  String get videoEditorInfoStickerMoonNew => 'Lună nouă';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Semilună în creștere';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Primul pătrar';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous =>
      'Lună gibboasă în creștere';

  @override
  String get videoEditorInfoStickerMoonFull => 'Lună plină';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous =>
      'Lună gibboasă în descreștere';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Ultimul pătrar';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent =>
      'Semilună în descreștere';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Caută un oraș sau un loc';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Nu am găsit niciun loc';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Nu am putut căuta locuri. Încearcă din nou.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'În video ajunge doar numele locului, niciodată poziția ta exactă.';

  @override
  String get videoEditorInfoStickerLoading => 'Se încarcă…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Nu am putut încărca. Încearcă din nou.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Date de la MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Pentru videoclipurile mai vechi nu există vremea, așa că aceasta este vremea de acum.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Însorit';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Noapte senină';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Parțial noros';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Înnorat';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Ceață';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Ploaie';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Averse';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Ninsoare';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Furtună';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Orele sunt în fusul orar al telefonului tău.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatură';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unitate';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Nivelul bateriei';

  @override
  String get videoEditorInfoStickerAdd => 'Adaugă sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Selectează fontul';

  @override
  String get videoEditorFontUnknown => 'Necunoscut';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Capul de redare trebuie să fie în clipul selectat pentru a împărți.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Taie începutul';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Taie finalul';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Trage mânerele pentru a ajusta durata clipului';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Se trage clipul $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clipul $index din $total, $duration secunde';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Apăsare lungă pentru reordonare';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Mută la stânga';

  @override
  String get videoEditorTimelineClipMoveRight => 'Mută la dreapta';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index din $total, selectat';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index din $total, neselectat';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Selectează';

  @override
  String get videoEditorMultiSelectSemanticLabel =>
      'Selectează mai multe clipuri';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Finalizează selecția';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipuri selectate',
      one: '1 clip selectat',
      zero: 'Niciun clip selectat',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Termină selectarea desenelor';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Șterge desenele selectate';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count desene selectate',
      one: '1 desen selectat',
      zero: 'Niciun desen selectat',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Termină selectarea stickerelor';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Șterge stickerele selectate';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de stickere selectate',
      few: '$count stickere selectate',
      one: '1 sticker selectat',
      zero: 'Niciun sticker selectat',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Combină stickerele selectate într-un singur strat';

  @override
  String get videoEditorCopyStyleLabel => 'Copiază stilul';

  @override
  String get videoEditorPasteStyleLabel => 'Lipește stilul';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Copiază stilul acestui clip';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Copiază stilul acestui strat';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Lipește stilul copiat pe acest clip';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Lipește stilul copiat pe acest strat';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Lipește stilul copiat pe clipurile selectate';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Lipește stilul copiat pe straturile selectate';

  @override
  String get videoEditorStyleCopied => 'Stil copiat';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Masca de culoare nu a putut fi lipită pe $count de clipuri. Restul stilului e aplicat.',
      few:
          'Masca de culoare nu a putut fi lipită pe $count clipuri. Restul stilului e aplicat.',
      one:
          'Masca de culoare nu a putut fi lipită pe $count clip. Restul stilului e aplicat.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de straturi selectate',
      few: '$count straturi selectate',
      one: '$count strat selectat',
      zero: 'Niciun strat selectat',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Șterge straturile selectate';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Termină selectarea straturilor';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Selectează mai multe straturi';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de stickere',
      few: '$count stickere',
      one: '1 sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Îmbină';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Îmbină clipurile selectate';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Șterge clipurile selectate';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Șterge cadrele selectate';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Inversează cadrele selectate';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplichează cadrele selectate';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Videoclipul tău trebuie să dureze cel puțin ${seconds}s — capturează încă câteva cadre.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Un moment, îți îmbinăm clipurile';

  @override
  String get videoEditorMergeFailed =>
      'Clipurile nu au putut fi îmbinate. Încearcă din nou.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Un moment, îți transformăm cadrele într-un clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Cadrele nu au putut fi transformate într-un clip. Cronologia ta rămâne neschimbată.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Un moment, îți transformăm clipul în cadre';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Clipul nu a putut fi transformat în cadre. Cronologia ta rămâne neschimbată.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Cadrele nu au putut fi găsite. Cronologia ta rămâne neschimbată.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Apasă lung pentru a trage';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Cronologie video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, selectat';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Închide selectorul de culoare';

  @override
  String get videoEditorPickColorTitle => 'Alege culoarea';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Confirmă culoarea';

  @override
  String get videoEditorEyedropperSemanticLabel =>
      'Alege o culoare din videoclip';

  @override
  String get videoEditorEyedropperHint =>
      'Atinge și trage pentru a alege o culoare';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Oprește alegerea culorii';

  @override
  String get videoEditorHueSemanticLabel => 'Nuanță';

  @override
  String get videoEditorLevelSemanticLabel => 'Nivel';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Dimensiunea pensulei';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Setări animație';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animație';

  @override
  String get videoEditorDrawFrameModeLabel => 'Desenează cadru cu cadru';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Fiecare desen apare o clipă, apoi îi ia locul următorul, ca într-un flipbook.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Durata cadrului';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Până la final';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Arată cadrele anterioare';

  @override
  String get videoEditorDrawOnionSkinOff => 'Dezactivat';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Cadrul $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Cadrul $current din $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Cadrul anterior';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Cadrul următor';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Închide detaliile postării';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Închide dialogul de ajutor';

  @override
  String get videoMetadataGotItButton => 'Am înțeles!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Limita de 64KB a fost atinsă. Elimină conținut pentru a continua.';

  @override
  String get videoMetadataExpirationLabel => 'Expirare';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Selectează timpul de expirare';

  @override
  String get videoMetadataScheduleLabel => 'Ora postării';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Alege ora postării';

  @override
  String get videoMetadataScheduleNow => 'Acum';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Diseară la $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Mâine la $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Alege data și ora';

  @override
  String get videoMetadataSchedulePickerTitle => 'Când să iasă?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Lasă cel puțin $minutes de minute.',
      few: 'Lasă cel puțin $minutes minute.',
      one: 'Lasă cel puțin $minutes minut.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'E la mai mult de $days de zile. Alege ceva mai apropiat.',
      few: 'E la mai mult de $days zile. Alege ceva mai apropiat.',
      one: 'E la mai mult de $days zi. Alege ceva mai apropiat.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Programează';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Programează videoclipul pentru $time';
  }

  @override
  String get videoAudienceLabel => 'Public';

  @override
  String get videoAudienceEveryone => 'Oricine';

  @override
  String get videoAudienceOnlyMe => 'Doar eu';

  @override
  String get videoAudienceLocalHelp =>
      'Se salvează în ciorne doar pe acest dispozitiv. Alege Oricine pentru a publica.';

  @override
  String get videoAudiencePrivateHelp =>
      'Încarcă videoclipul, dar numai tu îl poți vedea pe Divine. Îl poți face public mai târziu.';

  @override
  String get privateVideoUploaded =>
      'Videoclipul tău este încărcat și numai tu îl poți vedea. Pe profilul tău are un lacăt.';

  @override
  String get privateVideoHideTitle => 'Faci acest videoclip privat?';

  @override
  String get privateVideoHideMessage =>
      'Dispare din feeduri, din căutare și din profilul tău public de pe Divine. Aprecierile, comentariile și buclele se păstrează și revin dacă îl faci din nou public. Copiile din afara Divine sau cele salvate de alții pot rămâne online.';

  @override
  String get privateVideoHideConfirm => 'Fă-l privat';

  @override
  String get privateVideoHidden =>
      'Acum doar tu vezi acest videoclip pe Divine. În profilul tău apare cu un lacăt.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Videoclipul e ascuns acum pe Divine, dar fișierul se deschide în continuare cu linkul direct.';

  @override
  String get privateVideoFileOpenTitle => 'Fișierul video e încă deschis';

  @override
  String get privateVideoFileOpenMessage =>
      'Postarea e ascunsă, dar fișierul poate fi redat în continuare cu linkul direct.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'E posibil ca acest videoclip să nu fie ascuns complet';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Alții l-ar putea vedea în continuare sau ar putea deschide fișierul cu linkul direct. Dacă reîncercarea nu ajută, așteaptă câteva minute.';

  @override
  String get privateVideoChangeFailed =>
      'Nu am putut schimba cine vede acest videoclip. Încearcă din nou.';

  @override
  String get privateVideoLimitReached =>
      'Ai atins limita de videoclipuri private. Fă mai întâi unul public.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine nu are acest videoclip, așa că nu poate fi ascuns. Dacă tocmai l-ai postat, încearcă din nou peste câteva minute.';

  @override
  String get privateVideoShowTitle => 'Faci acest videoclip public?';

  @override
  String get privateVideoShowMessage =>
      'Îl poate vedea din nou oricine, cu aprecieri, comentarii și bucle. Poate dura până la 10 minute până apare peste tot.';

  @override
  String get privateVideoPostMessage =>
      'Va fi postat acum și toată lumea îl va putea vedea.';

  @override
  String get privateVideoShowConfirm => 'Fă-l public';

  @override
  String get privateVideoPublicAgain =>
      'Videoclipul tău e din nou public. Poate dura până la 10 minute până apare peste tot.';

  @override
  String get privateVideoNotice => 'Doar tu vezi acest videoclip pe Divine.';

  @override
  String get privateVideoNotFound =>
      'Acesta nu e unul dintre videoclipurile tale private.';

  @override
  String get profilePrivateLabel => 'Privat';

  @override
  String get profilePrivateLoadFailed =>
      'Nu am putut încărca videoclipurile tale private';

  @override
  String get videoMetadataTitleLabel => 'Titlu';

  @override
  String get videoMetadataDescriptionLabel => 'Descriere';

  @override
  String get videoMetadataTagsLabel => 'Etichete';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Șterge eticheta $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Avertisment de conținut';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Selectează avertismente de conținut';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Selectează tot ce se aplică conținutului tău';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Rămâne activ: videoclipul tău are un efect intermitent';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Rămâne activ: videoclipul tău clipește rapid';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Se verifică dacă videoclipul tău clipește…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Rămâne activ: nu s-a putut verifica dacă videoclipul tău clipește';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Am adăugat un avertisment de lumini intermitente';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Videoclipul tău clipește suficient de repede încât să afecteze persoanele sensibile la lumina intermitentă.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Permite altora să salveze și să reutilizeze audio-ul acestui videoclip.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Permite altora să folosească acest videoclip';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Îl pot adăuga la clipurile lor și îl pot publica, menționându-te.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Licența acestui sunet nu permite reutilizarea.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Videoclipul tău e publicat, dar sunetul nu. Editează videoclipul ca să îl împarți.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Colaboratori';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Adaugă colaborator';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Urmăritori reciproci';

  @override
  String get videoMetadataInspiredByLabel => 'Inspirat de';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Setează inspirat de';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Nu se poate face referire la acest creator.';

  @override
  String get videoMetadataPostDetailsTitle => 'Detalii postare';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Salvat în bibliotecă';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Salvare eșuată';

  @override
  String get videoMetadataGoToLibraryButton => 'Mergi la bibliotecă';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Buton salvează pentru mai târziu';

  @override
  String get videoMetadataSavingVideoHint => 'Se salvează videoclipul...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Salvează videoclipul în schițe și $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Salvează videoclipul în schițe. Încă nu există un videoclip randat, deci nicio copie în $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Salvează pentru mai târziu';

  @override
  String get videoMetadataPostSemanticLabel => 'Buton publică';

  @override
  String get videoMetadataPublishVideoHint => 'Publică videoclipul în feed';

  @override
  String get videoMetadataPostingVideoHint => 'Îți pregătim videoclipul';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Distribuie și în feedul meu';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Oprit păstrează acest videoclip doar în firul de comentarii.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Completează formularul pentru a activa';

  @override
  String get videoMetadataPostButton => 'Publică';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Deschide ecranul de previzualizare a postării';

  @override
  String get videoMetadataShareTitle => 'Distribuie';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Detalii videoclip';

  @override
  String get videoMetadataClassicDoneButton => 'Gata';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Redă previzualizarea';

  @override
  String get videoMetadataPausePreviewSemanticLabel =>
      'Pune previzualizarea pe pauză';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Închide previzualizarea videoclipului';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Elimină';

  @override
  String get fullscreenFeedRemovedMessage => 'Videoclip eliminat';

  @override
  String get fullscreenFeedEmptyMessage => 'Nu mai e nimic de redat aici';

  @override
  String get settingsBadgesTitle => 'Insigne';

  @override
  String get settingsBadgesSubtitle =>
      'Acceptă premii și verifică starea insignelor emise.';

  @override
  String get badgesTitle => 'Insigne';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Urmărește comunitatea';

  @override
  String get badgeSubscribedAction => 'Urmărești comunitatea';

  @override
  String get badgeAcceptedHoldersTitle => 'Oameni din această comunitate';

  @override
  String get badgeSubscriptionLoadError =>
      'Abonamentele tale la insigne nu au putut fi încărcate. Încearcă din nou.';

  @override
  String get badgesLoadError => 'N-am putut încărca insignele';

  @override
  String get badgesUpdateError => 'N-am putut actualiza insigna';

  @override
  String get badgesAwardedEmptyTitle => 'Încă niciun premiu cu insignă';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Când cineva îți acordă o insignă Nostr, va ajunge aici.';

  @override
  String get badgesStatusAccepted => 'Acceptată';

  @override
  String get badgesStatusNotAccepted => 'Neacceptată';

  @override
  String get badgesActionRemove => 'Elimină';

  @override
  String get badgesActionAccept => 'Acceptă';

  @override
  String get badgesActionReject => 'Respinge';

  @override
  String get badgesIssuedEmptyTitle => 'Încă nicio insignă emisă';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Insignele pe care le emiți vor afișa aici starea de acceptare.';

  @override
  String get badgesIssuedNoRecipients =>
      'Niciun destinatar găsit pentru acest premiu.';

  @override
  String get badgesRecipientAcceptedStatus => 'Acceptată de destinatar';

  @override
  String get badgesRecipientWaitingStatus => 'Se așteaptă destinatarul';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ascunse ($count)',
      one: 'Ascunsă (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Restaurează';

  @override
  String get badgesHiddenSnackbar => 'Insignă ascunsă';

  @override
  String get badgesHiddenSnackbarUndo => 'Anulează';

  @override
  String get badgesTabAwarded => 'Primite';

  @override
  String get badgesTabCreated => 'Create';

  @override
  String get badgesTabIssued => 'Acordate';

  @override
  String get badgesCreateAction => 'Insignă nouă';

  @override
  String get badgesCreatedEmptyTitle => 'Nicio insignă creată încă';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Creează una și dă-i-o cuiva care o merită.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Acordată la $count persoane',
      one: 'Acordată unei persoane',
      zero: 'Încă neacordată',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Insignă nouă';

  @override
  String get badgeEditorEditTitle => 'Editează insigna';

  @override
  String get badgeEditorNameLabel => 'Nume';

  @override
  String get badgeEditorNameHint => 'Fură scena';

  @override
  String get badgeEditorIdentifierLabel => 'Identificator';

  @override
  String get badgeEditorIdentifierHelp =>
      'Face parte din adresa insignei, deci rămâne fix după ce insigna există.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Ai deja o insignă cu acest identificator. Editeaz-o pe aceea — publicarea aici ar înlocui-o.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Fiecare insignă are nevoie de un identificator — scrie-l tu dacă numele nu l-a completat.';

  @override
  String get badgeEditorDescriptionLabel => 'Descriere';

  @override
  String get badgeEditorDescriptionHint =>
      'Pentru cine fură scena cu un singur loop.';

  @override
  String get badgeEditorArtworkLabel => 'Grafică';

  @override
  String get badgeEditorArtworkAdd => 'Adaugă grafică';

  @override
  String get badgeEditorArtworkReplace => 'Înlocuiește';

  @override
  String get badgeEditorArtworkError => 'Imaginea nu a putut fi încărcată';

  @override
  String get badgeEditorArtworkRequired =>
      'Fiecare insignă are nevoie de o grafică.';

  @override
  String get badgeEditorArtworkRemove => 'Elimină grafica';

  @override
  String get badgeEditorArtworkSheetTitle => 'Grafica insignei';

  @override
  String get badgeDetailDeleteAction => 'Șterge insigna';

  @override
  String get badgeDetailDeleteTitle => 'Ștergi această insignă?';

  @override
  String get badgeDetailDeleteBody =>
      'Asta cere releelor să renunțe la insignă și la toate acordările făcute de tine. Releele pot refuza, iar cine a fixat-o o păstrează pe profil până o scoate singur.';

  @override
  String get badgeDetailDeleteConfirm => 'Șterge';

  @override
  String get badgeEditorSaveAction => 'Publică insigna';

  @override
  String get badgeEditorSaveError => 'Insigna nu a putut fi publicată';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays nu au răspuns, așa că publicarea ar putea înlocui o insignă pe care nu o vedem. Nu s-a publicat nimic. Încearcă din nou sau elimină acele relay-uri.',
      few:
          '$relays nu au răspuns, așa că publicarea ar putea înlocui o insignă pe care nu o vedem. Nu s-a publicat nimic. Încearcă din nou sau elimină acele relay-uri.',
      one:
          '$relays nu a răspuns, așa că publicarea ar putea înlocui o insignă pe care nu o vedem. Nu s-a publicat nimic. Încearcă din nou sau elimină acel relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Relay-ul Divine nu a răspuns, așa că publicarea ar putea înlocui o insignă pe care nu o vedem. Nu s-a publicat nimic. Încearcă din nou în scurt timp.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Nu am putut contacta niciunul dintre relay-urile tale, așa că nu s-a publicat nimic. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Insigna asta nu mai este pe relay-urile tale, așa că nu e nimic de actualizat. Poate a fost ștearsă în altă aplicație.';

  @override
  String get relaysManageAction => 'Gestionează relay-urile';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays nu au răspuns, așa că nu s-a schimbat nimic. Încearcă din nou sau elimină acele relay-uri.',
      few:
          '$relays nu au răspuns, așa că nu s-a schimbat nimic. Încearcă din nou sau elimină acele relay-uri.',
      one:
          '$relays nu a răspuns, așa că nu s-a schimbat nimic. Încearcă din nou sau elimină acel relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Relay-ul Divine nu a răspuns, așa că nu s-a schimbat nimic. Încearcă din nou în scurt timp.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Nu am putut contacta niciunul dintre relay-urile tale, așa că nu s-a schimbat nimic. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get badgeEditorLoadError => 'Această insignă nu a putut fi încărcată';

  @override
  String get badgeDetailTitle => 'Insignă';

  @override
  String get badgeDetailMadeBy => 'Creată de';

  @override
  String get badgeDetailWatchSeriesAction =>
      'Vezi seria cu cele mai bune momente';

  @override
  String get badgeDetailRecipientsTitle => 'Acordată';

  @override
  String get badgeDetailNoRecipients => 'Încă nu o are nimeni.';

  @override
  String get badgeDetailAwardAction => 'Acordă această insignă';

  @override
  String get badgeDetailEditAction => 'Editează insigna';

  @override
  String get badgeDetailShareAction => 'Distribuie';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Vezi insigna asta pe Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Retrage insigna';

  @override
  String get badgeDetailRevokeTitle => 'Retragi această insignă?';

  @override
  String get badgeDetailRevokeBody =>
      'Asta cere releelor să renunțe la acordarea făcută acestei persoane. Releele pot refuza, iar dacă a fixat deja insigna, ea rămâne pe profil până o scoate singură. Oricum ar fi, nu primește nicio notificare.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Asta cere releelor să renunțe la acordarea pe care ți-ai făcut-o și scoate insigna de pe profilul tău. Dacă releele refuză ștergerea, nu se schimbă nimic.';

  @override
  String get badgeDetailRevokeConfirm => 'Retrage';

  @override
  String get badgeDetailRevokeSuccess => 'Insignă retrasă';

  @override
  String get badgeDetailBlockClaimantsAction => 'Blochează cine poartă insigna';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Blochează cine poartă insigna';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Nu am putut încărca cine poartă această insignă';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Nimeni nu poartă această insignă acum';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Nu am găsit pe nimeni de blocat acum.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blochezi $count de conturi?',
      few: 'Blochezi $count conturi?',
      one: 'Blochezi 1 cont?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Asta blochează cele $count de conturi care poartă acum această insignă. Postările lor nu vor mai apărea în feedurile tale și nu vor fi notificate.',
      few:
          'Asta blochează cele $count conturi care poartă acum această insignă. Postările lor nu vor mai apărea în feedurile tale și nu vor fi notificate.',
      one: 'Asta blochează contul care poartă acum această insignă. Postările lui nu vor mai apărea în feedurile tale și nu va fi notificat.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blochează $count de conturi',
      few: 'Blochează $count conturi',
      one: 'Blochează 1 cont',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Blochează viitorii deținători';

  @override
  String get badgeAutoBlockHelp =>
      'Acest dispozitiv verifică cine a acceptat insigna când revii. Blocările se sincronizează între dispozitive. Dacă dezactivezi opțiunea în Siguranță, blocările existente rămân active.';

  @override
  String get badgeAutoBlockEnabled =>
      'Blocarea automată este activă pentru această insignă.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Am blocat cine poartă insigna';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Nu am putut bloca cine poartă insigna';

  @override
  String get badgeDetailLoadError => 'Această insignă nu a putut fi încărcată';

  @override
  String get badgeDetailMissing => 'Nu găsim insigna pe niciun releu.';

  @override
  String get badgeDetailActionError => 'Nu a mers';

  @override
  String get badgeAwardTitle => 'Acordă insigna';

  @override
  String get badgeAwardPickAction => 'Alege persoane';

  @override
  String get badgeAwardManualLabel => 'Sau lipește chei';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Alege cel puțin o persoană.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Acordă la $count persoane',
      one: 'Acordă unei persoane',
      zero: 'Acordă insigna',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Acordă';

  @override
  String get badgeAwardToProfileAwarded => 'Acordată';

  @override
  String get badgeAwardToProfileSuccess => 'Insignă acordată';

  @override
  String get profileBadgeAwardedBy => 'Acordată de';

  @override
  String get profileBadgeRecipients => 'Destinatari';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+încă $count';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Insigna $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Insignă';

  @override
  String get profileBadgeFooterBody =>
      'Insignele sunt mici recompense pe care oricine le poate crea pe Nostr. Dăruiește una unui prieten, unui creator sau cuiva care ți-a făcut ziua mai bună.';

  @override
  String get profileBadgeFooterLink => 'Fă-ți propria insignă';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Ghid pentru familii';

  @override
  String get minorAccountReviewWelcomeTitle =>
      'Încă nu ai 16 ani? E în regulă.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Mai avem nevoie de un pas';

  @override
  String get minorAccountReviewModerationBody =>
      'Ni s-a cerut să ne uităm mai atent la acest cont fiindcă ar putea aparține unei persoane sub 16 ani. Acest flux păstrează pașii următori privați și îți arată drumul potrivit pentru vârsta ta.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Regulile nu sunt aceleași peste tot';

  @override
  String get minorAccountReviewRulesBody =>
      'Țările și regiunile tratează diferit folosirea rețelelor sociale de către adolescenți. De aceea le cerem familiilor să încetinească, să verifice faptele și să aleagă împreună pasul următor.';

  @override
  String get minorAccountReviewApproachTitle => 'Cum vede Divine lucrurile';

  @override
  String get minorAccountReviewApproachBody =>
      'Credem că obiceiurile sănătoase cu tehnologia vin din a te opri, a reflecta și a-ți muta atenția spre lucruri mai bune, nu din a-i spiona pe copii sau a-i transforma pe părinți în supraveghetori. Și cercetările susțin asta.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Mai multe pentru familii';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Citește politica Divine pentru copii';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Vezi ghidul Divine pentru familii, cu sfaturi practice, instrumente de discuție și resurse care îi ajută pe adolescenți să folosească rețelele sociale mai în siguranță.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Obține ghiduri și sfaturi pentru familii';

  @override
  String get minorAccountReviewFooter =>
      'Dacă ai 16 ani sau mai mult și ai ajuns aici din greșeală, contactează asistența Divine ca să verifice un om real.';

  @override
  String get minorAccountReviewTitle => 'Verificarea contului';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Se verifică starea contului...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Așteaptă puțin cât confirmăm starea actuală a verificării acestui cont.';

  @override
  String get minorAccountReviewDefaultTitle =>
      'E necesară verificarea contului';

  @override
  String get minorAccountReviewDefaultBody =>
      'Trebuie să verificăm acest cont înainte să poată folosi Divine normal.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ID caz: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ID caz';

  @override
  String get minorAccountReviewRestrictionsTitle => 'Ce e restricționat acum';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Postarea și publicarea sunt oprite';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Comentariile, aprecierile, repostările și urmăririle sunt oprite';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Începerea și răspunsul la mesajele obișnuite sunt oprite';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Asistența și mesajul de la moderare rămân disponibile';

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
      'Deschide mesajul de la moderare';

  @override
  String get minorAccountReviewOpenReviewPage =>
      'Deschide pagina de verificare';

  @override
  String get minorAccountReviewCheckAgain => 'Verifică din nou';

  @override
  String get minorAccountReviewLogOut => 'Deconectează-te';

  @override
  String get minorAccountReviewNextStepTitle => 'Pasul următor';

  @override
  String get minorAccountReviewNextStepBody =>
      'Deschide centrul de asistență sau mesajul de la moderare dacă ai nevoie de ajutor cu această verificare.';

  @override
  String get minorAccountReviewInProgressTitle => 'Verificare în curs';

  @override
  String get minorAccountReviewInProgressBody =>
      'Deocamdată avem ce ne trebuie. Echipa noastră analizează acest caz înainte de a reda accesul normal la cont.';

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
  String get minorAccountReviewUnder13Title => 'Conturi sub 13 ani';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Dacă acest cont aparține unei persoane sub 13 ani, un părinte sau tutore trebuie să scrie la $supportEmail și să includă ID-ul cazului.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Încă nu îți putem da un cont';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine nu e construit pentru copii sub 13 ani, iar regulile rețelelor sociale din întreaga lume ne leagă mâinile.\n\nMulte lucruri de pe internet te împing să minți ca să obții ce vrei, iar noi detestăm asta. E lecția greșită pentru viață și nu ți-o vom preda aici.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Ce poate face familia ta în schimb';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Un părinte sau tutore poate deține contul și poate posta, iar tu poți apărea liniștit în videoclipuri alături de ei. Vrem ca familiile să se bucure de Divine așa cum le e lor bine.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Când împlinești 13 ani';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'În funcție de regulile din locul unde trăiești, s-ar putea să poți reveni și să ceri propriul cont. În acel caz, dacă ai între 13 și 15 ani, îți va trebui acordul unui părinte sau tutore.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'De ce nu îți spunem doar să dai înapoi';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'O mare parte din internet este construită ca să răsplătească oamenii pentru că spun orice îi trece de poartă. Noi nu credem că e grozav așa. Da, ai putea da înapoi și spune că ești mai mare decât ești, dar asta nu ar fi cinstit, iar noi n-o să te învățăm să minți ca să obții ce vrei.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Încercăm să ajutăm tinerii să folosească Divine în moduri sănătoase și pozitive pentru ei și pentru cei din jurul lor. De asemenea, trebuie să respectăm legi care sunt diferite în locuri diferite. Așa că, dacă ai sub 13 ani, răspunsul este că nu poți avea propriul cont astăzi.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Instrucțiuni de asistență pentru părinți';

  @override
  String get minorAccountReviewErrorTitle =>
      'Nu am putut încărca starea verificării contului tău.';

  @override
  String get minorAccountReviewErrorBody => 'Încearcă din nou în scurt timp.';

  @override
  String get minorAccountReviewTryAgain => 'Încearcă din nou';

  @override
  String get minorAccountReviewBackToReview => 'Înapoi la verificarea contului';

  @override
  String get minorAccountReviewUnder13SupportTitle =>
      'Asistență pentru părinți';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Un părinte sau tutore trebuie să contacteze Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Pentru conturile care par să aparțină unor persoane sub 13 ani, pasul următor e contactul prin e-mail al părintelui sau tutorelui.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'E-mail asistență';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'Copiază e-mailul de asistență';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'E-mailul de asistență a fost copiat';

  @override
  String get minorAccountReviewCopyCaseId => 'Copiază ID-ul cazului';

  @override
  String get minorAccountReviewCaseIdCopied => 'ID-ul cazului a fost copiat';

  @override
  String get minorAccountReviewUnavailable => 'Indisponibil';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Roagă părintele sau tutorele să includă ID-ul cazului și să explice că ia legătura cu Divine în legătură cu această verificare a contului.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Verificare cont sub 13 ani pentru cazul $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Bună ziua, echipă de asistență Divine,\n\nsunt părintele sau tutorele unui copil sub 13 ani și vă scriu despre cazul de verificare a contului $caseId.\n\nMulțumesc.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulare verificare cont de minor';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Starea curentă';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Restricționat ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Activ';

  @override
  String get devOptionsMinorReviewStateLoading => 'Se încarcă...';

  @override
  String get devOptionsMinorReviewStateError => 'Eroare la încărcarea stării';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Șterge suprascrierea simulării';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Folosește din nou backendul sau starea activă implicită';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Simulează cazul de verificare 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Cont restricționat cu traseu de contact al părintelui';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simulează cazul de asistență sub 13 ani';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Cont restricționat cu instrucțiuni doar prin e-mailul părintelui';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simularea verificării contului de minor a fost ștearsă';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Cazul simulat de asistență sub 13 ani a fost activat';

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
      'Simulare minor protejat';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Starea curentă';

  @override
  String get devOptionsProtectedMinorStateProtected => 'Minor protejat (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Neprotejat';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Se încarcă…';

  @override
  String get devOptionsProtectedMinorStateError => 'Eroare la citirea stării';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Fără suprascriere (starea reală a contului)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Suprascriere: protejat forțat';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Suprascriere: neprotejat forțat';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simulează minor protejat (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Forțează starea de minor protejat ca să testezi protecțiile #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simulează persoană majoră';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Forțează neprotejat (un „nu” explicit, diferit de lipsa suprascrierii)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Șterge suprascrierea';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Revino la starea reală a contului dată de Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Starea de minor protejat a fost forțată';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Starea de minor protejat a fost dezactivată';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Suprascrierea de minor protejat a fost ștearsă';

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
  String get commentsRecordVideoButtonLabel => 'Înregistrează comentariu video';

  @override
  String get commentsOpenVideoLabel => 'Deschide comentariul video';

  @override
  String get commentsMuteVideoReplyLabel =>
      'Dezactivează sunetul răspunsului video';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'Activează sunetul răspunsului video';

  @override
  String get commentsOpenReplyParentLabel =>
      'Deschide videoclipul la care răspunde';

  @override
  String get commentsReplyParentSectionTitle => 'Ca răspuns la';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Răspuns la $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Răspuns la videoclip';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Cont $platform verificat: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Conturi verificate';

  @override
  String get profileEditGetVerifiedCta => 'Verifică-te';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Conectează-ți conturile de social media ca lumea să știe că ești tu.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Vizitează site-ul: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Nu am putut deschide site-ul';

  @override
  String get videoMetadataEditCoverTitle => 'Editează coperta';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Renunță la modificările copertei';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Folosește cadrul selectat drept copertă video';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Parcurge videoclipul pentru a selecta cadrul copertei';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episodul $number din $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Taie aici';

  @override
  String get videoEditorSeriesRemoveCut => 'Elimină tăietura';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Tăietură între episodul $first și episodul $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Serie 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Un minut, în episoade';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Videoclipurile Divine durează cel mult 6,3 secunde, așa că minutul tău e tăiat în episoade publicate în ordine ca o serie. Vrei alte tăieturi? Mută-le sau adaugă altele în editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Caută sau adaugă etichete';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Adaugă etichete pentru ca alții să-ți descopere videoclipul';

  @override
  String get videoMetadataTagsPickerNoResults => 'Nicio etichetă potrivită';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtagurile pot avea până la $max de caractere.',
      few: 'Hashtagurile pot avea până la $max caractere.',
      one: 'Hashtagurile pot avea până la $max caracter.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Poți adăuga până la $max de hashtaguri.',
      few: 'Poți adăuga până la $max hashtaguri.',
      one: 'Poți adăuga până la $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Poți adăuga până la $max de hashtaguri.',
      few: 'Poți adăuga până la $max hashtaguri.',
      one: 'Poți adăuga până la $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Șterge $count ca să faci loc.',
      few: 'Șterge $count ca să faci loc.',
      one: 'Șterge unul ca să faci loc.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count din $max de caractere',
      few: '$count din $max caractere',
      one: '$count din $max caracter',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Adaugă „#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, dintr-un sticker din videoclipul tău';
  }

  @override
  String get authUnder16Prefix => 'Încă n-ai 16 ani? E în regulă. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Iată de ce';

  @override
  String get generalSettingsHoldToRecord => 'Ține apăsat pentru a înregistra';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Înregistrarea începe când ții apăsat și se oprește când eliberezi';

  @override
  String get settingsBackUpRecordings => 'Salvează înregistrările în galerie';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Salvează o copie a fiecărei înregistrări noi în galeria ta. Alte aplicații și backupurile foto din cloud o pot vedea acolo.';

  @override
  String get settingsMirrorFrontCamera => 'Oglindește camera frontală';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Salvează clipurile de pe camera frontală așa cum apar în previzualizare. Textul din cadru se citește invers.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de videoclipuri publicate pe profilul tău',
      few: '$count videoclipuri publicate pe profilul tău',
      one: 'Videoclip publicat pe profilul tău',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Trimite mesajul';

  @override
  String get emojiPickerSearchHint => 'Căutare';

  @override
  String get emojiCategoryRecent => 'Recente';

  @override
  String get emojiCategorySmileys => 'Emoticoane și persoane';

  @override
  String get emojiCategoryAnimals => 'Animale și natură';

  @override
  String get emojiCategoryFood => 'Mâncare și băutură';

  @override
  String get emojiCategoryActivities => 'Activități';

  @override
  String get emojiCategoryTravel => 'Călătorii și locuri';

  @override
  String get emojiCategoryObjects => 'Obiecte';

  @override
  String get emojiCategorySymbols => 'Simboluri';

  @override
  String get emojiCategoryFlags => 'Steaguri';

  @override
  String get videoEditorMarkerLabel => 'Marcator';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Adaugă marcator pe cronologie';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Elimină marcatorul de pe cronologie';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Elimină marcatorul de la capul de redare';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Ștergi marcatorul?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Aceasta elimină marcatorul de pe cronologie. Editarea rămâne intactă.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Dezactivați sau activați sunetul tuturor pistelor';

  @override
  String get videoEditorSplitFailed =>
      'Împărțire eșuată. Vă rugăm să încercați din nou.';

  @override
  String get videoEditEditSubtitles => 'Editează subtitrările';

  @override
  String get subtitleEditorTitle => 'Editează subtitrările';

  @override
  String get subtitleEditorSave => 'Salvează';

  @override
  String get subtitleEditorProcessing =>
      'Subtitrările sunt încă în curs de generare. Revino într-o clipă.';

  @override
  String get subtitleEditorNoSpeech =>
      'Nu s-a detectat vorbire în acest videoclip, deci nu e nimic de subtitrat.';

  @override
  String get subtitleEditorWriteOwn => 'Scrie-le tu';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Acest videoclip are deja subtitrări. Dacă scrii altele noi, salvarea le înlocuiește pe cele vechi.';

  @override
  String get subtitleEditorAddCue => 'Adaugă o linie';

  @override
  String get subtitleEditorRemoveCue => 'Șterge această linie';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Videoclipul nu poate fi redat acum, dar tot poți corecta subtitrările.';

  @override
  String get subtitleEditorPlayPreview => 'Redă videoclipul';

  @override
  String get subtitleEditorPausePreview => 'Pune videoclipul pe pauză';

  @override
  String get subtitleEditorInvalidHint =>
      'Fiecare linie are nevoie de text și de un sfârșit după început.';

  @override
  String get subtitleEditorLoadError =>
      'Nu am putut încărca subtitrările. Încearcă din nou.';

  @override
  String get subtitleEditorSaveSuccess => 'Subtitrări actualizate';

  @override
  String get subtitleEditorSaveError =>
      'Nu am putut salva subtitrările. Încearcă din nou.';

  @override
  String get subtitleEditorRetry => 'Reîncearcă';

  @override
  String get subtitleEditorCueHint => 'Text de subtitrare';

  @override
  String get imageCropEditorRotateLabel => 'Rotește';

  @override
  String get imageCropEditorFlipLabel => 'Întoarce';

  @override
  String get imageCropEditorResetLabel => 'Resetează';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Anulează decuparea';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Aplică decuparea';

  @override
  String get imageCropEditorProcessing => 'Se aplică decuparea…';

  @override
  String get backgroundUploadNotificationTitle => 'Se încarcă videoclipul';

  @override
  String get monetizationSettingsTitle => 'Sprijin pentru creatori';

  @override
  String get monetizationSettingsSubtitle =>
      'Adaugă linkuri pentru bacșiș și abonament';

  @override
  String get monetizationSettingsIntroTitle => 'Doar linkuri externe';

  @override
  String get monetizationSettingsIntroBody =>
      'Adaugă destinații pe care le controlezi tu. Divine nu gestionează niciodată plata și nu deblochează conținut în aplicație prin aceste linkuri.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de linkuri active în profilul tău',
      few: '$count linkuri active în profilul tău',
      one: '1 link activ în profilul tău',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Trimite un bacșiș';

  @override
  String get monetizationSettingsSubscriptionSection => 'Abonează-te / susține';

  @override
  String get monetizationSettingsSave => 'Salvează linkurile de sprijin';

  @override
  String get monetizationSettingsSaving => 'Se salvează...';

  @override
  String get monetizationSettingsSaved =>
      'Linkurile de sprijin au fost actualizate';

  @override
  String get monetizationSettingsSaveFailed =>
      'Nu am putut salva linkurile de sprijin. Verifică conexiunea și încearcă din nou.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Adaugă un identificator sau un URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Linkul acesta nu pare corect.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Folosește un link pentru acest furnizor.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag sau link cash.app';

  @override
  String get monetizationSettingsHintPayPal =>
      'Identificator sau link PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Identificator sau link Venmo';

  @override
  String get monetizationSettingsHintPatreon =>
      'Identificator sau link Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Domeniu sau link Substack';

  @override
  String get monetizationSettingsHintMedium => 'Identificator sau link Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Identificator sau link Open Collective';

  @override
  String get profileSupportSheetTitle => 'Susține acest creator';

  @override
  String get profileSupportSheetBody =>
      'Aceste linkuri se deschid în afara Divine. Nimic de aici nu deblochează conținut în aplicație.';

  @override
  String get profileSupportTipSection => 'Trimite un bacșiș';

  @override
  String get profileSupportSubscriptionSection => 'Abonează-te / susține';

  @override
  String get profileSupportButtonLabel => 'Susține';

  @override
  String get monetizationTipsSettingsTitle => 'Bacșișuri';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Adaugă linkuri opționale pentru bacșiș';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Doar bacșișuri opționale';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Bacșișurile sunt cadouri opționale între utilizatori. Ele nu deblochează conținut, abonamente, funcții, clasare, vizibilitate sau acces în Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de linkuri active pentru bacșiș în profilul tău',
      few: '$count linkuri active pentru bacșiș în profilul tău',
      one: '1 link activ pentru bacșiș în profilul tău',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Salvează linkurile pentru bacșiș';

  @override
  String get monetizationTipsSettingsSaved =>
      'Linkurile pentru bacșiș au fost actualizate';

  @override
  String get profileTipButtonLabel => 'Bacșiș';

  @override
  String get profileTipSheetTitle => 'Dă bacșiș acestui creator';

  @override
  String get profileTipSheetBody =>
      'Linkurile pentru bacșiș se deschid în afara Divine. Sunt opționale și nu deblochează conținut, abonamente, funcții sau acces în Divine.';

  @override
  String get settingsStorageTitle => 'Stocare';

  @override
  String get settingsStorageUsedByDivine => 'Folosit de Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Alte aplicații și sistem';

  @override
  String get settingsStorageFreeLegend => 'Spațiu liber';

  @override
  String get settingsStorageFreeUpSpace => 'Eliberează spațiu';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Eliberează $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Clipurile și schițele tale rămân.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Eliberezi $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Se șterg videoclipurile din cache, miniaturile și fișierele pe care nu le mai folosește niciun clip sau nicio schiță. Clipurile și schițele tale rămân.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Eliberează';

  @override
  String settingsStorageFreedUp(String size) {
    return 'S-au eliberat $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Cache video';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Videoclipurile pe care le vezi sunt păstrate o vreme ca să pornească imediat data viitoare.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automat, până la $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Până la $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Rezolvă probleme';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Verifică clipurile sau resetează datele aplicației';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri nu pot fi redate',
      few: '$count clipuri nu pot fi redate',
      one: '$count clip nu poate fi redat',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Lipsește fișierul video. Atinge pentru a-l elimina.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri șterse',
      few: '$count clipuri șterse',
      one: '$count clip șters',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Încă ocupă $size. Atinge pentru a goli coșul.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Sunt incluse și clipuri din celelalte conturi ale tale de pe acest dispozitiv.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de înregistrări nu sunt în biblioteca ta',
      few: '$count înregistrări nu sunt în biblioteca ta',
      one: '$count înregistrare nu e în biblioteca ta',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size utilizați. Atinge pentru a șterge.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ștergi $count de înregistrări?',
      few: 'Ștergi $count înregistrări?',
      one: 'Ștergi $count înregistrare?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Niciun clip sau schiță nu folosește aceste înregistrări, dar sunt tot videoclipurile tale. Ștergerea eliberează $size. Nu poate fi anulată.',
      few:
          'Niciun clip sau schiță nu folosește aceste înregistrări, dar sunt tot videoclipurile tale. Ștergerea eliberează $size. Nu poate fi anulată.',
      one:
          'Niciun clip sau schiță nu folosește această înregistrare, dar e tot videoclipul tău. Ștergerea eliberează $size. Nu poate fi anulată.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Înregistrări șterse';

  @override
  String get settingsStorageChecking => 'Se verifică…';

  @override
  String get settingsStorageMeasuring => 'Se calculează…';

  @override
  String get settingsStorageContentSectionTitle => 'Clipurile și schițele tale';

  @override
  String get settingsStorageLibraryDescription =>
      'Caută clipuri deteriorate al căror fișier video lipsește.';

  @override
  String get settingsStorageScanButton => 'Verifică biblioteca';

  @override
  String get settingsStorageLibraryHealthy =>
      'Nu s-au găsit clipuri deteriorate';

  @override
  String get settingsStorageBrokenClipsRemoved =>
      'Clipuri deteriorate eliminate';

  @override
  String get settingsStorageError => 'Ceva n-a mers bine';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Cache video maxim';

  @override
  String get settingsStorageAutoCacheTitle => 'Dimensionare automată';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Se micșorează pe măsură ce telefonul se umple, ca să ajute la păstrarea spațiului liber.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Folosește până la $size pentru videoclipuri';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Mai mic decât de obicei, pentru că telefonul tău rămâne fără spațiu';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count videoclipuri';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Elimini clipurile deteriorate?';

  @override
  String get settingsStorageRepairDescription =>
      'Dacă aplicația se blochează sau se comportă ciudat, resetarea datelor locale rezolvă de obicei. Clipurile și schițele tale rămân.';

  @override
  String get settingsStorageRepairButton => 'Resetează datele aplicației';

  @override
  String get settingsStorageRepairConfirmTitle => 'Resetezi datele aplicației?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Asta șterge datele din feed salvate în cache și fișierele temporare. Clipurile, schițele, setările și contul tău conectat rămân, dar va trebui să repornești aplicația după.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Se vor șterge $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Resetează';

  @override
  String get settingsStorageRepairInProgress => 'Se resetează…';

  @override
  String get settingsStorageRepairSuccess =>
      'Gata — repornește aplicația ca să finalizezi.';

  @override
  String get settingsStorageRepairFailure =>
      'Nu s-a putut reseta tot. Încearcă din nou după o repornire.';

  @override
  String get nostrSettingsSignatureVerification => 'Verificarea semnăturii';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Alege când Divine verifică semnăturile evenimentelor de pe relee. ID-urile evenimentelor sunt validate întotdeauna primele.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Toate releele';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Cel mai sigur. Verifică semnătura fiecărui eveniment de pe releu.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => 'Relee nesigure';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Sari peste verificări pentru releele deja aflate în pool-ul tău configurat.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Relee non-Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Ai încredere în releele Divine, verifică restul.';

  @override
  String get settingsCrosspostingTitle => 'Crosspostare';

  @override
  String get settingsCrosspostingSubtitle =>
      'Partajează-ți videoclipurile pe alte platforme';

  @override
  String get crosspostingSignInRequired =>
      'Conectează-te cu Divine ca să gestionezi crosspostarea';

  @override
  String get crosspostingLoadFailed =>
      'Nu am putut încărca setările tale de crosspostare';

  @override
  String get crosspostingNoPlatforms =>
      'Momentan nu e disponibilă nicio platformă de crosspostare';

  @override
  String get crosspostingRetry => 'Reîncearcă';

  @override
  String get crosspostingNotConnected => 'Neconectat';

  @override
  String get crosspostingConnected => 'Conectat';

  @override
  String get crosspostingNeedsReconnect => 'Necesită reconectare';

  @override
  String get crosspostingConnect => 'Conectează';

  @override
  String get crosspostingReconnect => 'Reconectează';

  @override
  String get crosspostingDisconnect => 'Deconectează';

  @override
  String get crosspostingModeOff => 'Dezactivat';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle =>
      'Alegi tu pentru fiecare videoclip';

  @override
  String get crosspostingModeAutomatic => 'Automat';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Videoclipurile viitoare se publică singure — doar cele publicate după ce activezi asta';

  @override
  String get crosspostingNotConnectedError =>
      'Conectează întâi platforma asta ca să schimbi felul în care postează.';

  @override
  String get crosspostingGenericError => 'Ceva n-a mers. Mai încearcă.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Pagina de conectare nu ne-a mai răspuns. Dacă ai terminat acolo, reîmprospătează — s-ar putea ca deja contul tău să fie conectat.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform conectat';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Nu am putut conecta $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Conexiunea a fost anulată pe $platform';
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
      'Susținătorii primesc pachete suplimentare de stickere pentru videoclipuri și chat.';

  @override
  String get supporterJoinLabel => 'Susține Divine';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name se numără printre $badge';
  }

  @override
  String get supporterLightboxBadge => 'Susținătorii Divine';

  @override
  String get supporterLightboxBody =>
      'Susține aplicația independentă pentru un internet mai deschis și mai creativ.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Ajută Divine să rămână independent';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Susține funcții noi și interesante';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Hrănește o comunitate mai creativă';

  @override
  String get supporterLightboxMaybeLater => 'Poate mai târziu';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Susținătorii Divine';

  @override
  String get supporterTileSubtitle =>
      'Susține Divine cu un abonament opțional.';

  @override
  String get supporterHeroTitle => 'Ține Divine pe picioare';

  @override
  String get supporterActiveBadge =>
      'Ești Susținător Divine. Mulțumim că ții asta în mișcare.';

  @override
  String get supporterPreparingCheckout => 'Se pregătește plata…';

  @override
  String get supporterPurchasePending => 'Cumpărătura ta așteaptă aprobare.';

  @override
  String get supporterPurchaseConfirming => 'Se confirmă sprijinul tău…';

  @override
  String get supporterStoreChecking => 'Se verifică magazinul…';

  @override
  String get supporterUnavailable =>
      'Abonamentele de susținător nu sunt disponibile aici momentan.';

  @override
  String get supporterStoreNotInThisBuild =>
      'În această versiune Divine, abonamentele merg prin Google Play sau App Store. Vin și alte moduri de a susține Divine.';

  @override
  String get supporterPricePerMonth => 'pe lună';

  @override
  String get supporterPricePerYear => 'pe an';

  @override
  String supporterSavePercent(String percent) {
    return 'Economisește $percent';
  }

  @override
  String get supporterRestorePurchases => 'Restaurează cumpărăturile';

  @override
  String get supporterTermsOfUse => 'Termeni de utilizare';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Planurile se reînnoiesc automat la prețul afișat până când le anulezi. Poți anula oricând din setările abonamentelor din App Store, cu cel puțin 24 de ore înainte de următoarea reînnoire.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Planurile se reînnoiesc automat la prețul afișat până când le anulezi. Poți anula oricând din setările abonamentelor din Google Play, cu cel puțin 24 de ore înainte de următoarea reînnoire.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Abonamentul pentru susținători include Divine Confirmation. După ce activezi abonamentul pentru susținători, anulează abonamentul separat la Divine Confirmation din setările App Store ca să nu plătești pentru ambele.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Abonamentul pentru susținători include Divine Confirmation. După ce activezi abonamentul pentru susținători, anulează abonamentul separat la Divine Confirmation din setările Google Play ca să nu plătești pentru ambele.';

  @override
  String get supporterDismissError => 'Închide eroarea';

  @override
  String get supporterErrorStoreUnavailable =>
      'Magazinul nu e disponibil pe acest dispozitiv.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Cumpărătura nu s-a finalizat. Nu ți s-a perceput nicio sumă.';

  @override
  String get supporterErrorOfferChanged =>
      'Prețul sau oferta s-a schimbat înainte să plătești. Nu ți s-a perceput nicio sumă. Verifică planurile și încearcă din nou.';

  @override
  String get supporterErrorPurchasePending =>
      'Cumpărătura ta așteaptă aprobare.';

  @override
  String get supporterErrorRestoreFailed =>
      'Nu s-a găsit niciun abonament de susținător de restaurat.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Această cumpărătură aparține altui cont Divine.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine nu a putut confirma statutul de susținător momentan.';

  @override
  String get supporterErrorUnknown => 'Ceva nu a mers bine. Încearcă din nou.';

  @override
  String get profileNotifyBellOff => 'Anunță-mă despre videoclipuri noi';

  @override
  String get profileNotifyBellOn => 'Nu mă mai anunța despre videoclipuri noi';

  @override
  String get profileNotifyUpdateFailed => 'Nu s-a salvat. Reîncerci?';

  @override
  String get savedSoundYourLabel => 'Eticheta ta';

  @override
  String get savedSoundAddHashtags => 'Adaugă hashtaguri';

  @override
  String get savedSoundDeviceOnly => 'Salvat pe acest dispozitiv';

  @override
  String get savedSoundDetailsRetry =>
      'Nu am putut salva aceste detalii. Atinge pentru a reîncerca.';

  @override
  String get savedSoundFallbackTitle => 'Sunet salvat';

  @override
  String get savedSoundPreviewAction => 'Ascultă sunetul';

  @override
  String get savedSoundEditAction => 'Editează detaliile sunetului';

  @override
  String get savedSoundRemoveAction => 'Elimină sunetul salvat';

  @override
  String get savedSoundOpenAction => 'Deschide sunetul';

  @override
  String get savedSoundReuseUnavailable =>
      'Nu mai poate fi folosit în videoclipuri noi';

  @override
  String get savedSoundClearHashtagFilter => 'Șterge filtrul de hashtaguri';

  @override
  String get soundAllowRemix => 'Permite altora să remixeze acest sunet';

  @override
  String get soundReuseUnavailable => 'Acest sunet nu poate fi remixat acum.';

  @override
  String get soundPublicCredit => 'Credit public pentru sunet';

  @override
  String get soundCreditRequired =>
      'Adaugă credit public pentru sunet înainte de a posta.';

  @override
  String get soundSharedAs => 'Partajat ca';

  @override
  String get soundOwnWork => 'Eu am creat acest sunet';

  @override
  String soundCreatorBy(String creator) {
    return 'De $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Partajat de $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remixarea e permisă';

  @override
  String get soundCreditOnly => 'Doar credit';

  @override
  String get soundCreditTitleLabel => 'Titlul sunetului';

  @override
  String get soundCreditCreatorLabel => 'Creator';

  @override
  String get soundCreditSourceUrlLabel => 'URL sursă';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtaguri publice';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Anulează selectarea etichetelor';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Aplică etichetele selectate';

  @override
  String get userPickerCancelSemanticLabel =>
      'Anulează selectarea utilizatorilor';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Confirmă utilizatorii selectați';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Șterge selecția utilizatorilor';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Anulează selectarea avertismentelor de conținut';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Aplică avertismentele de conținut selectate';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Închide editorul video';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Continuă la detaliile postării';

  @override
  String get videoEditorWatermarkLabel => 'Filigran';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Renunță la modificările din $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Aplică modificările din $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Elimină sunetul';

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
  String get verifyTitle => 'Conturi verificate';

  @override
  String get verifySignedOutMessage =>
      'Conectează-te ca să îți legi conturile.';

  @override
  String get verifyIntro =>
      'Leagă conturile pe care le ai deja, ca lumea să vadă că ești chiar tu.';

  @override
  String get verifyLoadFailed => 'Nu am putut încărca legăturile tale.';

  @override
  String get verifyRetry => 'Încearcă din nou';

  @override
  String get verifyLinkedSectionTitle => 'Legate';

  @override
  String get verifyVerifierUnreachable =>
      'Verificatorul nu a răspuns, așa că toate apar ca neverificate.';

  @override
  String get verifyAddSectionTitle => 'Adaugă un cont';

  @override
  String get verifyAllPlatformsLinked => 'Ai legat tot ce acceptăm.';

  @override
  String get verifyStatusVerified => 'Verificat';

  @override
  String get verifyStatusUnverified => 'Neverificat';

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
      'Primești pe profil o bifă de confirmare care arată conturile conectate. Conectează conturile autentificându-te în fiecare dintre ele.';

  @override
  String get verifyConfirmationIncludedTitle => 'Ce include abonamentul';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Bifă de confirmare pe profilul tău';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Conectarea conturilor prin autentificare';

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
  String get verifyGetConfirmation => 'Obține Divine Confirmation';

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
    return 'Dezleagă contul $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Dezlegi $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity nu va mai apărea pe profilul tău. Îl poți lega din nou mai târziu, dar va trebui să te autentifici sau să postezi o dovadă nouă.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Dezleagă';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Leagă contul tău de $platform';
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
    return 'Conectează-te la $platform și ne ocupăm noi de rest. Nu se postează nimic.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Continuă cu $platform';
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
  String get verifyConnectProofTitle => 'Sau postează o dovadă';

  @override
  String get verifyConnectProofExplainer =>
      'Postează-ți npub-ul pe cont, apoi lipește linkul către acea postare.';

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
  String get verifyNpubLabel => 'npub-ul tău';

  @override
  String get verifyCopyNpubSemanticLabel => 'Copiază npub-ul tău';

  @override
  String get verifyNpubCopied => 'npub copiat';

  @override
  String get verifyIdentityLabel => 'Numele contului';

  @override
  String get verifyProofLabel => 'Linkul postării tale';

  @override
  String get verifyConnectProofCta => 'Verifică și leagă';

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
      'Verificatorul nu răspunde. Mai încearcă într-o clipă.';

  @override
  String get verifyErrorOauthFailed => 'N-a mers. Mai încearcă o dată.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Scrie mai întâi handle-ul tău.';

  @override
  String get verifyErrorPublishFailed =>
      'Verificat, dar niciun releu nu a acceptat actualizarea. Mai încearcă.';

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
      'Conectarea dintr-un tap nu e încă pregătită aici. Folosește dovada de mai jos.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Fă un gist public cu npub-ul tău în primul fișier și lipește linkul gist-ului.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Postează-ți npub-ul într-un canal Discord pe care botul nostru îl poate citi și lipește linkul mesajului. O invitație de server nu dovedește nimic.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Postează-ți npub-ul de pe acel cont și lipește linkul tweetului.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Postează-ți npub-ul de pe acel cont și lipește linkul. Numele contului are nevoie de instanță — mastodon.social/@example, nu doar example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Se leagă canalul, nu contul tău de Telegram. Are nevoie întâi de un link public (Telegram le creează private). Postează-ți acolo npub-ul și lipește linkul mesajului.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Te-ai conectat mai sus? Nu mai e nevoie de nimic. Altfel postează-ți npub-ul și lipește linkul postării.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Pune-ți npub-ul în descrierea unui video și lipește linkul acelui video.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Pune-ți npub-ul în descrierea unui video și lipește linkul acelui video.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform este legat.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Acela e un canal privat sau o invitație. Dă-i canalului un link public, apoi lipește linkul mesajului.';

  @override
  String get verifyErrorRemoveFailed => 'Nu am putut dezlega. Mai încearcă.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Nu am putut citi legăturile tale actuale, așa că nu s-a schimbat nimic. Verifică-ți conexiunea și mai încearcă.';

  @override
  String get verifyChannelLabel => 'Numele canalului';

  @override
  String get verifyHowItWorksTitle => 'Cum funcționează?';

  @override
  String get verifyHowItWorksIntro =>
      'Gândește-te la asta ca la o strângere de mână între două conturi:';

  @override
  String get verifyHowItWorksYourSide =>
      'Profilul tău Divine spune: „Sunt @example pe Twitter”.';

  @override
  String get verifyHowItWorksOtherSide =>
      'Contul tău de Twitter confirmă: „Da, acel profil Divine e al meu”.';

  @override
  String get verifyHowItWorksBothSides =>
      'Verificăm ambele părți. Dacă se potrivesc, ești verificat. Nu se poate falsifica: numele și poza se copiază, postarea de pe contul tău real nu.';

  @override
  String get verifyHowItWorksOwnership =>
      'Legăturile stau pe propria ta identitate Nostr, așa că le poți șterge de aici oricând.';

  @override
  String get generalSettingsSectionIdentity => 'Identitate';

  @override
  String get libraryFilterAll => 'Toate';

  @override
  String get libraryFilterArchive => 'Arhivă';

  @override
  String get libraryFilterDeleted => 'Șterse';

  @override
  String get libraryCategoryNewChipLabel => 'Nouă';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Creează o categorie';

  @override
  String get libraryCategoryCreateTitle => 'Categorie nouă';

  @override
  String get libraryCategoryCreateAction => 'Creează';

  @override
  String get libraryCategoryRenameTitle => 'Redenumește categoria';

  @override
  String get libraryCategoryRenameAction => 'Redenumește';

  @override
  String get libraryCategoryDeleteAction => 'Șterge categoria';

  @override
  String get libraryCategoryNameLabel => 'Numele categoriei';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Ștergi „$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Clipurile tale rămân. Se întorc doar în Toate.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Redenumește sau șterge această categorie';

  @override
  String get libraryCategoryMoveTitle => 'Mută în';

  @override
  String get libraryCategoryMoveNone => 'Fără categorie';

  @override
  String get libraryCategoryMoveNewCategory => 'Categorie nouă';

  @override
  String get libraryArchiveAction => 'Arhivează';

  @override
  String get libraryUnarchiveAction => 'Dezarhivează';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Păstrezi în aceste categorii?',
      one: 'Păstrezi în această categorie?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Păstrează în $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Păstrează în categoriile lor';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Scoate din $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Scoate din categoriile lor';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Mută clipurile selectate';

  @override
  String get libraryCategoryEmptyTitle => 'Încă nu e nimic aici';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Alege câteva clipuri și mută-le în această categorie.';

  @override
  String get libraryArchiveEmptyTitle => 'Nimic arhivat';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Clipurile arhivate așteaptă aici, în afara bibliotecii principale.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri mutate în $name',
      few: '$count clipuri mutate în $name',
      one: '1 clip mutat în $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri scoase din categorie',
      few: '$count clipuri scoase din categorie',
      one: '1 clip scos din categorie',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri arhivate',
      few: '$count clipuri arhivate',
      one: '1 clip arhivat',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de clipuri înapoi în bibliotecă',
      few: '$count clipuri înapoi în bibliotecă',
      one: '1 clip înapoi în bibliotecă',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Schimbă e-mailul';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Mută-ți contul pe altă adresă';

  @override
  String get accountSettingsChangePassword => 'Schimbă parola';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Alege o parolă nouă pentru autentificare';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Sesiunea a expirat. Autentifică-te din nou ca să faci schimbarea.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Te-ai conectat cu Google sau Apple, așa că încă nu ai parolă. Îți putem trimite pe e-mail un link ca să setezi una.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'Trimite-mi un link pe e-mail';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Verifică-ți e-mailul pentru linkul de setare a parolei.';

  @override
  String get accountCredentialsRateLimited =>
      'Prea multe încercări. Așteaptă câteva minute.';

  @override
  String get accountCredentialsNetwork =>
      'Nu am putut ajunge la Divine. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get accountCredentialsUnknown => 'N-a mers. Încearcă din nou.';

  @override
  String get changePasswordSubtitle =>
      'Scrie parola actuală, apoi alege una nouă.';

  @override
  String get changePasswordCurrentLabel => 'Parola actuală';

  @override
  String get changePasswordWrongCurrent => 'Asta nu e parola ta actuală.';

  @override
  String get changePasswordSuccess => 'Parolă schimbată.';

  @override
  String get changeEmailSubtitle =>
      'Îți vom trimite un link la noua adresă. Dacă ai deja o adresă de e-mail în cont, îți vom trimite un link și acolo.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'În contul tău: $email';
  }

  @override
  String get changeEmailNewLabel => 'E-mail nou';

  @override
  String get changeEmailPasswordLabel => 'Parola ta';

  @override
  String get changeEmailSameAsCurrent => 'Asta e deja adresa ta de e-mail.';

  @override
  String get changeEmailWrongPassword => 'Asta nu e parola ta.';

  @override
  String get changeEmailSubmit => 'Cere confirmarea';

  @override
  String get changeEmailSentTitle => 'Verifică-ți e-mailul';

  @override
  String changeEmailSentMessage(String email) {
    return 'Deschide linkul primit la $email. Dacă ai deja o adresă de e-mail în cont, deschide și linkul primit acolo.';
  }

  @override
  String get changeEmailSentExpiry => 'Fiecare link expiră după 24 de ore.';

  @override
  String get changeEmailSentDone => 'Am înțeles';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount videoclipuri',
      one: '$formattedCount videoclip',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Reciproc';

  @override
  String get socialProofFollowsYou => 'Te urmărește';

  @override
  String get socialProofYouFollow => 'Urmărești';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount urmăritori',
      one: '$formattedCount urmăritor',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Videoclipurile nu se încarcă acum.\nE de la noi, nu de la tine — lucrăm la asta.';

  @override
  String get feedOfflineMessage =>
      'Ești offline.\nVerifică-ți conexiunea și încearcă din nou.';

  @override
  String get dbFailureTitle => 'nu am putut debloca baza de date locală';

  @override
  String get dbFailureAdviceResettable =>
      'O repornire nu rezolvă asta. Resetarea bazei de date locale de mai jos îi oferă lui Divine un start curat — contul tău rămâne.';

  @override
  String get dbFailureAdviceRestart =>
      'Repornește Divine după ce îți deblochezi dispozitivul. Dacă se repetă, actualizează aplicația sau contactează asistența.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Încearcă să repornești Divine o dată. Dacă problema continuă, actualizează aplicația sau contactează asistența. Datele tale locale sunt încă aici.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostic: $code';
  }

  @override
  String get dbFailureCloseApp => 'închide Divine';

  @override
  String get dbFailureResetAction => 'resetează baza de date locală';

  @override
  String get dbFailureConfirmTitle => 'resetezi baza de date locală?';

  @override
  String get dbFailureConfirmBody =>
      'Contul tău rămâne. Ciornele și clipurile salvate pe acest dispozitiv sunt șterse — mesajele și fluxurile revin din rețea.';

  @override
  String get dbFailureResetConfirm => 'resetează acum baza de date locală';

  @override
  String get dbFailureCancel => 'anulează';

  @override
  String get dbFailureResetFailed =>
      'Nu a funcționat. Închide Divine și încearcă din nou.';

  @override
  String get dbFailureResetDoneTitle => 'baza de date locală a fost resetată';

  @override
  String get dbFailureResetDoneBody =>
      'Închide Divine și deschide-l din nou — următoarea pornire creează o bază de date locală nouă.';

  @override
  String get authSignInOptionsInfo => 'Despre opțiunile de conectare';

  @override
  String get authShowPassword => 'Afișați parola';

  @override
  String get authHidePassword => 'Ascundeți parola';

  @override
  String get followUserSemanticLabel => 'Urmărește utilizatorul';

  @override
  String get unfollowUserSemanticLabel => 'Nu mai urmări utilizatorul';

  @override
  String get commentsLoadingSemanticLabel => 'Se încarcă comentariile';

  @override
  String get analyticsWindowAll => 'Tot';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Urmărește utilizatorul $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Nu mai urmări utilizatorul $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / lună';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / an';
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
  String get updateGentleTitle => 'Actualizare nouă';

  @override
  String updateGentleBody(String version) {
    return 'A apărut $version';
  }

  @override
  String get updateModerateTitle =>
      'Există o actualizare de la ultima verificare';

  @override
  String get updateUrgentTitle => 'Îți lipsesc remedieri importante';

  @override
  String get requiredUpdateTitle => 'E timpul să actualizezi Divine';

  @override
  String get requiredUpdateBody =>
      'Versiunea asta are o problemă și nu o putem lăsa să ruleze. Actualizează ca să continui. Ciornele și clipurile tale rămân pe acest dispozitiv.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Versiunea asta nu mai poate fi folosită';

  @override
  String get requiredUpdateUnavailableBody =>
      'Are o problemă și nu o putem lăsa să ruleze, iar pentru acest dispozitiv nu găsim încă o actualizare. Încearcă din nou mai târziu sau contactează asistența. Nu șterge aplicația, altfel îți pierzi ciornele și clipurile.';

  @override
  String get updateNotNow => 'Nu acum';

  @override
  String get updateAction => 'Actualizează';

  @override
  String get announcementViewContest => 'Vezi concursul';

  @override
  String get featuredFeedUnavailable =>
      'Acest flux recomandat nu mai este disponibil.';

  @override
  String updateNewIn(String version) {
    return 'Noutăți în $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Actualizare disponibilă';

  @override
  String get soundUploadChooseFile => 'Alege un fișier audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV sau FLAC';

  @override
  String get soundUploadChangeFile => 'Schimbă';

  @override
  String get soundUploadReuseNotice =>
      'Oricine de pe Divine poate folosi acest sunet în videoclipurile sale. Ești creditat de fiecare dată.';

  @override
  String get soundUploadShareAction => 'Împărtășește sunetul';

  @override
  String get soundUploadShared => 'Sunetul tău e live și salvat în Sunete.';

  @override
  String get soundUploadFailed =>
      'Nu am putut împărtăși acel sunet. Încearcă din nou.';

  @override
  String get soundUploadSignInFirst =>
      'Conectează-te ca să împărtășești un sunet.';

  @override
  String get soundUploadAccountRestricted =>
      'Contul tău e restricționat, așa că acest sunet nu a putut fi împărtășit.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Ștergi acest sunet?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'E al tău, deci dispare din listele de sunete și din creditele de pe Divine pentru toată lumea. Fișierul audio în sine rămâne deocamdată la linkul lui, iar videoclipurile care îl folosesc deja își păstrează sunetul.';

  @override
  String get savedSoundDeleteForEveryone => 'Șterge pentru toată lumea';

  @override
  String get savedSoundRemoveLocallyOnly => 'Doar elimină-l din Sunete';

  @override
  String get savedSoundDeleted => 'Sunet șters';

  @override
  String get savedSoundDeleteFailed =>
      'Nu am putut șterge acel sunet. Încearcă din nou.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Poți șterge doar sunetele pe care le-ai împărtășit tu.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction =>
      'Încearcă din nou să salvezi în Sunete';

  @override
  String get crosspostingBenefitTitle => 'Du-ți buclele peste tot';

  @override
  String get crosspostingBenefitBody =>
      'Postează o dată pe Divine, distribuie direct pe Instagram. Oamenii tăi sunt deja acolo — du-te și cunoaște-i. Fiecare buclă pe care o trimiți poartă un mic link acasă, ca următorul creator să ne găsească și el.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Conectează $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Setează o dată';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Fiecare buclă nouă pe care o postezi merge la $platform pentru tine — fără atingere extra. Se aplică doar buclelor pe care le publici după ce activezi asta.';
  }

  @override
  String get crosspostingAutoEnable => 'Activează automat';

  @override
  String get settingsAccountTitle => 'Cont';

  @override
  String get settingsWhatYouSeeTitle => 'Ce vezi';

  @override
  String get settingsCreateShareTitle => 'Creează și distribuie';

  @override
  String get settingsPrivacySafetyTitle => 'Confidențialitate și siguranță';

  @override
  String get settingsAppPreferencesTitle => 'Preferințele aplicației';

  @override
  String get settingsConnectionsTitle => 'Conexiuni';

  @override
  String get settingsHelpAboutTitle => 'Ajutor și despre Divine';

  @override
  String get settingsCreatorToolsSection => 'Instrumente pentru creatori';

  @override
  String get settingsNostrNetworkSection => 'Rețeaua Nostr';

  @override
  String get settingsAboutDivineSection => 'Despre Divine';

  @override
  String get settingsAdvancedSection => 'Avansat';

  @override
  String get settingsAccountSubtitle =>
      'Autentificare, identitate, chei și datele contului';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Limbă, subtitrări, format video și filtre';

  @override
  String get settingsCreateShareSubtitle =>
      'Înregistrare, publicare și instrumente pentru creatori';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Date de utilizare, moderare și conturi blocate';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Aspect, limbă, stocare și opțiuni avansate';

  @override
  String get settingsConnectionsSubtitle =>
      'Aplicații, relee, servere media și permisiuni';

  @override
  String get settingsHelpAboutSubtitle =>
      'Asistență, informații legale și detalii despre aplicație';

  @override
  String get settingsDiscordTitle => 'Alătură-te serverului nostru de Discord';

  @override
  String get settingsDiscordSubtitle =>
      'Vorbește cu echipa și comunitatea Divine';

  @override
  String get settingsDiscordOpenError => 'Discord nu a putut fi deschis';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted de bucle',
      few: '$formatted bucle',
      one: '$formatted buclă',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de persoane',
      few: '$count persoane',
      one: '$count persoană',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de membri',
      few: '$count membri',
      one: '$count membru',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Vezi toți';

  @override
  String get peopleListsLoadFailed => 'N-am putut încărca această listă.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Adaugă persoane într-o listă și cele mai noi videoclipuri ale lor ajung într-un singur feed pe care îl poate vedea oricine.';

  @override
  String get peopleListsPublicNotice =>
      'Această listă este publică. Oricine poate vedea numele, descrierea și persoanele din ea.';

  @override
  String get peopleListsPeopleLabel => 'Persoane';

  @override
  String get peopleListsPeopleNone => 'Nicio persoană adăugată';

  @override
  String get peopleListsSessionChanged =>
      'Contul tău sau accesul la listă s-a schimbat. Redeschide această pagină pentru a continua.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Privată, $count',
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
          'Reconectează aceste conturi în setările de crosspost ca să continui să postezi: $platforms.',
      few:
          'Reconectează aceste conturi în setările de crosspost ca să continui să postezi: $platforms.',
      one:
          'Reconectează $platforms în setările de crosspost ca să continui să postezi.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Traducere automată';

  @override
  String get ideasNeedIdeas => 'Ai nevoie de idei?';

  @override
  String get ideasHide => 'Ascunde ideile';

  @override
  String get ideasFromVideo => 'Din videoclipul meu';

  @override
  String get ideasSurprise => 'Surprinde-mă';

  @override
  String get ideasPrepare => 'Pregătește sugestiile pe dispozitiv';

  @override
  String get ideasUnavailable =>
      'Ideile din videoclip nu sunt disponibile acum. Încearcă Surprinde-mă.';

  @override
  String get ideasSourceVideo => 'Pe baza videoclipului tău';

  @override
  String get ideasSourceTranscript => 'Pe baza transcrierii tale';

  @override
  String get ideasSourcePremade => 'Puțină inspirație';

  @override
  String get ideasUseBoth => 'Folosește ambele';

  @override
  String get ideasMore => 'Mai multe idei';

  @override
  String get ideasGenerateTranscript => 'Generează transcrierea';

  @override
  String get ideasEditTranscript => 'Editează transcrierea';

  @override
  String get ideasTranscript => 'Transcriere pentru idei';

  @override
  String get ideasTranscriptionNotice =>
      'Transcrierea folosește serviciul Divine, cu procesare pe dispozitiv ca alternativă. Sugestiile de text rămân pe telefon. Nu se adaugă subtitrări la postare.';

  @override
  String get ideasApplied => 'Idee adăugată. Fă-o a ta.';

  @override
  String get ideasUndo => 'Anulează';

  @override
  String get ideasTitleOne => 'Un mic moment';

  @override
  String get ideasDescriptionOne => 'Am vrut să împărtășesc asta.';

  @override
  String get ideasTitleTwo => 'Iată';

  @override
  String get ideasDescriptionTwo => 'O mică parte din ziua mea.';

  @override
  String get ideasTitleThree => 'De văzut în buclă';

  @override
  String get ideasDescriptionThree => 'Un moment de păstrat.';

  @override
  String get ideasTitleFour => 'Făcut de mine';

  @override
  String get ideasDescriptionFour => 'Ceva mic din partea mea.';

  @override
  String get ideasTitleFive => 'Fără mari explicații';

  @override
  String get ideasDescriptionFive => 'Am vrut doar să împărtășesc.';

  @override
  String get ideasTitleSix => 'Un pic din ziua de azi';

  @override
  String get ideasDescriptionSix => 'Las asta aici.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Camere, $displayCount de mesaje necitite',
      few: 'Camere, $displayCount mesaje necitite',
      one: 'Camere, $displayCount mesaj necitit',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Necitite: $displayCount',
      few: 'Necitite: $displayCount',
      one: 'Necitit: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount de mesaje necitite',
      few: '$displayCount mesaje necitite',
      one: '$displayCount mesaj necitit',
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
      other: '$displayCount de persoane',
      few: '$displayCount persoane',
      one: '$displayCount persoană',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount de mesaje',
      few: '$displayCount mesaje',
      one: '$displayCount mesaj',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Ultimele 24 de ore';

  @override
  String get messagesRoomLoading => 'Se verifică activitatea…';

  @override
  String get messagesRoomLoadFailed => 'Activitatea nu s-a putut încărca.';

  @override
  String get messagesRoomEmpty => 'Nu sunt mesaje recente. Spune salut.';

  @override
  String get messagesDirect => 'Directe';

  @override
  String get messagesRooms => 'Camere';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Camere ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Camere publice de test';

  @override
  String get messagesPublicTestDisclosure =>
      'Aceste camere de test sunt publice. Oricine are acces îți poate citi mesajele.';

  @override
  String get messagesNoRooms => 'Încă nu există camere';

  @override
  String get messagesRoomConnectionError =>
      'Camera aceasta nu poate fi accesată. Verifică conexiunea și încearcă din nou.';

  @override
  String get followedHashtagsTitle => 'Hashtaguri urmărite';

  @override
  String get manageHashtags => 'Gestionează hashtagurile';

  @override
  String get followedHashtagsEmpty =>
      'Urmărește un hashtag de pe pagina sa pentru a-l găsi aici.';

  @override
  String get soundRequestAction => 'Solicită acest sunet';

  @override
  String get soundRequestTitle => 'Cineva vrea să folosească sunetul tău';

  @override
  String get soundRequestDescription =>
      'Permite reutilizarea sunetului din acest videoclip, astfel încât oricine să poată crea remixuri cu el.';

  @override
  String get soundRequestEnable => 'Permite reutilizarea sunetului';

  @override
  String get soundRequestSent => 'Sunet solicitat';

  @override
  String get soundReadyTitle => 'Sunetul solicitat este gata';

  @override
  String get soundReadyDescription =>
      'Folosește-l în următorul videoclip sau salvează-l în biblioteca ta de sunete.';

  @override
  String get soundReadyUse => 'Folosește acest sunet';

  @override
  String get soundReadySave => 'Salvează în Sunetele mele';

  @override
  String get soundRequestSaved => 'Salvat';

  @override
  String get inboxRequestsMarkAllReadShort => 'Marchează tot ca citit';

  @override
  String get inboxRequestsDismissed => 'Puse deoparte';

  @override
  String get inboxRequestsDismissedEmpty => 'Nicio conversație pusă deoparte';

  @override
  String get inboxRequestDismiss => 'Pune deoparte';

  @override
  String get inboxRequestRestore => 'Restabilește';

  @override
  String get inboxThreadMarkRead => 'Marchează ca citit';

  @override
  String get inboxThreadMarkedRead => 'Marcat ca citit';

  @override
  String get videoEditorLayoutLabel => 'Aranjament';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Aranjează clipuri pe ecran împărțit';

  @override
  String get videoEditorMakeSquareLabel => 'Pătrat';

  @override
  String get videoEditorMakeVerticalLabel => 'Vertical';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Fă videoclipul pătrat';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Fă videoclipul vertical';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Videoclipul e acum pătrat';

  @override
  String get videoEditorMadeVerticalAnnouncement =>
      'Videoclipul e acum vertical';

  @override
  String get videoEditorLayoutTitle => 'Aranjament';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Închide aranjamentul';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Plasează aranjamentul';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Unul lângă altul';

  @override
  String get videoEditorLayoutPresetStacked => 'Unul peste altul';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Trei rânduri';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Unul peste două';

  @override
  String get videoEditorLayoutPresetGrid => 'Grilă de patru';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Trei unul lângă altul';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Două peste unul';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Unul lângă două';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Două lângă unul';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Unul peste trei';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Imagine în imagine, stânga sus';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Imagine în imagine, dreapta sus';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Imagine în imagine, stânga jos';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Imagine în imagine, dreapta jos';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Unul lângă altul, în diagonală';

  @override
  String get videoEditorLayoutPresetSlantedStacked =>
      'Unul peste altul, în diagonală';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Trei rânduri în diagonală';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Patru unul lângă altul';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Patru rânduri';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Trei peste unul';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Unul lângă trei';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Trei lângă unul';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Fereastră rotundă, stânga sus';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Fereastră rotundă, dreapta sus';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Fereastră rotundă, stânga jos';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Fereastră rotundă, dreapta jos';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Două ferestre rotunde';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Trei ferestre rotunde';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Celula $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Celula $number, goală';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel =>
      'Înlocuiește clipul din celulă';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Scoate clipul din celulă';

  @override
  String get videoEditorLayoutGapLabel => 'Spațiu';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Culoarea marginii';

  @override
  String get videoEditorLayoutApplying => 'Se aranjează clipurile…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Pasul $step din $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Aranjamentul nu a putut fi plasat. Mai încearcă o dată.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Unele clipuri nu au încăput: toate celulele sunt pline.';

  @override
  String userRowPosted(String time) {
    return 'Publicat $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Părăsește grupul';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Membrii grupului';

  @override
  String get inboxRenameGroup => 'Redenumește grupul';

  @override
  String get inboxGroupNameLabel => 'Numele grupului';

  @override
  String get inboxRenameGroupSave => 'Salvează';

  @override
  String get inboxRenameGroupFailed =>
      'Nu am putut redenumi grupul. Încearcă din nou.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Ai redenumit grupul „$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender a redenumit grupul „$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Grupul se numește acum „$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Părăsești grupul?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Dispare din inbox, iar mesajele noi nu îl mai aduc înapoi. Scrie din nou în grup ca să revii. Nu se trimite nicio notificare.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Părăsește';

  @override
  String get inboxLeftGroup => 'Ai părăsit grupul';

  @override
  String get listPrivateConversionTooLarge =>
      'Această listă este prea mare pentru a deveni privată. Elimină mai întâi câteva videoclipuri. Modificările tale rămân aici și nu au fost încă salvate.';

  @override
  String get listsDiscoveryLoadingLabel => 'Se încarcă listele';

  @override
  String get listsDiscoveryEmpty =>
      'De data asta n-a apărut nicio listă. Trage în jos pentru reîmprospătare.';

  @override
  String get listSearchPeopleUnavailable =>
      'Listele de persoane nu sunt disponibile acum.';

  @override
  String get listSearchVideosUnavailable =>
      'Listele de videoclipuri nu sunt disponibile acum.';

  @override
  String get authAccountCleanupFailed =>
      'Nu am putut șterge datele contului anterior. Încearcă din nou.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Caută persoane';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Elimină pe $name din listă';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'N-am putut actualiza lista. Mai încearcă.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Adaugă pe $name la listă';
  }

  @override
  String get listMakePublicLabel => 'Fă lista publică';

  @override
  String get listMakePublicSubtitle => 'Lasă-i pe alții să vadă această listă';

  @override
  String get listVideoNotAdded =>
      'Lista ta a fost creată, dar acest videoclip nu a fost adăugat.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Dacă faci această listă privată, colaboratorii ei vor fi eliminați.';

  @override
  String get listVideoPendingSync =>
      'Lista și videoclipul tău sunt salvate aici. Videoclipul așteaptă sincronizarea.';

  @override
  String get listRetrySync => 'Sincronizează acum';

  @override
  String get listRelayBlocked =>
      'Releul a respins această modificare. Modificările tale sunt salvate pe acest dispozitiv.';

  @override
  String get listConflictNotice =>
      'Această listă a fost modificată în altă parte. Modificările tale locale sunt încă salvate aici.';

  @override
  String get listUseLatestVersion =>
      'Folosește cea mai recentă listă sincronizată';

  @override
  String get listDiscardDraftConfirmation =>
      'Modificările tale locale vor fi eliminate și înlocuite cu cea mai recentă listă sincronizată.';

  @override
  String get listDiscardLocalEdits => 'Renunță la modificările locale';

  @override
  String get listPermissionsUnconfirmed =>
      'Nu am putut confirma această schimbare. Încearcă din nou.';

  @override
  String get listRecoveryPending =>
      'Această listă are modificări care așteaptă sincronizarea.';

  @override
  String get listPermissionsRecoveryPending =>
      'Modificarea a fost acceptată. Apasă Sincronizează acum pentru a termina salvarea. Editarea este suspendată până atunci.';

  @override
  String get listRecoveryReadOnly =>
      'Unele modificări salvate în listele de videoclipuri trebuie recuperate. Poți vedea listele de videoclipuri, dar editarea este suspendată.';

  @override
  String get listAddToLists => 'Adaugă la liste';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Ștergerea contului tău este în curs, dar nu am putut finaliza deconectarea. Încearcă din nou.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Contul tău Divine a fost șters, dar sesiunea ta este încă activă pe acest dispozitiv. Încearcă din nou.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Buclă netezită';

  @override
  String get videoEditorLoopRepairProgress => 'Se aliniază bucla…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Buclă netezită. S-au eliminat $seconds s.';
  }

  @override
  String get notificationFromDivine => 'De la Divine';

  @override
  String get announcementUnavailable => 'Acest anunț nu mai este disponibil.';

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
  String get creatorHighlightLabel => 'Momentul tău de azi';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Videoclipuri create azi: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Zile de creație săptămâna asta: $count. Continuă așa.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Vizionări totale până acum ale videoclipurilor pe care le-ai publicat săptămâna asta: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Cel mai vizionat dintre videoclipurile tale publicate săptămâna asta';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Vizionări până acum: $countString și continuă.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Aprecieri până acum la videoclipurile pe care le-ai publicat săptămâna asta: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Comentarii până acum la videoclipurile pe care le-ai publicat săptămâna asta: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Vezi statisticile tale';

  @override
  String get creatorHighlightInvite => 'Adu-ți gașca';

  @override
  String get inviteFriendsTitle => 'Adu-ți gașca';

  @override
  String get inviteFriendsMessageLabel => 'Mesajul tău';

  @override
  String get inviteFriendsDefaultMessage =>
      'Mai ții minte Vine? A revenit și au interzis AI-ul!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Linkul tău e adăugat la final: $url';
  }

  @override
  String get inviteFriendsShare => 'Partajează';

  @override
  String get inviteFriendsShareFailed =>
      'Nu s-a putut deschide partajarea. Încearcă din nou.';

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
      'Hai să facem un video împreună! Deschide Divine, intră în camera mea și filmează-ți partea.';

  @override
  String get collabRoomJoinDmBody =>
      'Sunt și eu! Abia aștept să-mi filmez partea.';

  @override
  String get collabRoomDeclineDmBody =>
      'De data asta nu pot. Distracție plăcută!';

  @override
  String get collabRoomLeaveDmBody => 'Am ieșit din camera noastră video.';

  @override
  String get collabRoomStartedDmBody =>
      'Filmăm! Deschide Divine și filmează-ți partea.';

  @override
  String get collabRoomPostedDmBody =>
      'Videoul nostru e online! Mersi că ai fost parte din el.';

  @override
  String get collabRoomCancelledDmBody => 'Am anulat camera noastră video.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Ceva s-a schimbat în camera noastră video. Deschide Divine să vezi.';

  @override
  String get collabRoomCameraMode => 'Împreună';

  @override
  String get collabRoomTitle => 'Faceți-l împreună';

  @override
  String get collabRoomMissing => 'Camera asta nu mai există.';

  @override
  String get collabRoomYou => 'Tu';

  @override
  String get collabRoomHost => 'Gazdă';

  @override
  String get collabRoomStatusInvited => 'Invitat';

  @override
  String get collabRoomStatusJoined => 'Înăuntru';

  @override
  String get collabRoomStatusPartIn => 'Partea a ajuns';

  @override
  String get collabRoomStatusDeclined => 'Nu poate';

  @override
  String get collabRoomStatusLeft => 'A ieșit';

  @override
  String get collabRoomStatusRemoved => 'Nu de data asta';

  @override
  String get collabRoomPickLayout => 'Alege un aspect';

  @override
  String get collabRoomStartButton => 'Începe filmarea';

  @override
  String get collabRoomStartHint =>
      'Începe imediat ce intră cineva. Cine n-a intrat până atunci stă pe tușă de data asta.';

  @override
  String get collabRoomWaitingForHost =>
      'Așteptăm ca gazda să înceapă filmarea.';

  @override
  String get collabRoomJoinButton => 'Intră';

  @override
  String get collabRoomLeaveButton => 'Ieși din cameră';

  @override
  String get collabRoomFilmPartButton => 'Filmează-mi partea';

  @override
  String get collabRoomRefilmPartButton => 'Filmează din nou';

  @override
  String get collabRoomFilmHint =>
      'Fiecare își filmează propria parte. E decupată după forma celulei tale.';

  @override
  String get collabRoomComposeButton => 'Pune-le cap la cap';

  @override
  String get collabRoomComposeWaiting => 'Așteptăm partea fiecăruia.';

  @override
  String get collabRoomSoundHint => 'Atinge o parte ca să-i folosești sunetul.';

  @override
  String get collabRoomSoundSemanticLabel => 'Folosește sunetul acestei părți';

  @override
  String get collabRoomRemoveMember => 'Elimină';

  @override
  String get collabRoomCancelButton => 'Anulează';

  @override
  String get collabRoomCancelConfirmTitle => 'Anulezi acest video?';

  @override
  String get collabRoomCancelConfirmBody =>
      'Camera se închide pentru toată lumea.';

  @override
  String get collabRoomPickNewLayout =>
      'Cineva a ieșit. Alege un aspect pentru cei rămași.';

  @override
  String get collabRoomPickLayoutForAll =>
      'S-a alăturat cineva. Alege un aspect pentru toți.';

  @override
  String get collabRoomComposing => 'Le punem cap la cap…';

  @override
  String get collabRoomComposeFailed =>
      'Videoul nu a putut fi asamblat. Încearcă din nou.';

  @override
  String get collabRoomPosted => 'Videoul ăsta e online. Bravo tuturor!';

  @override
  String get collabRoomCancelled => 'Camera asta a fost anulată.';

  @override
  String get collabRoomActionFailed =>
      'N-a mers. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get collabRoomRemovedYou => 'De data asta nu ești în echipă.';

  @override
  String get collabRoomDeclinedYou => 'Ai refuzat de data asta.';

  @override
  String get collabRoomPartSent =>
      'Partea ta a ajuns. Gazda le pune pe toate cap la cap.';

  @override
  String get collabRoomPartTitle => 'Partea ta';

  @override
  String get collabRoomPartRendering => 'Îți pregătim partea…';

  @override
  String get collabRoomPartRenderFailed => 'Partea ta nu a putut fi pregătită.';

  @override
  String get collabRoomPartSendButton => 'Trimite-mi partea';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Îți încărcăm partea… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Încărcată. Gata de trimis.';

  @override
  String get collabRoomInviteAgain => 'Invită din nou';

  @override
  String get collabRoomLeaveConfirmTitle => 'Ieși din această cameră?';

  @override
  String get collabRoomLeaveConfirmBody => 'Doar gazda te poate invita înapoi.';

  @override
  String get collabRoomPartSendFailed =>
      'Partea ta nu a putut fi trimisă. Încearcă din nou.';

  @override
  String get collabRoomLobbyTitle => 'Faceți un video împreună';

  @override
  String get collabRoomLobbyBody =>
      'Invită până la 3 prieteni. Fiecare își filmează propria parte și totul se adună într-un singur video cu ecran împărțit.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Tu și până la 3 persoane. Un singur video cu ecran împărțit.';

  @override
  String get collabRoomLobbyInvite => 'Invită prieteni';

  @override
  String get collabRoomInvitePickerTitle => 'Cine intră?';

  @override
  String get collabRoomTileHosting => 'Camera ta';

  @override
  String get collabRoomTileGuest => 'Camera unui prieten';

  @override
  String collabRoomTileOwner(String name) {
    return 'Cameră: $name';
  }

  @override
  String get collabRoomTileInvited => 'Ai o invitație';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Se filmează părțile · $done din $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Așteptăm să intre oameni';

  @override
  String get collabRoomPhaseReady => 'Gata de filmare';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Așteptăm ca gazda să înceapă filmarea';

  @override
  String get collabRoomCreateFailed =>
      'Invitațiile nu au putut fi trimise. Încearcă din nou.';

  @override
  String get collabRoomInviteCardTitle => 'Hai să facem un video împreună';

  @override
  String get collabRoomInviteCardBody =>
      'Intră în cameră și fiecare își filmează propria parte.';

  @override
  String get collabRoomOpenButton => 'Deschide camera';

  @override
  String get collabRoomCallMute => 'Dezactivează sunetul';

  @override
  String get collabRoomCallUnmute => 'Activează sunetul';

  @override
  String get collabRoomCallCameraOn => 'Pornește camera';

  @override
  String get collabRoomCallCameraOff => 'Oprește camera';

  @override
  String get collabRoomCallConnecting => 'Se conectează apelul…';

  @override
  String get collabRoomCallFailed =>
      'Apelul nu a putut porni. Verifică dacă Divine îți poate folosi microfonul.';

  @override
  String get collabRoomCallUnreachable =>
      'Nu i-am putut contacta pe ceilalți. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get collabRoomCallJoin => 'Intră în apel';

  @override
  String get collabRoomCallCameraFailed => 'Camera nu a putut fi pornită.';

  @override
  String get collabRoomCallMuted => 'Fără sunet';

  @override
  String get collabRoomSwapSeatHint =>
      'Atinge două locuri din aspect ca să le schimbi între ele.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Schimbă acest loc';

  @override
  String get collabRoomArrangementSideBySide => 'Unul lângă altul';

  @override
  String get collabRoomArrangementSeries => 'Una după alta';

  @override
  String get collabRoomPartLengthLabel => 'Fiecare parte';

  @override
  String get collabRoomSwapOrderHint =>
      'Atinge două părți ca să le schimbi ordinea.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Fiecare își filmează propria parte, de până la $seconds s. Părțile rulează una după alta.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Toate părțile au ajuns. Pune-le cap la cap!';

  @override
  String get badgeDiscoveryTitle => 'Insignele aduc oamenii împreună';

  @override
  String get badgeDiscoveryBody =>
      'Oricine poate crea și acorda insigne. Tu alegi care apar pe profilul tău. Explorează o insignă ca să-i cunoști comunitatea și să urmărești oamenii din ea.';

  @override
  String get badgeDiscoveryMyBadges => 'Insignele mele';

  @override
  String get badgeDiscoveryEmpty =>
      'Nu am găsit comunități încă. Trage în jos ca să încerci din nou.';

  @override
  String get badgeCommunityFollowHint =>
      'Adaugă videoclipurile comunității în fluxul Urmăriți. Urmărește oamenii individual.';

  @override
  String get badgeOfficialLabel => 'Oficială';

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
    return 'Află mai multe pe $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Videoclipuri de la $badgeName';
  }

  @override
  String get menuBarEdit => 'Editare';

  @override
  String get menuBarUndo => 'Anulează';

  @override
  String get menuBarRedo => 'Refă';

  @override
  String get menuBarCut => 'Decupează';

  @override
  String get menuBarCopy => 'Copiază';

  @override
  String get menuBarPaste => 'Lipește';

  @override
  String get menuBarSelectAll => 'Selectează tot';

  @override
  String get menuBarView => 'Afișare';

  @override
  String get menuBarVideo => 'Videoclip';

  @override
  String get menuBarPreviousVideo => 'Videoclipul anterior';

  @override
  String get menuBarNextVideo => 'Videoclipul următor';

  @override
  String get menuBarPlayPause => 'Redă/pauză';

  @override
  String get menuBarMute => 'Dezactivează sunetul';

  @override
  String get menuBarUnmute => 'Activează sunetul';

  @override
  String get menuBarWindow => 'Fereastră';

  @override
  String get menuBarHelp => 'Ajutor';

  @override
  String get emailConfirmationTitle => 'Confirmă-ți emailul';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Ți-am trimis un link la $email. Apasă-l ca să deblochezi mesajele și să te poți întoarce mereu în cont.';
  }

  @override
  String get emailConfirmationResendButton => 'Retrimite emailul';

  @override
  String emailConfirmationNotice(String email) {
    return 'Ai intrat! Verifică $email ca să-ți confirmi contul.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Confirmare solicitată. Verifică-ți căsuța de e-mail.';

  @override
  String get emailConfirmationResendFailed =>
      'Nu l-am putut trimite. Încearcă din nou puțin mai târziu.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Confirmă-ți emailul ca să poți trimite mesaje';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Apasă linkul pe care ți l-am trimis la $email. Apoi mesajele sunt ale tale.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Caută linkul de confirmare în căsuța ta de e-mail.';

  @override
  String get emailConfirmationDone =>
      'Email confirmat. Mesajele sunt deblocate.';

  @override
  String get emailConfirmationLinkConfirmed => 'Email confirmat.';

  @override
  String get emailConfirmationAddEmailTitle => 'Adaugă un email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Contul tău nu are acum niciun email. Adaugă unul ca să te poți întoarce mereu în cont.';

  @override
  String get emailConfirmationAddEmailButton => 'Adaugă email';

  @override
  String get emailConfirmationSendBlocked =>
      'Confirmă-ți emailul ca să trimiți mesaje.';

  @override
  String get emailConfirmationCapReached =>
      'Asta e limita pe oră pentru conturile noi. Confirmă-ți emailul ca s-o ridici.';

  @override
  String get findPeopleTitle => 'Găsește oameni';

  @override
  String get findPeopleDescription =>
      'Urmărește creatori activi și arhive Vine restaurate.';

  @override
  String get findPeopleSuggested => 'Sugestie pentru tine';

  @override
  String get findPeopleArchive => 'Arhivă Vine restaurată';

  @override
  String get findPeopleEmpty =>
      'Nu mai sunt sugestii acum. Încearcă să cauți pe cineva.';

  @override
  String get findPeopleDismiss => 'Ascunde sugestia';

  @override
  String get findPeopleLoadMore => 'Încarcă mai mult';

  @override
  String get findPeopleContinueWatching => 'Continuă vizionarea';

  @override
  String get settingsSearchHint => 'Caută în setări';

  @override
  String get settingsSearchNoResults =>
      'Nu am găsit setări. Încearcă alt cuvânt.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'dimensiune font zoom mărire micșorare litere mai mari mai mici accesibilitate';

  @override
  String get settingsSearchAppearanceKeywords =>
      'temă mod întunecat mod luminos culori';

  @override
  String get libraryBackupTitle => 'Copie de rezervă a bibliotecii';

  @override
  String get settingsStorageBackupDescription =>
      'Mută clipurile și ciornele pe alt dispozitiv. Acreditările de conținut merg cu ele.';

  @override
  String get settingsStorageBackupButton => 'Fă o copie sau restaurează';

  @override
  String get libraryBackupIntro =>
      'Salvează clipurile și ciornele tale într-un singur fișier, apoi restaurează-l pe alt dispozitiv. Acreditările de conținut rămân cu clipurile tale.';

  @override
  String get libraryBackupEncryptionNote =>
      'Fișierul este criptat. Doar contul tău îl poate deschide.';

  @override
  String get libraryBackupBackUpButton => 'Fă o copie a bibliotecii';

  @override
  String get libraryBackupRestoreButton => 'Restaurează dintr-o copie';

  @override
  String get libraryBackupPreparing => 'Îți pregătim biblioteca…';

  @override
  String get libraryBackupWriting => 'Se salvează copia…';

  @override
  String get libraryBackupReading => 'Se deschide copia…';

  @override
  String get libraryBackupRestoring => 'Se restaurează biblioteca…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done din $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Ține Divine deschis până se termină.';

  @override
  String get libraryBackupSavedTitle => 'Copie salvată';

  @override
  String get libraryBackupRestoredTitle => 'Bibliotecă restaurată';

  @override
  String get libraryBackupSizeLabel => 'Dimensiune';

  @override
  String get libraryBackupLeftOutTitle => 'Unele clipuri rămân pe dinafară';

  @override
  String get libraryBackupLeftOutIntro =>
      'O copie de rezervă conține doar clipuri cu acreditări de conținut și ciorne ale căror clipuri le au toate, ca tot ce restaurează să dovedească în continuare că a fost filmat cu Divine. Acestea nu pot intra:';

  @override
  String get libraryBackupLeftOutLabel => 'Clipuri lăsate deoparte';

  @override
  String get libraryBackupBackUpRestButton => 'Fă o copie a restului';

  @override
  String get libraryBackupNothingLeft =>
      'Încă nimic nu poate intra într-o copie.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Fișierul lui video nu mai este pe acest dispozitiv.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Acreditările lui de conținut nu au putut fi adăugate acum, poate pentru că ești offline. Fă din nou o copie mai târziu ca să-l incluzi.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Această versiune de Divine nu poate adăuga acreditări de conținut.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Clipurile stop-motion sunt făcute din fotografii, care nu pot purta acreditări de conținut.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Nu are acreditări de conținut, iar Divine nu le poate adăuga ulterior.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Acreditările lui de conținut nu confirmă că a fost filmat cu Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Ciorne lăsate deoparte';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Unul dintre clipurile ei nu mai este pe acest dispozitiv.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Acreditările de conținut ale unuia dintre clipurile ei nu au putut fi adăugate acum, poate pentru că ești offline. Fă din nou o copie mai târziu ca s-o incluzi.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Unul dintre clipurile ei nu are acreditări de conținut, iar Divine nu le poate adăuga ulterior.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Acreditările de conținut ale unuia dintre clipurile ei nu confirmă că a fost filmat cu Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Deja pe acest dispozitiv';

  @override
  String get libraryBackupUnreadableLabel => 'Sărite, nu au putut fi citite';

  @override
  String get libraryBackupUnprovenLabel =>
      'Sărite, fără acreditări de conținut valide';

  @override
  String get libraryBackupDoneButton => 'Gata';

  @override
  String get libraryBackupUnavailable =>
      'Contul tău nu e încă pregătit. Încearcă din nou peste puțin timp.';

  @override
  String get libraryBackupNothingToBackUp => 'Încă nu e nimic de salvat.';

  @override
  String get libraryBackupSignerFailed =>
      'Cheia contului tău nu poate fi accesată. Verifică-ți conexiunea și încearcă din nou.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Acreditările de conținut nu au putut fi verificate. Conectează-te la internet și încearcă din nou.';

  @override
  String get libraryBackupWrongAccount =>
      'Această copie aparține altui cont. Conectează-te cu acel cont ca s-o restaurezi.';

  @override
  String get libraryBackupNotABackup => 'Acest fișier nu este o copie Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Această copie e dintr-o versiune mai nouă de Divine. Actualizează aplicația și încearcă din nou.';

  @override
  String get libraryBackupDamaged =>
      'Această copie este deteriorată. Nu s-a restaurat nimic.';

  @override
  String get libraryBackupStorageFailed =>
      'Fișierul nu a putut fi citit sau scris. Verifică dacă ai destul spațiu și încearcă din nou.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Setările de conținut NSFW sunt gestionate pe divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Acest videoclip are restricție de vârstă. Gestionează setările de conținut pentru adulți pe divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine nu tolerează conținutul inacceptabil sau utilizatorii abuzivi.';

  @override
  String get cameraTipsOpenLabel => 'Sfaturi de 6 secunde';

  @override
  String get cameraTipsSheetTitle => 'Sfaturi de 6 secunde';

  @override
  String get cameraTipsAttribution => 'Tutoriale de la @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Pentru acest instrument';

  @override
  String get cameraTipsMoreSection => 'Mai multe sfaturi de 6 secunde';

  @override
  String get cameraTipsAllSection => 'Urmărește tutoriale de 6 secunde';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Nu s-au putut încărca tutorialele video';

  @override
  String get cameraTipsLoadErrorRetry => 'Încearcă din nou';

  @override
  String get cameraTipsEmptyMessage =>
      'Revino curând pentru noi tutoriale de 6 secunde de la @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Redă tutorialul';

  @override
  String get cameraTipsPauseVideoLabel => 'Pune tutorialul pe pauză';

  @override
  String get cameraTipsClosePlayerLabel => 'Închide playerul tutorialului';

  @override
  String get cameraTipsFullscreenLabel => 'Vezi tutorialul pe tot ecranul';

  @override
  String get cameraTipsExitFullscreenLabel => 'Ieși din ecranul complet';

  @override
  String get cameraTipsLoadingLabel => 'Se încarcă tutorialele';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Muzică: $work de $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Creator';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author pe $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licență';

  @override
  String get cameraTipsCreditEdited => 'Editată pentru acest tutorial';

  @override
  String get cameraTipsVideoUnavailable =>
      'Previzualizarea nu este disponibilă acum';

  @override
  String get cameraTipsQuickTipCapture =>
      'Atinge sau ține apăsat declanșatorul pentru clipuri de până la 6 secunde, apoi finisează-le în editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Atinge declanșatorul ca să surprinzi cadru cu cadru o animație în buclă.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Invită prieteni să filmați împreună o buclă de 6 secunde pe ecran împărțit.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Atinge și ține apăsat oriunde pe previzualizarea pătrată pentru bucle instant de 6 secunde.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Fiecare video Divine este filmat în aplicație ca fluxul să rămână creat de oameni.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Taie clipuri, adaugă sunete, desenează sau pune stickere — schița ta rămâne în siguranță.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Stilizează textele și trage-le oriunde pe cadru.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Desenează direct peste video, scoate în evidență momente sau acoperă zonele pe care vrei să le ascunzi.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Adaugă mențiuni, provocări sau stickere de răspuns ca și alții să intre în bucla ta.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Adaugă muzică, sunete proprii sau voce și sincronizează-le cu clipurile tale.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Aranjează clipurile în ecran împărțit sau detașează-le ca suprapuneri plutitoare.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Combină efecte vizuale, filtre sau ajustări de culoare pentru un stil propriu.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Atinge sau ține apăsat ca să filmezi';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Atinge pentru a captura un cadru';

  @override
  String get videoRecorderShutterHintClassic =>
      'Atinge și ține apăsat oriunde ca să filmezi';

  @override
  String get walletTitle => 'Portofel';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu și Zap-uri';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats',
      few: '$count sats',
      one: '$count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage =>
      'Portofelul nu este disponibil pentru acest cont.';

  @override
  String get walletApprovalNeededTitle => 'Aprobă configurarea portofelului';

  @override
  String get walletApprovalNeededBody =>
      'Semnatarul tău are nevoie de permisiune pentru a configura portofelul Cashu.';

  @override
  String get walletApprovalNeededAction => 'Încearcă din nou';

  @override
  String get walletPendingRecoveryNotice =>
      'Se verifică o plată anterioară în fundal. Reîmprospătează dacă soldul pare incomplet.';

  @override
  String get walletRefreshTooltip => 'Reîmprospătează portofelul';

  @override
  String get walletDepositAction => 'Depune';

  @override
  String get walletWithdrawAction => 'Retrage';

  @override
  String get walletReceiveTokenAction => 'Primește token';

  @override
  String get walletSendTokenAction => 'Trimite token';

  @override
  String get walletDepositTitle => 'Depune prin Lightning';

  @override
  String get walletAmountSatsLabel => 'Sumă (sats)';

  @override
  String get walletCreateInvoiceAction => 'Creează factură';

  @override
  String get walletInvoiceReadyTitle => 'Factură Lightning';

  @override
  String get walletCopyInvoiceAction => 'Copiază factura';

  @override
  String get walletInvoiceCopied => 'Factura a fost copiată în clipboard';

  @override
  String get walletCheckPaymentAction => 'Verifică plata';

  @override
  String get walletDismissAction => 'Închide';

  @override
  String get walletWithdrawTitle => 'Plătește factură Lightning';

  @override
  String get walletInvoiceInputLabel => 'Factură BOLT11';

  @override
  String get walletPayInvoiceAction => 'Plătește factura';

  @override
  String get walletReceiveTokenTitle => 'Revendică token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Revendică';

  @override
  String get walletSendTokenTitle => 'Creează token Cashu';

  @override
  String get walletExportTokenAction => 'Creează token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu gata';

  @override
  String get walletCopyTokenAction => 'Copiază token';

  @override
  String get walletTokenCopied => 'Tokenul a fost copiat în clipboard';

  @override
  String get walletLightningAddressCopied => 'Adresa Lightning a fost copiată';

  @override
  String get walletMintsSectionTitle => 'Mint-uri';

  @override
  String get walletNoMintsConfigured => 'Nu există mint-uri configurate încă.';

  @override
  String get walletAddMintAction => 'Adaugă mint';

  @override
  String get walletAddMintTitle => 'Adaugă mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL mint';

  @override
  String get walletHistorySectionTitle => 'Activitate recentă';

  @override
  String get walletHistoryEmpty => 'Nicio activitate în portofel încă.';

  @override
  String get walletHistoryReceived => 'Primit';

  @override
  String get walletHistorySent => 'Trimis';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'S-au adăugat $count sats în portofel',
      few: 'S-au adăugat $count sats în portofel',
      one: 'S-a adăugat $count sat în portofel',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Factura nu este încă plătită. Plătește factura și verifică din nou.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'S-au revendicat $count sats',
      few: 'S-au revendicat $count sats',
      one: 'S-a revendicat $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'S-a creat un token de $count sats',
      few: 'S-a creat un token de $count sats',
      one: 'S-a creat un token de $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'S-au plătit $count sats',
      few: 'S-au plătit $count sats',
      one: 'S-a plătit $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Plata așteaptă confirmarea.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Starea plății este incertă — fondurile pot fi încă în tranzit. Reîmprospătează portofelul înainte de a reîncerca.';

  @override
  String get walletFeedbackMintAdded => 'Mint adăugat';

  @override
  String get walletPaymentInsufficientBalance =>
      'Nu ai destui sats pentru a acoperi suma și comisioanele.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Această persoană nu poate primi Zap-uri.';

  @override
  String get walletGenericError => 'Operațiunea portofelului a eșuat';

  @override
  String get walletNotReadyError =>
      'Portofelul nu este încă gata. Deschide Portofel din Setări pentru a finaliza configurarea.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Trimite Zap lui $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Trimite un Zap';

  @override
  String get zapCustomAmountLabel => 'Sumă personalizată (sats)';

  @override
  String get zapCommentLabel => 'Notă (poate fi publică)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trimite $count sats',
      few: 'Trimite $count sats',
      one: 'Trimite $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Sold insuficient. Depune sats prin Lightning pentru a continua.';

  @override
  String get zapAddSatsAction => 'Adaugă sats prin Lightning';

  @override
  String get zapSendingLabel => 'Se trimite Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ai trimis $count sats',
      few: 'Ai trimis $count sats',
      one: 'Ai trimis $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap în așteptarea confirmării';

  @override
  String get zapUncertainTitle => 'Stare Zap incertă';

  @override
  String get zapUncertainBody =>
      'Această plată poate fi încă în tranzit. Nu reîncerca orbește — reîmprospătează portofelul înainte de a trimite din nou.';

  @override
  String get zapFailedTitle => 'Zap eșuat';

  @override
  String get zapDoneAction => 'Gata';

  @override
  String get zapRetryAction => 'Încearcă din nou';

  @override
  String get zapCancelAction => 'Anulează';

  @override
  String get walletPaymentSendingDisabled =>
      'Trimiterea de Zaps este dezactivată pentru acest cont.';

  @override
  String get walletPaymentInvalidInput =>
      'Verifică factura sau tokenul și încearcă din nou.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Mută mai întâi fondurile din portofel';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Portofelul tău conține încă sats ecash. Retrage sau exportă soldul înainte de a șterge acest cont — cheile de semnare șterse nu pot fi recuperate.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'O plată din portofel este încă în curs de decontare în fundal. Deschide portofelul și reîmprospătează până se finalizează înainte de a șterge acest cont.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Ai un token Cashu exportat care nu a fost încă revendicat. Verifică-i starea sau recuperează-l înainte de a șterge acest cont.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Există un fișier local de portofel pe acest dispozitiv, dar cheia sa de criptare nu a putut fi citită. Verifică portofelul înainte de a șterge acest cont.';

  @override
  String get walletOpenWalletAction => 'Deschide portofelul';

  @override
  String get walletCustodyDisclosure =>
      'Soldurile ecash sunt păstrate de mint-ul tău Cashu, nu de Divine. Divine nu poate recupera fonduri dacă un mint se închide sau nu mai onorează tokenurile.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Trimiterea de Zaps și depunerile noi sunt dezactivate pentru acest cont. Poți în continuare să retragi sau să exporți soldul rămas.';

  @override
  String get walletTakeBackTokenAction => 'Ia înapoi';

  @override
  String get walletReviewPaymentAction => 'Verifică plata';

  @override
  String get walletReviewTokenAction => 'Verifică tokenul';

  @override
  String get walletPreviewAmountLabel => 'Sumă';

  @override
  String get walletWithdrawFeeReserveLabel => 'Rezervă max. comision';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Editează';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Acest token provine de la un mint necunoscut ($mintHost). Revendică doar tokenuri de la mint-uri de încredere.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Ai o factură de depunere Lightning activă care nu a expirat încă. Deschide portofelul și verifică plata înainte de a șterge acest cont.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Portofelul tău conține încă $count sats. Retrage sau exportă soldul înainte de a șterge acest cont — cheile de semnare șterse nu pot fi recuperate.',
      few:
          'Portofelul tău conține încă $count sats. Retrage sau exportă soldul înainte de a șterge acest cont — cheile de semnare șterse nu pot fi recuperate.',
      one:
          'Portofelul tău conține încă $count sat. Retrage sau exportă soldul înainte de a șterge acest cont — cheile de semnare șterse nu pot fi recuperate.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Șterge oricum';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Pierzi definitiv fondurile din portofel?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Ștergerea acestui cont șterge definitiv cheile sale de semnare. Orice sold ecash rămas sau plată în așteptare se va pierde pentru totdeauna și nu poate fi recuperat de Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ștergerea acestui cont șterge definitiv cheile sale de semnare. Cei $count sats rămași se vor pierde pentru totdeauna și nu pot fi recuperați de Divine.',
      few:
          'Ștergerea acestui cont șterge definitiv cheile sale de semnare. Cei $count sats rămași se vor pierde pentru totdeauna și nu pot fi recuperați de Divine.',
      one:
          'Ștergerea acestui cont șterge definitiv cheile sale de semnare. $count sat rămas se va pierde pentru totdeauna și nu poate fi recuperat de Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Șterge și pierde fondurile';

  @override
  String get yearInReviewTitle => '2026 în buclă';

  @override
  String get yearInReviewUnavailable => 'Retrospectiva ta nu este disponibilă.';

  @override
  String yearInReviewThrough(String date) {
    return 'Până la $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Arată statisticile mele';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Top $countString dintre clipurile mele după aprecieri',
      few: 'Top $countString dintre clipurile mele după aprecieri',
      one: 'Clipul meu cu cele mai multe aprecieri',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Ne vedem în bucla următoare.';

  @override
  String get yearInReviewPreview => 'Creează-mi retrospectiva';

  @override
  String get yearInReviewSharePost => 'Distribuie postarea';

  @override
  String get yearInReviewPublicPost =>
      'Oricine poate vedea și distribui această postare.';

  @override
  String get yearInReviewPost => 'Publică pe Divine';

  @override
  String get yearInReviewCommunity => 'Anul Divine în bucle';

  @override
  String get yearInReviewPosts => 'Clipuri pe care le-am postat';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Persoane care au urmărit din $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Unele videoclipuri nu erau disponibile și au fost omise din retrospectivă.';

  @override
  String get watchHistoryTitle => 'Istoric de vizionare';

  @override
  String get watchHistorySettingsSubtitle =>
      'Videoclipurile pe care le-ai văzut pe acest dispozitiv';

  @override
  String get watchHistoryEmptyTitle => 'Încă nimic vizionat';

  @override
  String get watchHistoryEmptyMessage =>
      'Videoclipurile pe care le vezi apar aici, ca să le poți regăsi.';

  @override
  String get watchHistoryClearLabel => 'Șterge istoricul de vizionare';

  @override
  String get watchHistoryClearConfirmTitle => 'Ștergi istoricul de vizionare?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Va fi șters de pe acest dispozitiv, iar acțiunea nu poate fi anulată. Videoclipurile pe care le-ai văzut deja pot reapărea în feedurile tale.';

  @override
  String get watchHistoryClearConfirmButton => 'Șterge';

  @override
  String get watchHistoryClearFailed =>
      'Nu am putut șterge istoricul de vizionare. Încearcă din nou.';

  @override
  String get desktopRailActivity => 'Activitate';

  @override
  String get desktopRailLibrary => 'Bibliotecă';

  @override
  String get desktopRailCreate => 'Creează';

  @override
  String get desktopToggleAutoAdvance => 'Avansare automată';

  @override
  String get desktopToggleReactions => 'Reacții';

  @override
  String get desktopAboutMadeWith => 'Creat împreună cu';

  @override
  String get desktopProvenanceVerified => 'Verificat';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Filmat cu camera Divine și semnat pe dispozitiv.';

  @override
  String get desktopProvenanceHowWeVerify => 'Cum verificăm';

  @override
  String get desktopMenuComment => 'Comentează';

  @override
  String get desktopCopyLink => 'Copiază linkul';

  @override
  String get desktopShareTitle => 'Distribuie bucla';

  @override
  String get desktopShareSendTo => 'Trimite către';

  @override
  String get desktopShareSaveToLibrary => 'Salvează în bibliotecă';

  @override
  String get desktopShareEscToClose => 'Esc pentru a închide';

  @override
  String get desktopCreatorLatestLoops => 'Cele mai noi bucle';

  @override
  String get desktopCreatorOpenProfile => 'Deschide profilul';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Urmărit de $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Urmărit de $first și $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Urmărit de $first, $second și încă $count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Profil confirmat';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Vezi cum este confirmat acest profil';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Acest profil a confirmat controlul asupra conturilor de mai jos.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation confirmă controlul asupra conturilor legate, nu identitatea legală.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Deschide profilul $platform pentru $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Conturi legate';
}
