// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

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
  String get homeNewCreator => 'Nouveau créateur';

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
    return 'Passer au compte $account pour ouvrir ce message ?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Messages privés';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Afficher une notification sans le nom de l’expéditeur ni le contenu du message.';

  @override
  String get dmNotificationMessageUnavailable => 'Ce message est indisponible.';

  @override
  String get devOptionsClipRecovery => 'Récupération de clips';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Trouve les enregistrements stockés sous un autre compte et les fichiers vidéo qu\'aucune entrée ne référence plus.';

  @override
  String get devOptionsClipRecoveryScan => 'Analyser';

  @override
  String get devOptionsClipRecoveryFailure =>
      'La récupération des clips a échoué';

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
      other: '$drafts brouillons',
      one: '$drafts brouillon',
    );
    return 'Visible actuellement : $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'Masqués sous d\'autres comptes';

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
      other: '$drafts brouillons',
      one: '$drafts brouillon',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Déplacer vers ce compte';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Fichiers non référencés : $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport =>
      'Reconstruire dans la bibliothèque';

  @override
  String get devOptionsClipRecoveryEmpty => 'Rien à récupérer';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips récupérés',
      one: '$count clip récupéré',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Rapport de récupération copié';

  @override
  String get devOptionsStorageFootprint => 'Empreinte de stockage';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Tous les dossiers dans lesquels l\'app écrit. Vider le cache n\'en libère qu\'une partie.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Mesurer';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Total : $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Rapport de stockage copié';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Impossible de mesurer le stockage';

  @override
  String get feedTuningMoreLabel => 'Plus comme ça';

  @override
  String get feedTuningLessLabel => 'Moins comme ça';

  @override
  String get feedTuningUndo => 'Annuler';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Ouvrir la vidéo référencée';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsSecureAccount => 'Sécurise ton compte';

  @override
  String get settingsSessionExpired => 'Session expirée';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Reconnecte-toi pour récupérer l\'accès complet';

  @override
  String get settingsAccountRestoreFailed =>
      'Impossible de restaurer le compte';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'On n’a pas pu déverrouiller ce compte sur cet appareil. Te reconnecter à ce compte signifie te déconnecter de celui que tu utilises maintenant.';

  @override
  String get settingsCreatorAnalytics => 'Stats créateur';

  @override
  String get settingsSupportCenter => 'Centre d\'aide';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsBlueskyPublishing => 'Publication Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Gère la diffusion croisée vers Bluesky';

  @override
  String get settingsNostrSettings => 'Réglages Nostr';

  @override
  String get settingsIntegratedApps => 'Apps intégrées';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Apps tierces approuvées qui tournent dans Divine';

  @override
  String get settingsExperimentalFeatures => 'Fonctionnalités expérimentales';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Des réglages qui peuvent avoir des ratés—essaie-les si tu es curieux.';

  @override
  String get settingsLegal => 'Mentions légales';

  @override
  String get settingsIntegrationPermissions => 'Permissions d\'intégration';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Vérifie et révoque les approbations d\'intégration enregistrées';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionEmpty => 'Version';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Le mode développeur est déjà activé';

  @override
  String get settingsDeveloperModeEnabled => 'Mode développeur activé !';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Encore $count appuis pour activer le mode développeur';
  }

  @override
  String get settingsShareDivine => 'Partage Divine avec tes amis';

  @override
  String get settingsSwitchAccount => 'Changer de compte';

  @override
  String get settingsAddAnotherAccount => 'Ajouter un autre compte';

  @override
  String get settingsAccountSwitchFailed =>
      'Impossible de changer de compte. Réessaie.';

  @override
  String get settingsUnsavedDraftsTitle => 'Brouillons non enregistrés';

  @override
  String get settingsUploadInProgressTitle => 'Envoi en cours';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vidéos',
      one: 'vidéo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tes vidéos restent en brouillons',
      one: 'ta vidéo reste en brouillon',
    );
    return 'Tu as encore $count $_temp0 en cours d\'envoi. Changer de compte arrête l\'envoi — $_temp1 dans ce compte.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'brouillons',
      one: 'brouillon',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 's',
      one: '',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tes brouillons',
      one: 'ton brouillon',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'les',
      one: 'le',
    );
    return 'Tu as $count $_temp0 non enregistré$_temp1. Changer de compte va garder $_temp2, mais tu voudras peut-être $_temp3 publier ou relire d\'\'abord.';
  }

  @override
  String get settingsCancel => 'Annuler';

  @override
  String get settingsSwitchAnyway => 'Changer quand même';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'La session de ce compte a expiré. Y revenir signifie te déconnecter de celui que tu utilises maintenant.';

  @override
  String get settingsAppVersionLabel => 'Version de l\'app';

  @override
  String get settingsAppLanguage => 'Langue de l\'app';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (par défaut)';
  }

  @override
  String get settingsAppLanguageTitle => 'Langue de l\'app';

  @override
  String get settingsAppLanguageDescription =>
      'Choisis la langue de l\'interface';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Utiliser la langue de l\'appareil';

  @override
  String get settingsGeneralTitle => 'Réglages généraux';

  @override
  String get settingsContentSafetyTitle => 'Contenu et sécurité';

  @override
  String get settingsPrivacySubtitle =>
      'Choisis les données d\'usage que tu partages';

  @override
  String get privacySettingsAnalyticsSection => 'Statistiques';

  @override
  String get privacySettingsShareUsage => 'Partager les données d\'usage';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Ça nous aide à voir ce qui sert vraiment. Si tu désactives, les données en attente sur cet appareil sont supprimées. Les rapports de plantage sont toujours envoyés pour qu\'on puisse corriger les bugs.';

  @override
  String get privacySettingsSaveFailed =>
      'Nous n\'avons pas pu enregistrer ça. Les données d\'usage restent désactivées pour l\'instant.';

  @override
  String get privacySettingsMessagesSection => 'Messages';

  @override
  String get privacySettingsTypingIndicators => 'Indicateurs de saisie';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Vois quand quelqu\'un t\'écrit. Quand une mise à jour permettra à Divine de le partager, les autres verront aussi quand tu écris.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Nous n\'avons pas pu enregistrer ça. Les indicateurs de saisie restent comme avant.';

  @override
  String get generalSettingsSectionIntegrations => 'Intégrations';

  @override
  String get generalSettingsSectionViewing => 'Visionnage';

  @override
  String get generalSettingsSectionCreating => 'Création';

  @override
  String get generalSettingsSectionApp => 'Application';

  @override
  String get appearanceSettingsTitle => 'Apparence';

  @override
  String get appearanceSettingsSubtitle =>
      'Choisis l\'apparence de Divine sur cet appareil';

  @override
  String get appearanceSettingsSystem => 'Paramètre du système';

  @override
  String get appearanceSettingsLight => 'Clair';

  @override
  String get appearanceSettingsDark => 'Sombre';

  @override
  String get appearanceSettingsTextSize => 'Taille du texte';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Suit la taille du texte réglée sur ton appareil';

  @override
  String get appearanceSettingsTextSizeSmall => 'Petite';

  @override
  String get appearanceSettingsTextSizeMedium => 'Moyenne';

  @override
  String get appearanceSettingsTextSizeLarge => 'Grande';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Très grande';

  @override
  String get generalSettingsClosedCaptions => 'Sous-titres';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Affiche les sous-titres quand les vidéos en proposent';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Vidéos carrées uniquement';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Garde les fils dans le format carré classique';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'boucles',
      many: 'boucles',
      one: 'boucle',
    );
    return '$compactCount $_temp0 de tous les temps';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount de tous les temps';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Afficher le total des loops';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Le nombre de loops sur toutes les vidéos de la personne qui les a créées';

  @override
  String get generalSettingsShowVideoLoops => 'Afficher les loops de la vidéo';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Le nombre de fois où la vidéo que tu regardes a tourné en boucle';

  @override
  String get generalSettingsShowPublishedDate =>
      'Afficher la date de publication';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Quand la vidéo que tu regardes a été publiée';

  @override
  String get contentPreferencesTitle => 'Préférences de contenu';

  @override
  String get contentPreferencesContentFilters => 'Filtres de contenu';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Gère les filtres d\'avertissement';

  @override
  String get contentPreferencesContentLanguage => 'Langue du contenu';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (par défaut)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Étiquette tes vidéos avec une langue pour que les spectateurs puissent filtrer le contenu.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Utiliser la langue de l\'appareil (par défaut)';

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
  String get contentPreferencesAudioSharing => 'Rendre mon audio réutilisable';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Quand c\'est activé, les autres peuvent utiliser l\'audio de tes vidéos';

  @override
  String get contentPreferencesMusicMode => 'Mode musique';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Désactive le nettoyage du bruit qui écrase les instruments. Mieux pour la musique, plus rugueux pour les voix.';

  @override
  String get contentPreferencesAccountLabels => 'Étiquettes de compte';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Auto-étiquette ton contenu';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Étiquettes de contenu du compte';

  @override
  String get contentPreferencesClearAll => 'Tout effacer';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Sélectionne tout ce qui s\'applique à ton compte';

  @override
  String get contentPreferencesDoneNoLabels => 'Terminé (aucune étiquette)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Terminé ($count sélectionnées)';
  }

  @override
  String get contentFiltersAdultContent => 'Contenu pour adultes';

  @override
  String get contentFiltersViolenceGore => 'VIOLENCE ET HORREUR';

  @override
  String get contentFiltersSubstances => 'Substances';

  @override
  String get contentFiltersOther => 'Autre';

  @override
  String get contentFiltersShow => 'Afficher';

  @override
  String get contentFiltersWarn => 'Avertir';

  @override
  String get contentFiltersFilterOut => 'Filtrer';

  @override
  String get contentFiltersShowDescription => 'Se lance normalement';

  @override
  String get contentFiltersWarnDescription => 'Te demande d\'abord';

  @override
  String get contentFiltersFilterOutDescription => 'N\'apparaît jamais';

  @override
  String get contentFiltersAgeGateTitle => 'Confirme que tu as au moins 18 ans';

  @override
  String get contentFiltersAgeGateBody =>
      'Ça débloque les filtres marqués d\'un cadenas.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Ouvrir $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Ce compte n\'est pas disponible';

  @override
  String get profileInvalidId => 'ID de profil invalide';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName sur Divine';
  }

  @override
  String get profileShareFailed => 'Échec du partage du profil. Réessaie.';

  @override
  String get profileShowLessForYou =>
      'Voir moins de vidéos de ce compte dans Pour toi';

  @override
  String get profileRestoreForYou => 'Rétablir ce compte dans Pour toi';

  @override
  String get profileCopyPublicKey => 'Copier la clé publique (npub)';

  @override
  String get profileGetEmbedCode => 'Obtenir le code d\'intégration';

  @override
  String get profilePublicKeyCopied => 'Clé publique copiée';

  @override
  String get profileEmbedCodeCopied => 'Code d\'intégration copié';

  @override
  String get profileMoreTooltip => 'Plus';

  @override
  String get profileMoreSemanticLabel => 'Plus d\'options';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Fermer l\'avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Fermer l\'aperçu de l\'avatar';

  @override
  String get profileFollowingLabel => 'Abonné';

  @override
  String get profileFollowLabel => 'Suivre';

  @override
  String get profileBlockedLabel => 'Bloqué';

  @override
  String get profileFollowersLabel => 'Abonnés';

  @override
  String get profileFollowingStatLabel => 'Abonnements';

  @override
  String get profileVideosLabel => 'Vidéos';

  @override
  String get profileCollabsLabel => 'Collabs';

  @override
  String get profileLikedLabel => 'J\'aime';

  @override
  String get profileRepostsLabel => 'Reposts';

  @override
  String get profileListsLabel => 'Listes';

  @override
  String get profileCommentsLabel => 'Commentaires';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations de collaborateur restent à envoyer',
      one: '$count invitation de collaborateur reste à envoyer',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'On a gardé l\'invitation en file d\'attente. Réessaie ici.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Pour « $title ». Réessaie ici.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Réessayer';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Nouvel essai';

  @override
  String get profileSaveFailedTitle =>
      'Les modifications de ton profil n\'ont pas été envoyées';

  @override
  String get profileSaveFailedDetail =>
      'On les a gardées. Réessaie pour les envoyer maintenant.';

  @override
  String get profileSaveRetryAction => 'Réessayer';

  @override
  String get profileSaveRetryingAction => 'Nouvel essai';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays n\'ont pas répondu, donc on ne peut pas vérifier si ton profil a des modifications plus récentes. Réessaie ou retire ces relays.',
      many:
          '$relays n\'ont pas répondu, donc on ne peut pas vérifier si ton profil a des modifications plus récentes. Réessaie ou retire ces relays.',
      one:
          '$relays n\'a pas répondu, donc on ne peut pas vérifier si ton profil a des modifications plus récentes. Réessaie ou retire ce relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Le relay de Divine n\'a pas répondu, donc on ne peut pas vérifier si ton profil a des modifications plus récentes. Réessaie dans un instant.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Le renvoi des invitations de collaborateur est indisponible pour le moment.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations de collaborateur restent à envoyer.',
      one: '$count invitation de collaborateur reste à envoyer.',
      zero: 'Invitations de collaborateur envoyées.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborateurs ne peuvent pas être invités.',
      one: '$count collaborateur ne peut pas être invité.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count utilisateurs';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Bloquer $displayName ?';
  }

  @override
  String get profileBlockExplanation => 'Quand tu bloques quelqu\'un :';

  @override
  String get profileBlockBulletHidePosts =>
      'Ses posts n\'apparaîtront plus dans tes fils.';

  @override
  String get profileBlockBulletCantView =>
      'Il ne pourra plus voir ton profil, te suivre, ou voir tes posts.';

  @override
  String get profileBlockBulletNoNotify =>
      'Il ne sera pas prévenu du changement.';

  @override
  String get profileBlockBulletYouCanView =>
      'Tu pourras toujours voir son profil.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Bloquer $displayName';
  }

  @override
  String get profileCancelButton => 'Annuler';

  @override
  String get profileLearnMore => 'En savoir plus';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Débloquer $displayName ?';
  }

  @override
  String get profileUnblockExplanation =>
      'Quand tu débloques cet utilisateur :';

  @override
  String get profileUnblockBulletShowPosts =>
      'Ses posts réapparaîtront dans tes fils.';

  @override
  String get profileUnblockBulletCanView =>
      'Il pourra voir ton profil, te suivre, et voir tes posts.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Il ne sera pas prévenu du changement.';

  @override
  String get profileLearnMoreAt => 'En savoir plus sur ';

  @override
  String get profileUnblockButton => 'Débloquer';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Ne plus suivre $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Bloquer $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Débloquer $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Signaler $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Décerner un badge';

  @override
  String get profileCardUnwatched => 'Vidéos que tu n’as pas encore vues';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Décerner un badge à $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Ajouter $displayName à une liste';
  }

  @override
  String get profileNoCollabsTitle => 'Pas encore de collabs';

  @override
  String get profileCollabsOwnEmpty =>
      'Les vidéos que tu co-réalises apparaîtront ici';

  @override
  String get profileCollabsOtherEmpty =>
      'Les vidéos qu\'il co-réalise apparaîtront ici';

  @override
  String get profileErrorLoadingCollabs => 'Erreur de chargement des collabs';

  @override
  String get profileNoSavedVideosTitle => 'Rien d\'enregistré pour l\'instant';

  @override
  String get profileSavedOwnEmpty =>
      'Mets des vidéos en favoris depuis le menu de partage et elles apparaîtront ici.';

  @override
  String get profileErrorLoadingSaved =>
      'Erreur de chargement des vidéos enregistrées';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Impossible de déverrouiller tes favoris privés, il se peut donc qu\'il en manque. Tire vers le bas pour réessayer.';

  @override
  String get profileNoCommentsOwnTitle => 'Pas encore de commentaires';

  @override
  String get profileNoCommentsOtherTitle => 'Aucun commentaire';

  @override
  String get profileCommentsOwnEmpty =>
      'Tes commentaires et réponses apparaîtront ici';

  @override
  String get profileCommentsOtherEmpty =>
      'Ses commentaires et réponses apparaîtront ici';

  @override
  String get profileErrorLoadingComments =>
      'Erreur de chargement des commentaires';

  @override
  String get profileVideoRepliesSection => 'Réponses vidéo';

  @override
  String get profileCommentsSection => 'Commentaires';

  @override
  String get profileEditLabel => 'Modifier';

  @override
  String get profileLibraryLabel => 'Bibliothèque';

  @override
  String get profileNoLikedVideosTitle => 'Pas encore de vidéos aimées';

  @override
  String get profileLikedOwnEmpty => 'Les vidéos que tu aimes apparaîtront ici';

  @override
  String get profileLikedOtherEmpty =>
      'Les vidéos qu\'il aime apparaîtront ici';

  @override
  String get profileErrorLoadingLiked =>
      'Erreur de chargement des vidéos aimées';

  @override
  String get profileNoRepostsTitle => 'Pas encore de reposts';

  @override
  String get profileRepostsOwnEmpty =>
      'Les vidéos que tu reposte apparaîtront ici';

  @override
  String get profileRepostsOtherEmpty =>
      'Les vidéos qu\'il reposte apparaîtront ici';

  @override
  String get profileErrorLoadingReposts =>
      'Erreur de chargement des vidéos repostées';

  @override
  String get profileNoVideosTitle => 'Pas encore de vidéos';

  @override
  String get profileVideoSearchLabel => 'Rechercher des vidéos';

  @override
  String get profileVideoSearchOwnTitle => 'Rechercher dans tes vidéos';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Rechercher dans les vidéos de $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Trouve n\'importe quelle vidéo par son titre, sa description ou ses hashtags.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Partage ta première vidéo pour la voir ici';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Cet utilisateur n\'a pas encore partagé de vidéos';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Miniature vidéo $number';
  }

  @override
  String get profileVideoPinnedValue => 'Épinglée';

  @override
  String get profilePinSuccess => 'Épinglée en haut de ton profil.';

  @override
  String get profileUnpinSuccess =>
      'Désépinglée. De retour à sa place habituelle.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tu peux épingler jusqu\'à $count vidéos. Désépingle-en une pour faire de la place.',
      one:
          'Tu peux épingler $count vidéo. Désépingle-la pour faire de la place.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Impossible d\'accéder au réseau. Vérifie ta connexion et réessaie.';

  @override
  String get profilePinFailed =>
      'Impossible d\'épingler cette vidéo. Réessaie.';

  @override
  String get profileUnpinFailed =>
      'Impossible de désépingler cette vidéo. Réessaie.';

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
  String get profileShowMore => 'Afficher plus';

  @override
  String get profileShowLess => 'Afficher moins';

  @override
  String get dmMessageDisplayLimitReached =>
      'Le reste de ce message n’est pas affiché.';

  @override
  String get profileCompleteYourProfile => 'Complète ton profil';

  @override
  String get profileCompleteSubtitle =>
      'Ajoute ton nom, ta bio et ta photo pour commencer';

  @override
  String get profilePleaseTryAgain => 'Réessaie';

  @override
  String get profileSecureYourAccount => 'Sécurise ton compte';

  @override
  String get profileSecureSubtitle =>
      'Ajoute un e-mail et un mot de passe pour récupérer ton compte sur n\'importe quel appareil';

  @override
  String get profileRetryButton => 'Réessayer';

  @override
  String get profileSessionExpired => 'Session expirée';

  @override
  String get profileSignInToRestore =>
      'Reconnecte-toi pour récupérer l\'accès complet';

  @override
  String get profileSignInButton => 'Se connecter';

  @override
  String get profileMaybeLaterLabel => 'Plus tard';

  @override
  String get profileSecurePrimaryButton => 'Ajouter e-mail et mot de passe';

  @override
  String get profileCompletePrimaryButton => 'Mettre à jour ton profil';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'J\'aime';

  @override
  String get profileMyLibraryLabel => 'Ma bibliothèque';

  @override
  String get profileMessageLabel => 'Message';

  @override
  String get profileShareLabel => 'Partager le profil';

  @override
  String get profileDeletedAccountName => 'Compte supprimé';

  @override
  String get inboxActionReportVanishedAccount => 'Signaler ce compte';

  @override
  String get inboxActionBlockVanishedAccount => 'Bloquer ce compte';

  @override
  String get inboxActionUnblockVanishedAccount => 'Débloquer ce compte';

  @override
  String get inboxBlockedVanishedAccount => 'Ce compte a été bloqué';

  @override
  String get inboxUnblockedVanishedAccount => 'Ce compte a été débloqué';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Cela retire la conversation de votre boîte de réception. Si cette personne vous réécrit, une nouvelle conversation commence.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Ce compte a été supprimé';

  @override
  String get profileUserFallback => 'utilisateur';

  @override
  String get profileLinkCopied => 'Lien du profil copié';

  @override
  String get profileSetupEditProfileTitle => 'Modifier le profil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Configure ton profil avant d’ajouter une adresse NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Créer un profil';

  @override
  String get profileSetupBackLabel => 'Retour';

  @override
  String get profileSetupAboutNostr => 'À propos de Nostr';

  @override
  String get profileSetupProfilePublished => 'Profil publié avec succès !';

  @override
  String get profileSetupUnsavedChangesTitle =>
      'Enregistrer les modifications ?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Enregistre tes modifications avant de partir, ou abandonne-les et continue.';

  @override
  String get profileSetupUnsavedChangesSaveButton =>
      'Enregistrer les modifications';

  @override
  String get profileSetupUnsavedChangesDiscardButton =>
      'Abandonner les modifications';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Continuer à modifier';

  @override
  String get profileSetupCreateNewProfile => 'Créer un nouveau profil ?';

  @override
  String get profileSetupNoExistingProfile =>
      'On n\'a pas trouvé de profil existant sur tes relays. Publier va créer un nouveau profil. Continuer ?';

  @override
  String get profileSetupPublishButton => 'Publier';

  @override
  String get profileSetupUsernameTaken =>
      'Ce nom d\'utilisateur vient d\'être pris. Choisis-en un autre.';

  @override
  String get profileSetupClaimFailed =>
      'Échec de la réservation du nom d\'utilisateur. Réessaie.';

  @override
  String get profileSetupPublishFailed =>
      'Échec de la publication du profil. Réessaie.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Impossible d\'accéder au réseau. Vérifie ta connexion et réessaie.';

  @override
  String get profileSetupDisplayNameLabel => 'Nom affiché';

  @override
  String get profileSetupDisplayNameRequired => 'Entre un nom affiché';

  @override
  String get profileSetupBioLabel => 'Bio (facultatif)';

  @override
  String get profileSetupWebsiteLabel => 'Site web (facultatif)';

  @override
  String get profileSetupPublicKeyLabel => 'Clé publique (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nom d\'utilisateur (facultatif)';

  @override
  String get profileSetupUsernameHelper =>
      'Utilise seulement des lettres (a-z), des chiffres et des tirets : ça devient ton adresse web, tonnom.divine.video. Les espaces et les symboles passent très bien dans « Nom affiché ».';

  @override
  String get profileSetupSaveButton => 'Enregistrer';

  @override
  String get profileSetupSavingButton => 'Enregistrement...';

  @override
  String get profileSetupImageUrlTitle => 'Ajouter une URL d\'image';

  @override
  String get profileSetupImageSelectionFailed =>
      'Échec de la sélection d\'image. Colle plutôt une URL d\'image ci-dessous.';

  @override
  String get profileSetupImagesTypeGroup => 'images';

  @override
  String get cameraPickErrorPermissionDenied =>
      'L\'accès à la caméra est désactivé. Active-le dans les Réglages pour prendre une photo.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'L\'accès à la caméra n\'est pas autorisé sur cet appareil.';

  @override
  String get cameraPickErrorBusy =>
      'Le sélecteur est déjà ouvert. Ferme-le et réessaie.';

  @override
  String get cameraPickErrorGeneric =>
      'Impossible d\'ouvrir la caméra. Réessaie.';

  @override
  String get profileSetupGotItButton => 'Compris';

  @override
  String get profileSetupUploadFailedGeneric =>
      'L\'envoi de l\'image a échoué. Réessaie plus tard.';

  @override
  String get profileSetupUploadNetworkError =>
      'Erreur réseau : vérifie ta connexion internet et réessaie.';

  @override
  String get profileSetupUploadAuthError =>
      'Erreur d\'authentification : déconnecte-toi et reconnecte-toi.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Fichier trop gros : choisis une image plus petite (10 Mo max).';

  @override
  String get profileSetupUploadServerError =>
      'L\'envoi de l\'image a échoué. Nos serveurs sont temporairement indisponibles. Réessaie dans un instant.';

  @override
  String get profileSetupBannerClearButton => 'Supprimer la bannière';

  @override
  String get profileSetupBannerChangeColor => 'Couleur de la bannière';

  @override
  String get profileSetupChangeBannerTitle => 'Changer la bannière';

  @override
  String get profileSetupBannerColorPickerTitle =>
      'Modifier la couleur de la bannière';

  @override
  String get profileSetupBannerColorCustom => 'Personnalisée';

  @override
  String get profileSetupBannerColorNone => 'Aucune couleur';

  @override
  String get profileSetupBannerColorLime => 'Citron vert';

  @override
  String get profileSetupBannerColorYellow => 'Jaune';

  @override
  String get profileSetupBannerColorViolet => 'Violet clair';

  @override
  String get profileSetupBannerColorPink => 'Rose';

  @override
  String get profileSetupBannerColorOrange => 'Orange';

  @override
  String get profileSetupBannerColorPurple => 'Violet';

  @override
  String get profileSetupAvatarClearButton => 'Supprimer la photo';

  @override
  String get profileSetupImageTakePhoto => 'Prendre une photo';

  @override
  String get profileSetupImageUploadFromCameraRoll =>
      'Importer depuis la galerie';

  @override
  String get profileSetupImagePasteLink => 'Coller un lien d\'image';

  @override
  String get profileSetupEditAvatarLabel => 'Modifier la photo de profil';

  @override
  String get profileSetupEditBannerLabel => 'Modifier la bannière';

  @override
  String get profileSetupUsernameChecking =>
      'Vérification de la disponibilité...';

  @override
  String get profileSetupUsernameAvailable => 'Nom d\'utilisateur disponible !';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Nom d\'utilisateur déjà pris';

  @override
  String get profileSetupUsernameReserved => 'Nom d\'utilisateur réservé';

  @override
  String get profileSetupContactSupport => 'Contacter le support';

  @override
  String get profileSetupCheckAgain => 'Vérifier à nouveau';

  @override
  String get profileSetupUsernameBurned =>
      'Ce nom d\'utilisateur n\'est plus disponible';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Seuls les lettres (a-z), les chiffres et les tirets sont autorisés';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Le nom d\'utilisateur ne peut pas commencer ni finir par un tiret';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Le nom d\'utilisateur doit faire 3 à 63 caractères';

  @override
  String get profileSetupUsernameNetworkError =>
      'Impossible de vérifier la disponibilité. Réessaie.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Format de nom d\'utilisateur invalide';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Échec de la vérification de disponibilité';

  @override
  String get profileSetupUsernameReservedTitle => 'Nom d\'utilisateur réservé';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Le nom $username est réservé. Dis-nous pourquoi il devrait être à toi.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'ex. c\'est mon nom de marque, mon nom de scène, etc.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Déjà contacté le support ? Appuie sur « Vérifier à nouveau » pour voir s\'il t\'a été libéré.';

  @override
  String get profileSetupSupportRequestSent =>
      'Demande envoyée au support ! On te répondra bientôt.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Impossible d\'ouvrir l\'e-mail. Envoie à : names@divine.video';

  @override
  String get profileSetupSendRequest => 'Envoyer la demande';

  @override
  String get profileSetupUseOwnNip05 => 'Utiliser ta propre adresse NIP-05';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Un nom comme toi@tondomaine.fr qui pointe vers ton compte Nostr. Pas de domaine à toi ? Ignore cette option : ton nom d\'utilisateur divine.video fait déjà l\'affaire.';

  @override
  String get profileSetupNip05AddressLabel => 'Adresse NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Format NIP-05 invalide (ex. : nom@domaine.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Utilise le champ nom d\'utilisateur ci-dessus pour divine.video';

  @override
  String get nostrSettingsNip05Address => 'Adresse NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Utilise ton nom d\'utilisateur divine.video, ou fais pointer ton identifiant vers une adresse NIP-05 sur un domaine que tu contrôles.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Enregistrer le NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 enregistré';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Impossible d\'enregistrer le NIP-05. Réessaie.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Utiliser ton propre NIP-05 ?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'Le NIP-05 relie un nom comme toi@tondomaine.fr à ton identité Nostr. Tu dois contrôler le domaine et héberger un fichier de vérification au bon chemin. Si c\'est mal réglé, on ne te trouve plus et ton identifiant vérifié disparaît. Continue seulement si tu as déjà tout configuré.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Continuer';

  @override
  String get profileSetupNip05ConfirmCancel => 'Annuler';

  @override
  String get profileSetupProfilePicturePreview =>
      'Aperçu de la photo de profil';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine tourne sur Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' un protocole ouvert résistant à la censure qui permet aux gens de communiquer en ligne sans dépendre d\'une seule entreprise ou plateforme. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Quand tu t\'inscris sur Divine, tu reçois une nouvelle identité Nostr.';

  @override
  String get nostrInfoOwnership =>
      'Nostr te permet de posséder ton contenu, ton identité et ton graphe social, que tu peux utiliser dans plein d\'apps. Résultat : plus de choix, moins de dépendance, et un internet social plus sain et résilient.';

  @override
  String get nostrInfoLingo => 'Le jargon Nostr :';

  @override
  String get nostrInfoNpubLabel => 'npub :';

  @override
  String get nostrInfoNpubDescription =>
      ' Ton adresse Nostr publique. Tu peux la partager sans risque et les autres pourront te trouver, te suivre ou t\'envoyer des messages dans toutes les apps Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec :';

  @override
  String get nostrInfoNsecDescription =>
      ' Ta clé privée et preuve de propriété. Elle donne le contrôle complet de ton identité Nostr, donc ';

  @override
  String get nostrInfoNsecWarning => 'garde-la toujours secrète !';

  @override
  String get nostrInfoUsernameLabel =>
      'Nom d\'utilisateur Nostr (adresse NIP-05) :';

  @override
  String get nostrInfoUsernameDescription =>
      ' Un nom lisible (comme @nom.divine.video) qui pointe vers ton npub. Ça rend ton identité Nostr plus facile à reconnaître et vérifier, un peu comme une adresse e-mail.';

  @override
  String get nostrInfoLearnMoreAt => 'En savoir plus sur ';

  @override
  String get nostrInfoGotIt => 'Compris !';

  @override
  String get videoGridRefreshLabel => 'Recherche de plus de vidéos';

  @override
  String get videoGridOptionsTitle => 'Options de la vidéo';

  @override
  String get videoGridEditVideo => 'Modifier la vidéo';

  @override
  String get videoGridPinVideo => 'Épingler la vidéo';

  @override
  String get videoGridUnpinVideo => 'Désépingler la vidéo';

  @override
  String get videoGridDeleteVideo => 'Supprimer la vidéo';

  @override
  String get videoGridDeletingContent => 'Suppression du contenu...';

  @override
  String get exploreTabFeatured => 'À la une';

  @override
  String get exploreTabClassics => 'Classiques';

  @override
  String get exploreTabLatest => 'Récents';

  @override
  String get exploreTabNew => 'Nouveautés';

  @override
  String get exploreTabNewDiviners => 'Nouveaux Diviners';

  @override
  String get exploreTabPopular => 'Populaire';

  @override
  String get exploreTabCategories => 'Catégories';

  @override
  String get exploreTabForYou => 'Pour toi';

  @override
  String get exploreTabLists => 'Listes';

  @override
  String get exploreTabIntegratedApps => 'Apps intégrées';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsorisé par $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsorisé';
  }

  @override
  String get featuredTabEmpty => 'Rien ici pour l\'instant. Repasse bientôt.';

  @override
  String get featuredTabLoadFailed => 'Impossible de charger cette collection.';

  @override
  String get featuredTabRetry => 'Réessayer';

  @override
  String get exploreNoVideosAvailable => 'Aucune vidéo disponible';

  @override
  String get exploreErrorLoadingLists =>
      'Erreur de chargement des listes. Réessaie.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles vidéos',
      one: '$count nouvelle vidéo',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Lire la vidéo';

  @override
  String get videoPlayerMute => 'Couper le son de la vidéo';

  @override
  String get videoPlayerUnmute => 'Réactiver le son de la vidéo';

  @override
  String get videoPlayerTapHint =>
      'Appuyez pour lire ou mettre en pause. Double appui pour aimer.';

  @override
  String get videoSettingsMenuOpen => 'Ouvrir les paramètres de lecture';

  @override
  String get videoSettingsMenuClose => 'Fermer les paramètres de lecture';

  @override
  String get videoSettingsCaptionsEnable => 'Activer les sous-titres';

  @override
  String get videoSettingsCaptionsDisable => 'Désactiver les sous-titres';

  @override
  String get videoSettingsAutoAdvanceOn => 'Passage automatique activé';

  @override
  String get videoSettingsAutoAdvanceOff => 'Passage automatique désactivé';

  @override
  String get videoSettingsCaptionsOn => 'Sous-titres activés';

  @override
  String get videoSettingsCaptionsOff => 'Sous-titres désactivés';

  @override
  String get videoSettingsReactionsOn => 'Réactions activées';

  @override
  String get videoSettingsReactionsOff => 'Réactions désactivées';

  @override
  String get videoSettingsReactionsEnable => 'Afficher les réactions';

  @override
  String get videoSettingsReactionsDisable => 'Masquer les réactions';

  @override
  String get feedReactionDismiss => 'Masquer la réaction';

  @override
  String get feedReactionOpenComment => 'Ouvrir dans les commentaires';

  @override
  String get contentWarningLabel => 'Avertissement de contenu';

  @override
  String get contentWarningNudity => 'Nudité';

  @override
  String get contentWarningSexualContent => 'Contenu sexuel';

  @override
  String get contentWarningPornography => 'Pornographie';

  @override
  String get contentWarningGraphicMedia => 'Médias choquants';

  @override
  String get contentWarningViolence => 'Violence';

  @override
  String get contentWarningSelfHarm => 'Automutilation';

  @override
  String get contentWarningDrugUse => 'Usage de drogues';

  @override
  String get contentWarningAlcohol => 'Alcool';

  @override
  String get contentWarningTobacco => 'Tabac';

  @override
  String get contentWarningGambling => 'Jeux d\'argent';

  @override
  String get contentWarningProfanity => 'Langage grossier';

  @override
  String get contentWarningFlashingLights => 'Lumières clignotantes';

  @override
  String get contentWarningAiGenerated => 'Généré par IA';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Contenu sensible';

  @override
  String get contentWarningDescNudity =>
      'Contient de la nudité ou de la nudité partielle';

  @override
  String get contentWarningDescSexual => 'Contient du contenu sexuel';

  @override
  String get contentWarningDescPorn =>
      'Contient du contenu pornographique explicite';

  @override
  String get contentWarningDescGraphicMedia =>
      'Contient des images choquantes ou dérangeantes';

  @override
  String get contentWarningDescViolence => 'Contient du contenu violent';

  @override
  String get contentWarningDescSelfHarm =>
      'Contient des références à l\'automutilation';

  @override
  String get contentWarningDescDrugs => 'Contient du contenu lié aux drogues';

  @override
  String get contentWarningDescAlcohol => 'Contient du contenu lié à l\'alcool';

  @override
  String get contentWarningDescTobacco => 'Contient du contenu lié au tabac';

  @override
  String get contentWarningDescGambling =>
      'Contient du contenu lié aux jeux d\'argent';

  @override
  String get contentWarningDescProfanity => 'Contient un langage fort';

  @override
  String get contentWarningDescFlashingLights =>
      'Contient des lumières clignotantes (avertissement photosensibilité)';

  @override
  String get contentWarningDescAiGenerated => 'Ce contenu a été généré par IA';

  @override
  String get contentWarningDescSpoiler => 'Contient des spoilers';

  @override
  String get contentWarningDescContentWarning =>
      'Le créateur a marqué ça comme sensible';

  @override
  String get contentWarningDescDefault => 'Le créateur a signalé ce contenu';

  @override
  String get contentWarningDetailsTitle => 'Avertissements de contenu';

  @override
  String get contentWarningDetailsSubtitle =>
      'Le créateur a appliqué ces étiquettes :';

  @override
  String get contentWarningManageFilters => 'Gérer les filtres de contenu';

  @override
  String get contentWarningViewAnyway => 'Voir quand même';

  @override
  String get contentWarningReportContentTooltip => 'Signaler le contenu';

  @override
  String get contentWarningBlockUserTooltip => 'Bloquer l\'utilisateur';

  @override
  String get contentWarningBlockedTitle => 'Contenu bloqué';

  @override
  String get contentWarningBlockedPolicy =>
      'Ce contenu a été bloqué pour violation des règles.';

  @override
  String get contentWarningNoticeTitle => 'Avertissement de contenu';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Contenu potentiellement choquant';

  @override
  String get contentWarningView => 'Voir';

  @override
  String get contentWarningReportAction => 'Signaler';

  @override
  String get contentWarningHideAllLikeThis => 'Masquer tout contenu de ce type';

  @override
  String get contentWarningNoFilterYet =>
      'Pas encore de filtre enregistré pour cet avertissement.';

  @override
  String get contentWarningHiddenConfirmation =>
      'On masquera les posts comme ça désormais.';

  @override
  String get communitySuggestTitle => 'Aide à classifier ça';

  @override
  String get communitySuggestSubtitle =>
      'Il manque un avertissement de contenu ? Ta suggestion est publique, signée et ne peut pas être retirée.';

  @override
  String get communitySuggestSubmit => 'Suggérer';

  @override
  String get communitySuggestSuccess => 'Merci. Ta suggestion a été envoyée.';

  @override
  String get communitySuggestFailure =>
      'Impossible d\'envoyer ta suggestion. Réessaie.';

  @override
  String get communitySuggestAlready => 'Tu l\'as suggéré';

  @override
  String get videoErrorNotFound => 'Vidéo introuvable';

  @override
  String get videoErrorPlayback => 'Erreur de lecture vidéo';

  @override
  String get videoErrorAgeRestricted => 'Contenu réservé aux adultes';

  @override
  String get videoErrorUnavailable => 'Vidéo indisponible';

  @override
  String get videoErrorUnavailableBody =>
      'Cette vidéo n\'est pas disponible pour le moment.';

  @override
  String get videoErrorRetry => 'Réessayer';

  @override
  String get videoErrorContentRestricted => 'Contenu restreint';

  @override
  String get videoErrorContentRestrictedBody =>
      'Cette vidéo a été retirée car elle enfreignait nos règles de contenu.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Vérifie ton âge pour voir cette vidéo.';

  @override
  String get videoErrorSkip => 'Passer';

  @override
  String get videoErrorVerifyAgeButton => 'Vérifier l\'âge';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Impossible de vérifier ton âge. Réessaie.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Impossible de lancer cette vidéo. Réessaie.';

  @override
  String get videoErrorAdultContentLocked =>
      'Cette vidéo est réservée aux adultes.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Délai de vérification dépassé. Vérifie ta connexion ou réessaie dans un instant.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Le contenu pour adultes est désactivé';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Active-le dans tes filtres de contenu pour regarder cette vidéo.';

  @override
  String get videoErrorAdultContentHiddenAction =>
      'Ouvrir les filtres de contenu';

  @override
  String get videoDetailLoadError => 'Échec du chargement de la vidéo';

  @override
  String get videoDetailLoadErrorBody =>
      'Quelque chose a déraillé en chemin. Réessaie.';

  @override
  String get videoDetailNotFoundBody =>
      'Elle a peut-être été supprimée, elle est hors de portée, ou tes réglages la masquent.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Tes données locales sont abîmées';

  @override
  String get databaseCorruptionBody =>
      'Ferme Divine et rouvre-la : on répare ça automatiquement. On sauve ce qu\'on peut de tes brouillons et clips, le reste se recharge.';

  @override
  String get databaseCorruptionCloseButton => 'Fermer Divine';

  @override
  String get videoDetailContextTitle => 'Vidéo partagée';

  @override
  String get videoDetailCloseSemanticLabel => 'Fermer le lecteur vidéo';

  @override
  String get videoFollowButtonFollow => 'Suivre';

  @override
  String get audioAttributionOriginalSound => 'Son original';

  @override
  String get audioAttributionUnavailableSound => 'Son indisponible';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'avec @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'avec @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collaborateurs',
      one: '$count collaborateur',
    );
    return '$_temp0. Appuie pour voir le profil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'En attente';

  @override
  String get videoCollaboratorPendingSemanticLabel =>
      'Collaborateur en attente';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending en attente)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Appuie pour voir le profil.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Touche pour voir les vidéos avec ce hashtag.';
  }

  @override
  String get listAttributionFallback => 'Liste';

  @override
  String get shareVideoLabel => 'Partager la vidéo';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Impossible d\'envoyer à $recipientName';
  }

  @override
  String get shareFailedToSend => 'Échec de l\'envoi de la vidéo';

  @override
  String get shareAddedToBookmarks => 'Ajouté aux favoris';

  @override
  String get shareRemovedFromBookmarks => 'Retiré des favoris';

  @override
  String get shareFailedToAddBookmark => 'Échec de l\'ajout aux favoris';

  @override
  String get shareFailedToRemoveBookmark => 'Échec du retrait des favoris';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Impossible de déverrouiller tes favoris privés, donc rien n\'a changé. Réessaie dans un instant.';

  @override
  String get shareActionFailed => 'Action échouée';

  @override
  String get shareWithTitle => 'Partager avec';

  @override
  String get shareFindPeople => 'Trouver des gens';

  @override
  String get shareFindPeopleMultiline => 'Trouver\ndes gens';

  @override
  String get shareDeliveryFailed => 'Échec de l’envoi pour le moment';

  @override
  String shareDeliveryHeld(String name) {
    return 'L’envoi se fera quand $name sera joignable';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Envoyé';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name sélectionné';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Envoyer à $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Appuie pour envoyer. Maintiens appuyé pour ajouter un message.';

  @override
  String get shareMessageHint => 'Ajouter un message (facultatif)...';

  @override
  String get videoActionUnlike => 'Ne plus aimer la vidéo';

  @override
  String get videoActionLike => 'Aimer la vidéo';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'J\'aime';

  @override
  String get videoActionRepostLabel => 'Reposter';

  @override
  String get videoActionShareLabel => 'Partager';

  @override
  String get videoActionReportLabel => 'Signaler';

  @override
  String get videoActionReport => 'Signaler la vidéo';

  @override
  String get videoActionSave => 'Enregistrer la vidéo';

  @override
  String get videoActionEdit => 'Modifier la vidéo';

  @override
  String get videoActionAboutLabel => 'À propos';

  @override
  String get videoActionEnableAutoAdvance => 'Activer le passage automatique';

  @override
  String get videoActionDisableAutoAdvance =>
      'Désactiver le passage automatique';

  @override
  String get videoActionRemoveRepost => 'Supprimer le repost';

  @override
  String get videoActionRepost => 'Reposter la vidéo';

  @override
  String get videoActionViewComments => 'Voir les commentaires';

  @override
  String get videoActionMoreOptions => 'Plus d\'options';

  @override
  String get videoEngagementLikersTitle => 'Aimé par';

  @override
  String get videoEngagementRepostersTitle => 'Reposté par';

  @override
  String get videoEngagementLikersEmpty => 'Aucun j\'aime pour l\'instant';

  @override
  String get videoEngagementRepostersEmpty => 'Aucun repost pour l\'instant';

  @override
  String get videoEngagementLoadFailed => 'Impossible de charger la liste';

  @override
  String get videoEngagementListIncomplete =>
      'Impossible de charger tout le monde';

  @override
  String get videoOverlayOpenMetadataFromTitle =>
      'Ouvrir les détails de la vidéo';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Ouvrir les détails de la vidéo';

  @override
  String get videoOverlayCommentBarHint => 'Ajouter un commentaire...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Ajouter un commentaire';

  @override
  String get videoOverlayCommentBarSendLabel => 'Envoyer le commentaire';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Commentaire publié';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Impossible de publier le commentaire';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'boucles',
      one: 'boucle',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Pas Divine';

  @override
  String get metadataBadgeHumanMade => 'Fait main';

  @override
  String get metadataSoundsLabel => 'Sons';

  @override
  String get metadataLinksLabel => 'Liens';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Sticker lien, ouvre $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Sticker playlist, ouvre $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Sticker défi, ouvre $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Sticker mention, ouvre le profil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Sticker hashtag, ouvre #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Sticker son, ouvre le son';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Sticker lieu, ouvre $place dans une carte';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Sticker compte à rebours, crée un rappel';

  @override
  String get videoStickerReplySemanticLabel =>
      'Sticker réponse, ouvre ce à quoi cette vidéo répond';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Sticker crew, montre qui est dans cette vidéo';

  @override
  String get videoStickerCrewSheetTitle => 'Dans cette vidéo';

  @override
  String get videoStickerCrewSheetEmpty => 'Personne à afficher ici.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      many: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Rappel créé. On te prévient le moment venu.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Rappel supprimé.';

  @override
  String get videoStickerCountdownOver => 'Ce compte à rebours est terminé.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Active les notifications de Divine pour recevoir le rappel.';

  @override
  String get videoStickerCountdownReminderBody =>
      'C\'est l\'heure ! Le compte à rebours que tu as enregistré vient de se terminer.';

  @override
  String get videoStickerRsvpButton => 'J\'y vais';

  @override
  String get videoStickerRsvpGoingButton => 'Tu y vas';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count y vont',
      many: '$count y vont',
      one: '$count y va',
      zero: 'Personne pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count y vont';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'J\'y vais : $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Connecte-toi pour dire que tu viens.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Rejoindre des événements n\'est pas disponible pour ton compte.';

  @override
  String get videoStickerRsvpFailed => 'Ça n\'est pas passé. Réessaie.';

  @override
  String get videoStickerRsvpJoined =>
      'C\'est noté ! On te le rappelle au début.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Ça commence. Tu as dit que tu venais.';

  @override
  String get videoStickerQuizRightAnswer => 'Bonne réponse';

  @override
  String get videoStickerQuizWrongAnswer => 'Mauvaise réponse';

  @override
  String get videoStickerPollSignInToVote => 'Connecte-toi pour voter.';

  @override
  String get videoStickerPollNotReady =>
      'Connexion en cours. Réessaie dans un instant.';

  @override
  String get videoStickerPollVoteFailed =>
      'Ton vote n\'est pas passé. Réessaie.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Les votes sont publics. Tout le monde peut voir ce que tu as choisi.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      many: '$count de votes',
      one: '$count vote',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Touche pour répondre';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Répondre : $question';
  }

  @override
  String get videoStickerAddYoursButton => 'À ton tour';

  @override
  String get videoStickerAddYoursWatchSeries => 'Voir la série';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Voir la série : $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ép. $episode sur $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Série $seriesName, épisode $episode sur $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ép. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Épisode $episode';
  }

  @override
  String get seriesStripLabel => 'Épisodes';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Épisode $episode, vu';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Épisode $episode, en lecture';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Épisode $episode, pas encore vu';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Épisode $episode, nouveau';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Épisode $episode, indisponible';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted épisodes',
      many: '$formatted épisodes',
      one: '$formatted épisode',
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
  String get seriesSheetSeriesPage => 'Page de la série';

  @override
  String get seriesSheetPlaying => 'En lecture';

  @override
  String get seriesSheetNew => 'Nouveau';

  @override
  String get seriesStripShowAllEpisodes => 'Voir tous les épisodes';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Tu commences à l’épisode $episode ?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Commencer à l’ép. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Recevoir une notification à la sortie de l’épisode $episode';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'On te préviendra quand de nouveaux épisodes sortiront.';

  @override
  String get seriesShelfTitle => 'Séries';

  @override
  String get seriesShelfSeeAll => 'Tout voir';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Jusqu’à l’ép. $episode sur $total';
  }

  @override
  String get seriesShelfEmpty => 'Pas encore de séries';

  @override
  String get exploreTabSeries => 'Séries';

  @override
  String get seriesDiscoveryEmptyTitle => 'Pas encore de séries';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Quand les créateurs commenceront à publier des épisodes, leurs séries apparaîtront ici.';

  @override
  String get seriesDiscoveryErrorTitle => 'Impossible de charger les séries';

  @override
  String get seriesDiscoveryErrorBody => 'Vérifie ta connexion et réessaie.';

  @override
  String get seriesDiscoveryRetry => 'Réessayer';

  @override
  String get seriesDiscoveryLoadingLabel => 'Chargement des séries';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Épisode $episode, à suivre';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status : $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Impossible de créer ta série. Vérifie ta connexion et réessaie.';

  @override
  String get videoSeriesPartTooShort =>
      'Avant de publier, assure-toi que chaque épisode dure au moins une demi-seconde.';

  @override
  String get videoSeriesScheduled =>
      'Une série 60s est publiée tout de suite, donc elle ne peut pas avoir d\'heure de publication. Choisis « Maintenant ».';

  @override
  String get videoMetadataSeriesLabel => 'Série';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Choisir une série';

  @override
  String get videoMetadataSeriesNone => 'Aucun';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · publié comme Ép. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Série sans titre';

  @override
  String get videoSeriesPickerTitle => 'Ajouter à une série';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes',
      many: '$count d’épisodes',
      one: '$count épisode',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'cette vidéo devient l’Ép. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'serait l’Ép. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Aucune série';

  @override
  String get seriesAddEpisodesAction => 'Ajouter des épisodes';

  @override
  String get seriesAddEpisodesHint =>
      'Touche les vidéos dans l’ordre où elles doivent être lues.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajouter $count épisodes',
      many: 'Ajouter $count d’épisodes',
      one: 'Ajouter $count épisode',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes ajoutés',
      many: '$count d’épisodes ajoutés',
      one: '$count épisode ajouté',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Impossible d’ajouter $count vidéos. Réessaie.',
      many: 'Impossible d’ajouter $count de vidéos. Réessaie.',
      one: 'Impossible d’ajouter $count vidéo. Réessaie.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Aucune autre vidéo à ajouter';

  @override
  String get seriesCreateNext => 'Suivant';

  @override
  String get seriesCreateSkip => 'Passer';

  @override
  String get seriesCreateEmptyTitle => 'Ajouter des épisodes plus tard ?';

  @override
  String get seriesCreateEmptyBody =>
      'Les séries vides n’apparaissent ni dans Explorer ni sur ton profil public. Toute personne qui a le lien peut les ouvrir.';

  @override
  String get seriesManageEpisodesTitle => 'Gérer les épisodes';

  @override
  String get seriesManageEpisodesEmpty => 'Plus aucun épisode';

  @override
  String get seriesManageEpisodesSuccess => 'Épisodes mis à jour';

  @override
  String get seriesManageEpisodesFailure =>
      'Impossible d’enregistrer tes modifications. Réessaie.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Publié le $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Retirer l’épisode $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Retirer l’épisode $episode ?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Il quittera la série quand tu enregistreras. La vidéo ne sera pas supprimée.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Retirer';

  @override
  String get seriesMoveEpisodesTitle => 'Déplacer vers cette série ?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count vidéos sont des épisodes d’une autre série. Elles en seront retirées.',
      many:
          '$count de vidéos sont des épisodes d’une autre série. Elles en seront retirées.',
      one:
          '$count vidéo est un épisode d’une autre série. Elle en sera retirée.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Déplacer';

  @override
  String get videoSeriesNewSeries => 'Nouvelle série';

  @override
  String get videoSeriesNameLabel => 'Nom de la série';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Tags des épisodes';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Les nouveaux épisodes commencent avec ces tags. Tu peux encore les modifier à chaque publication.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participations',
      many: '$count de participations',
      one: '$count participation',
      zero: 'Lance-toi',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count participations';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Voir qui a participé';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'À ton tour : $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réponses',
      many: '$count de réponses',
      one: '$count réponse',
      zero: 'Pas encore de réponse',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count réponses';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir $count réponses vidéo',
      many: 'Voir $count de réponses vidéo',
      one: 'Voir $count réponse vidéo',
      zero: 'Réponses vidéo, aucune pour le moment',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Voir $count réponses vidéo';
  }

  @override
  String get videoStickerQuestionSignIn => 'Connecte-toi pour répondre.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Répondre aux questions n\'est pas disponible pour ton compte.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Répondre';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Ta réponse';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Ta réponse n\'est visible que par $name. Cette personne pourra la partager dans une vidéo, sans ton nom.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Envoyer';

  @override
  String get videoStickerQuestionAnswerSent => 'Réponse envoyée.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Cette réponse est trop longue pour être envoyée.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Ta réponse n\'est pas passée. Réessaie.';

  @override
  String get videoStickerAddYoursSignIn => 'Connecte-toi pour participer.';

  @override
  String get videoStickerRepliesManageTitle => 'Réponses vidéo';

  @override
  String get videoStickerRepliesEmpty => 'Pas encore de réponse vidéo.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Impossible de charger les réponses.';

  @override
  String get videoStickerRepliesRetry => 'Réessayer';

  @override
  String get videoStickerRepliesPin => 'Épingler';

  @override
  String get videoStickerRepliesUnpin => 'Désépingler';

  @override
  String get videoStickerRepliesHide => 'Masquer';

  @override
  String get videoStickerRepliesShow => 'Afficher';

  @override
  String get videoStickerRepliesPinned => 'Épinglée';

  @override
  String get videoStickerRepliesHidden => 'Masquée';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Impossible d\'enregistrer. Réessaie.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Voir la réponse de $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Ce lien s\'ouvre en dehors de Divine. Vérifie l\'adresse avant d\'y aller.';

  @override
  String get metadataOriginalSound => 'Son original';

  @override
  String get metadataVerificationLabel => 'Vérification';

  @override
  String get metadataDeviceAttestation => 'Attestation d\'appareil';

  @override
  String get metadataPgpSignature => 'Signature PGP';

  @override
  String get metadataC2paCredentials => 'Content Credentials C2PA';

  @override
  String get metadataProofManifest => 'Manifeste de preuve';

  @override
  String get metadataVerificationInfoTooltip =>
      'Que signifient ces vérifications ?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle =>
      'Ce que signifient ces vérifications';

  @override
  String get metadataVerificationInfoIntro =>
      'Une coche indique que cette partie de la preuve a passé le contrôle.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Une attestation valide de l’appareil peut montrer que c’est bien la vraie app Divine qui a traité ce fichier. Ça ne montre pas comment les images ont été filmées.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Une signature PGP valide permet de vérifier que la vidéo terminée n’a pas changé depuis sa signature.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Un certificat d\'origine aux normes du secteur, transporté dans le fichier — d\'autres apps que Divine peuvent donc le vérifier.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'L\'enregistrement ProofMode publié avec la vidéo : l\'empreinte du fichier et les preuves qui l\'accompagnent.';

  @override
  String get metadataVerificationInfoFootnote =>
      'S’il manque une coche, c’est qu’on n’a pas pu confirmer cette partie. Ça ne veut pas dire que la vidéo est truquée.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'En savoir plus sur $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check : contrôle réussi';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check : contrôle non confirmé';
  }

  @override
  String get metadataCreatorLabel => 'Créateur';

  @override
  String get metadataCollaboratorsLabel => 'Collaborateurs';

  @override
  String get metadataInspiredByLabel => 'Inspiré par';

  @override
  String get metadataRepostedByLabel => 'Reposté par';

  @override
  String get metadataInListsLabel => 'Dans des listes';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count autres',
      many: '+$count autres',
      one: '+$count autre',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Tout voir';

  @override
  String get videoListsTitle => 'Listes avec cette vidéo';

  @override
  String get videoListsEmpty => 'Aucune liste publique trouvée';

  @override
  String get videoListsIncomplete =>
      'Affichage des listes mises à jour le plus récemment.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count autres';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loops';
  }

  @override
  String get metadataLikesLabel => 'J\'aime';

  @override
  String get metadataCommentsLabel => 'Commentaires';

  @override
  String get metadataRepostsLabel => 'Reposts';

  @override
  String get metadataVineStatsLabel => 'Sur Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loops · $likes J\'aime · $comments commentaires · $reposts reposts';
  }

  @override
  String get metadataDivineStatsLabel => 'Sur Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views vues · $likes J\'aime · $comments commentaires · $reposts reposts';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes J\'aime · $comments commentaires · $reposts reposts';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Publié le $date';
  }

  @override
  String get devOptionsTitle => 'Options développeur';

  @override
  String get devOptionsDisableDeveloperMode => 'Désactiver le mode développeur';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Masquer les options développeur des réglages';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Mode développeur désactivé';

  @override
  String get devOptionsShorebirdTitle => 'Correctifs Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Correctif actif';

  @override
  String get devOptionsShorebirdNoPatch => 'Aucun correctif installé';

  @override
  String get devOptionsShorebirdUnavailable =>
      'Indisponible dans cette version';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Les correctifs fonctionnent uniquement dans une version créée avec shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Lecture de l’état du correctif…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Canal de test pas encore vérifié.';

  @override
  String get devOptionsShorebirdCheck => 'Vérifier le canal de test';

  @override
  String get devOptionsShorebirdApply => 'Appliquer le correctif de test';

  @override
  String get devOptionsShorebirdUseStable => 'Revenir aux mises à jour stables';

  @override
  String get devOptionsShorebirdChecking => 'Vérification du canal de test…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Un correctif de test est prêt à être appliqué.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Aucun correctif de test pour cette version.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Téléchargé. Redémarrez l’app pour le charger.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Un retour arrière est prêt. Redémarrez pour revenir à la version de base.';

  @override
  String get devOptionsShorebirdApplying => 'Téléchargement et installation…';

  @override
  String get devOptionsShorebirdApplied =>
      'Installé. Redémarrez l’app pour le charger.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Rien n’a été installé. Vérifiez le canal de test et réessayez.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Sélection du canal stable…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Canal stable sélectionné. Redémarrez l’app pour rechercher un patch stable.';

  @override
  String get devOptionsShorebirdFailure =>
      'Ça n’a pas fonctionné. Consultez les journaux pour plus de détails.';

  @override
  String get devOptionsPageLoadTimes => 'Temps de chargement';

  @override
  String get devOptionsNoPageLoads =>
      'Aucun chargement de page enregistré pour le moment.\nNavigue dans l\'app pour voir les données de temps.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Visible : ${visibleMs}ms  |  Données : ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Écrans les plus lents';

  @override
  String get devOptionsVideoPlaybackFormat => 'Format de lecture vidéo';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Changer d\'environnement ?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Passer à $envName ?\n\nCette action va effacer les données vidéo en cache et se reconnecter au nouveau relay.';
  }

  @override
  String get devOptionsCancel => 'Annuler';

  @override
  String get devOptionsSwitch => 'Changer';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Passé à $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Passé à $formatName — cache effacé';
  }

  @override
  String get featureFlagTitle => 'Indicateurs de fonctionnalité';

  @override
  String get featureFlagResetAllTooltip => 'Réinitialiser tous les indicateurs';

  @override
  String get featureFlagError => 'Erreur';

  @override
  String get relaySettingsTitle => 'Relays';

  @override
  String get relaySettingsInfoTitle =>
      'Divine est un système ouvert - tu contrôles tes connexions';

  @override
  String get relaySettingsInfoDescription =>
      'Ces relays distribuent ton contenu sur le réseau Nostr décentralisé. Tu peux en ajouter ou en retirer comme tu veux.';

  @override
  String get relaySettingsLearnMoreNostr => 'En savoir plus sur Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Trouve des relays publics sur nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'App non fonctionnelle';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine a besoin d\'au moins un relay pour charger des vidéos, publier du contenu et synchroniser les données.';

  @override
  String get relaySettingsRestoreDefaultRelay =>
      'Restaurer le relay par défaut';

  @override
  String get relaySettingsAddCustomRelay => 'Ajouter un relay personnalisé';

  @override
  String get relaySettingsAddRelay => 'Ajouter un relay';

  @override
  String get relaySettingsRetry => 'Réessayer';

  @override
  String get relaySettingsNoStats =>
      'Aucune statistique disponible pour le moment';

  @override
  String get relaySettingsConnection => 'Connexion';

  @override
  String get relaySettingsConnected => 'Connecté';

  @override
  String get relaySettingsDisconnected => 'Déconnecté';

  @override
  String get relaySettingsSessionDuration => 'Durée de session';

  @override
  String get relaySettingsLastConnected => 'Dernière connexion';

  @override
  String get relaySettingsDisconnectedLabel => 'Déconnecté';

  @override
  String get relaySettingsReason => 'Raison';

  @override
  String get relaySettingsActiveSubscriptions => 'Abonnements actifs';

  @override
  String get relaySettingsTotalSubscriptions => 'Total des abonnements';

  @override
  String get relaySettingsEventsReceived => 'Événements reçus';

  @override
  String get relaySettingsEventsSent => 'Événements envoyés';

  @override
  String get relaySettingsRequestsThisSession => 'Requêtes cette session';

  @override
  String get relaySettingsFailedRequests => 'Requêtes échouées';

  @override
  String get relaySettingsLoadingRelayInfo =>
      'Chargement des infos du relay...';

  @override
  String get relaySettingsAboutRelay => 'À propos du relay';

  @override
  String get relaySettingsSupportedNips => 'NIPs supportés';

  @override
  String get relaySettingsSoftware => 'Logiciel';

  @override
  String get relaySettingsViewWebsite => 'Voir le site web';

  @override
  String get relaySettingsRemoveRelayTitle => 'Retirer le relay ?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Tu es sûr de vouloir retirer ce relay ?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Retirer le relay Divine ?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Retirer le relay de Divine dégradera l\'expérience dans l\'app. Les vidéos, la publication et la synchronisation risquent d\'être moins fiables. À réserver aux utilisateurs Nostr expérimentés.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Retirer le relay';

  @override
  String get relaySettingsCancel => 'Annuler';

  @override
  String get relaySettingsRemove => 'Retirer';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay retiré : $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Échec du retrait du relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Reconnexion forcée au relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Connecté à $count relay(s) !';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Échec de la connexion aux relays. Vérifie ta connexion réseau.';

  @override
  String get relaySettingsStillConnecting =>
      'Connexion aux relays toujours en cours. Patiente un instant.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Enregistré sur cet appareil. On le synchronisera avec ton compte quand la publication refonctionnera.';

  @override
  String get relaySettingsAddRelayTitle => 'Ajouter un relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Entre l\'URL WebSocket du relay que tu veux ajouter :';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Parcours les relays publics sur nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Ajouter';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay ajouté : $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Échec de l\'ajout du relay. Vérifie l\'URL et réessaie.';

  @override
  String get relaySettingsInvalidUrl =>
      'L\'URL du relay doit commencer par wss:// ou ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'L\'URL du relay doit utiliser wss:// (ws:// est autorisé seulement pour localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay par défaut restauré : $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Échec de la restauration du relay par défaut. Vérifie ta connexion réseau.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'Impossible d\'ouvrir le navigateur';

  @override
  String get relaySettingsFailedToOpenLink => 'Échec de l\'ouverture du lien';

  @override
  String get relaySettingsExternalRelay => 'Relay externe';

  @override
  String get relaySettingsNotConnected => 'Non connecté';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Déconnecté il y a $duration';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count abos';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count événements';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'il y a $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine utilise le protocole Nostr pour la publication décentralisée. Ton contenu vit sur les relays que tu choisis, et tes clés sont ton identité.';

  @override
  String get nostrSettingsSectionNetwork => 'Réseau';

  @override
  String get nostrSettingsSectionAccount => 'Compte';

  @override
  String get nostrSettingsSectionDangerZone => 'Zone de danger';

  @override
  String get nostrSettingsRelays => 'Relais';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Gère les connexions aux relays Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnostics relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Débogue la connectivité des relays et les soucis réseau';

  @override
  String get nostrSettingsMediaServers => 'Serveurs média';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configure les serveurs d\'upload Blossom';

  @override
  String get settingsDeveloperOptions => 'Options développeur';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Sélecteur d\'environnement et réglages de débogage';

  @override
  String get nostrSettingsKeyManagement => 'Gestion des clés';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Exporte, sauvegarde et restaure tes clés Nostr';

  @override
  String get nostrSettingsClientAttribution => 'Attribution du client';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Ajoute un tag client Divine aux événements que tu publies pour que les autres apps Nostr puissent les attribuer correctement. Sans lui, les signalements que tu envoies pèsent moins lourd quand nos modérateurs les examinent. Les listes que tu enregistres sans lui n\'apparaissent pas dans Explorer.';

  @override
  String get nostrSettingsMoveAccount => 'Déplacer ton compte';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Télécharge ton archive et déplace tes publications et vidéos vers un autre relais ou serveur média.';

  @override
  String get nostrSettingsRemoveKeys => 'Retirer les clés de l\'appareil';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Supprime ta clé privée de cet appareil uniquement. Ton contenu reste sur les relays, mais tu auras besoin de ta sauvegarde nsec pour accéder à nouveau à ton compte.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Impossible de retirer ce compte de cet appareil. Réessaie.';

  @override
  String get nostrSettingsDeleteAccount => 'Supprimer le compte et les données';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Envoie des demandes de suppression pour ton contenu et te déconnecte sur cet appareil. Les relays, clients, index de recherche et autres appareils connectés peuvent garder des copies.';

  @override
  String get relayDiagnosticTitle => 'Diagnostics relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Actualiser les diagnostics';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Dernière actualisation : $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'État du relay';

  @override
  String get relayDiagnosticInitialized => 'Initialisé';

  @override
  String get relayDiagnosticReady => 'Prêt';

  @override
  String get relayDiagnosticNotInitialized => 'Non initialisé';

  @override
  String get relayDiagnosticDatabaseEvents => 'Événements en base';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Abonnements actifs';

  @override
  String get relayDiagnosticExternalRelays => 'Relays externes';

  @override
  String get relayDiagnosticConfigured => 'Configuré';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay(s)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Connecté';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Événements vidéo';

  @override
  String get relayDiagnosticHomeFeed => 'Fil d\'accueil';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count vidéos';
  }

  @override
  String get relayDiagnosticDiscovery => 'Découverte';

  @override
  String get relayDiagnosticLoading => 'Chargement';

  @override
  String get relayDiagnosticYes => 'Oui';

  @override
  String get relayDiagnosticNo => 'Non';

  @override
  String get relayDiagnosticTestDirectQuery => 'Tester une requête directe';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Connectivité réseau';

  @override
  String get relayDiagnosticRunNetworkTest => 'Lancer un test réseau';

  @override
  String get relayDiagnosticBlossomServer => 'Serveur Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Tester tous les endpoints';

  @override
  String get relayDiagnosticStatus => 'État';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Erreur';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'URL de base';

  @override
  String get relayDiagnosticSummary => 'Résumé';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (moy. ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Retester tout';

  @override
  String get relayDiagnosticRetrying => 'Nouvelle tentative...';

  @override
  String get relayDiagnosticRetryConnection => 'Réessayer la connexion';

  @override
  String get relayDiagnosticTroubleshooting => 'Dépannage';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Vert = Connecté et fonctionnel\n• Rouge = Connexion échouée\n• Si le test réseau échoue, vérifie ta connexion internet\n• Si les relays sont configurés mais non connectés, appuie sur « Réessayer la connexion »\n• Fais une capture d\'écran pour le débogage';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Tous les endpoints REST sont sains !';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Certains endpoints REST ont échoué - voir les détails ci-dessus';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return '$count événements vidéo trouvés en base';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Requête échouée. Réessaie.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Connecté à $count relay(s) !';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Échec de la connexion aux relays';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Nouvelle tentative de connexion échouée. Réessaie.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Connecté et authentifié';

  @override
  String get relayDiagnosticConnectedOnly => 'Connecté';

  @override
  String get relayDiagnosticNotConnected => 'Non connecté';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Aucun relay configuré';

  @override
  String get relayDiagnosticFailed => 'Échec';

  @override
  String get notificationSettingsTitle => 'Notifications';

  @override
  String get notificationSettingsResetTooltip => 'Réinitialiser par défaut';

  @override
  String get notificationSettingsDelivery => 'Distribution';

  @override
  String get notificationSettingsDeliveryInstant => 'Instantanée';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Chaque notification, dès que ça se passe';

  @override
  String get notificationSettingsDeliverySummarized => 'Résumée';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Moins d\'alertes : on regroupe les j\'aime et les reposts, et on reste discret la nuit';

  @override
  String get notificationSettingsTypes => 'Types de notifications';

  @override
  String get notificationSettingsLikes => 'J\'aime';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Quand quelqu\'un aime tes vidéos';

  @override
  String get notificationSettingsComments => 'Commentaires';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Quand quelqu\'un commente tes vidéos';

  @override
  String get notificationSettingsFollows => 'Abonnements';

  @override
  String get notificationSettingsFollowsSubtitle => 'Quand quelqu\'un te suit';

  @override
  String get notificationSettingsMentions => 'Mentions';

  @override
  String get notificationSettingsMentionsSubtitle => 'Quand tu es mentionné';

  @override
  String get notificationSettingsReposts => 'Reposts';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Quand quelqu\'un reposte tes vidéos';

  @override
  String get notificationSettingsNewPosts => 'Nouvelles vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Quand quelqu\'un que tu suis publie';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Afficher l\'activité du nouveau post sur l\'écran verrouillé';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Vues, likes et commentaires de la première heure de ton post';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Les activités en direct sont désactivées pour Divine dans les Réglages de l\'iPhone';

  @override
  String get notificationSettingsActions => 'Actions';

  @override
  String get notificationSettingsMarkAllAsRead => 'Tout marquer comme lu';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Marquer toutes les notifications comme lues';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Toutes les notifications marquées comme lues';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Échec du marquage de toutes comme lues';

  @override
  String get notificationSettingsResetToDefaults =>
      'Réglages réinitialisés par défaut';

  @override
  String get notificationSettingsAbout => 'À propos des notifications';

  @override
  String get notificationSettingsAboutDescription =>
      'Les notifications fonctionnent grâce au protocole Nostr. Les mises à jour en temps réel dépendent de ta connexion aux relays Nostr. Certaines notifications peuvent avoir du retard.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Afficher uniquement les vidéos hébergées par Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Masquer les vidéos servies par d\'autres hébergeurs média';

  @override
  String get safetySettingsModeration => 'Modération';

  @override
  String get safetySettingsBlockedUsers => 'Utilisateurs bloqués';

  @override
  String get safetySettingsAgeVerification => 'Vérification d\'âge';

  @override
  String get safetySettingsAgeConfirmation =>
      'Je confirme avoir 18 ans ou plus';

  @override
  String get safetySettingsAgeRequired =>
      'Requis pour voir du contenu pour adultes';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Débloque les filtres pour l’alcool, le tabac, les drogues, le langage vulgaire et les jeux d’argent. Les paramètres de contenu NSFW sont gérés sur divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Verrouillé pour ton compte';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Ton compte n\'est pas encore confirmé, ce réglage est donc en attente.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Réessayer';

  @override
  String get safetySettingsAgeCheckInProgress => 'Vérification...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Impossible de vérifier ton compte pour l\'instant. Réessaie dans un moment.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Service de modération officiel (activé par défaut)';

  @override
  String get safetySettingsPeopleIFollow => 'Les gens que je suis';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'S\'abonner aux étiquettes des gens que tu suis';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler =>
      'Ajouter un étiqueteur personnalisé';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Entre le npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Ajouter un étiqueteur personnalisé';

  @override
  String get safetySettingsRemoveLabeler => 'Supprimer l\'étiqueteur';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Entre l\'adresse npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Aucun utilisateur bloqué';

  @override
  String get safetySettingsUnblock => 'Débloquer';

  @override
  String get safetySettingsUserUnblocked => 'Utilisateur débloqué';

  @override
  String get safetySettingsCancel => 'Annuler';

  @override
  String get safetySettingsAdd => 'Ajouter';

  @override
  String get analyticsTitle => 'Stats créateur';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostics';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Basculer les diagnostics';

  @override
  String get analyticsRetry => 'Réessayer';

  @override
  String get analyticsUnableToLoad => 'Impossible de charger les stats.';

  @override
  String get analyticsServerUnavailable =>
      'Les stats créateur rencontrent un problème de serveur. Réessaie dans un instant.';

  @override
  String get analyticsConnectionIssue =>
      'Les stats créateur n’ont pas pu se connecter. Vérifie ta connexion et réessaie.';

  @override
  String get analyticsSignInRequired =>
      'Connecte-toi pour voir les stats créateur.';

  @override
  String get analyticsViewDataUnavailable =>
      'Les vues ne sont actuellement pas disponibles depuis le relay pour ces posts. Les métriques de j\'aime/commentaires/reposts sont toujours précises.';

  @override
  String get analyticsViewDataTitle => 'Données de vues';

  @override
  String get analyticsOlderVideosMissing =>
      'Seules tes vidéos les plus récentes sont comptées ici. Les plus anciennes n’ont pas pu être chargées.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Mis à jour $time • Les scores utilisent j\'aime, commentaires, reposts et vues/loops depuis Funnelcake quand c\'est disponible.';
  }

  @override
  String get analyticsVideos => 'Vidéos';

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
  String get analyticsViews => 'Vues';

  @override
  String get analyticsUniqueViewers => 'Spectateurs uniques';

  @override
  String get analyticsInteractions => 'Interactions';

  @override
  String get analyticsEngagement => 'Engagement';

  @override
  String get analyticsFollowers => 'Abonnés';

  @override
  String get analyticsAvgPerPost => 'Moy./Post';

  @override
  String get analyticsInteractionMix => 'Mix d\'interactions';

  @override
  String get analyticsLikes => 'J\'aime';

  @override
  String get analyticsComments => 'Commentaires';

  @override
  String get analyticsReposts => 'Reposts';

  @override
  String get analyticsPerformanceHighlights => 'Points forts de performance';

  @override
  String get analyticsMostViewed => 'Plus vue';

  @override
  String get analyticsMostDiscussed => 'Plus commentée';

  @override
  String get analyticsMostReposted => 'Plus repostée';

  @override
  String get analyticsNoVideosYet => 'Pas encore de vidéos';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Données de vues indisponibles';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count vues';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count commentaires';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count reposts';
  }

  @override
  String get analyticsTopContent => 'Top contenu';

  @override
  String get analyticsPublishPrompt =>
      'Publie quelques vidéos pour voir les classements.';

  @override
  String get analyticsYourSounds => 'Tes sons';

  @override
  String get analyticsYourSoundsExplainer =>
      'Vidéos qui utilisent chacun de tes sons, depuis le début. Les plus utilisés en premier.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Pas encore de sons. Mets-en un en ligne ou rends ton audio réutilisable, puis regarde jusqu\'où il va.';

  @override
  String get analyticsEngagementRateExplainer =>
      '% à droite = taux d\'engagement (interactions divisées par vues).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Le taux d\'engagement a besoin des données de vues ; les valeurs s\'affichent en N/D tant que les vues ne sont pas disponibles.';

  @override
  String get analyticsEngagementLabel => 'Engagement';

  @override
  String get analyticsViewsUnavailable => 'vues indisponibles';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interactions';
  }

  @override
  String get analyticsPostAnalytics => 'Stats du post';

  @override
  String get analyticsOpenPost => 'Ouvrir le post';

  @override
  String get analyticsStatsOnTheirWay => 'Les stats arrivent';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Pas encore de vues · en ligne depuis $minutes min',
      many: 'Pas encore de vues · en ligne depuis $minutes min',
      one: 'Pas encore de vues · en ligne depuis $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Impossible de trouver les stats de cette publication';

  @override
  String get analyticsViewPost => 'Voir la publication';

  @override
  String get analyticsStopLiveActivity =>
      'Arrêter l\'activité sur l\'écran verrouillé';

  @override
  String get analyticsRecentDailyInteractions =>
      'Interactions quotidiennes récentes';

  @override
  String get analyticsNoActivityYet =>
      'Pas encore d\'activité sur cette période.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interactions = j\'aime + commentaires + reposts par date de post.';

  @override
  String get analyticsDailyBarExplainer =>
      'La longueur des barres est relative à ton meilleur jour sur cette fenêtre.';

  @override
  String get analyticsAudienceSnapshot => 'Aperçu de l\'audience';

  @override
  String analyticsFollowersCount(String count) {
    return 'Abonnés : $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Abonnements : $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Les répartitions source/géo/temps de l\'audience se rempliront quand Funnelcake ajoutera les endpoints d\'analytics d\'audience.';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'À propos de ton nombre d’abonnés';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'À propos de ton nombre d’abonnés';

  @override
  String get analyticsFollowerCountsBody =>
      'Ton nombre d’abonnés indique les personnes qui te suivent sur Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'En savoir plus';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'En savoir plus sur $url';
  }

  @override
  String get analyticsRetention => 'Rétention';

  @override
  String get analyticsRetentionWithViews =>
      'La courbe de rétention et la répartition du temps de visionnage apparaîtront quand la rétention par seconde/par tranche arrivera de Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Données de rétention indisponibles tant que les analytics vues+temps de visionnage ne sont pas retournées par Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostics';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Vidéos totales : $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Avec vues : $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Vues manquantes : $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hydraté (bulk) : $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hydraté (/views) : $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Sources : $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Sources en échec : $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Utiliser des données fixtures';

  @override
  String get analyticsNa => 'N/D';

  @override
  String get authCreateNewAccount => 'Créer un nouveau compte Divine';

  @override
  String get authCreateNewAccountShort => 'Créer un compte';

  @override
  String get authSignInDifferentAccount => 'Se connecter avec un autre compte';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Cette clé est déjà liée à un compte Divine. Connecte-toi avec ton adresse e-mail pour le récupérer.';

  @override
  String get authUseAnotherAccount => 'Utiliser un autre compte';

  @override
  String authContinueAs(String displayName) {
    return 'Continuer en tant que $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Tes brouillons et clips sont enregistrés pour ce compte';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Se connecter ici masquera ces brouillons et clips';

  @override
  String get authWatchClassicsAsGuest =>
      'Regarder les classiques en tant qu’invité';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Conditions d\'utilisation';

  @override
  String get authPrivacyPolicy => 'Politique de confidentialité';

  @override
  String get authTermsAnd => ', et les ';

  @override
  String get authSafetyStandards => 'Normes de sécurité';

  @override
  String get authAmberNotInstalled => 'L\'app Amber n\'est pas installée';

  @override
  String get authAmberConnectionFailed => 'Échec de la connexion avec Amber';

  @override
  String get authPasswordResetSent =>
      'Si un compte existe avec cet e-mail, un lien de réinitialisation du mot de passe a été envoyé.';

  @override
  String get authSignInTitle => 'Se connecter';

  @override
  String get authEmailLabel => 'E-mail';

  @override
  String get authPasswordLabel => 'Mot de passe';

  @override
  String get authConfirmPasswordLabel => 'Confirmer le mot de passe';

  @override
  String get authEmailRequired => 'L\'e-mail est obligatoire';

  @override
  String get authEmailInvalid => 'Veuillez saisir un e-mail valide';

  @override
  String get authPasswordRequired => 'Le mot de passe est obligatoire';

  @override
  String get authConfirmPasswordRequired =>
      'Veuillez confirmer votre mot de passe';

  @override
  String get authPasswordsDoNotMatch =>
      'Les mots de passe ne correspondent pas';

  @override
  String get authForgotPassword => 'Mot de passe oublié ?';

  @override
  String get authImportNostrKey => 'Importer une clé Nostr';

  @override
  String get authConnectSignerApp => 'Se connecter avec une app de signature';

  @override
  String get authSignInWithAmber => 'Se connecter avec Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Se connecter avec une extension de navigateur';

  @override
  String get authNip07ConnectionFailed =>
      'Impossible de se connecter à votre extension de navigateur.';

  @override
  String get authNip07ExtensionNotFound =>
      'Aucune extension de navigateur trouvée. Installez Alby, nos2x ou une autre extension compatible NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Options de connexion';

  @override
  String get authInfoEmailPasswordTitle => 'E-mail et mot de passe';

  @override
  String get authInfoEmailPasswordDescription =>
      'Connecte-toi avec ton compte Divine. Si tu t\'es inscrit avec un e-mail et un mot de passe, utilise-les ici.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Tu as déjà une identité Nostr ? Importe ta clé privée nsec depuis un autre client.';

  @override
  String get authInfoSignerAppTitle => 'App de signature';

  @override
  String get authInfoSignerAppDescription =>
      'Connecte-toi avec un signataire distant compatible NIP-46 comme nsecBunker pour une sécurité de clé renforcée.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Utilise l\'app de signature Amber sur Android pour gérer tes clés Nostr en toute sécurité.';

  @override
  String get authInfoBrowserExtensionTitle => 'Extension de navigateur';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Connectez-vous avec une extension de navigateur NIP-07 comme Alby ou nos2x. Vos clés restent dans l\'extension — Divine ne les voit jamais.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'E-mail ou mot de passe incorrect. Réessaie.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Vérifie ton e-mail avant de te connecter — consulte ta boîte de réception pour le lien.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Cette adresse e-mail ne semble pas valide.';

  @override
  String get authSignInErrorNetwork =>
      'Impossible de joindre le serveur. Vérifie ta connexion et réessaie.';

  @override
  String get authSignInErrorGeneric => 'Une erreur s\'est produite. Réessaie.';

  @override
  String get authContinueWithApple => 'Continuer avec Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Continuer avec Google ou Apple';

  @override
  String get authContinueWithGoogle => 'Continuer avec Google';

  @override
  String get authContinueWithNostr => 'Continuer avec Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Ce mode de connexion n\'est pas disponible sur cet appareil.';

  @override
  String get authSocialMailboxCodeTitle => 'Vérifie tes e-mails';

  @override
  String get authSocialMailboxCodeBody =>
      'On vient de t\'envoyer un code par e-mail pour confirmer que cette adresse est bien la tienne. Saisis-le pour terminer la connexion. Il est valable 5 minutes.';

  @override
  String get authSocialMailboxCodeLabel => 'Code';

  @override
  String get authSocialMailboxCodeSubmit => 'Continuer';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Ce code ne fonctionne pas ou a expiré. Vérifie-le, ou reviens en arrière pour recommencer.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Un compte Divine existe déjà avec cet e-mail. Connecte-toi avec ton e-mail et ton mot de passe.';

  @override
  String get authSocialSignInEmailMissing =>
      'On a besoin de ton e-mail pour créer ton compte. Partage-le à la connexion, ou utilise un e-mail et un mot de passe.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Cet e-mail n\'est pas encore vérifié. Vérifie-le d\'abord chez Google ou Apple, puis réessaie.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Tu ne sais plus comment tu t\'es connecté la dernière fois ? ';

  @override
  String get authSignInOptionsHintCta => 'Voir toutes les options de connexion';

  @override
  String get authCreateAccountTitle => 'Créer un compte';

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
  String get authContinueWithEmail => 'Continuer par e-mail';

  @override
  String get authSkipConfirmTitle => 'Compte sans sauvegarde';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Si tu perds cet appareil ou effaces les données de l’appli ou du navigateur, tu risques de perdre définitivement l’accès à ton compte.';

  @override
  String get authRecoveryReminder =>
      'Tant que tu as accès à cet appareil, tu peux ajouter une adresse e-mail et un mot de passe dans les paramètres.';

  @override
  String get authAddEmailPassword => 'Ajouter e-mail et mot de passe';

  @override
  String get authUseThisDeviceOnly => 'Utiliser uniquement cet appareil';

  @override
  String get authCompleteRegistration => 'Termine ton inscription';

  @override
  String get authVerifying => 'Vérification...';

  @override
  String get authVerificationLinkSent =>
      'On a envoyé un lien de vérification à :';

  @override
  String get authClickVerificationLink =>
      'Clique sur le lien dans ton e-mail pour\nterminer ton inscription.';

  @override
  String get authPleaseWaitVerifying =>
      'Patiente pendant qu\'on vérifie ton e-mail...';

  @override
  String get authWaitingForVerification => 'En attente de vérification';

  @override
  String get authOpenEmailApp => 'Ouvrir l\'app e-mail';

  @override
  String get authVerificationPinPrompt =>
      'Ou entre le code à 6 chiffres de ton e-mail';

  @override
  String get authVerificationPinFieldLabel => 'Code à 6 chiffres';

  @override
  String get authVerificationPinSubmit => 'Vérifier le code';

  @override
  String get authVerificationResendPrompt => 'Rien reçu ?';

  @override
  String get authVerificationResend => 'Renvoyer';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Renvoyer dans $time';
  }

  @override
  String get authVerificationResendFailed =>
      'On n\'a pas pu renvoyer l\'e-mail. Réessaie.';

  @override
  String get authVerificationResendExpired =>
      'Cette inscription a expiré. Recommence pour recevoir un nouveau code.';

  @override
  String get authVerificationResendUnavailable =>
      'Le renvoi n\'est pas possible pour le moment. Utilise le code à 6 chiffres de l\'e-mail qu\'on t\'a déjà envoyé.';

  @override
  String get authVerificationPollingStopped =>
      'On a arrêté de vérifier à ta place. Saisis le code à 6 chiffres reçu par e-mail pour terminer la connexion.';

  @override
  String get authWelcomeToDivine => 'Bienvenue sur Divine !';

  @override
  String get authEmailVerified => 'Ton e-mail a été vérifié.';

  @override
  String get authSigningYouIn => 'On te connecte';

  @override
  String get authErrorTitle => 'Aïe.';

  @override
  String get authVerificationFailed =>
      'On n\'a pas pu vérifier ton e-mail.\nRéessaie.';

  @override
  String get authStartOver => 'Recommencer';

  @override
  String get authEmailVerifiedLogin =>
      'E-mail vérifié ! Connecte-toi pour continuer.';

  @override
  String get authVerificationLinkExpired =>
      'Ce lien de vérification n\'est plus valide.';

  @override
  String get authVerificationConnectionError =>
      'Impossible de vérifier l\'e-mail. Vérifie ta connexion et réessaie.';

  @override
  String get authTryAgain => 'Réessayer';

  @override
  String get authContactSupport => 'Contacter le support';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Impossible d\'ouvrir $email';
  }

  @override
  String get authGeneratingConnection => 'Génération de la connexion...';

  @override
  String get authConnectedAuthenticating => 'Connecté ! Authentification...';

  @override
  String get authConnectionTimedOut => 'Délai de connexion dépassé';

  @override
  String get authApproveConnection =>
      'Assure-toi d\'avoir approuvé la connexion dans ton app de signature.';

  @override
  String get authConnectionCancelled => 'Connexion annulée';

  @override
  String get authConnectionCancelledMessage => 'La connexion a été annulée.';

  @override
  String get authConnectionFailed => 'Échec de la connexion';

  @override
  String get authUnknownError => 'Une erreur inconnue est survenue.';

  @override
  String get authNostrConnectStartFailed =>
      'Impossible de joindre l\'app de signature. Vérifie ta connexion et réessaie.';

  @override
  String get authNostrConnectInvalidSession =>
      'Ce lien de connexion n\'est plus valide. Génères-en un nouveau.';

  @override
  String get authNostrConnectSetupFailed =>
      'On y est presque — impossible de finaliser ta connexion. Réessaie.';

  @override
  String get authUrlCopied => 'URL copiée dans le presse-papiers';

  @override
  String get authConnectToDivine => 'Se connecter à Divine';

  @override
  String get authPasteBunkerUrl => 'Colle l\'URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker invalide. Elle doit commencer par bunker://';

  @override
  String get authScanSignerApp =>
      'Scanne avec ton\napp de signature pour te connecter.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'En attente de connexion... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Copier l\'URL';

  @override
  String get authShare => 'Partager';

  @override
  String get authAddBunker => 'Ajouter bunker';

  @override
  String get authCompatibleSignerApps => 'Apps de signature compatibles';

  @override
  String get authFailedToConnect => 'Échec de la connexion';

  @override
  String get authResetPasswordTitle => 'Réinitialiser le mot de passe';

  @override
  String get authResetPasswordSubtitle =>
      'Entre ton nouveau mot de passe. Il doit faire au moins 8 caractères.';

  @override
  String get authNewPasswordLabel => 'Nouveau mot de passe';

  @override
  String get authConfirmNewPasswordLabel => 'Confirmer le nouveau mot de passe';

  @override
  String get authPasswordTooShort =>
      'Le mot de passe doit faire au moins 8 caractères';

  @override
  String get authPasswordTooWeak =>
      'Ce mot de passe est trop facile à deviner. Utilise au moins 8 caractères et évite les mots de passe courants.';

  @override
  String get authPasswordResetSuccess =>
      'Mot de passe réinitialisé avec succès. Connecte-toi.';

  @override
  String get authPasswordResetFailed =>
      'Échec de la réinitialisation du mot de passe';

  @override
  String get authUnexpectedError =>
      'Une erreur inattendue est survenue. Réessaie.';

  @override
  String get authUpdatePassword => 'Mettre à jour le mot de passe';

  @override
  String get authSecureAccountTitle => 'Sécuriser le compte';

  @override
  String get authUnableToAccessKeys =>
      'Impossible d\'accéder à tes clés. Réessaie.';

  @override
  String get authRegistrationFailed => 'Échec de l\'inscription';

  @override
  String get authRegistrationComplete =>
      'Inscription terminée. Vérifie ton e-mail.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Échec de l\'envoi de l\'e-mail de réinitialisation.';

  @override
  String get authSending => 'Envoi...';

  @override
  String get authSignInButton => 'Se connecter';

  @override
  String get authVerificationErrorTimeout =>
      'Délai de vérification dépassé. Essaie de t\'inscrire à nouveau.';

  @override
  String get authVerificationErrorMissingCode =>
      'Vérification échouée — code d\'autorisation manquant.';

  @override
  String get authVerificationErrorPollFailed =>
      'Vérification échouée. Réessaie.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Erreur réseau pendant la connexion. Réessaie.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Vérification échouée. Essaie de t\'inscrire à nouveau.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Connexion échouée. Essaie de te connecter manuellement.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Cet e-mail est déjà inscrit. Connecte-toi plutôt.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Ce code ne correspond pas. Vérifie-le et réessaie.';

  @override
  String get authVerificationErrorPinExpired =>
      'Ce code a expiré. Appuie sur Renvoyer pour en recevoir un nouveau.';

  @override
  String get authVerificationErrorPinLocked =>
      'Trop de tentatives. Appuie sur Renvoyer pour obtenir un nouveau code.';

  @override
  String get authVerificationErrorPinFailed =>
      'On n\'a pas pu vérifier ce code. Réessaie.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'La saisie du code n\'est pas disponible pour l\'instant. Appuie sur le lien dans ton e-mail, ou renvoie pour en recevoir un nouveau.';

  @override
  String get shareSheetSave => 'Enregistrer';

  @override
  String get shareSheetRemoveFromSaved => 'Retirer des favoris';

  @override
  String get shareSheetSaveToGallery => 'Enregistrer dans la galerie';

  @override
  String get shareSheetSaveWithWatermark => 'Enregistrer avec filigrane';

  @override
  String get dmVideoUnavailable => 'Impossible d\'ouvrir cette vidéo';

  @override
  String get dmVideoSent => 'Vidéo envoyée';

  @override
  String get dmVideoSendFailed => 'Impossible d\'envoyer la vidéo';

  @override
  String get dmVideoSendConnectionLost =>
      'Ta connexion a été coupée pendant l’envoi. Réessaie.';

  @override
  String get dmDraftSendConnectionLost =>
      'Ta connexion a été coupée pendant l’envoi du brouillon. Réessaie.';

  @override
  String get dmVideoSendServerError =>
      'Notre serveur a eu un souci. Réessaie dans un instant.';

  @override
  String get dmDraftSendServerError =>
      'Notre serveur a eu un souci pendant l’envoi du brouillon. Réessaie dans un instant.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Cette vidéo est trop lourde pour être envoyée. Choisis-en une de moins de $maxMegabytes Mo';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip de ta bibliothèque';

  @override
  String get dmAttachVideoFromGallery => 'Vidéo de ta galerie';

  @override
  String get dmAttachDraftFromLibrary => 'Brouillon de ta bibliothèque';

  @override
  String get dmDraftPickerTitle => 'Ajouter un brouillon';

  @override
  String get dmComposerShowEmoji => 'Afficher les emoji';

  @override
  String get dmComposerShowKeyboard => 'Afficher le clavier';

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
  String get dmAttachRecordVideo => 'Filmer une vidéo';

  @override
  String get dmComposerAttachmentVideo => 'Vidéo';

  @override
  String get dmComposerAttachmentDraft => 'Brouillon';

  @override
  String get dmAttachSticker => 'Ajouter un sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Ce que tu envoies peut être réutilisé';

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
      'On vérifie que ce clip a été filmé avec Divine…';

  @override
  String get dmClipNotVerified =>
      'Impossible de confirmer que ça a été filmé avec la caméra Divine, donc ça n\'a pas été ajouté à tes clips.';

  @override
  String get dmClipCheckUnavailable =>
      'Impossible de vérifier ce clip pour l\'instant. Réessaie dans un moment.';

  @override
  String get dmPendingVideoWaiting => 'En attente…';

  @override
  String get dmPendingVideoPreparing => 'Préparation…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Envoi du fichier $percent';
  }

  @override
  String get dmPendingVideoSending => 'Envoi…';

  @override
  String get dmPendingVideoRemove => 'Retirer';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Envoi de la vidéo, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics =>
      'La vidéo n’a pas pu être envoyée';

  @override
  String get dmClipNotVerifiedWarning =>
      'Impossible de confirmer que ce clip a été filmé avec la caméra Divine, la personne ne pourra donc pas l’ajouter à ses clips.';

  @override
  String get dmClipSendAnyway => 'Envoyer quand même';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Un clip n’a pas pu être vérifié. Ouvre la discussion pour l’envoyer quand même.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clip pas encore envoyé';

  @override
  String get dmAttachReuseNotice =>
      'Ce que tu envoies peut être ajouté à ses clips et publié, avec ton nom en crédit.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$sent sur $total clips envoyés. Le reste n\'est pas parti.',
      many: '$sent sur $total de clips envoyés. Le reste n\'est pas parti.',
      one: '$sent sur $total clip envoyé. Le reste n\'est pas parti.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Enregistrer la vidéo';

  @override
  String get shareSheetAddToClips => 'Ajouter aux clips';

  @override
  String get shareSheetNameClipTitle => 'Nomme ce clip';

  @override
  String get shareSheetNameClipSubtitle =>
      'Choisis un nom que tu reconnaîtras dans ta bibliothèque.';

  @override
  String get shareSheetClipTitleLabel => 'Titre du clip';

  @override
  String get shareSheetSaveClip => 'Enregistrer le clip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '« $title » enregistré dans les clips';
  }

  @override
  String get shareSheetUntitledClip => 'Clip sans titre';

  @override
  String get shareSheetAddToClipsFailed => 'Impossible d\'ajouter aux clips';

  @override
  String get remixBlockedByCreator =>
      'Cette personne n\'autorise pas les remix.';

  @override
  String get remixConsentCheckFailed =>
      'Impossible de vérifier si cette vidéo peut être remixée. Réessaie.';

  @override
  String get remixStartFailed => 'Impossible de lancer le remix. Réessaie.';

  @override
  String get remixNoCameraProofTitle => 'Preuve de la caméra manquante';

  @override
  String get remixNoCameraProofBody =>
      'On n\'a pas trouvé de preuve C2PA que cette vidéo a été filmée avec la caméra Divine. Sans cette preuve, tu ne peux ni remixer la vidéo ni l\'ajouter à tes clips.';

  @override
  String get libraryClipNoCameraProof =>
      'On n\'a pas trouvé de preuve C2PA que ce clip a été filmé avec la caméra Divine. Sans cette preuve, tu ne peux pas l\'utiliser. Il reste dans ta bibliothèque.';

  @override
  String get libraryClipsNoCameraProof =>
      'On n\'a pas trouvé de preuve C2PA que certains de ces clips ont été filmés avec la caméra Divine. On les a retirés de ta sélection. Ils restent dans ta bibliothèque.';

  @override
  String get remixSettingSaveFailed =>
      'Impossible de mettre à jour ton réglage de remix. Réessaie.';

  @override
  String get remixSettingAllowTitle =>
      'Autoriser les autres à remixer mes vidéos';

  @override
  String get remixSettingAllowSubtitle =>
      'Les autres peuvent utiliser tes vidéos comme clips dans leurs propres publications.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Utilise un clip de $name';
  }

  @override
  String get metadataRemixAction => 'Remixer';

  @override
  String get remixWebAppNudge => 'Le remix, ça se passe dans l\'app Divine.';

  @override
  String get remixWebGetTheApp => 'Télécharger l\'app';

  @override
  String get metadataRemixesLabel => 'Remix';

  @override
  String get metadataReportRemix => 'Signaler ce remix';

  @override
  String get shareSheetAddToList => 'Ajouter à une liste';

  @override
  String get shareSheetCopy => 'Copier';

  @override
  String get shareSheetShareVia => 'Partager via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON de l\'événement';

  @override
  String get shareSheetEventId => 'ID de l\'événement';

  @override
  String get shareSheetMoreActions => 'Plus d\'actions';

  @override
  String get shareSheetCrosspost => 'Crossposter';

  @override
  String get crosspostSheetTitle => 'Crossposter cette vidéo';

  @override
  String get crosspostSheetSubtitle =>
      'Envoie-la sur tes plateformes connectées. La publication peut prendre quelques minutes.';

  @override
  String get crosspostStarted =>
      'Publication sur les autres plateformes en arrière-plan.';

  @override
  String get crosspostSubmit => 'Crossposter';

  @override
  String get crosspostStatusQueued => 'En file d\'attente';

  @override
  String get crosspostStatusUploading => 'Envoi en cours';

  @override
  String get crosspostStatusProcessing => 'Traitement en cours';

  @override
  String get crosspostStatusPosted => 'Publié';

  @override
  String get crosspostStatusFailed => 'Échec';

  @override
  String get crosspostStatusSkipped => 'Ignoré';

  @override
  String get crosspostStatusNeedsReauth => 'Reconnexion nécessaire';

  @override
  String get crosspostViewPost => 'Voir la publication';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Reconnecte $platform dans les réglages de crosspost pour continuer à publier.';
  }

  @override
  String get crosspostReconnect => 'Reconnecter';

  @override
  String get crosspostErrorNotOwner =>
      'Seules tes propres vidéos peuvent être crosspostées.';

  @override
  String get crosspostErrorNotEligible =>
      'Cette vidéo n\'est pas éligible au crosspost.';

  @override
  String get crosspostErrorNotConnected =>
      'Cette plateforme n\'est pas connectée.';

  @override
  String get crosspostErrorUnauthorized =>
      'Reconnecte ton compte, puis réessaie.';

  @override
  String get crosspostErrorNetwork =>
      'Impossible de joindre le crossposter. Réessaie dans un instant.';

  @override
  String get crosspostFailedGeneric => 'Échec du crosspost.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform : $reason';
  }

  @override
  String get crosspostStillWorking =>
      'C\'est encore en cours. Tu peux fermer ça — la publication continue en arrière-plan.';

  @override
  String get crosspostDone => 'Terminé';

  @override
  String get watermarkDownloadSavedToCameraRoll =>
      'Enregistré dans la pellicule';

  @override
  String get watermarkDownloadShare => 'Partager';

  @override
  String get watermarkDownloadDone => 'Terminé';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Accès aux Photos requis';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Pour enregistrer les vidéos, autorise l\'accès aux Photos dans les Réglages.';

  @override
  String get watermarkDownloadOpenSettings => 'Ouvrir les Réglages';

  @override
  String get watermarkDownloadNotNow => 'Pas maintenant';

  @override
  String get watermarkDownloadFailed => 'Téléchargement échoué';

  @override
  String get watermarkDownloadDismiss => 'Ignorer';

  @override
  String get watermarkDownloadStageDownloading => 'Téléchargement de la vidéo';

  @override
  String get watermarkDownloadStageWatermarking => 'Ajout du filigrane';

  @override
  String get watermarkDownloadStageSaving => 'Enregistrement dans la pellicule';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Récupération de la vidéo depuis le réseau...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Application du filigrane Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Enregistrement de la vidéo avec filigrane dans ta pellicule...';

  @override
  String get instagramStoryShareOpening => 'Ouverture d\'Instagram';

  @override
  String get instagramStoryShareFailed => 'Partage sur Instagram échoué';

  @override
  String get shareMenuBookmarks => 'Favoris';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count ensembles d\'abonnements disponibles';
  }

  @override
  String get peopleListsAddToList => 'Ajouter à la liste';

  @override
  String get peopleListsEmptyTitle => 'Aucune liste pour l\'instant';

  @override
  String get peopleListsEmptySubtitle =>
      'Crée une liste pour commencer à regrouper des personnes.';

  @override
  String get peopleListsNewListTitle => 'Nouvelle liste';

  @override
  String get peopleListsRouteTitle => 'Liste de personnes';

  @override
  String get peopleListsListNameLabel => 'Nom de la liste';

  @override
  String get peopleListsListNameHint => 'Amis proches';

  @override
  String get peopleListsCreateButton => 'Créer';

  @override
  String get peopleListsAddPeopleTitle => 'Ajouter des personnes';

  @override
  String get peopleListsAddPeopleTooltip => 'Ajouter des personnes';

  @override
  String get peopleListsAddPeopleSemanticLabel =>
      'Ajouter des personnes à la liste';

  @override
  String get peopleListsListNotFoundTitle => 'Liste introuvable';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Liste introuvable. Elle a peut-être été supprimée.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Cette liste a peut-être été supprimée.';

  @override
  String get peopleListsNoPeopleTitle => 'Aucune personne dans cette liste';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'Ajoute des personnes pour commencer';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Pas encore de vidéos';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Les vidéos des membres de la liste apparaîtront ici';

  @override
  String get peopleListsFailedToLoadVideos =>
      'Impossible de charger les vidéos';

  @override
  String get peopleListsVideoNotAvailable => 'Vidéo non disponible';

  @override
  String get peopleListsErrorLoadingVideos =>
      'Erreur lors du chargement des vidéos';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Aucune personne disponible à ajouter.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Ajouter à $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Impossible de charger les personnes. Veuillez réessayer.';

  @override
  String get peopleListsAddPeopleRetry => 'Réessayer';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dans $count listes',
      one: 'Dans $count liste',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Cette personne sera retirée de cette liste.';

  @override
  String get peopleListsRemove => 'Retirer';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name retiré(e) de la liste';
  }

  @override
  String get peopleListsUndo => 'Annuler';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profil de $name. Appui long pour retirer.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Voir le profil de $name';
  }

  @override
  String get shareMenuEditVideo => 'Modifier la vidéo';

  @override
  String get shareMenuDeleteVideo => 'Supprimer la vidéo';

  @override
  String shareMenuVideoCount(int count) {
    return '$count vidéos';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Cela supprimera définitivement cette vidéo de Divine. Elle peut encore apparaître dans des clients Nostr tiers qui utilisent d\'autres relays.';

  @override
  String get shareMenuCancel => 'Annuler';

  @override
  String get shareMenuDelete => 'Supprimer';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'La suppression n\'est pas prête. Réessaie dans un instant.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Tu peux supprimer uniquement tes propres vidéos.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Reconnecte-toi, puis réessaie de supprimer.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Impossible de signer la demande de suppression. Réessaie.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Le relais n\'a pas accepté cette demande de suppression. Réessaie dans un instant.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Impossible de joindre le relais. Vérifie ta connexion et réessaie.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Supprimée. Tous les relais n\'ont pas confirmé, elle peut donc encore apparaître dans d\'autres apps.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Impossible de supprimer cette vidéo. Réessaie.';

  @override
  String get shareMenuUpdate => 'Mettre à jour';

  @override
  String get shareMenuChangeCover => 'Changer la couverture';

  @override
  String get shareMenuVideoUpdated => 'Vidéo mise à jour avec succès';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations de collaborateur n\'\'ont pas été envoyées.',
      one: '$count invitation de collaborateur n\'\'a pas été envoyée.',
    );
    return 'Vidéo mise à jour, mais $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Reconnecte-toi, puis réessaie.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Cette vidéo n\'a pas de source lisible, elle ne peut pas être modifiée.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Impossible de signer la modification. Réessaie.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Le relais n\'a pas accepté la modification. Réessaie dans un instant.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Cette vidéo a changé sur un autre appareil et compte maintenant trop de tags ou de personnes qui collaborent. Rouvre-la et fais du tri.';

  @override
  String get videoUpdateErrorGeneric =>
      'Impossible de mettre à jour cette vidéo. Réessaie.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Supprimer la vidéo ?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Suppression de la vidéo…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Vidéo supprimée.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Vidéo supprimée. Elle peut mettre un peu de temps à disparaître partout.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Vidéo supprimée. Certaines copies peuvent rester disponibles.';

  @override
  String get authSessionExpired => 'Ta session a expiré. Reconnecte-toi.';

  @override
  String get authAccountRestoreFailed =>
      'On n’a pas pu déverrouiller ce compte sur cet appareil. Reconnecte-toi.';

  @override
  String get authSignInFailed => 'Échec de la connexion. Réessaie.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Authentification web non supportée en mode sécurisé. Utilise l\'app mobile pour une gestion sécurisée des clés.';

  @override
  String get webAuthEnterBunkerUri => 'Entre une URI bunker';

  @override
  String get webAuthConnectTitle => 'Se connecter à Divine';

  @override
  String get webAuthChooseMethod =>
      'Choisis ta méthode d\'authentification Nostr préférée';

  @override
  String get webAuthBrowserExtension => 'Extension de navigateur';

  @override
  String get webAuthRecommended => 'RECOMMANDÉ';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner =>
      'Se connecter à un signataire distant';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Coller depuis le presse-papiers';

  @override
  String get webAuthConnectToBunker => 'Se connecter au Bunker';

  @override
  String get webAuthNewToNostr => 'Nouveau sur Nostr ?';

  @override
  String get webAuthNostrHelp =>
      'Installe une extension de navigateur comme Alby ou nos2x pour la plus simple expérience, ou utilise nsec bunker pour la signature distante sécurisée.';

  @override
  String get soundsTitle => 'Sons';

  @override
  String get soundsSearchHint => 'Rechercher des sons...';

  @override
  String get soundsSearchResults => 'Résultats de recherche';

  @override
  String get soundsNoSoundsFound => 'Aucun son trouvé';

  @override
  String get soundsNoSoundsFoundDescription =>
      'Essaie un autre terme de recherche';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sons trouvés',
      many: '$count de sons trouvés',
      one: '$count son trouvé',
      zero: 'Aucun son trouvé',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Enregistré dans Sons';

  @override
  String get soundsAlreadySavedToLibrary => 'Déjà dans Sons';

  @override
  String get soundsSavedEmptyTitle => 'Aucun son enregistré pour le moment';

  @override
  String get soundsSavedEmptyDescription =>
      'Ouvre le son d\'une vidéo et touche Enregistrer pour le garder ici.';

  @override
  String get soundsAddSound => 'Ajouter un son';

  @override
  String get soundsAddSoundHint => 'Importe un fichier ou enregistre-en un';

  @override
  String get soundsAddSharePublicly => 'Partager publiquement';

  @override
  String get soundsAddPromptDescription =>
      'Choisis un fichier audio ou enregistre un son. Garde-le privé dans Mes sons, ou partage-le pour que tout le monde sur Divine puisse l\'utiliser.';

  @override
  String get soundsRecordAction => 'Enregistrer un son';

  @override
  String get soundsRecordAgainAction => 'Réenregistrer';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Enregistrement $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Autorise l’accès au micro pour enregistrer un son.';

  @override
  String get soundsRecordFailed => 'Impossible d’enregistrer. Réessaie.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Donne un titre à ton son pour le partager.';

  @override
  String get soundsShareCoverLabel => 'Couverture';

  @override
  String get soundsShareCoverDescription =>
      'Facultatif. Les gens la voient à côté de ton son quand ils en choisissent un.';

  @override
  String get soundsShareCoverAdd => 'Ajouter une couverture';

  @override
  String get soundsShareCoverReplace => 'Remplacer';

  @override
  String get soundsShareCoverRemove => 'Retirer la couverture';

  @override
  String get soundsShareCoverSheetTitle => 'Couverture du son';

  @override
  String get soundsImportUnsupportedFormat =>
      'Ce type de fichier n\'est pas pris en charge. Essaie MP3, M4A, AAC, WAV ou FLAC.';

  @override
  String get soundsImportUnreadable => 'Impossible de lire ce fichier audio.';

  @override
  String get soundsAddSilent =>
      'On n\'entend rien dans ce son, il ne peut donc pas être ajouté.';

  @override
  String get soundsImportAccountChanged =>
      'Tu as changé de compte, donc ce son n\'a pas été ajouté.';

  @override
  String get soundsRemoveSavedSound => 'Supprimer le son';

  @override
  String get savedSoundSaveAction => 'Enregistrer';

  @override
  String get savedSoundPausePreviewAction => 'Mettre l\'aperçu en pause';

  @override
  String get savedSoundResumePreviewAction => 'Reprendre l\'aperçu';

  @override
  String get savedSoundDetailsSheetTitle => 'Détails du son';

  @override
  String get savedSoundRemoveConfirmTitle => 'Retirer ce son ?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Il disparaîtra de ta bibliothèque, mais tu peux le réenregistrer depuis n\'importe quelle vidéo qui l\'utilise.';

  @override
  String get soundsRemovedFromLibrary => 'Supprimé de Sons';

  @override
  String get soundsSaveFailed => 'Impossible d\'enregistrer ce son. Réessaie.';

  @override
  String get soundsRemoveFailed => 'Impossible de retirer ce son. Réessaie.';

  @override
  String get soundSyncStatusFailed =>
      'Impossible de synchroniser tes sons. On réessaiera.';

  @override
  String get soundSyncStatusLocked =>
      'Impossible de déverrouiller ta bibliothèque synchronisée sur cet appareil.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Plus d\'options';

  @override
  String profileBlockedUser(String name) {
    return '$name bloqué';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name débloqué';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Tu ne suis plus $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Impossible de charger tes vidéos';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Impossible de charger les vidéos';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Vérifie ta connexion et réessaie.';

  @override
  String get profileVideosLoadFailedRetry => 'Réessayer';

  @override
  String get profileFeedLoadMoreError =>
      'Impossible de charger d\'autres vidéos. Tire pour actualiser.';

  @override
  String get notificationsTabAll => 'Tout';

  @override
  String get notificationsTabLikes => 'J\'aime';

  @override
  String get notificationsTabComments => 'Commentaires';

  @override
  String get notificationsTabFollows => 'Abonnements';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad =>
      'Échec du chargement des notifications';

  @override
  String get notificationsRetry => 'Réessayer';

  @override
  String get notificationsRefreshError =>
      'Échec de l\'actualisation — affichage des éléments disponibles';

  @override
  String get notificationsUnreadPrefix => 'Notification non lue';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notifications non lues',
      one: '$count notification non lue',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Voir le profil de $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Voir les profils';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Miniature de la vidéo $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Miniature de la vidéo';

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
  String get notificationsVideoUnavailable => 'Vidéo indisponible';

  @override
  String get feedFailedToLoadVideos => 'Échec du chargement des vidéos';

  @override
  String get feedRetry => 'Réessayer';

  @override
  String get feedNoFollowedUsers =>
      'Personne suivie.\nSuis quelqu\'un pour voir ses vidéos ici.';

  @override
  String get feedModeForYou => 'Pour toi';

  @override
  String get feedModeNew => 'Nouveau';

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
  String get feedModeFollowing => 'Abonnements';

  @override
  String get feedModeClassics => 'Classiques';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Fil d\'actualité : $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Auteur de la vidéo : $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar de l\'auteur';

  @override
  String get userAvatarLabel => 'Avatar du profil';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar de $name';
  }

  @override
  String get feedFilteredTitle => 'Il ne reste aucune vidéo à afficher';

  @override
  String get feedHiddenCamera =>
      'Ton filtre n’affiche les vidéos que si on peut confirmer qu’elles ont été filmées avec une caméra. Ici, on n’a pas pu le confirmer.';

  @override
  String get feedHiddenHost =>
      'Tu ne vois que les vidéos hébergées par Divine. Celles-ci sont hébergées ailleurs.';

  @override
  String get feedHiddenShape =>
      'Tu ne vois que les vidéos carrées. Celles-ci ont un autre format.';

  @override
  String get feedHiddenLabels =>
      'Les filtres de contenu et de sécurité ont masqué des vidéos dans ce fil.';

  @override
  String get feedHiddenBlocked =>
      'Tes réglages de blocage ou de mise en sourdine ont masqué des vidéos dans ce fil.';

  @override
  String get feedHiddenUnavailable =>
      'Ces vidéos ne sont plus disponibles ou ne peuvent pas être lues sur cet appareil. Essaie un autre fil.';

  @override
  String get feedReviewSettings => 'Vérifier les réglages';

  @override
  String get feedForYouEmpty =>
      'Ton fil Pour toi est vide.\nExplore des vidéos et abonne-toi à des créateurs pour le personnaliser.';

  @override
  String get feedFollowingNothingNew =>
      'Rien de nouveau des personnes que tu suis.\nTrouve d\'autres créateurs que tu aimes et abonne-toi à eux.';

  @override
  String get feedFollowingAllSeen =>
      'Tu es à jour.\nTu as vu toutes les vidéos des personnes que tu suis.';

  @override
  String get feedFollowingShowSeen => 'Les revoir';

  @override
  String get feedLatestEmpty =>
      'Aucune nouvelle vidéo pour le moment.\nReviens bientôt.';

  @override
  String get feedClassicEmpty =>
      'Aucun classique pour le moment.\nReviens bientôt.';

  @override
  String get feedExploreVideos => 'Explorer les vidéos';

  @override
  String get feedLoadingMore => 'Chargement d\'autres vidéos…';

  @override
  String get feedRefreshed => 'Fil actualisé';

  @override
  String get uploadUploadingVideo => 'Envoi de la vidéo';

  @override
  String get postPublishConfirmationTitle => 'Publiée sur ton profil';

  @override
  String get postPublishConfirmationView => 'Voir';

  @override
  String get postPublishConfirmationShare => 'Partager';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniature de la vidéo que tu viens de publier';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Envoyer aussi ce loop sur $platforms ?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Publie une fois, apparais aussi sur $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Part automatiquement sur $platforms.';
  }

  @override
  String get userSearchNoResults => 'Aucun utilisateur trouvé';

  @override
  String get userPickerFilterByNameHint => 'Filtrer par nom...';

  @override
  String get userPickerSearchByNameHint => 'Rechercher par nom...';

  @override
  String get userPickerClearSearchSemantics => 'Effacer la recherche';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name déjà ajouté';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Sélectionner $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Retirer $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Ton crew est là dehors';

  @override
  String get userPickerEmptyFollowListBody =>
      'Suis des personnes avec qui tu vibes. Quand elles te suivent aussi, vous pouvez collaborer.';

  @override
  String get userPickerGoBack => 'Retour';

  @override
  String get userPickerTypeNameToSearch => 'Saisis un nom pour rechercher';

  @override
  String get userPickerUnavailable =>
      'La recherche d\'utilisateurs est indisponible. Réessaie plus tard.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'La recherche a échoué. Réessaie.';

  @override
  String get forgotPasswordTitle => 'Réinitialiser le mot de passe';

  @override
  String get forgotPasswordDescription =>
      'Entre ton adresse e-mail et on t\'enverra un lien pour réinitialiser ton mot de passe.';

  @override
  String get forgotPasswordEmailLabel => 'Adresse e-mail';

  @override
  String get forgotPasswordCancel => 'Annuler';

  @override
  String get forgotPasswordSendLink => 'Envoyer le lien par e-mail';

  @override
  String get ageVerificationContentWarning => 'Avertissement de contenu';

  @override
  String get ageVerificationTitle => 'Vérification d\'âge';

  @override
  String get ageVerificationAdultDescription =>
      'Ce contenu a été signalé comme pouvant contenir du matériel pour adultes. Tu dois avoir 18 ans ou plus pour le voir.';

  @override
  String get ageVerificationCreationDescription =>
      'Pour utiliser la caméra et créer du contenu, tu dois avoir au moins 16 ans.';

  @override
  String get ageVerificationAdultQuestion => 'As-tu 18 ans ou plus ?';

  @override
  String get ageVerificationCreationQuestion => 'As-tu 16 ans ou plus ?';

  @override
  String get ageVerificationNo => 'Non';

  @override
  String get ageVerificationYes => 'Oui';

  @override
  String get navHome => 'Accueil';

  @override
  String get navExplore => 'Explorer';

  @override
  String get navInbox => 'Boîte';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'Signaler un bug';

  @override
  String get navMyProfile => 'Mon profil';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navOpenCamera => 'Ouvrir la caméra';

  @override
  String get navExploreClassics => 'Classiques';

  @override
  String get navExploreTrending => 'Tendance';

  @override
  String get navExploreForYou => 'Pour toi';

  @override
  String get navExploreLists => 'Listes';

  @override
  String get routeErrorTitle => 'Erreur';

  @override
  String get routeInvalidHashtag => 'Hashtag invalide';

  @override
  String get routeInvalidConversationId => 'ID de conversation invalide';

  @override
  String get routeInvalidRequestId => 'ID de requête invalide';

  @override
  String get routeInvalidListId => 'ID de liste invalide';

  @override
  String get routeInvalidUserId => 'ID d\'utilisateur invalide';

  @override
  String get routeInvalidVideoId => 'ID de vidéo invalide';

  @override
  String get routeInvalidSoundId => 'ID de son invalide';

  @override
  String get routeInvalidQuestion => 'Lien de question invalide';

  @override
  String get routeInvalidCategory => 'Catégorie invalide';

  @override
  String get routeNoVideosToDisplay => 'Aucune vidéo à afficher';

  @override
  String get routeGoHome => 'Aller à l\'accueil';

  @override
  String get routeInvalidProfileId => 'ID de profil invalide';

  @override
  String get routeUnknownPath => 'Cette page n’est pas dans l’app.';

  @override
  String get routeDefaultListName => 'Liste';

  @override
  String get supportTitle => 'Centre d\'aide';

  @override
  String get supportContactSupport => 'Contacter le support';

  @override
  String get supportAppealEmailSubject =>
      'Contestation d’une décision concernant mon compte';

  @override
  String get supportAppealEmailBody =>
      'Merci de réexaminer la décision concernant mon compte.\n\nMon nom d’utilisateur (facultatif)\n\nCe qui s’est passé';

  @override
  String get supportContactSupportSubtitle =>
      'Démarre une conversation ou consulte les messages passés';

  @override
  String get supportReportBug => 'Signaler un bug';

  @override
  String get supportReportBugSubtitle => 'Problèmes techniques avec l\'app';

  @override
  String get supportRequestFeature => 'Demander une fonctionnalité';

  @override
  String get supportRequestFeatureSubtitle =>
      'Suggérer une amélioration ou une nouvelle fonctionnalité';

  @override
  String get supportSaveLogs => 'Sauvegarder les logs';

  @override
  String get supportSaveLogsSubtitle =>
      'Exporter les logs vers un fichier pour envoi manuel';

  @override
  String get supportClearLogs => 'Effacer les logs';

  @override
  String get supportClearLogsSubtitle =>
      'Efface les logs capturés et repars de zéro';

  @override
  String get supportClearLogsConfirmTitle => 'Effacer les logs capturés ?';

  @override
  String get supportClearLogsConfirmButton => 'Effacer';

  @override
  String get supportLogsCleared => 'Logs effacés';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Questions et réponses courantes';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Aider parents et ados à adopter des habitudes saines en ligne';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Comment nous gérons les comptes selon l\'âge';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'En savoir plus sur la vérification et l\'authenticité';

  @override
  String get supportLoginRequired => 'Connecte-toi pour contacter le support';

  @override
  String get supportExportingLogs => 'Exportation des logs...';

  @override
  String get supportExportLogsFailed => 'Échec de l\'exportation des logs';

  @override
  String get supportNoLogsToExport =>
      'Pas encore de logs — ils repartent de zéro à chaque lancement. Reproduis le problème, puis reviens sans redémarrer l’app.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logs transmis. Vérifie l’app dans laquelle tu les as partagés.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Journaux enregistrés dans $path';
  }

  @override
  String get supportRevealLogsAction => 'Afficher dans le dossier';

  @override
  String get supportCouldNotOpenMessages =>
      'Impossible d\'ouvrir les messages du support';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Impossible d\'ouvrir $pageName';
  }

  @override
  String get reportWhyReporting => 'Pourquoi signales-tu ce contenu ?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine agira sur les signalements de contenu dans les 24 heures en retirant le contenu et en excluant l\'utilisateur qui a fourni le contenu en infraction.';

  @override
  String get reportPrivateNotice =>
      'Ce signalement est envoyé en privé à l\'équipe de modération de Divine. Il n\'est pas publié.';

  @override
  String get reportIncludeMessageTitle => 'Inclure ce message';

  @override
  String get reportIncludeMessageDescription =>
      'L\'équipe de modération de Divine le verra. Il reste privé et n\'est pas publié.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Ce message est trop long pour être inclus. Décoche « $optionTitle » et réessaie.';
  }

  @override
  String get reportDetailsTooLong =>
      'Tes détails sont trop longs pour être envoyés. Raccourcis-les et réessaie.';

  @override
  String get reportBlockUser => 'Bloquer cet utilisateur';

  @override
  String get reportCancel => 'Annuler';

  @override
  String get reportSubmit => 'Signaler';

  @override
  String get reportSelectReason =>
      'Sélectionne une raison pour signaler ce contenu';

  @override
  String get reportOtherRequiresDetails =>
      'Décris le problème quand tu choisis Autre';

  @override
  String get reportDetailsRequired => 'Décris le problème';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Texte uniquement — impossible de joindre des photos ou des GIF ici.';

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
  String get reportReasonSpam => 'Spam ou contenu indésirable';

  @override
  String get reportReasonSpamSubtitle => 'Contenu indésirable ou répétitif';

  @override
  String get reportReasonImpersonation => 'Usurpation d’identité';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Se fait passer pour quelqu’un d’autre';

  @override
  String get reportReasonHarassment => 'Harcèlement, intimidation ou menaces';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Réponses ou mentions nuisibles et indésirables';

  @override
  String get reportReasonViolence => 'Contenu violent ou extrémiste';

  @override
  String get reportReasonViolenceSubtitle =>
      'Contenu violent, extrémiste ou nuisible';

  @override
  String get reportReasonSexualContent => 'Contenu sexuel ou pour adultes';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nudité, pornographie ou contenu explicite';

  @override
  String get reportReasonCopyright => 'Violation de droits d\'auteur';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Utilisation non autorisée de propriété intellectuelle';

  @override
  String get reportReasonFalseInfo => 'Fausses informations';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Affirmations trompeuses ou fausses';

  @override
  String get reportReasonChildSafety => 'Atteinte à la sécurité des enfants';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Préoccupations générales sur la sécurité des mineurs';

  @override
  String get reportReasonCsam => 'Abus sexuels sur mineurs';

  @override
  String get reportReasonCsamSubtitle =>
      'Contenu représentant des abus sexuels sur mineurs';

  @override
  String get reportReasonUnderageUser =>
      'L\'utilisateur semble avoir moins de 16 ans';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Le titulaire du compte semble être mineur';

  @override
  String get reportReasonAiGenerated => 'Contenu généré par IA';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Contenu suspecté d\'être généré par IA';

  @override
  String get reportReasonOther => 'Autre violation des règles';

  @override
  String get reportReasonOtherSubtitle => 'Infractions non listées ci-dessus';

  @override
  String get reportFailed => 'Échec du signalement du contenu. Réessaie.';

  @override
  String get reportReceivedTitle => 'Signalement enregistré';

  @override
  String get reportReceivedThankYou =>
      'Merci de nous aider à garder Divine sûr.';

  @override
  String get reportReceivedReviewNotice =>
      'Nous l’enverrons automatiquement quand tu seras connecté. Notre équipe va examiner ton signalement et prendre les mesures appropriées. Tu pourras recevoir des mises à jour par message direct.';

  @override
  String get reportContactModeration => 'Contacter l\'équipe de modération';

  @override
  String get reportLearnMoreAt => 'En savoir plus sur';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Fermer';

  @override
  String listVideoCount(int count) {
    return '$count vidéos';
  }

  @override
  String listByAuthor(String name) {
    return 'par $name';
  }

  @override
  String get listDone => 'Terminé';

  @override
  String get listErrorLoading => 'Erreur de chargement des listes';

  @override
  String get listCreateNewList => 'Créer une nouvelle liste';

  @override
  String get listTypeSheetTitle => 'Nouvelle liste';

  @override
  String get listTypeVideoList => 'Liste de vidéos';

  @override
  String get listTypePeopleList => 'Liste de personnes';

  @override
  String get listNewPeopleList => 'Nouvelle liste de personnes';

  @override
  String get listNameLabel => 'Nom de la liste';

  @override
  String get listDescriptionLabel => 'Description (facultatif)';

  @override
  String get listPrivateListSubtitle =>
      'Les vidéos restent privées. Le nom, la description, les tags et la couverture restent visibles.';

  @override
  String get listVisibilityPublic => 'Publique';

  @override
  String get listVisibilityPrivate => 'Privée';

  @override
  String get profileListsEmpty =>
      'Pas encore de liste. Crée-en une pour les loops que tu veux garder ensemble.';

  @override
  String get seriesCoverLabel => 'Couverture';

  @override
  String get seriesCoverPickerTitle => 'Choisir une couverture';

  @override
  String get seriesEditInfoAction => 'Modifier les infos de la série';

  @override
  String get seriesNameLabel => 'Nom de la série';

  @override
  String get seriesMakePublicSubtitle => 'Les autres peuvent voir cette série';

  @override
  String get seriesSaveVideoAction => 'Enregistrer en une seule vidéo';

  @override
  String get seriesSaveVideoBody =>
      'Tous tes épisodes à la suite, dans une seule vidéo.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Seuls $available épisodes sur $total sont disponibles pour l’instant. Les autres ne seront pas dans la vidéo.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Téléchargement des épisodes : $done sur $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Assemblage de tes épisodes';

  @override
  String get seriesSaveVideoKeepOpen => 'Garde Divine ouvert jusqu’à la fin.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Impossible de télécharger tous les épisodes. Vérifie ta connexion et réessaie.';

  @override
  String get seriesSaveVideoFailed =>
      'Impossible d’enregistrer ta série en une seule vidéo. Réessaie.';

  @override
  String get seriesEditVideoAction => 'Modifier avant d’enregistrer';

  @override
  String get seriesEditVideoPreparing => 'Préparation de tes épisodes';

  @override
  String get seriesEditVideoFailed =>
      'Impossible d’ouvrir ta série dans l’éditeur. Réessaie.';

  @override
  String get seriesDeleteAction => 'Supprimer la série';

  @override
  String get seriesDeleteConfirmTitle => 'Supprimer la série ?';

  @override
  String get seriesDeleteConfirmBody =>
      'Ça retire la série des relays. Les vidéos de la série ne seront pas supprimées.';

  @override
  String get seriesDeleteFailed => 'Impossible de supprimer la série';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'La couverture que vous avez choisie sera retirée à l’enregistrement. Vous seul pouvez voir la liste des épisodes. Le nom, la description et les tags restent visibles.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'La couverture que vous avez choisie sera retirée à l’enregistrement. La liste des épisodes est chiffrée pour que vous seul puissiez la voir. Le nom, la description et les tags restent visibles, et les copies déjà partagées peuvent subsister.';

  @override
  String get seriesEditTitle => 'Modifier la série';

  @override
  String get listEditTitle => 'Modifier la liste';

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
  String get listShareButton => 'Partager';

  @override
  String get listManageButton => 'Gérer';

  @override
  String get peopleListsManagePeopleButton => 'Gérer les personnes';

  @override
  String get listShareFailed => 'Impossible de partager cette liste. Réessaie.';

  @override
  String get listSave => 'Enregistrer';

  @override
  String get listContinue => 'Continuer';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Impossible de mettre à jour cette liste. Réessaie.';

  @override
  String get listMakePrivateTitle => 'Rendre cette liste privée ?';

  @override
  String get listMakePrivateWarning =>
      'Les vidéos sont chiffrées, donc vous seul pouvez les voir. Le nom, la description, les tags et la couverture restent visibles, et les copies déjà partagées peuvent subsister.';

  @override
  String get listMakePublicTitle => 'Rendre cette liste publique ?';

  @override
  String get listMakePublicWarning =>
      'Toute personne disposant du lien peut voir cette liste et ses vidéos.';

  @override
  String listShareSubject(String name) {
    return '$name sur Divine';
  }

  @override
  String get listCreate => 'Créer';

  @override
  String get listCreateFailed => 'Échec de la création de la liste';

  @override
  String get keyManagementTitle => 'Clés Nostr';

  @override
  String get keyManagementWhatAreKeys => 'C\'est quoi les clés Nostr ?';

  @override
  String get keyManagementExplanation =>
      'Ton identité Nostr est une paire de clés cryptographiques :\n\n• Ta clé publique (npub) est comme ton nom d\'utilisateur - partage-la librement\n• Ta clé privée (nsec) est comme ton mot de passe - garde-la secrète !\n\nTa nsec te permet d\'accéder à ton compte sur n\'importe quelle app Nostr.';

  @override
  String get keyManagementImportTitle => 'Importer une clé existante';

  @override
  String get keyManagementImportSubtitle =>
      'Tu as déjà un compte Nostr ? Colle ta clé privée (nsec) pour y accéder ici.';

  @override
  String get keyManagementImportButton => 'Importer la clé';

  @override
  String get keyManagementImportWarning => 'Ça va remplacer ta clé actuelle !';

  @override
  String get keyManagementBackupTitle => 'Sauvegarder ta clé';

  @override
  String get keyManagementBackupSubtitle =>
      'Enregistre ta clé privée (nsec) pour utiliser ton compte dans d\'autres apps Nostr.';

  @override
  String get keyManagementCopyNsec => 'Copier ma clé privée (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Ne partage jamais ta nsec avec qui que ce soit !';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Ta clé est conservée par le service de connexion de Divine, pas sur cet appareil. Confirme ton mot de passe et on va la chercher.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Ta clé est conservée par le service de connexion de Divine. Saisis le mot de passe de ton compte et on va la chercher.';

  @override
  String get keyManagementKeycastCopyKey => 'Copier la clé';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Ton appareil a bloqué la copie, ta clé n\'est donc pas arrivée dans le presse-papiers.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Ce mot de passe ne correspond pas. Réessaie.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Trop d\'essais. Ferme ça et recommence.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Trop de demandes de clé. Attends quelques minutes et réessaie.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Ta session a expiré. Reconnecte-toi pour copier ta clé.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Vérifie ton adresse e-mail avant de copier ta clé.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine gère les clés de ce compte, elles ne peuvent donc pas être copiées ici.';

  @override
  String get keyManagementKeycastNoKey =>
      'Aucune clé n\'est enregistrée pour ce compte.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Le service de connexion est injoignable. Réessaie.';

  @override
  String get keyManagementRestrictedTitle => 'Tes clés sont gérées par Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Pour la sécurité de ton compte, la sauvegarde de la clé et l\'import d\'une autre clé ne sont pas disponibles ici.';

  @override
  String get keyManagementPasteKey => 'Colle ta clé privée';

  @override
  String get keyManagementInvalidFormat =>
      'Format de clé invalide. Doit commencer par « nsec1 »';

  @override
  String get keyManagementConfirmImportTitle => 'Importer cette clé ?';

  @override
  String get keyManagementConfirmImportBody =>
      'Ça va remplacer ton identité actuelle par celle importée.\n\nTa clé actuelle sera perdue si tu ne l\'as pas sauvegardée avant.';

  @override
  String get keyManagementImportConfirm => 'Importer';

  @override
  String get keyManagementImportSuccess => 'Clé importée avec succès !';

  @override
  String get keyManagementImportFailed =>
      'Échec de l\'importation de la clé. Réessaie.';

  @override
  String get keyManagementExportSuccess =>
      'Clé privée copiée dans le presse-papiers !\n\nRange-la dans un endroit sûr.';

  @override
  String get keyManagementExportFailed =>
      'Échec de l\'exportation de la clé. Réessaie.';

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
  String get keyManagementYourPublicKeyLabel => 'Ta clé publique (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Copier la clé publique';

  @override
  String get keyManagementPublicKeyCopied => 'Clé publique copiée';

  @override
  String get saveOriginalSavedToCameraRoll => 'Enregistré dans la pellicule';

  @override
  String get saveOriginalShare => 'Partager';

  @override
  String get saveOriginalDone => 'Terminé';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Accès aux Photos requis';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Pour enregistrer les vidéos, autorise l\'accès aux Photos dans les Réglages.';

  @override
  String get saveOriginalOpenSettings => 'Ouvrir les Réglages';

  @override
  String get saveOriginalNotNow => 'Pas maintenant';

  @override
  String get saveOriginalDownloadFailed => 'Téléchargement échoué';

  @override
  String get saveOriginalDismiss => 'Ignorer';

  @override
  String get saveOriginalDownloadingVideo => 'Téléchargement de la vidéo';

  @override
  String get saveOriginalSavingToCameraRoll =>
      'Enregistrement dans la pellicule';

  @override
  String get saveOriginalFetchingVideo =>
      'Récupération de la vidéo depuis le réseau...';

  @override
  String get saveOriginalSavingVideo =>
      'Enregistrement de la vidéo originale dans ta pellicule...';

  @override
  String get soundTitle => 'Son';

  @override
  String get soundOriginalSound => 'Son original';

  @override
  String get soundSourceVideo => 'Vidéo source';

  @override
  String get soundNoVideosYet => 'Pas encore de vidéos';

  @override
  String get soundBeFirstToUse => 'Sois le premier à utiliser ce son !';

  @override
  String get soundFailedToLoadVideos => 'Échec du chargement des vidéos';

  @override
  String get soundRetry => 'Réessayer';

  @override
  String get soundVideosUnavailable => 'Vidéos indisponibles';

  @override
  String get soundCouldNotLoadDetails =>
      'Impossible de charger les détails de la vidéo';

  @override
  String get soundPreview => 'Aperçu';

  @override
  String get soundStop => 'Arrêter';

  @override
  String get soundUseSound => 'Utiliser ce son';

  @override
  String get soundNoVideoCount => 'Pas encore de vidéos';

  @override
  String get soundOneVideo => '1 vidéo';

  @override
  String soundVideoCount(int count) {
    return '$count vidéos';
  }

  @override
  String get soundUnableToPreview =>
      'Impossible d\'écouter l\'aperçu - aucun audio disponible';

  @override
  String get soundPreviewFailed =>
      'Échec de la lecture de l\'aperçu. Réessaie.';

  @override
  String get soundViewSource => 'Voir la source';

  @override
  String get soundCreditEdited => 'modifié';

  @override
  String get soundCloseTooltip => 'Fermer';

  @override
  String get legalTitle => 'Mentions légales';

  @override
  String get legalTermsOfService => 'Conditions d\'utilisation';

  @override
  String get legalTermsOfServiceSubtitle =>
      'Termes et conditions d\'utilisation';

  @override
  String get legalPrivacyPolicy => 'Politique de confidentialité';

  @override
  String get legalPrivacyPolicySubtitle => 'Comment on traite tes données';

  @override
  String get legalSafetyStandards => 'Normes de sécurité';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Directives communautaires et sécurité';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Politique de droits d\'auteur et de retrait';

  @override
  String get legalOpenSourceLicenses => 'Licences open source';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Attributions des paquets tiers';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Impossible d\'ouvrir $pageName';
  }

  @override
  String get categoryAction => 'Action';

  @override
  String get categoryAdventure => 'Aventure';

  @override
  String get categoryAnimals => 'Animaux';

  @override
  String get categoryAnimation => 'Animation';

  @override
  String get categoryArchitecture => 'Architecture';

  @override
  String get categoryArt => 'Art';

  @override
  String get categoryAutomotive => 'Automobile';

  @override
  String get categoryAwardShow => 'Cérémonie';

  @override
  String get categoryAwards => 'Récompenses';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Basket';

  @override
  String get categoryBeauty => 'Beauté';

  @override
  String get categoryBeverage => 'Boissons';

  @override
  String get categoryCars => 'Voitures';

  @override
  String get categoryCelebration => 'Fête';

  @override
  String get categoryCelebrities => 'Célébrités';

  @override
  String get categoryCelebrity => 'Célébrité';

  @override
  String get categoryCityscape => 'Paysage urbain';

  @override
  String get categoryComedy => 'Comédie';

  @override
  String get categoryConcert => 'Concert';

  @override
  String get categoryCooking => 'Cuisine';

  @override
  String get categoryCostume => 'Costume';

  @override
  String get categoryCrafts => 'Loisirs créatifs';

  @override
  String get categoryCrime => 'Crime';

  @override
  String get categoryCulture => 'Culture';

  @override
  String get categoryDance => 'Danse';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Drame';

  @override
  String get categoryEducation => 'Éducation';

  @override
  String get categoryEmotional => 'Émouvant';

  @override
  String get categoryEmotions => 'Émotions';

  @override
  String get categoryEntertainment => 'Divertissement';

  @override
  String get categoryEvent => 'Événement';

  @override
  String get categoryFamily => 'Famille';

  @override
  String get categoryFans => 'Fans';

  @override
  String get categoryFantasy => 'Fantastique';

  @override
  String get categoryFashion => 'Mode';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Cuisine';

  @override
  String get categoryFootball => 'Football américain';

  @override
  String get categoryFurniture => 'Mobilier';

  @override
  String get categoryGaming => 'Jeux vidéo';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Soins';

  @override
  String get categoryGuitar => 'Guitare';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Santé';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Vacances';

  @override
  String get categoryHome => 'Maison';

  @override
  String get categoryHomeImprovement => 'Bricolage';

  @override
  String get categoryHorror => 'Horreur';

  @override
  String get categoryHospital => 'Hôpital';

  @override
  String get categoryHumor => 'Humour';

  @override
  String get categoryInteriorDesign => 'Déco d\'intérieur';

  @override
  String get categoryInterview => 'Interview';

  @override
  String get categoryKids => 'Enfants';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryMagic => 'Magie';

  @override
  String get categoryMakeup => 'Maquillage';

  @override
  String get categoryMedical => 'Médical';

  @override
  String get categoryMusic => 'Musique';

  @override
  String get categoryMystery => 'Mystère';

  @override
  String get categoryNature => 'Nature';

  @override
  String get categoryNews => 'Actus';

  @override
  String get categoryOutdoor => 'Plein air';

  @override
  String get categoryParty => 'Fête';

  @override
  String get categoryPeople => 'Gens';

  @override
  String get categoryPerformance => 'Performance';

  @override
  String get categoryPets => 'Animaux';

  @override
  String get categoryPolitics => 'Politique';

  @override
  String get categoryPrank => 'Blague';

  @override
  String get categoryPranks => 'Blagues';

  @override
  String get categoryRealityShow => 'Téléréalité';

  @override
  String get categoryRelationship => 'Relation';

  @override
  String get categoryRelationships => 'Relations';

  @override
  String get categoryRomance => 'Romance';

  @override
  String get categorySchool => 'École';

  @override
  String get categoryScienceFiction => 'Science-fiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categorySkateboarding => 'Skate';

  @override
  String get categorySkincare => 'Soins de la peau';

  @override
  String get categorySoccer => 'Foot';

  @override
  String get categorySocialGathering => 'Rassemblement';

  @override
  String get categorySocialMedia => 'Réseaux sociaux';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talk-show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Technologie';

  @override
  String get categoryTelevision => 'Télévision';

  @override
  String get categoryToys => 'Jouets';

  @override
  String get categoryTransportation => 'Transport';

  @override
  String get categoryTravel => 'Voyage';

  @override
  String get categoryUrban => 'Urbain';

  @override
  String get categoryViolence => 'Violence';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Catch';

  @override
  String get profileSetupUploadStaged =>
      'Importée — touchez Enregistrer pour appliquer';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName bloqué(e)';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName débloqué(e)';
  }

  @override
  String get inboxRemovedConversation => 'Conversation supprimée';

  @override
  String get inboxRestorePausedTitle =>
      'Certaines conversations ne sont pas encore restaurées';

  @override
  String get conversationRestorePausedTitle =>
      'Cette conversation n\'est pas encore restaurée';

  @override
  String get inboxRestoreRetryAction => 'Réessayer';

  @override
  String get inboxRestoringMessages => 'Restauration de vos messages…';

  @override
  String get inboxEmptyTitle => 'Aucun message pour le moment';

  @override
  String get inboxEmptySubtitle => 'Le bouton + ne mord pas.';

  @override
  String get inboxLoadErrorTitle => 'Les messages n\'ont pas chargé';

  @override
  String get inboxLoadErrorSubtitle => 'Vérifie ta connexion et réessaie.';

  @override
  String get inboxFilterAll => 'Tout';

  @override
  String get inboxFilterUnread => 'Non lus';

  @override
  String get dmBlockedThreadTitle => 'Vous avez bloqué ce compte';

  @override
  String get dmBlockedThreadBody =>
      'Les messages restent ici pour que vous puissiez les lire ou les capturer. Débloquez pour répondre.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Tu as bloqué $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tu as bloqué $count personnes ici',
      many: 'Tu as bloqué $count personnes ici',
      one: 'Tu as bloqué $count personne ici',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Les messages restent ici pour que tu puisses les lire ou les capturer. Pour répondre, débloque depuis le profil concerné.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Leurs messages sont masqués ici. Ces personnes voient toujours ce que tu envoies.',
      many: 'Leurs messages sont masqués ici. Ces personnes voient toujours ce que tu envoies.',
      one: 'Les messages de cette personne sont masqués ici. Elle voit toujours ce que tu envoies.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nouveau message sans ces personnes',
      many: 'Nouveau message sans ces personnes',
      one: 'Nouveau message sans cette personne',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Message masqué';

  @override
  String get dmHiddenMessageShowAction => 'Afficher';

  @override
  String get dmUnresolvedThreadTitle =>
      'Impossible de charger cette conversation';

  @override
  String get dmUnresolvedThreadBody =>
      'Reviens et rouvre-la. Tu pourras répondre une fois qu\'elle sera chargée.';

  @override
  String get inboxFilterBlocked => 'Bloqués';

  @override
  String get inboxBlockedEmptyTitle => 'Aucune conversation bloquée';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Les comptes que vous bloquez apparaissent ici.';

  @override
  String get inboxBlockedNoMessages => 'Aucun message';

  @override
  String get inboxUnreadEmptyTitle => 'Tu es à jour';

  @override
  String get inboxUnreadEmptySubtitle => 'Aucun message non lu pour le moment.';

  @override
  String get inboxSearchHint => 'Rechercher des messages';

  @override
  String get inboxSupportRowTitle => 'Modération Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Bugs, modération, questions de compte — on vous écoute.';

  @override
  String get inboxSearchEmptyTitle => 'Aucun résultat';

  @override
  String get inboxSearchEmptySubtitle => 'Essaie un autre nom ou un autre mot.';

  @override
  String inboxActionReport(String displayName) {
    return 'Signaler $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Bloquer $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Débloquer $displayName';
  }

  @override
  String get inboxActionRemove => 'Supprimer la conversation';

  @override
  String get inboxRemoveConfirmTitle => 'Supprimer la conversation ?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Cela retire de votre boîte de réception votre conversation avec $displayName. Si cette personne vous réécrit, une nouvelle conversation commence.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Supprimer';

  @override
  String get inboxCollabInviteCardTitle => 'Invitation à collaborer';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Vidéo sans titre';

  @override
  String get clickableTextViewVideoLink => 'Voir la vidéo';

  @override
  String get messageExternalLinkDialogTitle => 'Ouvrir le lien externe ?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Ce lien mène vers un site externe et peut ne pas être sûr :\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Ouvrir';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-publier';

  @override
  String get inboxCollabInviteNotMineButton => 'Pas à moi';

  @override
  String get inboxCollabInvitePreviewTitle => 'Invitation à co-publier';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Invitation à co-publier de $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Co-publier ajoute cette vidéo à votre timeline comme collaboration.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Acceptée';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignorée';

  @override
  String get inboxCollabInviteAcceptError =>
      'Impossible d\'accepter. Réessayez.';

  @override
  String get inboxCollabInviteSentStatus => 'Invitation envoyée';

  @override
  String get inboxSharedVideoPreview => 'A partagé une vidéo';

  @override
  String get inboxFileMessageFile => 'Fichier';

  @override
  String get inboxFileMessagePhoto => 'Photo';

  @override
  String get inboxFileMessageUnopenable =>
      'Divine ne peut pas encore ouvrir ça.';

  @override
  String get inboxFilePreviewFile => 'A envoyé un fichier';

  @override
  String get inboxFilePreviewPhoto => 'A envoyé une photo';

  @override
  String get inboxFilePreviewVideo => 'A envoyé une vidéo';

  @override
  String get inboxFilePreviewAudio => 'A envoyé un message audio';

  @override
  String get inboxVoiceMessageLabel => 'Message vocal';

  @override
  String get inboxVoiceMessagePlay => 'Lire le message vocal';

  @override
  String get inboxVoiceMessagePause => 'Mettre le message vocal en pause';

  @override
  String get inboxVoiceMessageLoading => 'Chargement du message vocal';

  @override
  String get inboxVoiceMessagePosition => 'Position dans le message vocal';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position sur $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Impossible de charger ce message vocal. Touche lecture pour réessayer.';

  @override
  String get inboxVoiceMessageGone => 'Ce message vocal n’est plus disponible.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Ce message vocal ne peut pas être lu ici.';

  @override
  String get inboxConversationCollabInvitePreview => 'Invitation à collaborer';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Tu as été invité(e) à collaborer sur $title : $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Tu as été invité(e) à collaborer sur une vidéo : $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations de collaborateur n\'ont pas été envoyées.',
      one: '$count invitation de collaborateur n\'a pas été envoyée.',
    );
    return 'Vidéo publiée, mais $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Impossible de savoir avec qui est cette conversation. Rouvre-la depuis ta boîte de réception.';

  @override
  String get dmSendBlockedMessage =>
      'Tu ne peux écrire qu\'aux comptes officiels Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Personne ne lit cette conversation. Écris plutôt à Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage =>
      'La suppression pour tout le monde a échoué.';

  @override
  String get dmDeleteRefusedDetails =>
      'Certaines personnes peuvent encore voir ce message.';

  @override
  String get dmRetiredThreadClosedTitle => 'Cette conversation est fermée.';

  @override
  String get dmFormerModerationAccountName => 'Ancien compte de modération';

  @override
  String get dmNoteToSelfName => 'Moi';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Cet avis de Divine Moderation ne peut pas être supprimé.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Nous avons déplacé Divine Moderation vers un nouveau compte. Personne ne lit plus celui-ci.';

  @override
  String get dmRetiredThreadOpenSupport => 'Écrire à Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Impossible d\'envoyer le message';

  @override
  String get dmResendFailedMessage => 'Toujours impossible d\'envoyer';

  @override
  String get dmSendFailedSubtitle =>
      'Renvoie-le maintenant, ou arrête d\'essayer.';

  @override
  String get dmSendFailedRetry => 'Réessayer';

  @override
  String get dmSendPartialMessage =>
      'Envoyé, mais pas synchronisé avec tes autres appareils';

  @override
  String get dmConversationLoadError => 'Impossible de charger les messages';

  @override
  String get dmConversationTyping => 'En train d\'écrire…';

  @override
  String get dmMessageInputHint => 'Dis quelque chose…';

  @override
  String get dmMessageBubbleSentHint => 'Message envoyé';

  @override
  String get dmMessageBubbleReceivedHint => 'Message reçu';

  @override
  String get dmMessageBubbleLongPressHint => 'Actions du message';

  @override
  String get dmMessageBubbleFailedTapHint => 'Renvoyer ou supprimer ce message';

  @override
  String get dmMessageActionCopyText => 'Copier le texte';

  @override
  String get dmMessageActionCopyVideoUrl => 'Copier l\'URL de la vidéo';

  @override
  String get dmMessageActionDeleteForEveryone => 'Supprimer pour tout le monde';

  @override
  String get dmMessageActionReport => 'Signaler';

  @override
  String get dmMessageActionRetrySend => 'Renvoyer';

  @override
  String get dmMessageActionCancelSend => 'Arrêter d\'essayer';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Ajouter une réaction emoji personnalisée';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Envoyer un message à $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Te répondre à toi-même…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Répondre à ce reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'A répondu à ta question : $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Tu as répondu : $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Répondre en vidéo';

  @override
  String get dmReelReplyViewChat => 'Voir la discussion';

  @override
  String get dmReelReplySentAnnouncement => 'Réponse envoyée';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Réaction $emoji envoyée';
  }

  @override
  String get dmReelReplyFailed => 'Échec de l\'envoi';

  @override
  String get dmReelReplyUnverified => 'Envoi non confirmé';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Ta réaction : $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name a réagi avec $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Envoi de la réaction : $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Ta réaction $emoji n\'a pas pu être envoyée. Appuie deux fois pour réessayer';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Nouvel essai pour la réaction';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Terminez de supprimer votre réaction précédente avant d’en ajouter une autre.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Réactions';

  @override
  String get dmReactionsViewA11yLabel => 'Voir qui a réagi';

  @override
  String get dmReactionRemoveAction => 'Supprimer';

  @override
  String get dmReactionRetryAction => 'Réessayer';

  @override
  String get dmFormatBold => 'Gras';

  @override
  String get dmFormatItalic => 'Italique';

  @override
  String get dmFormatStrikethrough => 'Barré';

  @override
  String get dmFormatCode => 'Code';

  @override
  String get dmStatusFailed => 'Échec de l’envoi';

  @override
  String get dmStatusNotSentToEveryone => 'Non envoyé à tout le monde';

  @override
  String get dmStatusNotSent => 'Non envoyé';

  @override
  String get inboxConversationActionsSheetLabel => 'Actions de la conversation';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Conversation avec $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Non lue, conversation avec $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Afficher les actions de la conversation';

  @override
  String get exploreSearchHint => 'Rechercher...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count vidéos';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Impossible de mettre à jour l\'abonnement. Réessaie.';

  @override
  String get curatedListEmptyTitle => 'Aucune vidéo dans cette liste';

  @override
  String get curatedListEmptySubtitle => 'Ajoute des vidéos pour démarrer';

  @override
  String get curatedListLoadingVideos => 'Chargement des vidéos...';

  @override
  String get curatedListFailedToLoad => 'Échec du chargement de la liste';

  @override
  String get curatedListVideoNotAvailable => 'Vidéo indisponible';

  @override
  String get curatedListActionsTooltip => 'Actions de la liste';

  @override
  String get curatedListDeleteConfirmTitle => 'Supprimer la liste ?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Ça retire la liste des relays. Les vidéos de la liste ne seront pas supprimées.';

  @override
  String get curatedListDeletedSnack => 'Liste supprimée';

  @override
  String get curatedListDeleteFailed => 'Impossible de supprimer la liste';

  @override
  String get peopleListsActionsTooltip => 'Actions de la liste';

  @override
  String get listDeleteAction => 'Supprimer la liste';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Supprimer la liste ?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Ça supprime la liste pour tout le monde. Les personnes qu\'elle contient ne seront pas retirées de tes abonnements.';

  @override
  String get peopleListsDeleteFailed => 'Impossible de supprimer la liste';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonSomethingWentWrong => 'Un problème est survenu';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonReload => 'Recharger';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonNotNow => 'Pas maintenant';

  @override
  String get commonLoading => 'Chargement';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Impossible de mettre à jour la couverture. Réessayez.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement =>
      'Couverture mise à jour';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Publier sans les Content Credentials ?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Nous n’avons pas pu ajouter les Content Credentials à cette vidéo. Régénère-la pour réessayer, ou publie-la telle quelle.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Les informations d’authenticité nécessitent une connexion internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Le service de justificatifs de contenu n\'a pas répondu. Ça ne vient pas de ta connexion.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Régénérer';

  @override
  String get videoMetadataC2paMissingSkip => 'Ignorer';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Pas de Content Credentials dans cette version';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Cette version de Divine ne peut pas intégrer de Content Credentials dans tes vidéos. Tu peux quand même les publier comme d’habitude.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Installe Divine depuis Zapstore ou Google Play pour ajouter les Content Credentials.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Installe Divine depuis l’App Store pour ajouter les Content Credentials.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animation non téléchargée';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Nous n’avons pas pu télécharger l’animation de $names. Réessaie ou continue avec la version fixe.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Utiliser la version fixe';

  @override
  String get videoMetadataLooksMissingTitle => 'Effet non téléchargé';

  @override
  String get videoMetadataLooksMissingBody =>
      'Nous n’avons pas pu télécharger un effet de cette vidéo. Réessaie ou continue sans lui.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Continuer sans l’effet';

  @override
  String get videoMetadataGenerationFailed => 'Échec de la génération';

  @override
  String get videoMetadataTags => 'Tags';

  @override
  String get videoMetadataExpiration => 'Expiration';

  @override
  String get videoMetadataExpirationNotExpire => 'N\'expire pas';

  @override
  String get videoMetadataExpirationOneDay => '1 jour';

  @override
  String get videoMetadataExpirationOneWeek => '1 semaine';

  @override
  String get videoMetadataExpirationOneMonth => '1 mois';

  @override
  String get videoMetadataExpirationOneYear => '1 an';

  @override
  String get videoMetadataExpirationOneDecade => '1 décennie';

  @override
  String get videoMetadataContentWarnings => 'Avertissements de contenu';

  @override
  String get videoEditorStickers => 'Stickers';

  @override
  String get trendingTitle => 'Tendances';

  @override
  String get libraryDeleteConfirm => 'Supprimer';

  @override
  String get libraryWebUnavailableHeadline =>
      'La bibliothèque est dans l’appli mobile';

  @override
  String get libraryWebUnavailableDescription =>
      'Les brouillons et clips sont enregistrés sur ton appareil : ouvre Divine sur ton téléphone pour les gérer.';

  @override
  String get librarySeriesGuideTitle => 'Comment fonctionnent les séries';

  @override
  String get librarySeriesIntro =>
      'Une série regroupe tes vidéos pour qu’on puisse les regarder dans l’ordre.';

  @override
  String get librarySeriesVisibility =>
      'Le nom et la description de ta série sont publics, même avant que tu ajoutes le premier épisode.';

  @override
  String get librarySeriesAddHelp =>
      'Choisis les vidéos que tu as déjà publiées dans l’ordre où tu veux qu’elles soient lues. Si tu déplaces une vidéo vers une autre série, elle quitte la première.';

  @override
  String get librarySeriesPostHelp =>
      'Choisis une série dans « Détails de la publication ». Un brouillon ne devient un épisode que lorsque tu le publies.';

  @override
  String get librarySeriesManageHelp =>
      'Touche une série pour modifier ses détails. Si tu retires un épisode d’une série, la vidéo reste sur ton profil.';

  @override
  String get librarySeriesOrderHelp =>
      'Fais glisser les six points à côté d’un épisode pour le déplacer, puis touche la coche pour enregistrer les modifications. La première vidéo est l’épisode 1.';

  @override
  String get librarySeriesSignIn =>
      'Connecte-toi pour créer et gérer des séries.';

  @override
  String get librarySeriesEdit => 'Modifier la série';

  @override
  String get libraryNoDraftsForSeries => 'Aucun brouillon à ajouter';

  @override
  String get librarySeriesAddDrafts => 'Ajouter des brouillons';

  @override
  String get libraryTabDrafts => 'Brouillons';

  @override
  String get libraryTabClips => 'Clips';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Des autres';

  @override
  String get libraryScheduledSectionTitle => 'Programmés';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Publication $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'En attente du serveur';

  @override
  String get libraryScheduledBadgeFailed => 'Pas publié';

  @override
  String get libraryScheduledBadgeUploading => 'Envoi en cours';

  @override
  String get libraryScheduledRemoteTitle => 'Programmé sur un autre appareil';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Plus d’actions pour $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Changer l’heure';

  @override
  String get libraryScheduledActionPublishNow => 'Publier maintenant';

  @override
  String get libraryScheduledActionRetry => 'Réessayer';

  @override
  String get libraryScheduledActionCancel => 'Annuler la publication';

  @override
  String get libraryScheduledCancelTitle => 'Annuler cette publication  ?';

  @override
  String get libraryScheduledCancelMessage =>
      'Elle retourne dans tes brouillons. Rien n’est publié.';

  @override
  String get libraryScheduledCancelConfirm => 'Oui, annuler';

  @override
  String get libraryScheduledCancelKeep => 'La garder';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Annulée. Elle est de retour dans tes brouillons.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'Déplacée à la nouvelle heure.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Publiée.';

  @override
  String get libraryScheduledRetryQueuedSnackbar =>
      'Nouvelle tentative en cours.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Trop tard, celle-là est déjà partie.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Relais injoignable. Réessaie dans un instant.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Ça n’a pas marché. Réessaie.';

  @override
  String get libraryDeleteSelectedClipsTooltip =>
      'Supprimer les clips sélectionnés';

  @override
  String get libraryCloseSemanticLabel => 'Fermer la bibliothèque';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Arrêter de sélectionner des clips';

  @override
  String get librarySelectClipsSemanticLabel => 'Sélectionner des clips';

  @override
  String get libraryGridSizeLabel => 'Taille de la grille';

  @override
  String get libraryDisplayOptionsLabel => 'Tri et taille de grille';

  @override
  String get libraryMoreActionsSemanticLabel =>
      'Plus d\'actions de la bibliothèque';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colonnes',
      one: '$count colonne',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Sélectionner';

  @override
  String get librarySortNewestCreation => 'Création la plus récente';

  @override
  String get librarySortOldestCreation => 'Création la plus ancienne';

  @override
  String get librarySortLongestClip => 'Clip le plus long';

  @override
  String get librarySortShortestClip => 'Clip le plus court';

  @override
  String get librarySortSquareFirst => 'Carrés d\'abord';

  @override
  String get librarySortVerticalFirst => 'Verticaux d\'abord';

  @override
  String get libraryDeleteClipsWarning => 'Action irréversible.';

  @override
  String get libraryPreparingVideo => 'Préparation de la vidéo...';

  @override
  String libraryCreateVideo(int count) {
    return 'Créer une vidéo ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '$count clip',
    );
    return '$_temp0 enregistré(s) dans $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount enregistrés, $failureCount échecs';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Impossible d\'enregistrer dans $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Permission refusée pour $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Ajouter des clips depuis ta galerie';

  @override
  String get libraryGalleryImportExplainerTitle => 'Récupère tes clips';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Tu peux seulement récupérer les clips filmés avec la caméra Divine. On vérifie chacun avec C2PA d\'abord, pour que rien d\'autre n\'arrive dans tes clips.';

  @override
  String get libraryGalleryImportExplainerButton => 'Choisir des clips';

  @override
  String get libraryGalleryImportTitle => 'Ajouter depuis la galerie';

  @override
  String get libraryGalleryImportItemWaiting => 'En attente…';

  @override
  String get libraryGalleryImportItemChecking => 'Vérification…';

  @override
  String get libraryGalleryImportItemAdded => 'Ajouté à tes clips';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'Déjà dans tes clips';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Impossible de confirmer qu\'il a été filmé avec Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Vérification impossible pour l\'instant. Réessaie plus tard.';

  @override
  String get libraryGalleryImportDone => 'Terminé';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Enregistrer les clips sélectionnés dans ta galerie';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clips ont été enregistrés sans leur preuve, donc ils ne peuvent pas revenir dans tes clips.',
      many:
          '$count clips ont été enregistrés sans leur preuve, donc ils ne peuvent pas revenir dans tes clips.',
      one:
          '$count clip a été enregistré sans sa preuve, donc il ne peut pas revenir dans tes clips.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Détails';

  @override
  String get libraryGallerySaveWarningTitle => 'Enregistrés sans preuve';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Seuls les clips qui prouvent avoir été filmés avec Divine peuvent revenir depuis ta galerie. Les copies de ces clips ont été enregistrées sans cette preuve.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Impossible d\'ajouter sa preuve pour l\'instant, peut-être parce que tu étais hors ligne. Réessaie pour enregistrer une copie avec sa preuve.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Les clips en stop motion sont faits de photos, qui ne peuvent pas porter de preuve.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Cette version de Divine ne peut pas ajouter de preuve aux clips.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Ce clip n\'a pas de preuve, et Divine ne peut pas l\'ajouter après coup.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Enregistré avec sa preuve';

  @override
  String get libraryGallerySaveSigning => 'Ajout de la preuve à tes clips…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Enregistrement du clip $current sur $total…',
      many: 'Enregistrement du clip $current sur $total…',
      one: 'Enregistrement de ton clip…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips supprimés',
      one: '$count clip supprimé',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Annuler';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Suppression automatique dans $daysLeft jours',
      one: 'Suppression automatique demain',
      zero: 'Suppression automatique aujourd’hui',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts =>
      'Impossible de charger les brouillons';

  @override
  String get libraryCouldNotLoadClips => 'Impossible de charger les clips';

  @override
  String get libraryOpenErrorDescription =>
      'Un problème est survenu en ouvrant ta bibliothèque. Réessaie.';

  @override
  String get libraryNoDraftsYetTitle => 'Pas encore de brouillons';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Les vidéos enregistrées en brouillon apparaîtront ici';

  @override
  String get libraryNoSavedClipsTitle => 'Aucun clip sauvegardé pour le moment';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Les clips des autres que tu sauvegardes apparaîtront ici.';

  @override
  String get libraryNoClipsYetTitle => 'Pas encore de clips';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Tes clips enregistrés apparaîtront ici';

  @override
  String get libraryDraftDeletedSnackbar => 'Brouillon supprimé';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'Échec de la suppression du brouillon';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Brouillon dupliqué';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Échec de la duplication du brouillon';

  @override
  String get libraryDraftInProgressBadge => 'En cours';

  @override
  String get libraryDraftActionPost => 'Publier';

  @override
  String get libraryDraftActionEdit => 'Modifier';

  @override
  String get libraryDraftActionDuplicate => 'Dupliquer';

  @override
  String get libraryDraftActionConvertToClip => 'Convertir en clip';

  @override
  String get libraryDraftConvertingToClip => 'Conversion en clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Brouillon converti en clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Échec de la conversion du brouillon';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Le texte et les stickers de ce brouillon n’ont pas pu être préparés. Ouvre-le dans l’éditeur, puis réessaie.';

  @override
  String get libraryDraftActionShare => 'Partager le brouillon';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Envoyer un brouillon modifiable à $name ?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Tu partages les clips d’origine et l’historique des modifications. La personne pourra voir les passages coupés, modifier sa copie, la publier ou te la renvoyer.';

  @override
  String get libraryDraftShareFailed => 'Impossible d’envoyer le brouillon.';

  @override
  String get libraryDraftShareTooLarge =>
      'Le brouillon est trop volumineux pour être envoyé.';

  @override
  String get dmSharedDraft => 'Brouillon partagé';

  @override
  String get dmOpenDraft => 'Importer et modifier';

  @override
  String get dmDraftImportFailed => 'Impossible d’importer le brouillon.';

  @override
  String get libraryDraftSent => 'Brouillon envoyé';

  @override
  String get libraryDraftActionDelete => 'Supprimer le brouillon';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (copie $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Supprimer le brouillon';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Supprimer « $title » ?';
  }

  @override
  String get libraryDeleteClipTitle => 'Supprimer le clip';

  @override
  String get libraryDeleteClipMessage => 'Supprimer ce clip ?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Il passe d\'abord par la corbeille, tu peux donc encore le restaurer.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Enregistrer une vidéo';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Clip vidéo, $duration secondes';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Archivé. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Pas encore dans ta galerie. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Dans ta galerie sans Content Credentials. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Clip en stop-motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Sélectionné, numéro $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Non sélectionné';

  @override
  String get videoClipSemanticHintDisabled => 'Désactivé';

  @override
  String get videoClipSemanticHintSelect => 'Appuyer pour sélectionner';

  @override
  String get videoClipSemanticHintDeselect => 'Appuyer pour désélectionner';

  @override
  String get videoClipSemanticHintPreview => 'Appuyer pour afficher l\'aperçu';

  @override
  String get routerInvalidCreator => 'Créateur non valide';

  @override
  String get routerInvalidHashtagRoute => 'Route de hashtag non valide';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Impossible de charger les vidéos';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Aucune vidéo dans cette catégorie';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Options de tri de la catégorie';

  @override
  String get categoryGallerySortHot => 'Tendance';

  @override
  String get categoryGallerySortNew => 'Nouveautés';

  @override
  String get categoryGallerySortClassic => 'Classiques';

  @override
  String get categoryGallerySortForYou => 'Pour toi';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Impossible de charger les catégories';

  @override
  String get categoriesNoCategoriesAvailable => 'Aucune catégorie disponible';

  @override
  String get notificationsEmptyTitle => 'Aucune activité pour l\'instant';

  @override
  String get notificationsEmptySubtitle =>
      'Quand les gens interagissent avec ton contenu, tu le verras ici';

  @override
  String get appsPermissionsTitle => 'Permissions d\'intégration';

  @override
  String get appsPermissionsRevoke => 'Révoquer';

  @override
  String get appsPermissionsEmptyTitle =>
      'Aucune permission d\'intégration enregistrée';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Les intégrations approuvées apparaîtront ici après que tu auras mémorisé une approbation d\'accès.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName demande ton approbation';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Cette app demande l\'accès via le sandbox vérifié de Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Origine';

  @override
  String get nostrAppPermissionMethod => 'Méthode';

  @override
  String get nostrAppPermissionCapability => 'Capacité';

  @override
  String get nostrAppPermissionEventKind => 'Type d\'événement';

  @override
  String get nostrAppPermissionAllow => 'Autoriser';

  @override
  String get appsDetailDefaultTitle => 'App intégrée';

  @override
  String get appsDetailNotFoundTitle => 'Intégration introuvable';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Cette intégration approuvée n\'est plus disponible dans Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Comment ça marche';

  @override
  String get appsDetailHowItWorksBody =>
      'C\'est une app tierce approuvée qui fonctionne à l\'intérieur de Divine. Divine n\'accorde que des capacités vérifiées pour cette intégration, et bloque la navigation en dehors de ses origines approuvées.';

  @override
  String get appsDetailAboutTitle => 'À propos';

  @override
  String get appsDetailPrimaryOriginTitle => 'Origine principale';

  @override
  String get appsDetailApprovedOriginsTitle => 'Origines approuvées';

  @override
  String get appsDetailCapabilitiesTitle => 'Capacités disponibles';

  @override
  String get appsDetailAskBeforeTitle => 'Demander avant';

  @override
  String get appsDetailOpenButton => 'Ouvrir l\'intégration';

  @override
  String get appsDetailNoneDeclared => 'Aucune déclarée pour le moment';

  @override
  String get appsDirectoryTitle => 'Apps intégrées';

  @override
  String get appsDirectoryIntroTitle => 'Apps tierces approuvées';

  @override
  String get appsDirectoryIntroBody =>
      'Des apps tierces approuvées qui fonctionnent à l\'intérieur de Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'Impossible de charger les apps intégrées';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Tire pour réessayer de charger les intégrations approuvées.';

  @override
  String get appsDirectoryEmptyTitle =>
      'Aucune intégration approuvée pour le moment';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Les apps tierces approuvées apparaîtront ici à mesure que Divine les ajoute.';

  @override
  String get appsDirectoryRefresh => 'Actualiser';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Les apps intégrées fonctionnent dans Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Les intégrations approuvées ne sont disponibles que sur mobile pour l\'instant.';

  @override
  String get appsSandboxUnavailableTitle => 'Intégration indisponible';

  @override
  String get appsSandboxUnavailableBody =>
      'Ouvre les intégrations approuvées depuis l\'onglet Apps intégrées pour que Divine puisse appliquer la bonne politique d\'accès.';

  @override
  String get appsSandboxLoadingTitle => 'Chargement de l\'intégration';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Vérification de l\'intégration approuvée avant le lancement.';

  @override
  String get appsSandboxBlockedTitle => 'Bloqué par sécurité';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Cette intégration a essayé de quitter son origine approuvée.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Lien vers le post copié dans le presse-papiers';

  @override
  String get shareCopiedEventJson =>
      'JSON de l\'événement Nostr copié dans le presse-papiers';

  @override
  String get shareCopiedEventId =>
      'ID de l\'événement Nostr copié dans le presse-papiers';

  @override
  String get authHeroTaglineAuthentic => 'Des moments authentiques.';

  @override
  String get authHeroTaglineHuman => 'La créativité humaine.';

  @override
  String get keyImportFailedToImport =>
      'Échec de l\'import de la clé ou de la connexion au bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL bunker invalide';

  @override
  String get keyImportInvalidFormat =>
      'Format invalide. Utilise nsec..., hex, ncryptsec1... ou bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Format nsec invalide. Doit comporter 63 caractères';

  @override
  String get keyImportKeyFieldLabel => 'Clé privée ou URL bunker';

  @override
  String get keyImportKeyRequired => 'Saisis ta clé privée ou ton URL bunker';

  @override
  String get keyImportPasswordRequired =>
      'Saisis le mot de passe de cette clé chiffrée';

  @override
  String get keyImportSecurityWarningBody =>
      'Ne partage jamais ta clé privée avec qui que ce soit. Cette clé donne un accès total à ton identité Nostr.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Garde ta clé privée en sécurité !';

  @override
  String get keyImportSubtitle =>
      'Importe ton identité Nostr existante avec ta clé privée ou une URL bunker.';

  @override
  String get keyImportTitle => 'Importe ton\nidentité Nostr';

  @override
  String get commentAuthorYouIndicator => 'Toi';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Voir le profil de $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Supprimer le commentaire';

  @override
  String get commentOptionsEditSemanticLabel => 'Modifier le commentaire';

  @override
  String get commentOptionsFlagContentLabel => 'Signaler le contenu';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Signaler ce contenu';

  @override
  String get commentOptionsTitle => 'Options';

  @override
  String get commentsEmptyClassicVineMessage =>
      'On travaille encore à l\'import des anciens commentaires depuis l\'archive. Ils ne sont pas encore prêts.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Modification';

  @override
  String get commentsInputSemanticHint => 'Ajouter un commentaire';

  @override
  String get commentsInputSemanticHintEdit => 'Modifier le commentaire';

  @override
  String get commentsInputSemanticHintReply => 'Ajouter une réponse';

  @override
  String get commentsInputSemanticLabel => 'Champ de commentaire';

  @override
  String get commentsInputSemanticLabelEdit => 'Champ de modification';

  @override
  String get commentsInputSemanticLabelReply => 'Champ de réponse';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Voir le profil de $displayName';
  }

  @override
  String get classicsEmptyDescription =>
      'L\'archive des Classiques est en cours de chargement';

  @override
  String get classicsEmptyTitle => 'Aucun Classique trouvé';

  @override
  String get classicsErrorTitle => 'Échec du chargement des Classiques';

  @override
  String get classicsUnavailableDescription =>
      'Les Classiques ne sont disponibles que lorsque tu es connecté aux relays Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Passe à un relay compatible Funnelcake dans les Réglages pour accéder à l\'archive des Classiques.';

  @override
  String get classicsUnavailableTitle => 'Classiques indisponibles';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Sois le premier à publier une vidéo avec ce hashtag !';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Aucune vidéo trouvée pour #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Ça peut prendre quelques instants';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Chargement des vidéos sur #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Ajoute des hashtags... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Reviens plus tard pour du nouveau contenu';

  @override
  String get newDivinersTabEmptyTitle => 'Aucune vidéo dans Nouveaux Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Aucune vidéo dans Récents';

  @override
  String get popularVideosContextTitle => 'Vidéos populaires';

  @override
  String get popularVideosEmptySubtitle =>
      'Reviens plus tard pour du nouveau contenu';

  @override
  String get popularVideosEmptyTitle => 'Aucune vidéo dans Vidéos populaires';

  @override
  String get popularVideosErrorTitle =>
      'Échec du chargement des vidéos tendance';

  @override
  String get popularVideosFeedSourceLabel => 'Source du fil populaire';

  @override
  String get trendingHashtagsLoading => 'Chargement des hashtags...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Voir les vidéos taguées $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Auteur de la vidéo : $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Description de la vidéo : $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'La vision de Divine, c\'est de te donner un vrai choix algorithmique. Au lieu d\'être enfermé dans un seul algorithme opaque, tu pourras choisir parmi plusieurs approches de recommandation :';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Fil chronologique des créateurs que tu suis';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Ça te met aux commandes de ton attention plutôt que de la laisser à la plateforme. Tu devrais savoir comment ton fil est composé et avoir le pouvoir de le changer quand tu veux.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Des fils personnalisés créés par la communauté pour des thèmes comme la musique, l\'humour ou l\'art';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Fil « Pour toi » personnalisé';

  @override
  String get forYouAlgorithmChoiceTitle => 'Ton algorithme, ton choix';

  @override
  String get forYouAlgorithmChoiceTrending => 'Contenu tendance et populaire';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Signal fort — tu étais assez impliqué pour répondre';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine prête attention à la façon dont tu interagis avec le contenu pour comprendre ce que tu aimes. Chaque fois que tu regardes une vidéo, y réagis, laisses un commentaire ou la repostes, le système en prend note.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Comment ça marche';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Différentes actions signalent différents niveaux d\'intérêt :';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Si tu n\'as pas encore construit d\'historique de visionnage, on te montre un mélange de ce qui est actuellement populaire et tendance, avec les uploads récents. Ça te donne un super point de départ pour explorer.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'À mesure que tu regardes, aimes et interagis avec le contenu, les recommandations deviennent peu à peu plus personnalisées. Avec le temps, ton fil Pour toi fait remonter des vidéos de créateurs que tu n\'aurais peut-être jamais découverts par toi-même.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Nouveau sur Divine ?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'On construit un système ouvert où les développeurs peuvent implémenter leurs propres algorithmes, et où tu peux choisir lesquels utiliser — ou tout refuser.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open source et transparent';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Signal moyen — une façon rapide de montrer ton appréciation';

  @override
  String get forYouAlgorithmReactionsTitle => 'Réactions';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Signal le plus fort — partager avec tes abonnés est une recommandation puissante';

  @override
  String get forYouAlgorithmSubtitle =>
      'Propulsé par Gorse, un moteur de recommandation open source';

  @override
  String get forYouAlgorithmTitle => 'L\'algorithme de Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Signal léger — indique un intérêt de base';

  @override
  String get forYouEmptyDescription =>
      'Regarde et aime quelques vidéos pour obtenir des recommandations personnalisées.';

  @override
  String get forYouEmptyTitle => 'Pas encore de recommandations';

  @override
  String get forYouErrorTitle => 'Échec du chargement des recommandations';

  @override
  String get forYouUnavailableDescription =>
      'Les recommandations personnalisées nécessitent une connexion à Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Pour toi indisponible';

  @override
  String get inboxConversationOptionsLabel => 'Options';

  @override
  String get inboxConversationViewProfileButton => 'Voir le profil';

  @override
  String get inboxMessageRequestsEmpty => 'Aucune demande de message';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Demandes de message, $count non lues',
      many: 'Demandes de message, $count non lues',
      one: 'Demandes de message, $count non lue',
      zero: 'Demandes de message',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Demandes de message';

  @override
  String get inboxMessagesTab => 'Messages';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Demande de message de $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'A envoyé une demande de message';

  @override
  String get inboxRequestsMarkAllRead =>
      'Marquer toutes les demandes comme lues';

  @override
  String get inboxRequestsRemoveAll => 'Supprimer toutes les demandes';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Refuser et supprimer';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Demande de $displayName refusée';
  }

  @override
  String get messageRequestLoadFailed => 'Impossible de charger cette demande.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count abonnés';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count vidéos';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '$count message',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Voir les messages';

  @override
  String get messageRequestViewProfileButton => 'Voir le profil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName veut t\'envoyer un message, il a envoyé $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Ce groupe veut t\'envoyer un message, ils ont envoyé $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Dans ce groupe';

  @override
  String get deleteAccountAccountChanged =>
      'Tu as changé de compte, donc rien n\'a été supprimé. Rouvre la suppression pour le compte que tu veux retirer.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Pour confirmer, tape :';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Pour confirmer, tape ton nom d\'utilisateur :';

  @override
  String get deleteAccountConfirmationHint => 'Tape DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Tape ton nom d\'utilisateur';

  @override
  String get deleteAccountDeleteAllContentButton => 'Supprimer tout le contenu';

  @override
  String get accountDeletionRecoveryTitle => 'Suppression de ton compte';

  @override
  String get accountDeletionRecoveryBody =>
      'On n\'a pas pu terminer la suppression de ton compte. Ton nom d\'utilisateur t\'est réservé et peut encore être récupéré.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername =>
      'Récupérer mon nom d\'utilisateur';

  @override
  String get accountDeletionProcessingBody =>
      'La suppression de ton compte peut prendre jusqu\'à un jour. Tu peux fermer l\'app ou utiliser un autre compte pendant que nous terminons.';

  @override
  String get accountDeletionOverdueBody =>
      'La suppression de ton compte prend plus de temps que prévu. Contacte le support et nous la terminerons.';

  @override
  String get accountDeletionOtherAccountPending =>
      'La suppression d’un autre compte est toujours en cours sur cet appareil. Attends qu’elle soit terminée avant de supprimer ce compte.';

  @override
  String get accountDeletionCancellingBody =>
      'On annule ta suppression. Vérifie à nouveau avant de quitter cet écran.';

  @override
  String get accountDeletionRecoveryFailed =>
      'On n\'a pas encore pu récupérer ton nom d\'utilisateur. Vérifie ta connexion et réessaie.';

  @override
  String get accountDeletionUsernameRestored =>
      'Ton nom d\'utilisateur est récupéré. Ton compte n\'a pas été supprimé.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'On n\'a pas pu vérifier l\'état de ta suppression. Vérifie ta connexion et réessaie.';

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
      'La suppression de compte n’est pas disponible pour le moment. Rien n’a été supprimé.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'On n\'a pas pu terminer la suppression de ton compte. Réessaie.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Confirmation finale';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Demandes de suppression envoyées, mais tes clés n\'ont peut-être pas été entièrement retirées de cet appareil. Va dans Réglages → Clés Nostr → Retirer les clés pour réessayer.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Demandes de suppression envoyées et tu es déconnecté, mais certaines données locales n\'ont pas pu être retirées de cet appareil.';

  @override
  String get deleteAccountPreparingDeletion =>
      'Préparation de la suppression...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total événements';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Ça retire la connexion locale de ce compte de cet appareil. Ça ne supprimera pas ton compte Divine ni ton identité Nostr.\n\nTes brouillons et clips restent enregistrés sur cet appareil pour ce compte. Si c\'est ton dernier compte local, tu reviendras à l\'écran de connexion.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Retirer de l\'appareil';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Retirer ce compte de cet appareil ?';

  @override
  String get deleteAccountReauthRequired =>
      'Reconnecte-toi pour supprimer ton compte. Rien n\'a encore été supprimé.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Les demandes de suppression de tes publications ont été envoyées, mais on n\'a pas pu terminer la suppression de ton compte. Réessaie dans un moment.';

  @override
  String get deleteAccountSuccess =>
      'Ton compte Divine a été supprimé. Des demandes de suppression ont été envoyées pour tes publications Nostr, mais certains relais, clients ou caches peuvent en conserver des copies.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Suppression du compte demandée. La suppression de certaines publications existantes n\'a pas pu être confirmée individuellement.';

  @override
  String get deleteAccountWarningBody =>
      'Ça envoie des demandes de suppression pour ton compte et ton contenu, supprime ton compte Divine quand c\'est possible et te déconnecte sur cet appareil. Certains relays, clients et index de recherche peuvent garder des copies. Les autres appareils connectés restent actifs jusqu\'à ce que tu y retires les clés. Les brouillons et clips enregistrés sur cet appareil pour ce compte seront supprimés.';

  @override
  String get findPeopleNoContacts =>
      'Aucun contact trouvé.\nCommence à suivre des gens pour les voir ici.';

  @override
  String get geoBlockedCityLabel => 'Ville';

  @override
  String get geoBlockedCountryLabel => 'Pays';

  @override
  String get geoBlockedDefaultReason =>
      'Ce service n\'est pas disponible dans ta région en raison de la réglementation locale.';

  @override
  String get geoBlockedLegalNotice =>
      'On respecte tes lois et réglementations locales. Cette restriction est basée sur la localisation de ton adresse IP.';

  @override
  String get geoBlockedRegionLabel => 'Région';

  @override
  String get geoBlockedTitle => 'Service indisponible';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Nouvel essai d\'envoi…';

  @override
  String get uploadFailureSheetSaveToDraftsButton =>
      'Enregistrer dans les brouillons';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'Enregistré dans les brouillons';

  @override
  String get uploadFailureSheetTitle => 'Échec de l\'envoi';

  @override
  String get uploadFailureSheetTryAgainButton => 'Réessayer';

  @override
  String get videoEditorAudioImportAudio => 'Importer un audio';

  @override
  String get videoEditorAudioImportFailed => 'Échec de l\'import audio.';

  @override
  String get publishErrorNotSignedIn => 'Connecte-toi pour publier des vidéos.';

  @override
  String get publishErrorNoRetry => 'Aucun envoi à relancer.';

  @override
  String get publishErrorNoInternet =>
      'Pas de connexion internet. Vérifie ton Wi-Fi ou tes données mobiles et réessaie.';

  @override
  String get publishErrorServerUnreachable =>
      'Impossible de joindre le serveur. Réessaie dans un instant.';

  @override
  String get publishErrorTimeout =>
      'L\'envoi a expiré. Essaie avec une meilleure connexion ou une vidéo plus légère.';

  @override
  String get publishErrorTls =>
      'La connexion sécurisée a échoué. Vérifie ton réseau — le Wi-Fi public peut bloquer les envois.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Le serveur multimédia ($serverName) n\'est pas disponible. Tu peux en choisir un autre dans tes réglages.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Le fichier vidéo est trop volumineux pour le serveur. Essaie de le raccourcir ou de baisser la qualité.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Le serveur multimédia ($serverName) a rencontré une erreur interne. Tu peux en choisir un autre dans tes réglages.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Le serveur multimédia ($serverName) est temporairement hors service. Réessaie bientôt ou choisis-en un autre dans tes réglages.';
  }

  @override
  String get publishErrorForbidden =>
      'Tu n\'as pas l\'autorisation d\'envoyer sur ce serveur.';

  @override
  String get publishErrorFileNotFound =>
      'Impossible de trouver le fichier vidéo. Il a peut-être été supprimé. Refilme et réessaie.';

  @override
  String get publishErrorLowStorage =>
      'Pas assez de stockage sur ton appareil. Libère de l\'espace et réessaie.';

  @override
  String get publishErrorThumbnailFailed =>
      'La vidéo a été envoyée, mais la miniature n\'a pas pu être préparée. Réessaie.';

  @override
  String get publishErrorNostrPublishFailed =>
      'La vidéo a été envoyée, mais la publication n\'a pas pu être diffusée. Vérifie tes réglages de relais et réessaie.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'La vidéo a été envoyée, mais cet audio n\'est pas autorisé à la réutilisation. Choisis un autre son pour publier.';

  @override
  String get publishErrorInterrupted =>
      'Cet envoi a été interrompu. Tu veux réessayer ?';

  @override
  String get publishErrorAccountChanged =>
      'Cette vidéo appartient à un autre compte. Reviens sur ce compte pour la publier.';

  @override
  String get publishErrorScheduleRejected =>
      'Le relais n’a pas pu garder cette publication pour plus tard. Choisis une autre heure ou publie-la maintenant.';

  @override
  String get publishErrorGeneric => 'Un problème est survenu. Réessaie.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Cet épisode est en ligne, mais il n\'est pas encore dans ta série. Réessaie pour l\'ajouter.';

  @override
  String get publishErrorRateLimited =>
      'Trop d\'envois en ce moment. Réessaie dans un instant.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Ta session d\'envoi a expiré. Réessaie.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine n\'a pas l\'autorisation d\'envoyer. Vérifie les autorisations de l\'application dans tes réglages et réessaie.';

  @override
  String get publishErrorOutOfMemory =>
      'Ton appareil manque de mémoire. Ferme quelques applications et réessaie.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Le texte et les stickers de ce brouillon n’ont pas pu être préparés. Ouvre-le dans l’éditeur, puis publie à nouveau.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Ton compte ne peut pas publier de sticker de question, car les réponses arrivent en messages privés. Retire-le, puis publie à nouveau.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Ton compte ne peut pas publier de sticker d\'événement. Retire-le, puis publie à nouveau.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Ton appareil ne peut pas exporter autant de clips détachés à la fois. Remets-en quelques-uns dans la timeline et réessaie.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Ton appareil ne peut pas exporter autant de clips détachés à la fois. Ouvre le brouillon dans l’éditeur, remets-en quelques-uns dans la timeline, puis publie à nouveau.';

  @override
  String get publishErrorUnknownServer => 'Serveur inconnu';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtre : $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Voir les vidéos taguées $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Son : $soundName par $creatorName. Touche pour voir les détails du son.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Son original par $creatorName. Touche pour utiliser ce son.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Son : $soundName par $creatorName. Touche pour voir les détails.';
  }

  @override
  String get soundDetailLoadError => 'Échec du chargement du son. Réessaie.';

  @override
  String get soundDetailNotFoundMessage => 'Ce son est introuvable';

  @override
  String get soundDetailNotFoundTitle => 'Son introuvable';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loops';
  }

  @override
  String get originalSoundUnavailableBody =>
      'L\'audio de cette vidéo n\'est pas disponible séparément.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Son original - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Cette personne a publié un Vine original que Divine a retrouvé dans les archives. Ce n\'est pas un badge de vérification de compte.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Coche de profil';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine attribue cette coche aux comptes de l\'équipe. C\'est indépendant de NIP-05, des liens de compte vérifiés et du statut OG Viner.';

  @override
  String get unfollowConfirmButton => 'Ne plus suivre';

  @override
  String get videoClipSaveFailed => 'Échec de l\'enregistrement du clip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Enregistrer dans $destination';
  }

  @override
  String get videoClipDelete => 'Supprimer le clip';

  @override
  String get bugReportSendReport => 'Envoyer le rapport';

  @override
  String get supportSubjectRequiredLabel => 'Sujet *';

  @override
  String get supportPublicSubmissionTitle => 'Publication GitHub publique';

  @override
  String get supportPublicSubmissionMessage =>
      'Ce que tu écris ici, avec des infos de base sur ton appareil comme le modèle de ton téléphone et la version de l\'app, sera publié sur GitHub pour que l\'équipe puisse traiter les problèmes dans nos dépôts publics. Ton compte et les logs de diagnostic de l\'app restent privés auprès de notre équipe d\'assistance. N\'inclus rien que tu ne voudrais pas rendre public.';

  @override
  String get supportRequiredHelper => 'Requis';

  @override
  String get supportFieldLimitReached =>
      'C\'est la longueur maximale. Tout ce qui dépasse n\'a pas été ajouté.';

  @override
  String get bugReportSubjectHint => 'Bref résumé du problème';

  @override
  String get bugReportDescriptionRequiredLabel => 'Que s\'est-il passé ? *';

  @override
  String get bugReportDescriptionHint =>
      'Décris le problème que tu as rencontré';

  @override
  String get bugReportStepsLabel => 'Étapes pour reproduire';

  @override
  String get bugReportStepsHint =>
      '1. Aller à...\n2. Appuyer sur...\n3. Voir l\'erreur';

  @override
  String get bugReportExpectedBehaviorLabel => 'Comportement attendu';

  @override
  String get bugReportExpectedBehaviorHint =>
      'Que devait-il se passer à la place ?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Les infos de l\'appareil et les logs seront inclus automatiquement.';

  @override
  String get bugReportProfileHoldTip =>
      'Raccourci : quand la barre du bas est visible, appuie longuement sur ta photo de profil pour signaler un bug depuis n\'importe quel écran.';

  @override
  String get bugReportSuccessMessage =>
      'Merci ! On a bien reçu ton rapport et on s\'en servira pour améliorer Divine.';

  @override
  String get bugReportAttachImages => 'Joindre des images';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count images sur $max sélectionnées';
  }

  @override
  String get bugReportRemoveImage => 'Retirer l\'image';

  @override
  String get bugReportUploadFailed =>
      'On n\'a pas pu envoyer l\'image choisie. Réessaie ou envoie le signalement sans elle.';

  @override
  String get bugReportSendFailed =>
      'Échec de l\'envoi du rapport de bug. Réessaie plus tard.';

  @override
  String get featureRequestSendRequest => 'Envoyer la demande';

  @override
  String get featureRequestSubjectHint => 'Bref résumé de ton idée';

  @override
  String get featureRequestDescriptionRequiredLabel =>
      'Qu\'est-ce que tu aimerais ? *';

  @override
  String get featureRequestDescriptionHint =>
      'Décris la fonctionnalité que tu veux';

  @override
  String get featureRequestUsefulnessLabel => 'En quoi ce serait utile ?';

  @override
  String get featureRequestUsefulnessHint =>
      'Explique le bénéfice que cette fonctionnalité apporterait';

  @override
  String get featureRequestWhenLabel => 'Quand l\'utiliserais-tu ?';

  @override
  String get featureRequestWhenHint => 'Décris les situations où ça aiderait';

  @override
  String get featureRequestSuccessMessage =>
      'Merci ! On a bien reçu ta demande de fonctionnalité et on va l\'examiner.';

  @override
  String get featureRequestSendFailed =>
      'Échec de l\'envoi de la demande de fonctionnalité. Réessaie plus tard.';

  @override
  String get notificationFollowBack => 'Suivre en retour';

  @override
  String get followingTitle => 'Abonnements';

  @override
  String followingTitleForName(String displayName) {
    return 'Abonnements de $displayName';
  }

  @override
  String get followingFailedToLoadList =>
      'Impossible de charger la liste des abonnements';

  @override
  String get followingEmptyTitle => 'Aucun abonnement pour l\'instant';

  @override
  String get followersTitle => 'Abonnés';

  @override
  String followersTitleForName(String displayName) {
    return 'Abonnés de $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Impossible de charger la liste des abonnés';

  @override
  String get followersEmptyTitle => 'Aucun abonné pour l\'instant';

  @override
  String get followersUpdateFollowFailed =>
      'Échec de la mise à jour du suivi. Réessaie.';

  @override
  String get followersSortSemanticLabel => 'Trier les abonnés';

  @override
  String get followingSortSemanticLabel => 'Trier les abonnements';

  @override
  String get followSortTitle => 'Trier par';

  @override
  String get followSortSmart => 'Intelligent';

  @override
  String get followSortNewest => 'Plus récents d\'abord';

  @override
  String get followSortOldest => 'Plus anciens d\'abord';

  @override
  String get newMessageTitle => 'Nouveau message';

  @override
  String get newMessageFindPeople => 'Trouver des gens';

  @override
  String get newMessageNoContacts =>
      'Aucun contact trouvé.\nSuis des gens pour les voir ici.';

  @override
  String get newMessageNoUsersFound => 'Aucun utilisateur trouvé';

  @override
  String get newMessageNewGroup => 'Nouveau groupe';

  @override
  String get newMessageStartChat => 'Démarrer la conversation';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'C\'est le maximum : $count personnes, y compris toi.',
      many: 'C\'est le maximum : $count personnes, y compris toi.',
      one: 'C\'est le maximum : $count personne, y compris toi.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Compte indisponible';

  @override
  String get userNotAvailableBody =>
      'Ce compte n\'est pas disponible pour le moment.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Impossible de sauvegarder les paramètres. Réessaie.';

  @override
  String get blossomValidServerUrl =>
      'Entre une URL de serveur valide (ex. : https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Réglages Blossom enregistrés';

  @override
  String get blossomSaveTooltip => 'Enregistrer';

  @override
  String get blossomAboutTitle => 'À propos de Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom est un protocole décentralisé de stockage média qui te permet d\'uploader des vidéos sur n\'importe quel serveur compatible. Par défaut, les vidéos sont uploadées sur le serveur Blossom de Divine. Active l\'option ci-dessous pour utiliser un serveur personnalisé à la place.';

  @override
  String get blossomUseCustomServer =>
      'Utiliser un serveur Blossom personnalisé';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Les vidéos seront uploadées sur ton serveur Blossom personnalisé';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Tes vidéos sont actuellement uploadées sur le serveur Blossom de Divine';

  @override
  String get blossomCustomServerUrl => 'URL du serveur Blossom personnalisé';

  @override
  String get blossomCustomServerHelper =>
      'Entre l\'URL de ton serveur Blossom personnalisé';

  @override
  String get blossomPopularServers => 'Serveurs Blossom populaires';

  @override
  String get blossomServerUrlMustUseHttps =>
      'L\'URL du serveur Blossom doit utiliser https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Impossible de mettre à jour le paramètre de crosspost';

  @override
  String get blueskySignInRequired =>
      'Connecte-toi pour gérer les réglages Bluesky';

  @override
  String get blueskyPublishVideos => 'Publier les vidéos sur Bluesky';

  @override
  String get blueskyEnabledSubtitle => 'Tes vidéos seront publiées sur Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Tes vidéos ne seront pas publiées sur Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Tes anciennes vidéos seront aussi publiées';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Quand tu actives ça, Divine commence à envoyer tes anciennes vidéos vers Bluesky, des plus anciennes aux plus récentes, sans brusquer la limite quotidienne.';

  @override
  String get blueskyHandle => 'Identifiant Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Statut';

  @override
  String get blueskyStatusReady => 'Compte provisionné et prêt';

  @override
  String get blueskyStatusPending => 'Provisionnement du compte en cours...';

  @override
  String get blueskyStatusFailed => 'Échec du provisionnement du compte';

  @override
  String get blueskyStatusDisabled => 'Compte désactivé';

  @override
  String get blueskyStatusNotLinked => 'Aucun compte Bluesky lié';

  @override
  String get blueskyUsernameRequired =>
      'Configure un identifiant divine.video avant de publier sur Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publier sur Bluesky demande un identifiant nomdutilisateur.divine.video déjà réservé.';

  @override
  String get blueskyUsernameSyncPending =>
      'Ton identifiant Divine est réservé. On le relie à Bluesky – réessaie dans un instant.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'On n\'a pas pu vérifier ton identifiant Divine. Réessaie.';

  @override
  String get blueskySetUpHandle => 'Configurer';

  @override
  String get blueskyTemporarilyUnavailable =>
      'La publication sur Bluesky est temporairement indisponible. Réessaie.';

  @override
  String get searchSomethingWentWrong => 'Quelque chose s\'est mal passé';

  @override
  String get searchTryAgain => 'Réessayer';

  @override
  String get searchForLists => 'Rechercher des listes';

  @override
  String get searchFindCuratedVideoLists =>
      'Trouve des listes de vidéos sélectionnées';

  @override
  String get searchEnterQuery => 'Saisis une recherche';

  @override
  String get searchDiscoverSomethingInteresting =>
      'Découvre quelque chose d\'intéressant';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Personnes';

  @override
  String get searchPeopleLoadingLabel =>
      'Chargement des résultats de personnes';

  @override
  String get searchTagsSectionHeader => 'Tags';

  @override
  String get searchTagsLoadingLabel => 'Chargement des résultats de tags';

  @override
  String get searchVideosSectionHeader => 'Vidéos';

  @override
  String get searchVideosLoadingLabel => 'Chargement des résultats de vidéos';

  @override
  String get searchVideosSortOptionsLabel => 'Trier les résultats vidéo';

  @override
  String get searchVideosSortTrending => 'Tendance';

  @override
  String get searchVideosSortLoops => 'Plus de loops';

  @override
  String get searchVideosSortEngagement => 'Plus d\'engagement';

  @override
  String get searchVideosSortRecent => 'Récent';

  @override
  String get searchListsSectionHeader => 'Listes';

  @override
  String get searchListsLoadingLabel => 'Chargement des résultats de listes';

  @override
  String get cameraAgeRestriction =>
      'Tu dois avoir 16 ans ou plus pour créer du contenu';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Le relay bunker doit utiliser wss:// (ws:// est autorisé seulement pour localhost)';

  @override
  String get timeNow => 'maintenant';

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
    return '${count}j';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}sem';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}mo';
  }

  @override
  String timeShortYears(int count) {
    return '${count}a';
  }

  @override
  String get timeVerboseNow => 'Maintenant';

  @override
  String timeAgo(String time) {
    return 'il y a $time';
  }

  @override
  String get timeToday => 'Aujourd\'hui';

  @override
  String get timeYesterday => 'Hier';

  @override
  String get timeJustNow => 'à l\'instant';

  @override
  String timeMinutesAgo(int count) {
    return 'il y a ${count}min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'il y a ${count}h';
  }

  @override
  String timeDaysAgo(int count) {
    return 'il y a ${count}j';
  }

  @override
  String get draftTimeJustNow => 'À l\'instant';

  @override
  String get contentLabelNudity => 'Nudité';

  @override
  String get contentLabelSexualContent => 'Contenu sexuel';

  @override
  String get contentLabelPornography => 'Pornographie';

  @override
  String get contentLabelGraphicMedia => 'Contenu choquant';

  @override
  String get contentLabelViolence => 'Violence';

  @override
  String get contentLabelSelfHarm => 'Automutilation/Suicide';

  @override
  String get contentLabelDrugUse => 'Consommation de drogues';

  @override
  String get contentLabelAlcohol => 'Alcool';

  @override
  String get contentLabelTobacco => 'Tabac/Tabagisme';

  @override
  String get contentLabelGambling => 'Jeux d\'argent';

  @override
  String get contentLabelProfanity => 'Langage vulgaire';

  @override
  String get contentLabelHateSpeech => 'Discours haineux';

  @override
  String get contentLabelHarassment => 'Harcèlement';

  @override
  String get contentLabelFlashingLights => 'Lumières clignotantes';

  @override
  String get contentLabelAiGenerated => 'Généré par IA';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Arnaque/Fraude';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Trompeur';

  @override
  String get contentLabelSensitiveContent => 'Contenu sensible';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName a aimé ta vidéo';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName a aimé une vidéo où tu es identifié(e)';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName ont aimé ton commentaire';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName a aimé ton commentaire';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName a commenté ta vidéo';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName a commencé à te suivre';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName t\'a mentionné';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName a repartagé ta vidéo';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName a publié une nouvelle vine';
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
      other: '$count de tes vines',
      one: 'ta vine',
    );
    return '$actorName a ajouté $_temp0 à $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName a répondu à ton commentaire';
  }

  @override
  String get notificationAndConnector => 'et';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres',
      one: '$count autre',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Tu as une nouvelle mise à jour';

  @override
  String get commentReplyToPrefix => 'Re :';

  @override
  String get commentsErrorLoadFailed =>
      'Impossible de charger les commentaires';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Connecte-toi pour commenter';

  @override
  String get commentsErrorPostCommentFailed =>
      'Impossible de publier le commentaire';

  @override
  String get commentsErrorPostReplyFailed => 'Impossible de publier la réponse';

  @override
  String get commentsErrorEditFailed => 'Impossible de modifier le commentaire';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Connecte-toi pour participer';

  @override
  String get commentsErrorVoteFailed =>
      'Impossible de voter pour le commentaire';

  @override
  String get commentsErrorBlockFailed => 'Impossible de bloquer l\'utilisateur';

  @override
  String get commentsErrorDeleteFailed =>
      'Impossible de supprimer le commentaire';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commentaires',
      one: '$count commentaire',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux',
      many: '$count nouveaux',
      one: '$count nouveau',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Publication…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Votre réponse vidéo est en cours de publication';

  @override
  String get commentsSortRecent => 'Récents';

  @override
  String get commentsSortTop => 'Top';

  @override
  String get commentsSortSemanticLabel => 'Tri des commentaires';

  @override
  String get commentsHiddenToggleSemanticLabel =>
      'Afficher les commentaires masqués';

  @override
  String get commentsHiddenNotice =>
      'Le créateur a masqué ces commentaires volontairement.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Tu as masqué ces commentaires dans Divine. D\'autres apps et sites peuvent encore les afficher, alors signale tout ce qui est nuisible.';

  @override
  String get commentHiddenReportPrompt =>
      'Tu veux aussi signaler ce commentaire ?';

  @override
  String get commentHiddenReportAction => 'Signaler';

  @override
  String get commentHiddenByCreator => 'Masqué par le créateur';

  @override
  String get commentHiddenByYou => 'Masqué par toi';

  @override
  String get commentOptionsHideLabel => 'Masquer le commentaire';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Masquer ce commentaire sur ta vidéo';

  @override
  String get commentOptionsShowLabel => 'Afficher le commentaire';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Afficher à nouveau ce commentaire sur ta vidéo';

  @override
  String get commentsErrorModerationFailed =>
      'Impossible de mettre à jour les commentaires masqués. Réessaie.';

  @override
  String get commentReply => 'Répondre';

  @override
  String get commentReplySemanticLabel => 'Répondre au commentaire';

  @override
  String get commentUpvoteLabel => 'Voter pour le commentaire';

  @override
  String get commentRemoveUpvoteLabel => 'Retirer le vote positif';

  @override
  String get commentDownvoteLabel => 'Voter contre le commentaire';

  @override
  String get commentRemoveDownvoteLabel => 'Retirer le vote négatif';

  @override
  String get commentsInputHint => 'Ajouter un commentaire...';

  @override
  String get commentsInputHintEdit => 'Modifier le commentaire...';

  @override
  String get commentsEmptyTitle => 'Pas encore de commentaires';

  @override
  String get commentsEmptySubtitle => 'Lance la discussion !';

  @override
  String get draftUntitled => 'Sans titre';

  @override
  String get contentWarningNone => 'Aucun';

  @override
  String get textBackgroundNone => 'Aucun';

  @override
  String get textBackgroundSolid => 'Opaque';

  @override
  String get textBackgroundHighlight => 'Surbrillance';

  @override
  String get textBackgroundTransparent => 'Transparent';

  @override
  String get textAlignLeft => 'Gauche';

  @override
  String get textAlignRight => 'Droite';

  @override
  String get textAlignCenter => 'Centré';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'La caméra n\'est pas encore prise en charge sur le web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'La capture et l\'enregistrement vidéo avec la caméra ne sont pas encore disponibles dans la version web.';

  @override
  String get cameraPermissionBackToFeed => 'Retour au fil';

  @override
  String get cameraCouldNotStart => 'Impossible de démarrer la caméra';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine filme uniquement avec la caméra de ton Mac ou ton iPhone.\nSi tu as un MacBook, ouvre-le. Sinon, approche ton iPhone et réessaie.';

  @override
  String get cameraUnsupportedPlatform =>
      'La caméra n\'est pas encore disponible sur cette plateforme.\nTu peux quand même parcourir et regarder des vidéos.';

  @override
  String get cameraPermissionErrorTitle => 'Erreur d\'autorisation';

  @override
  String get cameraPermissionErrorDescription =>
      'Une erreur s\'est produite lors de la vérification des autorisations.';

  @override
  String get cameraPermissionRetry => 'Réessayer';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Autoriser l\'accès à la caméra et au micro';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Cela vous permet de capturer et de modifier des vidéos directement dans l\'application, rien de plus.';

  @override
  String get cameraPermissionGoToSettings => 'Aller aux paramètres';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Pourquoi six secondes ?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Les clips courts laissent place à la spontanéité. Le format de 6 secondes vous aide à capturer des moments authentiques au moment où ils se produisent.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Compris !';

  @override
  String get videoRecorderUploadTitle => 'Pourquoi pas d\'envoi ?';

  @override
  String get videoRecorderUploadBody =>
      'Ce que tu vois sur Divine est fait par des humains : brut et capturé sur le moment. Contrairement aux plateformes qui autorisent les envois très produits ou générés par IA, nous donnons la priorité à l\'authenticité de l\'expérience caméra-directe.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'En gardant la création à l\'intérieur de l\'app, nous pouvons mieux garantir que le contenu est réel et non édité. Nous n\'ouvrons pas les envois depuis la galerie externe pour le moment, afin de protéger cette authenticité et garder notre communauté libre de contenu synthétique autant que possible.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Passe à Capture ou Classic pour filmer quelque chose de réel.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Découvre comment fonctionne la vérification';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Nous avons trouvé un travail en cours';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Voulez-vous reprendre là où vous vous êtes arrêté ?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Oui, continuer';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'Non, démarrer une nouvelle vidéo';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Impossible de restaurer votre brouillon';

  @override
  String get videoRecorderStopRecordingTooltip => 'Arrêter l\'enregistrement';

  @override
  String get videoRecorderStartRecordingTooltip => 'Démarrer l\'enregistrement';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Enregistrement en cours. Appuyez n\'importe où pour arrêter';

  @override
  String get videoRecorderTapToStartLabel =>
      'Appuyez n\'importe où pour démarrer l\'enregistrement';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Supprimer le dernier clip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Changer de caméra';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Filmer avec les deux caméras';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Inverser les caméras';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Basculer entre portrait et carré';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoomer à $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Afficher/masquer la grille';

  @override
  String get videoRecorderSoundLockedHint =>
      'Tes clips sont synchronisés avec ce son. Supprime-les pour en choisir un autre.';

  @override
  String get videoRecorderClipDeletedMessage =>
      'Clip déplacé vers la corbeille';

  @override
  String get videoRecorderClipUndoLabel => 'Annuler';

  @override
  String get libraryTrashEmptyTitle => 'La corbeille est vide';

  @override
  String get libraryTrashEmptySubtitle =>
      'Les clips supprimés restent ici pendant 30 jours avant d\'être supprimés définitivement.';

  @override
  String get libraryTrashRestoreLabel => 'Restaurer';

  @override
  String get libraryTrashDeleteNowLabel => 'Supprimer maintenant';

  @override
  String get libraryTrashEmptyAllLabel => 'Vider la corbeille';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Supprimer le clip maintenant ?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Cela retire le clip de la corbeille tout de suite.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Vider la corbeille ?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '$count clip',
    );
    return 'Cela supprime définitivement de la corbeille $_temp0 tout de suite.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips restaurés',
      many: '$count de clips restaurés',
      one: 'Clip restauré',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips supprimés définitivement',
      many: '$count de clips supprimés définitivement',
      one: 'Clip supprimé définitivement',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Fermer l\'enregistreur vidéo';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Continuer vers l\'éditeur vidéo';

  @override
  String get videoRecorderCameraPreviewLabel => 'Aperçu de la caméra';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Faire la mise au point';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Passer au mode $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Impossible de créer la vidéo. Réessayez.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prises restantes',
      one: '$count prise restante',
      zero: 'Aucune prise restante',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Activer/désactiver le flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Changer le minuteur';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'Changer le format d\'image';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'Retourner';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Format d\'image';

  @override
  String get videoRecorderRailTimerLabel => 'Minuteur';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Cadre fantôme';

  @override
  String get videoRecorderGhostFrameOff => 'Désactivé';

  @override
  String get videoRecorderGhostFrameLastTake => 'Dernière prise';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Vois où ta dernière prise s\'est arrêtée et reprends pile là.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Début de la boucle';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Vois la première image de ta vidéo et termine dessus pour une boucle sans accroc.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Double caméra';

  @override
  String get videoRecorderRailShowOptionsLabel =>
      'Afficher les options de la caméra';

  @override
  String get videoRecorderRailHideOptionsLabel =>
      'Masquer les options de la caméra';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Ouvrir les réglages de la caméra';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Réglages';

  @override
  String get videoRecorderCameraSettingsTitle => 'Réglages de la caméra';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Viseur';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Grille';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Affiche des lignes qui divisent l\'image en tiers';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Tiers';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Moitiés';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Affiche des lignes au milieu pour les écrans partagés';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Quarts';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Affiche des lignes qui divisent l\'image en quarts';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Carrés';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Affiche une grille fine de petits carrés';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Niveau';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Affiche une ligne qui passe au vert quand la caméra est droite';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Exposition';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Luminosité';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Verrouiller l\'exposition';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Garde la même luminosité d\'un clip à l\'autre';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'Boost basse lumière';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Éclaircit les scènes sombres, mais la vidéo peut y être saccadée';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Ralenti';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Vitesse normale';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Demi-vitesse';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Quart de vitesse';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Huitième de vitesse';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed à $fps i/s, sans son';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Indisponible tant que de l\'audio est ajouté';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manuel';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Exposition manuelle';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Règle toi-même l\'ISO et la vitesse d\'obturation. La luminosité, le boost basse lumière et le flash auto se désactivent.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Vitesse d\'obturation';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator de seconde';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Mise au point';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel =>
      'Verrouiller la mise au point';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Garde la mise au point à la distance actuelle';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel =>
      'Mise au point manuelle';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Règle toi-même la mise au point. Les contours nets s\'allument en rouge pendant que tu fais glisser.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Distance';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Proche';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Loin';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'Balance des blancs';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Lumière';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Ampoule';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescent';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Lumière du jour';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Nuageux';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Verrouiller la balance des blancs';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Garde les mêmes couleurs d\'un clip à l\'autre';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Uniquement en Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Balance des blancs manuelle';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Règle toi-même la température de couleur et la nuance.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Style';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Visible dans l’éditeur, pas dans le viseur';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Afficher les filtres';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Choisis un filtre à côté du bouton d\'enregistrement, ou glisse sur le viseur';

  @override
  String get videoRecorderNextFilterAction => 'Filtre suivant';

  @override
  String get videoRecorderPreviousFilterAction => 'Filtre précédent';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtre : $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Micro';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatique';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'La caméra choisit le micro';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Micro du téléphone';

  @override
  String get videoRecorderMicrophoneWired => 'Filaire';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, enregistre en qualité réduite';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Tout réinitialiser';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'L\'exposition, la mise au point et la balance des blancs repassent en auto quand tu retournes la caméra ou que tu la fermes.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilisation';

  @override
  String get videoRecorderStabilizationModeOff => 'Désactivée';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinématique';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinématique étendue';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Optimisée pour l\'aperçu';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Faible latence';

  @override
  String get videoRecorderStabilizationModeAuto => 'Auto';

  @override
  String get videoRecorderFlashValueOff => 'Désactivé';

  @override
  String get videoRecorderFlashValueOn => 'Activé';

  @override
  String get videoRecorderFlashValueAuto => 'Auto';

  @override
  String get videoRecorderTimerValueOff => 'Désactivé';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 secondes';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 secondes';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 secondes';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Carré';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Vertical';

  @override
  String get videoRecorderCameraValueFront => 'Caméra avant';

  @override
  String get videoRecorderCameraValueBack => 'Caméra arrière';

  @override
  String get videoRecorderLibraryEmptyLabel =>
      'Bibliothèque de clips, aucun clip';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Ouvrir la bibliothèque de clips, $clipCount clips',
      one: 'Ouvrir la bibliothèque de clips, $clipCount clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Ouvrir la bibliothèque stop-motion, $frameCount images',
      one: 'Ouvrir la bibliothèque stop-motion, $frameCount image',
      zero: 'Ouvrir la bibliothèque stop-motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Caméra';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Ouvrir la caméra';

  @override
  String get videoEditorLibraryLabel => 'Bibliothèque';

  @override
  String get videoEditorTextLabel => 'Texte';

  @override
  String get videoEditorDrawLabel => 'Dessiner';

  @override
  String get videoEditorCensorLabel => 'Censurer';

  @override
  String get videoEditorBlurLabel => 'Flouter';

  @override
  String get videoEditorFilterLabel => 'Filtre';

  @override
  String get videoEditorTuneLabel => 'Ajuster';

  @override
  String get videoEditorEffectsLabel => 'Effets';

  @override
  String get videoEditorOpenEffectsSemanticLabel =>
      'Ouvrir l\'éditeur d\'effets';

  @override
  String get videoEditorEffectNone => 'Aucun';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixeliser';

  @override
  String get videoEditorEffectRgbSplit => 'Décalage RGB';

  @override
  String get videoEditorEffectTvStatic => 'Neige';

  @override
  String get videoEditorEffectPixelPulse => 'Pulsation pixel';

  @override
  String get videoEditorEffectOldFilm => 'Vieux film';

  @override
  String get videoEditorEffectStrobe => 'Stroboscope';

  @override
  String get videoEditorEffectNegativeFlash => 'Flash négatif';

  @override
  String get videoEditorEffectVignette => 'Vignette';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch en blocs';

  @override
  String get videoEditorEffectFilmGrain => 'Grain de film';

  @override
  String get videoEditorEffectSignalInterference => 'Interférences';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Secousse';

  @override
  String get videoEditorEffectZoomPulse => 'Zoom pulsé';

  @override
  String get videoEditorEffectMirror => 'Miroir';

  @override
  String get videoEditorEffectKaleidoscope => 'Kaléidoscope';

  @override
  String get videoEditorEffectSplitScreen => 'Écran partagé';

  @override
  String get videoEditorEffectWave => 'Vague';

  @override
  String get videoEditorEffectGlow => 'Lueur';

  @override
  String get videoEditorEffectEcho => 'Écho';

  @override
  String get videoEditorEffectTimeSplit => 'Décalage temporel';

  @override
  String get videoEditorEffectTimeMirror => 'Miroir temporel';

  @override
  String get videoEditorEffectLenticular => 'Carte lenticulaire';

  @override
  String get videoEditorEffectLongExposure => 'Pose longue';

  @override
  String get videoEditorEffectMotionOnly => 'Mouvement seul';

  @override
  String get videoEditorEffectStutter => 'Saccades';

  @override
  String get videoEditorEffectTimeWarp => 'Distorsion temporelle';

  @override
  String get videoEditorEffectCloneTrail => 'Traînée de clones';

  @override
  String get videoEditorEffectTapeRewind => 'Rembobinage';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Tri de pixels';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Étirement de pixels';

  @override
  String get videoEditorEffectFisheye => 'Fish-eye';

  @override
  String get videoEditorEffectPinch => 'Pincement';

  @override
  String get videoEditorEffectDrops => 'Gouttes';

  @override
  String get videoEditorEffectLightLeak => 'Fuite de lumière';

  @override
  String get videoEditorEffectLightRays => 'Rayons de lumière';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorphique';

  @override
  String get videoEditorEffectPrism => 'Prisme';

  @override
  String get videoEditorEffectWindowLight => 'Lumière de fenêtre';

  @override
  String get videoEditorEffectSpotlight => 'Projecteur';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Éclair';

  @override
  String get videoEditorEffectLensFlare => 'Reflet d\'objectif';

  @override
  String get videoEditorEffectPoliceLights => 'Gyrophares';

  @override
  String get videoEditorEffectAurora => 'Aurore boréale';

  @override
  String get videoEditorEffectFirelight => 'Lueur du feu';

  @override
  String get videoEditorEffectBlackLight => 'Lumière noire';

  @override
  String get videoEditorEffectInstantPhoto => 'Photo instantanée';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Écran cassé';

  @override
  String get videoEditorEffectDigitalRain => 'Pluie numérique';

  @override
  String get videoEditorEffectChalkboard => 'Tableau noir';

  @override
  String get videoEditorEffectUnderwater => 'Sous l\'eau';

  @override
  String get videoEditorEffectBlackHole => 'Trou noir';

  @override
  String get videoEditorEffectInsectEye => 'Œil d\'insecte';

  @override
  String get videoEditorEffectStarGlint => 'Éclat d\'étoile';

  @override
  String get videoEditorEffectTilt3d => 'Inclinaison 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Fenêtre figée';

  @override
  String get videoEditorEffectPixelDust => 'Poussière de pixels';

  @override
  String get videoEditorEffectRobotVision => 'Vision de robot';

  @override
  String get videoEditorEffectKnitted => 'Tricot';

  @override
  String get videoEditorEffectLineRelief => 'Relief de lignes';

  @override
  String get videoEditorEffectFunhouseMirror => 'Miroir déformant';

  @override
  String get videoEditorEffectMirrorLake => 'Lac miroir';

  @override
  String get videoEditorEffectFrost => 'Givre';

  @override
  String get videoEditorEffectNeonFrame => 'Cadre néon';

  @override
  String get videoEditorEffectPassingCar => 'Voiture qui passe';

  @override
  String get videoEditorEffectPhotoRain => 'Pluie de photos';

  @override
  String get videoEditorEffectScratchArt => 'Carte à gratter';

  @override
  String get videoEditorEffectVinyl => 'Disque vinyle';

  @override
  String get videoEditorEffectSandstorm => 'Tempête de sable';

  @override
  String get videoEditorEffectSnow => 'Neige';

  @override
  String get videoEditorEffectConfetti => 'Confettis';

  @override
  String get videoEditorEffectHearts => 'Cœurs';

  @override
  String get videoEditorEffectSparkles => 'Étincelles';

  @override
  String get videoEditorEffectRain => 'Pluie';

  @override
  String get videoEditorEffectLeaves => 'Feuilles';

  @override
  String get videoEditorEffectBlossoms => 'Pétales';

  @override
  String get videoEditorEffectBubbles => 'Bulles';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Notes';

  @override
  String get videoEditorEffectStars => 'Étoiles';

  @override
  String get videoEditorEffectFireflies => 'Lucioles';

  @override
  String get videoEditorEffectEmbers => 'Braises';

  @override
  String get videoEditorEffectMoney => 'Billets';

  @override
  String get videoEditorEffectBalloons => 'Ballons';

  @override
  String get videoEditorEffectEmojiRain => 'Pluie d\'emojis';

  @override
  String get videoEditorEffectFireworks => 'Feux d\'artifice';

  @override
  String get videoEditorEffectFog => 'Brouillard';

  @override
  String get videoEditorEffectButterflies => 'Papillons';

  @override
  String get videoEditorEffectFlames => 'Flammes';

  @override
  String get videoEditorEffectShootingStars => 'Étoiles filantes';

  @override
  String get videoEditorEffectPaperPlanes => 'Avions en papier';

  @override
  String get videoEditorEffectStreamers => 'Serpentins';

  @override
  String get videoEditorEffectDandelions => 'Pissenlits';

  @override
  String get videoEditorEffectBats => 'Chauves-souris';

  @override
  String get videoEditorEffectStarFlight => 'Vol stellaire';

  @override
  String get videoEditorEffectColorPowder => 'Poudre colorée';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Flou de zoom';

  @override
  String get videoEditorEffectSpinBlur => 'Flou de rotation';

  @override
  String get videoEditorEffectHandheldSway => 'Caméra à l\'épaule';

  @override
  String get videoEditorEffectSpeedLines => 'Lignes de vitesse';

  @override
  String get videoEditorEffectShockwave => 'Onde de choc';

  @override
  String get videoEditorEffectSubwoofer => 'Caisson de basses';

  @override
  String get videoEditorEffectHeartbeat => 'Battement de cœur';

  @override
  String get videoEditorEffectSlowZoom => 'Zoom lent';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Onde d\'énergie';

  @override
  String get videoEditorEffectSmokeBurst => 'Explosion de fumée';

  @override
  String get videoEditorEffectComic => 'BD';

  @override
  String get videoEditorEffectSwirl => 'Tourbillon';

  @override
  String get videoEditorEffectRipple => 'Ondulation';

  @override
  String get videoEditorEffectFlutedGlass => 'Verre cannelé';

  @override
  String get videoEditorEffectFrostedGlass => 'Verre dépoli';

  @override
  String get videoEditorEffectTunnel => 'Tunnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Tunnel en spirale';

  @override
  String get videoEditorEffectHeatHaze => 'Brume de chaleur';

  @override
  String get videoEditorEffectShatteredGlass => 'Verre brisé';

  @override
  String get videoEditorEffectTinyPlanet => 'Petite planète';

  @override
  String get videoEditorEffectEightBit => '8 bits';

  @override
  String get videoEditorEffectAnaglyph => 'Lunettes 3D';

  @override
  String get videoEditorEffectCamcorder => 'Caméscope';

  @override
  String get videoEditorEffectHandheld => 'Écran de console portable';

  @override
  String get videoEditorEffectFilmBurn => 'Pellicule brûlée';

  @override
  String get videoEditorEffectLedWall => 'Mur LED';

  @override
  String get videoEditorEffectCctv => 'Caméra de surveillance';

  @override
  String get videoEditorEffectRiso => 'Risographie';

  @override
  String get videoEditorEffectPopArt => 'Pop art';

  @override
  String get videoEditorEffectPaperCut => 'Papier découpé';

  @override
  String get videoEditorEffectCrossStitch => 'Point de croix';

  @override
  String get videoEditorEffectBricks => 'Briques';

  @override
  String get videoEditorEffectWatercolor => 'Aquarelle';

  @override
  String get videoEditorEffectOilPaint => 'Peinture à l\'huile';

  @override
  String get videoEditorEffectPencilSketch => 'Croquis au crayon';

  @override
  String get videoEditorEffectNeonEdges => 'Contours néon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Vitrail';

  @override
  String get videoEditorEffectThermal => 'Thermique';

  @override
  String get videoEditorEffectNightVision => 'Vision nocturne';

  @override
  String get videoEditorEffectXRay => 'Rayons X';

  @override
  String get videoEditorEffectHologram => 'Hologramme';

  @override
  String get videoEditorEffectEmboss => 'Estampage';

  @override
  String get videoEditorEffectBlueprint => 'Plan d\'architecte';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Pellicule chaude';

  @override
  String get videoEditorEffectSlideFilm => 'Diapositive';

  @override
  String get videoEditorEffectCoolFilm => 'Pellicule froide';

  @override
  String get videoEditorEffectMatte => 'Mat';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Traitement croisé';

  @override
  String get videoEditorEffectGoldenHour => 'Heure dorée';

  @override
  String get videoEditorEffectMoonlight => 'Clair de lune';

  @override
  String get videoEditorEffectSilver => 'Argentique';

  @override
  String get videoEditorEffectInfrared => 'Infrarouge';

  @override
  String get videoEditorEffectHorror => 'Horreur';

  @override
  String get videoEditorEffectColorSplash => 'Couleur sélective';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Cycle arc-en-ciel';

  @override
  String get videoEditorEffectCategoryRetro => 'Rétro';

  @override
  String get videoEditorEffectCategoryArt => 'Art';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distorsion';

  @override
  String get videoEditorEffectCategoryLight => 'Lumière';

  @override
  String get videoEditorEffectCategoryMotion => 'Mouvement';

  @override
  String get videoEditorEffectCategoryTime => 'Temps';

  @override
  String get videoEditorEffectCategoryParticles => 'Particules';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favoris';

  @override
  String get videoEditorEffectCategoryOnVideo => 'Dans cette vidéo';

  @override
  String get videoEditorEffectCategoryRecent => 'Récents';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Ajouter $effect aux favoris';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Retirer $effect des favoris';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect ajouté aux favoris';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect retiré des favoris';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Impossible de mettre à jour tes favoris. Réessaie.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Couleur du fondu, du noir au blanc';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Douceur du bord';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Nombre de bandes';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Nombre de plis';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Intensité du flou';

  @override
  String get videoEditorEffectShapeTvGlow => 'Taille de la lueur';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Usure de la pellicule';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Forme des blocs, des carrés aux bandes';

  @override
  String get videoEditorEffectShapePixelateSize => 'Taille des pixels';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Nombre de lamelles';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Nombre de lames';

  @override
  String get videoEditorEffectShapeInkDrops => 'Nombre de gouttes d\'encre';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Taille des dents';

  @override
  String get videoEditorEffectShapeFogDensity => 'Densité de la buée';

  @override
  String get videoEditorEffectShapeWipes => 'Nombre de passages';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Taille des flocons';

  @override
  String get videoEditorEffectShapeCoinSize => 'Taille de la pièce';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Taille des ballons';

  @override
  String get videoEditorEffectShapeCloudSize => 'Taille des nuages';

  @override
  String get videoEditorEffectShapePetalSize => 'Taille des pétales';

  @override
  String get videoEditorEffectFadeIn => 'Fondu d\'ouverture';

  @override
  String get videoEditorEffectFadeOut => 'Fondu de fermeture';

  @override
  String get videoEditorEffectCircleOpen => 'Ouverture en cercle';

  @override
  String get videoEditorEffectCircleClose => 'Fermeture en cercle';

  @override
  String get videoEditorEffectCinemaOpen => 'Ouverture cinéma';

  @override
  String get videoEditorEffectCinemaClose => 'Fermeture cinéma';

  @override
  String get videoEditorEffectCurtainOpen => 'Ouverture du rideau';

  @override
  String get videoEditorEffectCurtainClose => 'Fermeture du rideau';

  @override
  String get videoEditorEffectFocusIn => 'Mise au point';

  @override
  String get videoEditorEffectFocusOut => 'Perte de netteté';

  @override
  String get videoEditorEffectTvOn => 'Allumage TV';

  @override
  String get videoEditorEffectTvOff => 'Extinction TV';

  @override
  String get videoEditorEffectCountdown => 'Compte à rebours';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch d\'ouverture';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch de fermeture';

  @override
  String get videoEditorEffectPixelateIn => 'Pixelisation d\'ouverture';

  @override
  String get videoEditorEffectPixelateOut => 'Pixelisation de fermeture';

  @override
  String get videoEditorEffectShutterOpen => 'Ouverture du diaphragme';

  @override
  String get videoEditorEffectShutterClose => 'Fermeture du diaphragme';

  @override
  String get videoEditorEffectBlindsOpen => 'Ouverture du store';

  @override
  String get videoEditorEffectBlindsClose => 'Fermeture du store';

  @override
  String get videoEditorEffectEyesOpen => 'Yeux qui s\'ouvrent';

  @override
  String get videoEditorEffectEyesClose => 'Yeux qui se ferment';

  @override
  String get videoEditorEffectInkIn => 'Encre d\'ouverture';

  @override
  String get videoEditorEffectInkOut => 'Encre de fermeture';

  @override
  String get videoEditorEffectZipperOpen => 'Ouverture éclair';

  @override
  String get videoEditorEffectZipperClose => 'Fermeture éclair';

  @override
  String get videoEditorEffectBurnIn => 'Brûlure d\'ouverture';

  @override
  String get videoEditorEffectBurnOut => 'Brûlure de fermeture';

  @override
  String get videoEditorEffectFoggyGlass => 'Vitre embuée';

  @override
  String get videoEditorEffectFoggedUp => 'Vitre qui s\'embue';

  @override
  String get videoEditorEffectSnowWiper => 'Essuie-glace';

  @override
  String get videoEditorEffectSnowedIn => 'Enneigé';

  @override
  String get videoEditorEffectDayNight => 'Jour et nuit';

  @override
  String get videoEditorEffectFourSeasons => 'Quatre saisons';

  @override
  String get videoEditorEffectCube => 'Cube';

  @override
  String get videoEditorEffectBurningMotion => 'Mouvement en feu';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mosaïque d\'emojis';

  @override
  String get videoEditorEffectSandDrawing => 'Dessin sur sable';

  @override
  String get videoEditorEffectSnowCover => 'Manteau de neige';

  @override
  String get videoEditorEffectSparkler => 'Cierge magique';

  @override
  String get videoEditorEffectGhosts => 'Fantômes';

  @override
  String get videoEditorEffectEndlessZoom => 'Zoom infini';

  @override
  String get videoEditorEffectZoetrope => 'Zootrope';

  @override
  String get videoEditorEffectDoodleNotebook => 'Carnet de gribouillis';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh en cœurs';

  @override
  String get videoEditorEffectConfettiCannon => 'Canon à confettis';

  @override
  String get videoEditorEffectScratchOff => 'À gratter';

  @override
  String get videoEditorEffectScratchCard => 'Ticket à gratter';

  @override
  String get videoEditorEffectBalloonsAway => 'Envol de ballons';

  @override
  String get videoEditorEffectBalloonWall => 'Mur de ballons';

  @override
  String get videoEditorEffectCloudsPart => 'Nuages qui s\'ouvrent';

  @override
  String get videoEditorEffectCloudsClose => 'Nuages qui se ferment';

  @override
  String get videoEditorEffectPetalsAway => 'Pétales envolés';

  @override
  String get videoEditorEffectRosePetals => 'Pétales de rose';

  @override
  String get videoEditorFilterCategoryNatural => 'Naturel';

  @override
  String get videoEditorFilterCategoryVibrant => 'Éclatant';

  @override
  String get videoEditorFilterCategoryWarm => 'Chaud';

  @override
  String get videoEditorFilterCategoryCool => 'Froid';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'N&B';

  @override
  String get videoEditorFilterCategoryTints => 'Teintes';

  @override
  String get videoEditorEffectSearchHint => 'Rechercher des effets';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Aucun effet trouvé. Essaie un autre mot.';

  @override
  String get videoEditorFilterSearchHint => 'Rechercher des filtres';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Aucun filtre trouvé. Essaie un autre mot.';

  @override
  String get videoEditorPickerSearchClose => 'Fermer la recherche';

  @override
  String get videoEditorFilterSettingsOpen => 'Réglages du filtre';

  @override
  String get videoEditorFilterLightTitle => 'Lumière';

  @override
  String get videoEditorFilterLightReset => 'Réinitialiser la lumière';

  @override
  String get videoEditorFilterColorReset => 'Réinitialiser la couleur';

  @override
  String get videoEditorFilterOverlayTitle => 'Superposition';

  @override
  String get videoEditorFilterOverlayReset => 'Réinitialiser la superposition';

  @override
  String get videoEditorFilterCastTitle => 'Dominante de couleur';

  @override
  String get videoEditorFilterCastReset =>
      'Réinitialiser la dominante de couleur';

  @override
  String get videoEditorFilterBalanceTitle => 'Balance des couleurs';

  @override
  String get videoEditorFilterBalanceReset =>
      'Réinitialiser la balance des couleurs';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Nombre';

  @override
  String get videoEditorDropsSizeLabel => 'Taille';

  @override
  String get videoEditorDropsSpeedLabel => 'Vitesse';

  @override
  String get videoEditorDropsFrostLabel => 'Givre';

  @override
  String get videoEditorDropsFringesLabel => 'Franges colorées';

  @override
  String get videoEditorDropsShuffle => 'Mélanger';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Un seul effet Temps ou Datamosh à la fois. Deux ensemble auraient un autre rendu une fois exportés, alors on a remplacé l\'autre ici.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Un seul effet Temps ou Datamosh à la fois. Deux ensemble auraient un autre rendu une fois exportés.';

  @override
  String get videoEditorEffectsOnBeat => 'Sur le rythme';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Recherche du rythme…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Pas de rythme régulier dans ce son';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Ajoute de la musique ou active le son d\'un clip';

  @override
  String get videoEditorEffectsFollowSound => 'Suivre le son';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Désactivé';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Tout';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Basses';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Médiums';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Aigus';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Écoute du son…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Impossible de lire le son, l\'effet reste donc constant';

  @override
  String get videoEditorEffectSettingsOpen => 'Réglages de l\'effet';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Réglages : $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Durée';

  @override
  String get videoEditorEffectHitRepeat => 'Répéter';

  @override
  String get videoEditorEffectHitOnce =>
      'Une fois, là où l\'effet commence sur la timeline';

  @override
  String get videoEditorEffectHitInterval => 'Intervalle';

  @override
  String get videoEditorEffectLookTitle => 'Apparence';

  @override
  String get videoEditorEffectHitHorizontal => 'Position horizontale';

  @override
  String get videoEditorEffectHitVertical => 'Position verticale';

  @override
  String get videoEditorEffectHitReach => 'Portée';

  @override
  String get videoEditorEffectHitShake => 'Secousse';

  @override
  String get videoEditorEffectHitPunch => 'Coup de zoom';

  @override
  String get videoEditorEffectLookReset => 'Réinitialiser l\'apparence';

  @override
  String get videoEditorEffectTimingTitle => 'Minutage';

  @override
  String get videoEditorEffectTimingReset => 'Réinitialiser le minutage';

  @override
  String get videoEditorEffectMotionTitle => 'Mouvement';

  @override
  String get videoEditorEffectMotionReset => 'Réinitialiser le mouvement';

  @override
  String get videoEditorEffectSettingFocus => 'Mise au point';

  @override
  String get videoEditorEffectSettingWidth => 'Largeur';

  @override
  String get videoEditorEffectSettingDirection => 'Direction';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertical';

  @override
  String get videoEditorEffectSettingClockwise => 'Sens horaire';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Sens antihoraire';

  @override
  String get videoEditorEffectSettingZoomIn => 'Zoom avant';

  @override
  String get videoEditorEffectSettingZoomOut => 'Zoom arrière';

  @override
  String get videoEditorEffectSettingSpacing => 'Espacement';

  @override
  String get videoEditorEffectSettingAngle => 'Angle';

  @override
  String get videoEditorEffectSettingHue => 'Teinte';

  @override
  String get videoEditorEffectSettingLength => 'Longueur';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensibilité';

  @override
  String get videoEditorEffectSettingPosition => 'Position';

  @override
  String get videoEditorEffectSettingWind => 'Vent';

  @override
  String get videoEditorEffectSettingDotSize => 'Taille des points';

  @override
  String get videoEditorEffectSettingOutline => 'Contour';

  @override
  String get videoEditorEffectSettingDepth => 'Profondeur';

  @override
  String get videoEditorEffectSettingLevels => 'Niveaux';

  @override
  String get videoEditorEffectSettingPixelSize => 'Taille des pixels';

  @override
  String get videoEditorEffectSettingOffset => 'Décalage';

  @override
  String get videoEditorEffectSettingBrushSize => 'Taille du pinceau';

  @override
  String get videoEditorEffectSettingDensity => 'Densité';

  @override
  String get videoEditorEffectSettingGrain => 'Grain';

  @override
  String get videoEditorEffectSettingGrid => 'Grille';

  @override
  String get videoEditorEffectSettingLayers => 'Couches';

  @override
  String get videoEditorEffectSettingShadow => 'Ombre';

  @override
  String get videoEditorEffectSettingFirstInk => 'Première encre';

  @override
  String get videoEditorEffectSettingSecondInk => 'Deuxième encre';

  @override
  String get videoEditorEffectSettingLeftLight => 'Lumière gauche';

  @override
  String get videoEditorEffectSettingRightLight => 'Lumière droite';

  @override
  String get videoEditorEffectSettingColors => 'Couleurs';

  @override
  String get videoEditorEffectSettingOriginalColors => 'D\'origine';

  @override
  String get videoEditorEffectSettingSingleColor => 'Une couleur';

  @override
  String get videoEditorEffectSettingDelay => 'Décalage temporel';

  @override
  String get videoEditorEffectSettingDown => 'Vers le bas';

  @override
  String get videoEditorEffectSettingUp => 'Vers le haut';

  @override
  String get videoEditorEffectSettingRight => 'Vers la droite';

  @override
  String get videoEditorEffectSettingLeft => 'Vers la gauche';

  @override
  String get videoEditorEffectSettingFrequency => 'Fréquence';

  @override
  String get videoEditorEffectSettingDistance => 'Distance';

  @override
  String get videoEditorEffectSettingScanlines => 'Lignes de balayage';

  @override
  String get videoEditorEffectSettingGrainSize => 'Taille du grain';

  @override
  String get videoEditorEffectSettingSepia => 'Sépia';

  @override
  String get videoEditorEffectSettingFlicker => 'Scintillement';

  @override
  String get videoEditorEffectSettingGlow => 'Lueur';

  @override
  String get videoEditorEffectSettingVignette => 'Vignettage';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Longueur d\'onde';

  @override
  String get videoEditorEffectSettingRecLight => 'REC clignotant';

  @override
  String get videoEditorEffectSettingDateStamp => 'Date incrustée';

  @override
  String get videoEditorEffectSettingDate => 'Date';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Heure';

  @override
  String get videoEditorEffectSettingLightShade => 'Teinte claire';

  @override
  String get videoEditorEffectSettingDarkShade => 'Teinte foncée';

  @override
  String get videoEditorEffectSettingRange => 'Plage';

  @override
  String get videoEditorEffectSettingSoftness => 'Douceur';

  @override
  String get videoEditorEffectSettingShape => 'Forme';

  @override
  String get videoEditorEffectSettingLoop => 'Infini';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Plus d\'emojis';

  @override
  String get videoEditorEffectSettingRoll => 'Inclinaison';

  @override
  String get videoEditorEffectSettingStrength => 'Intensité';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect sur le rythme';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Ouvrir l’éditeur de réglages';

  @override
  String get videoEditorTuneBrightness => 'Luminosité';

  @override
  String get videoEditorTuneContrast => 'Contraste';

  @override
  String get videoEditorTuneSaturation => 'Saturation';

  @override
  String get videoEditorTuneExposure => 'Exposition';

  @override
  String get videoEditorTuneHue => 'Teinte';

  @override
  String get videoEditorTuneTemperature => 'Température';

  @override
  String get videoEditorTuneTint => 'Nuance';

  @override
  String get videoEditorTuneFade => 'Fondu';

  @override
  String get videoEditorTuneHighlights => 'Hautes lumières';

  @override
  String get videoEditorTuneShadows => 'Ombres';

  @override
  String get videoEditorTuneVibrance => 'Vibrance';

  @override
  String get videoEditorTuneSharpen => 'Netteté';

  @override
  String get videoEditorTuneColor => 'Couleur';

  @override
  String get videoEditorTuneCurve => 'Courbe';

  @override
  String get videoEditorTuneLightness => 'Luminance';

  @override
  String get videoEditorTuneColorRed => 'Rouge';

  @override
  String get videoEditorTuneColorOrange => 'Orange';

  @override
  String get videoEditorTuneColorYellow => 'Jaune';

  @override
  String get videoEditorTuneColorGreen => 'Vert';

  @override
  String get videoEditorTuneColorAqua => 'Turquoise';

  @override
  String get videoEditorTuneColorBlue => 'Bleu';

  @override
  String get videoEditorTuneColorPurple => 'Violet';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RVB';

  @override
  String get videoEditorTuneCurveBlacks => 'Noirs';

  @override
  String get videoEditorTuneCurveMidtones => 'Tons moyens';

  @override
  String get videoEditorTuneCurveWhites => 'Blancs';

  @override
  String get videoEditorTuneChanged => 'Modifié';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Ajouter';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Ouvrir la bibliothèque';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Ouvrir l\'éditeur audio';

  @override
  String get videoEditorCaptionsLabel => 'Sous-titres';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Ouvrir l\'éditeur de sous-titres';

  @override
  String get videoEditorCaptionsStyleTab => 'Style';

  @override
  String get videoEditorCaptionsCcOnly => 'CC seulement';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Les spectateurs peuvent activer ou désactiver les sous-titres.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Les sous-titres font partie de la vidéo et sont toujours visibles.';

  @override
  String get videoEditorCaptionsCueStart => 'Début';

  @override
  String get videoEditorCaptionsCueEnd => 'Fin';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel =>
      'Position dans la vidéo';

  @override
  String get videoEditorCaptionsPresetCustom => 'Perso';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Style personnalisé';

  @override
  String get videoEditorCaptionsCustomApply => 'Appliquer';

  @override
  String get videoEditorCaptionsCustomFont => 'Police';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Couleur du texte';

  @override
  String get videoEditorCaptionsCustomBackground => 'Arrière-plan';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Couleur de fond';

  @override
  String get videoEditorCaptionsCustomHighlightColor =>
      'Couleur de surbrillance';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animation';

  @override
  String get videoEditorCaptionsAnimationNone => 'Aucune';

  @override
  String get videoEditorCaptionsAnimationFade => 'Fondu';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Ressort';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoké';

  @override
  String get videoEditorCaptionsEditTitle => 'Sous-titres';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Écoute en cours…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Nous transformons votre audio en suggestions de sous-titres.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'Les sous-titres sont prêts';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'Nous n\'avons entendu aucune voix';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Vous pouvez quand même écrire les sous-titres vous-même.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'La reconnaissance vocale n\'est pas disponible sur cet appareil';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Vous pouvez écrire les sous-titres vous-même.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'La reconnaissance vocale n\'est pas autorisée';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Activez-la dans les Réglages ou écrivez les sous-titres vous-même.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'La transcription n\'a pas fonctionné cette fois';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Vous pouvez écrire les sous-titres vous-même.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Écrire les sous-titres moi-même';

  @override
  String get videoEditorCaptionsAddCue => 'Ajouter un sous-titre';

  @override
  String get videoEditorCaptionsCueTextHint => 'Texte du sous-titre';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Supprimer tous les sous-titres';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Supprimer les sous-titres ?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Tout le texte et les réglages de temps seront perdus.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Fermer l\'éditeur de sous-titres';

  @override
  String get videoEditorCaptionsDoneSemanticLabel =>
      'Confirmer les sous-titres';

  @override
  String get videoEditorCaptionsPresetTitle => 'Style des sous-titres';

  @override
  String get videoEditorCaptionsPresetSaved => 'Enregistrés';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Styles enregistrés';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Enregistrer le style actuel';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Rien d\'enregistré pour l\'instant. Compose un style perso, enregistre-le ici et réutilise ce look dans ta prochaine vidéo.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Impossible de charger tes styles enregistrés.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nom du style';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Enregistrer le style';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Enregistrer';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Renommer le style';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Renommer';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Les sous-titres qui utilisent déjà ce style gardent leur look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Appliquer $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Plus d\'options pour $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Faire glisser pour réordonner $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Enregistré sous « $name »';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Impossible d\'enregistrer le style.';

  @override
  String get videoEditorTitleStylesLabel => 'Styles';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Styles enregistrés pour ce texte';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Rien d\'enregistré pour l\'instant. Mets ton texte en forme comme tu veux, enregistre le style ici et réutilise ce look dans ta prochaine vidéo.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Les textes qui utilisent déjà ce style gardent leur look.';

  @override
  String get videoEditorEffectStylesTitle => 'Styles d\'effets';

  @override
  String get videoEditorEffectStylesReadyMade => 'Prêts à l\'emploi';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Vidéo de famille';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Film muet';

  @override
  String get videoEditorEffectStyleDaydream => 'Rêverie';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Soir d\'été';

  @override
  String get videoEditorEffectStyleClubNight => 'Nuit en club';

  @override
  String get videoEditorEffectStyleNeonRain => 'Pluie de néons';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Nuit hantée';

  @override
  String get videoEditorEffectStyleComicAction => 'Action BD';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Enregistrer les effets de cette vidéo';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Appliquer un style remplace les effets de cette vidéo. Annuler les ramène.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Ajoute d\'abord un effet à cette vidéo, puis enregistre le look ici.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Rien d\'enregistré pour l\'instant. Enregistre ici ton mix d\'effets et donne le même look à ta prochaine vidéo en un seul geste.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Les vidéos qui utilisent déjà ce style gardent leurs effets.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Classique';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Karaoké';

  @override
  String get videoEditorCaptionsPresetPop => 'Pop';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'Spring';

  @override
  String get videoEditorCaptionsPresetMono => 'Mono';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Gros titre';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Machine à écrire';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marqueur';

  @override
  String get videoEditorCaptionsPresetScript => 'Calligraphie';

  @override
  String get videoEditorCaptionsPresetRetro => 'Rétro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Élégant';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bulle';

  @override
  String get videoEditorCaptionsPresetNeon => 'Néon';

  @override
  String get videoEditorCaptionsPresetBold => 'Gras';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Rêveur';

  @override
  String get videoEditorCaptionsPresetOcean => 'Océan';

  @override
  String get videoEditorCaptionsPresetSunny => 'Ensoleillé';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Manuscrit';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Tampon';

  @override
  String get videoEditorCaptionsPresetOutline => 'Contour';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Projecteur';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Surligneur';

  @override
  String get videoEditorCaptionsPresetGlow => 'Lueur';

  @override
  String get videoEditorCaptionsPresetComic => 'BD';

  @override
  String get videoEditorCaptionsPresetCandy => 'Bonbon';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Cinéma';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Mot encadré';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Mot pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'À chanter';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Téléprompteur';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Un mot';

  @override
  String get videoEditorCaptionsPresetTyping => 'Frappe';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Cinéma jaune';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Ouvrir l\'éditeur de texte';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Ouvrir l\'éditeur de dessin';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Flouter ou pixeliser une partie de la vidéo';

  @override
  String get videoEditorOpenFilterSemanticLabel =>
      'Ouvrir l\'éditeur de filtres';

  @override
  String get videoEditorOpenStickerSemanticLabel =>
      'Ouvrir l\'éditeur de stickers';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualiseur';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Ajoute un visualiseur qui bouge avec le son';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Couleur du visualiseur';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Barres';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Miroir';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Onde';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Cercle';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Voix';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blocs';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Bulle';

  @override
  String get videoEditorAudioVisualizerAdd => 'Ajouter un visualiseur';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Densité';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Moins';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Plus';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Réaction';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Calme';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Vive';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Largeur des barres';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Fines';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Larges';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Rythme d’exemple';

  @override
  String get videoEditorSaveDraftTitle => 'Enregistrer votre brouillon ?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Conservez vos modifications pour plus tard, ou abandonnez-les et quittez l\'éditeur.';

  @override
  String get videoEditorSaveDraftButton => 'Enregistrer le brouillon';

  @override
  String get videoEditorDiscardChangesButton => 'Ignorer les modifications';

  @override
  String get videoEditorKeepEditingButton => 'Continuer la modification';

  @override
  String get videoEditorDeleteLayerDropZone => 'Zone de suppression de calque';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Relâchez pour supprimer le calque';

  @override
  String get videoEditorDoneLabel => 'Terminé';

  @override
  String get videoEditorPlayPauseSemanticLabel =>
      'Lire ou mettre en pause la vidéo';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Position de découpe invalide. Les deux clips doivent durer au moins $minDurationMs ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Enregistrer le clip sélectionné';

  @override
  String get videoEditorSaveClip => 'Enregistrer le clip';

  @override
  String get videoEditorClipSavedSuccess =>
      'Clip enregistré dans la bibliothèque';

  @override
  String get videoEditorClipSaveFailed => 'Échec de l\'enregistrement du clip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Sélecteur de couleur';

  @override
  String get videoEditorUndoSemanticLabel => 'Annuler';

  @override
  String get videoEditorRedoSemanticLabel => 'Rétablir';

  @override
  String get videoEditorTextColorSemanticLabel => 'Couleur du texte';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Alignement du texte';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Arrière-plan du texte';

  @override
  String get videoEditorTextDontWrap => 'Pas de retour à la ligne';

  @override
  String get videoEditorTextWrapAtEdges => 'Retour à la ligne aux bords';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Style du texte';

  @override
  String get videoEditorTextOutline => 'Contour';

  @override
  String get videoEditorTextOutlineThickness => 'Épaisseur du contour';

  @override
  String get videoEditorTextOutlineColor => 'Couleur du contour';

  @override
  String get videoEditorTextShadow => 'Ombre';

  @override
  String get videoEditorTextShadowStrength => 'Intensité de l\'ombre';

  @override
  String get videoEditorTextShadowColor => 'Couleur de l\'ombre';

  @override
  String get videoEditorTextLook => 'Effet';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Reflet';

  @override
  String get videoEditorTextLookHollow => 'Évidé';

  @override
  String get videoEditorTextLookChrome => 'Chrome';

  @override
  String get videoEditorTextLookBreathe => 'Respiration';

  @override
  String get videoEditorTextLookEclipse => 'Éclipse';

  @override
  String get videoEditorTextLookOnFire => 'En feu';

  @override
  String get videoEditorTextLookGold => 'Or';

  @override
  String get videoEditorTextLookFillUp => 'Remplissage';

  @override
  String get videoEditorTextLookDrip => 'Coulures';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Gelée';

  @override
  String get videoEditorTextLookZoomTrail => 'Traînée';

  @override
  String get videoEditorTextLookSnowedIn => 'Enneigé';

  @override
  String get videoEditorTextLookDancing => 'Danse';

  @override
  String get videoEditorTextLookScramble => 'Décodage';

  @override
  String get videoEditorTextLookLava => 'Lave';

  @override
  String get videoEditorTextLookCodeRain => 'Code';

  @override
  String get videoEditorTextLookSplitFlap => 'Volets';

  @override
  String get videoEditorTextLookEarthquake => 'Séisme';

  @override
  String get videoEditorTextLookShatter => 'Éclats';

  @override
  String get videoEditorTextLookCoinFlip => 'Pièce';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Suspendu';

  @override
  String get videoEditorTextLookRansomNote => 'Découpages';

  @override
  String get videoEditorTextLookMagnifier => 'Loupe';

  @override
  String get videoEditorTextLookLeopard => 'Léopard';

  @override
  String get videoEditorTextLookDiscoBall => 'Boule disco';

  @override
  String get videoEditorTextLookSprayPaint => 'Aérosol';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Culbute';

  @override
  String get videoEditorTextLookBlownAway => 'Envolé';

  @override
  String get videoEditorTextLookGooglyEyes => 'Yeux mobiles';

  @override
  String get videoEditorTextLookLittleLegs => 'Petites jambes';

  @override
  String get videoEditorTextLookRedacted => 'Caviardé';

  @override
  String get videoEditorTextLookClouds => 'Nuages';

  @override
  String get videoEditorTextLookWordTiles => 'Jeu de lettres';

  @override
  String get videoEditorTextLookSparkler => 'Cierge magique';

  @override
  String get videoEditorTextLookContourLines => 'Courbes de niveau';

  @override
  String get videoEditorTextLookSlotMachine => 'Machine à sous';

  @override
  String get videoEditorTextLookPopcorn => 'Pop-corn';

  @override
  String get videoEditorTextLookWhirlwind => 'Tourbillon';

  @override
  String get videoEditorTextLookParachutes => 'Parachutes';

  @override
  String get videoEditorTextLookStrength => 'Intensité de l\'effet';

  @override
  String get videoEditorTextLineHeight => 'Hauteur de ligne';

  @override
  String get videoEditorTextLetterSpacing => 'Espacement des lettres';

  @override
  String get videoEditorTextBold => 'Gras';

  @override
  String get videoEditorTextItalic => 'Italique';

  @override
  String get videoEditorTextUnderline => 'Souligné';

  @override
  String get videoEditorTextStrikethrough => 'Barré';

  @override
  String get videoEditorTextUppercase => 'Majuscules';

  @override
  String get videoEditorTextCurve => 'Courbure';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Épaisseur';

  @override
  String get videoEditorTextStrength => 'Intensité';

  @override
  String get videoEditorTextStyleInUse => 'Utilisé';

  @override
  String get videoEditorTextFillSolid => 'Uni';

  @override
  String get videoEditorTextFillGradient => 'Dégradé';

  @override
  String get videoEditorTextGradientPresets => 'Préréglages';

  @override
  String get videoEditorTextGradientColors => 'Couleurs';

  @override
  String get videoEditorTextGradientAddColor => 'Ajouter une couleur';

  @override
  String get videoEditorTextGradientRemoveColor =>
      'Supprimer la dernière couleur';

  @override
  String get videoEditorTextGradientSunset => 'Coucher de soleil';

  @override
  String get videoEditorTextGradientOcean => 'Océan';

  @override
  String get videoEditorTextGradientRainbow => 'Arc-en-ciel';

  @override
  String get videoEditorTextGradientMint => 'Menthe';

  @override
  String get videoEditorTextGradientCandy => 'Bonbon';

  @override
  String get videoEditorTextGradientAurora => 'Aurore';

  @override
  String get videoEditorTextGradientLeftToRight => 'De gauche à droite';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'D\'en haut à gauche vers en bas à droite';

  @override
  String get videoEditorTextGradientTopToBottom => 'De haut en bas';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'D\'en haut à droite vers en bas à gauche';

  @override
  String get videoEditorTextGradientRightToLeft => 'De droite à gauche';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'D\'en bas à droite vers en haut à gauche';

  @override
  String get videoEditorTextGradientBottomToTop => 'De bas en haut';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'D\'en bas à gauche vers en haut à droite';

  @override
  String get videoEditorFontSemanticLabel => 'Police';

  @override
  String get videoEditorFontCategorySans => 'Sans empattement';

  @override
  String get videoEditorFontCategoryHeadline => 'Titres';

  @override
  String get videoEditorFontCategoryScript => 'Manuscrite et calligraphique';

  @override
  String get videoEditorFontCategorySerif => 'Avec empattement';

  @override
  String get videoEditorFontCategoryEffect => 'Contour et effets';

  @override
  String get videoEditorFontCategoryMono => 'Mono et tech';

  @override
  String get videoEditorFontCategoryThemed => 'Thématiques';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Autres écritures';

  @override
  String get videoEditorStickerCategoryParty => 'Fête et musique';

  @override
  String get videoEditorStickerCategoryHands => 'Mains et visages';

  @override
  String get videoEditorStickerCategoryRetro => 'Rétro et tech';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport et voyages';

  @override
  String get videoEditorStickerCategorySigns => 'Panneaux';

  @override
  String get videoEditorStickerCategoryEveryday => 'Quotidien et beauté';

  @override
  String get videoEditorNoStickersFound => 'Aucun sticker trouvé';

  @override
  String get videoEditorNoStickersAvailable => 'Aucun sticker disponible';

  @override
  String get videoEditorFailedLoadStickers =>
      'Échec du chargement des stickers';

  @override
  String get videoEditorVoiceOverLabel => 'Voix off';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Enregistrement $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel =>
      'Enregistrer une voix off';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel =>
      'Démarrer l’enregistrement';

  @override
  String get videoEditorVoiceOverStopSemanticLabel =>
      'Arrêter l’enregistrement';

  @override
  String get videoEditorVoiceOverHint =>
      'Appuie pour enregistrer. Ajoute autant de prises que tu veux.';

  @override
  String get videoEditorCensorHint => 'Fais glisser sur ce que tu veux cacher.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enregistrements',
      one: '$count enregistrement',
      zero: 'Aucun enregistrement',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast =>
      'Supprimer le dernier enregistrement';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Accès au micro requis';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Autorise l’accès au micro pour enregistrer une voix off.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Ouvrir les réglages';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Enregistrement démarré';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Enregistrement sauvegardé';

  @override
  String get videoEditorVoiceOverTooLong =>
      'L\'enregistrement est plus long que votre vidéo';

  @override
  String get videoEditorPlaySemanticLabel => 'Lire';

  @override
  String get videoEditorPauseSemanticLabel => 'Pause';

  @override
  String get videoEditorVolumeSemanticLabel => 'Régler le volume';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Faites glisser pour ajuster';

  @override
  String get videoEditorDetachLabel => 'Détacher';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Détacher le clip sélectionné de la timeline';

  @override
  String get videoEditorDetachTitle => 'Détacher le clip';

  @override
  String get videoEditorDetachDescription =>
      'Le clip passe sur le canevas, où tu peux le placer où tu veux. Qu\'est-ce qui prend sa place sur la timeline ?';

  @override
  String get videoEditorDetachReplaceRemove => 'Rien';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Refermer le trou : tout ce qui suit commence plus tôt.';

  @override
  String get videoEditorDetachReplaceColor => 'Couleur';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Tient une couleur unie aussi longtemps que durait le clip.';

  @override
  String get videoEditorDetachReplaceImage => 'Photo';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Prends une photo pour tenir sa place.';

  @override
  String get videoEditorDetachedClipLabel => 'Clip détaché';

  @override
  String get videoEditorDetachProgressLabel => 'Détachement de votre clip…';

  @override
  String get videoEditorDetachFailed =>
      'Impossible de détacher ce clip. Ta timeline est inchangée.';

  @override
  String get videoEditorFreezeFrameLabel => 'Figer';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Figer l\'image sous la tête de lecture';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Figeage de l\'image…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Impossible de figer cette image. Ta timeline est inchangée.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Place la tête de lecture sur le clip sélectionné pour figer une image.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Impossible de charger cette photo.';

  @override
  String get videoEditorReattachLabel => 'Remettre';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Remettre le clip sélectionné dans la timeline';

  @override
  String get videoEditorBackdropLabel => 'Arrière-plan';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Changer l\'arrière-plan qui occupe cette place';

  @override
  String get videoEditorBackdropTitle => 'Changer l\'arrière-plan';

  @override
  String get videoEditorBackdropDescription =>
      'Cette place tient une image fixe aussi longtemps que durait le clip détaché. Qu\'est-ce qu\'elle doit montrer ?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Choisis une couleur unie, ou ajuste celle qui est là.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Prends une nouvelle photo pour tenir la place.';

  @override
  String get videoEditorBackdropProgressLabel =>
      'Changement de l\'arrière-plan…';

  @override
  String get videoEditorBackdropFailed =>
      'Impossible de changer cet arrière-plan. La place garde le précédent.';

  @override
  String get videoEditorChromaKeyLabel => 'Masque de couleur';

  @override
  String get videoEditorChromaKeyTitle => 'Masque de couleur';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Configurer un masque de couleur pour ce clip';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Annuler les modifications du masque de couleur';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel =>
      'Appliquer le masque de couleur';

  @override
  String get videoEditorOpacityLabel => 'Opacité';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Régler la transparence du calque sélectionné';

  @override
  String get videoEditorBlendLabel => 'Fusion';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Fusionner le calque sélectionné avec la vidéo en dessous';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Produit';

  @override
  String get videoEditorBlendModeScreen => 'Superposition';

  @override
  String get videoEditorBlendModeOverlay => 'Incrustation';

  @override
  String get videoEditorBlendModeSoftLight => 'Lumière tamisée';

  @override
  String get videoEditorBlendModeDarken => 'Obscurcir';

  @override
  String get videoEditorBlendModeLighten => 'Éclaircir';

  @override
  String get videoEditorBlendModeAdd => 'Addition';

  @override
  String get videoEditorBlendModeDifference => 'Différence';

  @override
  String get videoEditorShapeMaskLabel => 'Masque de forme';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Afficher l\'élément sélectionné dans une forme';

  @override
  String get videoEditorShapeMaskHint =>
      'Fais glisser pour déplacer la forme. Pince pour la redimensionner ou la faire pivoter, ou fais glisser une poignée pour l\'étirer.';

  @override
  String get videoEditorShapeMaskNone => 'Aucun';

  @override
  String get videoEditorShapeMaskCustom => 'Perso';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Touche pour placer des points autour de la zone.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Touche le premier point pour fermer la forme.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Fais glisser un point pour le déplacer. Fais glisser un petit rond pour ajouter un point.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Supprimer le point';

  @override
  String get videoEditorShapeMaskCircle => 'Cercle';

  @override
  String get videoEditorShapeMaskRectangle => 'Rectangle';

  @override
  String get videoEditorShapeMaskHeart => 'Cœur';

  @override
  String get videoEditorShapeMaskStar => 'Étoile';

  @override
  String get videoEditorShapeMaskTriangle => 'Triangle';

  @override
  String get videoEditorShapeMaskDiamond => 'Losange';

  @override
  String get videoEditorShapeMaskHexagon => 'Hexagone';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Bulle';

  @override
  String get videoEditorShapeMaskLinear => 'Linéaire';

  @override
  String get videoEditorShapeMaskInvert => 'Inverser';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Douceur';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Net';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Doux';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Coins';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Carrés';

  @override
  String get videoEditorShapeMaskCornersRound => 'Arrondis';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Ajoute une image clé, déplace la tête de lecture, puis rouvre le masque pour déplacer, redimensionner, faire pivoter ou adoucir la forme. Elle glisse d\'une image clé à l\'autre.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Modifier les images clés du masque de forme';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Arrière-plan';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Détection auto';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Vert';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Bleu';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Couleur à masquer';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Intensité';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Quelle part de la couleur masquée disparaît';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Contour adouci';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Adoucit la découpe pour que les cheveux ne soient pas crénelés';

  @override
  String get videoEditorChromaKeySpillLabel => 'Retirer la teinte';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Retire la teinte de la couleur masquée sur ton sujet';

  @override
  String get videoEditorChromaKeyFineTune => 'Réglages fins';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Remplacer par';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Rien';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Noir';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Couleur';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Photo';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Ce qu\'il y a derrière le clip apparaît à travers.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Tu veux changer de fond ? Une couleur vive ou un mur blanc éclairé de façon uniforme fait l\'affaire, tant qu\'il remplit tout le cadre et que tu ne portes pas la même couleur.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Pas de couleur unie sur les bords du cadre. Choisis plutôt la couleur à la main.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'La lecture du clip a pris trop de temps. Relance « Détection auto », ou choisis la couleur à la main.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Touche la couleur à retirer';

  @override
  String get videoEditorChromaKeyDetecting =>
      'Recherche de la couleur à retirer…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Choisir un clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Ta bibliothèque est vide. Enregistre d\'abord un clip, puis utilise-le comme fond.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Impossible de charger cette image.';

  @override
  String get videoEditorChromaKeyRemove => 'Retirer le masque de couleur';

  @override
  String get videoEditorChromaKeyFailed =>
      'Impossible d\'appliquer le masque de couleur. Ton clip est inchangé.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Impossible de retirer le masque de couleur. Ton clip est inchangé.';

  @override
  String get videoEditorChromaKeyApplying =>
      'Application du masque de couleur…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Cet appareil ne peut pas afficher l\'aperçu en direct. Tes réglages s\'appliquent quand même à l\'export.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Supprimer';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Supprimer l\'élément sélectionné';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Images par photo';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '$count image',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Images';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count images par photo';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Image stop-motion $position sur $total';
  }

  @override
  String get videoEditorEditLabel => 'Modifier';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Modifier l\'élément sélectionné';

  @override
  String get videoEditorDuplicateLabel => 'Dupliquer';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Dupliquer l\'élément sélectionné';

  @override
  String get videoEditorCombineLabel => 'Combiner';

  @override
  String get videoEditorSeparateLabel => 'Séparer';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Séparer le dessin en traits';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Combiner les dessins sélectionnés en un seul calque';

  @override
  String get videoEditorSplitLabel => 'Scinder';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Scinder le clip sélectionné';

  @override
  String get videoEditorExtractAudioLabel => 'Extraire l\'audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio du clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Extraire l\'audio du clip et couper le son de l\'original';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Impossible d\'extraire l\'audio : le clip n\'est pas disponible localement.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Impossible d\'extraire l\'audio. Veuillez réessayer.';

  @override
  String get videoEditorSpeedLabel => 'Vitesse';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Définir la vitesse de lecture du clip sélectionné';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Définir la vitesse de lecture du son sélectionné';

  @override
  String get videoEditorReverseLabel => 'Inverser';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Activer ou désactiver la lecture inversée du clip sélectionné';

  @override
  String get videoEditorReverseProgressLabel =>
      'Un instant, nous inversons votre clip';

  @override
  String get videoEditorTransformLabel => 'Transformer';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Rogner, pivoter ou retourner le clip sélectionné';

  @override
  String get videoEditorTransformProgressLabel =>
      'Un instant, nous transformons votre clip';

  @override
  String get videoEditorTransformFailed =>
      'Impossible de transformer le clip. Veuillez réessayer.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Transformation impossible : le clip n\'est pas disponible localement.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Rogner, faire pivoter ou retourner l\'image sélectionnée';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Un instant, on transforme ton image';

  @override
  String get videoEditorTransformFrameFailed =>
      'Impossible de transformer l\'image. Réessaie.';

  @override
  String get videoEditorTransformRotateLabel => 'Pivoter';

  @override
  String get videoEditorTransformFlipLabel => 'Retourner';

  @override
  String get videoEditorTransformResetLabel => 'Réinitialiser';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'Appliquer la transformation';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Annuler la transformation';

  @override
  String get videoEditorTransformPlayLabel => 'Lire';

  @override
  String get videoEditorTransformPauseLabel => 'Pause';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Impossible d\'inverser : le clip n\'est pas disponible localement.';

  @override
  String get videoEditorReverseFailed =>
      'Impossible d\'inverser le clip. Veuillez réessayer.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Activer ou désactiver le boomerang du clip sélectionné';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Transformer les clips sélectionnés en un boomerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Un instant, on prépare ton boomerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Un boomerang lit ta vidéo deux fois. Raccourcis-la d\'abord à $seconds s ou moins.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Impossible de créer un boomerang : le clip n\'est pas disponible localement.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Les images d\'origine ne sont plus là, ce clip reste donc un boomerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Impossible de créer le boomerang. Réessaie.';

  @override
  String get videoEditorStabilizeLabel => 'Stabiliser';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Activer ou désactiver la stabilisation du clip sélectionné';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Un instant, on stabilise ton clip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Zoome légèrement pour stabiliser le plan.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Un instant, on récupère l\'original';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Impossible de stabiliser : le clip n\'est pas disponible localement.';

  @override
  String get videoEditorStabilizeFailed =>
      'Impossible de stabiliser le clip. Réessaie.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Les images d\'origine ne sont plus là, ce clip reste donc stabilisé.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Impossible de désactiver la stabilisation. Réessaie.';

  @override
  String get videoEditorSpeedSheetTitle => 'Vitesse du clip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Vitesse du son';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Vitesse $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constante';

  @override
  String get videoEditorSpeedModeCurve => 'Courbe';

  @override
  String get videoEditorSpeedSmoothTitle => 'Ralenti fluide';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Fond les images pour que le ralenti coule. Les mouvements rapides peuvent laisser des fantômes.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Ralentis le clip sous 1× pour le lisser.';

  @override
  String get videoEditorSpeedCurveCustom => 'Personnalisée';

  @override
  String get videoEditorSpeedCurveMontage => 'Montage';

  @override
  String get videoEditorSpeedCurveHero => 'Héros';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Entrée rapide';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Sortie rapide';

  @override
  String get videoEditorSpeedCurveHint =>
      'Fais glisser un point vers le haut pour accélérer, vers le bas pour ralentir';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Point de vitesse $index sur $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Dure $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Fondu';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Définir le fondu d\'entrée et de sortie du son sélectionné';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Définir le fondu d\'entrée et de sortie de l\'effet sélectionné';

  @override
  String get videoEditorFadeSheetTitle => 'Fondu d\'entrée et de sortie';

  @override
  String get videoEditorFadeInLabel => 'Fondu d\'entrée';

  @override
  String get videoEditorFadeOutLabel => 'Fondu de sortie';

  @override
  String get videoEditorDuckingLabel => 'Atténuation';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Baisser le son sélectionné quand quelqu\'un parle';

  @override
  String get videoEditorFitClipsLabel => 'Ajuster les clips';

  @override
  String get videoEditorFitClipsSemanticLabel => 'Ajuster les clips à ce son';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Détacher les clips de ce son';

  @override
  String get videoEditorClipsFitToSound =>
      'Les clips sont calés sur le son. Si tu en ajustes un, les autres s\'adaptent.';

  @override
  String get videoEditorClipsUnlockedFromSound => 'Clips détachés du son.';

  @override
  String get videoEditorClipsCannotFitSound => 'Trop de clips pour ce son.';

  @override
  String get videoEditorSoundLockedSemanticLabel => 'Clips liés à ce son';

  @override
  String get videoEditorDuckingSheetTitle => 'Place aux voix';

  @override
  String get videoEditorDuckingSwitchLabel => 'Baisser quand quelqu\'un parle';

  @override
  String get videoEditorDuckingDescription =>
      'Baisse dès que la voix off parle, puis remonte.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Enregistre une voix off et ce son baissera dès que tu parles.';

  @override
  String get videoEditorDuckingStrengthLabel => 'De combien baisser';

  @override
  String get videoEditorVoiceEffectLabel => 'Voix';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Ajouter un effet de voix au son sélectionné';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Effets de voix';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Hélium';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Grave';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Écho';

  @override
  String get videoEditorVoiceEffectReverb => 'Réverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Téléphone';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Mégaphone';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Sous l\'eau';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Hauteur';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Comme à l\'enregistrement';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Aiguë et couinante';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Grave et puissante';

  @override
  String get videoEditorVoiceEffectRobotDescription =>
      'Monocorde et métallique';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Rebondit encore et encore';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Résonne comme dans une grande salle';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Fine, comme dans un vieux téléphone';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription =>
      'Forte et grésillante';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Étouffée et ondulante';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Lente, grave et rêveuse';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Moins de bruit';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Retire le souffle, les ventilateurs et le bruit de la pièce';

  @override
  String get videoEditorVoiceEffectApplying =>
      'Application de l\'effet de voix';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Impossible de changer la voix. Réessaie.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Modifier les graves, médiums et aigus du clip sélectionné';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Modifier les graves, médiums et aigus du son sélectionné';

  @override
  String get videoEditorEqualizerSheetTitle => 'Égaliseur';

  @override
  String get videoEditorEqualizerVoice => 'Voix claire';

  @override
  String get videoEditorEqualizerBassy => 'Plus de basses';

  @override
  String get videoEditorEqualizerBright => 'Plus brillant';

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
      'Faites glisser un point vers le haut ou le bas';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Baisser $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Augmenter $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transition';

  @override
  String get videoEditorTransitionNone => 'Aucune';

  @override
  String get videoEditorTransitionDissolve => 'Fondu enchaîné';

  @override
  String get videoEditorTransitionFadeToBlack => 'Fondu au noir';

  @override
  String get videoEditorTransitionFadeToWhite => 'Fondu au blanc';

  @override
  String get videoEditorTransitionSlide => 'Glissement';

  @override
  String get videoEditorTransitionPush => 'Poussée';

  @override
  String get videoEditorTransitionWipe => 'Balayage';

  @override
  String get videoEditorTransitionZoomIn => 'Zoom avant';

  @override
  String get videoEditorTransitionZoomOut => 'Zoom arrière';

  @override
  String get videoEditorTransitionSpin => 'Rotation';

  @override
  String get videoEditorTransitionWhipPan => 'Panoramique filé';

  @override
  String get videoEditorTransitionBlur => 'Flou';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Flash';

  @override
  String get videoEditorTransitionIris => 'Iris';

  @override
  String get videoEditorTransitionStretch => 'Étirement';

  @override
  String get videoEditorTransitionLightLeak => 'Fuite de lumière';

  @override
  String get videoEditorTransitionClockWipe => 'Balayage d\'horloge';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Balayage diagonal';

  @override
  String get videoEditorTransitionFlip => 'Retournement';

  @override
  String get videoEditorTransitionCube => 'Cube';

  @override
  String get videoEditorTransitionInk => 'Encre';

  @override
  String get videoEditorTransitionGlass => 'Verre brisé';

  @override
  String get videoEditorTransitionWave => 'Onde d\'eau';

  @override
  String get videoEditorTransitionSmoke => 'Fumée';

  @override
  String get videoEditorTransitionButtonSemanticLabel =>
      'Modifier la transition';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Transition en boucle';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Modifier la transition en boucle';

  @override
  String get videoEditorTransitionDuration => 'Durée';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Raccourcie pour ne pas chevaucher la transition voisine.';

  @override
  String get videoEditorTransitionCurve => 'Courbe';

  @override
  String get videoEditorTransitionDirection => 'Direction';

  @override
  String get videoEditorTransitionDirectionLeft => 'Gauche';

  @override
  String get videoEditorTransitionDirectionRight => 'Droite';

  @override
  String get videoEditorTransitionDirectionUp => 'Haut';

  @override
  String get videoEditorTransitionDirectionDown => 'Bas';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'En haut à gauche';

  @override
  String get videoEditorTransitionDirectionUpRight => 'En haut à droite';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'En bas à gauche';

  @override
  String get videoEditorTransitionDirectionDownRight => 'En bas à droite';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Courbe d\'animation $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animation';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Modifier l\'animation du calque';

  @override
  String get videoEditorKeyframeAdd => 'Ajouter une image clé';

  @override
  String get videoEditorKeyframeRemove => 'Supprimer l\'image clé';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Aller à l\'image clé à $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Images clés';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Modifier les images clés du calque';

  @override
  String get videoEditorKeyframesHint =>
      'Ajoute une image clé, déplace la tête de lecture, puis déplace, redimensionne ou fais pivoter le calque. Il glisse d\'une image clé à l\'autre.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Ajoute une image clé, déplace la tête de lecture, puis fais glisser, zoome ou fais pivoter la vidéo. Elle glisse d\'une image clé à l\'autre.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Déplacer, zoomer et faire pivoter le clip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Tête de lecture dans le clip';

  @override
  String get videoEditorTrackLabel => 'Suivi';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Faire suivre au calque un élément en mouvement';

  @override
  String get videoEditorTrackRegionHint => 'Cadre ce que ceci doit suivre';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Redimensionner le cadre';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Lancer le suivi';

  @override
  String get videoEditorTrackProgressLabel => 'Suivi à travers le clip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Le suivi ne fonctionne pas sur ce clip.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Impossible de suivre ça. Cadre quelque chose de plus détaillé.';

  @override
  String get videoEditorTrackFailed =>
      'Le suivi n\'a pas fonctionné. Réessaie.';

  @override
  String get videoEditorTrackLostPartway =>
      'Perdu de vue en cours de route. Le calque reste immobile à partir de là.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Faire suivre à l\'effet un élément en mouvement';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Perdu de vue en cours de route. L\'effet reste immobile à partir de là.';

  @override
  String get videoEditorEffectFollowsFramed => 'Suit ce que tu as cadré';

  @override
  String get videoEditorEffectStopFollowing => 'Arrêter le suivi';

  @override
  String get videoEditorLoopLabel => 'Aligner la boucle';

  @override
  String get videoEditorLoopSemanticLabel => 'Aligner la boucle';

  @override
  String get videoEditorLoopAlreadySmooth => 'Ça boucle déjà en douceur.';

  @override
  String get videoEditorLoopFailed =>
      'Impossible de vérifier la boucle. Réessaie.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Impossible d’aligner cette boucle';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Aligner la boucle fait correspondre la fin de ta vidéo à son début, pour qu’elle se répète sans saut visible.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Ici, la dernière image est trop différente de la première. Ça marche mieux quand la vidéo finit comme elle a commencé.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Il faut des clips vidéo simples, sans transitions, courbes de vitesse, masques, images clés, photos ni stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Ça marche seulement avec des vidéos de $seconds secondes maximum.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Ta dernière modification est encore en cours de traitement. Réessaie dans un instant.';

  @override
  String get videoEditorKeyframeEffect => 'Effet';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Mouvement de l\'image clé $from à $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Entrée';

  @override
  String get videoEditorLayerAnimationLeave => 'Sortie';

  @override
  String get videoEditorLayerAnimationFade => 'Fondu';

  @override
  String get videoEditorLayerAnimationScale => 'Échelle';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Échelle depuis';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Boucle';

  @override
  String get videoEditorLayerAnimationWiggle => 'Balancement';

  @override
  String get videoEditorLayerAnimationBounce => 'Rebond';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Machine à écrire';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Mot à mot';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Trait par trait';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulsation';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Réduire à';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Inclinaison';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Hauteur';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Sur le côté';

  @override
  String get videoEditorLayerAnimationFlipOver => 'De haut en bas';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Point personnalisé';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Touche la vidéo là où le glissement doit commencer';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Touche la vidéo là où le glissement doit finir';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Terminer l\'édition de la timeline';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Lire l\'aperçu';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel =>
      'Mettre l\'aperçu en pause';

  @override
  String get videoEditorAudioUntitledSound => 'Son sans titre';

  @override
  String get videoEditorAudioUseSound => 'Utiliser';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Ouvrir les détails du son';

  @override
  String get videoEditorAudioFileMissing =>
      'Fichier audio absent de cet appareil';

  @override
  String get videoEditorAudioUntitled => 'Sans titre';

  @override
  String get videoEditorAudioAddAudio => 'Ajouter de l\'audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Aucun son disponible';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Les sons apparaîtront ici lorsque des créateurs partageront de l\'audio';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Échec du chargement des sons';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Sélectionne le segment audio de ta vidéo';

  @override
  String get videoEditorAudioSnapToBeat => 'Caler sur le rythme';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temps',
      many: '$count temps',
      one: '$count temps',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Durée de la boucle';

  @override
  String get videoEditorAudioCategoryCommunity => 'Communauté';

  @override
  String get videoEditorAudioCategoryMySounds => 'Mes sons';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Effets';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Outil gomme';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Outil marqueur';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Outil crayon';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Outil néon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Outil arc-en-ciel';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Outil calligraphie';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Vidéo';

  @override
  String get videoEditorFeedPreviewContent =>
      'Évitez de placer du contenu derrière ces zones.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originaux';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Nous n’avons pas pu télécharger l’animation de $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Nous n’avons pas pu télécharger un effet de cette vidéo. L’aperçu se lit sans lui.';

  @override
  String get videoEditorLookBlocked =>
      'Un effet de cette vidéo n’est plus disponible et ne s’affiche plus.';

  @override
  String get videoEditorEffectUnsupported =>
      'Un effet de cette vidéo ne fonctionne pas sur cet appareil et ne s’affiche pas.';

  @override
  String get videoEditorStickersStill => 'Fixes';

  @override
  String get videoEditorStickersAnimated => 'Animés';

  @override
  String get videoEditorStickersModeSemanticLabel => 'Stickers fixes ou animés';

  @override
  String get videoEditorStickerSearchHint => 'Rechercher des stickers...';

  @override
  String get videoEditorInfoStickersTitle => 'Infos';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Mention';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Son';

  @override
  String get videoEditorSocialStickerMentionSample => 'tonpseudo';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Choisir quelqu\'un';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'La personne est mentionnée dans ta publication et reçoit une notification.';

  @override
  String get videoEditorSocialStickerCrew => 'Crew';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first et $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count autres',
      many: '+$count autres',
      one: '+$count autre',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Léa';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Hugo';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Ajouter quelqu\'un';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Retirer $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Faire glisser pour réordonner $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Ajoute au moins deux personnes.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Un sticker ne peut pas accueillir plus de monde.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Chaque personne est mentionnée dans ta publication et reçoit une notification.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Écris un hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Ajouté aussi aux hashtags de ta publication.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Une ligne des paroles (facultatif)';

  @override
  String get videoEditorSocialStickerLink => 'Lien';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Adresse web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Titre (facultatif)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'L\'adresse est ajoutée à ta publication.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Ce n\'est pas encore une adresse web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Toutes mes recettes';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Titre';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Choisis une de tes listes publiques. En touchant le sticker, on l\'ouvre.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Pas encore de liste publique. Les listes que tu rends publiques sur ton profil apparaissent ici.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Les autres ne voient pas tes listes privées. Rends-en une publique sur ton profil pour la choisir ici.';

  @override
  String get videoEditorSocialStickerChallenge => 'Défi';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'En le touchant, on ouvre le défi et on peut y participer.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interactifs';

  @override
  String get videoEditorSocialStickerCountdown => 'Compte à rebours';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Été';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Tu comptes à rebours jusqu\'à quoi ?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Les spectateurs voient le temps restant et peuvent mettre un rappel.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Ce moment est passé. Choisis-en un nouveau.';

  @override
  String get videoEditorSocialStickerRsvp => 'Je viens';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Session skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint =>
      'Qu\'est-ce qui se passe ?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Les spectateurs peuvent dire qu\'ils viennent et recevoir un rappel au début.';

  @override
  String get videoEditorSocialStickerReply => 'Réponse';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'En le touchant, on voit à quoi tu réponds.';

  @override
  String get videoEditorSocialStickerPoll => 'Sondage';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Curseur';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Lequel ?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Oui';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Non';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine a été lancé en…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Tu as faim à quel point ?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Pose une question';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Réponse $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Retirer la réponse $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Marquer la réponse $number comme bonne';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Ajouter une réponse';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Les spectateurs voient les résultats après avoir voté. Les votes sont publics.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Coche la bonne réponse. Les spectateurs la voient après avoir répondu.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Les spectateurs font glisser l\'emoji pour répondre et voient où il atterrit en moyenne.';

  @override
  String get videoEditorSocialStickerQuestion => 'Question';

  @override
  String get videoEditorSocialStickerAddYours => 'À ton tour';

  @override
  String get videoEditorSocialStickerReplies => 'Réponses';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Pose-moi tes questions';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Montre ton setup de bureau';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Réponds en vidéo';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Ta question';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Qu\'est-ce que les gens doivent montrer ?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Titre';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Les réponses t\'arrivent en messages privés.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Pour répondre, on publie sa propre vidéo. Chaque réponse reçoit ce hashtag et renvoie vers ta vidéo.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Montre qui a répondu à cette vidéo par une vidéo. En le touchant, on regarde les réponses.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Qui peut répondre';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Tout le monde';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Proches';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Moi uniquement';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Seules les personnes que tu suis peuvent participer. Les autres voient le sticker dès que quelqu\'un l\'a fait.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Le sticker n\'affiche que les réponses vidéo des personnes que tu suis. Les autres le voient dès que l\'une d\'elles a répondu.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Il n\'y a que toi qui peux participer. Personne d\'autre ne voit le sticker avant que tu l\'aies fait.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Le sticker n\'affiche que tes propres réponses vidéo. Personne d\'autre ne le voit avant que tu aies répondu.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Ce sticker reste dans ce cadre pour qu\'on puisse le toucher';

  @override
  String get videoEditorSocialStickerSoundNote => 'Note';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Vinyle';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Cassette';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Égaliseur';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Lecteur';

  @override
  String get videoEditorInfoStickerTime => 'Heure';

  @override
  String get videoEditorInfoStickerDate => 'Date';

  @override
  String get videoEditorInfoStickerLocation => 'Lieu';

  @override
  String get videoEditorInfoStickerWeather => 'Météo';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitude';

  @override
  String get videoEditorInfoStickerBattery => 'Batterie';

  @override
  String get videoEditorInfoStickerStyleLight => 'Clair';

  @override
  String get videoEditorInfoStickerStyleDark => 'Sombre';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Vert';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Contour';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Numérique';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analogique';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Verre';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Jaune';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Néon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Sobre';

  @override
  String get videoEditorInfoStickerChangePlace => 'Changer de lieu';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'La recherche de lieux n\'est pas disponible sur cet appareil.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Enregistrement · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Maintenant · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Aujourd\'hui · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Compteur de jours';

  @override
  String get videoEditorInfoStickerSun => 'Soleil';

  @override
  String get videoEditorInfoStickerMoon => 'Lune';

  @override
  String get videoEditorInfoStickerRecTimer => 'Minuteur REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Pellicule';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Caméscope';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Jour $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Jour $day sur $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Jour';

  @override
  String get videoEditorInfoStickerDayTotalLabel =>
      'Nombre de jours (facultatif)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Épingle';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Drapeau';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globe';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Carte';

  @override
  String get videoEditorInfoStickerMoonNew => 'Nouvelle lune';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Premier croissant';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Premier quartier';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Gibbeuse croissante';

  @override
  String get videoEditorInfoStickerMoonFull => 'Pleine lune';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Gibbeuse décroissante';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Dernier quartier';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Dernier croissant';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Cherche une ville ou un lieu';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Aucun lieu trouvé';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'La recherche de lieux a échoué. Réessaie.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Seul le nom du lieu apparaît dans ta vidéo, jamais ta position exacte.';

  @override
  String get videoEditorInfoStickerLoading => 'Chargement…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Impossible de charger. Réessaie.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Données de MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Il n\'y a pas de météo pour les vidéos plus anciennes, voici donc la météo actuelle.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Ensoleillé';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Nuit claire';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy =>
      'Partiellement nuageux';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Nuageux';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Brouillard';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Pluie';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Averses';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Neige';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Orage';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Les heures sont dans le fuseau horaire de ton téléphone.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Température';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unité';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Niveau de batterie';

  @override
  String get videoEditorInfoStickerAdd => 'Ajouter le sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Sélectionner une police';

  @override
  String get videoEditorFontUnknown => 'Inconnue';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'La tête de lecture doit se trouver dans le clip sélectionné pour pouvoir le scinder.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Rogner le début';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Rogner la fin';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Faites glisser les poignées pour ajuster la durée du clip';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Déplacement du clip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index sur $total, $duration secondes';
  }

  @override
  String get videoEditorTimelineClipReorderHint => 'Appui long pour déplacer';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Déplacer vers la gauche';

  @override
  String get videoEditorTimelineClipMoveRight => 'Déplacer vers la droite';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index sur $total, sélectionné';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index sur $total, non sélectionné';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Sélectionner';

  @override
  String get videoEditorMultiSelectSemanticLabel =>
      'Sélectionner plusieurs clips';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Terminer la sélection';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips sélectionnés',
      one: '$count clip sélectionné',
      zero: 'Aucun clip sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Terminer la sélection des dessins';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Supprimer les dessins sélectionnés';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dessins sélectionnés',
      one: '$count dessin sélectionné',
      zero: 'Aucun dessin sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Terminer la sélection des stickers';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Supprimer les stickers sélectionnés';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers sélectionnés',
      many: '$count de stickers sélectionnés',
      one: '$count sticker sélectionné',
      zero: 'Aucun sticker sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Combiner les stickers sélectionnés en un seul calque';

  @override
  String get videoEditorCopyStyleLabel => 'Copier le style';

  @override
  String get videoEditorPasteStyleLabel => 'Coller le style';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Copier le style de ce clip';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Copier le style de ce calque';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Coller le style copié sur ce clip';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Coller le style copié sur ce calque';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Coller le style copié sur les clips sélectionnés';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Coller le style copié sur les calques sélectionnés';

  @override
  String get videoEditorStyleCopied => 'Style copié';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Impossible de coller le masque de couleur sur $count clips. Le reste du style est appliqué.',
      many:
          'Impossible de coller le masque de couleur sur $count de clips. Le reste du style est appliqué.',
      one:
          'Impossible de coller le masque de couleur sur $count clip. Le reste du style est appliqué.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count calques sélectionnés',
      many: '$count de calques sélectionnés',
      one: '$count calque sélectionné',
      zero: 'Aucun calque sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Supprimer les calques sélectionnés';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Terminer la sélection des calques';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Sélectionner plusieurs calques';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers',
      many: '$count de stickers',
      one: '$count sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Fusionner';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Fusionner les clips sélectionnés';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Supprimer les clips sélectionnés';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Supprimer les images sélectionnées';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Inverser les images sélectionnées';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Dupliquer les images sélectionnées';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Ta vidéo doit durer au moins ${seconds}s — capture encore quelques images.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Un instant, nous fusionnons vos clips';

  @override
  String get videoEditorMergeFailed =>
      'Impossible de fusionner les clips. Veuillez réessayer.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Un instant, on transforme tes images en clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Impossible de transformer ces images en clip. Ta timeline est inchangée.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Un instant, on transforme ton clip en images';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Impossible de transformer ce clip en images. Ta timeline est inchangée.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Impossible de retrouver ces images. Ta timeline est inchangée.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Appui long pour glisser';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Timeline vidéo';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, sélectionnée';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Fermer le sélecteur de couleur';

  @override
  String get videoEditorPickColorTitle => 'Choisir une couleur';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Confirmer la couleur';

  @override
  String get videoEditorEyedropperSemanticLabel =>
      'Choisir une couleur dans la vidéo';

  @override
  String get videoEditorEyedropperHint =>
      'Touche et fais glisser pour choisir une couleur';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Arrêter de choisir une couleur';

  @override
  String get videoEditorHueSemanticLabel => 'Teinte';

  @override
  String get videoEditorLevelSemanticLabel => 'Niveau';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Taille du pinceau';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Réglages de l\'animation';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animation';

  @override
  String get videoEditorDrawFrameModeLabel => 'Dessiner image par image';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Chaque dessin s\'affiche un instant, puis le suivant prend le relais, comme dans un flip book.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Durée de l\'image';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Jusqu\'à la fin';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Afficher les images précédentes';

  @override
  String get videoEditorDrawOnionSkinOff => 'Désactivé';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting : $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Image $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Image $current sur $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Image précédente';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Image suivante';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Fermer les détails de la publication';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Fermer la fenêtre d\'aide';

  @override
  String get videoMetadataGotItButton => 'Compris !';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Limite de 64 Ko atteinte. Supprimez du contenu pour continuer.';

  @override
  String get videoMetadataExpirationLabel => 'Expiration';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Sélectionner la durée d\'expiration';

  @override
  String get videoMetadataScheduleLabel => 'Heure de publication';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Choisir l’heure de publication';

  @override
  String get videoMetadataScheduleNow => 'Maintenant';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Ce soir à $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Demain à $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime =>
      'Choisir une date et une heure';

  @override
  String get videoMetadataSchedulePickerTitle => 'Quand est-ce que ça part  ?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Laisse au moins $minutes minutes.',
      one: 'Laisse au moins $minutes minute.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'C’est à plus de $days jours. Choisis plus tôt.',
      one: 'C’est à plus d’un jour. Choisis plus tôt.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Programmer';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Programme cette vidéo pour $time';
  }

  @override
  String get videoAudienceLabel => 'Audience';

  @override
  String get videoAudienceEveryone => 'Tout le monde';

  @override
  String get videoAudienceOnlyMe => 'Moi uniquement';

  @override
  String get videoAudienceLocalHelp =>
      'Enregistré dans les brouillons sur cet appareil uniquement. Choisis « Tout le monde » pour publier.';

  @override
  String get videoAudiencePrivateHelp =>
      'La vidéo est mise en ligne, mais tu es la seule personne à la voir sur Divine. Tu pourras la rendre publique plus tard.';

  @override
  String get privateVideoUploaded =>
      'Ta vidéo est en ligne, et tu es la seule personne à la voir. Sur ton profil, un cadenas la signale.';

  @override
  String get privateVideoHideTitle => 'Rendre cette vidéo privée ?';

  @override
  String get privateVideoHideMessage =>
      'Elle disparaît des feeds, de la recherche et de ton profil public sur Divine. Les J\'aime, commentaires et loops sont conservés et reviennent si tu la rends à nouveau publique. Les copies en dehors de Divine, ou celles que des gens ont enregistrées, peuvent rester en ligne.';

  @override
  String get privateVideoHideConfirm => 'Rendre privée';

  @override
  String get privateVideoHidden =>
      'Sur Divine, tu es maintenant la seule personne à voir cette vidéo. Sur ton profil, un cadenas la signale.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'La vidéo est masquée sur Divine, mais son fichier s\'ouvre encore avec le lien direct.';

  @override
  String get privateVideoFileOpenTitle =>
      'Le fichier de la vidéo est encore accessible';

  @override
  String get privateVideoFileOpenMessage =>
      'La publication est masquée, mais le fichier peut encore être lu avec le lien direct.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Cette vidéo n\'est peut-être pas entièrement masquée';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'D\'autres personnes peuvent peut-être encore la voir ou ouvrir son fichier avec le lien direct. Si réessayer ne suffit pas, attends quelques minutes.';

  @override
  String get privateVideoChangeFailed =>
      'Impossible de changer qui peut voir cette vidéo. Réessaie.';

  @override
  String get privateVideoLimitReached =>
      'Tu as atteint la limite de vidéos privées. Rends-en d\'abord une publique.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine n\'a pas cette vidéo, elle ne peut donc pas être masquée. Si tu viens de la publier, réessaie dans quelques minutes.';

  @override
  String get privateVideoShowTitle => 'Rendre cette vidéo publique ?';

  @override
  String get privateVideoShowMessage =>
      'Tout le monde peut la revoir, avec ses J\'aime, commentaires et loops. Il peut falloir jusqu\'à 10 minutes pour qu\'elle apparaisse partout.';

  @override
  String get privateVideoPostMessage =>
      'Elle sera publiée maintenant, et tout le monde pourra la voir.';

  @override
  String get privateVideoShowConfirm => 'Rendre publique';

  @override
  String get privateVideoPublicAgain =>
      'Ta vidéo est à nouveau publique. Il peut falloir jusqu\'à 10 minutes pour qu\'elle apparaisse partout.';

  @override
  String get privateVideoNotice =>
      'Sur Divine, tu es la seule personne à voir cette vidéo.';

  @override
  String get privateVideoNotFound =>
      'Cette vidéo ne fait pas partie de tes vidéos privées.';

  @override
  String get profilePrivateLabel => 'Privée';

  @override
  String get profilePrivateLoadFailed =>
      'Impossible de charger tes vidéos privées';

  @override
  String get videoMetadataTitleLabel => 'Titre';

  @override
  String get videoMetadataDescriptionLabel => 'Description';

  @override
  String get videoMetadataTagsLabel => 'Tags';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Supprimer le tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Avertissement de contenu';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Sélectionner des avertissements de contenu';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Sélectionnez tout ce qui s\'applique à votre contenu';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Reste activé : ta vidéo a un effet clignotant';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Reste activé : ta vidéo clignote rapidement';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Vérification des clignotements de ta vidéo…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Reste activé : impossible de vérifier ta vidéo';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'On a ajouté un avertissement de lumières clignotantes';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Ta vidéo clignote assez vite pour affecter les personnes sensibles à la lumière clignotante.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Permets aux autres de sauvegarder et réutiliser l\'audio de cette vidéo.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Autoriser les autres à utiliser cette vidéo';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Elle peut être ajoutée à leurs clips et publiée, avec ton nom en crédit.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'La licence de ce son n\'autorise pas la réutilisation.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Ta vidéo est en ligne, mais le son n\'a pas été publié. Modifie la vidéo pour le partager.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Collaborateurs';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Ajouter un collaborateur';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Abonnés mutuels';

  @override
  String get videoMetadataInspiredByLabel => 'Inspiré par';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Définir inspiré par';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Ce créateur ne peut pas être référencé.';

  @override
  String get videoMetadataPostDetailsTitle => 'Détails de la publication';

  @override
  String get videoMetadataSavedToLibrarySnackbar =>
      'Enregistré dans la bibliothèque';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Échec de l\'enregistrement';

  @override
  String get videoMetadataGoToLibraryButton => 'Aller à la bibliothèque';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Bouton enregistrer pour plus tard';

  @override
  String get videoMetadataSavingVideoHint => 'Enregistrement de la vidéo...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Enregistrer la vidéo dans les brouillons et $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Enregistrer la vidéo dans les brouillons. Pas encore de vidéo rendue, donc aucune copie n\'est ajoutée à $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Enregistrer pour plus tard';

  @override
  String get videoMetadataPostSemanticLabel => 'Bouton publier';

  @override
  String get videoMetadataPublishVideoHint => 'Publier la vidéo dans le fil';

  @override
  String get videoMetadataPostingVideoHint => 'Préparation de ta vidéo';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Partager aussi dans mon fil';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Désactivé, cette vidéo reste seulement dans le fil de commentaires.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Remplissez le formulaire pour activer';

  @override
  String get videoMetadataPostButton => 'Publier';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Ouvrir l\'écran d\'aperçu de la publication';

  @override
  String get videoMetadataShareTitle => 'Partager';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Détails de la vidéo';

  @override
  String get videoMetadataClassicDoneButton => 'Terminé';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Lire l\'aperçu';

  @override
  String get videoMetadataPausePreviewSemanticLabel =>
      'Mettre l\'aperçu en pause';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Fermer l\'aperçu vidéo';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Supprimer';

  @override
  String get fullscreenFeedRemovedMessage => 'Vidéo supprimée';

  @override
  String get fullscreenFeedEmptyMessage => 'Il n’y a plus rien à lire ici';

  @override
  String get settingsBadgesTitle => 'Insignes';

  @override
  String get settingsBadgesSubtitle =>
      'Accepte les récompenses et vérifie le statut des badges délivrés.';

  @override
  String get badgesTitle => 'Insignes';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Suivre la communauté';

  @override
  String get badgeSubscribedAction => 'Communauté suivie';

  @override
  String get badgeAcceptedHoldersTitle => 'Les membres de cette communauté';

  @override
  String get badgeSubscriptionLoadError =>
      'Impossible de charger tes abonnements aux badges. Réessaie.';

  @override
  String get badgesLoadError => 'Impossible de charger les badges';

  @override
  String get badgesUpdateError => 'Impossible de mettre à jour le badge';

  @override
  String get badgesAwardedEmptyTitle =>
      'Aucune récompense de badge pour l\'instant';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Quand quelqu\'un te décerne un badge Nostr, il atterrira ici.';

  @override
  String get badgesStatusAccepted => 'Accepté';

  @override
  String get badgesStatusNotAccepted => 'Non accepté';

  @override
  String get badgesActionRemove => 'Retirer';

  @override
  String get badgesActionAccept => 'Accepter';

  @override
  String get badgesActionReject => 'Refuser';

  @override
  String get badgesIssuedEmptyTitle => 'Aucun badge délivré pour l\'instant';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Les badges que tu délivres afficheront leur statut d\'acceptation ici.';

  @override
  String get badgesIssuedNoRecipients =>
      'Aucun destinataire trouvé pour cette récompense.';

  @override
  String get badgesRecipientAcceptedStatus => 'Accepté par le destinataire';

  @override
  String get badgesRecipientWaitingStatus => 'En attente du destinataire';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Masqués ($count)',
      one: 'Masqué ($count)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Restaurer';

  @override
  String get badgesHiddenSnackbar => 'Badge masqué';

  @override
  String get badgesHiddenSnackbarUndo => 'Annuler';

  @override
  String get badgesTabAwarded => 'Reçus';

  @override
  String get badgesTabCreated => 'Créés';

  @override
  String get badgesTabIssued => 'Décernés';

  @override
  String get badgesCreateAction => 'Nouveau badge';

  @override
  String get badgesCreatedEmptyTitle => 'Aucun badge créé';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Crées-en un et offre-le à quelqu\'un qui le mérite.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Décerné à $count personnes',
      one: 'Décerné à $count personne',
      zero: 'Pas encore décerné',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Nouveau badge';

  @override
  String get badgeEditorEditTitle => 'Modifier le badge';

  @override
  String get badgeEditorNameLabel => 'Nom';

  @override
  String get badgeEditorNameHint => 'Voleur de scène';

  @override
  String get badgeEditorIdentifierLabel => 'Identifiant';

  @override
  String get badgeEditorIdentifierHelp =>
      'Il fait partie de l\'adresse du badge : il ne bouge plus une fois le badge créé.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Tu as déjà un badge avec cet identifiant. Modifie plutôt celui-là : publier ici le remplacerait.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Chaque badge a besoin d\'un identifiant : saisis-en un si le nom ne l\'a pas rempli.';

  @override
  String get badgeEditorDescriptionLabel => 'Description';

  @override
  String get badgeEditorDescriptionHint =>
      'Pour celle ou celui qui vole la vedette en une seule boucle.';

  @override
  String get badgeEditorArtworkLabel => 'Visuel';

  @override
  String get badgeEditorArtworkAdd => 'Ajouter un visuel';

  @override
  String get badgeEditorArtworkReplace => 'Remplacer';

  @override
  String get badgeEditorArtworkError => 'Impossible d\'envoyer cette image';

  @override
  String get badgeEditorArtworkRequired =>
      'Chaque badge a besoin d\'un visuel.';

  @override
  String get badgeEditorArtworkRemove => 'Retirer le visuel';

  @override
  String get badgeEditorArtworkSheetTitle => 'Visuel du badge';

  @override
  String get badgeDetailDeleteAction => 'Supprimer le badge';

  @override
  String get badgeDetailDeleteTitle => 'Supprimer ce badge ?';

  @override
  String get badgeDetailDeleteBody =>
      'Cela demande aux relais de retirer le badge et toutes les attributions que tu as faites. Les relais peuvent refuser, et celles et ceux qui l\'ont épinglé le gardent sur leur profil jusqu\'à ce qu\'ils l\'enlèvent.';

  @override
  String get badgeDetailDeleteConfirm => 'Supprimer';

  @override
  String get badgeEditorSaveAction => 'Publier le badge';

  @override
  String get badgeEditorSaveError => 'Impossible de publier le badge';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays n\'ont pas répondu, donc publier pourrait remplacer un badge qu\'on ne voit pas. Rien n\'a été publié. Réessaie ou retire ces relays.',
      many:
          '$relays n\'ont pas répondu, donc publier pourrait remplacer un badge qu\'on ne voit pas. Rien n\'a été publié. Réessaie ou retire ces relays.',
      one:
          '$relays n\'a pas répondu, donc publier pourrait remplacer un badge qu\'on ne voit pas. Rien n\'a été publié. Réessaie ou retire ce relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Le relay de Divine n\'a pas répondu, donc publier pourrait remplacer un badge qu\'on ne voit pas. Rien n\'a été publié. Réessaie dans un instant.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'On n\'a pu joindre aucun de tes relays, donc rien n\'a été publié. Vérifie ta connexion et réessaie.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Ce badge n\'est plus sur tes relays, donc il n\'y a rien à mettre à jour. Il a peut-être été supprimé dans une autre app.';

  @override
  String get relaysManageAction => 'Gérer les relays';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays n\'ont pas répondu, donc rien n\'a été modifié. Réessaie ou retire ces relays.',
      many:
          '$relays n\'ont pas répondu, donc rien n\'a été modifié. Réessaie ou retire ces relays.',
      one:
          '$relays n\'a pas répondu, donc rien n\'a été modifié. Réessaie ou retire ce relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Le relay de Divine n\'a pas répondu, donc rien n\'a été modifié. Réessaie dans un instant.';

  @override
  String get relaysUnreachableNothingChanged =>
      'On n\'a pu joindre aucun de tes relays, donc rien n\'a été modifié. Vérifie ta connexion et réessaie.';

  @override
  String get badgeEditorLoadError => 'Impossible de charger ce badge';

  @override
  String get badgeDetailTitle => 'Badge';

  @override
  String get badgeDetailMadeBy => 'Créé par';

  @override
  String get badgeDetailWatchSeriesAction => 'Voir la série des temps forts';

  @override
  String get badgeDetailRecipientsTitle => 'Décerné à';

  @override
  String get badgeDetailNoRecipients => 'Personne ne l\'a encore.';

  @override
  String get badgeDetailAwardAction => 'Décerner ce badge';

  @override
  String get badgeDetailEditAction => 'Modifier le badge';

  @override
  String get badgeDetailShareAction => 'Partager';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Regarde ce badge sur Divine : $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Reprendre le badge';

  @override
  String get badgeDetailRevokeTitle => 'Reprendre ce badge ?';

  @override
  String get badgeDetailRevokeBody =>
      'Cela demande aux relais de retirer l\'attribution faite à cette personne. Les relais peuvent refuser, et si elle a déjà épinglé le badge, il reste sur son profil jusqu\'à ce qu\'elle l\'enlève. Dans tous les cas, elle n\'en est pas informée.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Cela demande aux relais de retirer l\'attribution que tu t\'es faite, et enlève le badge de ton profil. Si les relais refusent la suppression, rien ne change.';

  @override
  String get badgeDetailRevokeConfirm => 'Reprendre';

  @override
  String get badgeDetailRevokeSuccess => 'Badge repris';

  @override
  String get badgeDetailBlockClaimantsAction =>
      'Bloquer les porteurs de ce badge';

  @override
  String get badgeDetailBlockClaimantsTitle =>
      'Bloquer les porteurs de ce badge';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Impossible de charger les porteurs de ce badge';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Personne ne porte ce badge pour l\'instant';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Nous n\'avons trouvé personne à bloquer pour l\'instant.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloquer $count comptes ?',
      one: 'Bloquer $count compte ?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Cela bloque les $count comptes qui portent ce badge en ce moment. Leurs posts n\'apparaîtront plus dans tes fils, et ils ne seront pas prévenus.',
      one: 'Cela bloque le compte qui porte ce badge en ce moment. Ses posts n\'apparaîtront plus dans tes fils, et il ne sera pas prévenu.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloquer $count comptes',
      one: 'Bloquer $count compte',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Bloquer les futurs porteurs du badge';

  @override
  String get badgeAutoBlockHelp =>
      'Cet appareil vérifie les nouvelles acceptations à ton retour. Les blocages se synchronisent entre appareils. Les blocages existants restent en place après désactivation dans Sécurité.';

  @override
  String get badgeAutoBlockEnabled =>
      'Le blocage automatique est activé pour ce badge.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Porteurs du badge bloqués';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Impossible de bloquer les porteurs du badge';

  @override
  String get badgeDetailLoadError => 'Impossible de charger ce badge';

  @override
  String get badgeDetailMissing => 'Ce badge est introuvable sur les relais.';

  @override
  String get badgeDetailActionError => 'Ça n\'a pas marché';

  @override
  String get badgeAwardTitle => 'Décerner un badge';

  @override
  String get badgeAwardPickAction => 'Choisir des personnes';

  @override
  String get badgeAwardManualLabel => 'Ou colle des clés';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Choisis au moins une personne.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Décerner à $count personnes',
      one: 'Décerner à $count personne',
      zero: 'Décerner le badge',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Décerner';

  @override
  String get badgeAwardToProfileAwarded => 'Décerné';

  @override
  String get badgeAwardToProfileSuccess => 'Badge décerné';

  @override
  String get profileBadgeAwardedBy => 'Décerné par';

  @override
  String get profileBadgeRecipients => 'Destinataires';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count autres';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Badge $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Badge';

  @override
  String get profileBadgeFooterBody =>
      'Les badges sont de petites récompenses que n\'importe qui peut créer sur Nostr. Offres-en un à un ami, à un créateur ou à quelqu\'un qui a illuminé ta journée.';

  @override
  String get profileBadgeFooterLink => 'Crée ton propre badge';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Guide famille';

  @override
  String get minorAccountReviewWelcomeTitle =>
      'Pas encore 16 ans ? Aucun souci.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Il nous manque une étape';

  @override
  String get minorAccountReviewModerationBody =>
      'On nous a demandé de regarder ce compte de plus près, car il pourrait appartenir à une personne de moins de 16 ans. Ce parcours garde les étapes suivantes privées et t\'oriente vers la voie adaptée à ton âge.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Les règles ne sont pas les mêmes partout';

  @override
  String get minorAccountReviewRulesBody =>
      'Les pays et les régions traitent différemment l\'usage des réseaux sociaux par les ados. C\'est pour ça qu\'on demande aux familles de ralentir, de vérifier les faits et de choisir la suite ensemble.';

  @override
  String get minorAccountReviewApproachTitle =>
      'Comment Divine voit les choses';

  @override
  String get minorAccountReviewApproachBody =>
      'On pense que des habitudes numériques saines viennent du fait de faire une pause, de réfléchir et de rediriger son attention vers de meilleures choses – pas d\'espionner les enfants ni de transformer les parents en surveillants. La recherche va dans ce sens aussi.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Plus pour les familles';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Lire la politique enfants de Divine';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Consulte le guide famille de Divine : conseils pratiques, outils de discussion et ressources pour aider les ados à utiliser les réseaux sociaux plus sereinement.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Voir les guides et conseils famille';

  @override
  String get minorAccountReviewFooter =>
      'Si tu as 16 ans ou plus et que tu es arrivé ici par erreur, contacte le support Divine pour qu\'une vraie personne vérifie.';

  @override
  String get minorAccountReviewTitle => 'Examen du compte';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Vérification de l\'état du compte...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Patiente pendant qu\'on confirme l\'état actuel de l\'examen de ce compte.';

  @override
  String get minorAccountReviewDefaultTitle => 'Examen du compte nécessaire';

  @override
  String get minorAccountReviewDefaultBody =>
      'On doit examiner ce compte avant qu\'il puisse utiliser Divine normalement.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'N° de dossier : $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'N° de dossier';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Ce qui est limité en ce moment';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'La publication est en pause';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Commentaires, j\'aime, reposts et abonnements sont en pause';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Démarrer ou répondre à des messages classiques est en pause';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Le support et ton message de modération restent accessibles';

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
      'Ouvrir le message de modération';

  @override
  String get minorAccountReviewOpenReviewPage => 'Ouvrir la page d\'examen';

  @override
  String get minorAccountReviewCheckAgain => 'Vérifier à nouveau';

  @override
  String get minorAccountReviewLogOut => 'Se déconnecter';

  @override
  String get minorAccountReviewNextStepTitle => 'Étape suivante';

  @override
  String get minorAccountReviewNextStepBody =>
      'Ouvre le centre d\'aide ou ton message de modération si tu as besoin d\'aide pour cet examen.';

  @override
  String get minorAccountReviewInProgressTitle => 'Examen en cours';

  @override
  String get minorAccountReviewInProgressBody =>
      'On a ce qu\'il faut pour l\'instant. Notre équipe examine ce dossier avant de rétablir l\'accès normal au compte.';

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
  String get minorAccountReviewUnder13Title => 'Comptes de moins de 13 ans';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Si ce compte appartient à une personne de moins de 13 ans, un parent ou tuteur doit écrire à $supportEmail en indiquant le numéro de dossier.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'On ne peut pas encore te donner de compte';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine n\'est pas conçu pour les enfants de moins de 13 ans, et les règles des réseaux sociaux à travers le monde nous lient les mains.\n\nBeaucoup de choses sur internet te poussent à mentir pour obtenir ce que tu veux, et on déteste ça. C\'est la mauvaise leçon pour la vie, et on ne va pas te l\'apprendre ici.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Ce que ta famille peut faire à la place';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Un parent ou tuteur peut tenir le compte et publier, et tu peux tout à fait apparaître dans les vidéos avec eux. On veut que les familles profitent de Divine de la façon qui leur convient.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Quand tu auras 13 ans';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Selon les règles là où tu vis, tu pourras peut-être revenir et demander ton propre compte. Dans ce cas, si tu as entre 13 et 15 ans, il te faudra l\'accord d\'un parent ou tuteur.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Pourquoi on ne va pas te dire de juste revenir en arrière';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Une grande partie d\'internet est conçue pour récompenser les gens qui disent ce qu\'il faut pour passer la porte. On ne trouve pas ça génial. Oui, tu pourrais revenir en arrière et dire que tu es plus âgé que tu ne l\'es, mais ce ne serait pas honnête, et on ne va pas t\'apprendre à mentir pour obtenir ce que tu veux.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'On essaie d\'aider les jeunes à utiliser Divine d\'une manière saine et positive pour eux et pour leur entourage. On doit aussi respecter des lois qui diffèrent selon les endroits. Donc, si tu as moins de 13 ans, la réponse est que tu ne peux pas avoir ton propre compte aujourd\'hui.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Instructions du support pour les parents';

  @override
  String get minorAccountReviewErrorTitle =>
      'On n\'a pas pu charger l\'état de l\'examen de ton compte.';

  @override
  String get minorAccountReviewErrorBody => 'Réessaie dans un instant.';

  @override
  String get minorAccountReviewTryAgain => 'Réessayer';

  @override
  String get minorAccountReviewBackToReview => 'Retour à l\'examen du compte';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Support parents';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Un parent ou tuteur doit contacter Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Pour les comptes qui semblent appartenir à des moins de 13 ans, l\'étape suivante est un e-mail d\'un parent ou tuteur.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'E-mail du support';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'Copier l\'e-mail du support';

  @override
  String get minorAccountReviewSupportEmailCopied => 'E-mail du support copié';

  @override
  String get minorAccountReviewCopyCaseId => 'Copier le n° de dossier';

  @override
  String get minorAccountReviewCaseIdCopied => 'N° de dossier copié';

  @override
  String get minorAccountReviewUnavailable => 'Indisponible';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Demande au parent ou tuteur d\'indiquer le numéro de dossier et d\'expliquer qu\'il contacte Divine au sujet de cet examen de compte.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Examen de compte moins de 13 ans pour le dossier $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Bonjour l\'équipe support Divine,\n\nje suis le parent ou tuteur d\'un enfant de moins de 13 ans et je vous écris au sujet du dossier d\'examen de compte $caseId.\n\nMerci.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulation d\'examen de compte de mineur';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'État actuel';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Restreint ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Actif';

  @override
  String get devOptionsMinorReviewStateLoading => 'Chargement...';

  @override
  String get devOptionsMinorReviewStateError =>
      'Erreur au chargement de l\'état';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Effacer la surcharge de simulation';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Réutiliser le backend ou l\'état actif par défaut';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Simuler un dossier d\'examen 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Compte restreint avec parcours de contact parental';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simuler un dossier support moins de 13 ans';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Compte restreint avec instructions uniquement par e-mail du parent';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulation d\'examen de compte de mineur effacée';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Dossier support simulé moins de 13 ans activé';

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
      'Simulation de mineur protégé';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'État actuel';

  @override
  String get devOptionsProtectedMinorStateProtected => 'Mineur protégé (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Non protégé';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Chargement…';

  @override
  String get devOptionsProtectedMinorStateError =>
      'Erreur à la lecture de l\'état';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Aucune surcharge (état réel du compte)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Surcharge : protégé forcé';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Surcharge : non protégé forcé';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simuler un mineur protégé (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Force l\'état mineur protégé pour tester les protections #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simuler une personne majeure';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Force non protégé (un non explicite, différent de l\'absence de surcharge)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Effacer la surcharge';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Revenir à l\'état réel du compte donné par Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'État mineur protégé forcé';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'État mineur protégé désactivé';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Surcharge mineur protégé effacée';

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
      'Enregistrer un commentaire vidéo';

  @override
  String get commentsOpenVideoLabel => 'Ouvrir le commentaire vidéo';

  @override
  String get commentsMuteVideoReplyLabel => 'Couper le son de la réponse vidéo';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'Remettre le son de la réponse vidéo';

  @override
  String get commentsOpenReplyParentLabel =>
      'Ouvrir la vidéo à laquelle ceci répond';

  @override
  String get commentsReplyParentSectionTitle => 'En réponse à';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Réponse à $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Réponse à la vidéo';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Compte $platform vérifié : $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Comptes vérifiés';

  @override
  String get profileEditGetVerifiedCta => 'Vérifie-toi';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Connecte tes réseaux sociaux pour que les gens sachent que c\'est vraiment toi.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Ouvrir le site web : $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Impossible d\'ouvrir le site web';

  @override
  String get videoMetadataEditCoverTitle => 'Modifier la couverture';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Ignorer les modifications de la couverture';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Utiliser l’image sélectionnée comme couverture vidéo';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Faire défiler la vidéo pour sélectionner l\'image de couverture';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Épisode $number sur $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Couper ici';

  @override
  String get videoEditorSeriesRemoveCut => 'Supprimer la coupe';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Coupe entre l’épisode $first et l’épisode $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Série 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Une minute, en épisodes';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Les vidéos Divine durent 6,3 secondes maximum, alors ta minute est coupée en épisodes publiés dans l’ordre comme une série. Envie d’autres coupes ? Déplace-les ou ajoutes-en dans l’éditeur.';

  @override
  String get videoMetadataTagsPickerSearchHint =>
      'Rechercher ou ajouter des tags';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Ajoute des tags pour que d\'autres découvrent ta vidéo';

  @override
  String get videoMetadataTagsPickerNoResults => 'Aucun tag correspondant';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Les hashtags peuvent contenir jusqu\'à $max caractères.',
      many: 'Les hashtags peuvent contenir jusqu\'à $max de caractères.',
      one: 'Les hashtags peuvent contenir jusqu\'à $max caractère.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Tu peux ajouter jusqu\'à $max hashtags.',
      many: 'Tu peux ajouter jusqu\'à $max de hashtags.',
      one: 'Tu peux ajouter jusqu\'à $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Tu peux ajouter jusqu\'à $max hashtags.',
      many: 'Tu peux ajouter jusqu\'à $max de hashtags.',
      one: 'Tu peux ajouter jusqu\'à $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimes-en $count pour faire de la place.',
      many: 'Supprimes-en $count pour faire de la place.',
      one: 'Supprimes-en un pour faire de la place.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count sur $max caractères',
      many: '$count sur $max de caractères',
      one: '$count sur $max caractère',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Ajouter «#$tag»';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, d\'un sticker de ta vidéo';
  }

  @override
  String get authUnder16Prefix => 'Pas encore 16 ans ? Pas de souci. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Voilà pourquoi';

  @override
  String get generalSettingsHoldToRecord => 'Appuyer pour enregistrer';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'L\'enregistrement démarre en maintenant appuyé et s\'arrête en relâchant';

  @override
  String get settingsBackUpRecordings =>
      'Sauvegarder les enregistrements dans ta galerie';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Garde une copie de chaque nouvel enregistrement dans ta galerie. Les autres apps et les sauvegardes photo dans le cloud peuvent la voir.';

  @override
  String get settingsMirrorFrontCamera => 'Effet miroir caméra avant';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Enregistre les clips de la caméra avant tels que l\'aperçu les montre. Le texte dans le plan se lit à l\'envers.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vidéos publiées sur ton profil',
      one: 'Vidéo publiée sur ton profil',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Envoyer le message';

  @override
  String get emojiPickerSearchHint => 'Rechercher';

  @override
  String get emojiCategoryRecent => 'Récents';

  @override
  String get emojiCategorySmileys => 'Smileys et personnes';

  @override
  String get emojiCategoryAnimals => 'Animaux et nature';

  @override
  String get emojiCategoryFood => 'Nourriture et boissons';

  @override
  String get emojiCategoryActivities => 'Activités';

  @override
  String get emojiCategoryTravel => 'Voyages et lieux';

  @override
  String get emojiCategoryObjects => 'Objets';

  @override
  String get emojiCategorySymbols => 'Symboles';

  @override
  String get emojiCategoryFlags => 'Drapeaux';

  @override
  String get videoEditorMarkerLabel => 'Marqueur';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Ajouter un marqueur à la chronologie';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Supprimer le marqueur de la chronologie';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Supprimer le marqueur à la tête de lecture';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Supprimer le marqueur ?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Cela retire le marqueur de la chronologie. Votre montage reste intact.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Couper ou rétablir le son de toutes les pistes';

  @override
  String get videoEditorSplitFailed =>
      'Échec de la division. Veuillez réessayer.';

  @override
  String get videoEditEditSubtitles => 'Modifier les sous-titres';

  @override
  String get subtitleEditorTitle => 'Modifier les sous-titres';

  @override
  String get subtitleEditorSave => 'Enregistrer';

  @override
  String get subtitleEditorProcessing =>
      'Les sous-titres sont encore en cours de génération. Reviens dans un instant.';

  @override
  String get subtitleEditorNoSpeech =>
      'Aucune parole n\'a été détectée dans cette vidéo, il n\'y a donc rien à sous-titrer.';

  @override
  String get subtitleEditorWriteOwn => 'Écris-les toi-même';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Cette vidéo a déjà des sous-titres. Si tu en écris de nouveaux, l\'enregistrement remplacera les anciens.';

  @override
  String get subtitleEditorAddCue => 'Ajouter une ligne';

  @override
  String get subtitleEditorRemoveCue => 'Supprimer cette ligne';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'La vidéo ne peut pas être lue pour l\'instant, mais tu peux quand même corriger les sous-titres.';

  @override
  String get subtitleEditorPlayPreview => 'Lire la vidéo';

  @override
  String get subtitleEditorPausePreview => 'Mettre la vidéo en pause';

  @override
  String get subtitleEditorInvalidHint =>
      'Chaque ligne a besoin de texte et d\'une fin après son début.';

  @override
  String get subtitleEditorLoadError =>
      'Impossible de charger les sous-titres. Réessaie.';

  @override
  String get subtitleEditorSaveSuccess => 'Sous-titres mis à jour';

  @override
  String get subtitleEditorSaveError =>
      'Impossible d\'enregistrer les sous-titres. Réessaie.';

  @override
  String get subtitleEditorRetry => 'Réessayer';

  @override
  String get subtitleEditorCueHint => 'Texte du sous-titre';

  @override
  String get imageCropEditorRotateLabel => 'Pivoter';

  @override
  String get imageCropEditorFlipLabel => 'Retourner';

  @override
  String get imageCropEditorResetLabel => 'Réinitialiser';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Annuler le recadrage';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Appliquer le recadrage';

  @override
  String get imageCropEditorProcessing => 'Application du recadrage…';

  @override
  String get backgroundUploadNotificationTitle => 'Envoi de la vidéo';

  @override
  String get monetizationSettingsTitle => 'Soutien aux créateurs';

  @override
  String get monetizationSettingsSubtitle =>
      'Ajoute des liens de pourboire et d\'abonnement';

  @override
  String get monetizationSettingsIntroTitle => 'Uniquement des liens externes';

  @override
  String get monetizationSettingsIntroBody =>
      'Ajoute des destinations que tu contrôles toi-même. Divine ne gère jamais le paiement et ne débloque aucun contenu dans l\'app via ces liens.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count liens actifs sur ton profil',
      one: '$count lien actif sur ton profil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Envoyer un pourboire';

  @override
  String get monetizationSettingsSubscriptionSection => 'S\'abonner / soutenir';

  @override
  String get monetizationSettingsSave => 'Enregistrer les liens de soutien';

  @override
  String get monetizationSettingsSaving => 'Enregistrement...';

  @override
  String get monetizationSettingsSaved => 'Liens de soutien mis à jour';

  @override
  String get monetizationSettingsSaveFailed =>
      'Impossible d\'enregistrer les liens de soutien. Vérifie ta connexion et réessaie.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Ajoute un identifiant ou une URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Ce lien n\'a pas l\'air correct.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Utilise un lien de ce service.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag ou lien cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'Identifiant ou lien PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Identifiant ou lien Venmo';

  @override
  String get monetizationSettingsHintPatreon => 'Identifiant ou lien Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Domaine ou lien Substack';

  @override
  String get monetizationSettingsHintMedium => 'Identifiant ou lien Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Identifiant ou lien Open Collective';

  @override
  String get profileSupportSheetTitle => 'Soutenir ce créateur';

  @override
  String get profileSupportSheetBody =>
      'Ces liens s\'ouvrent en dehors de Divine. Rien ici ne débloque de contenu dans l\'app.';

  @override
  String get profileSupportTipSection => 'Envoyer un pourboire';

  @override
  String get profileSupportSubscriptionSection => 'S\'abonner / soutenir';

  @override
  String get profileSupportButtonLabel => 'Soutenir';

  @override
  String get monetizationTipsSettingsTitle => 'Pourboires';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Ajoute des liens de pourboire facultatifs';

  @override
  String get monetizationTipsSettingsIntroTitle =>
      'Uniquement des pourboires facultatifs';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Les pourboires sont des cadeaux facultatifs entre personnes. Ils ne débloquent ni contenu, ni abonnement, ni fonctionnalité, ni classement, ni visibilité, ni accès sur Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count liens de pourboire actifs sur ton profil',
      one: '$count lien de pourboire actif sur ton profil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave =>
      'Enregistrer les liens de pourboire';

  @override
  String get monetizationTipsSettingsSaved => 'Liens de pourboire mis à jour';

  @override
  String get profileTipButtonLabel => 'Pourboire';

  @override
  String get profileTipSheetTitle => 'Laisser un pourboire à ce créateur';

  @override
  String get profileTipSheetBody =>
      'Les liens de pourboire s\'ouvrent en dehors de Divine. Ils sont facultatifs et ne débloquent ni contenu, ni abonnement, ni fonctionnalité, ni accès sur Divine.';

  @override
  String get settingsStorageTitle => 'Stockage';

  @override
  String get settingsStorageUsedByDivine => 'Utilisé par Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Autres apps et système';

  @override
  String get settingsStorageFreeLegend => 'Espace libre';

  @override
  String get settingsStorageFreeUpSpace => 'Libérer de l\'espace';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Libérer $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Tes clips et brouillons restent.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Libérer $size ?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Ça supprime les vidéos en cache, les miniatures et les fichiers qu\'aucun clip ni brouillon n\'utilise plus. Tes clips et brouillons restent.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Libérer';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size libérés';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Cache vidéo';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Les vidéos que tu regardes sont gardées un moment pour démarrer tout de suite la prochaine fois.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatique, jusqu\'à $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Jusqu\'à $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Résoudre un problème';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Vérifie tes clips ou réinitialise les données';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips ne peuvent pas être lus',
      many: '$count clips ne peuvent pas être lus',
      one: '$count clip ne peut pas être lu',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Le fichier vidéo est introuvable. Touche pour le supprimer.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips supprimés',
      many: '$count clips supprimés',
      one: '$count clip supprimé',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Encore $size utilisés. Touche pour vider la corbeille.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Cela inclut des clips de tes autres comptes sur cet appareil.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enregistrements ne sont pas dans ta bibliothèque',
      many: '$count enregistrements ne sont pas dans ta bibliothèque',
      one: '$count enregistrement n\'est pas dans ta bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size utilisés. Touche pour supprimer.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count enregistrements ?',
      many: 'Supprimer $count enregistrements ?',
      one: 'Supprimer $count enregistrement ?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Aucun clip ni brouillon n\'utilise ces enregistrements, mais ce sont toujours tes vidéos. Les supprimer libère $size. C\'est irréversible.',
      many:
          'Aucun clip ni brouillon n\'utilise ces enregistrements, mais ce sont toujours tes vidéos. Les supprimer libère $size. C\'est irréversible.',
      one:
          'Aucun clip ni brouillon n\'utilise cet enregistrement, mais c\'est toujours ta vidéo. Le supprimer libère $size. C\'est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Enregistrements supprimés';

  @override
  String get settingsStorageChecking => 'Vérification…';

  @override
  String get settingsStorageMeasuring => 'Calcul en cours…';

  @override
  String get settingsStorageContentSectionTitle => 'Tes clips et brouillons';

  @override
  String get settingsStorageLibraryDescription =>
      'Rechercher les clips défectueux dont le fichier vidéo est manquant.';

  @override
  String get settingsStorageScanButton => 'Vérifier la bibliothèque';

  @override
  String get settingsStorageLibraryHealthy => 'Aucun clip défectueux trouvé';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Clips défectueux supprimés';

  @override
  String get settingsStorageError => 'Une erreur s\'est produite';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Cache vidéo maximal';

  @override
  String get settingsStorageAutoCacheTitle =>
      'Ajuster la taille automatiquement';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Se réduit à mesure que ton téléphone se remplit pour aider à garder de l’espace libre.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Jusqu\'à $size pour les vidéos';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Plus petit que d\'habitude, car ton téléphone manque d\'espace';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count vidéos';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Supprimer les clips défectueux ?';

  @override
  String get settingsStorageRepairDescription =>
      'Si l\'appli plante ou se comporte bizarrement, réinitialiser ses données locales règle souvent le problème. Tes clips et brouillons restent.';

  @override
  String get settingsStorageRepairButton => 'Réinitialiser les données';

  @override
  String get settingsStorageRepairConfirmTitle => 'Réinitialiser les données ?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Ça efface les données de fil en cache et les fichiers temporaires. Tes clips, brouillons, réglages et ta connexion restent, mais tu devras redémarrer l\'appli après.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size seront supprimés';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Réinitialiser';

  @override
  String get settingsStorageRepairInProgress => 'Réinitialisation…';

  @override
  String get settingsStorageRepairSuccess =>
      'C\'est fait — redémarre l\'appli pour terminer.';

  @override
  String get settingsStorageRepairFailure =>
      'Impossible de tout réinitialiser. Réessaie après un redémarrage.';

  @override
  String get nostrSettingsSignatureVerification => 'Vérification de signature';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Choisis quand Divine vérifie les signatures des événements de relais. Les ID d’événement sont toujours validés d’abord.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Tous les relais';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Le plus sûr. Vérifie la signature de chaque événement de relais.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relais non fiables';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Ignore les vérifications pour les relais déjà dans ton pool configuré.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Relais non Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Fais confiance aux relais Divine, vérifie le reste.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Partage tes vidéos sur d’autres plateformes';

  @override
  String get crosspostingSignInRequired =>
      'Connecte-toi avec Divine pour gérer le crossposting';

  @override
  String get crosspostingLoadFailed =>
      'Impossible de charger tes réglages de crossposting';

  @override
  String get crosspostingNoPlatforms =>
      'Aucune plateforme de crossposting n’est disponible pour le moment';

  @override
  String get crosspostingRetry => 'Réessayer';

  @override
  String get crosspostingNotConnected => 'Non connecté';

  @override
  String get crosspostingConnected => 'Connecté';

  @override
  String get crosspostingNeedsReconnect => 'À reconnecter';

  @override
  String get crosspostingConnect => 'Connecter';

  @override
  String get crosspostingReconnect => 'Reconnecter';

  @override
  String get crosspostingDisconnect => 'Déconnecter';

  @override
  String get crosspostingModeOff => 'Désactivé';

  @override
  String get crosspostingModeManual => 'Manuel';

  @override
  String get crosspostingModeManualSubtitle => 'Tu choisis pour chaque vidéo';

  @override
  String get crosspostingModeAutomatic => 'Automatique';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Les prochaines vidéos sont publiées automatiquement — seulement celles publiées après avoir activé ça';

  @override
  String get crosspostingNotConnectedError =>
      'Connecte d’abord cette plateforme pour changer sa façon de publier.';

  @override
  String get crosspostingGenericError => 'Un truc a mal tourné. Réessaie.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'La page de connexion n’a jamais répondu. Si tu as terminé là-bas, actualise — ton compte est peut-être déjà lié.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform connecté';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Impossible de connecter $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'La connexion a été annulée sur $platform';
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
      'Les supporters débloquent des packs de stickers supplémentaires pour les vidéos et les discussions.';

  @override
  String get supporterJoinLabel => 'Devenir supporter';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name est $badge';
  }

  @override
  String get supporterLightboxBadge => 'Supporter Divine';

  @override
  String get supporterLightboxBody =>
      'Soutient l\'app indépendante pour un internet plus ouvert et créatif.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Aide Divine à rester indépendant';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Soutient de nouvelles fonctionnalités géniales';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Fait vivre une communauté plus créative';

  @override
  String get supporterLightboxMaybeLater => 'Peut-être plus tard';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Supporters Divine';

  @override
  String get supporterTileSubtitle =>
      'Soutiens Divine avec un abonnement optionnel.';

  @override
  String get supporterHeroTitle => 'Fais tourner Divine';

  @override
  String get supporterActiveBadge =>
      'Tu es supporter Divine. Merci de faire tourner tout ça.';

  @override
  String get supporterPreparingCheckout => 'Préparation du paiement…';

  @override
  String get supporterPurchasePending =>
      'Ton achat est en attente d\'approbation.';

  @override
  String get supporterPurchaseConfirming => 'Confirmation de ton soutien…';

  @override
  String get supporterStoreChecking => 'Vérification de la boutique…';

  @override
  String get supporterUnavailable =>
      'Les abonnements supporter ne sont pas disponibles ici pour l\'instant.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Dans cette version de Divine, les adhésions passent par Google Play ou l\'App Store. D\'autres façons de soutenir Divine arrivent bientôt.';

  @override
  String get supporterPricePerMonth => 'par mois';

  @override
  String get supporterPricePerYear => 'par an';

  @override
  String supporterSavePercent(String percent) {
    return 'Économise $percent';
  }

  @override
  String get supporterRestorePurchases => 'Restaurer les achats';

  @override
  String get supporterTermsOfUse => 'Conditions d\'utilisation';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Les formules se renouvellent automatiquement au prix indiqué jusqu\'à ce que tu les résilies. Tu peux résilier à tout moment dans les réglages d\'abonnement de l\'App Store, au moins 24 heures avant le prochain renouvellement.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Les formules se renouvellent automatiquement au prix indiqué jusqu\'à ce que tu les résilies. Tu peux résilier à tout moment dans les réglages d\'abonnement de Google Play, au moins 24 heures avant le prochain renouvellement.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation est inclus dans l’abonnement Supporter. Une fois ton abonnement Supporter actif, résilie ton abonnement séparé à Divine Confirmation dans les réglages de App Store pour éviter de payer les deux.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation est inclus dans l’abonnement Supporter. Une fois ton abonnement Supporter actif, résilie ton abonnement séparé à Divine Confirmation dans les réglages de Google Play pour éviter de payer les deux.';

  @override
  String get supporterDismissError => 'Masquer l\'erreur';

  @override
  String get supporterErrorStoreUnavailable =>
      'La boutique n\'est pas disponible sur cet appareil.';

  @override
  String get supporterErrorPurchaseFailed =>
      'L\'achat n\'a pas abouti. Tu n\'as pas été débité.';

  @override
  String get supporterErrorOfferChanged =>
      'Le prix ou l\'offre a changé avant le paiement. Tu n\'as pas été débité. Vérifie les formules et réessaie.';

  @override
  String get supporterErrorPurchasePending =>
      'Ton achat est en attente d\'approbation.';

  @override
  String get supporterErrorRestoreFailed =>
      'Aucun abonnement supporter à restaurer n\'a été trouvé.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Cet achat appartient à un autre compte Divine.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine n\'a pas pu confirmer le statut de supporter pour l\'instant.';

  @override
  String get supporterErrorUnknown => 'Un problème est survenu. Réessaie.';

  @override
  String get profileNotifyBellOff => 'M\'avertir des nouvelles vines';

  @override
  String get profileNotifyBellOn => 'Ne plus m\'avertir des nouvelles vines';

  @override
  String get profileNotifyUpdateFailed =>
      'Échec de l\'enregistrement. Réessayer ?';

  @override
  String get savedSoundYourLabel => 'Ton étiquette';

  @override
  String get savedSoundAddHashtags => 'Ajouter des hashtags';

  @override
  String get savedSoundDeviceOnly => 'Enregistré sur cet appareil';

  @override
  String get savedSoundDetailsRetry =>
      'Impossible d\'enregistrer ces infos. Appuie pour réessayer.';

  @override
  String get savedSoundFallbackTitle => 'Son enregistré';

  @override
  String get savedSoundPreviewAction => 'Écouter le son';

  @override
  String get savedSoundEditAction => 'Modifier les infos du son';

  @override
  String get savedSoundRemoveAction => 'Retirer le son enregistré';

  @override
  String get savedSoundOpenAction => 'Ouvrir le son';

  @override
  String get savedSoundReuseUnavailable =>
      'Ne peut plus être utilisé dans de nouvelles vidéos';

  @override
  String get savedSoundClearHashtagFilter => 'Effacer le filtre de hashtags';

  @override
  String get soundAllowRemix => 'Autoriser les autres à remixer ce son';

  @override
  String get soundReuseUnavailable =>
      'Ce son ne peut pas être remixé pour le moment.';

  @override
  String get soundPublicCredit => 'Crédit public du son';

  @override
  String get soundCreditRequired =>
      'Ajoute le crédit public du son avant de publier.';

  @override
  String get soundSharedAs => 'Partagé sous';

  @override
  String get soundOwnWork => 'C\'est moi qui ai fait ce son';

  @override
  String soundCreatorBy(String creator) {
    return 'Par $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Partagé par $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remix autorisé';

  @override
  String get soundCreditOnly => 'Crédit uniquement';

  @override
  String get soundCreditTitleLabel => 'Titre du son';

  @override
  String get soundCreditCreatorLabel => 'Créateur';

  @override
  String get soundCreditSourceUrlLabel => 'URL source';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtags publics';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Annuler la sélection des tags';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Appliquer les tags sélectionnés';

  @override
  String get userPickerCancelSemanticLabel =>
      'Annuler la sélection des utilisateurs';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Confirmer les utilisateurs sélectionnés';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Effacer la sélection des utilisateurs';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Annuler la sélection des avertissements de contenu';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Appliquer les avertissements de contenu sélectionnés';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Fermer l’éditeur vidéo';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Continuer vers les détails de la publication';

  @override
  String get videoEditorWatermarkLabel => 'Filigrane';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Ignorer les modifications dans $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Appliquer les modifications dans $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Supprimer l’audio';

  @override
  String rgbColorSemanticLabel(int red, int green, int blue) {
    return 'RVB $red, $green, $blue';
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
  String get verifyTitle => 'Comptes vérifiés';

  @override
  String get verifySignedOutMessage => 'Connecte-toi pour lier tes comptes.';

  @override
  String get verifyIntro =>
      'Lie les comptes que tu as déjà, comme ça tout le monde sait que c\'est bien toi.';

  @override
  String get verifyLoadFailed => 'Impossible de charger tes liens.';

  @override
  String get verifyRetry => 'Réessayer';

  @override
  String get verifyLinkedSectionTitle => 'Liés';

  @override
  String get verifyVerifierUnreachable =>
      'Le vérificateur était injoignable, donc tout s\'affiche comme non vérifié.';

  @override
  String get verifyAddSectionTitle => 'Ajouter un compte';

  @override
  String get verifyAllPlatformsLinked =>
      'Tu as lié tout ce qu\'on prend en charge.';

  @override
  String get verifyStatusVerified => 'Vérifié';

  @override
  String get verifyStatusUnverified => 'Non vérifié';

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
      'Obtiens une coche de confirmation sur ton profil qui affiche tes comptes liés. Lie tes comptes en te connectant à chacun d’eux.';

  @override
  String get verifyConfirmationIncludedTitle => 'Ce qui est inclus';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Coche de confirmation sur ton profil';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Lier des comptes en se connectant';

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
  String get verifyGetConfirmation => 'Obtenir Divine Confirmation';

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
    return 'Délier le compte $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Délier $platform ?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity n\'apparaîtra plus sur ton profil. Tu pourras le relier plus tard, mais il faudra te reconnecter ou publier une nouvelle preuve.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Délier';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Lier ton compte $platform';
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
    return 'Connecte-toi à $platform, on s\'occupe du reste. Rien n\'est publié.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Continuer avec $platform';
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
  String get verifyConnectProofTitle => 'Ou publie une preuve';

  @override
  String get verifyConnectProofExplainer =>
      'Publie ton npub sur ton compte, puis colle le lien vers ce post.';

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
  String get verifyNpubLabel => 'Ton npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Copier ton npub';

  @override
  String get verifyNpubCopied => 'npub copié';

  @override
  String get verifyIdentityLabel => 'Nom du compte';

  @override
  String get verifyProofLabel => 'Lien vers ton post';

  @override
  String get verifyConnectProofCta => 'Vérifier et lier';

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
      'Vérificateur injoignable. Réessaie dans un instant.';

  @override
  String get verifyErrorOauthFailed => 'Ça n\'a pas marché. Retente le coup.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Saisis d\'abord ton identifiant.';

  @override
  String get verifyErrorPublishFailed =>
      'Vérifié, mais aucun relais n\'a accepté la mise à jour. Réessaie.';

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
      'La connexion en un tap n\'est pas encore configurée pour celui-ci. Utilise la preuve ci-dessous.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Crée un gist public avec ton npub dans le premier fichier, puis colle le lien du gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Publie ton npub dans un salon Discord que notre bot peut lire, puis colle le lien du message. Une invitation de serveur ne prouve rien.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweete ton npub depuis ce compte, puis colle le lien du tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Publie ton npub depuis ce compte, puis colle le lien. Le nom du compte doit inclure l\'instance — mastodon.social/@example, pas juste example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'C\'est le canal qui est lié, pas ton compte Telegram. Il lui faut d\'abord un lien public (Telegram crée les nouveaux en privé). Publie ton npub et colle le lien du message.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Connecté ci-dessus ? Rien d\'autre à faire. Sinon publie ton npub et colle le lien de ce post.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Mets ton npub dans la légende d\'une vidéo, puis colle le lien de cette vidéo.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Mets ton npub dans la description d\'une vidéo, puis colle le lien de cette vidéo.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform est lié.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'C\'est un canal privé ou une invitation. Donne un lien public au canal, puis colle le lien du message.';

  @override
  String get verifyErrorRemoveFailed => 'Impossible de délier. Réessaie.';

  @override
  String get verifyErrorLinksUnreadable =>
      'On n\'a pas pu lire tes liens actuels, donc rien n\'a été modifié. Vérifie ta connexion et réessaie.';

  @override
  String get verifyChannelLabel => 'Nom du canal';

  @override
  String get verifyHowItWorksTitle => 'Comment ça marche ?';

  @override
  String get verifyHowItWorksIntro =>
      'Vois ça comme une poignée de main entre deux comptes :';

  @override
  String get verifyHowItWorksYourSide =>
      'Ton profil Divine dit : « Je suis @example sur Twitter. »';

  @override
  String get verifyHowItWorksOtherSide =>
      'Ton compte Twitter confirme : « Oui, ce profil Divine est le mien. »';

  @override
  String get verifyHowItWorksBothSides =>
      'On vérifie les deux côtés. Si ça correspond, tu es vérifié. Impossible à falsifier : on peut copier ton nom et ta photo, pas publier depuis ton vrai compte.';

  @override
  String get verifyHowItWorksOwnership =>
      'Les liens vivent sur ta propre identité Nostr, tu peux donc les retirer ici quand tu veux.';

  @override
  String get generalSettingsSectionIdentity => 'Identité';

  @override
  String get libraryFilterAll => 'Tout';

  @override
  String get libraryFilterArchive => 'Archives';

  @override
  String get libraryFilterDeleted => 'Supprimés';

  @override
  String get libraryCategoryNewChipLabel => 'Nouvelle';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Créer une catégorie';

  @override
  String get libraryCategoryCreateTitle => 'Nouvelle catégorie';

  @override
  String get libraryCategoryCreateAction => 'Créer';

  @override
  String get libraryCategoryRenameTitle => 'Renommer la catégorie';

  @override
  String get libraryCategoryRenameAction => 'Renommer';

  @override
  String get libraryCategoryDeleteAction => 'Supprimer la catégorie';

  @override
  String get libraryCategoryNameLabel => 'Nom de la catégorie';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Tes clips restent. Ils repartent simplement dans Tout.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Renommer ou supprimer cette catégorie';

  @override
  String get libraryCategoryMoveTitle => 'Déplacer vers';

  @override
  String get libraryCategoryMoveNone => 'Aucune catégorie';

  @override
  String get libraryCategoryMoveNewCategory => 'Nouvelle catégorie';

  @override
  String get libraryArchiveAction => 'Archiver';

  @override
  String get libraryUnarchiveAction => 'Désarchiver';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Garder dans ces catégories ?',
      one: 'Garder dans cette catégorie ?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Garder dans $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Garder dans leurs catégories';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Retirer de $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Retirer de leurs catégories';

  @override
  String get libraryMoveSelectedClipsTooltip =>
      'Déplacer les clips sélectionnés';

  @override
  String get libraryCategoryEmptyTitle => 'Rien ici pour l\'instant';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Sélectionne quelques clips et déplace-les dans cette catégorie.';

  @override
  String get libraryArchiveEmptyTitle => 'Rien d\'archivé';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Les clips archivés patientent ici, à l\'écart de ta bibliothèque principale.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips déplacés vers $name',
      one: '$count clip déplacé vers $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips retirés de leur catégorie',
      one: '$count clip retiré de sa catégorie',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips archivés',
      one: '$count clip archivé',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips de retour dans ta bibliothèque',
      one: '$count clip de retour dans ta bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Changer d\'e-mail';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Déplace ton compte vers une autre adresse';

  @override
  String get accountSettingsChangePassword => 'Changer de mot de passe';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Choisis un nouveau mot de passe pour te connecter';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Ta session a expiré. Reconnecte-toi pour faire ce changement.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Ta connexion passe par Google ou Apple, donc tu n\'as pas encore de mot de passe. On peut t\'envoyer un lien par e-mail pour en créer un.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'M\'envoyer un lien par e-mail';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Regarde tes e-mails : tu y trouveras un lien pour créer ton mot de passe.';

  @override
  String get accountCredentialsRateLimited =>
      'Trop de tentatives. Attends quelques minutes.';

  @override
  String get accountCredentialsNetwork =>
      'Impossible de joindre Divine. Vérifie ta connexion et réessaie.';

  @override
  String get accountCredentialsUnknown => 'Ça n\'a pas marché. Réessaie.';

  @override
  String get changePasswordSubtitle =>
      'Saisis ton mot de passe actuel, puis choisis-en un nouveau.';

  @override
  String get changePasswordCurrentLabel => 'Mot de passe actuel';

  @override
  String get changePasswordWrongCurrent =>
      'Ce n\'est pas ton mot de passe actuel.';

  @override
  String get changePasswordSuccess => 'Mot de passe changé.';

  @override
  String get changeEmailSubtitle =>
      'On t’enverra un lien à ta nouvelle adresse. Si une adresse e-mail est déjà associée à ton compte, on y enverra aussi un lien.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Sur ton compte : $email';
  }

  @override
  String get changeEmailNewLabel => 'Nouvel e-mail';

  @override
  String get changeEmailPasswordLabel => 'Ton mot de passe';

  @override
  String get changeEmailSameAsCurrent => 'C\'est déjà ton adresse e-mail.';

  @override
  String get changeEmailWrongPassword => 'Ce n\'est pas ton mot de passe.';

  @override
  String get changeEmailSubmit => 'Demander la confirmation';

  @override
  String get changeEmailSentTitle => 'Vérifie ta boîte mail';

  @override
  String changeEmailSentMessage(String email) {
    return 'Ouvre le lien reçu à l’adresse $email. Si une adresse e-mail est déjà associée à ton compte, ouvre aussi le lien reçu à cette adresse.';
  }

  @override
  String get changeEmailSentExpiry => 'Chaque lien expire après 24 heures.';

  @override
  String get changeEmailSentDone => 'Compris';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount vidéos',
      one: '$formattedCount vidéo',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Mutuel';

  @override
  String get socialProofFollowsYou => 'Te suit';

  @override
  String get socialProofYouFollow => 'Tu suis';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount abonnés',
      one: '$formattedCount abonné',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Les vidéos ne se chargent pas pour le moment.\nÇa vient de nous, pas de vous — on s\'en occupe.';

  @override
  String get feedOfflineMessage =>
      'Vous êtes hors ligne.\nVérifiez votre connexion et réessayez.';

  @override
  String get dbFailureTitle =>
      'impossible de déverrouiller votre base de données locale';

  @override
  String get dbFailureAdviceResettable =>
      'Un redémarrage ne réglera pas ça. Réinitialiser la base de données locale ci-dessous donne à Divine un nouveau départ — votre compte est conservé.';

  @override
  String get dbFailureAdviceRestart =>
      'Redémarrez Divine après avoir déverrouillé votre appareil. Si cela persiste, mettez l\'application à jour ou contactez l\'assistance.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Essayez de redémarrer Divine une fois. Si le problème persiste, mettez l’application à jour ou contactez l’assistance. Vos données locales sont toujours là.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostic : $code';
  }

  @override
  String get dbFailureCloseApp => 'fermer Divine';

  @override
  String get dbFailureResetAction => 'réinitialiser la base de données locale';

  @override
  String get dbFailureConfirmTitle =>
      'réinitialiser votre base de données locale ?';

  @override
  String get dbFailureConfirmBody =>
      'Votre compte est conservé. Les brouillons et clips enregistrés sur cet appareil sont supprimés — les messages et fils reviennent du réseau.';

  @override
  String get dbFailureResetConfirm =>
      'réinitialiser la base de données locale maintenant';

  @override
  String get dbFailureCancel => 'annuler';

  @override
  String get dbFailureResetFailed =>
      'Ça n\'a pas fonctionné. Fermez Divine et réessayez.';

  @override
  String get dbFailureResetDoneTitle => 'base de données locale réinitialisée';

  @override
  String get dbFailureResetDoneBody =>
      'Fermez Divine et rouvrez-le — le prochain lancement crée une nouvelle base de données locale.';

  @override
  String get authSignInOptionsInfo => 'À propos des options de connexion';

  @override
  String get authShowPassword => 'Afficher le mot de passe';

  @override
  String get authHidePassword => 'Masquer le mot de passe';

  @override
  String get followUserSemanticLabel => 'Suivre l\'utilisateur';

  @override
  String get unfollowUserSemanticLabel => 'Ne plus suivre l\'utilisateur';

  @override
  String get commentsLoadingSemanticLabel => 'Chargement des commentaires';

  @override
  String get analyticsWindowAll => 'Tout';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Suivre l\'utilisateur $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Ne plus suivre l\'utilisateur $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / mois';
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
  String get updateGentleTitle => 'Nouvelle version';

  @override
  String updateGentleBody(String version) {
    return 'La $version est sortie';
  }

  @override
  String get updateModerateTitle =>
      'Une mise à jour est disponible depuis ta dernière visite';

  @override
  String get updateUrgentTitle => 'Il te manque des correctifs importants';

  @override
  String get requiredUpdateTitle => 'C\'est l\'heure de mettre Divine à jour';

  @override
  String get requiredUpdateBody =>
      'Cette version a un problème, on ne peut pas la laisser tourner. Fais la mise à jour pour continuer. Tes brouillons et tes clips restent sur cet appareil.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Cette version n\'est plus utilisable';

  @override
  String get requiredUpdateUnavailableBody =>
      'Elle a un problème, on ne peut pas la laisser tourner, et on ne trouve pas encore de mise à jour pour cet appareil. Réessaie plus tard ou contacte le support. Ne supprime pas l\'appli, sinon tu perdras tes brouillons et tes clips.';

  @override
  String get updateNotNow => 'Pas maintenant';

  @override
  String get updateAction => 'Mettre à jour';

  @override
  String get announcementViewContest => 'Voir le concours';

  @override
  String get featuredFeedUnavailable =>
      'Ce fil à la une n’est plus disponible.';

  @override
  String updateNewIn(String version) {
    return 'Nouveautés de la version $version :';
  }

  @override
  String get settingsUpdateAvailable => 'Mise à jour disponible';

  @override
  String get soundUploadChooseFile => 'Choisir un fichier audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV ou FLAC';

  @override
  String get soundUploadChangeFile => 'Changer';

  @override
  String get soundUploadReuseNotice =>
      'N\'importe qui sur Divine peut utiliser ce son dans ses vidéos. Tu es crédité à chaque fois.';

  @override
  String get soundUploadShareAction => 'Partager le son';

  @override
  String get soundUploadShared =>
      'Ton son est en ligne et enregistré dans Sons.';

  @override
  String get soundUploadFailed => 'Impossible de partager ce son. Réessaie.';

  @override
  String get soundUploadSignInFirst => 'Connecte-toi pour partager un son.';

  @override
  String get soundUploadAccountRestricted =>
      'Ton compte est restreint, ce son n\'a donc pas pu être partagé.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Supprimer ce son ?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Il est à toi, il disparaît donc des listes de sons et des crédits de Divine pour tout le monde. Le fichier audio lui-même reste accessible à son lien pour l\'instant, et les vidéos qui l\'utilisent déjà gardent leur audio.';

  @override
  String get savedSoundDeleteForEveryone => 'Supprimer pour tout le monde';

  @override
  String get savedSoundRemoveLocallyOnly => 'Le retirer de Sons seulement';

  @override
  String get savedSoundDeleted => 'Son supprimé';

  @override
  String get savedSoundDeleteFailed =>
      'Impossible de supprimer ce son. Réessaie.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Tu ne peux supprimer que les sons que tu as partagés.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Réessayer d\'enregistrer dans Sons';

  @override
  String get crosspostingBenefitTitle => 'Emmène tes loops partout';

  @override
  String get crosspostingBenefitBody =>
      'Publie une fois sur Divine, partage directement sur Instagram. Tes gens sont déjà là-bas — va à leur rencontre. Chaque loop que tu envoies porte un petit lien vers la maison, pour que le prochain créateur nous trouve aussi.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Connecter $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Règle-le une fois';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Chaque nouveau loop que tu publies part vers $platform pour toi — sans taps en plus. Ne s\'applique qu\'aux loops publiés après l\'activation.';
  }

  @override
  String get crosspostingAutoEnable => 'Activer l\'automatique';

  @override
  String get settingsAccountTitle => 'Compte';

  @override
  String get settingsWhatYouSeeTitle => 'Ce que vous voyez';

  @override
  String get settingsCreateShareTitle => 'Créer et partager';

  @override
  String get settingsPrivacySafetyTitle => 'Confidentialité et sécurité';

  @override
  String get settingsAppPreferencesTitle => 'Préférences de l’application';

  @override
  String get settingsConnectionsTitle => 'Connexions';

  @override
  String get settingsHelpAboutTitle => 'Aide et à propos de Divine';

  @override
  String get settingsCreatorToolsSection => 'Outils de création';

  @override
  String get settingsNostrNetworkSection => 'Réseau Nostr';

  @override
  String get settingsAboutDivineSection => 'À propos de Divine';

  @override
  String get settingsAdvancedSection => 'Avancé';

  @override
  String get settingsAccountSubtitle =>
      'Connexion, identité, clés et données du compte';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Langue, sous-titres, affichage vidéo et filtres';

  @override
  String get settingsCreateShareSubtitle =>
      'Enregistrement, publication et outils de création';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Données d’utilisation, modération et comptes bloqués';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Apparence, langue, stockage et options avancées';

  @override
  String get settingsConnectionsSubtitle =>
      'Applications, relais, serveurs média et autorisations';

  @override
  String get settingsHelpAboutSubtitle =>
      'Assistance, informations légales et détails de l’application';

  @override
  String get settingsDiscordTitle => 'Rejoins notre serveur Discord';

  @override
  String get settingsDiscordSubtitle =>
      'Discute avec l’équipe et la communauté de Divine';

  @override
  String get settingsDiscordOpenError => 'Impossible d’ouvrir Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted loops',
      many: '$formatted loops',
      one: '$formatted loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      many: '$count personnes',
      one: '$count personne',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membres',
      many: '$count membres',
      one: '$count membre',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Voir tout';

  @override
  String get peopleListsLoadFailed => 'Impossible de charger cette liste.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Ajoute des personnes à une liste et leurs dernières vidéos arrivent dans un seul fil que tout le monde peut regarder.';

  @override
  String get peopleListsPublicNotice =>
      'Cette liste est publique. Tout le monde peut voir son nom, sa description et les personnes qui y figurent.';

  @override
  String get peopleListsPeopleLabel => 'Personnes';

  @override
  String get peopleListsPeopleNone => 'Aucune personne ajoutée';

  @override
  String get peopleListsSessionChanged =>
      'Ton compte ou ton accès à la liste a changé. Rouvre cette page pour continuer.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Privée, $count',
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
          'Reconnecte ces comptes dans les réglages de crosspost pour continuer à publier : $platforms.',
      many:
          'Reconnecte ces comptes dans les réglages de crosspost pour continuer à publier : $platforms.',
      one:
          'Reconnecte $platforms dans les réglages de crosspost pour continuer à publier.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Traduction automatique';

  @override
  String get ideasNeedIdeas => 'Besoin d’idées ?';

  @override
  String get ideasHide => 'Masquer les idées';

  @override
  String get ideasFromVideo => 'À partir de ma vidéo';

  @override
  String get ideasSurprise => 'Surprends-moi';

  @override
  String get ideasPrepare => 'Préparer les suggestions sur l’appareil';

  @override
  String get ideasUnavailable =>
      'Les idées vidéo sont indisponibles pour le moment. Essaie Surprends-moi.';

  @override
  String get ideasSourceVideo => 'À partir de ta vidéo';

  @override
  String get ideasSourceTranscript => 'À partir de ta transcription';

  @override
  String get ideasSourcePremade => 'Un peu d’inspiration';

  @override
  String get ideasUseBoth => 'Utiliser les deux';

  @override
  String get ideasMore => 'D’autres idées';

  @override
  String get ideasGenerateTranscript => 'Générer une transcription';

  @override
  String get ideasEditTranscript => 'Modifier la transcription';

  @override
  String get ideasTranscript => 'Transcription pour les idées';

  @override
  String get ideasTranscriptionNotice =>
      'La transcription utilise le service de Divine, avec un recours au traitement sur l’appareil. Les suggestions de texte restent sur ton téléphone. Cela n’ajoute pas de sous-titres à ta publication.';

  @override
  String get ideasApplied => 'Idée ajoutée. Fais-en la tienne.';

  @override
  String get ideasUndo => 'Annuler';

  @override
  String get ideasTitleOne => 'Un petit moment';

  @override
  String get ideasDescriptionOne => 'Envie de partager ça.';

  @override
  String get ideasTitleTwo => 'C’est parti';

  @override
  String get ideasDescriptionTwo => 'Un petit bout de ma journée.';

  @override
  String get ideasTitleThree => 'À regarder en boucle';

  @override
  String get ideasDescriptionThree => 'Un moment à garder.';

  @override
  String get ideasTitleFour => 'C’est moi qui l’ai fait';

  @override
  String get ideasDescriptionFour => 'Un petit quelque chose de ma part.';

  @override
  String get ideasTitleFive => 'Pas de grande explication';

  @override
  String get ideasDescriptionFive => 'Juste envie de partager.';

  @override
  String get ideasTitleSix => 'Un peu d’aujourd’hui';

  @override
  String get ideasDescriptionSix => 'Je laisse ça ici.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salons, $displayCount messages non lus',
      many: 'Salons, $displayCount messages non lus',
      one: 'Salons, $displayCount message non lu',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount à lire',
      many: '$displayCount à lire',
      one: '$displayCount à lire',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount messages non lus',
      many: '$displayCount messages non lus',
      one: '$displayCount message non lu',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomLatestMessage(String author, String message) {
    return '$author : $message';
  }

  @override
  String messagesRoomContributors(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount personnes',
      many: '$displayCount personnes',
      one: '$displayCount personne',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount messages',
      many: '$displayCount messages',
      one: '$displayCount message',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Dernières 24 h';

  @override
  String get messagesRoomLoading => 'Vérification de l’activité…';

  @override
  String get messagesRoomLoadFailed => 'Impossible de charger l’activité.';

  @override
  String get messagesRoomEmpty => 'Pas de messages récents. Dis bonjour.';

  @override
  String get messagesDirect => 'Messages directs';

  @override
  String get messagesRooms => 'Salons';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Salons ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Salons de test publics';

  @override
  String get messagesPublicTestDisclosure =>
      'Ces salons de test sont publics. Toute personne y ayant accès peut lire vos messages.';

  @override
  String get messagesNoRooms => 'Aucun salon pour le moment';

  @override
  String get messagesRoomConnectionError =>
      'Impossible d\'accéder à ce salon. Vérifie ta connexion et réessaie.';

  @override
  String get followedHashtagsTitle => 'Hashtags suivis';

  @override
  String get manageHashtags => 'Gérer les hashtags';

  @override
  String get followedHashtagsEmpty =>
      'Suivez un hashtag depuis sa page pour le retrouver ici.';

  @override
  String get soundRequestAction => 'Demander ce son';

  @override
  String get soundRequestTitle => 'Quelqu’un veut utiliser ton son';

  @override
  String get soundRequestDescription =>
      'Autorise la réutilisation du son de cette vidéo pour que tout le monde puisse créer avec.';

  @override
  String get soundRequestEnable => 'Autoriser la réutilisation du son';

  @override
  String get soundRequestSent => 'Son demandé';

  @override
  String get soundReadyTitle => 'Le son que tu as demandé est prêt';

  @override
  String get soundReadyDescription =>
      'Utilise-le dans ta prochaine vidéo ou enregistre-le dans ta bibliothèque de sons.';

  @override
  String get soundReadyUse => 'Utiliser ce son';

  @override
  String get soundReadySave => 'Enregistrer dans Mes sons';

  @override
  String get soundRequestSaved => 'Enregistré';

  @override
  String get inboxRequestsMarkAllReadShort => 'Tout marquer comme lu';

  @override
  String get inboxRequestsDismissed => 'Mises de côté';

  @override
  String get inboxRequestsDismissedEmpty => 'Aucune conversation mise de côté';

  @override
  String get inboxRequestDismiss => 'Mettre de côté';

  @override
  String get inboxRequestRestore => 'Restaurer';

  @override
  String get inboxThreadMarkRead => 'Marquer comme lu';

  @override
  String get inboxThreadMarkedRead => 'Marqué comme lu';

  @override
  String get videoEditorLayoutLabel => 'Disposition';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Disposer des clips en écran partagé';

  @override
  String get videoEditorMakeSquareLabel => 'Carré';

  @override
  String get videoEditorMakeVerticalLabel => 'Vertical';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Passer la vidéo en carré';

  @override
  String get videoEditorMakeVerticalSemanticLabel =>
      'Passer la vidéo en vertical';

  @override
  String get videoEditorMadeSquareAnnouncement =>
      'La vidéo est maintenant carrée';

  @override
  String get videoEditorMadeVerticalAnnouncement =>
      'La vidéo est maintenant verticale';

  @override
  String get videoEditorLayoutTitle => 'Disposition';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Fermer la disposition';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Placer la disposition';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Côte à côte';

  @override
  String get videoEditorLayoutPresetStacked => 'Superposés';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Trois rangées';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Un sur deux';

  @override
  String get videoEditorLayoutPresetGrid => 'Grille de quatre';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Trois côte à côte';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Deux sur un';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Un à côté de deux';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Deux à côté d\'un';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Un sur trois';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Image dans l\'image, en haut à gauche';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Image dans l\'image, en haut à droite';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Image dans l\'image, en bas à gauche';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Image dans l\'image, en bas à droite';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Côte à côte en biais';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Superposés en biais';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Trois rangées en biais';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Quatre côte à côte';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Quatre rangées';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Trois sur un';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Un à côté de trois';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Trois à côté d\'un';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Fenêtre ronde, en haut à gauche';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Fenêtre ronde, en haut à droite';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Fenêtre ronde, en bas à gauche';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Fenêtre ronde, en bas à droite';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Deux fenêtres rondes';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Trois fenêtres rondes';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Case $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Case $number, vide';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel =>
      'Remplacer le clip de la case';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Retirer le clip de la case';

  @override
  String get videoEditorLayoutGapLabel => 'Espacement';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Couleur de bordure';

  @override
  String get videoEditorLayoutApplying => 'Disposition en cours…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Étape $step sur $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Impossible de placer la disposition. Réessaie.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Certains clips n\'ont pas trouvé de place : toutes les cases sont pleines.';

  @override
  String userRowPosted(String time) {
    return 'Publié $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Quitter le groupe';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Membres du groupe';

  @override
  String get inboxRenameGroup => 'Renommer le groupe';

  @override
  String get inboxGroupNameLabel => 'Nom du groupe';

  @override
  String get inboxRenameGroupSave => 'Enregistrer';

  @override
  String get inboxRenameGroupFailed =>
      'Impossible de renommer le groupe. Réessaie.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Tu as renommé le groupe « $name »';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender a renommé le groupe « $name »';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Le groupe s\'appelle maintenant « $name »';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Quitter le groupe ?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Il disparaît de ta boîte de réception, et les nouveaux messages ne le feront pas revenir. Écris-y à nouveau pour le rejoindre. Les autres n\'en savent rien.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Quitter';

  @override
  String get inboxLeftGroup => 'Tu as quitté le groupe';

  @override
  String get listPrivateConversionTooLarge =>
      'Cette liste est trop grande pour devenir privée. Retire d’abord quelques vidéos. Tes modifications restent ici et n’ont pas été enregistrées.';

  @override
  String get listsDiscoveryLoadingLabel => 'Chargement des listes';

  @override
  String get listsDiscoveryEmpty =>
      'Aucune liste cette fois-ci. Tire pour actualiser.';

  @override
  String get listSearchPeopleUnavailable =>
      'Les listes de personnes sont indisponibles pour le moment.';

  @override
  String get listSearchVideosUnavailable =>
      'Les listes de vidéos sont indisponibles pour le moment.';

  @override
  String get authAccountCleanupFailed =>
      'Impossible d’effacer les données du compte précédent. Réessaie.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Rechercher des personnes';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Retirer $name de la liste';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Impossible de mettre à jour la liste. Réessaie.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Ajouter $name à la liste';
  }

  @override
  String get listMakePublicLabel => 'Rendre publique';

  @override
  String get listMakePublicSubtitle => 'Les autres peuvent voir cette liste';

  @override
  String get listVideoNotAdded =>
      'Ta liste a été créée, mais cette vidéo n’a pas été ajoutée.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Rendre cette liste privée supprime aussi ses collaborateurs.';

  @override
  String get listVideoPendingSync =>
      'Ta liste et ta vidéo sont enregistrées ici. La vidéo est en attente de synchronisation.';

  @override
  String get listRetrySync => 'Synchroniser maintenant';

  @override
  String get listRelayBlocked =>
      'Le relais a refusé cette modification. Tes modifications sont enregistrées sur cet appareil.';

  @override
  String get listConflictNotice =>
      'Cette liste a été modifiée ailleurs. Tes modifications locales sont toujours enregistrées ici.';

  @override
  String get listUseLatestVersion => 'Utiliser la dernière liste synchronisée';

  @override
  String get listDiscardDraftConfirmation =>
      'Tes modifications locales seront abandonnées et remplacées par la dernière liste synchronisée.';

  @override
  String get listDiscardLocalEdits => 'Abandonner les modifications locales';

  @override
  String get listPermissionsUnconfirmed =>
      'Impossible de confirmer ce changement. Réessaie.';

  @override
  String get listRecoveryPending =>
      'Cette liste a des modifications en attente de synchronisation.';

  @override
  String get listPermissionsRecoveryPending =>
      'Votre modification a été acceptée. Appuyez sur Synchroniser maintenant pour terminer son enregistrement. Les modifications sont suspendues jusque-là.';

  @override
  String get listRecoveryReadOnly =>
      'Certaines modifications enregistrées dans les listes de vidéos doivent être récupérées. Tu peux consulter les listes de vidéos, mais les modifications sont en pause.';

  @override
  String get listAddToLists => 'Ajouter aux listes';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'La suppression de ton compte est en cours, mais nous n’avons pas pu te déconnecter. Réessaie.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Ton compte Divine a été supprimé, mais ta session est toujours ouverte sur cet appareil. Réessaie.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Boucle lissée';

  @override
  String get videoEditorLoopRepairProgress => 'Alignement de ta boucle…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Boucle lissée. $seconds s retirées.';
  }

  @override
  String get notificationFromDivine => 'De Divine';

  @override
  String get announcementUnavailable => 'Cette annonce n’est plus disponible.';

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
  String get creatorHighlightLabel => 'Ton moment fort du jour';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Vidéos que tu as créées aujourd’hui : $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Jours de création cette semaine : $count. Continue comme ça.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total des vues à ce jour sur les vidéos que tu as publiées cette semaine : $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'La plus regardée de tes vidéos publiées cette semaine';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Vues à ce jour : $countString, et ça continue.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total des J\'aime à ce jour sur les vidéos que tu as publiées cette semaine : $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total des commentaires à ce jour sur les vidéos que tu as publiées cette semaine : $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Regarde tes stats';

  @override
  String get creatorHighlightInvite => 'Amène ta bande';

  @override
  String get inviteFriendsTitle => 'Amène ta bande';

  @override
  String get inviteFriendsMessageLabel => 'Ton message';

  @override
  String get inviteFriendsDefaultMessage =>
      'Tu te souviens de Vine ? C’est de retour et ils ont interdit l’IA !';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Ton lien est ajouté à la fin : $url';
  }

  @override
  String get inviteFriendsShare => 'Partager';

  @override
  String get inviteFriendsShareFailed =>
      'Impossible d\'ouvrir le partage. Réessaie.';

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
    return '$chat : $outcome';
  }

  @override
  String get collabRoomInviteDmBody =>
      'Faisons une vidéo ensemble ! Ouvre Divine, rejoins mon salon et filme ta partie.';

  @override
  String get collabRoomJoinDmBody =>
      'J\'en suis ! Trop hâte de filmer ma partie.';

  @override
  String get collabRoomDeclineDmBody =>
      'Pas pour cette fois. Amusez-vous bien !';

  @override
  String get collabRoomLeaveDmBody => 'J\'ai quitté notre salon vidéo.';

  @override
  String get collabRoomStartedDmBody =>
      'On tourne ! Ouvre Divine et filme ta partie.';

  @override
  String get collabRoomPostedDmBody =>
      'Notre vidéo est en ligne ! Merci d\'en avoir fait partie.';

  @override
  String get collabRoomCancelledDmBody => 'J\'ai annulé notre salon vidéo.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Notre salon vidéo a changé. Ouvre Divine pour voir les nouveautés.';

  @override
  String get collabRoomCameraMode => 'Ensemble';

  @override
  String get collabRoomTitle => 'Faites-le ensemble';

  @override
  String get collabRoomMissing => 'Ce salon n\'existe plus.';

  @override
  String get collabRoomYou => 'Toi';

  @override
  String get collabRoomHost => 'Hôte';

  @override
  String get collabRoomStatusInvited => 'Invité·e';

  @override
  String get collabRoomStatusJoined => 'Dedans';

  @override
  String get collabRoomStatusPartIn => 'Partie reçue';

  @override
  String get collabRoomStatusDeclined => 'Pas dispo';

  @override
  String get collabRoomStatusLeft => 'Parti·e';

  @override
  String get collabRoomStatusRemoved => 'Pas pour cette fois';

  @override
  String get collabRoomPickLayout => 'Choisis une mise en page';

  @override
  String get collabRoomStartButton => 'Lancer le tournage';

  @override
  String get collabRoomStartHint =>
      'Lance dès que quelqu\'un a rejoint. Les autres passent leur tour cette fois.';

  @override
  String get collabRoomWaitingForHost =>
      'En attente que l\'hôte lance le tournage.';

  @override
  String get collabRoomJoinButton => 'Rejoindre';

  @override
  String get collabRoomLeaveButton => 'Quitter le salon';

  @override
  String get collabRoomFilmPartButton => 'Filmer ma partie';

  @override
  String get collabRoomRefilmPartButton => 'La refilmer';

  @override
  String get collabRoomFilmHint =>
      'Chacun filme sa propre partie. Elle est recadrée à la forme de ta case.';

  @override
  String get collabRoomComposeButton => 'Assembler';

  @override
  String get collabRoomComposeWaiting =>
      'En attente des parties de tout le monde.';

  @override
  String get collabRoomSoundHint => 'Touche une partie pour garder son son.';

  @override
  String get collabRoomSoundSemanticLabel => 'Utiliser le son de cette partie';

  @override
  String get collabRoomRemoveMember => 'Retirer';

  @override
  String get collabRoomCancelButton => 'Annuler';

  @override
  String get collabRoomCancelConfirmTitle => 'Annuler cette vidéo ?';

  @override
  String get collabRoomCancelConfirmBody =>
      'Le salon ferme pour tout le monde.';

  @override
  String get collabRoomPickNewLayout =>
      'Quelqu\'un est parti. Choisis une mise en page pour celles et ceux qui restent.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Quelqu\'un est arrivé. Choisis une mise en page pour tout le monde.';

  @override
  String get collabRoomComposing => 'Assemblage en cours…';

  @override
  String get collabRoomComposeFailed =>
      'Impossible d\'assembler la vidéo. Réessaie.';

  @override
  String get collabRoomPosted =>
      'Cette vidéo est en ligne. Bravo à toute l\'équipe !';

  @override
  String get collabRoomCancelled => 'Ce salon a été annulé.';

  @override
  String get collabRoomActionFailed =>
      'Ça n\'est pas passé. Vérifie ta connexion et réessaie.';

  @override
  String get collabRoomRemovedYou => 'Tu n\'es pas de celle-ci.';

  @override
  String get collabRoomDeclinedYou => 'Tu as décliné celle-ci.';

  @override
  String get collabRoomPartSent =>
      'Ta partie est arrivée. L\'hôte assemble tout.';

  @override
  String get collabRoomPartTitle => 'Ta partie';

  @override
  String get collabRoomPartRendering => 'Préparation de ta partie…';

  @override
  String get collabRoomPartRenderFailed => 'Impossible de préparer ta partie.';

  @override
  String get collabRoomPartSendButton => 'Envoyer ma partie';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Envoi de ta partie… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Envoyée. Prête à partir.';

  @override
  String get collabRoomInviteAgain => 'Réinviter';

  @override
  String get collabRoomLeaveConfirmTitle => 'Quitter ce salon ?';

  @override
  String get collabRoomLeaveConfirmBody => 'Seul l\'hôte peut te réinviter.';

  @override
  String get collabRoomPartSendFailed =>
      'Impossible d\'envoyer ta partie. Réessaie.';

  @override
  String get collabRoomLobbyTitle => 'Faire une vidéo ensemble';

  @override
  String get collabRoomLobbyBody =>
      'Invite jusqu\'à 3 ami·es. Chacun filme sa propre partie, et tout se retrouve dans une vidéo en écran partagé.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Jusqu\'à 3 ami·es. Une seule vidéo en écran partagé.';

  @override
  String get collabRoomLobbyInvite => 'Inviter des ami·es';

  @override
  String get collabRoomInvitePickerTitle => 'Qui en est ?';

  @override
  String get collabRoomTileHosting => 'Ton salon';

  @override
  String get collabRoomTileGuest => 'Le salon d\'un·e ami·e';

  @override
  String collabRoomTileOwner(String name) {
    return 'Le salon de $name';
  }

  @override
  String get collabRoomTileInvited => 'Tu as une invitation';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Tournage des parties · $done sur $total';
  }

  @override
  String get collabRoomPhaseLobby => 'En attente de participants';

  @override
  String get collabRoomPhaseReady => 'Tout est prêt pour le tournage';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'En attente que l\'hôte lance le tournage';

  @override
  String get collabRoomCreateFailed =>
      'Impossible d\'envoyer les invitations. Réessaie.';

  @override
  String get collabRoomInviteCardTitle => 'Faisons une vidéo ensemble';

  @override
  String get collabRoomInviteCardBody =>
      'Rejoins le salon, et chacun filme sa propre partie.';

  @override
  String get collabRoomOpenButton => 'Ouvrir le salon';

  @override
  String get collabRoomCallMute => 'Couper le micro';

  @override
  String get collabRoomCallUnmute => 'Réactiver le micro';

  @override
  String get collabRoomCallCameraOn => 'Activer la caméra';

  @override
  String get collabRoomCallCameraOff => 'Couper la caméra';

  @override
  String get collabRoomCallConnecting => 'Connexion de ton appel…';

  @override
  String get collabRoomCallFailed =>
      'Impossible de lancer l\'appel. Vérifie que Divine peut utiliser ton micro.';

  @override
  String get collabRoomCallUnreachable =>
      'Impossible de joindre les autres. Vérifie ta connexion et réessaie.';

  @override
  String get collabRoomCallJoin => 'Rejoindre l\'appel';

  @override
  String get collabRoomCallCameraFailed => 'Impossible d\'activer ta caméra.';

  @override
  String get collabRoomCallMuted => 'Micro coupé';

  @override
  String get collabRoomSwapSeatHint =>
      'Touche deux places dans la mise en page pour les échanger.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Échanger cette place';

  @override
  String get collabRoomArrangementSideBySide => 'Côte à côte';

  @override
  String get collabRoomArrangementSeries => 'L\'une après l\'autre';

  @override
  String get collabRoomPartLengthLabel => 'Chaque partie';

  @override
  String get collabRoomSwapOrderHint =>
      'Touche deux parties pour changer leur ordre.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Chacun filme sa propre partie, jusqu\'à $seconds s. Elles passent l\'une après l\'autre.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Toutes les parties sont là. Assemble-les !';

  @override
  String get badgeDiscoveryTitle => 'Les badges rassemblent';

  @override
  String get badgeDiscoveryBody =>
      'Tout le monde peut créer et décerner des badges. Tu choisis ceux qui apparaissent sur ton profil. Explore un badge pour découvrir sa communauté et suivre ses membres.';

  @override
  String get badgeDiscoveryMyBadges => 'Mes badges';

  @override
  String get badgeDiscoveryEmpty =>
      'Aucune communauté trouvée pour le moment. Tire vers le bas pour réessayer.';

  @override
  String get badgeCommunityFollowHint =>
      'Ajoute les vidéos de la communauté à ton fil Abonnements. Suis les personnes individuellement.';

  @override
  String get badgeOfficialLabel => 'Officiel';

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
    return 'En savoir plus sur $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Vidéos de $badgeName';
  }

  @override
  String get menuBarEdit => 'Édition';

  @override
  String get menuBarUndo => 'Annuler';

  @override
  String get menuBarRedo => 'Rétablir';

  @override
  String get menuBarCut => 'Couper';

  @override
  String get menuBarCopy => 'Copier';

  @override
  String get menuBarPaste => 'Coller';

  @override
  String get menuBarSelectAll => 'Tout sélectionner';

  @override
  String get menuBarView => 'Présentation';

  @override
  String get menuBarVideo => 'Vidéo';

  @override
  String get menuBarPreviousVideo => 'Vidéo précédente';

  @override
  String get menuBarNextVideo => 'Vidéo suivante';

  @override
  String get menuBarPlayPause => 'Lecture/Pause';

  @override
  String get menuBarMute => 'Couper le son';

  @override
  String get menuBarUnmute => 'Réactiver le son';

  @override
  String get menuBarWindow => 'Fenêtre';

  @override
  String get menuBarHelp => 'Aide';

  @override
  String get emailConfirmationTitle => 'Confirme ton e-mail';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'On t\'a envoyé un lien à $email. Appuie dessus pour débloquer les messages et pouvoir toujours revenir dans ton compte.';
  }

  @override
  String get emailConfirmationResendButton => 'Renvoyer l\'e-mail';

  @override
  String emailConfirmationNotice(String email) {
    return 'Tu y es ! Consulte $email pour confirmer ton compte.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Confirmation demandée. Vérifie ta boîte mail.';

  @override
  String get emailConfirmationResendFailed =>
      'L\'envoi n\'a pas marché. Réessaie dans un instant.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Confirme ton e-mail pour envoyer des messages';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Appuie sur le lien envoyé à $email. Ensuite, les messages sont à toi.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Cherche le lien de confirmation dans ta boîte de réception.';

  @override
  String get emailConfirmationDone =>
      'E-mail confirmé. Les messages sont débloqués.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-mail confirmé.';

  @override
  String get emailConfirmationAddEmailTitle => 'Ajoute un e-mail';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Ton compte n\'a pas d\'e-mail pour l\'instant. Ajoutes-en un pour pouvoir toujours y revenir.';

  @override
  String get emailConfirmationAddEmailButton => 'Ajouter un e-mail';

  @override
  String get emailConfirmationSendBlocked =>
      'Confirme ton e-mail pour envoyer des messages.';

  @override
  String get emailConfirmationCapReached =>
      'C\'est la limite horaire pour les nouveaux comptes. Confirme ton e-mail pour la lever.';

  @override
  String get findPeopleTitle => 'Trouver des personnes';

  @override
  String get findPeopleDescription =>
      'Suis des créateurs actifs et des archives Vine restaurées.';

  @override
  String get findPeopleSuggested => 'Suggestion pour toi';

  @override
  String get findPeopleArchive => 'Archive Vine restaurée';

  @override
  String get findPeopleEmpty =>
      'Plus de suggestions pour le moment. Essaie de rechercher quelqu’un.';

  @override
  String get findPeopleDismiss => 'Masquer la suggestion';

  @override
  String get findPeopleLoadMore => 'Afficher plus';

  @override
  String get findPeopleContinueWatching => 'Continuer à regarder';

  @override
  String get settingsSearchHint => 'Rechercher dans les paramètres';

  @override
  String get settingsSearchNoResults =>
      'Aucun paramètre trouvé. Essaie un autre mot.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'taille de police zoom agrandir réduire lettres plus grandes plus petites accessibilité';

  @override
  String get settingsSearchAppearanceKeywords =>
      'thème mode sombre mode clair couleurs';

  @override
  String get libraryBackupTitle => 'Sauvegarde de la bibliothèque';

  @override
  String get settingsStorageBackupDescription =>
      'Transfère tes clips et brouillons sur un autre appareil. Leurs Content Credentials les accompagnent.';

  @override
  String get settingsStorageBackupButton => 'Sauvegarder ou restaurer';

  @override
  String get libraryBackupIntro =>
      'Enregistre tes clips et brouillons dans un seul fichier, puis restaure-le sur un autre appareil. Les Content Credentials restent avec tes clips.';

  @override
  String get libraryBackupEncryptionNote =>
      'Le fichier est chiffré. Seul ton compte peut l\'ouvrir.';

  @override
  String get libraryBackupBackUpButton => 'Sauvegarder la bibliothèque';

  @override
  String get libraryBackupRestoreButton => 'Restaurer une sauvegarde';

  @override
  String get libraryBackupPreparing => 'Préparation de ta bibliothèque…';

  @override
  String get libraryBackupWriting => 'Enregistrement de la sauvegarde…';

  @override
  String get libraryBackupReading => 'Ouverture de la sauvegarde…';

  @override
  String get libraryBackupRestoring => 'Restauration de la bibliothèque…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done sur $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Garde Divine ouvert jusqu\'à la fin.';

  @override
  String get libraryBackupSavedTitle => 'Sauvegarde enregistrée';

  @override
  String get libraryBackupRestoredTitle => 'Bibliothèque restaurée';

  @override
  String get libraryBackupSizeLabel => 'Taille';

  @override
  String get libraryBackupLeftOutTitle => 'Certains clips restent en dehors';

  @override
  String get libraryBackupLeftOutIntro =>
      'Une sauvegarde ne contient que des clips avec leurs Content Credentials et des brouillons dont tous les clips en ont, pour que tout ce qu\'elle restaure prouve toujours avoir été filmé avec Divine. Ces éléments ne peuvent pas y entrer :';

  @override
  String get libraryBackupLeftOutLabel => 'Clips exclus';

  @override
  String get libraryBackupBackUpRestButton => 'Sauvegarder le reste';

  @override
  String get libraryBackupNothingLeft =>
      'Rien ne peut encore entrer dans une sauvegarde.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Son fichier vidéo n\'est plus sur cet appareil.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Ses Content Credentials n\'ont pas pu être ajoutés pour l\'instant, peut-être parce que tu es hors ligne. Refais une sauvegarde plus tard pour l\'inclure.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Cette version de Divine ne peut pas ajouter de Content Credentials.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Les clips en stop motion sont faits de photos, qui ne peuvent pas porter de Content Credentials.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Il n\'a pas de Content Credentials, et Divine ne peut pas les ajouter après coup.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Ses Content Credentials ne confirment pas qu\'il a été filmé avec Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Brouillons exclus';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Un de ses clips n\'est plus sur cet appareil.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Les Content Credentials d\'un de ses clips n\'ont pas pu être ajoutés pour l\'instant, peut-être parce que tu es hors ligne. Refais une sauvegarde plus tard pour l\'inclure.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Un de ses clips n\'a pas de Content Credentials, et Divine ne peut pas les ajouter après coup.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Les Content Credentials d\'un de ses clips ne confirment pas qu\'il a été filmé avec Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Déjà sur cet appareil';

  @override
  String get libraryBackupUnreadableLabel => 'Ignorés, illisibles';

  @override
  String get libraryBackupUnprovenLabel =>
      'Ignorés, sans Content Credentials valides';

  @override
  String get libraryBackupDoneButton => 'Terminé';

  @override
  String get libraryBackupUnavailable =>
      'Ton compte n\'est pas encore prêt. Réessaie dans un instant.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Il n\'y a encore rien à sauvegarder.';

  @override
  String get libraryBackupSignerFailed =>
      'Impossible d\'accéder à la clé de ton compte. Vérifie ta connexion et réessaie.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Impossible de vérifier les Content Credentials. Connecte-toi à Internet et réessaie.';

  @override
  String get libraryBackupWrongAccount =>
      'Cette sauvegarde appartient à un autre compte. Connecte-toi avec ce compte pour la restaurer.';

  @override
  String get libraryBackupNotABackup =>
      'Ce fichier n\'est pas une sauvegarde Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Cette sauvegarde vient d\'une version plus récente de Divine. Mets l\'app à jour et réessaie.';

  @override
  String get libraryBackupDamaged =>
      'Cette sauvegarde est endommagée. Rien n\'a été restauré.';

  @override
  String get libraryBackupStorageFailed =>
      'Impossible de lire ou d\'écrire le fichier. Vérifie qu\'il reste assez d\'espace et réessaie.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Les paramètres de contenu NSFW sont gérés sur divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Cette vidéo est soumise à une limite d’âge. Gérez les paramètres de contenu pour adultes sur divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine ne tolère aucun contenu répréhensible ni aucun utilisateur abusif.';

  @override
  String get cameraTipsOpenLabel => 'Astuces de 6 secondes';

  @override
  String get cameraTipsSheetTitle => 'Astuces de 6 secondes';

  @override
  String get cameraTipsAttribution => 'Tutos par @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Pour cet outil';

  @override
  String get cameraTipsMoreSection => 'Plus d\'astuces de 6 secondes';

  @override
  String get cameraTipsAllSection => 'Voir les tutos de 6 secondes';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Impossible de charger les tutos vidéo';

  @override
  String get cameraTipsLoadErrorRetry => 'Réessayer';

  @override
  String get cameraTipsEmptyMessage =>
      'Reviens bientôt pour de nouveaux tutos de 6 secondes de @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Lire le tuto';

  @override
  String get cameraTipsPauseVideoLabel => 'Mettre le tuto en pause';

  @override
  String get cameraTipsClosePlayerLabel => 'Fermer le lecteur du tuto';

  @override
  String get cameraTipsFullscreenLabel => 'Regarder le tuto en plein écran';

  @override
  String get cameraTipsExitFullscreenLabel => 'Quitter le plein écran';

  @override
  String get cameraTipsLoadingLabel => 'Chargement des tutos';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Musique : $work par $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Créateur';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author sur $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licence';

  @override
  String get cameraTipsCreditEdited => 'Modifiée pour ce tuto';

  @override
  String get cameraTipsVideoUnavailable => 'Aperçu indisponible pour le moment';

  @override
  String get cameraTipsQuickTipCapture =>
      'Appuie ou maintiens le déclencheur pour filmer jusqu\'à 6 secondes, puis peaufine dans l\'éditeur.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Appuie sur le déclencheur pour capturer image par image et créer une animation en boucle.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Invite des amis à filmer ensemble une boucle de 6 secondes en écran partagé.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Appuie et maintiens n\'importe où sur l\'aperçu carré pour tourner des boucles instantanées de 6 secondes.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Chaque vidéo Divine est filmée dans l\'app pour garder un fil créé par des humains.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Découpe des clips, ajoute des sons, dessine ou pose des stickers — ton brouillon reste en sécurité.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Personnalise tes textes et glisse-les où tu veux sur l\'image.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Dessine directement sur ta vidéo, mets des moments en valeur ou masque des zones.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Ajoute des mentions, des thèmes ou des stickers de réponse pour inviter les autres dans ta boucle.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Superpose musique, sons personnalisés ou voix off et cale-les sur tes clips.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Organise tes clips en écran partagé ou détache-les en vignettes flottantes.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Combine effets visuels, filtres et réglages couleur pour donner un style unique à ta boucle.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Appuie ou maintiens pour filmer';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Appuie pour capturer une image';

  @override
  String get videoRecorderShutterHintClassic =>
      'Appuie et maintiens n\'importe où pour filmer';

  @override
  String get walletTitle => 'Portefeuille';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu et Zaps';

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
      'Le portefeuille n’est pas disponible pour ce compte.';

  @override
  String get walletApprovalNeededTitle =>
      'Approuver la configuration du portefeuille';

  @override
  String get walletApprovalNeededBody =>
      'Votre signataire a besoin de votre autorisation pour configurer votre portefeuille Cashu.';

  @override
  String get walletApprovalNeededAction => 'Réessayer';

  @override
  String get walletPendingRecoveryNotice =>
      'Vérification d’un paiement précédent en arrière-plan. Actualisez si votre solde semble incomplet.';

  @override
  String get walletRefreshTooltip => 'Actualiser le portefeuille';

  @override
  String get walletDepositAction => 'Déposer';

  @override
  String get walletWithdrawAction => 'Retirer';

  @override
  String get walletReceiveTokenAction => 'Recevoir un jeton';

  @override
  String get walletSendTokenAction => 'Envoyer un jeton';

  @override
  String get walletDepositTitle => 'Déposer via Lightning';

  @override
  String get walletAmountSatsLabel => 'Montant (sats)';

  @override
  String get walletCreateInvoiceAction => 'Créer une facture';

  @override
  String get walletInvoiceReadyTitle => 'Facture Lightning';

  @override
  String get walletCopyInvoiceAction => 'Copier la facture';

  @override
  String get walletInvoiceCopied => 'Facture copiée dans le presse-papiers';

  @override
  String get walletCheckPaymentAction => 'Vérifier le paiement';

  @override
  String get walletDismissAction => 'Fermer';

  @override
  String get walletWithdrawTitle => 'Payer une facture Lightning';

  @override
  String get walletInvoiceInputLabel => 'Facture BOLT11';

  @override
  String get walletPayInvoiceAction => 'Payer la facture';

  @override
  String get walletReceiveTokenTitle => 'Encaisser un jeton Cashu';

  @override
  String get walletTokenInputLabel => 'Jeton Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Encaisser';

  @override
  String get walletSendTokenTitle => 'Créer un jeton Cashu';

  @override
  String get walletExportTokenAction => 'Créer un jeton';

  @override
  String get walletExportedTokenTitle => 'Jeton Cashu prêt';

  @override
  String get walletCopyTokenAction => 'Copier le jeton';

  @override
  String get walletTokenCopied => 'Jeton copié dans le presse-papiers';

  @override
  String get walletLightningAddressCopied => 'Adresse Lightning copiée';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'Aucun mint configuré pour le moment.';

  @override
  String get walletAddMintAction => 'Ajouter un mint';

  @override
  String get walletAddMintTitle => 'Ajouter un mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL du mint';

  @override
  String get walletHistorySectionTitle => 'Activité récente';

  @override
  String get walletHistoryEmpty =>
      'Aucune activité du portefeuille pour le moment.';

  @override
  String get walletHistoryReceived => 'Reçu';

  @override
  String get walletHistorySent => 'Envoyé';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ajoutés à votre portefeuille',
      many: '$count sats ajoutés à votre portefeuille',
      one: '$count sat ajouté à votre portefeuille',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Facture pas encore payée. Payez-la puis vérifiez à nouveau.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats encaissés',
      many: '$count sats encaissés',
      one: '$count sat encaissé',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Jeton de $count sats créé',
      many: 'Jeton de $count sats créé',
      one: 'Jeton de $count sat créé',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats payés',
      many: '$count sats payés',
      one: '$count sat payé',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'Le paiement est en attente de confirmation.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Le statut du paiement est incertain — les fonds peuvent être encore en cours d’envoi. Actualisez votre portefeuille avant de réessayer.';

  @override
  String get walletFeedbackMintAdded => 'Mint ajouté';

  @override
  String get walletPaymentInsufficientBalance =>
      'Solde en sats insuffisant pour couvrir le montant et les frais.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Cette personne ne peut pas recevoir de Zaps.';

  @override
  String get walletGenericError => 'L’opération du portefeuille a échoué';

  @override
  String get walletNotReadyError =>
      'Le portefeuille n’est pas encore prêt. Ouvrez Portefeuille dans Paramètres pour terminer la configuration.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Envoyer un Zap à $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Envoyer un Zap';

  @override
  String get zapCustomAmountLabel => 'Montant personnalisé (sats)';

  @override
  String get zapCommentLabel => 'Note (peut être publique)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Envoyer $count sats',
      many: 'Envoyer $count sats',
      one: 'Envoyer $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Solde insuffisant. Déposez des sats via Lightning pour continuer.';

  @override
  String get zapAddSatsAction => 'Ajouter des sats via Lightning';

  @override
  String get zapSendingLabel => 'Envoi du Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats envoyés',
      many: '$count sats envoyés',
      one: '$count sat envoyé',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap en attente de confirmation';

  @override
  String get zapUncertainTitle => 'Statut du Zap incertain';

  @override
  String get zapUncertainBody =>
      'Ce paiement peut encore être en cours. Ne réessayez pas aveuglément — actualisez votre portefeuille avant de renvoyer.';

  @override
  String get zapFailedTitle => 'Échec du Zap';

  @override
  String get zapDoneAction => 'Terminé';

  @override
  String get zapRetryAction => 'Réessayer';

  @override
  String get zapCancelAction => 'Annuler';

  @override
  String get walletPaymentSendingDisabled =>
      'L’envoi de Zaps est désactivé pour ce compte.';

  @override
  String get walletPaymentInvalidInput =>
      'Veuillez vérifier la facture ou le jeton puis réessayer.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Déplacez d’abord les fonds de votre portefeuille';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Votre portefeuille contient encore des sats ecash. Retirez ou exportez votre solde avant de supprimer ce compte — les clés de signature supprimées ne peuvent pas être récupérées.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Un paiement du portefeuille est encore en cours de règlement en arrière-plan. Ouvrez votre portefeuille et actualisez-le jusqu’à la fin avant de supprimer ce compte.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Vous avez un jeton Cashu exporté qui n’a pas encore été réclamé. Vérifiez son statut ou reprenez-le avant de supprimer ce compte.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Un fichier de portefeuille local existe sur cet appareil, mais sa clé de chiffrement n’a pas pu être lue. Vérifiez votre portefeuille avant de supprimer ce compte.';

  @override
  String get walletOpenWalletAction => 'Ouvrir le portefeuille';

  @override
  String get walletCustodyDisclosure =>
      'Les soldes ecash sont détenus par votre mint Cashu, pas par Divine. Divine ne peut pas récupérer de fonds si un mint ferme ou cesse d’honorer les jetons.';

  @override
  String get walletWithdrawOnlyNotice =>
      'L’envoi de Zaps et les nouveaux dépôts sont désactivés pour ce compte. Vous pouvez toujours retirer ou exporter votre solde restant.';

  @override
  String get walletTakeBackTokenAction => 'Reprendre';

  @override
  String get walletReviewPaymentAction => 'Vérifier le paiement';

  @override
  String get walletReviewTokenAction => 'Vérifier le jeton';

  @override
  String get walletPreviewAmountLabel => 'Montant';

  @override
  String get walletWithdrawFeeReserveLabel => 'Réserve de frais max';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Modifier';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Ce jeton provient d’un mint inconnu ($mintHost). N’encaissez que les jetons provenant de mints de confiance.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Vous avez une facture de dépôt Lightning active qui n’a pas encore expiré. Ouvrez votre portefeuille et vérifiez le paiement avant de supprimer ce compte.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Votre portefeuille contient encore $count sats. Retirez ou exportez votre solde avant de supprimer ce compte — les clés de signature supprimées ne peuvent pas être récupérées.',
      many:
          'Votre portefeuille contient encore $count sats. Retirez ou exportez votre solde avant de supprimer ce compte — les clés de signature supprimées ne peuvent pas être récupérées.',
      one:
          'Votre portefeuille contient encore $count sat. Retirez ou exportez votre solde avant de supprimer ce compte — les clés de signature supprimées ne peuvent pas être récupérées.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Supprimer quand même';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Perdre définitivement les fonds du portefeuille ?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'La suppression de ce compte efface définitivement ses clés de signature. Tout solde ecash restant ou paiement en cours sera perdu à jamais et ne pourra pas être récupéré par Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La suppression de ce compte efface définitivement ses clés de signature. Vos $count sats restants seront perdus à jamais et ne pourront pas être récupérés par Divine.',
      many:
          'La suppression de ce compte efface définitivement ses clés de signature. Vos $count sats restants seront perdus à jamais et ne pourront pas être récupérés par Divine.',
      one:
          'La suppression de ce compte efface définitivement ses clés de signature. Votre $count sat restant sera perdu à jamais et ne pourra pas être récupéré par Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Supprimer et perdre les fonds';

  @override
  String get yearInReviewTitle => '2026 en boucles';

  @override
  String get yearInReviewUnavailable => 'Ton récap est indisponible.';

  @override
  String yearInReviewThrough(String date) {
    return 'Jusqu’au $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Afficher mes stats';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mon top $countString des vidéos par nombre de J’aime',
      many: 'Mon top $countString des vidéos par nombre de J’aime',
      one: 'Ma vidéo avec le plus de J’aime',
      zero: 'Mon top $countString des vidéos par nombre de J’aime',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'On se retrouve dans la prochaine boucle.';

  @override
  String get yearInReviewPreview => 'Créer mon récap';

  @override
  String get yearInReviewSharePost => 'Partager la publication';

  @override
  String get yearInReviewPublicPost =>
      'Tout le monde peut voir et partager cette publication.';

  @override
  String get yearInReviewPost => 'Publier sur Divine';

  @override
  String get yearInReviewCommunity => 'L’année de Divine en boucles';

  @override
  String get yearInReviewPosts => 'Vidéos que j’ai publiées';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Personnes qui ont regardé depuis le $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Certaines vidéos étaient indisponibles et ont été retirées du récap.';

  @override
  String get watchHistoryTitle => 'Historique';

  @override
  String get watchHistorySettingsSubtitle =>
      'Les vidéos que tu as regardées sur cet appareil';

  @override
  String get watchHistoryEmptyTitle => 'Rien de regardé pour l\'instant';

  @override
  String get watchHistoryEmptyMessage =>
      'Les vidéos que tu regardes apparaissent ici, pour que tu puisses les retrouver.';

  @override
  String get watchHistoryClearLabel => 'Effacer l\'historique';

  @override
  String get watchHistoryClearConfirmTitle => 'Effacer ton historique ?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Il sera supprimé de cet appareil, et c\'est irréversible. Des vidéos que tu as déjà vues peuvent réapparaître dans tes fils.';

  @override
  String get watchHistoryClearConfirmButton => 'Effacer';

  @override
  String get watchHistoryClearFailed =>
      'Impossible d\'effacer ton historique. Réessaie.';

  @override
  String get desktopRailActivity => 'Activité';

  @override
  String get desktopRailLibrary => 'Bibliothèque';

  @override
  String get desktopRailCreate => 'Créer';

  @override
  String get desktopToggleAutoAdvance => 'Passage automatique';

  @override
  String get desktopToggleReactions => 'Réactions';

  @override
  String get desktopAboutMadeWith => 'Créé avec';

  @override
  String get desktopProvenanceVerified => 'Vérifié';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Filmé avec la caméra de Divine et signé sur l’appareil.';

  @override
  String get desktopProvenanceHowWeVerify => 'Comment on vérifie';

  @override
  String get desktopMenuComment => 'Commenter';

  @override
  String get desktopCopyLink => 'Copier le lien';

  @override
  String get desktopShareTitle => 'Partager le loop';

  @override
  String get desktopShareSendTo => 'Envoyer à';

  @override
  String get desktopShareSaveToLibrary => 'Enregistrer dans la bibliothèque';

  @override
  String get desktopShareEscToClose => 'Échap pour fermer';

  @override
  String get desktopCreatorLatestLoops => 'Derniers loops';

  @override
  String get desktopCreatorOpenProfile => 'Ouvrir le profil';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Suivi par $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Suivi par $first et $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Suivi par $first, $second et $count de plus';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Profil confirmé';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Voir comment ce profil est confirmé';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Ce profil a confirmé le contrôle des comptes ci-dessous.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation confirme le contrôle des comptes liés, pas l\'identité légale.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Ouvrir le profil $platform de $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Comptes liés';
}
