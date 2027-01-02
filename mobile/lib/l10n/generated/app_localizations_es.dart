// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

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
  String get homeNewCreator => 'Nuevo creador';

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
    return '¿Cambiar a $account para abrir este mensaje?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Mensajes directos';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Muestra una notificación sin el nombre del remitente ni el texto del mensaje.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Este mensaje no está disponible.';

  @override
  String get devOptionsClipRecovery => 'Recuperación de clips';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Encuentra grabaciones guardadas en otra cuenta y archivos de vídeo a los que ya no hace referencia ningún registro.';

  @override
  String get devOptionsClipRecoveryScan => 'Analizar';

  @override
  String get devOptionsClipRecoveryFailure => 'La recuperación de clips falló';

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
      other: '$drafts borradores',
      one: '$drafts borrador',
    );
    return 'Visible ahora: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Ocultos en otras cuentas';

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
      other: '$drafts borradores',
      one: '$drafts borrador',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Mover a esta cuenta';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Archivos sin referencia: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Reconstruir en la biblioteca';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nada que recuperar';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips recuperados',
      one: '$count clip recuperado',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Informe de recuperación copiado';

  @override
  String get devOptionsStorageFootprint => 'Uso de almacenamiento';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Todos los directorios en los que escribe la app. Borrar la caché solo libera una parte.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Medir';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Total: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied =>
      'Informe de almacenamiento copiado';

  @override
  String get devOptionsStorageFootprintFailure =>
      'No se pudo medir el almacenamiento';

  @override
  String get feedTuningMoreLabel => 'Más como esto';

  @override
  String get feedTuningLessLabel => 'Menos como esto';

  @override
  String get feedTuningUndo => 'Deshacer';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Abrir el vídeo referenciado';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsSecureAccount => 'Asegurá tu cuenta';

  @override
  String get settingsSessionExpired => 'Sesión vencida';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Iniciá sesión de nuevo para recuperar el acceso total';

  @override
  String get settingsAccountRestoreFailed => 'No se pudo restaurar la cuenta';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'No pudimos desbloquear esa cuenta en este dispositivo. Volver a iniciar sesión en ella significa cerrar la sesión de la que estás usando ahora.';

  @override
  String get settingsCreatorAnalytics => 'Analíticas del creador';

  @override
  String get settingsSupportCenter => 'Centro de soporte';

  @override
  String get settingsNotifications => 'Notificaciones';

  @override
  String get settingsBlueskyPublishing => 'Publicación en Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Gestioná las publicaciones cruzadas a Bluesky';

  @override
  String get settingsNostrSettings => 'Ajustes de Nostr';

  @override
  String get settingsIntegratedApps => 'Apps integradas';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Apps de terceros aprobadas que funcionan dentro de Divine';

  @override
  String get settingsExperimentalFeatures => 'Funciones experimentales';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Novedades que pueden fallar—probalas si te pica la curiosidad.';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get settingsIntegrationPermissions => 'Permisos de integración';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Revisá y revocá las integraciones que autorizaste';

  @override
  String settingsVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get settingsVersionEmpty => 'Versión';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'El modo desarrollador ya está activado';

  @override
  String get settingsDeveloperModeEnabled => '¡Modo desarrollador activado!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Te faltan $count toques para activar el modo desarrollador';
  }

  @override
  String get settingsShareDivine => 'Compartí Divine con tus amigos';

  @override
  String get settingsSwitchAccount => 'Cambiar de cuenta';

  @override
  String get settingsAddAnotherAccount => 'Agregar otra cuenta';

  @override
  String get settingsAccountSwitchFailed =>
      'No se pudieron cambiar las cuentas. Inténtalo de nuevo.';

  @override
  String get settingsUnsavedDraftsTitle => 'Borradores sin guardar';

  @override
  String get settingsUploadInProgressTitle => 'Subida en curso';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'videos',
      one: 'video',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tus videos quedan como borradores',
      one: 'tu video queda como borrador',
    );
    return 'Todavía tenés $count $_temp0 subiendo. Cambiar de cuenta detiene la subida: $_temp1 en esta cuenta.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'borradores sin guardar',
      one: 'borrador sin guardar',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tus borradores',
      one: 'tu borrador',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'los',
      one: 'lo',
    );
    return 'Tenés $count $_temp0. Cambiar de cuenta va a mantener $_temp1, pero quizás quieras publicar o revisar$_temp2 primero.';
  }

  @override
  String get settingsCancel => 'Cancelar';

  @override
  String get settingsSwitchAnyway => 'Cambiar igual';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'La sesión de esa cuenta caducó. Volver a entrar en ella significa cerrar la sesión de la que estás usando ahora.';

  @override
  String get settingsAppVersionLabel => 'Versión de la app';

  @override
  String get settingsAppLanguage => 'Idioma de la app';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (predeterminado del dispositivo)';
  }

  @override
  String get settingsAppLanguageTitle => 'Idioma de la app';

  @override
  String get settingsAppLanguageDescription =>
      'Elegí el idioma para la interfaz de la app';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Usar el idioma del dispositivo';

  @override
  String get settingsGeneralTitle => 'Ajustes generales';

  @override
  String get settingsContentSafetyTitle => 'Contenido y seguridad';

  @override
  String get settingsPrivacySubtitle => 'Elegí qué datos de uso compartís';

  @override
  String get privacySettingsAnalyticsSection => 'Analíticas';

  @override
  String get privacySettingsShareUsage => 'Compartir datos de uso';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Nos ayuda a ver qué usa la gente de verdad. Si lo apagás, se borran los datos en espera de este dispositivo. Los reportes de fallas se siguen enviando para que podamos corregir errores.';

  @override
  String get privacySettingsSaveFailed =>
      'No pudimos guardar eso. Los datos de uso quedan desactivados por ahora.';

  @override
  String get privacySettingsMessagesSection => 'Mensajes';

  @override
  String get privacySettingsTypingIndicators => 'Indicadores de escritura';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Mirá cuándo alguien te está escribiendo. Cuando una actualización permita que Divine lo comparta, los demás también van a ver cuándo estás escribiendo vos.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'No pudimos guardar eso. Los indicadores de escritura quedan como estaban.';

  @override
  String get generalSettingsSectionIntegrations => 'Integraciones';

  @override
  String get generalSettingsSectionViewing => 'Visualización';

  @override
  String get generalSettingsSectionCreating => 'Creación';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Apariencia';

  @override
  String get appearanceSettingsSubtitle =>
      'Elige cómo se ve Divine en este dispositivo';

  @override
  String get appearanceSettingsSystem => 'Predeterminado del sistema';

  @override
  String get appearanceSettingsLight => 'Claro';

  @override
  String get appearanceSettingsDark => 'Oscuro';

  @override
  String get appearanceSettingsTextSize => 'Tamaño del texto';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Sigue el tamaño de texto de tu dispositivo';

  @override
  String get appearanceSettingsTextSizeSmall => 'Pequeño';

  @override
  String get appearanceSettingsTextSizeMedium => 'Mediano';

  @override
  String get appearanceSettingsTextSizeLarge => 'Grande';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Muy grande';

  @override
  String get generalSettingsClosedCaptions => 'Subtítulos';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Mostrar los subtítulos cuando los videos los incluyan';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Solo videos cuadrados';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Mantené los feeds en el formato cuadrado clásico';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bucles',
      many: 'bucles',
      one: 'bucle',
    );
    return '$compactCount $_temp0 de todos los tiempos';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount de todos los tiempos';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Mostrar loops totales';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'La cantidad de loops de todos los videos de quien los creó';

  @override
  String get generalSettingsShowVideoLoops => 'Mostrar loops del video';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Cuántas veces se repitió el video que estás viendo';

  @override
  String get generalSettingsShowPublishedDate => 'Mostrar fecha de publicación';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Cuándo se publicó el video que estás viendo';

  @override
  String get contentPreferencesTitle => 'Preferencias de contenido';

  @override
  String get contentPreferencesContentFilters => 'Filtros de contenido';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Gestioná los filtros de advertencia de contenido';

  @override
  String get contentPreferencesContentLanguage => 'Idioma del contenido';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (predeterminado del dispositivo)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Etiquetá tus videos con un idioma para que quien mire pueda filtrar el contenido.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Usar el idioma del dispositivo (predeterminado)';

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
      'Permitir que reutilicen mi audio';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Si lo activás, otros pueden usar el audio de tus videos';

  @override
  String get contentPreferencesMusicMode => 'Modo música';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Desactiva la limpieza de ruido que aplasta los instrumentos. Mejor para la música, más áspero para las voces.';

  @override
  String get contentPreferencesAccountLabels => 'Etiquetas de la cuenta';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Auto-etiquetá tu contenido';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Etiquetas de contenido de la cuenta';

  @override
  String get contentPreferencesClearAll => 'Limpiar todo';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Seleccioná todas las que apliquen a tu cuenta';

  @override
  String get contentPreferencesDoneNoLabels => 'Listo (sin etiquetas)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Listo ($count seleccionadas)';
  }

  @override
  String get contentFiltersAdultContent => 'Contenido adulto';

  @override
  String get contentFiltersViolenceGore => 'VIOLENCIA Y GORE';

  @override
  String get contentFiltersSubstances => 'Sustancias';

  @override
  String get contentFiltersOther => 'Otros';

  @override
  String get contentFiltersShow => 'Mostrar';

  @override
  String get contentFiltersWarn => 'Advertir';

  @override
  String get contentFiltersFilterOut => 'Filtrar';

  @override
  String get contentFiltersShowDescription => 'Se ve como siempre';

  @override
  String get contentFiltersWarnDescription => 'Te pregunta antes';

  @override
  String get contentFiltersFilterOutDescription => 'No aparece nunca';

  @override
  String get contentFiltersAgeGateTitle => 'Confirmá que tenés 18 años o más';

  @override
  String get contentFiltersAgeGateBody =>
      'Así se desbloquean los filtros que tienen un candado.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Abrir $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Esta cuenta no está disponible';

  @override
  String get profileInvalidId => 'ID de perfil inválido';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName en Divine';
  }

  @override
  String get profileShareFailed =>
      'No se pudo compartir el perfil. Probá de nuevo.';

  @override
  String get profileShowLessForYou => 'Ver menos de esta cuenta en Para ti';

  @override
  String get profileRestoreForYou => 'Restaurar esta cuenta en Para ti';

  @override
  String get profileCopyPublicKey => 'Copiar clave pública (npub)';

  @override
  String get profileGetEmbedCode => 'Obtener código de inserción';

  @override
  String get profilePublicKeyCopied => 'Clave pública copiada al portapapeles';

  @override
  String get profileEmbedCodeCopied =>
      'Código de inserción copiado al portapapeles';

  @override
  String get profileMoreTooltip => 'Más';

  @override
  String get profileMoreSemanticLabel => 'Más opciones';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Cerrar avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Cerrar vista previa del avatar';

  @override
  String get profileFollowingLabel => 'Siguiendo';

  @override
  String get profileFollowLabel => 'Seguir';

  @override
  String get profileBlockedLabel => 'Bloqueado';

  @override
  String get profileFollowersLabel => 'Seguidores';

  @override
  String get profileFollowingStatLabel => 'Siguiendo';

  @override
  String get profileVideosLabel => 'Videos';

  @override
  String get profileCollabsLabel => 'Colaboraciones';

  @override
  String get profileLikedLabel => 'Me gusta';

  @override
  String get profileRepostsLabel => 'Reposts';

  @override
  String get profileListsLabel => 'Listas';

  @override
  String get profileCommentsLabel => 'Comentarios';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan enviar $count invitaciones de colaborador',
      one: 'Falta enviar 1 invitación de colaborador',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Dejamos la invitación en cola. Reintentala acá.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Para \"$title\". Reintentala acá.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Reintentar';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Reintentando';

  @override
  String get profileSaveFailedTitle => 'Tus cambios de perfil no se enviaron';

  @override
  String get profileSaveFailedDetail =>
      'Los guardamos. Reintentá para enviarlos ahora.';

  @override
  String get profileSaveRetryAction => 'Reintentar';

  @override
  String get profileSaveRetryingAction => 'Reintentando';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays no respondieron, así que no podemos ver si tu perfil tiene cambios más nuevos. Probá de nuevo o quitá esos relays.',
      many:
          '$relays no respondieron, así que no podemos ver si tu perfil tiene cambios más nuevos. Probá de nuevo o quitá esos relays.',
      one:
          '$relays no respondió, así que no podemos ver si tu perfil tiene cambios más nuevos. Probá de nuevo o quitá ese relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'El relay de Divine no respondió, así que no podemos ver si tu perfil tiene cambios más nuevos. Probá de nuevo en un momento.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'El reintento de invitaciones de colaborador no está disponible ahora mismo.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan enviar $count invitaciones de colaborador.',
      one: 'Falta enviar 1 invitación de colaborador.',
      zero: 'Invitaciones de colaborador enviadas.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colaboradores no pueden recibir invitaciones.',
      one: '1 colaborador no puede recibir invitaciones.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count usuarios';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '¿Bloquear a $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Cuando bloqueás a alguien:';

  @override
  String get profileBlockBulletHidePosts =>
      'Sus publicaciones no van a aparecer en tus feeds.';

  @override
  String get profileBlockBulletCantView =>
      'No va a poder ver tu perfil, seguirte, ni ver tus publicaciones.';

  @override
  String get profileBlockBulletNoNotify => 'No le vamos a avisar del bloqueo.';

  @override
  String get profileBlockBulletYouCanView =>
      'Vos vas a poder seguir viendo su perfil.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Bloquear a $displayName';
  }

  @override
  String get profileCancelButton => 'Cancelar';

  @override
  String get profileLearnMore => 'Conocé más';

  @override
  String profileUnblockTitle(String displayName) {
    return '¿Desbloquear a $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'Cuando desbloqueás a alguien:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Sus publicaciones van a aparecer en tus feeds.';

  @override
  String get profileUnblockBulletCanView =>
      'Va a poder ver tu perfil, seguirte y ver tus publicaciones.';

  @override
  String get profileUnblockBulletNoNotify => 'No le vamos a avisar del cambio.';

  @override
  String get profileLearnMoreAt => 'Conocé más en ';

  @override
  String get profileUnblockButton => 'Desbloquear';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Dejar de seguir a $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Bloquear a $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Desbloquear a $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Reportar a $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Entregar una insignia';

  @override
  String get profileCardUnwatched => 'Vídeos que aún no has visto';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Entregar una insignia a $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Añadir $displayName a una lista';
  }

  @override
  String get profileNoCollabsTitle => 'Todavía no hay colabs';

  @override
  String get profileCollabsOwnEmpty =>
      'Los videos en los que colabores van a aparecer acá';

  @override
  String get profileCollabsOtherEmpty =>
      'Los videos en los que colabore van a aparecer acá';

  @override
  String get profileErrorLoadingCollabs =>
      'Error al cargar los videos en colab';

  @override
  String get profileNoSavedVideosTitle => 'Todavía no guardaste nada';

  @override
  String get profileSavedOwnEmpty =>
      'Marcá videos como favoritos desde el menú de compartir y van a aparecer acá.';

  @override
  String get profileErrorLoadingSaved => 'Error al cargar los videos guardados';

  @override
  String get profileSavedPrivateItemsLocked =>
      'No pudimos desbloquear tus marcadores privados, así que puede que falten algunos. Deslizá hacia abajo para probar de nuevo.';

  @override
  String get profileNoCommentsOwnTitle => 'Todavía no hay comentarios';

  @override
  String get profileNoCommentsOtherTitle => 'Sin comentarios';

  @override
  String get profileCommentsOwnEmpty =>
      'Tus comentarios y respuestas van a aparecer acá';

  @override
  String get profileCommentsOtherEmpty =>
      'Sus comentarios y respuestas van a aparecer acá';

  @override
  String get profileErrorLoadingComments => 'Error al cargar los comentarios';

  @override
  String get profileVideoRepliesSection => 'Respuestas en video';

  @override
  String get profileCommentsSection => 'Comentarios';

  @override
  String get profileEditLabel => 'Editar';

  @override
  String get profileLibraryLabel => 'Biblioteca';

  @override
  String get profileNoLikedVideosTitle => 'Todavía no hay videos que te gusten';

  @override
  String get profileLikedOwnEmpty =>
      'Los videos que te gusten van a aparecer acá';

  @override
  String get profileLikedOtherEmpty =>
      'Los videos que le gusten van a aparecer acá';

  @override
  String get profileErrorLoadingLiked =>
      'Error al cargar los videos con me gusta';

  @override
  String get profileNoRepostsTitle => 'Todavía no hay reposts';

  @override
  String get profileRepostsOwnEmpty =>
      'Los videos que republiques van a aparecer acá';

  @override
  String get profileRepostsOtherEmpty =>
      'Los videos que republique van a aparecer acá';

  @override
  String get profileErrorLoadingReposts =>
      'Error al cargar los videos reposteados';

  @override
  String get profileNoVideosTitle => 'Todavía no hay videos';

  @override
  String get profileVideoSearchLabel => 'Buscar videos';

  @override
  String get profileVideoSearchOwnTitle => 'Buscar en tus videos';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Buscar en los videos de $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Encontrá cualquier video por su título, descripción o hashtags.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Compartí tu primer video para verlo acá';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Este usuario todavía no compartió ningún video';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Miniatura de video $number';
  }

  @override
  String get profileVideoPinnedValue => 'Fijado';

  @override
  String get profilePinSuccess => 'Fijado arriba de todo en tu perfil.';

  @override
  String get profileUnpinSuccess =>
      'Ya no está fijado. Volvió a su lugar de siempre.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Podés fijar hasta $count videos. Dejá de fijar uno para hacer lugar.',
      one: 'Podés fijar $count video. Dejá de fijarlo para hacer lugar.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'No se pudo conectar a la red. Verificá tu conexión e intentá de nuevo.';

  @override
  String get profilePinFailed => 'No se pudo fijar ese video. Probá de nuevo.';

  @override
  String get profileUnpinFailed =>
      'No se pudo dejar de fijar ese video. Probá de nuevo.';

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
  String get profileShowMore => 'Ver más';

  @override
  String get profileShowLess => 'Ver menos';

  @override
  String get dmMessageDisplayLimitReached =>
      'El resto de este mensaje no se muestra.';

  @override
  String get profileCompleteYourProfile => 'Completá tu perfil';

  @override
  String get profileCompleteSubtitle =>
      'Agregá tu nombre, bio y foto para arrancar';

  @override
  String get profilePleaseTryAgain => 'Probá de nuevo';

  @override
  String get profileSecureYourAccount => 'Asegurá tu cuenta';

  @override
  String get profileSecureSubtitle =>
      'Agregá email y contraseña para recuperar tu cuenta en cualquier dispositivo';

  @override
  String get profileRetryButton => 'Reintentar';

  @override
  String get profileSessionExpired => 'Sesión vencida';

  @override
  String get profileSignInToRestore =>
      'Iniciá sesión de nuevo para recuperar el acceso total';

  @override
  String get profileSignInButton => 'Iniciar sesión';

  @override
  String get profileMaybeLaterLabel => 'Quizás más tarde';

  @override
  String get profileSecurePrimaryButton => 'Agregar email y contraseña';

  @override
  String get profileCompletePrimaryButton => 'Actualizar tu perfil';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Me gusta';

  @override
  String get profileMyLibraryLabel => 'Mi biblioteca';

  @override
  String get profileMessageLabel => 'Mensaje';

  @override
  String get profileShareLabel => 'Compartir perfil';

  @override
  String get profileDeletedAccountName => 'Cuenta eliminada';

  @override
  String get inboxActionReportVanishedAccount => 'Reportar esta cuenta';

  @override
  String get inboxActionBlockVanishedAccount => 'Bloquear esta cuenta';

  @override
  String get inboxActionUnblockVanishedAccount => 'Desbloquear esta cuenta';

  @override
  String get inboxBlockedVanishedAccount => 'Bloqueaste esta cuenta';

  @override
  String get inboxUnblockedVanishedAccount => 'Desbloqueaste esta cuenta';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Esto quita la conversación de tu bandeja de entrada. Si te vuelve a escribir, se inicia una conversación nueva.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Esta cuenta fue eliminada';

  @override
  String get profileUserFallback => 'usuario';

  @override
  String get profileLinkCopied => 'Link del perfil copiado';

  @override
  String get profileSetupEditProfileTitle => 'Editar perfil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Configura tu perfil antes de añadir una dirección NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Crear perfil';

  @override
  String get profileSetupBackLabel => 'Atrás';

  @override
  String get profileSetupAboutNostr => 'Sobre Nostr';

  @override
  String get profileSetupProfilePublished => '¡Perfil publicado con éxito!';

  @override
  String get profileSetupUnsavedChangesTitle => '¿Guardar los cambios?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Guarda tus cambios antes de salir, o descártalos y sigue.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Guardar cambios';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Descartar cambios';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Seguir editando';

  @override
  String get profileSetupCreateNewProfile => '¿Crear un perfil nuevo?';

  @override
  String get profileSetupNoExistingProfile =>
      'No encontramos un perfil existente en tus relays. Al publicar vas a crear un perfil nuevo. ¿Continuamos?';

  @override
  String get profileSetupPublishButton => 'Publicar';

  @override
  String get profileSetupUsernameTaken =>
      'Ese nombre de usuario se acaba de ocupar. Elegí otro.';

  @override
  String get profileSetupClaimFailed =>
      'No se pudo reservar el nombre de usuario. Probá de nuevo.';

  @override
  String get profileSetupPublishFailed =>
      'No se pudo publicar el perfil. Probá de nuevo.';

  @override
  String get profileSetupNoRelaysConnected =>
      'No se pudo conectar a la red. Verificá tu conexión e intentá de nuevo.';

  @override
  String get profileSetupDisplayNameLabel => 'Nombre a mostrar';

  @override
  String get profileSetupDisplayNameRequired => 'Ingresá un nombre a mostrar';

  @override
  String get profileSetupBioLabel => 'Bio (opcional)';

  @override
  String get profileSetupWebsiteLabel => 'Sitio web (opcional)';

  @override
  String get profileSetupPublicKeyLabel => 'Clave pública (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nombre de usuario (opcional)';

  @override
  String get profileSetupUsernameHelper =>
      'Usá solo letras (a-z), números y guiones: esto va a ser tu dirección web, tunombre.divine.video. En \"Nombre a mostrar\" sí podés usar espacios y símbolos.';

  @override
  String get profileSetupSaveButton => 'Guardar';

  @override
  String get profileSetupSavingButton => 'Guardando...';

  @override
  String get profileSetupImageUrlTitle => 'Agregar URL de imagen';

  @override
  String get profileSetupImageSelectionFailed =>
      'Falló la selección de imagen. Pegá una URL de imagen abajo.';

  @override
  String get profileSetupImagesTypeGroup => 'imágenes';

  @override
  String get cameraPickErrorPermissionDenied =>
      'El acceso a la cámara está desactivado. Activalo en Ajustes para sacar una foto.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'El acceso a la cámara no está permitido en este dispositivo.';

  @override
  String get cameraPickErrorBusy =>
      'El selector ya está abierto. Cerralo y probá de nuevo.';

  @override
  String get cameraPickErrorGeneric =>
      'No se pudo abrir la cámara. Probá de nuevo.';

  @override
  String get profileSetupGotItButton => 'Entendido';

  @override
  String get profileSetupUploadFailedGeneric =>
      'No se pudo subir la imagen. Probá de nuevo más tarde.';

  @override
  String get profileSetupUploadNetworkError =>
      'Error de red: revisá tu conexión a internet y probá de nuevo.';

  @override
  String get profileSetupUploadAuthError =>
      'Error de autenticación: cerrá sesión y volvé a iniciarla.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Archivo demasiado grande: elegí una imagen más chica (máx 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'No se pudo subir la imagen. Nuestros servidores están temporalmente fuera de servicio. Probá de nuevo en un momento.';

  @override
  String get profileSetupBannerClearButton => 'Quitar banner';

  @override
  String get profileSetupBannerChangeColor => 'Color del banner';

  @override
  String get profileSetupChangeBannerTitle => 'Cambiar banner';

  @override
  String get profileSetupBannerColorPickerTitle =>
      'Cambiar el color del banner';

  @override
  String get profileSetupBannerColorCustom => 'Personalizado';

  @override
  String get profileSetupBannerColorNone => 'Sin color';

  @override
  String get profileSetupBannerColorLime => 'Lima';

  @override
  String get profileSetupBannerColorYellow => 'Amarillo';

  @override
  String get profileSetupBannerColorViolet => 'Violeta';

  @override
  String get profileSetupBannerColorPink => 'Rosa';

  @override
  String get profileSetupBannerColorOrange => 'Naranja';

  @override
  String get profileSetupBannerColorPurple => 'Morado';

  @override
  String get profileSetupAvatarClearButton => 'Quitar la foto';

  @override
  String get profileSetupImageTakePhoto => 'Hacer una foto';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Subir desde el carrete';

  @override
  String get profileSetupImagePasteLink => 'Pegar un enlace de imagen';

  @override
  String get profileSetupEditAvatarLabel => 'Editar foto de perfil';

  @override
  String get profileSetupEditBannerLabel => 'Editar banner';

  @override
  String get profileSetupUsernameChecking => 'Verificando disponibilidad...';

  @override
  String get profileSetupUsernameAvailable => '¡Nombre de usuario disponible!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Ese nombre de usuario ya está ocupado';

  @override
  String get profileSetupUsernameReserved =>
      'Ese nombre de usuario está reservado';

  @override
  String get profileSetupContactSupport => 'Contactar a soporte';

  @override
  String get profileSetupCheckAgain => 'Verificar de nuevo';

  @override
  String get profileSetupUsernameBurned =>
      'Este nombre de usuario ya no está disponible';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Solo se permiten letras (a-z), números y guiones';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'El nombre de usuario no puede empezar ni terminar con un guion';

  @override
  String get profileSetupUsernameInvalidLength =>
      'El nombre de usuario tiene que tener entre 3 y 63 caracteres';

  @override
  String get profileSetupUsernameNetworkError =>
      'No pudimos verificar la disponibilidad. Probá de nuevo.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Formato de nombre de usuario inválido';

  @override
  String get profileSetupUsernameCheckFailed =>
      'No se pudo verificar la disponibilidad';

  @override
  String get profileSetupUsernameReservedTitle => 'Nombre de usuario reservado';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'El nombre $username está reservado. Contanos por qué debería ser tuyo.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'Ej: es mi marca, nombre artístico, etc.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      '¿Ya hablaste con soporte? Tocá \"Verificar de nuevo\" para ver si te lo liberaron.';

  @override
  String get profileSetupSupportRequestSent =>
      '¡Pedido enviado! Te vamos a responder pronto.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'No se pudo abrir el email. Escribinos a: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Enviar pedido';

  @override
  String get profileSetupUseOwnNip05 => 'Usá tu propia dirección NIP-05';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Un nombre como tu@tudominio.com que apunta a tu cuenta de Nostr. ¿No tenés dominio propio? Saltate esto: tu nombre de usuario de divine.video ya cumple esa función.';

  @override
  String get profileSetupNip05AddressLabel => 'Dirección NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Formato NIP-05 inválido (ej., nombre@dominio.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Usá el campo de nombre de usuario de arriba para divine.video';

  @override
  String get nostrSettingsNip05Address => 'Dirección NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Usa tu nombre de usuario de divine.video, o apunta tu identificador a una dirección NIP-05 en un dominio que controles.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Guardar NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 guardado';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'No se pudo guardar el NIP-05. Inténtalo de nuevo.';

  @override
  String get profileSetupNip05ConfirmTitle => '¿Usar tu propio NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'El NIP-05 conecta un nombre como tu@tudominio.com con tu identidad en Nostr. Tienes que controlar el dominio y alojar un archivo de verificación en la ruta correcta. Si algo falla, la gente no te encuentra y tu identificador verificado desaparece. Continúa solo si ya lo tienes configurado.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Continuar';

  @override
  String get profileSetupNip05ConfirmCancel => 'Cancelar';

  @override
  String get profileSetupProfilePicturePreview =>
      'Vista previa de la foto de perfil';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine está construida sobre Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' un protocolo abierto y resistente a la censura que permite comunicarse online sin depender de una sola empresa o plataforma. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Cuando te registrás en Divine, obtenés una nueva identidad en Nostr.';

  @override
  String get nostrInfoOwnership =>
      'Nostr te permite ser dueño de tu contenido, tu identidad y tu red social, y usarlos en muchas apps. El resultado: más opciones, menos lock-in, y un internet social más sano y resiliente.';

  @override
  String get nostrInfoLingo => 'Jerga de Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Tu dirección pública en Nostr. Es seguro compartirla y permite que otras personas te encuentren, te sigan o te manden mensajes en cualquier app de Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Tu clave privada y prueba de propiedad. Te da el control total de tu identidad en Nostr, así que ';

  @override
  String get nostrInfoNsecWarning => '¡siempre mantenela en secreto!';

  @override
  String get nostrInfoUsernameLabel =>
      'Nombre de usuario de Nostr (dirección NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Un nombre fácil de leer (como @nombre.divine.video) que apunta a tu npub. Hace que tu identidad en Nostr sea más fácil de reconocer y verificar, parecido a una dirección de email.';

  @override
  String get nostrInfoLearnMoreAt => 'Conocé más en ';

  @override
  String get nostrInfoGotIt => '¡Entendido!';

  @override
  String get videoGridRefreshLabel => 'Buscando más videos';

  @override
  String get videoGridOptionsTitle => 'Opciones del video';

  @override
  String get videoGridEditVideo => 'Editar video';

  @override
  String get videoGridPinVideo => 'Fijar video';

  @override
  String get videoGridUnpinVideo => 'Dejar de fijar';

  @override
  String get videoGridDeleteVideo => 'Eliminar video';

  @override
  String get videoGridDeletingContent => 'Eliminando contenido...';

  @override
  String get exploreTabFeatured => 'Destacados';

  @override
  String get exploreTabClassics => 'Clásicos';

  @override
  String get exploreTabLatest => 'Recientes';

  @override
  String get exploreTabNew => 'Nuevos';

  @override
  String get exploreTabNewDiviners => 'Nuevos Diviners';

  @override
  String get exploreTabPopular => 'Populares';

  @override
  String get exploreTabCategories => 'Categorías';

  @override
  String get exploreTabForYou => 'Para vos';

  @override
  String get exploreTabLists => 'Listas';

  @override
  String get exploreTabIntegratedApps => 'Apps integradas';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Patrocinado por $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, con patrocinio';
  }

  @override
  String get featuredTabEmpty => 'Aquí todavía no hay nada. Vuelve pronto.';

  @override
  String get featuredTabLoadFailed => 'No se pudo cargar esta colección.';

  @override
  String get featuredTabRetry => 'Inténtalo de nuevo';

  @override
  String get exploreNoVideosAvailable => 'No hay videos disponibles';

  @override
  String get exploreErrorLoadingLists =>
      'Error al cargar las listas. Probá de nuevo.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos nuevos',
      one: '1 video nuevo',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Reproducir video';

  @override
  String get videoPlayerMute => 'Silenciar video';

  @override
  String get videoPlayerUnmute => 'Activar sonido del video';

  @override
  String get videoPlayerTapHint =>
      'Toca para reproducir o pausar. Toca dos veces para dar me gusta.';

  @override
  String get videoSettingsMenuOpen => 'Abrir configuración de reproducción';

  @override
  String get videoSettingsMenuClose => 'Cerrar configuración de reproducción';

  @override
  String get videoSettingsCaptionsEnable => 'Activar subtítulos';

  @override
  String get videoSettingsCaptionsDisable => 'Desactivar subtítulos';

  @override
  String get videoSettingsAutoAdvanceOn => 'Avance automático activado';

  @override
  String get videoSettingsAutoAdvanceOff => 'Avance automático desactivado';

  @override
  String get videoSettingsCaptionsOn => 'Subtítulos activados';

  @override
  String get videoSettingsCaptionsOff => 'Subtítulos desactivados';

  @override
  String get videoSettingsReactionsOn => 'Reacciones activadas';

  @override
  String get videoSettingsReactionsOff => 'Reacciones desactivadas';

  @override
  String get videoSettingsReactionsEnable => 'Mostrar reacciones';

  @override
  String get videoSettingsReactionsDisable => 'Ocultar reacciones';

  @override
  String get feedReactionDismiss => 'Ocultar reacción';

  @override
  String get feedReactionOpenComment => 'Abrir en comentarios';

  @override
  String get contentWarningLabel => 'Advertencia de contenido';

  @override
  String get contentWarningNudity => 'Desnudez';

  @override
  String get contentWarningSexualContent => 'Contenido sexual';

  @override
  String get contentWarningPornography => 'Pornografía';

  @override
  String get contentWarningGraphicMedia => 'Contenido gráfico';

  @override
  String get contentWarningViolence => 'Violencia';

  @override
  String get contentWarningSelfHarm => 'Autolesiones';

  @override
  String get contentWarningDrugUse => 'Uso de drogas';

  @override
  String get contentWarningAlcohol => 'Alcohol';

  @override
  String get contentWarningTobacco => 'Tabaco';

  @override
  String get contentWarningGambling => 'Apuestas';

  @override
  String get contentWarningProfanity => 'Lenguaje fuerte';

  @override
  String get contentWarningFlashingLights => 'Luces intermitentes';

  @override
  String get contentWarningAiGenerated => 'Generado por IA';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Contenido sensible';

  @override
  String get contentWarningDescNudity => 'Contiene desnudez o desnudez parcial';

  @override
  String get contentWarningDescSexual => 'Contiene contenido sexual';

  @override
  String get contentWarningDescPorn =>
      'Contiene contenido pornográfico explícito';

  @override
  String get contentWarningDescGraphicMedia =>
      'Contiene imágenes gráficas o perturbadoras';

  @override
  String get contentWarningDescViolence => 'Contiene contenido violento';

  @override
  String get contentWarningDescSelfHarm =>
      'Contiene referencias a autolesiones';

  @override
  String get contentWarningDescDrugs =>
      'Contiene contenido relacionado con drogas';

  @override
  String get contentWarningDescAlcohol =>
      'Contiene contenido relacionado con el alcohol';

  @override
  String get contentWarningDescTobacco =>
      'Contiene contenido relacionado con el tabaco';

  @override
  String get contentWarningDescGambling =>
      'Contiene contenido relacionado con apuestas';

  @override
  String get contentWarningDescProfanity => 'Contiene lenguaje fuerte';

  @override
  String get contentWarningDescFlashingLights =>
      'Contiene luces intermitentes (advertencia de fotosensibilidad)';

  @override
  String get contentWarningDescAiGenerated =>
      'Este contenido fue generado por IA';

  @override
  String get contentWarningDescSpoiler => 'Contiene spoilers';

  @override
  String get contentWarningDescContentWarning =>
      'El creador lo marcó como sensible';

  @override
  String get contentWarningDescDefault => 'El creador marcó este contenido';

  @override
  String get contentWarningDetailsTitle => 'Advertencias de contenido';

  @override
  String get contentWarningDetailsSubtitle =>
      'El creador aplicó estas etiquetas:';

  @override
  String get contentWarningManageFilters => 'Gestionar filtros de contenido';

  @override
  String get contentWarningViewAnyway => 'Ver igual';

  @override
  String get contentWarningReportContentTooltip => 'Reportar contenido';

  @override
  String get contentWarningBlockUserTooltip => 'Bloquear usuario';

  @override
  String get contentWarningBlockedTitle => 'Contenido bloqueado';

  @override
  String get contentWarningBlockedPolicy =>
      'Este contenido fue bloqueado por violar las políticas.';

  @override
  String get contentWarningNoticeTitle => 'Aviso de contenido';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Contenido potencialmente dañino';

  @override
  String get contentWarningView => 'Ver';

  @override
  String get contentWarningReportAction => 'Reportar';

  @override
  String get contentWarningHideAllLikeThis =>
      'Ocultar todo el contenido como este';

  @override
  String get contentWarningNoFilterYet =>
      'Todavía no hay un filtro guardado para esta advertencia.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Vamos a ocultar publicaciones como esta de ahora en más.';

  @override
  String get communitySuggestTitle => 'Ayudá a clasificar esto';

  @override
  String get communitySuggestSubtitle =>
      '¿Falta una advertencia de contenido? Tu sugerencia es pública, está firmada y no se puede retirar.';

  @override
  String get communitySuggestSubmit => 'Sugerir';

  @override
  String get communitySuggestSuccess => 'Gracias. Tu sugerencia fue enviada.';

  @override
  String get communitySuggestFailure =>
      'No se pudo enviar tu sugerencia. Probá de nuevo.';

  @override
  String get communitySuggestAlready => 'Ya sugeriste esto';

  @override
  String get videoErrorNotFound => 'Video no encontrado';

  @override
  String get videoErrorPlayback => 'Error de reproducción';

  @override
  String get videoErrorAgeRestricted => 'Contenido con restricción de edad';

  @override
  String get videoErrorUnavailable => 'Video no disponible';

  @override
  String get videoErrorUnavailableBody =>
      'Este video no está disponible ahora mismo.';

  @override
  String get videoErrorRetry => 'Reintentar';

  @override
  String get videoErrorContentRestricted => 'Contenido restringido';

  @override
  String get videoErrorContentRestrictedBody =>
      'Este video se eliminó por incumplir nuestras reglas de contenido.';

  @override
  String get videoErrorVerifyAgeBody => 'Verificá tu edad para ver este video.';

  @override
  String get videoErrorSkip => 'Saltar';

  @override
  String get videoErrorVerifyAgeButton => 'Verificar edad';

  @override
  String get videoErrorVerifyAgeFailed =>
      'No pudimos verificar tu edad. Inténtalo de nuevo.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'No pudimos iniciar este video. Inténtalo de nuevo.';

  @override
  String get videoErrorAdultContentLocked =>
      'Este video solo está disponible para adultos.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Se agotó el tiempo de verificación. Revisa tu conexión o vuelve a intentarlo en un momento.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'El contenido para adultos está desactivado';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Activalo en tus filtros de contenido para ver este video.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Abrir filtros de contenido';

  @override
  String get videoDetailLoadError => 'Error al cargar el video';

  @override
  String get videoDetailLoadErrorBody =>
      'Algo se torció por el camino. Inténtalo otra vez.';

  @override
  String get videoDetailNotFoundBody =>
      'Puede que se haya borrado, que esté fuera de nuestro alcance o que lo oculten tus ajustes.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Tus datos locales se estropearon';

  @override
  String get databaseCorruptionBody =>
      'Cierra Divine y ábrelo de nuevo: lo arreglamos automáticamente. Guardamos los borradores y clips que podamos, lo demás se recarga.';

  @override
  String get databaseCorruptionCloseButton => 'Cerrar Divine';

  @override
  String get videoDetailContextTitle => 'Video compartido';

  @override
  String get videoDetailCloseSemanticLabel => 'Cerrar reproductor de video';

  @override
  String get videoFollowButtonFollow => 'Seguir';

  @override
  String get audioAttributionOriginalSound => 'Sonido original';

  @override
  String get audioAttributionUnavailableSound => 'Sonido no disponible';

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
      other: '$count colaboradores',
      one: '1 colaborador',
    );
    return '$_temp0. Tocá para ver el perfil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Pendiente';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Colaborador pendiente';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending pendiente(s))';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Toca para ver el perfil.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Tocá para ver videos con este hashtag.';
  }

  @override
  String get listAttributionFallback => 'Lista';

  @override
  String get shareVideoLabel => 'Compartir video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'No se pudo enviar a $recipientName';
  }

  @override
  String get shareFailedToSend => 'No se pudo enviar el video';

  @override
  String get shareAddedToBookmarks => 'Agregado a marcadores';

  @override
  String get shareRemovedFromBookmarks => 'Quitado de marcadores';

  @override
  String get shareFailedToAddBookmark => 'No se pudo agregar el marcador';

  @override
  String get shareFailedToRemoveBookmark => 'No se pudo quitar el marcador';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'No pudimos desbloquear tus marcadores privados, así que no cambió nada. Probá de nuevo en un momento.';

  @override
  String get shareActionFailed => 'Falló la acción';

  @override
  String get shareWithTitle => 'Compartir con';

  @override
  String get shareFindPeople => 'Buscar personas';

  @override
  String get shareFindPeopleMultiline => 'Buscar\npersonas';

  @override
  String get shareDeliveryFailed => 'Aún no se pudo enviar';

  @override
  String shareDeliveryHeld(String name) {
    return 'Se enviará cuando se pueda contactar con $name';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Enviado';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name seleccionado';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Enviar a $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Tocá para enviar. Mantené presionado para agregar un mensaje.';

  @override
  String get shareMessageHint => 'Agregá un mensaje (opcional)...';

  @override
  String get videoActionUnlike => 'Sacar me gusta';

  @override
  String get videoActionLike => 'Dar me gusta';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Me gusta';

  @override
  String get videoActionRepostLabel => 'Repost';

  @override
  String get videoActionShareLabel => 'Compartir';

  @override
  String get videoActionReportLabel => 'Reportar';

  @override
  String get videoActionReport => 'Reportar video';

  @override
  String get videoActionSave => 'Guardar video';

  @override
  String get videoActionEdit => 'Editar video';

  @override
  String get videoActionAboutLabel => 'Acerca de';

  @override
  String get videoActionEnableAutoAdvance => 'Activar avance automático';

  @override
  String get videoActionDisableAutoAdvance => 'Desactivar avance automático';

  @override
  String get videoActionRemoveRepost => 'Quitar repost';

  @override
  String get videoActionRepost => 'Repostear video';

  @override
  String get videoActionViewComments => 'Ver comentarios';

  @override
  String get videoActionMoreOptions => 'Más opciones';

  @override
  String get videoEngagementLikersTitle => 'Le gustó a';

  @override
  String get videoEngagementRepostersTitle => 'Reposteado por';

  @override
  String get videoEngagementLikersEmpty => 'Aún no hay me gusta';

  @override
  String get videoEngagementRepostersEmpty => 'Aún no hay reposts';

  @override
  String get videoEngagementLoadFailed => 'No se pudo cargar la lista';

  @override
  String get videoEngagementListIncomplete => 'No se pudo cargar a todos';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Abrir detalles del video';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Abrir detalles del video';

  @override
  String get videoOverlayCommentBarHint => 'Agregar comentario...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Agregar un comentario';

  @override
  String get videoOverlayCommentBarSendLabel => 'Enviar comentario';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Comentario publicado';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'No se pudo publicar el comentario';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bucles',
      one: 'bucle',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'No es de Divine';

  @override
  String get metadataBadgeHumanMade => 'Hecho por humanos';

  @override
  String get metadataSoundsLabel => 'Sonidos';

  @override
  String get metadataLinksLabel => 'Enlaces';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Sticker de enlace, abre $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Sticker de playlist, abre $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Sticker de reto, abre $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Sticker de mención, abre el perfil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Sticker de hashtag, abre #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Sticker de sonido, abre el sonido';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Sticker de ubicación, abre $place en un mapa';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Sticker de cuenta regresiva, pone un recordatorio';

  @override
  String get videoStickerReplySemanticLabel =>
      'Sticker de respuesta, abre a qué responde este video';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Sticker de grupo, muestra quiénes están en este video';

  @override
  String get videoStickerCrewSheetTitle => 'En este video';

  @override
  String get videoStickerCrewSheetEmpty => 'No hay nadie para mostrar acá.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      many: '$count días',
      one: '$count día',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Recordatorio listo. Te avisamos cuando sea el momento.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Recordatorio eliminado.';

  @override
  String get videoStickerCountdownOver => 'Esta cuenta regresiva ya terminó.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Activá las notificaciones de Divine para recibir el recordatorio.';

  @override
  String get videoStickerCountdownReminderBody =>
      '¡Llegó el momento! La cuenta regresiva que guardaste acaba de terminar.';

  @override
  String get videoStickerRsvpButton => 'Voy';

  @override
  String get videoStickerRsvpGoingButton => 'Te sumaste';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count van',
      many: '$count van',
      one: '$count va',
      zero: 'Todavía nadie',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count van';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Voy: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Iniciá sesión para decir que vas.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Unirte a eventos no está disponible para tu cuenta.';

  @override
  String get videoStickerRsvpFailed => 'No se envió. Probá de nuevo.';

  @override
  String get videoStickerRsvpJoined =>
      '¡Te sumaste! Te avisamos cuando empiece.';

  @override
  String get videoStickerRsvpReminderBody => 'Ya empieza. Dijiste que ibas.';

  @override
  String get videoStickerQuizRightAnswer => 'Respuesta correcta';

  @override
  String get videoStickerQuizWrongAnswer => 'Respuesta incorrecta';

  @override
  String get videoStickerPollSignInToVote => 'Iniciá sesión para votar.';

  @override
  String get videoStickerPollNotReady =>
      'Todavía conectando. Probá de nuevo en un momento.';

  @override
  String get videoStickerPollVoteFailed =>
      'Tu voto no se envió. Probá de nuevo.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Los votos son públicos. Cualquiera puede ver lo que elegiste.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votos',
      many: '$count de votos',
      one: '1 voto',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Tocá para responder';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Responder: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Sumá el tuyo';

  @override
  String get videoStickerAddYoursWatchSeries => 'Mirá la serie';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Mirá la serie: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep. $episode de $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Serie $seriesName, episodio $episode de $total';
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
  String get seriesStripLabel => 'Episodios';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episodio $episode, visto';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episodio $episode, reproduciéndose';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episodio $episode, sin ver todavía';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episodio $episode, nuevo';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episodio $episode, no disponible';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episodios',
      many: '$formatted episodios',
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
  String get seriesSheetSeriesPage => 'Página de la serie';

  @override
  String get seriesSheetPlaying => 'Reproduciendo';

  @override
  String get seriesSheetNew => 'Nuevo';

  @override
  String get seriesStripShowAllEpisodes => 'Ver todos los episodios';

  @override
  String seriesStartNudgeMessage(String episode) {
    return '¿Arrancás por el episodio $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Empezar por el ep. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Avisame cuando salga el episodio $episode';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Te avisaremos cuando salgan nuevos episodios.';

  @override
  String get seriesShelfTitle => 'Series';

  @override
  String get seriesShelfSeeAll => 'Ver todas';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Vas por el ep. $episode de $total';
  }

  @override
  String get seriesShelfEmpty => 'Todavía no hay series';

  @override
  String get exploreTabSeries => 'Series';

  @override
  String get seriesDiscoveryEmptyTitle => 'Todavía no hay series';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Cuando los creadores empiecen a publicar episodios, sus series aparecen acá.';

  @override
  String get seriesDiscoveryErrorTitle => 'No pudimos cargar las series';

  @override
  String get seriesDiscoveryErrorBody => 'Revisá tu conexión y probá de nuevo.';

  @override
  String get seriesDiscoveryRetry => 'Reintentar';

  @override
  String get seriesDiscoveryLoadingLabel => 'Cargando series';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episodio $episode, el que sigue';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'No pudimos crear tu serie. Revisá tu conexión y probá de nuevo.';

  @override
  String get videoSeriesPartTooShort =>
      'Antes de publicar, hacé que cada episodio dure al menos medio segundo.';

  @override
  String get videoSeriesScheduled =>
      'Una serie 60s sale al momento, así que no puede tener hora de publicación. Poné la hora en «Ahora».';

  @override
  String get videoMetadataSeriesLabel => 'Serie';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Elegir una serie';

  @override
  String get videoMetadataSeriesNone => 'Ninguna';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · se publica como Ep. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Serie sin título';

  @override
  String get videoSeriesPickerTitle => 'Agregar a una serie';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios',
      many: '$count de episodios',
      one: '$count episodio',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'este video pasa a ser el Ep. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'sería el Ep. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Sin serie';

  @override
  String get seriesAddEpisodesAction => 'Agregar episodios';

  @override
  String get seriesAddEpisodesHint =>
      'Tocá los videos en el orden en que querés que se vean.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agregar $count episodios',
      many: 'Agregar $count de episodios',
      one: 'Agregar $count episodio',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se agregaron $count episodios',
      many: 'Se agregaron $count de episodios',
      one: 'Se agregó $count episodio',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No pudimos agregar $count videos. Probá de nuevo.',
      many: 'No pudimos agregar $count de videos. Probá de nuevo.',
      one: 'No pudimos agregar $count video. Probá de nuevo.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'No hay otros videos para agregar';

  @override
  String get seriesCreateNext => 'Siguiente';

  @override
  String get seriesCreateSkip => 'Saltar';

  @override
  String get seriesCreateEmptyTitle => '¿Agregar episodios más tarde?';

  @override
  String get seriesCreateEmptyBody =>
      'Las series vacías no aparecen en Explorar ni en tu perfil público. Cualquiera que tenga el enlace puede abrirlas.';

  @override
  String get seriesManageEpisodesTitle => 'Gestionar episodios';

  @override
  String get seriesManageEpisodesEmpty => 'No quedan episodios';

  @override
  String get seriesManageEpisodesSuccess => 'Episodios actualizados';

  @override
  String get seriesManageEpisodesFailure =>
      'No pudimos guardar tus cambios. Probá de nuevo.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Publicado el $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Sacar el episodio $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return '¿Sacar el episodio $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Sale de la serie cuando guardes. Esto no elimina el video.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Sacar';

  @override
  String get seriesMoveEpisodesTitle => '¿Mover a esta serie?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos son episodios de otra serie. Van a salir de esa.',
      many: '$count de videos son episodios de otra serie. Van a salir de esa.',
      one: '$count video es episodio de otra serie. Va a salir de esa.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Mover';

  @override
  String get videoSeriesNewSeries => 'Nueva serie';

  @override
  String get videoSeriesNameLabel => 'Nombre de la serie';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Etiquetas de episodio';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Los episodios nuevos empiezan con estas etiquetas. Igual podés cambiarlas en cada publicación.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count se sumaron',
      many: '$count se sumaron',
      one: '$count se sumó',
      zero: 'Empezá vos',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count se sumaron';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Ver quiénes se sumaron';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Sumá el tuyo: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respuestas',
      many: '$count de respuestas',
      one: '$count respuesta',
      zero: 'Todavía no hay respuestas',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count respuestas';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count respuestas en video',
      many: 'Ver $count de respuestas en video',
      one: 'Ver $count respuesta en video',
      zero: 'Respuestas en video, todavía ninguna',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Ver $count respuestas en video';
  }

  @override
  String get videoStickerQuestionSignIn => 'Iniciá sesión para responder.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Responder preguntas no está disponible para tu cuenta.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Responder';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Tu respuesta';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Solo $name ve tu respuesta. Puede que la comparta en un video, sin tu nombre.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Enviar';

  @override
  String get videoStickerQuestionAnswerSent => 'Respuesta enviada.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Esa respuesta es demasiado larga para enviarla.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Tu respuesta no se envió. Probá de nuevo.';

  @override
  String get videoStickerAddYoursSignIn => 'Iniciá sesión para sumar el tuyo.';

  @override
  String get videoStickerRepliesManageTitle => 'Respuestas en video';

  @override
  String get videoStickerRepliesEmpty => 'Todavía no hay respuestas en video.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'No se pudieron cargar las respuestas.';

  @override
  String get videoStickerRepliesRetry => 'Probar de nuevo';

  @override
  String get videoStickerRepliesPin => 'Fijar';

  @override
  String get videoStickerRepliesUnpin => 'Dejar de fijar';

  @override
  String get videoStickerRepliesHide => 'Ocultar';

  @override
  String get videoStickerRepliesShow => 'Mostrar';

  @override
  String get videoStickerRepliesPinned => 'Fijada';

  @override
  String get videoStickerRepliesHidden => 'Oculta';

  @override
  String get videoStickerRepliesSaveFailed =>
      'No se pudo guardar. Probá de nuevo.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Ver la respuesta de $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Este enlace se abre fuera de Divine. Revisa la dirección antes de continuar.';

  @override
  String get metadataOriginalSound => 'Sonido original';

  @override
  String get metadataVerificationLabel => 'Verificación';

  @override
  String get metadataDeviceAttestation => 'Atestación de dispositivo';

  @override
  String get metadataPgpSignature => 'Firma PGP';

  @override
  String get metadataC2paCredentials => 'Credenciales de contenido C2PA';

  @override
  String get metadataProofManifest => 'Manifiesto de prueba';

  @override
  String get metadataVerificationInfoTooltip =>
      '¿Qué significan estas comprobaciones?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle =>
      'Qué significan estas comprobaciones';

  @override
  String get metadataVerificationInfoIntro =>
      'Una marca indica que esa parte de la prueba pasó la verificación.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Una atestación válida del dispositivo puede demostrar que la auténtica app de Divine procesó este archivo. Eso no muestra cómo se filmaron las imágenes.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Una firma PGP válida ayuda a demostrar que el video terminado no se modificó desde que se firmó.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Un registro de procedencia con estándar del sector que viaja dentro del archivo, para que también puedan comprobarlo apps distintas de Divine.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'El registro de ProofMode publicado con el video: la huella del archivo y las pruebas que la acompañan.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Si falta una marca, no pudimos confirmar esa parte. Eso no significa que el video sea falso.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Más información en $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: comprobación superada';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: comprobación sin confirmar';
  }

  @override
  String get metadataCreatorLabel => 'Creador';

  @override
  String get metadataCollaboratorsLabel => 'Colaboradores';

  @override
  String get metadataInspiredByLabel => 'Inspirado en';

  @override
  String get metadataRepostedByLabel => 'Reposteado por';

  @override
  String get metadataInListsLabel => 'En listas';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count más',
      many: '+$count más',
      one: '+$count más',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Ver todas';

  @override
  String get videoListsTitle => 'Listas con este video';

  @override
  String get videoListsEmpty => 'No se encontraron listas públicas';

  @override
  String get videoListsIncomplete =>
      'Se muestran las listas actualizadas más recientemente.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count más';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loops';
  }

  @override
  String get metadataLikesLabel => 'Me gusta';

  @override
  String get metadataCommentsLabel => 'Comentarios';

  @override
  String get metadataRepostsLabel => 'Reposts';

  @override
  String get metadataVineStatsLabel => 'En Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loops · $likes me gusta · $comments comentarios · $reposts reposts';
  }

  @override
  String get metadataDivineStatsLabel => 'En Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views vistas · $likes me gusta · $comments comentarios · $reposts reposts';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes me gusta · $comments comentarios · $reposts reposts';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Publicado el $date';
  }

  @override
  String get devOptionsTitle => 'Opciones de desarrollador';

  @override
  String get devOptionsDisableDeveloperMode =>
      'Desactivar modo de desarrollador';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Ocultar opciones de desarrollador de los ajustes';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Modo de desarrollador desactivado';

  @override
  String get devOptionsShorebirdTitle => 'Parches de Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Parche activo';

  @override
  String get devOptionsShorebirdNoPatch => 'No hay ningún parche instalado';

  @override
  String get devOptionsShorebirdUnavailable =>
      'No disponible en esta compilación';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Los parches solo funcionan en una compilación creada con shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Leyendo el estado del parche…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Aún no se comprobó el canal de pruebas.';

  @override
  String get devOptionsShorebirdCheck => 'Comprobar el canal de pruebas';

  @override
  String get devOptionsShorebirdApply => 'Aplicar parche de pruebas';

  @override
  String get devOptionsShorebirdUseStable =>
      'Volver a las actualizaciones estables';

  @override
  String get devOptionsShorebirdChecking => 'Comprobando el canal de pruebas…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Hay un parche de pruebas listo para aplicar.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'No hay ningún parche de pruebas para esta versión.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Descargado. Reinicia la app para cargarlo.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Hay una reversión lista. Reinicia para volver a la versión base.';

  @override
  String get devOptionsShorebirdApplying => 'Descargando e instalando…';

  @override
  String get devOptionsShorebirdApplied =>
      'Instalado. Reinicia la app para cargarlo.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'No se instaló nada. Comprueba el canal de pruebas e inténtalo de nuevo.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Seleccionando el canal estable…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Canal estable seleccionado. Reinicia la app para buscar un parche estable.';

  @override
  String get devOptionsShorebirdFailure =>
      'No funcionó. Consulta los registros para ver los detalles.';

  @override
  String get devOptionsPageLoadTimes => 'Tiempos de carga de pantallas';

  @override
  String get devOptionsNoPageLoads =>
      'Todavía no se registraron cargas de pantalla.\nNavegá por la app para ver los tiempos.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Visible: ${visibleMs}ms  |  Datos: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Pantallas más lentas';

  @override
  String get devOptionsVideoPlaybackFormat =>
      'Formato de reproducción de video';

  @override
  String get devOptionsSwitchEnvironmentTitle => '¿Cambiar de entorno?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return '¿Cambiar a $envName?\n\nEsto va a limpiar la caché de videos y a reconectarse al nuevo relay.';
  }

  @override
  String get devOptionsCancel => 'Cancelar';

  @override
  String get devOptionsSwitch => 'Cambiar';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Cambiado a $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Cambiado a $formatName — caché limpiada';
  }

  @override
  String get featureFlagTitle => 'Feature flags';

  @override
  String get featureFlagResetAllTooltip =>
      'Restablecer todas las flags a los valores predeterminados';

  @override
  String get featureFlagError => 'Error';

  @override
  String get relaySettingsTitle => 'Relays';

  @override
  String get relaySettingsInfoTitle =>
      'Divine es un sistema abierto: vos controlás tus conexiones';

  @override
  String get relaySettingsInfoDescription =>
      'Estos relays distribuyen tu contenido por la red descentralizada de Nostr. Podés agregar o quitar relays cuando quieras.';

  @override
  String get relaySettingsLearnMoreNostr => 'Conocé más sobre Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Buscá relays públicos en nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'La app no funciona';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine necesita al menos un relay para cargar videos, publicar contenido y sincronizar datos.';

  @override
  String get relaySettingsRestoreDefaultRelay =>
      'Restaurar el relay predeterminado';

  @override
  String get relaySettingsAddCustomRelay => 'Agregar relay personalizado';

  @override
  String get relaySettingsAddRelay => 'Agregar relay';

  @override
  String get relaySettingsRetry => 'Reintentar';

  @override
  String get relaySettingsNoStats => 'Todavía no hay estadísticas disponibles';

  @override
  String get relaySettingsConnection => 'Conexión';

  @override
  String get relaySettingsConnected => 'Conectado';

  @override
  String get relaySettingsDisconnected => 'Desconectado';

  @override
  String get relaySettingsSessionDuration => 'Duración de la sesión';

  @override
  String get relaySettingsLastConnected => 'Última conexión';

  @override
  String get relaySettingsDisconnectedLabel => 'Desconectado';

  @override
  String get relaySettingsReason => 'Motivo';

  @override
  String get relaySettingsActiveSubscriptions => 'Suscripciones activas';

  @override
  String get relaySettingsTotalSubscriptions => 'Suscripciones totales';

  @override
  String get relaySettingsEventsReceived => 'Eventos recibidos';

  @override
  String get relaySettingsEventsSent => 'Eventos enviados';

  @override
  String get relaySettingsRequestsThisSession => 'Pedidos en esta sesión';

  @override
  String get relaySettingsFailedRequests => 'Pedidos fallidos';

  @override
  String get relaySettingsLoadingRelayInfo => 'Cargando info del relay...';

  @override
  String get relaySettingsAboutRelay => 'Sobre el relay';

  @override
  String get relaySettingsSupportedNips => 'NIPs soportados';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Ver sitio web';

  @override
  String get relaySettingsRemoveRelayTitle => '¿Quitar relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return '¿Seguro que querés quitar este relay?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      '¿Quitar el relay de Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Quitar el relay de Divine empeorará la experiencia en la app. Los videos, las publicaciones y la sincronización pueden ser menos fiables. Esto solo deberían hacerlo usuarios con experiencia en Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Quitar relay';

  @override
  String get relaySettingsCancel => 'Cancelar';

  @override
  String get relaySettingsRemove => 'Quitar';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay quitado: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'No se pudo quitar el relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Forzando la reconexión al relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return '¡Conectado a $count relay(s)!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'No se pudo conectar a los relays. Revisá tu conexión de red.';

  @override
  String get relaySettingsStillConnecting =>
      'Todavía nos estamos conectando a los relays. Dale un momento.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Guardado en este dispositivo. Lo sincronizaremos con tu cuenta cuando la publicación vuelva a funcionar.';

  @override
  String get relaySettingsAddRelayTitle => 'Agregar relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Ingresá la URL WebSocket del relay que querés agregar:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Mirá relays públicos en nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Agregar';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay agregado: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'No se pudo agregar el relay. Revisá la URL y probá de nuevo.';

  @override
  String get relaySettingsInvalidUrl =>
      'La URL del relay tiene que empezar con wss:// o ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'La URL del relay tiene que usar wss:// (ws:// solo se permite para localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay predeterminado restaurado: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'No se pudo restaurar el relay predeterminado. Revisá tu conexión de red.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'No se pudo abrir el navegador';

  @override
  String get relaySettingsFailedToOpenLink => 'No se pudo abrir el link';

  @override
  String get relaySettingsExternalRelay => 'Relay externo';

  @override
  String get relaySettingsNotConnected => 'Sin conexión';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Desconectado hace $duration';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count suscripciones';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count eventos';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'hace $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine usa el protocolo Nostr para publicar de forma descentralizada. Tu contenido vive en los relays que vos elegís, y tus claves son tu identidad.';

  @override
  String get nostrSettingsSectionNetwork => 'Red';

  @override
  String get nostrSettingsSectionAccount => 'Cuenta';

  @override
  String get nostrSettingsSectionDangerZone => 'Zona de peligro';

  @override
  String get nostrSettingsRelays => 'Relays';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Gestioná las conexiones a relays de Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnóstico de relays';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Depurá la conectividad de los relays y problemas de red';

  @override
  String get nostrSettingsMediaServers => 'Servidores de medios';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configurá los servidores de subida de Blossom';

  @override
  String get settingsDeveloperOptions => 'Opciones de desarrollador';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Selector de entorno y ajustes de depuración';

  @override
  String get nostrSettingsKeyManagement => 'Gestión de claves';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Exportá, respaldá y restaurá tus claves de Nostr';

  @override
  String get nostrSettingsClientAttribution => 'Atribución del cliente';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Incluí una etiqueta de cliente Divine en los eventos que publicás para que otras apps de Nostr puedan atribuirlos correctamente. Sin eso, los reportes que enviás pesan menos cuando nuestros moderadores los revisan. Las listas que guardás sin eso no aparecen en Explorar.';

  @override
  String get nostrSettingsMoveAccount => 'Mover tu cuenta';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Descarga tu archivo y mueve tus publicaciones y videos a otro relay o servidor de medios.';

  @override
  String get nostrSettingsRemoveKeys => 'Quitar claves del dispositivo';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Eliminá tu clave privada solo de este dispositivo. Tu contenido sigue en los relays, pero vas a necesitar tu respaldo de nsec para volver a entrar a tu cuenta.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'No se pudo quitar esta cuenta de este dispositivo. Probá de nuevo.';

  @override
  String get nostrSettingsDeleteAccount => 'Eliminar cuenta y datos';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Envía solicitudes de eliminación de tu contenido y cierra tu sesión en este dispositivo. Los relays, clientes, índices de búsqueda y otros dispositivos con la sesión iniciada pueden conservar copias.';

  @override
  String get relayDiagnosticTitle => 'Diagnóstico de relays';

  @override
  String get relayDiagnosticRefreshTooltip => 'Actualizar diagnóstico';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Última actualización: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Estado del relay';

  @override
  String get relayDiagnosticInitialized => 'Inicializado';

  @override
  String get relayDiagnosticReady => 'Listo';

  @override
  String get relayDiagnosticNotInitialized => 'No inicializado';

  @override
  String get relayDiagnosticDatabaseEvents => 'Eventos en la base de datos';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Suscripciones activas';

  @override
  String get relayDiagnosticExternalRelays => 'Relays externos';

  @override
  String get relayDiagnosticConfigured => 'Configurados';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay(s)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Conectados';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Eventos de video';

  @override
  String get relayDiagnosticHomeFeed => 'Feed principal';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count videos';
  }

  @override
  String get relayDiagnosticDiscovery => 'Descubrimiento';

  @override
  String get relayDiagnosticLoading => 'Cargando';

  @override
  String get relayDiagnosticYes => 'Sí';

  @override
  String get relayDiagnosticNo => 'No';

  @override
  String get relayDiagnosticTestDirectQuery => 'Probar consulta directa';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Conectividad de red';

  @override
  String get relayDiagnosticRunNetworkTest => 'Ejecutar test de red';

  @override
  String get relayDiagnosticBlossomServer => 'Servidor Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Probar todos los endpoints';

  @override
  String get relayDiagnosticStatus => 'Estado';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Error';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'URL base';

  @override
  String get relayDiagnosticSummary => 'Resumen';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (promedio ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Volver a probar todo';

  @override
  String get relayDiagnosticRetrying => 'Reintentando...';

  @override
  String get relayDiagnosticRetryConnection => 'Reintentar conexión';

  @override
  String get relayDiagnosticTroubleshooting => 'Solución de problemas';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Estado verde = conectado y funcionando\n• Estado rojo = falló la conexión\n• Si falla el test de red, revisá la conexión a internet\n• Si los relays están configurados pero no conectados, tocá \"Reintentar conexión\"\n• Sacá una captura de esta pantalla para debugging';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      '¡Todos los endpoints REST están bien!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Algunos endpoints REST fallaron: ver los detalles arriba';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Se encontraron $count eventos de video en la base de datos';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Falló la consulta. Probá de nuevo.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return '¡Conectado a $count relay(s)!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'No se pudo conectar a ningún relay';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Falló el reintento de conexión. Probá de nuevo.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Conectado y autenticado';

  @override
  String get relayDiagnosticConnectedOnly => 'Conectado';

  @override
  String get relayDiagnosticNotConnected => 'No conectado';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'No hay relays configurados';

  @override
  String get relayDiagnosticFailed => 'Falló';

  @override
  String get notificationSettingsTitle => 'Notificaciones';

  @override
  String get notificationSettingsResetTooltip =>
      'Restablecer a valores predeterminados';

  @override
  String get notificationSettingsDelivery => 'Entrega';

  @override
  String get notificationSettingsDeliveryInstant => 'Al instante';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Cada notificación, en el momento en que pasa';

  @override
  String get notificationSettingsDeliverySummarized => 'Resumidas';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Menos avisos: juntamos los me gusta y reposts y no molestamos de noche';

  @override
  String get notificationSettingsTypes => 'Tipos de notificación';

  @override
  String get notificationSettingsLikes => 'Me gusta';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Cuando alguien le da me gusta a tus videos';

  @override
  String get notificationSettingsComments => 'Comentarios';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Cuando alguien comenta tus videos';

  @override
  String get notificationSettingsFollows => 'Seguidores';

  @override
  String get notificationSettingsFollowsSubtitle =>
      'Cuando alguien empieza a seguirte';

  @override
  String get notificationSettingsMentions => 'Menciones';

  @override
  String get notificationSettingsMentionsSubtitle => 'Cuando te mencionan';

  @override
  String get notificationSettingsReposts => 'Reposts';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Cuando alguien repostea tus videos';

  @override
  String get notificationSettingsNewPosts => 'Nuevos vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Cuando alguien que sigues publica';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Mostrar la actividad de tu nuevo post en la pantalla de bloqueo';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Vistas, likes y comentarios de la primera hora de tu post';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Las Actividades en vivo están desactivadas para Divine en Ajustes del iPhone';

  @override
  String get notificationSettingsActions => 'Acciones';

  @override
  String get notificationSettingsMarkAllAsRead => 'Marcar todas como leídas';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Marcá todas las notificaciones como leídas';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Todas las notificaciones marcadas como leídas';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'No se pudieron marcar todas como leídas';

  @override
  String get notificationSettingsResetToDefaults =>
      'Ajustes restablecidos a los valores predeterminados';

  @override
  String get notificationSettingsAbout => 'Sobre las notificaciones';

  @override
  String get notificationSettingsAboutDescription =>
      'Las notificaciones funcionan con el protocolo Nostr. Las actualizaciones en tiempo real dependen de tu conexión con los relays de Nostr. Algunas notificaciones pueden demorarse.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Mostrar solo videos alojados en Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Ocultá videos alojados en otros hosts de medios';

  @override
  String get safetySettingsModeration => 'Moderación';

  @override
  String get safetySettingsBlockedUsers => 'Usuarios bloqueados';

  @override
  String get safetySettingsAgeVerification => 'Verificación de edad';

  @override
  String get safetySettingsAgeConfirmation =>
      'Confirmo que tengo 18 años o más';

  @override
  String get safetySettingsAgeRequired =>
      'Necesario para ver contenido para adultos';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Desbloquea los filtros de alcohol, tabaco, drogas, lenguaje soez y apuestas. La configuración de contenido NSFW se administra en divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Bloqueado para tu cuenta';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Tu cuenta todavía no está confirmada, así que este ajuste queda en pausa.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Reintentar';

  @override
  String get safetySettingsAgeCheckInProgress => 'Revisando...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'No pudimos revisar tu cuenta ahora. Probá de nuevo en un rato.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Servicio oficial de moderación (activado por defecto)';

  @override
  String get safetySettingsPeopleIFollow => 'Personas que sigo';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Suscribite a las etiquetas de las personas que seguís';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler =>
      'Agregar etiquetador personalizado';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Ingresá un npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Agregar etiquetador personalizado';

  @override
  String get safetySettingsRemoveLabeler => 'Quitar etiquetador';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Ingresá una dirección npub';

  @override
  String get safetySettingsNoBlockedUsers => 'No hay usuarios bloqueados';

  @override
  String get safetySettingsUnblock => 'Desbloquear';

  @override
  String get safetySettingsUserUnblocked => 'Usuario desbloqueado';

  @override
  String get safetySettingsCancel => 'Cancelar';

  @override
  String get safetySettingsAdd => 'Agregar';

  @override
  String get analyticsTitle => 'Analíticas del creador';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnóstico';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Alternar diagnóstico';

  @override
  String get analyticsRetry => 'Reintentar';

  @override
  String get analyticsUnableToLoad => 'No se pueden cargar las analíticas.';

  @override
  String get analyticsServerUnavailable =>
      'Las analíticas del creador tienen problemas con el servidor. Probá de nuevo en un momento.';

  @override
  String get analyticsConnectionIssue =>
      'Las analíticas del creador no pudieron conectarse. Revisá tu conexión y probá de nuevo.';

  @override
  String get analyticsSignInRequired =>
      'Iniciá sesión para ver las analíticas del creador.';

  @override
  String get analyticsViewDataUnavailable =>
      'Las visualizaciones no están disponibles en el relay para estas publicaciones. Los me gusta, comentarios y reposts siguen siendo precisos.';

  @override
  String get analyticsViewDataTitle => 'Datos de visualizaciones';

  @override
  String get analyticsOlderVideosMissing =>
      'Acá solo se cuentan tus videos más nuevos. Los anteriores no se cargaron.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Actualizado $time • Los puntajes usan me gusta, comentarios, reposts y visualizaciones/loops de Funnelcake cuando están disponibles.';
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
  String get analyticsViews => 'Visualizaciones';

  @override
  String get analyticsUniqueViewers => 'Espectadores únicos';

  @override
  String get analyticsInteractions => 'Interacciones';

  @override
  String get analyticsEngagement => 'Engagement';

  @override
  String get analyticsFollowers => 'Seguidores';

  @override
  String get analyticsAvgPerPost => 'Prom/post';

  @override
  String get analyticsInteractionMix => 'Mezcla de interacciones';

  @override
  String get analyticsLikes => 'Me gusta';

  @override
  String get analyticsComments => 'Comentarios';

  @override
  String get analyticsReposts => 'Reposts';

  @override
  String get analyticsPerformanceHighlights => 'Destacados de rendimiento';

  @override
  String get analyticsMostViewed => 'Más visto';

  @override
  String get analyticsMostDiscussed => 'Más comentado';

  @override
  String get analyticsMostReposted => 'Más reposteado';

  @override
  String get analyticsNoVideosYet => 'Todavía no hay videos';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Datos de visualizaciones no disponibles';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count visualizaciones';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count comentarios';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count reposts';
  }

  @override
  String get analyticsTopContent => 'Contenido top';

  @override
  String get analyticsPublishPrompt =>
      'Publicá algunos videos para ver los rankings.';

  @override
  String get analyticsYourSounds => 'Tus sonidos';

  @override
  String get analyticsYourSoundsExplainer =>
      'Videos que usan cada uno de tus sonidos, desde siempre. Los más usados primero.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Todavía no hay sonidos. Subí uno o permití que reutilicen tu audio, y mirá hasta dónde llega.';

  @override
  String get analyticsEngagementRateExplainer =>
      'El % del lado derecho = tasa de engagement (interacciones dividido visualizaciones).';

  @override
  String get analyticsEngagementRateNoViews =>
      'La tasa de engagement necesita datos de visualizaciones; los valores aparecen como N/A hasta que haya datos.';

  @override
  String get analyticsEngagementLabel => 'Engagement';

  @override
  String get analyticsViewsUnavailable => 'visualizaciones no disponibles';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interacciones';
  }

  @override
  String get analyticsPostAnalytics => 'Analíticas de la publicación';

  @override
  String get analyticsOpenPost => 'Abrir publicación';

  @override
  String get analyticsStatsOnTheirWay => 'Las estadísticas están en camino';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Todavía sin visualizaciones · publicada hace $minutes min',
      many: 'Todavía sin visualizaciones · publicada hace $minutes min',
      one: 'Todavía sin visualizaciones · publicada hace $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'No encontramos estadísticas para esta publicación';

  @override
  String get analyticsViewPost => 'Ver publicación';

  @override
  String get analyticsStopLiveActivity =>
      'Detener la actividad en la pantalla de bloqueo';

  @override
  String get analyticsRecentDailyInteractions =>
      'Interacciones diarias recientes';

  @override
  String get analyticsNoActivityYet =>
      'Todavía no hay actividad en este rango.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interacciones = me gusta + comentarios + reposts por fecha de publicación.';

  @override
  String get analyticsDailyBarExplainer =>
      'El largo de la barra es relativo a tu mejor día en esta ventana.';

  @override
  String get analyticsAudienceSnapshot => 'Instantánea de audiencia';

  @override
  String analyticsFollowersCount(String count) {
    return 'Seguidores: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Siguiendo: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Los desgloses de fuente/geografía/horario de audiencia van a aparecer cuando Funnelcake sume esos endpoints.';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'Sobre tu cantidad de seguidores';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'Sobre tu cantidad de seguidores';

  @override
  String get analyticsFollowerCountsBody =>
      'Tu cantidad de seguidores muestra las personas que te siguen en Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Más información';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Más información en $url';
  }

  @override
  String get analyticsRetention => 'Retención';

  @override
  String get analyticsRetentionWithViews =>
      'La curva de retención y el desglose de tiempo de visualización van a aparecer cuando Funnelcake devuelva datos por segundo/intervalo.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Los datos de retención no están disponibles hasta que Funnelcake devuelva analíticas de visualizaciones y tiempo de visualización.';

  @override
  String get analyticsDiagnostics => 'Diagnóstico';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Videos totales: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Con visualizaciones: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Sin visualizaciones: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hidratado (masivo): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hidratado (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Fuentes: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Fuentes que fallaron: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Usar datos de prueba';

  @override
  String get analyticsNa => 'N/D';

  @override
  String get authCreateNewAccount => 'Crear una cuenta nueva en Divine';

  @override
  String get authCreateNewAccountShort => 'Crear cuenta nueva';

  @override
  String get authSignInDifferentAccount => 'Iniciar sesión con otra cuenta';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Esta clave ya está vinculada a una cuenta de Divine. Iniciá sesión con tu email para recuperarla.';

  @override
  String get authUseAnotherAccount => 'Usar otra cuenta';

  @override
  String authContinueAs(String displayName) {
    return 'Continuar como $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Tus borradores y clips están guardados en esta cuenta';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Iniciar sesión aquí ocultará esos borradores y clips';

  @override
  String get authWatchClassicsAsGuest => 'Ver clásicos como invitado';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Términos del Servicio';

  @override
  String get authPrivacyPolicy => 'Política de Privacidad';

  @override
  String get authTermsAnd => ', y los ';

  @override
  String get authSafetyStandards => 'Estándares de Seguridad';

  @override
  String get authAmberNotInstalled => 'La app Amber no está instalada';

  @override
  String get authAmberConnectionFailed => 'No se pudo conectar con Amber';

  @override
  String get authPasswordResetSent =>
      'Si existe una cuenta con ese email, te enviamos un link para restablecer la contraseña.';

  @override
  String get authSignInTitle => 'Iniciar sesión';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Contraseña';

  @override
  String get authConfirmPasswordLabel => 'Confirmar contraseña';

  @override
  String get authEmailRequired => 'El email es obligatorio';

  @override
  String get authEmailInvalid => 'Introduce un email válido';

  @override
  String get authPasswordRequired => 'La contraseña es obligatoria';

  @override
  String get authConfirmPasswordRequired => 'Confirma tu contraseña';

  @override
  String get authPasswordsDoNotMatch => 'Las contraseñas no coinciden';

  @override
  String get authForgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get authImportNostrKey => 'Importar clave de Nostr';

  @override
  String get authConnectSignerApp => 'Conectar con una app firmante';

  @override
  String get authSignInWithAmber => 'Iniciar sesión con Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Iniciar sesión con extensión del navegador';

  @override
  String get authNip07ConnectionFailed =>
      'No se pudo conectar con tu extensión del navegador.';

  @override
  String get authNip07ExtensionNotFound =>
      'No se encontró ninguna extensión del navegador. Instalá Alby, nos2x u otra extensión compatible con NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Opciones para iniciar sesión';

  @override
  String get authInfoEmailPasswordTitle => 'Email y contraseña';

  @override
  String get authInfoEmailPasswordDescription =>
      'Iniciá sesión con tu cuenta de Divine. Si te registraste con email y contraseña, usalos acá.';

  @override
  String get authInfoImportNostrKeyDescription =>
      '¿Ya tenés una identidad en Nostr? Importá tu clave privada nsec desde otro cliente.';

  @override
  String get authInfoSignerAppTitle => 'App firmante';

  @override
  String get authInfoSignerAppDescription =>
      'Conectate usando un firmante remoto compatible con NIP-46 como nsecBunker para mayor seguridad de tus claves.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Usá la app firmante Amber en Android para manejar tus claves de Nostr de forma segura.';

  @override
  String get authInfoBrowserExtensionTitle => 'Extensión del navegador';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Iniciá sesión con una extensión del navegador NIP-07 como Alby o nos2x. Tus claves se quedan en la extensión — Divine nunca las ve.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Correo o contraseña incorrectos. Inténtalo de nuevo.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifica tu correo antes de iniciar sesión: revisa tu bandeja de entrada para ver el enlace.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Eso no parece una dirección de correo válida.';

  @override
  String get authSignInErrorNetwork =>
      'No se puede conectar con el servidor. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get authSignInErrorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get authContinueWithApple => 'Continuar con Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Continuar con Google o Apple';

  @override
  String get authContinueWithGoogle => 'Continuar con Google';

  @override
  String get authContinueWithNostr => 'Continuar con Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Esta forma de iniciar sesión no está disponible en este dispositivo.';

  @override
  String get authSocialMailboxCodeTitle => 'Revisá tu correo';

  @override
  String get authSocialMailboxCodeBody =>
      'Te acabamos de mandar un código por correo para confirmar que esta dirección es tuya. Ingresalo para terminar de iniciar sesión. Vale por 5 minutos.';

  @override
  String get authSocialMailboxCodeLabel => 'Código';

  @override
  String get authSocialMailboxCodeSubmit => 'Continuar';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Ese código no funcionó o ya venció. Revisalo, o volvé y empezá de nuevo.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Ya existe una cuenta de Divine con este email. Iniciá sesión con tu email y contraseña.';

  @override
  String get authSocialSignInEmailMissing =>
      'Necesitamos tu email para crear tu cuenta. Compartilo al iniciar sesión o usá email y contraseña.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Ese email todavía no está verificado. Verificalo primero en Google o Apple y probá de nuevo.';

  @override
  String get authSignInOptionsHintPrefix =>
      '¿No sabes cómo entraste la última vez? ';

  @override
  String get authSignInOptionsHintCta =>
      'Ver todas las opciones de inicio de sesión';

  @override
  String get authCreateAccountTitle => 'Crear cuenta';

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
  String get authContinueWithEmail => 'Continuar con email';

  @override
  String get authSkipConfirmTitle => 'Cuenta sin respaldo';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Si perdés este dispositivo o borrás los datos de la app o del navegador, podés perder el acceso a tu cuenta para siempre.';

  @override
  String get authRecoveryReminder =>
      'Mientras tengas acceso a este dispositivo, podés agregar un email y una contraseña en Ajustes.';

  @override
  String get authAddEmailPassword => 'Agregar email y contraseña';

  @override
  String get authUseThisDeviceOnly => 'Usar solo este dispositivo';

  @override
  String get authCompleteRegistration => 'Completá tu registro';

  @override
  String get authVerifying => 'Verificando...';

  @override
  String get authVerificationLinkSent =>
      'Te mandamos un link de verificación a:';

  @override
  String get authClickVerificationLink =>
      'Tocá el link en tu email para\ncompletar el registro.';

  @override
  String get authPleaseWaitVerifying =>
      'Esperá mientras verificamos tu email...';

  @override
  String get authWaitingForVerification => 'Esperando la verificación';

  @override
  String get authOpenEmailApp => 'Abrir la app de email';

  @override
  String get authVerificationPinPrompt =>
      'O ingresá el código de 6 dígitos de tu email';

  @override
  String get authVerificationPinFieldLabel => 'Código de 6 dígitos';

  @override
  String get authVerificationPinSubmit => 'Verificar código';

  @override
  String get authVerificationResendPrompt => '¿No te llegó?';

  @override
  String get authVerificationResend => 'Reenviar';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Reenviar en $time';
  }

  @override
  String get authVerificationResendFailed =>
      'No pudimos reenviar el email. Probá de nuevo.';

  @override
  String get authVerificationResendExpired =>
      'Ese registro caducó. Empieza de nuevo para conseguir un código fresco.';

  @override
  String get authVerificationResendUnavailable =>
      'Ahora mismo no se puede reenviar. Usa el código de 6 dígitos del correo que ya te enviamos.';

  @override
  String get authVerificationPollingStopped =>
      'Dejamos de comprobarlo por ti. Escribe el código de 6 dígitos de tu correo para terminar de entrar.';

  @override
  String get authWelcomeToDivine => '¡Bienvenido a Divine!';

  @override
  String get authEmailVerified => 'Tu email fue verificado.';

  @override
  String get authSigningYouIn => 'Iniciando sesión';

  @override
  String get authErrorTitle => 'Uy.';

  @override
  String get authVerificationFailed =>
      'No pudimos verificar tu email.\nProbá de nuevo.';

  @override
  String get authStartOver => 'Empezar de nuevo';

  @override
  String get authEmailVerifiedLogin =>
      '¡Email verificado! Iniciá sesión para continuar.';

  @override
  String get authVerificationLinkExpired =>
      'Este link de verificación ya no es válido.';

  @override
  String get authVerificationConnectionError =>
      'No se pudo verificar el email. Revisá tu conexión y probá de nuevo.';

  @override
  String get authTryAgain => 'Probar de nuevo';

  @override
  String get authContactSupport => 'Contactar a soporte';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'No se pudo abrir $email';
  }

  @override
  String get authGeneratingConnection => 'Generando conexión...';

  @override
  String get authConnectedAuthenticating => '¡Conectado! Autenticando...';

  @override
  String get authConnectionTimedOut => 'Se agotó el tiempo de conexión';

  @override
  String get authApproveConnection =>
      'Asegurate de haber aprobado la conexión en tu app firmante.';

  @override
  String get authConnectionCancelled => 'Conexión cancelada';

  @override
  String get authConnectionCancelledMessage => 'La conexión fue cancelada.';

  @override
  String get authConnectionFailed => 'Falló la conexión';

  @override
  String get authUnknownError => 'Ocurrió un error desconocido.';

  @override
  String get authNostrConnectStartFailed =>
      'No pudimos contactar con la app firmante. Revisá tu conexión y probá de nuevo.';

  @override
  String get authNostrConnectInvalidSession =>
      'Este enlace de conexión ya no es válido. Iniciá uno nuevo.';

  @override
  String get authNostrConnectSetupFailed =>
      'Ya casi — no pudimos completar tu inicio de sesión. Probá de nuevo.';

  @override
  String get authUrlCopied => 'URL copiada al portapapeles';

  @override
  String get authConnectToDivine => 'Conectar con Divine';

  @override
  String get authPasteBunkerUrl => 'Pegá la URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker inválida. Tiene que empezar con bunker://';

  @override
  String get authScanSignerApp =>
      'Escaneá con tu\napp firmante para conectarte.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Esperando conexión... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Copiar URL';

  @override
  String get authShare => 'Compartir';

  @override
  String get authAddBunker => 'Agregar bunker';

  @override
  String get authCompatibleSignerApps => 'Apps firmantes compatibles';

  @override
  String get authFailedToConnect => 'No se pudo conectar';

  @override
  String get authResetPasswordTitle => 'Restablecer contraseña';

  @override
  String get authResetPasswordSubtitle =>
      'Ingresá tu nueva contraseña. Tiene que tener al menos 8 caracteres.';

  @override
  String get authNewPasswordLabel => 'Nueva contraseña';

  @override
  String get authConfirmNewPasswordLabel => 'Confirmar nueva contraseña';

  @override
  String get authPasswordTooShort =>
      'La contraseña tiene que tener al menos 8 caracteres';

  @override
  String get authPasswordTooWeak =>
      'Esa contraseña es demasiado fácil de adivinar. Usá al menos 8 caracteres y evitá las contraseñas comunes.';

  @override
  String get authPasswordResetSuccess =>
      'Contraseña restablecida. Iniciá sesión.';

  @override
  String get authPasswordResetFailed =>
      'Falló el restablecimiento de la contraseña';

  @override
  String get authUnexpectedError =>
      'Ocurrió un error inesperado. Probá de nuevo.';

  @override
  String get authUpdatePassword => 'Actualizar contraseña';

  @override
  String get authSecureAccountTitle => 'Asegurá tu cuenta';

  @override
  String get authUnableToAccessKeys =>
      'No se pudo acceder a tus claves. Probá de nuevo.';

  @override
  String get authRegistrationFailed => 'Falló el registro';

  @override
  String get authRegistrationComplete => 'Registro completo. Revisá tu email.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'No se pudo enviar el email de restablecimiento.';

  @override
  String get authSending => 'Enviando...';

  @override
  String get authSignInButton => 'Iniciar sesión';

  @override
  String get authVerificationErrorTimeout =>
      'Se agotó el tiempo de verificación. Registrate de nuevo.';

  @override
  String get authVerificationErrorMissingCode =>
      'Falló la verificación — falta el código de autorización.';

  @override
  String get authVerificationErrorPollFailed =>
      'Falló la verificación. Probá de nuevo.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Error de red al iniciar sesión. Probá de nuevo.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Falló la verificación. Registrate de nuevo.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Falló el inicio de sesión. Iniciá sesión manualmente.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Este email ya está registrado. Iniciá sesión en su lugar.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Ese código no coincide. Revisalo y probá de nuevo.';

  @override
  String get authVerificationErrorPinExpired =>
      'Ese código expiró. Tocá Reenviar para conseguir uno nuevo.';

  @override
  String get authVerificationErrorPinLocked =>
      'Demasiados intentos. Tocá Reenviar para conseguir un código nuevo.';

  @override
  String get authVerificationErrorPinFailed =>
      'No pudimos verificar ese código. Probá de nuevo.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'El ingreso del código no está disponible ahora mismo. Tocá el link en tu email o reenviá para conseguir uno nuevo.';

  @override
  String get shareSheetSave => 'Guardar';

  @override
  String get shareSheetRemoveFromSaved => 'Quitar de guardados';

  @override
  String get shareSheetSaveToGallery => 'Guardar en la galería';

  @override
  String get shareSheetSaveWithWatermark => 'Guardar con marca de agua';

  @override
  String get dmVideoUnavailable => 'No se pudo abrir este video';

  @override
  String get dmVideoSent => 'Video enviado';

  @override
  String get dmVideoSendFailed => 'No se pudo enviar el video';

  @override
  String get dmVideoSendConnectionLost =>
      'Se cortó tu conexión mientras se enviaba. Intentá de nuevo.';

  @override
  String get dmDraftSendConnectionLost =>
      'Se cortó tu conexión mientras se enviaba el borrador. Intentá de nuevo.';

  @override
  String get dmVideoSendServerError =>
      'Nuestro servidor tuvo un problema. Probá de nuevo en un rato.';

  @override
  String get dmDraftSendServerError =>
      'Nuestro servidor tuvo un problema al enviar el borrador. Probá de nuevo en un rato.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Este video es demasiado grande para enviarlo. Elige uno de menos de $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip de tu biblioteca';

  @override
  String get dmAttachVideoFromGallery => 'Video de tu galería';

  @override
  String get dmAttachDraftFromLibrary => 'Borrador de tu biblioteca';

  @override
  String get dmDraftPickerTitle => 'Añadir un borrador';

  @override
  String get dmComposerShowEmoji => 'Mostrar emojis';

  @override
  String get dmComposerShowKeyboard => 'Mostrar teclado';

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
  String get dmAttachRecordVideo => 'Grabar un video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Borrador';

  @override
  String get dmAttachSticker => 'Añadir un sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Pueden usar lo que mandás';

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
  String get dmClipChecking => 'Comprobando que este clip se grabó con Divine…';

  @override
  String get dmClipNotVerified =>
      'No pudimos confirmar que se grabó con la cámara de Divine, así que no se agregó a tus clips.';

  @override
  String get dmClipCheckUnavailable =>
      'No pudimos revisar este clip ahora. Probá de nuevo en un rato.';

  @override
  String get dmPendingVideoWaiting => 'Esperando…';

  @override
  String get dmPendingVideoPreparing => 'Preparando…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Subiendo $percent';
  }

  @override
  String get dmPendingVideoSending => 'Enviando…';

  @override
  String get dmPendingVideoRemove => 'Quitar';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Enviando video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'No se pudo enviar el video';

  @override
  String get dmClipNotVerifiedWarning =>
      'No pudimos confirmar que este clip se grabó con la cámara de Divine, así que no lo van a poder agregar a sus clips.';

  @override
  String get dmClipSendAnyway => 'Enviar igual';

  @override
  String get dmClipNotVerifiedOutcome =>
      'No pudimos verificar un clip. Abrí el chat para enviarlo igual.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'El clip todavía no se envió';

  @override
  String get dmAttachReuseNotice =>
      'Pueden agregar lo que mandás a sus clips y publicarlo, con crédito para vos.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Se enviaron $sent de $total clips. El resto no salió.',
      many: 'Se enviaron $sent de $total de clips. El resto no salió.',
      one: 'Se enviaron $sent de $total clip. El resto no salió.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Guardar video';

  @override
  String get shareSheetAddToClips => 'Agregar a clips';

  @override
  String get shareSheetNameClipTitle => 'Nombrá este clip';

  @override
  String get shareSheetNameClipSubtitle =>
      'Elegí un nombre que vayas a reconocer en tu biblioteca.';

  @override
  String get shareSheetClipTitleLabel => 'Título del clip';

  @override
  String get shareSheetSaveClip => 'Guardar clip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'Se guardó \"$title\" en los clips';
  }

  @override
  String get shareSheetUntitledClip => 'Clip sin título';

  @override
  String get shareSheetAddToClipsFailed => 'No se pudo agregar a clips';

  @override
  String get remixBlockedByCreator => 'Esta persona no permite remezclas.';

  @override
  String get remixConsentCheckFailed =>
      'No pudimos comprobar si este video se puede remezclar. Probá de nuevo.';

  @override
  String get remixStartFailed =>
      'No pudimos empezar la remezcla. Probá de nuevo.';

  @override
  String get remixNoCameraProofTitle => 'Falta la prueba de la cámara';

  @override
  String get remixNoCameraProofBody =>
      'No encontramos una prueba C2PA de que este video se grabó con la cámara de Divine. Sin esa prueba, no podés remezclarlo ni agregarlo a tus clips.';

  @override
  String get libraryClipNoCameraProof =>
      'No encontramos una prueba C2PA de que este clip se grabó con la cámara de Divine. Sin esa prueba, no podés usarlo. Sigue en tu biblioteca.';

  @override
  String get libraryClipsNoCameraProof =>
      'No encontramos una prueba C2PA de que algunos de estos clips se grabaron con la cámara de Divine. Los sacamos de tu selección. Siguen en tu biblioteca.';

  @override
  String get remixSettingSaveFailed =>
      'No pudimos actualizar tu configuración de remezclas. Probá de nuevo.';

  @override
  String get remixSettingAllowTitle =>
      'Permitir que otras personas remezclen mis videos';

  @override
  String get remixSettingAllowSubtitle =>
      'Otras personas pueden usar tus videos como clips en sus propias publicaciones.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Usa un clip de $name';
  }

  @override
  String get metadataRemixAction => 'Remezclar';

  @override
  String get remixWebAppNudge => 'Las remezclas se hacen en la app de Divine.';

  @override
  String get remixWebGetTheApp => 'Descargá la app';

  @override
  String get metadataRemixesLabel => 'Remezclas';

  @override
  String get metadataReportRemix => 'Reportar esta remezcla';

  @override
  String get shareSheetAddToList => 'Agregar a lista';

  @override
  String get shareSheetCopy => 'Copiar';

  @override
  String get shareSheetShareVia => 'Compartir vía';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON del evento';

  @override
  String get shareSheetEventId => 'ID del evento';

  @override
  String get shareSheetMoreActions => 'Más acciones';

  @override
  String get shareSheetCrosspost => 'Crosspostear';

  @override
  String get crosspostSheetTitle => 'Crosspostear este video';

  @override
  String get crosspostSheetSubtitle =>
      'Mandalo a tus plataformas conectadas. Publicar puede tardar unos minutos.';

  @override
  String get crosspostStarted =>
      'Publicando en otras plataformas en segundo plano.';

  @override
  String get crosspostSubmit => 'Crosspostear';

  @override
  String get crosspostStatusQueued => 'En cola';

  @override
  String get crosspostStatusUploading => 'Subiendo';

  @override
  String get crosspostStatusProcessing => 'Procesando';

  @override
  String get crosspostStatusPosted => 'Publicado';

  @override
  String get crosspostStatusFailed => 'Falló';

  @override
  String get crosspostStatusSkipped => 'Omitido';

  @override
  String get crosspostStatusNeedsReauth => 'Reconexión necesaria';

  @override
  String get crosspostViewPost => 'Ver publicación';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Reconectá $platform en los ajustes de crosspost para seguir publicando.';
  }

  @override
  String get crosspostReconnect => 'Reconectar';

  @override
  String get crosspostErrorNotOwner =>
      'Solo tus propios videos se pueden crosspostear.';

  @override
  String get crosspostErrorNotEligible =>
      'Este video no es elegible para crosspostear.';

  @override
  String get crosspostErrorNotConnected => 'Esa plataforma no está conectada.';

  @override
  String get crosspostErrorUnauthorized =>
      'Reconectá tu cuenta y probá de nuevo.';

  @override
  String get crosspostErrorNetwork =>
      'No pudimos conectar con el crossposter. Probá de nuevo en un momento.';

  @override
  String get crosspostFailedGeneric => 'Falló el crosspost.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Todavía está en proceso. Podés cerrar esto — la publicación sigue en segundo plano.';

  @override
  String get crosspostDone => 'Listo';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Guardado en el carrete';

  @override
  String get watermarkDownloadShare => 'Compartir';

  @override
  String get watermarkDownloadDone => 'Listo';

  @override
  String get watermarkDownloadPhotosAccessNeeded =>
      'Se necesita acceso a Fotos';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Para guardar videos, permití el acceso a Fotos en Ajustes.';

  @override
  String get watermarkDownloadOpenSettings => 'Abrir Ajustes';

  @override
  String get watermarkDownloadNotNow => 'Ahora no';

  @override
  String get watermarkDownloadFailed => 'Falló la descarga';

  @override
  String get watermarkDownloadDismiss => 'Descartar';

  @override
  String get watermarkDownloadStageDownloading => 'Descargando video';

  @override
  String get watermarkDownloadStageWatermarking => 'Aplicando marca de agua';

  @override
  String get watermarkDownloadStageSaving => 'Guardando en el carrete';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Obteniendo el video de la red...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Aplicando la marca de agua de Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Guardando el video con marca de agua en tu carrete...';

  @override
  String get instagramStoryShareOpening => 'Abriendo Instagram';

  @override
  String get instagramStoryShareFailed => 'No se pudo compartir en Instagram';

  @override
  String get shareMenuBookmarks => 'Marcadores';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count sets de seguidos disponibles';
  }

  @override
  String get peopleListsAddToList => 'Añadir a la lista';

  @override
  String get peopleListsEmptyTitle => 'Aún no hay listas';

  @override
  String get peopleListsEmptySubtitle =>
      'Crea una lista para empezar a agrupar personas.';

  @override
  String get peopleListsNewListTitle => 'Nueva lista';

  @override
  String get peopleListsRouteTitle => 'Lista de personas';

  @override
  String get peopleListsListNameLabel => 'Nombre de la lista';

  @override
  String get peopleListsListNameHint => 'Amigos cercanos';

  @override
  String get peopleListsCreateButton => 'Crear';

  @override
  String get peopleListsAddPeopleTitle => 'Añadir personas';

  @override
  String get peopleListsAddPeopleTooltip => 'Añadir personas';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Añadir personas a la lista';

  @override
  String get peopleListsListNotFoundTitle => 'Lista no encontrada';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Lista no encontrada. Puede que haya sido eliminada.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Esta lista puede que haya sido eliminada.';

  @override
  String get peopleListsNoPeopleTitle => 'No hay personas en esta lista';

  @override
  String get peopleListsNoPeopleSubtitle => 'Añade personas para empezar';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Aún no hay videos';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Los videos de los miembros de la lista aparecerán aquí';

  @override
  String get peopleListsFailedToLoadVideos => 'Error al cargar los videos';

  @override
  String get peopleListsVideoNotAvailable => 'Video no disponible';

  @override
  String get peopleListsErrorLoadingVideos => 'Error al cargar los videos';

  @override
  String get peopleListsNoPeopleToAdd =>
      'No hay personas disponibles para añadir.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Añadir a $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'No se pudo cargar la lista de personas. Inténtalo de nuevo.';

  @override
  String get peopleListsAddPeopleRetry => 'Intentar de nuevo';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En $count listas',
      one: 'En 1 lista',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '¿Eliminar a $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Esta persona será eliminada de esta lista.';

  @override
  String get peopleListsRemove => 'Eliminar';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name eliminado/a de la lista';
  }

  @override
  String get peopleListsUndo => 'Deshacer';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Perfil de $name. Mantén pulsado para eliminar.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Ver perfil de $name';
  }

  @override
  String get shareMenuEditVideo => 'Editar video';

  @override
  String get shareMenuDeleteVideo => 'Eliminar video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count videos';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Esto eliminará permanentemente este video de Divine. Es posible que siga apareciendo en clientes Nostr de terceros que usan otros relays.';

  @override
  String get shareMenuCancel => 'Cancelar';

  @override
  String get shareMenuDelete => 'Eliminar';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'El borrado no está listo todavía. Probá de nuevo en un momento.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Solo podés borrar tus propios videos.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Volvé a iniciar sesión y probá borrar de nuevo.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'No pudimos firmar el pedido de borrado. Probá de nuevo.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'El relay no aceptó esta solicitud de borrado. Inténtalo de nuevo en un momento.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'No se pudo contactar con el relay. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Borrado. No todos los relays lo confirmaron, así que puede seguir apareciendo en otras apps.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'No pudimos borrar este video. Probá de nuevo.';

  @override
  String get shareMenuUpdate => 'Actualizar';

  @override
  String get shareMenuChangeCover => 'Cambiar portada';

  @override
  String get shareMenuVideoUpdated => 'Video actualizado con éxito';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'no se enviaron $count invitaciones de colaborador.',
      one: 'no se envió 1 invitación de colaborador.',
    );
    return 'Video actualizado, pero $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Iniciá sesión de nuevo y volvé a intentarlo.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Este video no tiene una fuente reproducible, así que no se puede editar.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'No se pudo firmar la actualización. Probá de nuevo.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'El relay no aceptó la actualización. Probá de nuevo en un momento.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Este video cambió en otro dispositivo y ahora tiene demasiadas etiquetas o personas que colaboran. Abrilo de nuevo y sacá algunas.';

  @override
  String get videoUpdateErrorGeneric =>
      'No se pudo actualizar este video. Probá de nuevo.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => '¿Eliminar video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Eliminando video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video eliminado.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video eliminado. Puede tardar un poco en desaparecer de todas partes.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video eliminado. Es posible que algunas copias sigan disponibles.';

  @override
  String get authSessionExpired => 'Tu sesión expiró. Iniciá sesión de nuevo.';

  @override
  String get authAccountRestoreFailed =>
      'No pudimos desbloquear esa cuenta en este dispositivo. Iniciá sesión de nuevo.';

  @override
  String get authSignInFailed => 'No se pudo iniciar sesión. Probá de nuevo.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'La autenticación web no está soportada en modo seguro. Usá la app móvil para gestionar claves de forma segura.';

  @override
  String get webAuthEnterBunkerUri => 'Ingresá una URI de bunker';

  @override
  String get webAuthConnectTitle => 'Conectar con Divine';

  @override
  String get webAuthChooseMethod =>
      'Elegí tu método preferido de autenticación de Nostr';

  @override
  String get webAuthBrowserExtension => 'Extensión del navegador';

  @override
  String get webAuthRecommended => 'RECOMENDADO';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Conectar con un firmante remoto';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Pegar desde el portapapeles';

  @override
  String get webAuthConnectToBunker => 'Conectar al bunker';

  @override
  String get webAuthNewToNostr => '¿Sos nuevo en Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Instalá una extensión como Alby o nos2x para la experiencia más fácil, o usá nsec bunker para firma remota segura.';

  @override
  String get soundsTitle => 'Sonidos';

  @override
  String get soundsSearchHint => 'Buscar sonidos...';

  @override
  String get soundsSearchResults => 'Resultados de búsqueda';

  @override
  String get soundsNoSoundsFound => 'No se encontraron sonidos';

  @override
  String get soundsNoSoundsFoundDescription =>
      'Probá con otro término de búsqueda';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se encontraron $count sonidos',
      many: 'Se encontraron $count de sonidos',
      one: 'Se encontró $count sonido',
      zero: 'No se encontraron sonidos',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Guardado en Sonidos';

  @override
  String get soundsAlreadySavedToLibrary => 'Ya está en Sonidos';

  @override
  String get soundsSavedEmptyTitle => 'Aún no hay sonidos guardados';

  @override
  String get soundsSavedEmptyDescription =>
      'Abrí el sonido de un video y tocá Guardar para tenerlo acá.';

  @override
  String get soundsAddSound => 'Agregar sonido';

  @override
  String get soundsAddSoundHint => 'Importá un archivo o grabá uno';

  @override
  String get soundsAddSharePublicly => 'Compartir públicamente';

  @override
  String get soundsAddPromptDescription =>
      'Elegí un archivo de audio o grabá un sonido. Guardalo en privado en Mis sonidos o compartilo para que cualquiera en Divine pueda usarlo.';

  @override
  String get soundsRecordAction => 'Grabar un sonido';

  @override
  String get soundsRecordAgainAction => 'Grabar de nuevo';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Grabación $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Permití el acceso al micrófono para grabar un sonido.';

  @override
  String get soundsRecordFailed => 'No se pudo grabar. Probá de nuevo.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Poné un título a tu sonido para compartirlo.';

  @override
  String get soundsShareCoverLabel => 'Portada';

  @override
  String get soundsShareCoverDescription =>
      'Opcional. La gente la ve junto a tu sonido cuando elige uno.';

  @override
  String get soundsShareCoverAdd => 'Agregar portada';

  @override
  String get soundsShareCoverReplace => 'Reemplazar';

  @override
  String get soundsShareCoverRemove => 'Quitar la portada';

  @override
  String get soundsShareCoverSheetTitle => 'Portada del sonido';

  @override
  String get soundsImportUnsupportedFormat =>
      'Ese tipo de archivo no es compatible. Probá con MP3, M4A, AAC, WAV o FLAC.';

  @override
  String get soundsImportUnreadable => 'No se pudo leer ese archivo de audio.';

  @override
  String get soundsAddSilent =>
      'No se escucha nada en este sonido, así que no se puede agregar.';

  @override
  String get soundsImportAccountChanged =>
      'Cambiaste de cuenta, así que este sonido no se agregó.';

  @override
  String get soundsRemoveSavedSound => 'Eliminar sonido';

  @override
  String get savedSoundSaveAction => 'Guardar';

  @override
  String get savedSoundPausePreviewAction => 'Pausar la vista previa';

  @override
  String get savedSoundResumePreviewAction => 'Reanudar vista previa';

  @override
  String get savedSoundDetailsSheetTitle => 'Detalles del sonido';

  @override
  String get savedSoundRemoveConfirmTitle => '¿Quitar este sonido?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Desaparecerá de tu biblioteca, pero puedes volver a guardarlo desde cualquier video que lo use.';

  @override
  String get soundsRemovedFromLibrary => 'Eliminado de Sonidos';

  @override
  String get soundsSaveFailed =>
      'No se pudo guardar ese sonido. Inténtalo de nuevo.';

  @override
  String get soundsRemoveFailed =>
      'No se pudo quitar ese sonido. Inténtalo de nuevo.';

  @override
  String get soundSyncStatusFailed =>
      'No pudimos sincronizar tus sonidos. Lo intentaremos de nuevo.';

  @override
  String get soundSyncStatusLocked =>
      'No se puede desbloquear tu biblioteca sincronizada en este dispositivo.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileMoreOptions => 'Más opciones';

  @override
  String profileBlockedUser(String name) {
    return 'Bloqueaste a $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Desbloqueaste a $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Dejaste de seguir a $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'No se pudieron cargar tus videos';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'No se pudieron cargar los videos';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Revisá tu conexión e intentá de nuevo.';

  @override
  String get profileVideosLoadFailedRetry => 'Reintentar';

  @override
  String get profileFeedLoadMoreError =>
      'No se pudieron cargar más videos. Desliza para actualizar.';

  @override
  String get notificationsTabAll => 'Todas';

  @override
  String get notificationsTabLikes => 'Me gusta';

  @override
  String get notificationsTabComments => 'Comentarios';

  @override
  String get notificationsTabFollows => 'Seguidores';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad =>
      'No se pudieron cargar las notificaciones';

  @override
  String get notificationsRetry => 'Reintentar';

  @override
  String get notificationsRefreshError =>
      'No se pudo actualizar — se muestra lo disponible';

  @override
  String get notificationsUnreadPrefix => 'Notificación no leída';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notificaciones sin leer',
      one: '1 notificación sin leer',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Ver perfil de $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Ver perfiles';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Miniatura del video $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Miniatura del video';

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
  String get notificationsVideoUnavailable => 'Video no disponible';

  @override
  String get feedFailedToLoadVideos => 'No se pudieron cargar los videos';

  @override
  String get feedRetry => 'Reintentar';

  @override
  String get feedNoFollowedUsers =>
      'Todavía no seguís a nadie.\nSeguí a alguien para ver sus videos acá.';

  @override
  String get feedModeForYou => 'Para ti';

  @override
  String get feedModeNew => 'Nuevo';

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
  String get feedModeFollowing => 'Siguiendo';

  @override
  String get feedModeClassics => 'Clásicos';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Modo del feed: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Autor del video: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar del autor';

  @override
  String get userAvatarLabel => 'Avatar del perfil';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar de $name';
  }

  @override
  String get feedFilteredTitle => 'No quedan videos para mostrar';

  @override
  String get feedHiddenCamera =>
      'Tu filtro solo deja pasar videos si confirmamos que se grabaron con una cámara. En estos casos no pudimos confirmarlo.';

  @override
  String get feedHiddenHost =>
      'Solo ves videos alojados en Divine. Estos están alojados en otro lado.';

  @override
  String get feedHiddenShape =>
      'Solo ves videos cuadrados. Estos tienen otro formato.';

  @override
  String get feedHiddenLabels =>
      'Los filtros de contenido y seguridad ocultaron videos de este feed.';

  @override
  String get feedHiddenBlocked =>
      'Los bloqueos o silenciamientos ocultaron videos de este feed.';

  @override
  String get feedHiddenUnavailable =>
      'Estos videos ya no están disponibles o no se pueden reproducir en este dispositivo. Probá con otro feed.';

  @override
  String get feedReviewSettings => 'Revisar ajustes';

  @override
  String get feedForYouEmpty =>
      'Tu feed Para ti está vacío.\nExplora videos y sigue a creadores para personalizarlo.';

  @override
  String get feedFollowingNothingNew =>
      'No hay nada nuevo de las personas que seguís.\nEncontrá más creadores que te gusten y seguilos.';

  @override
  String get feedFollowingAllSeen =>
      'Estás al día.\nYa viste todos los videos de las personas que seguís.';

  @override
  String get feedFollowingShowSeen => 'Volver a verlos';

  @override
  String get feedLatestEmpty => 'Aún no hay videos nuevos.\nVuelve pronto.';

  @override
  String get feedClassicEmpty => 'Aún no hay clásicos.\nVuelve pronto.';

  @override
  String get feedExploreVideos => 'Explorar videos';

  @override
  String get feedLoadingMore => 'Cargando más videos…';

  @override
  String get feedRefreshed => 'Feed actualizado';

  @override
  String get uploadUploadingVideo => 'Subiendo video';

  @override
  String get postPublishConfirmationTitle => 'Publicado en tu perfil';

  @override
  String get postPublishConfirmationView => 'Ver';

  @override
  String get postPublishConfirmationShare => 'Compartir';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniatura del video que acabas de publicar';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return '¿Mandás este loop también a $platforms?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Publicá una vez y aparecé también en $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Va a $platforms automáticamente.';
  }

  @override
  String get userSearchNoResults => 'No se encontraron usuarios';

  @override
  String get userPickerFilterByNameHint => 'Filtrar por nombre...';

  @override
  String get userPickerSearchByNameHint => 'Buscar por nombre...';

  @override
  String get userPickerClearSearchSemantics => 'Borrar búsqueda';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name ya fue agregado';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Seleccionar $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Eliminar a $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Tu gente está ahí fuera';

  @override
  String get userPickerEmptyFollowListBody =>
      'Sigue a personas con las que conectas. Cuando te sigan de vuelta, pueden colaborar.';

  @override
  String get userPickerGoBack => 'Volver';

  @override
  String get userPickerTypeNameToSearch => 'Escribe un nombre para buscar';

  @override
  String get userPickerUnavailable =>
      'La búsqueda de usuarios no está disponible. Inténtalo de nuevo más tarde.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'La búsqueda falló. Inténtalo de nuevo.';

  @override
  String get forgotPasswordTitle => 'Restablecer contraseña';

  @override
  String get forgotPasswordDescription =>
      'Ingresá tu email y te mandamos un link para restablecer la contraseña.';

  @override
  String get forgotPasswordEmailLabel => 'Dirección de email';

  @override
  String get forgotPasswordCancel => 'Cancelar';

  @override
  String get forgotPasswordSendLink => 'Enviar link por email';

  @override
  String get ageVerificationContentWarning => 'Advertencia de contenido';

  @override
  String get ageVerificationTitle => 'Verificación de edad';

  @override
  String get ageVerificationAdultDescription =>
      'Este contenido fue marcado como potencialmente adulto. Tenés que tener 18 años o más para verlo.';

  @override
  String get ageVerificationCreationDescription =>
      'Para usar la cámara y crear contenido, tenés que tener al menos 16 años.';

  @override
  String get ageVerificationAdultQuestion => '¿Tenés 18 años o más?';

  @override
  String get ageVerificationCreationQuestion => '¿Tenés 16 años o más?';

  @override
  String get ageVerificationNo => 'No';

  @override
  String get ageVerificationYes => 'Sí';

  @override
  String get navHome => 'Inicio';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navInbox => 'Bandeja';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navProfileLongPressHint => 'Reportar un bug';

  @override
  String get navMyProfile => 'Mi perfil';

  @override
  String get navNotifications => 'Notificaciones';

  @override
  String get navOpenCamera => 'Abrir cámara';

  @override
  String get navExploreClassics => 'Clásicos';

  @override
  String get navExploreTrending => 'En tendencia';

  @override
  String get navExploreForYou => 'Para vos';

  @override
  String get navExploreLists => 'Listas';

  @override
  String get routeErrorTitle => 'Error';

  @override
  String get routeInvalidHashtag => 'Hashtag inválido';

  @override
  String get routeInvalidConversationId => 'ID de conversación inválido';

  @override
  String get routeInvalidRequestId => 'ID de pedido inválido';

  @override
  String get routeInvalidListId => 'ID de lista inválido';

  @override
  String get routeInvalidUserId => 'ID de usuario inválido';

  @override
  String get routeInvalidVideoId => 'ID de video inválido';

  @override
  String get routeInvalidSoundId => 'ID de sonido inválido';

  @override
  String get routeInvalidQuestion => 'Enlace de pregunta inválido';

  @override
  String get routeInvalidCategory => 'Categoría inválida';

  @override
  String get routeNoVideosToDisplay => 'No hay videos para mostrar';

  @override
  String get routeGoHome => 'Ir al inicio';

  @override
  String get routeInvalidProfileId => 'ID de perfil inválido';

  @override
  String get routeUnknownPath => 'Esa página no está en la app.';

  @override
  String get routeDefaultListName => 'Lista';

  @override
  String get supportTitle => 'Centro de soporte';

  @override
  String get supportContactSupport => 'Contactar a soporte';

  @override
  String get supportAppealEmailSubject => 'Apelación de cuenta';

  @override
  String get supportAppealEmailBody =>
      'Les pido que revisen la decisión sobre mi cuenta.\n\nMi nombre de usuario (opcional)\n\nQué pasó';

  @override
  String get supportContactSupportSubtitle =>
      'Empezá una conversación o mirá los mensajes anteriores';

  @override
  String get supportReportBug => 'Reportar un bug';

  @override
  String get supportReportBugSubtitle => 'Problemas técnicos con la app';

  @override
  String get supportRequestFeature => 'Pedir una función';

  @override
  String get supportRequestFeatureSubtitle =>
      'Sugerí una mejora o una función nueva';

  @override
  String get supportSaveLogs => 'Guardar logs';

  @override
  String get supportSaveLogsSubtitle =>
      'Exportá los logs a un archivo para enviarlos manualmente';

  @override
  String get supportClearLogs => 'Borrar logs';

  @override
  String get supportClearLogsSubtitle =>
      'Borrá los logs capturados y empezá de cero';

  @override
  String get supportClearLogsConfirmTitle => '¿Borrar los logs capturados?';

  @override
  String get supportClearLogsConfirmButton => 'Borrar';

  @override
  String get supportLogsCleared => 'Logs borrados';

  @override
  String get supportFaq => 'Preguntas frecuentes';

  @override
  String get supportFaqSubtitle => 'Preguntas y respuestas comunes';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Ayudamos a padres y adolescentes a crear hábitos saludables en línea';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Cómo gestionamos las cuentas según la edad';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Conocé sobre verificación y autenticidad';

  @override
  String get supportLoginRequired => 'Iniciá sesión para contactar a soporte';

  @override
  String get supportExportingLogs => 'Exportando logs...';

  @override
  String get supportExportLogsFailed => 'No se pudieron exportar los logs';

  @override
  String get supportNoLogsToExport =>
      'Todavía no hay logs: empiezan de cero cada vez que abrís la app. Reproducí el problema y después volvé sin reiniciarla.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logs enviados a la app. Revisá la app donde los compartiste.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Registros guardados en $path';
  }

  @override
  String get supportRevealLogsAction => 'Mostrar en carpeta';

  @override
  String get supportCouldNotOpenMessages =>
      'No se pudieron abrir los mensajes de soporte';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'No se pudo abrir $pageName';
  }

  @override
  String get reportWhyReporting => '¿Por qué estás reportando este contenido?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine va a actuar sobre los reportes de contenido dentro de las 24 horas, removiendo el contenido y expulsando al usuario que lo publicó.';

  @override
  String get reportPrivateNotice =>
      'Este reporte va en privado al equipo de moderación de Divine. No se publica.';

  @override
  String get reportIncludeMessageTitle => 'Incluir este mensaje';

  @override
  String get reportIncludeMessageDescription =>
      'El equipo de moderación de Divine lo va a ver. Queda en privado y no se publica.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Este mensaje es demasiado largo para incluirlo. Desmarcá «$optionTitle» y probá de nuevo.';
  }

  @override
  String get reportDetailsTooLong =>
      'Tus detalles son demasiado largos para enviarlos. Acortalos y probá de nuevo.';

  @override
  String get reportBlockUser => 'Bloquear a este usuario';

  @override
  String get reportCancel => 'Cancelar';

  @override
  String get reportSubmit => 'Reportar';

  @override
  String get reportSelectReason =>
      'Elegí un motivo para reportar este contenido';

  @override
  String get reportOtherRequiresDetails =>
      'Describe el problema cuando elijas Otro';

  @override
  String get reportDetailsRequired => 'Describe el problema';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Solo texto: aquí no se pueden adjuntar fotos ni GIF.';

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
  String get reportReasonSpam => 'Spam o contenido no deseado';

  @override
  String get reportReasonSpamSubtitle => 'Contenido no deseado o repetitivo';

  @override
  String get reportReasonImpersonation => 'Suplantación de identidad';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Se hace pasar por otra persona';

  @override
  String get reportReasonHarassment => 'Acoso, bullying o amenazas';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Respuestas o menciones dañinas y no deseadas';

  @override
  String get reportReasonViolence => 'Contenido violento o extremista';

  @override
  String get reportReasonViolenceSubtitle =>
      'Contenido violento, extremista o dañino';

  @override
  String get reportReasonSexualContent => 'Contenido sexual o adulto';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Desnudez, pornografía o contenido explícito';

  @override
  String get reportReasonCopyright => 'Infracción de derechos de autor';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Uso no autorizado de propiedad intelectual';

  @override
  String get reportReasonFalseInfo => 'Información falsa';

  @override
  String get reportReasonFalseInfoSubtitle => 'Afirmaciones engañosas o falsas';

  @override
  String get reportReasonChildSafety => 'Violación de la seguridad infantil';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Inquietudes generales sobre la seguridad de menores';

  @override
  String get reportReasonCsam => 'Abuso sexual infantil';

  @override
  String get reportReasonCsamSubtitle =>
      'Contenido que muestra abuso sexual de menores';

  @override
  String get reportReasonUnderageUser => 'El usuario parece ser menor de 16';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'El titular de la cuenta parece ser menor de edad';

  @override
  String get reportReasonAiGenerated => 'Contenido generado por IA';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Contenido sospechoso de ser generado por IA';

  @override
  String get reportReasonOther => 'Otra violación de políticas';

  @override
  String get reportReasonOtherSubtitle => 'Infracciones no listadas arriba';

  @override
  String get reportFailed =>
      'No se pudo reportar el contenido. Probá de nuevo.';

  @override
  String get reportReceivedTitle => 'Reporte guardado';

  @override
  String get reportReceivedThankYou =>
      'Gracias por ayudar a mantener Divine seguro.';

  @override
  String get reportReceivedReviewNotice =>
      'Lo vamos a enviar automáticamente cuando tengas conexión. Nuestro equipo va a revisar tu reporte y tomar las medidas necesarias. Quizás recibas novedades por mensaje directo.';

  @override
  String get reportContactModeration => 'Escribile al equipo de moderación';

  @override
  String get reportLearnMoreAt => 'Más información en';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Cerrar';

  @override
  String listVideoCount(int count) {
    return '$count videos';
  }

  @override
  String listByAuthor(String name) {
    return 'por $name';
  }

  @override
  String get listDone => 'Listo';

  @override
  String get listErrorLoading => 'Error al cargar las listas';

  @override
  String get listCreateNewList => 'Crear lista nueva';

  @override
  String get listTypeSheetTitle => 'Lista nueva';

  @override
  String get listTypeVideoList => 'Lista de videos';

  @override
  String get listTypePeopleList => 'Lista de personas';

  @override
  String get listNewPeopleList => 'Nueva lista de personas';

  @override
  String get listNameLabel => 'Nombre de la lista';

  @override
  String get listDescriptionLabel => 'Descripción (opcional)';

  @override
  String get listPrivateListSubtitle =>
      'Los videos quedan privados. El nombre, la descripción, las etiquetas y la portada siguen visibles.';

  @override
  String get listVisibilityPublic => 'Pública';

  @override
  String get listVisibilityPrivate => 'Privada';

  @override
  String get profileListsEmpty =>
      'Todavía no tenés listas. Armá una con los loops que querés tener juntos.';

  @override
  String get seriesCoverLabel => 'Portada';

  @override
  String get seriesCoverPickerTitle => 'Elegir una portada';

  @override
  String get seriesEditInfoAction => 'Editar info de la serie';

  @override
  String get seriesNameLabel => 'Nombre de la serie';

  @override
  String get seriesMakePublicSubtitle =>
      'Dejá que otras personas vean esta serie';

  @override
  String get seriesSaveVideoAction => 'Guardar como un solo video';

  @override
  String get seriesSaveVideoBody =>
      'Todos tus episodios seguidos, en un solo video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Ahora solo hay $available de $total episodios disponibles. Los demás no van a estar en el video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Descargando episodios: $done de $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Uniendo tus episodios';

  @override
  String get seriesSaveVideoKeepOpen =>
      'Dejá Divine abierto hasta que termine.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'No pudimos descargar todos los episodios. Revisá tu conexión y probá de nuevo.';

  @override
  String get seriesSaveVideoFailed =>
      'No pudimos guardar tu serie como un solo video. Probá de nuevo.';

  @override
  String get seriesEditVideoAction => 'Editar antes de guardar';

  @override
  String get seriesEditVideoPreparing => 'Preparando tus episodios';

  @override
  String get seriesEditVideoFailed =>
      'No pudimos abrir tu serie en el editor. Probá de nuevo.';

  @override
  String get seriesDeleteAction => 'Eliminar serie';

  @override
  String get seriesDeleteConfirmTitle => '¿Eliminar la serie?';

  @override
  String get seriesDeleteConfirmBody =>
      'Esto quita la serie de los relays. Los videos de la serie no se van a eliminar.';

  @override
  String get seriesDeleteFailed => 'No se pudo eliminar la serie';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Al guardar, se elimina la portada que elegiste. Solo vos podés ver la lista de episodios. El nombre, la descripción y las etiquetas siguen visibles.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Al guardar, se elimina la portada que elegiste. La lista de episodios se cifra para que solo vos la veas. El nombre, la descripción y las etiquetas siguen visibles, y las copias ya compartidas pueden persistir.';

  @override
  String get seriesEditTitle => 'Editar serie';

  @override
  String get listEditTitle => 'Editar lista';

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
  String get listShareButton => 'Compartir';

  @override
  String get listManageButton => 'Gestionar';

  @override
  String get peopleListsManagePeopleButton => 'Gestionar personas';

  @override
  String get listShareFailed =>
      'No se pudo compartir esta lista. Probá de nuevo.';

  @override
  String get listSave => 'Guardar';

  @override
  String get listContinue => 'Continuar';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'No se pudo actualizar esta lista. Probá de nuevo.';

  @override
  String get listMakePrivateTitle => '¿Hacer privada esta lista?';

  @override
  String get listMakePrivateWarning =>
      'Los videos se cifran para que solo vos los veas. El nombre, la descripción, las etiquetas y la portada siguen visibles, y las copias ya compartidas pueden persistir.';

  @override
  String get listMakePublicTitle => '¿Hacer pública esta lista?';

  @override
  String get listMakePublicWarning =>
      'Cualquiera con el enlace puede ver esta lista y sus videos.';

  @override
  String listShareSubject(String name) {
    return '$name en Divine';
  }

  @override
  String get listCreate => 'Crear';

  @override
  String get listCreateFailed => 'No se pudo crear la lista';

  @override
  String get keyManagementTitle => 'Claves de Nostr';

  @override
  String get keyManagementWhatAreKeys => '¿Qué son las claves de Nostr?';

  @override
  String get keyManagementExplanation =>
      'Tu identidad en Nostr es un par de claves criptográficas:\n\n• Tu clave pública (npub) es como tu nombre de usuario — compartila tranqui\n• Tu clave privada (nsec) es como tu contraseña — ¡mantenela en secreto!\n\nTu nsec te permite acceder a tu cuenta en cualquier app de Nostr.';

  @override
  String get keyManagementImportTitle => 'Importar clave existente';

  @override
  String get keyManagementImportSubtitle =>
      '¿Ya tenés una cuenta en Nostr? Pegá tu clave privada (nsec) para acceder acá.';

  @override
  String get keyManagementImportButton => 'Importar clave';

  @override
  String get keyManagementImportWarning =>
      '¡Esto va a reemplazar tu clave actual!';

  @override
  String get keyManagementBackupTitle => 'Respaldá tu clave';

  @override
  String get keyManagementBackupSubtitle =>
      'Guardá tu clave privada (nsec) para usar tu cuenta en otras apps de Nostr.';

  @override
  String get keyManagementCopyNsec => 'Copiar mi clave privada (nsec)';

  @override
  String get keyManagementNeverShare => '¡Nunca compartas tu nsec con nadie!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Tu clave está en el servicio de inicio de sesión de Divine, no en este dispositivo. Confirma tu contraseña y la traemos por ti.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Tu clave la guarda el servicio de inicio de sesión de Divine. Introduce la contraseña de tu cuenta y la traemos.';

  @override
  String get keyManagementKeycastCopyKey => 'Copiar clave';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Tu dispositivo bloqueó la copia, así que tu clave no llegó al portapapeles.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Esa contraseña no coincide. Vuelve a intentarlo.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Demasiados intentos. Cierra esto y empieza de nuevo.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Demasiadas solicitudes de la clave. Espera unos minutos y vuelve a intentarlo.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Tu sesión ha caducado. Inicia sesión de nuevo para copiar tu clave.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Verifica tu dirección de correo electrónico antes de copiar tu clave.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine gestiona las claves de esta cuenta, así que no se pueden copiar aquí.';

  @override
  String get keyManagementKeycastNoKey =>
      'No hay ninguna clave registrada para esta cuenta.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'No se pudo conectar con el servicio de inicio de sesión. Probá de nuevo.';

  @override
  String get keyManagementRestrictedTitle => 'Divine gestiona tus claves';

  @override
  String get keyManagementRestrictedBody =>
      'Para mantener tu cuenta segura, aquí no están disponibles la copia de seguridad de la clave ni la importación de otra clave.';

  @override
  String get keyManagementPasteKey => 'Pegá tu clave privada';

  @override
  String get keyManagementInvalidFormat =>
      'Formato de clave inválido. Tiene que empezar con \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => '¿Importar esta clave?';

  @override
  String get keyManagementConfirmImportBody =>
      'Esto va a reemplazar tu identidad actual con la importada.\n\nTu clave actual se va a perder salvo que la hayas respaldado antes.';

  @override
  String get keyManagementImportConfirm => 'Importar';

  @override
  String get keyManagementImportSuccess => '¡Clave importada con éxito!';

  @override
  String get keyManagementImportFailed =>
      'No se pudo importar la clave. Probá de nuevo.';

  @override
  String get keyManagementExportSuccess =>
      '¡Clave privada copiada al portapapeles!\n\nGuardala en un lugar seguro.';

  @override
  String get keyManagementExportFailed =>
      'No se pudo exportar la clave. Probá de nuevo.';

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
  String get keyManagementYourPublicKeyLabel => 'Tu clave pública (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Copiar clave pública';

  @override
  String get keyManagementPublicKeyCopied => 'Clave pública copiada';

  @override
  String get saveOriginalSavedToCameraRoll => 'Guardado en el carrete';

  @override
  String get saveOriginalShare => 'Compartir';

  @override
  String get saveOriginalDone => 'Listo';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Se necesita acceso a Fotos';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Para guardar videos, permití el acceso a Fotos en Ajustes.';

  @override
  String get saveOriginalOpenSettings => 'Abrir Ajustes';

  @override
  String get saveOriginalNotNow => 'Ahora no';

  @override
  String get saveOriginalDownloadFailed => 'Falló la descarga';

  @override
  String get saveOriginalDismiss => 'Descartar';

  @override
  String get saveOriginalDownloadingVideo => 'Descargando video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Guardando en el carrete';

  @override
  String get saveOriginalFetchingVideo => 'Obteniendo el video de la red...';

  @override
  String get saveOriginalSavingVideo =>
      'Guardando el video original en tu carrete...';

  @override
  String get soundTitle => 'Sonido';

  @override
  String get soundOriginalSound => 'Sonido original';

  @override
  String get soundSourceVideo => 'Video de origen';

  @override
  String get soundNoVideosYet => 'Todavía no hay videos';

  @override
  String get soundBeFirstToUse => '¡Sé el primero en usar este sonido!';

  @override
  String get soundFailedToLoadVideos => 'No se pudieron cargar los videos';

  @override
  String get soundRetry => 'Reintentar';

  @override
  String get soundVideosUnavailable => 'Videos no disponibles';

  @override
  String get soundCouldNotLoadDetails =>
      'No se pudieron cargar los detalles del video';

  @override
  String get soundPreview => 'Previsualizar';

  @override
  String get soundStop => 'Parar';

  @override
  String get soundUseSound => 'Usar sonido';

  @override
  String get soundNoVideoCount => 'Todavía no hay videos';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count videos';
  }

  @override
  String get soundUnableToPreview =>
      'No se puede previsualizar el sonido: no hay audio disponible';

  @override
  String get soundPreviewFailed =>
      'No se pudo reproducir la previsualización. Probá de nuevo.';

  @override
  String get soundViewSource => 'Ver origen';

  @override
  String get soundCreditEdited => 'editado';

  @override
  String get soundCloseTooltip => 'Cerrar';

  @override
  String get legalTitle => 'Legal';

  @override
  String get legalTermsOfService => 'Términos del Servicio';

  @override
  String get legalTermsOfServiceSubtitle => 'Términos y condiciones de uso';

  @override
  String get legalPrivacyPolicy => 'Política de Privacidad';

  @override
  String get legalPrivacyPolicySubtitle => 'Cómo manejamos tus datos';

  @override
  String get legalSafetyStandards => 'Estándares de Seguridad';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Pautas de la comunidad y seguridad';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Política de derechos de autor y de remoción';

  @override
  String get legalOpenSourceLicenses => 'Licencias de código abierto';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Atribuciones de paquetes de terceros';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'No se pudo abrir $pageName';
  }

  @override
  String get categoryAction => 'Acción';

  @override
  String get categoryAdventure => 'Aventura';

  @override
  String get categoryAnimals => 'Animales';

  @override
  String get categoryAnimation => 'Animación';

  @override
  String get categoryArchitecture => 'Arquitectura';

  @override
  String get categoryArt => 'Arte';

  @override
  String get categoryAutomotive => 'Autos';

  @override
  String get categoryAwardShow => 'Entrega de premios';

  @override
  String get categoryAwards => 'Premios';

  @override
  String get categoryBaseball => 'Béisbol';

  @override
  String get categoryBasketball => 'Básquet';

  @override
  String get categoryBeauty => 'Belleza';

  @override
  String get categoryBeverage => 'Bebidas';

  @override
  String get categoryCars => 'Autos';

  @override
  String get categoryCelebration => 'Celebración';

  @override
  String get categoryCelebrities => 'Famosos';

  @override
  String get categoryCelebrity => 'Famoso';

  @override
  String get categoryCityscape => 'Paisaje urbano';

  @override
  String get categoryComedy => 'Comedia';

  @override
  String get categoryConcert => 'Concierto';

  @override
  String get categoryCooking => 'Cocina';

  @override
  String get categoryCostume => 'Disfraz';

  @override
  String get categoryCrafts => 'Manualidades';

  @override
  String get categoryCrime => 'Crimen';

  @override
  String get categoryCulture => 'Cultura';

  @override
  String get categoryDance => 'Baile';

  @override
  String get categoryDiy => 'Hazlo vos mismo';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Educación';

  @override
  String get categoryEmotional => 'Emotivo';

  @override
  String get categoryEmotions => 'Emociones';

  @override
  String get categoryEntertainment => 'Entretenimiento';

  @override
  String get categoryEvent => 'Evento';

  @override
  String get categoryFamily => 'Familia';

  @override
  String get categoryFans => 'Fans';

  @override
  String get categoryFantasy => 'Fantasía';

  @override
  String get categoryFashion => 'Moda';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Cine';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Comida';

  @override
  String get categoryFootball => 'Fútbol americano';

  @override
  String get categoryFurniture => 'Muebles';

  @override
  String get categoryGaming => 'Videojuegos';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Cuidado personal';

  @override
  String get categoryGuitar => 'Guitarra';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Salud';

  @override
  String get categoryHockey => 'Hockey';

  @override
  String get categoryHoliday => 'Feriado';

  @override
  String get categoryHome => 'Hogar';

  @override
  String get categoryHomeImprovement => 'Reformas del hogar';

  @override
  String get categoryHorror => 'Terror';

  @override
  String get categoryHospital => 'Hospital';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Diseño de interiores';

  @override
  String get categoryInterview => 'Entrevista';

  @override
  String get categoryKids => 'Chicos';

  @override
  String get categoryLifestyle => 'Estilo de vida';

  @override
  String get categoryMagic => 'Magia';

  @override
  String get categoryMakeup => 'Maquillaje';

  @override
  String get categoryMedical => 'Medicina';

  @override
  String get categoryMusic => 'Música';

  @override
  String get categoryMystery => 'Misterio';

  @override
  String get categoryNature => 'Naturaleza';

  @override
  String get categoryNews => 'Noticias';

  @override
  String get categoryOutdoor => 'Al aire libre';

  @override
  String get categoryParty => 'Fiesta';

  @override
  String get categoryPeople => 'Gente';

  @override
  String get categoryPerformance => 'Espectáculo';

  @override
  String get categoryPets => 'Mascotas';

  @override
  String get categoryPolitics => 'Política';

  @override
  String get categoryPrank => 'Broma';

  @override
  String get categoryPranks => 'Bromas';

  @override
  String get categoryRealityShow => 'Reality';

  @override
  String get categoryRelationship => 'Relación';

  @override
  String get categoryRelationships => 'Relaciones';

  @override
  String get categoryRomance => 'Romance';

  @override
  String get categorySchool => 'Escuela';

  @override
  String get categoryScienceFiction => 'Ciencia ficción';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Compras';

  @override
  String get categorySkateboarding => 'Skate';

  @override
  String get categorySkincare => 'Cuidado de la piel';

  @override
  String get categorySoccer => 'Fútbol';

  @override
  String get categorySocialGathering => 'Encuentro social';

  @override
  String get categorySocialMedia => 'Redes sociales';

  @override
  String get categorySports => 'Deportes';

  @override
  String get categoryTalkShow => 'Programa de entrevistas';

  @override
  String get categoryTech => 'Tecno';

  @override
  String get categoryTechnology => 'Tecnología';

  @override
  String get categoryTelevision => 'Televisión';

  @override
  String get categoryToys => 'Juguetes';

  @override
  String get categoryTransportation => 'Transporte';

  @override
  String get categoryTravel => 'Viajes';

  @override
  String get categoryUrban => 'Urbano';

  @override
  String get categoryViolence => 'Violencia';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Lucha libre';

  @override
  String get profileSetupUploadStaged => 'Subida — toca Guardar para aplicar';

  @override
  String inboxBlockedUser(String displayName) {
    return 'Bloqueaste a $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'Desbloqueaste a $displayName';
  }

  @override
  String get inboxRemovedConversation => 'Conversación eliminada';

  @override
  String get inboxRestorePausedTitle =>
      'Algunos chats no terminaron de restaurarse';

  @override
  String get conversationRestorePausedTitle =>
      'Este chat no terminó de restaurarse';

  @override
  String get inboxRestoreRetryAction => 'Reintentar';

  @override
  String get inboxRestoringMessages => 'Restaurando tus mensajes…';

  @override
  String get inboxEmptyTitle => 'Aún no hay mensajes';

  @override
  String get inboxEmptySubtitle => 'El botón + no muerde.';

  @override
  String get inboxLoadErrorTitle => 'Los mensajes no cargaron';

  @override
  String get inboxLoadErrorSubtitle => 'Revisá tu conexión y probá de nuevo.';

  @override
  String get inboxFilterAll => 'Todos';

  @override
  String get inboxFilterUnread => 'No leídos';

  @override
  String get dmBlockedThreadTitle => 'Bloqueaste esta cuenta';

  @override
  String get dmBlockedThreadBody =>
      'Los mensajes se quedan aquí para que puedas leerlos o capturarlos. Desbloquea para responder.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Bloqueaste a $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloqueaste a $count personas acá',
      many: 'Bloqueaste a $count personas acá',
      one: 'Bloqueaste a $count persona acá',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Los mensajes se quedan acá para que puedas leerlos o capturarlos. Desbloqueá desde su perfil para responder.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los mensajes de estas personas están ocultos acá. Igual pueden ver lo que enviás.',
      many: 'Los mensajes de estas personas están ocultos acá. Igual pueden ver lo que enviás.',
      one: 'Los mensajes de esta persona están ocultos acá. Igual puede ver lo que enviás.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chat nuevo sin estas personas',
      many: 'Chat nuevo sin estas personas',
      one: 'Chat nuevo sin esta persona',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Mensaje oculto';

  @override
  String get dmHiddenMessageShowAction => 'Mostrar';

  @override
  String get dmUnresolvedThreadTitle => 'No se pudo cargar esta conversación';

  @override
  String get dmUnresolvedThreadBody =>
      'Volvé y abrila de nuevo. Vas a poder responder cuando cargue.';

  @override
  String get inboxFilterBlocked => 'Bloqueados';

  @override
  String get inboxBlockedEmptyTitle => 'No hay chats bloqueados';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Las cuentas que bloquees aparecerán aquí.';

  @override
  String get inboxBlockedNoMessages => 'Sin mensajes';

  @override
  String get inboxUnreadEmptyTitle => 'Estás al día';

  @override
  String get inboxUnreadEmptySubtitle =>
      'No tenés mensajes sin leer ahora mismo.';

  @override
  String get inboxSearchHint => 'Buscar mensajes';

  @override
  String get inboxSupportRowTitle => 'Moderación de Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Errores, moderación, temas de cuenta: te escuchamos.';

  @override
  String get inboxSearchEmptyTitle => 'Sin coincidencias';

  @override
  String get inboxSearchEmptySubtitle =>
      'Probá con otro nombre u otra palabra.';

  @override
  String inboxActionReport(String displayName) {
    return 'Reportar a $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Bloquear a $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Desbloquear a $displayName';
  }

  @override
  String get inboxActionRemove => 'Eliminar conversación';

  @override
  String get inboxRemoveConfirmTitle => '¿Eliminar conversación?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Esto quita de tu bandeja de entrada tu conversación con $displayName. Si te vuelve a escribir, se inicia una conversación nueva.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Eliminar';

  @override
  String get inboxCollabInviteCardTitle => 'Invitación a colaborar';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video sin título';

  @override
  String get clickableTextViewVideoLink => 'Ver video';

  @override
  String get messageExternalLinkDialogTitle => '¿Abrir enlace externo?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Este enlace lleva a un sitio externo y puede no ser seguro:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Abrir';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-publicar';

  @override
  String get inboxCollabInviteNotMineButton => 'No es mío';

  @override
  String get inboxCollabInvitePreviewTitle => 'Invitación para co-publicar';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Invitación para co-publicar de $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Co-publicar añade este video a tu línea de tiempo como colaboración.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Aceptada';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignorada';

  @override
  String get inboxCollabInviteAcceptError =>
      'No se pudo aceptar. Inténtalo de nuevo.';

  @override
  String get inboxCollabInviteSentStatus => 'Invitación enviada';

  @override
  String get inboxSharedVideoPreview => 'Compartió un video';

  @override
  String get inboxFileMessageFile => 'Archivo';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable =>
      'Divine todavía no puede abrir esto.';

  @override
  String get inboxFilePreviewFile => 'Envió un archivo';

  @override
  String get inboxFilePreviewPhoto => 'Envió una foto';

  @override
  String get inboxFilePreviewVideo => 'Envió un video';

  @override
  String get inboxFilePreviewAudio => 'Envió un mensaje de audio';

  @override
  String get inboxVoiceMessageLabel => 'Mensaje de voz';

  @override
  String get inboxVoiceMessagePlay => 'Reproducir mensaje de voz';

  @override
  String get inboxVoiceMessagePause => 'Pausar mensaje de voz';

  @override
  String get inboxVoiceMessageLoading => 'Cargando mensaje de voz';

  @override
  String get inboxVoiceMessagePosition => 'Posición en el mensaje de voz';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position de $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'No se pudo cargar este mensaje de voz. Toca reproducir para intentarlo de nuevo.';

  @override
  String get inboxVoiceMessageGone =>
      'Este mensaje de voz ya no está disponible.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Este mensaje de voz no se puede reproducir aquí.';

  @override
  String get inboxConversationCollabInvitePreview => 'Invitación a colaborar';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Te invitaron a colaborar en $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Te invitaron a colaborar en un video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'no se enviaron $count invitaciones de colaborador.',
      one: 'no se envió 1 invitación de colaborador.',
    );
    return 'Video publicado, pero $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'No pudimos saber con quién es esta conversación. Ábrela de nuevo desde tu bandeja.';

  @override
  String get dmSendBlockedMessage =>
      'Solo puedes escribir a cuentas oficiales de Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Nadie lee esta conversación. Escribe a Divine Moderation en su lugar.';

  @override
  String get dmDeleteRefusedMessage => 'No se pudo eliminar para todos.';

  @override
  String get dmDeleteRefusedDetails =>
      'Es posible que algunas personas todavía puedan ver este mensaje.';

  @override
  String get dmRetiredThreadClosedTitle => 'Esta conversación está cerrada.';

  @override
  String get dmFormerModerationAccountName => 'Cuenta de moderación anterior';

  @override
  String get dmNoteToSelfName => 'Yo';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Este aviso de Divine Moderation no se puede eliminar.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Movimos Divine Moderation a una cuenta nueva. Ya nadie lee esta.';

  @override
  String get dmRetiredThreadOpenSupport => 'Enviar mensaje a Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'No se pudo enviar el mensaje';

  @override
  String get dmResendFailedMessage => 'Sigue sin poder enviarse';

  @override
  String get dmSendFailedSubtitle => 'Reenvíalo ahora o deja de intentarlo.';

  @override
  String get dmSendFailedRetry => 'Reintentar';

  @override
  String get dmSendPartialMessage =>
      'Enviado, pero no se sincronizó con tus otros dispositivos';

  @override
  String get dmConversationLoadError => 'No se pudieron cargar los mensajes';

  @override
  String get dmConversationTyping => 'Escribiendo…';

  @override
  String get dmMessageInputHint => 'Di algo…';

  @override
  String get dmMessageBubbleSentHint => 'Mensaje enviado';

  @override
  String get dmMessageBubbleReceivedHint => 'Mensaje recibido';

  @override
  String get dmMessageBubbleLongPressHint => 'Acciones del mensaje';

  @override
  String get dmMessageBubbleFailedTapHint => 'Reenviar o eliminar este mensaje';

  @override
  String get dmMessageActionCopyText => 'Copiar texto';

  @override
  String get dmMessageActionCopyVideoUrl => 'Copiar URL del video';

  @override
  String get dmMessageActionDeleteForEveryone => 'Eliminar para todos';

  @override
  String get dmMessageActionReport => 'Reportar';

  @override
  String get dmMessageActionRetrySend => 'Reenviar';

  @override
  String get dmMessageActionCancelSend => 'Dejar de intentar';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Añadir reacción con emoji personalizado';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Mensaje a $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Respóndete a ti mismo…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Responder a este reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Respondió tu pregunta: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Respondiste: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Responder con un video';

  @override
  String get dmReelReplyViewChat => 'Ver chat';

  @override
  String get dmReelReplySentAnnouncement => 'Respuesta enviada';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Reaccionaste $emoji';
  }

  @override
  String get dmReelReplyFailed => 'No se pudo enviar';

  @override
  String get dmReelReplyUnverified => 'No se pudo confirmar el envío';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Tu reacción: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name reaccionó con $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Enviando reacción: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'No se pudo enviar tu reacción $emoji. Tocá dos veces para reintentar';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Reintentando la reacción';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Termina de eliminar tu reacción anterior antes de añadir otra.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reacciones';

  @override
  String get dmReactionsViewA11yLabel => 'Ver quién reaccionó';

  @override
  String get dmReactionRemoveAction => 'Quitar';

  @override
  String get dmReactionRetryAction => 'Reintentar';

  @override
  String get dmFormatBold => 'Negrita';

  @override
  String get dmFormatItalic => 'Cursiva';

  @override
  String get dmFormatStrikethrough => 'Tachado';

  @override
  String get dmFormatCode => 'Código';

  @override
  String get dmStatusFailed => 'No se pudo enviar';

  @override
  String get dmStatusNotSentToEveryone => 'No se envió a todos';

  @override
  String get dmStatusNotSent => 'No se envió';

  @override
  String get inboxConversationActionsSheetLabel =>
      'Acciones de la conversación';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Conversación con $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'No leída, conversación con $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Mostrar acciones de la conversación';

  @override
  String get exploreSearchHint => 'Buscar...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count videos';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'No se pudo actualizar la suscripción. Probá de nuevo.';

  @override
  String get curatedListEmptyTitle => 'No hay videos en esta lista';

  @override
  String get curatedListEmptySubtitle => 'Agregá algunos videos para arrancar';

  @override
  String get curatedListLoadingVideos => 'Cargando videos...';

  @override
  String get curatedListFailedToLoad => 'No se pudo cargar la lista';

  @override
  String get curatedListVideoNotAvailable => 'Video no disponible';

  @override
  String get curatedListActionsTooltip => 'Acciones de la lista';

  @override
  String get curatedListDeleteConfirmTitle => '¿Eliminar la lista?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Esto quita la lista de los relays. Los videos de la lista no se van a eliminar.';

  @override
  String get curatedListDeletedSnack => 'Lista eliminada';

  @override
  String get curatedListDeleteFailed => 'No se pudo eliminar la lista';

  @override
  String get peopleListsActionsTooltip => 'Acciones de la lista';

  @override
  String get listDeleteAction => 'Eliminar lista';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => '¿Eliminar la lista?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Esto elimina la lista para todos. No vas a dejar de seguir a las personas que están en ella.';

  @override
  String get peopleListsDeleteFailed => 'No se pudo eliminar la lista';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonSomethingWentWrong => 'Algo salió mal';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonBack => 'Volver';

  @override
  String get commonReload => 'Recargar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonNotNow => 'Ahora no';

  @override
  String get commonLoading => 'Cargando';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'No se pudo actualizar la portada. Inténtalo de nuevo.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Portada actualizada';

  @override
  String get videoMetadataC2paMissingTitle =>
      '¿Publicar sin credenciales de contenido?';

  @override
  String get videoMetadataC2paMissingBody =>
      'No pudimos añadir las credenciales de contenido a este video. Volvé a generarlo para intentarlo de nuevo o publicalo tal cual.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Las credenciales de contenido necesitan conexión a internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'El servicio de credenciales de contenido no respondió. No es cosa de tu conexión.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Volver a generar';

  @override
  String get videoMetadataC2paMissingSkip => 'Omitir';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Sin credenciales de contenido en esta versión';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Esta versión de Divine no puede incluir credenciales de contenido en tus videos. Igual podés publicarlos como siempre.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Instalá Divine desde Zapstore o Google Play para añadir credenciales de contenido.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Instalá Divine desde la App Store para añadir credenciales de contenido.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'No se descargó la animación';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'No pudimos descargar la animación de $names. Intentá de nuevo o seguí con la versión fija.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Usar la versión fija';

  @override
  String get videoMetadataLooksMissingTitle => 'No se descargó el efecto';

  @override
  String get videoMetadataLooksMissingBody =>
      'No pudimos descargar un efecto de este video. Intentá de nuevo o seguí sin él.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Seguir sin el efecto';

  @override
  String get videoMetadataGenerationFailed => 'Generación fallida';

  @override
  String get videoMetadataTags => 'Etiquetas';

  @override
  String get videoMetadataExpiration => 'Vencimiento';

  @override
  String get videoMetadataExpirationNotExpire => 'No caduca';

  @override
  String get videoMetadataExpirationOneDay => '1 día';

  @override
  String get videoMetadataExpirationOneWeek => '1 semana';

  @override
  String get videoMetadataExpirationOneMonth => '1 mes';

  @override
  String get videoMetadataExpirationOneYear => '1 año';

  @override
  String get videoMetadataExpirationOneDecade => '1 década';

  @override
  String get videoMetadataContentWarnings => 'Advertencias de contenido';

  @override
  String get videoEditorStickers => 'Stickers';

  @override
  String get trendingTitle => 'Tendencias';

  @override
  String get libraryDeleteConfirm => 'Eliminar';

  @override
  String get libraryWebUnavailableHeadline =>
      'La biblioteca está en la app móvil';

  @override
  String get libraryWebUnavailableDescription =>
      'Los borradores y clips se guardan en tu dispositivo; abre Divine en el teléfono para gestionarlos.';

  @override
  String get librarySeriesGuideTitle => 'Cómo funcionan las series';

  @override
  String get librarySeriesIntro =>
      'Una serie reúne tus videos para que la gente pueda verlos en orden.';

  @override
  String get librarySeriesVisibility =>
      'El nombre y la descripción de tu serie son públicos, incluso antes de que agregues el primer episodio.';

  @override
  String get librarySeriesAddHelp =>
      'Elegí los videos que ya publicaste en el orden en que querés que se vean. Si movés un video a otra serie, sale de la primera.';

  @override
  String get librarySeriesPostHelp =>
      'Elegí una serie en «Detalles de la publicación». Un borrador se convierte en episodio recién cuando lo publicás.';

  @override
  String get librarySeriesManageHelp =>
      'Tocá una serie para editar sus detalles. Si sacás un episodio de una serie, el video sigue en tu perfil.';

  @override
  String get librarySeriesOrderHelp =>
      'Arrastrá los seis puntos al lado de un episodio para moverlo. Después tocá la marca de verificación para guardar los cambios. El primer video es el episodio 1.';

  @override
  String get librarySeriesSignIn =>
      'Iniciá sesión para crear y administrar series.';

  @override
  String get librarySeriesEdit => 'Editar serie';

  @override
  String get libraryNoDraftsForSeries => 'No hay borradores para agregar';

  @override
  String get librarySeriesAddDrafts => 'Agregar borradores';

  @override
  String get libraryTabDrafts => 'Borradores';

  @override
  String get libraryTabClips => 'Clips';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'De otros';

  @override
  String get libraryScheduledSectionTitle => 'Programados';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Sale $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Esperando al servidor';

  @override
  String get libraryScheduledBadgeFailed => 'No salió';

  @override
  String get libraryScheduledBadgeUploading => 'Subiendo';

  @override
  String get libraryScheduledRemoteTitle => 'Programado en otro dispositivo';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Más acciones para $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Cambiar la hora';

  @override
  String get libraryScheduledActionPublishNow => 'Publicar ahora';

  @override
  String get libraryScheduledActionRetry => 'Intentar de nuevo';

  @override
  String get libraryScheduledActionCancel => 'Cancelar la publicación';

  @override
  String get libraryScheduledCancelTitle => '¿Cancelar esta publicación?';

  @override
  String get libraryScheduledCancelMessage =>
      'Vuelve a tus borradores. No se publica nada.';

  @override
  String get libraryScheduledCancelConfirm => 'Sí, cancelala';

  @override
  String get libraryScheduledCancelKeep => 'Dejarla';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Cancelada. Está de vuelta en tus borradores.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Movida a la hora nueva.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Publicada.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Intentando de nuevo.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar => 'Tarde: esa ya salió.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'No se pudo contactar al relay. Probá de nuevo en un rato.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'No funcionó. Probá de nuevo.';

  @override
  String get libraryDeleteSelectedClipsTooltip =>
      'Eliminar clips seleccionados';

  @override
  String get libraryCloseSemanticLabel => 'Cerrar biblioteca';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Dejar de seleccionar clips';

  @override
  String get librarySelectClipsSemanticLabel => 'Seleccionar clips';

  @override
  String get libraryGridSizeLabel => 'Tamaño de la cuadrícula';

  @override
  String get libraryDisplayOptionsLabel => 'Orden y tamaño de cuadrícula';

  @override
  String get libraryMoreActionsSemanticLabel => 'Más acciones de la biblioteca';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count columnas',
      one: '1 columna',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Seleccionar';

  @override
  String get librarySortNewestCreation => 'Creación más reciente';

  @override
  String get librarySortOldestCreation => 'Creación más antigua';

  @override
  String get librarySortLongestClip => 'Clip más largo';

  @override
  String get librarySortShortestClip => 'Clip más corto';

  @override
  String get librarySortSquareFirst => 'Cuadrados primero';

  @override
  String get librarySortVerticalFirst => 'Verticales primero';

  @override
  String get libraryDeleteClipsWarning => 'No se puede deshacer.';

  @override
  String get libraryPreparingVideo => 'Preparando video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Crear video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0 guardados en $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount guardados, $failureCount fallidos';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'No se pudo guardar en $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Permiso denegado para $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Agregar clips de tu galería';

  @override
  String get libraryGalleryImportExplainerTitle => 'Recuperá tus clips';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Solo podés recuperar clips que grabaste con la cámara de Divine. Primero verificamos cada uno con C2PA, para que no se cuele nada más en tus clips.';

  @override
  String get libraryGalleryImportExplainerButton => 'Elegir clips';

  @override
  String get libraryGalleryImportTitle => 'Agregar desde la galería';

  @override
  String get libraryGalleryImportItemWaiting => 'En espera…';

  @override
  String get libraryGalleryImportItemChecking => 'Comprobando…';

  @override
  String get libraryGalleryImportItemAdded => 'Agregado a tus clips';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'Ya está en tus clips';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'No pudimos confirmar que se grabó con Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'No se pudo revisar ahora. Probá más tarde.';

  @override
  String get libraryGalleryImportDone => 'Listo';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Guardar los clips seleccionados en tu galería';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se guardaron $count clips sin su prueba, así que no pueden volver a tus clips.',
      many:
          'Se guardaron $count clips sin su prueba, así que no pueden volver a tus clips.',
      one: 'Se guardó 1 clip sin su prueba, así que no puede volver a tus clips.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Detalles';

  @override
  String get libraryGallerySaveWarningTitle => 'Guardados sin prueba';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Solo pueden volver de tu galería los clips con prueba de que se grabaron con Divine. Las copias de estos clips se guardaron sin ella.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'No pudimos agregar su prueba en este momento, quizás porque no tenías conexión. Probá de nuevo para guardar una copia con prueba.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Los clips de stop motion están hechos con fotos, que no pueden llevar prueba.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Esta versión de Divine no puede agregar prueba a los clips.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Este clip no tiene prueba, y Divine no puede agregársela después.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Guardado con su prueba';

  @override
  String get libraryGallerySaveSigning => 'Agregando la prueba a tus clips…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Guardando el clip $current de $total…',
      many: 'Guardando el clip $current de $total…',
      one: 'Guardando tu clip…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count clips',
      one: 'Se eliminó 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Deshacer';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Se elimina automáticamente en $daysLeft días',
      one: 'Se elimina automáticamente mañana',
      zero: 'Se elimina automáticamente hoy',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts =>
      'No se pudieron cargar los borradores';

  @override
  String get libraryCouldNotLoadClips => 'No se pudieron cargar los clips';

  @override
  String get libraryOpenErrorDescription =>
      'Algo salió mal al abrir tu biblioteca. Puedes intentarlo de nuevo.';

  @override
  String get libraryNoDraftsYetTitle => 'Aún no hay borradores';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Los videos que guardes como borrador aparecerán aquí';

  @override
  String get libraryNoSavedClipsTitle => 'Todavía no guardaste ningún clip';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Acá van a aparecer los clips de otras personas que guardás.';

  @override
  String get libraryNoClipsYetTitle => 'Aún no hay clips';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Tus clips de video grabados aparecerán aquí';

  @override
  String get libraryDraftDeletedSnackbar => 'Borrador eliminado';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'No se pudo eliminar el borrador';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Borrador duplicado';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'No se pudo duplicar el borrador';

  @override
  String get libraryDraftInProgressBadge => 'En curso';

  @override
  String get libraryDraftActionPost => 'Publicar';

  @override
  String get libraryDraftActionEdit => 'Editar';

  @override
  String get libraryDraftActionDuplicate => 'Duplicar';

  @override
  String get libraryDraftActionConvertToClip => 'Convertir en clip';

  @override
  String get libraryDraftConvertingToClip => 'Convirtiendo en clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Borrador convertido en clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'No se pudo convertir el borrador';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'No se pudieron preparar el texto y los stickers de este borrador. Abrilo en el editor y probá de nuevo.';

  @override
  String get libraryDraftActionShare => 'Compartir borrador';

  @override
  String libraryDraftShareConfirm(String name) {
    return '¿Querés enviarle un borrador editable a $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Compartís los clips originales y el historial de edición. La otra persona puede ver lo que cortaste, editar su copia, publicarla o devolvértela.';

  @override
  String get libraryDraftShareFailed => 'No se pudo enviar el borrador.';

  @override
  String get libraryDraftShareTooLarge =>
      'El borrador es demasiado grande para enviarlo.';

  @override
  String get dmSharedDraft => 'Borrador compartido';

  @override
  String get dmOpenDraft => 'Importar y editar';

  @override
  String get dmDraftImportFailed => 'No se pudo importar el borrador.';

  @override
  String get libraryDraftSent => 'Borrador enviado';

  @override
  String get libraryDraftActionDelete => 'Eliminar borrador';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (copia $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Eliminar borrador';

  @override
  String libraryDeleteDraftMessage(String title) {
    return '¿Seguro que quieres eliminar \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Eliminar clip';

  @override
  String get libraryDeleteClipMessage =>
      '¿Seguro que quieres eliminar este clip?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Primero va a la papelera, así que todavía podés restaurarlo.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Grabar un video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Clip de vídeo, $duration segundos';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Archivado. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Todavía no está en tu galería. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'En tu galería sin credenciales de contenido. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Clip de stop motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Seleccionado, número $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'No seleccionado';

  @override
  String get videoClipSemanticHintDisabled => 'Deshabilitado';

  @override
  String get videoClipSemanticHintSelect => 'Toca para seleccionar';

  @override
  String get videoClipSemanticHintDeselect => 'Toca para deseleccionar';

  @override
  String get videoClipSemanticHintPreview => 'Toca para previsualizar';

  @override
  String get routerInvalidCreator => 'Creador no válido';

  @override
  String get routerInvalidHashtagRoute => 'Ruta de hashtag no válida';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'No se pudieron cargar los videos';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'No hay videos en esta categoría';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Opciones de orden de la categoría';

  @override
  String get categoryGallerySortHot => 'Populares';

  @override
  String get categoryGallerySortNew => 'Nuevos';

  @override
  String get categoryGallerySortClassic => 'Clásicos';

  @override
  String get categoryGallerySortForYou => 'Para vos';

  @override
  String get categoriesCouldNotLoadCategories =>
      'No se pudieron cargar las categorías';

  @override
  String get categoriesNoCategoriesAvailable => 'No hay categorías disponibles';

  @override
  String get notificationsEmptyTitle => 'Todavía no hay actividad';

  @override
  String get notificationsEmptySubtitle =>
      'Cuando alguien interactúe con tu contenido, lo vas a ver acá';

  @override
  String get appsPermissionsTitle => 'Permisos de integración';

  @override
  String get appsPermissionsRevoke => 'Revocar';

  @override
  String get appsPermissionsEmptyTitle =>
      'No hay permisos de integración guardados';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Las integraciones aprobadas van a aparecer acá después de que recuerdes una autorización de acceso.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName pide tu autorización';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Esta app está pidiendo acceso a través del sandbox aprobado de Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Origen';

  @override
  String get nostrAppPermissionMethod => 'Método';

  @override
  String get nostrAppPermissionCapability => 'Capacidad';

  @override
  String get nostrAppPermissionEventKind => 'Tipo de evento';

  @override
  String get nostrAppPermissionAllow => 'Permitir';

  @override
  String get appsDetailDefaultTitle => 'App integrada';

  @override
  String get appsDetailNotFoundTitle => 'Integración no encontrada';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Esta integración aprobada ya no está disponible en Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Cómo funciona';

  @override
  String get appsDetailHowItWorksBody =>
      'Esta es una app de terceros aprobada que funciona dentro de Divine. Divine solo otorga capacidades revisadas para esta integración y bloquea la navegación fuera de sus orígenes aprobados.';

  @override
  String get appsDetailAboutTitle => 'Acerca de';

  @override
  String get appsDetailPrimaryOriginTitle => 'Origen principal';

  @override
  String get appsDetailApprovedOriginsTitle => 'Orígenes aprobados';

  @override
  String get appsDetailCapabilitiesTitle => 'Capacidades disponibles';

  @override
  String get appsDetailAskBeforeTitle => 'Preguntar antes de';

  @override
  String get appsDetailOpenButton => 'Abrir integración';

  @override
  String get appsDetailNoneDeclared => 'Todavía no se declaró ninguna';

  @override
  String get appsDirectoryTitle => 'Apps integradas';

  @override
  String get appsDirectoryIntroTitle => 'Apps de terceros aprobadas';

  @override
  String get appsDirectoryIntroBody =>
      'Apps de terceros aprobadas que funcionan dentro de Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'No se pudieron cargar las apps integradas';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Deslizá para volver a intentar con las integraciones aprobadas.';

  @override
  String get appsDirectoryEmptyTitle =>
      'Todavía no hay integraciones aprobadas';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Las apps de terceros aprobadas van a aparecer acá a medida que Divine las agregue.';

  @override
  String get appsDirectoryRefresh => 'Actualizar';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Las apps integradas funcionan en Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Por ahora, las integraciones aprobadas solo están disponibles en el móvil.';

  @override
  String get appsSandboxUnavailableTitle => 'Integración no disponible';

  @override
  String get appsSandboxUnavailableBody =>
      'Abrí las integraciones aprobadas desde la pestaña Apps integradas para que Divine pueda aplicar la política de acceso correcta.';

  @override
  String get appsSandboxLoadingTitle => 'Cargando integración';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Verificando la integración aprobada antes de abrirla.';

  @override
  String get appsSandboxBlockedTitle => 'Bloqueado por seguridad';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Esta integración intentó salir de su origen aprobado.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Enlace a la publicación copiado al portapapeles';

  @override
  String get shareCopiedEventJson =>
      'JSON del evento de Nostr copiado al portapapeles';

  @override
  String get shareCopiedEventId =>
      'ID del evento de Nostr copiado al portapapeles';

  @override
  String get authHeroTaglineAuthentic => 'Momentos auténticos.';

  @override
  String get authHeroTaglineHuman => 'Creatividad humana.';

  @override
  String get keyImportFailedToImport =>
      'No se pudo importar la clave o conectar el bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL de bunker inválida';

  @override
  String get keyImportInvalidFormat =>
      'Formato inválido. Usá nsec..., hex, ncryptsec1... o bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Formato de nsec inválido. Debe tener 63 caracteres';

  @override
  String get keyImportKeyFieldLabel => 'Clave privada o URL de bunker';

  @override
  String get keyImportKeyRequired => 'Ingresá tu clave privada o URL de bunker';

  @override
  String get keyImportPasswordRequired =>
      'Ingresá la contraseña de esta clave cifrada';

  @override
  String get keyImportSecurityWarningBody =>
      'Nunca compartas tu clave privada con nadie. Esta clave da acceso total a tu identidad de Nostr.';

  @override
  String get keyImportSecurityWarningTitle =>
      '¡Mantené tu clave privada segura!';

  @override
  String get keyImportSubtitle =>
      'Importá tu identidad de Nostr existente usando tu clave privada o una URL de bunker.';

  @override
  String get keyImportTitle => 'Importá tu\nidentidad de Nostr';

  @override
  String get commentAuthorYouIndicator => 'Vos';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Ver el perfil de $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Eliminar comentario';

  @override
  String get commentOptionsEditSemanticLabel => 'Editar comentario';

  @override
  String get commentOptionsFlagContentLabel => 'Marcar contenido';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Marcar este contenido';

  @override
  String get commentOptionsTitle => 'Opciones';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Todavía estamos importando los comentarios viejos del archivo. Aún no están listos.';

  @override
  String get commentsEmptyClassicVineTitle => 'Classic Vine';

  @override
  String get commentsInputEditingLabel => 'Editando';

  @override
  String get commentsInputSemanticHint => 'Agregar un comentario';

  @override
  String get commentsInputSemanticHintEdit => 'Editar comentario';

  @override
  String get commentsInputSemanticHintReply => 'Agregar una respuesta';

  @override
  String get commentsInputSemanticLabel => 'Campo de comentario';

  @override
  String get commentsInputSemanticLabelEdit => 'Campo de edición';

  @override
  String get commentsInputSemanticLabelReply => 'Campo de respuesta';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Ver el perfil de $displayName';
  }

  @override
  String get classicsEmptyDescription =>
      'El archivo de Clásicos se está cargando';

  @override
  String get classicsEmptyTitle => 'No se encontraron Clásicos';

  @override
  String get classicsErrorTitle => 'Error al cargar los Clásicos';

  @override
  String get classicsUnavailableDescription =>
      'Los Clásicos solo están disponibles cuando estás conectado a relays de Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Cambiá a un relay con Funnelcake en Ajustes para acceder al archivo de Clásicos.';

  @override
  String get classicsUnavailableTitle => 'Clásicos no disponibles';

  @override
  String get hashtagFeedEmptySubtitle =>
      '¡Sé el primero en publicar un video con este hashtag!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'No se encontraron videos para #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Esto puede tardar unos momentos';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Cargando videos sobre #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Agregá hashtags... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Volvé más tarde para ver contenido nuevo';

  @override
  String get newDivinersTabEmptyTitle => 'No hay videos en Nuevos Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'No hay videos en Recientes';

  @override
  String get popularVideosContextTitle => 'Videos populares';

  @override
  String get popularVideosEmptySubtitle =>
      'Volvé más tarde para ver contenido nuevo';

  @override
  String get popularVideosEmptyTitle => 'No hay videos en Videos populares';

  @override
  String get popularVideosErrorTitle =>
      'Error al cargar los videos en tendencia';

  @override
  String get popularVideosFeedSourceLabel => 'Fuente del feed popular';

  @override
  String get trendingHashtagsLoading => 'Cargando hashtags...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Ver videos etiquetados con $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Autor del video: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Descripción del video: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'La visión de Divine es darte una verdadera elección algorítmica. En lugar de quedar atado a un único algoritmo de caja negra, vas a poder elegir entre varios enfoques de recomendación:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Línea de tiempo cronológica de los creadores que seguís';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Esto te pone a vos al control de tu atención en lugar de dejársela a la plataforma. Deberías saber cómo se cura tu feed y tener el poder de cambiarlo cuando quieras.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Feeds personalizados creados por la comunidad para temas como música, comedia o arte';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Feed \"Para ti\" personalizado';

  @override
  String get forYouAlgorithmChoiceTitle => 'Tu algoritmo, tu elección';

  @override
  String get forYouAlgorithmChoiceTrending =>
      'Contenido en tendencia y popular';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Señal fuerte — te interesó lo suficiente como para responder';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine presta atención a cómo interactuás con el contenido para entender qué disfrutás. Cada vez que mirás un video, le das una reacción, dejás un comentario o lo reposteás, el sistema toma nota.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Cómo funciona';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Las distintas acciones indican distintos niveles de interés:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Si todavía no tenés un historial de visualización, te mostramos una mezcla de lo que es popular y está en tendencia junto con subidas recientes. Esto te da un gran punto de partida para explorar.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'A medida que mirás, das me gusta e interactuás con el contenido, las recomendaciones se vuelven cada vez más personalizadas. Con el tiempo, tu feed Para ti muestra videos de creadores que quizás nunca habrías descubierto por tu cuenta.';

  @override
  String get forYouAlgorithmNewToDivineTitle => '¿Nuevo en Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Estamos construyendo un sistema abierto donde los desarrolladores pueden implementar sus propios algoritmos, y vos podés elegir cuáles usar — o no usar ninguno.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Código abierto y transparente';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Señal media — una forma rápida de mostrar aprecio';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reacciones';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'La señal más fuerte — compartir con tus seguidores es un respaldo poderoso';

  @override
  String get forYouAlgorithmSubtitle =>
      'Con la tecnología de Gorse, un motor de recomendación de código abierto';

  @override
  String get forYouAlgorithmTitle => 'El algoritmo de Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Señal leve — indica interés básico';

  @override
  String get forYouEmptyDescription =>
      'Mirá y dale me gusta a algunos videos para recibir recomendaciones personalizadas.';

  @override
  String get forYouEmptyTitle => 'Todavía no hay recomendaciones';

  @override
  String get forYouErrorTitle => 'Error al cargar las recomendaciones';

  @override
  String get forYouUnavailableDescription =>
      'Las recomendaciones personalizadas requieren conexión con Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Para ti no disponible';

  @override
  String get inboxConversationOptionsLabel => 'Opciones';

  @override
  String get inboxConversationViewProfileButton => 'Ver perfil';

  @override
  String get inboxMessageRequestsEmpty => 'No hay solicitudes de mensaje';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solicitudes de mensaje, $count sin leer',
      many: 'Solicitudes de mensaje, $count sin leer',
      one: 'Solicitudes de mensaje, $count sin leer',
      zero: 'Solicitudes de mensaje',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Solicitudes de mensaje';

  @override
  String get inboxMessagesTab => 'Mensajes';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Solicitud de mensaje de $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Envió una solicitud de mensaje';

  @override
  String get inboxRequestsMarkAllRead =>
      'Marcar todas las solicitudes como leídas';

  @override
  String get inboxRequestsRemoveAll => 'Eliminar todas las solicitudes';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Rechazar y eliminar';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Rechazaste la solicitud de $displayName';
  }

  @override
  String get messageRequestLoadFailed => 'No se pudo cargar esta solicitud.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count seguidores';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count videos';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes',
      one: '1 mensaje',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Ver mensajes';

  @override
  String get messageRequestViewProfileButton => 'Ver perfil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName quiere escribirte, envió $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Este grupo quiere escribirte, enviaron $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'En este grupo';

  @override
  String get deleteAccountAccountChanged =>
      'Cambiaste de cuenta, así que no se eliminó nada. Volvé a abrir la eliminación para la cuenta que querés borrar.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Para confirmar, escribí:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Para confirmar, escribí tu nombre de usuario:';

  @override
  String get deleteAccountConfirmationHint => 'Escribí DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Escribí tu nombre de usuario';

  @override
  String get deleteAccountDeleteAllContentButton =>
      'Eliminar todo el contenido';

  @override
  String get accountDeletionRecoveryTitle => 'Eliminando tu cuenta';

  @override
  String get accountDeletionRecoveryBody =>
      'No pudimos terminar de eliminar tu cuenta. Tu nombre de usuario está reservado para vos y todavía se puede recuperar.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Recuperar mi nombre de usuario';

  @override
  String get accountDeletionProcessingBody =>
      'Eliminar tu cuenta puede tardar hasta un día. Podés cerrar la app o usar otra cuenta mientras terminamos.';

  @override
  String get accountDeletionOverdueBody =>
      'La eliminación de tu cuenta está tardando más de lo esperado. Contactá a soporte y la terminamos.';

  @override
  String get accountDeletionOtherAccountPending =>
      'En este dispositivo todavía se está procesando la eliminación de otra cuenta. Esperá a que termine antes de eliminar esta cuenta.';

  @override
  String get accountDeletionCancellingBody =>
      'Estamos cancelando tu eliminación. Revisá de nuevo antes de salir de esta pantalla.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Todavía no pudimos recuperar tu nombre de usuario. Revisá tu conexión y probá de nuevo.';

  @override
  String get accountDeletionUsernameRestored =>
      'Tu nombre de usuario está recuperado. Tu cuenta no fue eliminada.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'No pudimos consultar el estado de tu eliminación. Revisá tu conexión y probá de nuevo.';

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
      'La eliminación de cuentas no está disponible en este momento. No se eliminó nada.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'No pudimos terminar de eliminar tu cuenta. Probá de nuevo.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Confirmación final';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Solicitudes de eliminación enviadas, pero es posible que tus claves no se hayan quitado por completo de este dispositivo. Andá a Ajustes → Claves de Nostr → Quitar claves para reintentar.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Solicitudes de eliminación enviadas y se cerró tu sesión, pero no se pudieron quitar algunos datos locales de este dispositivo.';

  @override
  String get deleteAccountPreparingDeletion => 'Preparando la eliminación...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total eventos';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Esto quita el inicio de sesión local de esta cuenta de este dispositivo. No va a eliminar tu cuenta de Divine ni tu identidad de Nostr.\n\nTus borradores y clips quedan guardados en este dispositivo para esta cuenta. Si esta es tu última cuenta local, vas a volver a la pantalla de inicio de sesión.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Quitar del dispositivo';

  @override
  String get deleteAccountRemoveKeysTitle =>
      '¿Quitar esta cuenta de este dispositivo?';

  @override
  String get deleteAccountReauthRequired =>
      'Inicia sesión de nuevo para eliminar tu cuenta. Todavía no se ha eliminado nada.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Se enviaron las solicitudes de eliminación de tus publicaciones, pero no pudimos terminar de eliminar tu cuenta. Probá de nuevo en un rato.';

  @override
  String get deleteAccountSuccess =>
      'Tu cuenta de Divine fue eliminada. Se enviaron solicitudes para eliminar tus publicaciones de Nostr, pero algunos relays, clientes o cachés pueden conservar copias.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Eliminación de cuenta solicitada. No se pudo confirmar de forma individual la eliminación de algunas publicaciones existentes.';

  @override
  String get deleteAccountWarningBody =>
      'Esto envía solicitudes de eliminación de tu cuenta y contenido, elimina tu cuenta de Divine cuando es posible y cierra tu sesión en este dispositivo. Algunos relays, clientes e índices de búsqueda pueden conservar copias. Otros dispositivos con la sesión iniciada siguen activos hasta que quites las claves ahí. Los borradores y clips guardados en este dispositivo para esta cuenta se eliminan.';

  @override
  String get findPeopleNoContacts =>
      'No se encontraron contactos.\nEmpezá a seguir personas para verlas acá.';

  @override
  String get geoBlockedCityLabel => 'Ciudad';

  @override
  String get geoBlockedCountryLabel => 'País';

  @override
  String get geoBlockedDefaultReason =>
      'Este servicio no está disponible en tu región debido a regulaciones locales.';

  @override
  String get geoBlockedLegalNotice =>
      'Respetamos las leyes y regulaciones de tu zona. Esta restricción se basa en la ubicación de tu dirección IP.';

  @override
  String get geoBlockedRegionLabel => 'Región';

  @override
  String get geoBlockedTitle => 'Servicio no disponible';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Reintentando la subida…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Guardar en borradores';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'Guardado en borradores';

  @override
  String get uploadFailureSheetTitle => 'Error en la subida';

  @override
  String get uploadFailureSheetTryAgainButton => 'Intentar de nuevo';

  @override
  String get videoEditorAudioImportAudio => 'Importar audio';

  @override
  String get videoEditorAudioImportFailed => 'Falló la importación del audio.';

  @override
  String get publishErrorNotSignedIn => 'Iniciá sesión para publicar vídeos.';

  @override
  String get publishErrorNoRetry => 'No hay ninguna subida para reintentar.';

  @override
  String get publishErrorNoInternet =>
      'Sin conexión a internet. Revisá tu Wi-Fi o los datos móviles e intentá de nuevo.';

  @override
  String get publishErrorServerUnreachable =>
      'No pudimos conectar con el servidor. Intentá de nuevo en un momento.';

  @override
  String get publishErrorTimeout =>
      'Se agotó el tiempo de la subida. Probá con una conexión más estable o un vídeo más liviano.';

  @override
  String get publishErrorTls =>
      'Falló la conexión segura. Revisá tu red—las redes Wi-Fi públicas pueden bloquear las subidas.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'El servidor de medios ($serverName) no está disponible. Podés elegir otro en tus ajustes.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'El archivo de vídeo es demasiado grande para el servidor. Probá recortándolo o bajando la calidad.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'El servidor de medios ($serverName) tuvo un error interno. Podés elegir otro en tus ajustes.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'El servidor de medios ($serverName) está caído temporalmente. Intentá de nuevo en un rato o elegí otro en tus ajustes.';
  }

  @override
  String get publishErrorForbidden =>
      'No tenés permiso para subir a este servidor.';

  @override
  String get publishErrorFileNotFound =>
      'No se encontró el archivo de vídeo. Puede que se haya eliminado. Grabá de nuevo e intentá otra vez.';

  @override
  String get publishErrorLowStorage =>
      'No hay suficiente almacenamiento en tu dispositivo. Liberá espacio e intentá de nuevo.';

  @override
  String get publishErrorThumbnailFailed =>
      'El vídeo se subió, pero no se pudo preparar la miniatura. Intentá de nuevo.';

  @override
  String get publishErrorNostrPublishFailed =>
      'El vídeo se subió, pero no se pudo completar la publicación. Revisá tus ajustes de relays e intentá de nuevo.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'El vídeo se subió, pero su sonido no está habilitado para reutilizarse. Elegí otro sonido para publicarlo.';

  @override
  String get publishErrorInterrupted =>
      'Esta subida se interrumpió. ¿Querés intentar de nuevo?';

  @override
  String get publishErrorAccountChanged =>
      'Este video es de otra cuenta. Volvé a esa cuenta para publicarlo.';

  @override
  String get publishErrorScheduleRejected =>
      'El relay no pudo guardar esta publicación para después. Elegí otra hora o publicala ahora.';

  @override
  String get publishErrorGeneric => 'Algo salió mal. Intentá de nuevo.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Este episodio ya está publicado, pero todavía no está en tu serie. Probá de nuevo para agregarlo.';

  @override
  String get publishErrorRateLimited =>
      'Demasiadas subidas ahora mismo. Esperá un momento e intentá de nuevo.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Tu sesión de subida expiró. Intentá de nuevo.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine no tiene permiso para subir. Revisá los permisos de la app en tus ajustes e intentá de nuevo.';

  @override
  String get publishErrorOutOfMemory =>
      'Tu dispositivo se está quedando sin memoria. Cerrá algunas apps e intentá de nuevo.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'No se pudieron preparar el texto y los stickers de este borrador. Abrilo en el editor y publicá de nuevo.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Tu cuenta no puede publicar un sticker de pregunta, porque las respuestas llegan como mensajes privados. Quítalo y vuelve a publicar.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Tu cuenta no puede publicar un sticker de evento. Quítalo y vuelve a publicar.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Tu dispositivo no puede exportar tantos clips separados a la vez. Devolvé algunos a la línea de tiempo e intentá de nuevo.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Tu dispositivo no puede exportar tantos clips separados a la vez. Abrí el borrador en el editor, devolvé algunos a la línea de tiempo y publicá de nuevo.';

  @override
  String get publishErrorUnknownServer => 'Servidor desconocido';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtro: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'No se encontraron resultados para \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Ver videos etiquetados con $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Sonido: $soundName de $creatorName. Tocá para ver los detalles del sonido.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Sonido original de $creatorName. Tocá para usar este sonido.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Sonido: $soundName de $creatorName. Tocá para ver los detalles.';
  }

  @override
  String get soundDetailLoadError =>
      'Error al cargar el sonido. Probá de nuevo.';

  @override
  String get soundDetailNotFoundMessage => 'No se pudo encontrar este sonido';

  @override
  String get soundDetailNotFoundTitle => 'Sonido no encontrado';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loops';
  }

  @override
  String get originalSoundUnavailableBody =>
      'El audio de este video no está disponible por separado.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Sonido original - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Esta persona publicó un Vine original que Divine encontró en el archivo. No es una insignia de verificación de cuenta.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Tilde de perfil';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine da esta tilde a las cuentas del equipo. Es independiente de NIP-05, de los enlaces de cuenta verificados y del estado OG Viner.';

  @override
  String get unfollowConfirmButton => 'Dejar de seguir';

  @override
  String get videoClipSaveFailed => 'No se pudo guardar el clip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Guardar en $destination';
  }

  @override
  String get videoClipDelete => 'Eliminar clip';

  @override
  String get bugReportSendReport => 'Enviar reporte';

  @override
  String get supportSubjectRequiredLabel => 'Asunto *';

  @override
  String get supportPublicSubmissionTitle => 'Publicación pública en GitHub';

  @override
  String get supportPublicSubmissionMessage =>
      'Lo que escribas acá, junto con información básica del dispositivo como el modelo de tu teléfono y la versión de la app, se va a publicar en GitHub para que el equipo pueda trabajar en los problemas de nuestros repositorios públicos. Tu cuenta y los logs de diagnóstico de la app quedan en privado con nuestro equipo de soporte. No pongas nada que no quieras que sea público.';

  @override
  String get supportRequiredHelper => 'Obligatorio';

  @override
  String get supportFieldLimitReached =>
      'Esa es la longitud máxima. Lo que pasa de ahí no se añadió.';

  @override
  String get bugReportSubjectHint => 'Resumen breve del problema';

  @override
  String get bugReportDescriptionRequiredLabel => '¿Qué pasó? *';

  @override
  String get bugReportDescriptionHint => 'Describí el problema que tuviste';

  @override
  String get bugReportStepsLabel => 'Pasos para reproducirlo';

  @override
  String get bugReportStepsHint =>
      '1. Ir a...\n2. Tocar en...\n3. Ver el error';

  @override
  String get bugReportExpectedBehaviorLabel => 'Comportamiento esperado';

  @override
  String get bugReportExpectedBehaviorHint =>
      '¿Qué tendría que haber pasado en su lugar?';

  @override
  String get bugReportDiagnosticsNotice =>
      'La info del dispositivo y los logs se incluyen automáticamente.';

  @override
  String get bugReportProfileHoldTip =>
      'Atajo: cuando la barra inferior está visible, mantené presionada tu foto de perfil para reportar un bug desde cualquier pantalla.';

  @override
  String get bugReportSuccessMessage =>
      '¡Gracias! Recibimos tu reporte y lo vamos a usar para hacer Divine mejor.';

  @override
  String get bugReportAttachImages => 'Adjuntar imágenes';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count de $max imágenes seleccionadas';
  }

  @override
  String get bugReportRemoveImage => 'Quitar imagen';

  @override
  String get bugReportUploadFailed =>
      'No pudimos subir la imagen elegida. Inténtalo de nuevo o manda el informe sin ella.';

  @override
  String get bugReportSendFailed =>
      'No se pudo enviar el reporte de bug. Probá de nuevo más tarde.';

  @override
  String get featureRequestSendRequest => 'Enviar pedido';

  @override
  String get featureRequestSubjectHint => 'Resumen breve de tu idea';

  @override
  String get featureRequestDescriptionRequiredLabel => '¿Qué te gustaría? *';

  @override
  String get featureRequestDescriptionHint => 'Describí la función que querés';

  @override
  String get featureRequestUsefulnessLabel => '¿En qué te resultaría útil?';

  @override
  String get featureRequestUsefulnessHint =>
      'Explicá qué beneficio traería esta función';

  @override
  String get featureRequestWhenLabel => '¿Cuándo la usarías?';

  @override
  String get featureRequestWhenHint =>
      'Describí las situaciones en las que ayudaría';

  @override
  String get featureRequestSuccessMessage =>
      '¡Gracias! Recibimos tu pedido y lo vamos a revisar.';

  @override
  String get featureRequestSendFailed =>
      'No se pudo enviar el pedido. Probá de nuevo más tarde.';

  @override
  String get notificationFollowBack => 'Seguir de vuelta';

  @override
  String get followingTitle => 'Siguiendo';

  @override
  String followingTitleForName(String displayName) {
    return 'Cuentas que sigue $displayName';
  }

  @override
  String get followingFailedToLoadList =>
      'No se pudo cargar la lista de seguidos';

  @override
  String get followingEmptyTitle => 'Todavía no seguís a nadie';

  @override
  String get followersTitle => 'Seguidores';

  @override
  String followersTitleForName(String displayName) {
    return 'Seguidores de $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'No se pudo cargar la lista de seguidores';

  @override
  String get followersEmptyTitle => 'Todavía no hay seguidores';

  @override
  String get followersUpdateFollowFailed =>
      'No se pudo actualizar el estado de seguimiento. Probá de nuevo.';

  @override
  String get followersSortSemanticLabel => 'Ordenar seguidores';

  @override
  String get followingSortSemanticLabel => 'Ordenar seguidos';

  @override
  String get followSortTitle => 'Ordenar por';

  @override
  String get followSortSmart => 'Inteligente';

  @override
  String get followSortNewest => 'Más recientes primero';

  @override
  String get followSortOldest => 'Más antiguos primero';

  @override
  String get newMessageTitle => 'Mensaje nuevo';

  @override
  String get newMessageFindPeople => 'Buscar personas';

  @override
  String get newMessageNoContacts =>
      'No se encontraron contactos.\nSeguí a personas para verlas acá.';

  @override
  String get newMessageNoUsersFound => 'No se encontraron usuarios';

  @override
  String get newMessageNewGroup => 'Grupo nuevo';

  @override
  String get newMessageStartChat => 'Iniciar chat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ese es el máximo: $count personas, contándote a vos.',
      many: 'Ese es el máximo: $count personas, contándote a vos.',
      one: 'Ese es el máximo: $count persona, contándote a vos.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Cuenta no disponible';

  @override
  String get userNotAvailableBody =>
      'Esta cuenta no está disponible en este momento.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'No se pudieron guardar los ajustes. Probá de nuevo.';

  @override
  String get blossomValidServerUrl =>
      'Ingresá una URL de servidor válida (ej., https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Ajustes de Blossom guardados';

  @override
  String get blossomSaveTooltip => 'Guardar';

  @override
  String get blossomAboutTitle => 'Acerca de Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom es un protocolo descentralizado de almacenamiento de medios que te permite subir videos a cualquier servidor compatible. Por defecto, los videos se suben al servidor Blossom de Divine. Activá la opción de abajo para usar un servidor propio.';

  @override
  String get blossomUseCustomServer => 'Usar un servidor Blossom propio';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Tus videos se van a subir a tu servidor Blossom propio';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Tus videos se están subiendo al servidor Blossom de Divine';

  @override
  String get blossomCustomServerUrl => 'URL del servidor Blossom propio';

  @override
  String get blossomCustomServerHelper =>
      'Ingresá la URL de tu servidor Blossom propio';

  @override
  String get blossomPopularServers => 'Servidores Blossom populares';

  @override
  String get blossomServerUrlMustUseHttps =>
      'La URL del servidor Blossom tiene que usar https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'No se pudo actualizar la configuración de crosspost';

  @override
  String get blueskySignInRequired =>
      'Iniciá sesión para gestionar los ajustes de Bluesky';

  @override
  String get blueskyPublishVideos => 'Publicar videos en Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Tus videos se van a publicar en Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Tus videos no se van a publicar en Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Tus videos anteriores también se publicarán';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Cuando actives esto, Divine empezará a enviar tus videos antiguos a Bluesky, primero los más viejos, sin apurar el límite diario.';

  @override
  String get blueskyHandle => 'Handle de Bluesky';

  @override
  String get blueskyDid => 'DID de Bluesky';

  @override
  String get blueskyStatus => 'Estado';

  @override
  String get blueskyStatusReady => 'Cuenta lista y aprovisionada';

  @override
  String get blueskyStatusPending => 'Aprovisionando la cuenta...';

  @override
  String get blueskyStatusFailed => 'Falló el aprovisionamiento de la cuenta';

  @override
  String get blueskyStatusDisabled => 'Cuenta deshabilitada';

  @override
  String get blueskyStatusNotLinked =>
      'No hay ninguna cuenta de Bluesky vinculada';

  @override
  String get blueskyUsernameRequired =>
      'Configura un identificador divine.video antes de publicar en Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publicar en Bluesky necesita un identificador usuario.divine.video ya reservado.';

  @override
  String get blueskyUsernameSyncPending =>
      'Tu identificador de Divine está reservado. Lo estamos vinculando con Bluesky: inténtalo de nuevo en un momento.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'No pudimos comprobar tu identificador de Divine. Inténtalo de nuevo.';

  @override
  String get blueskySetUpHandle => 'Configurar';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Publicar en Bluesky no está disponible por ahora. Inténtalo de nuevo.';

  @override
  String get searchSomethingWentWrong => 'Algo salió mal';

  @override
  String get searchTryAgain => 'Reintentar';

  @override
  String get searchForLists => 'Buscar listas';

  @override
  String get searchFindCuratedVideoLists => 'Encontrá listas de videos curadas';

  @override
  String get searchEnterQuery => 'Ingresá una búsqueda';

  @override
  String get searchDiscoverSomethingInteresting => 'Descubrí algo interesante';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Personas';

  @override
  String get searchPeopleLoadingLabel => 'Cargando resultados de personas';

  @override
  String get searchTagsSectionHeader => 'Etiquetas';

  @override
  String get searchTagsLoadingLabel => 'Cargando resultados de etiquetas';

  @override
  String get searchVideosSectionHeader => 'Videos';

  @override
  String get searchVideosLoadingLabel => 'Cargando resultados de videos';

  @override
  String get searchVideosSortOptionsLabel => 'Ordenar los resultados de video';

  @override
  String get searchVideosSortTrending => 'Popular';

  @override
  String get searchVideosSortLoops => 'Más loops';

  @override
  String get searchVideosSortEngagement => 'Más interacción';

  @override
  String get searchVideosSortRecent => 'Reciente';

  @override
  String get searchListsSectionHeader => 'Listas';

  @override
  String get searchListsLoadingLabel => 'Cargando resultados de listas';

  @override
  String get cameraAgeRestriction =>
      'Tenés que tener 16 años o más para crear contenido';

  @override
  String get keyImportInsecureBunkerRelay =>
      'El relay del bunker tiene que usar wss:// (ws:// solo se permite para localhost)';

  @override
  String get timeNow => 'ahora';

  @override
  String timeShortMinutes(int count) {
    return '${count}m';
  }

  @override
  String timeShortHours(int count) {
    return '${count}h';
  }

  @override
  String timeShortDays(int count) {
    return '${count}d';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}sem';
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
  String get timeVerboseNow => 'Ahora';

  @override
  String timeAgo(String time) {
    return 'hace $time';
  }

  @override
  String get timeToday => 'Hoy';

  @override
  String get timeYesterday => 'Ayer';

  @override
  String get timeJustNow => 'recién';

  @override
  String timeMinutesAgo(int count) {
    return 'hace ${count}m';
  }

  @override
  String timeHoursAgo(int count) {
    return 'hace ${count}h';
  }

  @override
  String timeDaysAgo(int count) {
    return 'hace ${count}d';
  }

  @override
  String get draftTimeJustNow => 'Recién';

  @override
  String get contentLabelNudity => 'Desnudez';

  @override
  String get contentLabelSexualContent => 'Contenido sexual';

  @override
  String get contentLabelPornography => 'Pornografía';

  @override
  String get contentLabelGraphicMedia => 'Contenido explícito';

  @override
  String get contentLabelViolence => 'Violencia';

  @override
  String get contentLabelSelfHarm => 'Autolesión/Suicidio';

  @override
  String get contentLabelDrugUse => 'Consumo de drogas';

  @override
  String get contentLabelAlcohol => 'Alcohol';

  @override
  String get contentLabelTobacco => 'Tabaco/Fumar';

  @override
  String get contentLabelGambling => 'Apuestas';

  @override
  String get contentLabelProfanity => 'Lenguaje soez';

  @override
  String get contentLabelHateSpeech => 'Discurso de odio';

  @override
  String get contentLabelHarassment => 'Acoso';

  @override
  String get contentLabelFlashingLights => 'Luces intermitentes';

  @override
  String get contentLabelAiGenerated => 'Generado por IA';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Estafa/Fraude';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Engañoso';

  @override
  String get contentLabelSensitiveContent => 'Contenido sensible';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName le dio like a tu video';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName le dio like a un video en el que te etiquetaron';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName le dieron like a tu comentario';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName le dio like a tu comentario';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName comentó tu video';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName empezó a seguirte';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName te mencionó';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName compartió tu video';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName publicó un nuevo vine';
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
      other: '$count de tus vines',
      one: 'tu vine',
    );
    return '$actorName añadió $_temp0 a $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName respondió a tu comentario';
  }

  @override
  String get notificationAndConnector => 'y';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas más',
      one: '1 persona más',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Tienes una nueva actualización';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'No se pudieron cargar los comentarios';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Inicia sesión para comentar';

  @override
  String get commentsErrorPostCommentFailed =>
      'No se pudo publicar el comentario';

  @override
  String get commentsErrorPostReplyFailed => 'No se pudo publicar la respuesta';

  @override
  String get commentsErrorEditFailed => 'No se pudo editar el comentario';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Inicia sesión para participar';

  @override
  String get commentsErrorVoteFailed => 'No se pudo votar el comentario';

  @override
  String get commentsErrorBlockFailed => 'No se pudo bloquear a la persona';

  @override
  String get commentsErrorDeleteFailed => 'No se pudo borrar el comentario';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentarios',
      one: '$count comentario',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuevos',
      many: '$count nuevos',
      one: '$count nuevo',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Publicando…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Tu respuesta en vídeo se está publicando';

  @override
  String get commentsSortRecent => 'Recientes';

  @override
  String get commentsSortTop => 'Mejores';

  @override
  String get commentsSortSemanticLabel => 'Orden de los comentarios';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Mostrar comentarios ocultos';

  @override
  String get commentsHiddenNotice =>
      'El creador ocultó estos comentarios a propósito.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Ocultaste estos comentarios en Divine. Otras apps y sitios pueden seguir mostrándolos, así que reporta todo lo que sea dañino.';

  @override
  String get commentHiddenReportPrompt =>
      '¿Quieres reportar también este comentario?';

  @override
  String get commentHiddenReportAction => 'Reportar';

  @override
  String get commentHiddenByCreator => 'Oculto por el creador';

  @override
  String get commentHiddenByYou => 'Oculto por vos';

  @override
  String get commentOptionsHideLabel => 'Ocultar comentario';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Ocultar este comentario en tu video';

  @override
  String get commentOptionsShowLabel => 'Mostrar comentario';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Volver a mostrar este comentario en tu video';

  @override
  String get commentsErrorModerationFailed =>
      'No se pudieron actualizar los comentarios ocultos. Probá de nuevo.';

  @override
  String get commentReply => 'Responder';

  @override
  String get commentReplySemanticLabel => 'Responder al comentario';

  @override
  String get commentUpvoteLabel => 'Votar a favor del comentario';

  @override
  String get commentRemoveUpvoteLabel => 'Quitar el voto a favor';

  @override
  String get commentDownvoteLabel => 'Votar en contra del comentario';

  @override
  String get commentRemoveDownvoteLabel => 'Quitar el voto en contra';

  @override
  String get commentsInputHint => 'Añadir comentario...';

  @override
  String get commentsInputHintEdit => 'Editar comentario...';

  @override
  String get commentsEmptyTitle => 'Todavía no hay comentarios';

  @override
  String get commentsEmptySubtitle => '¡Arranca tú la fiesta!';

  @override
  String get draftUntitled => 'Sin título';

  @override
  String get contentWarningNone => 'Ninguna';

  @override
  String get textBackgroundNone => 'Ninguno';

  @override
  String get textBackgroundSolid => 'Sólido';

  @override
  String get textBackgroundHighlight => 'Resaltado';

  @override
  String get textBackgroundTransparent => 'Transparente';

  @override
  String get textAlignLeft => 'Izquierda';

  @override
  String get textAlignRight => 'Derecha';

  @override
  String get textAlignCenter => 'Centro';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'La cámara todavía no es compatible en la web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'La captura y grabación con cámara todavía no están disponibles en la versión web.';

  @override
  String get cameraPermissionBackToFeed => 'Volver al feed';

  @override
  String get cameraCouldNotStart => 'No se pudo iniciar la cámara';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine solo graba con la cámara de tu Mac o con tu iPhone.\nSi tenés una MacBook, abrí la tapa. Si no, acercá tu iPhone y probá de nuevo.';

  @override
  String get cameraUnsupportedPlatform =>
      'La cámara todavía no está disponible en esta plataforma.\nIgual podés explorar y ver videos.';

  @override
  String get cameraPermissionErrorTitle => 'Error de permisos';

  @override
  String get cameraPermissionErrorDescription =>
      'Algo salió mal al verificar los permisos.';

  @override
  String get cameraPermissionRetry => 'Reintentar';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Permitir acceso a cámara y micrófono';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Esto te permite capturar y editar videos aquí mismo en la app, nada más.';

  @override
  String get cameraPermissionGoToSettings => 'Ir a ajustes';

  @override
  String get videoRecorderWhySixSecondsTitle => '¿Por qué seis segundos?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Los clips cortos dejan espacio para la espontaneidad. El formato de 6 segundos te ayuda a capturar momentos auténticos tal como ocurren.';

  @override
  String get videoRecorderWhySixSecondsButton => '¡Entendido!';

  @override
  String get videoRecorderUploadTitle => '¿Por qué no hay subida?';

  @override
  String get videoRecorderUploadBody =>
      'Lo que ves en Divine está hecho por humanos: en bruto y capturado en el momento. A diferencia de las plataformas que permiten subidas muy producidas o generadas por IA, priorizamos la autenticidad de la experiencia directa de cámara.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Al mantener la creación dentro de la app, podemos garantizar mejor que el contenido es real y sin editar. No estamos abriendo subidas desde la galería externa por ahora para proteger esa autenticidad y mantener nuestra comunidad libre de contenido sintético en la medida de lo posible.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Cambia a Capture o Classic para grabar algo real.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Aprende cómo funciona la verificación';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Encontramos trabajo en progreso';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      '¿Quieres continuar donde lo dejaste?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Sí, continuar';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'No, comenzar un video nuevo';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'No se pudo restaurar tu borrador';

  @override
  String get videoRecorderStopRecordingTooltip => 'Detener grabación';

  @override
  String get videoRecorderStartRecordingTooltip => 'Iniciar grabación';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Grabando. Toca en cualquier lugar para detener';

  @override
  String get videoRecorderTapToStartLabel =>
      'Toca en cualquier lugar para iniciar la grabación';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Eliminar último clip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Cambiar cámara';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Grabar con las dos cámaras';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Intercambiar cámaras';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Cambiar entre vertical y cuadrado';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoom a $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Mostrar u ocultar cuadrícula';

  @override
  String get videoRecorderSoundLockedHint =>
      'Tus clips están sincronizados con este sonido. Borralos para elegir otro.';

  @override
  String get videoRecorderClipDeletedMessage => 'Clip movido a la papelera';

  @override
  String get videoRecorderClipUndoLabel => 'Deshacer';

  @override
  String get libraryTrashEmptyTitle => 'La papelera está vacía';

  @override
  String get libraryTrashEmptySubtitle =>
      'Los clips eliminados permanecen aquí durante 30 días antes de eliminarse de forma permanente.';

  @override
  String get libraryTrashRestoreLabel => 'Restaurar';

  @override
  String get libraryTrashDeleteNowLabel => 'Eliminar ahora';

  @override
  String get libraryTrashEmptyAllLabel => 'Vaciar papelera';

  @override
  String get libraryTrashDeleteConfirmTitle => '¿Eliminar clip ahora?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Esto elimina el clip de la papelera de inmediato.';

  @override
  String get libraryTrashEmptyConfirmTitle => '¿Vaciar papelera?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return 'Esto elimina permanentemente de la papelera $_temp0 ahora mismo.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se restauraron $count clips',
      many: 'Se restauraron $count de clips',
      one: 'Se restauró el clip',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count clips de forma permanente',
      many: 'Se eliminaron $count de clips de forma permanente',
      one: 'Se eliminó el clip de forma permanente',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Cerrar grabador de video';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Continuar al editor de video';

  @override
  String get videoRecorderCameraPreviewLabel => 'Vista previa de la cámara';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Enfocar la cámara';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Cambiar al modo $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'No se pudo crear el vídeo. Inténtalo de nuevo.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count tomas',
      one: 'Queda 1 toma',
      zero: 'No quedan tomas',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Activar o desactivar flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Cambiar temporizador';

  @override
  String get videoRecorderToggleAspectRatioLabel =>
      'Cambiar relación de aspecto';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'Girar';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Relación de aspecto';

  @override
  String get videoRecorderRailTimerLabel => 'Temporizador';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Fotograma fantasma';

  @override
  String get videoRecorderGhostFrameOff => 'Desactivado';

  @override
  String get videoRecorderGhostFrameLastTake => 'Última toma';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Mirá dónde terminó tu última toma y seguí justo desde ahí.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Inicio del loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Mirá el primer cuadro de tu video y terminá ahí para que el loop no se corte.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Doble cámara';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Mostrar opciones de cámara';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Ocultar opciones de cámara';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'Abrir ajustes de cámara';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Ajustes';

  @override
  String get videoRecorderCameraSettingsTitle => 'Ajustes de cámara';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Visor';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Cuadrícula';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Muestra líneas que dividen la imagen en tercios';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Tercios';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Mitades';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Muestra líneas por el medio para pantallas divididas';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Cuartos';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Muestra líneas que dividen la imagen en cuartos';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Cuadritos';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Muestra una cuadrícula fina de cuadritos';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Nivel';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Muestra una línea que se pone verde cuando la cámara está recta';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Exposición';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Brillo';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Bloquear exposición';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Mantiene el mismo brillo de un clip a otro';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => 'Mejora con poca luz';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Ilumina las escenas oscuras, pero el video puede verse entrecortado';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Cámara lenta';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Velocidad normal';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Mitad de velocidad';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Un cuarto de velocidad';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Un octavo de velocidad';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed a $fps fps, sin sonido';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'No disponible mientras haya audio agregado';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Exposición manual';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Ajustá a mano el ISO y la velocidad de obturación. Se apagan el brillo, la mejora con poca luz y el flash automático.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel =>
      'Velocidad de obturación';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator de segundo';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Enfoque';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Bloquear enfoque';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Mantiene el enfoque a la distancia actual';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Enfoque manual';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Ajustá el enfoque a mano. Los bordes nítidos se marcan en rojo mientras arrastrás.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Distancia';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Cerca';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Lejos';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'Balance de blancos';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Luz';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Automático';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Incandescente';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescente';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Luz de día';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Nublado';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Bloquear balance de blancos';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Mantiene los mismos colores de un clip a otro';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Solo con Automático';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Balance de blancos manual';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Ajustá a mano la temperatura de color y el matiz.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Estilo';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Se ve en el editor, no en el visor';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Mostrar filtros';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Elegí un filtro junto al botón de grabar o deslizá sobre el visor';

  @override
  String get videoRecorderNextFilterAction => 'Filtro siguiente';

  @override
  String get videoRecorderPreviousFilterAction => 'Filtro anterior';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtro: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Micrófono';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automático';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'La cámara elige el micrófono';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Micrófono del teléfono';

  @override
  String get videoRecorderMicrophoneWired => 'Con cable';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, graba con menos calidad';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Restablecer todo';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'La exposición, el enfoque y el balance de blancos vuelven a automático al girar la cámara o al cerrarla.';

  @override
  String get videoRecorderStabilizationLabel => 'Estabilización';

  @override
  String get videoRecorderStabilizationModeOff => 'Desactivada';

  @override
  String get videoRecorderStabilizationModeStandard => 'Estándar';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematográfica';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematográfica ampliada';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Optimizada para vista previa';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Baja latencia';

  @override
  String get videoRecorderStabilizationModeAuto => 'Automática';

  @override
  String get videoRecorderFlashValueOff => 'Desactivado';

  @override
  String get videoRecorderFlashValueOn => 'Activado';

  @override
  String get videoRecorderFlashValueAuto => 'Automático';

  @override
  String get videoRecorderTimerValueOff => 'Desactivado';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 segundos';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 segundos';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 segundos';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Cuadrado';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Vertical';

  @override
  String get videoRecorderCameraValueFront => 'Cámara frontal';

  @override
  String get videoRecorderCameraValueBack => 'Cámara trasera';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Biblioteca de clips, sin clips';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Abrir biblioteca de clips, $clipCount clips',
      one: 'Abrir biblioteca de clips, 1 clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Abrir biblioteca de stop motion, $frameCount fotogramas',
      one: 'Abrir biblioteca de stop motion, 1 fotograma',
      zero: 'Abrir biblioteca de stop motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Cámara';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Abrir cámara';

  @override
  String get videoEditorLibraryLabel => 'Biblioteca';

  @override
  String get videoEditorTextLabel => 'Texto';

  @override
  String get videoEditorDrawLabel => 'Dibujar';

  @override
  String get videoEditorCensorLabel => 'Censurar';

  @override
  String get videoEditorBlurLabel => 'Desenfocar';

  @override
  String get videoEditorFilterLabel => 'Filtro';

  @override
  String get videoEditorTuneLabel => 'Ajustar';

  @override
  String get videoEditorEffectsLabel => 'Efectos';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Abrir editor de efectos';

  @override
  String get videoEditorEffectNone => 'Ninguno';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixelar';

  @override
  String get videoEditorEffectRgbSplit => 'Separación RGB';

  @override
  String get videoEditorEffectTvStatic => 'Estática';

  @override
  String get videoEditorEffectPixelPulse => 'Pulso de píxeles';

  @override
  String get videoEditorEffectOldFilm => 'Película antigua';

  @override
  String get videoEditorEffectStrobe => 'Estroboscopio';

  @override
  String get videoEditorEffectNegativeFlash => 'Destello negativo';

  @override
  String get videoEditorEffectVignette => 'Viñeta';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch de bloques';

  @override
  String get videoEditorEffectFilmGrain => 'Grano de película';

  @override
  String get videoEditorEffectSignalInterference => 'Interferencia';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Sacudida';

  @override
  String get videoEditorEffectZoomPulse => 'Pulso de zoom';

  @override
  String get videoEditorEffectMirror => 'Espejo';

  @override
  String get videoEditorEffectKaleidoscope => 'Caleidoscopio';

  @override
  String get videoEditorEffectSplitScreen => 'Pantalla dividida';

  @override
  String get videoEditorEffectWave => 'Onda';

  @override
  String get videoEditorEffectGlow => 'Resplandor';

  @override
  String get videoEditorEffectEcho => 'Eco';

  @override
  String get videoEditorEffectTimeSplit => 'Tiempo dividido';

  @override
  String get videoEditorEffectTimeMirror => 'Espejo temporal';

  @override
  String get videoEditorEffectLenticular => 'Postal lenticular';

  @override
  String get videoEditorEffectLongExposure => 'Larga exposición';

  @override
  String get videoEditorEffectMotionOnly => 'Solo movimiento';

  @override
  String get videoEditorEffectStutter => 'Entrecortado';

  @override
  String get videoEditorEffectTimeWarp => 'Distorsión temporal';

  @override
  String get videoEditorEffectCloneTrail => 'Rastro de clones';

  @override
  String get videoEditorEffectTapeRewind => 'Rebobinado de cinta';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Ordenar píxeles';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Estirar píxeles';

  @override
  String get videoEditorEffectFisheye => 'Ojo de pez';

  @override
  String get videoEditorEffectPinch => 'Pellizco';

  @override
  String get videoEditorEffectDrops => 'Gotas';

  @override
  String get videoEditorEffectLightLeak => 'Fuga de luz';

  @override
  String get videoEditorEffectLightRays => 'Rayos de luz';

  @override
  String get videoEditorEffectAnamorphic => 'Anamórfico';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Luz de ventana';

  @override
  String get videoEditorEffectSpotlight => 'Foco';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Láser';

  @override
  String get videoEditorEffectLightning => 'Rayo';

  @override
  String get videoEditorEffectLensFlare => 'Destello de lente';

  @override
  String get videoEditorEffectPoliceLights => 'Luces de policía';

  @override
  String get videoEditorEffectAurora => 'Aurora boreal';

  @override
  String get videoEditorEffectFirelight => 'Luz de fuego';

  @override
  String get videoEditorEffectBlackLight => 'Luz negra';

  @override
  String get videoEditorEffectInstantPhoto => 'Foto instantánea';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Pantalla rota';

  @override
  String get videoEditorEffectDigitalRain => 'Lluvia digital';

  @override
  String get videoEditorEffectChalkboard => 'Pizarrón';

  @override
  String get videoEditorEffectUnderwater => 'Bajo el agua';

  @override
  String get videoEditorEffectBlackHole => 'Agujero negro';

  @override
  String get videoEditorEffectInsectEye => 'Ojo de insecto';

  @override
  String get videoEditorEffectStarGlint => 'Destello de estrella';

  @override
  String get videoEditorEffectTilt3d => 'Inclinación 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Ventana colgada';

  @override
  String get videoEditorEffectPixelDust => 'Polvo de píxeles';

  @override
  String get videoEditorEffectRobotVision => 'Visión de robot';

  @override
  String get videoEditorEffectKnitted => 'Tejido de punto';

  @override
  String get videoEditorEffectLineRelief => 'Relieve de líneas';

  @override
  String get videoEditorEffectFunhouseMirror => 'Espejo deformante';

  @override
  String get videoEditorEffectMirrorLake => 'Lago espejo';

  @override
  String get videoEditorEffectFrost => 'Escarcha';

  @override
  String get videoEditorEffectNeonFrame => 'Marco neón';

  @override
  String get videoEditorEffectPassingCar => 'Auto que pasa';

  @override
  String get videoEditorEffectPhotoRain => 'Lluvia de fotos';

  @override
  String get videoEditorEffectScratchArt => 'Dibujo rascado';

  @override
  String get videoEditorEffectVinyl => 'Disco de vinilo';

  @override
  String get videoEditorEffectSandstorm => 'Tormenta de arena';

  @override
  String get videoEditorEffectSnow => 'Nieve';

  @override
  String get videoEditorEffectConfetti => 'Confeti';

  @override
  String get videoEditorEffectHearts => 'Corazones';

  @override
  String get videoEditorEffectSparkles => 'Destellos';

  @override
  String get videoEditorEffectRain => 'Lluvia';

  @override
  String get videoEditorEffectLeaves => 'Hojas';

  @override
  String get videoEditorEffectBlossoms => 'Pétalos';

  @override
  String get videoEditorEffectBubbles => 'Burbujas';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Notas';

  @override
  String get videoEditorEffectStars => 'Estrellas';

  @override
  String get videoEditorEffectFireflies => 'Luciérnagas';

  @override
  String get videoEditorEffectEmbers => 'Brasas';

  @override
  String get videoEditorEffectMoney => 'Dinero';

  @override
  String get videoEditorEffectBalloons => 'Globos';

  @override
  String get videoEditorEffectEmojiRain => 'Lluvia de emojis';

  @override
  String get videoEditorEffectFireworks => 'Fuegos artificiales';

  @override
  String get videoEditorEffectFog => 'Niebla';

  @override
  String get videoEditorEffectButterflies => 'Mariposas';

  @override
  String get videoEditorEffectFlames => 'Llamas';

  @override
  String get videoEditorEffectShootingStars => 'Estrellas fugaces';

  @override
  String get videoEditorEffectPaperPlanes => 'Aviones de papel';

  @override
  String get videoEditorEffectStreamers => 'Serpentinas';

  @override
  String get videoEditorEffectDandelions => 'Dientes de león';

  @override
  String get videoEditorEffectBats => 'Murciélagos';

  @override
  String get videoEditorEffectStarFlight => 'Vuelo estelar';

  @override
  String get videoEditorEffectColorPowder => 'Polvo de colores';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Desenfoque de zoom';

  @override
  String get videoEditorEffectSpinBlur => 'Desenfoque de giro';

  @override
  String get videoEditorEffectHandheldSway => 'Cámara en mano';

  @override
  String get videoEditorEffectSpeedLines => 'Líneas de velocidad';

  @override
  String get videoEditorEffectShockwave => 'Onda expansiva';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Latido';

  @override
  String get videoEditorEffectSlowZoom => 'Zoom lento';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Onda de energía';

  @override
  String get videoEditorEffectSmokeBurst => 'Explosión de humo';

  @override
  String get videoEditorEffectComic => 'Cómic';

  @override
  String get videoEditorEffectSwirl => 'Remolino';

  @override
  String get videoEditorEffectRipple => 'Ondulación';

  @override
  String get videoEditorEffectFlutedGlass => 'Vidrio acanalado';

  @override
  String get videoEditorEffectFrostedGlass => 'Vidrio esmerilado';

  @override
  String get videoEditorEffectTunnel => 'Túnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Túnel en espiral';

  @override
  String get videoEditorEffectHeatHaze => 'Espejismo de calor';

  @override
  String get videoEditorEffectShatteredGlass => 'Vidrio roto';

  @override
  String get videoEditorEffectTinyPlanet => 'Planeta diminuto';

  @override
  String get videoEditorEffectEightBit => '8 bits';

  @override
  String get videoEditorEffectAnaglyph => 'Lentes 3D';

  @override
  String get videoEditorEffectCamcorder => 'Filmadora';

  @override
  String get videoEditorEffectHandheld => 'Pantalla de consola portátil';

  @override
  String get videoEditorEffectFilmBurn => 'Película quemada';

  @override
  String get videoEditorEffectLedWall => 'Pantalla LED';

  @override
  String get videoEditorEffectCctv => 'Cámara de seguridad';

  @override
  String get videoEditorEffectRiso => 'Risografía';

  @override
  String get videoEditorEffectPopArt => 'Pop art';

  @override
  String get videoEditorEffectPaperCut => 'Papel recortado';

  @override
  String get videoEditorEffectCrossStitch => 'Punto de cruz';

  @override
  String get videoEditorEffectBricks => 'Bloques';

  @override
  String get videoEditorEffectWatercolor => 'Acuarela';

  @override
  String get videoEditorEffectOilPaint => 'Óleo';

  @override
  String get videoEditorEffectPencilSketch => 'Boceto a lápiz';

  @override
  String get videoEditorEffectNeonEdges => 'Bordes neón';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Vitral';

  @override
  String get videoEditorEffectThermal => 'Térmica';

  @override
  String get videoEditorEffectNightVision => 'Visión nocturna';

  @override
  String get videoEditorEffectXRay => 'Rayos X';

  @override
  String get videoEditorEffectHologram => 'Holograma';

  @override
  String get videoEditorEffectEmboss => 'Relieve';

  @override
  String get videoEditorEffectBlueprint => 'Plano técnico';

  @override
  String get videoEditorEffectTealOrange => 'Turquesa y naranja';

  @override
  String get videoEditorEffectWarmFilm => 'Película cálida';

  @override
  String get videoEditorEffectSlideFilm => 'Diapositiva';

  @override
  String get videoEditorEffectCoolFilm => 'Película fría';

  @override
  String get videoEditorEffectMatte => 'Mate';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Proceso cruzado';

  @override
  String get videoEditorEffectGoldenHour => 'Hora dorada';

  @override
  String get videoEditorEffectMoonlight => 'Luz de luna';

  @override
  String get videoEditorEffectSilver => 'Plata';

  @override
  String get videoEditorEffectInfrared => 'Infrarrojo';

  @override
  String get videoEditorEffectHorror => 'Terror';

  @override
  String get videoEditorEffectColorSplash => 'Toque de color';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Ciclo arcoíris';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Arte';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distorsión';

  @override
  String get videoEditorEffectCategoryLight => 'Luz';

  @override
  String get videoEditorEffectCategoryMotion => 'Movimiento';

  @override
  String get videoEditorEffectCategoryTime => 'Tiempo';

  @override
  String get videoEditorEffectCategoryParticles => 'Partículas';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Cierre';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favoritos';

  @override
  String get videoEditorEffectCategoryOnVideo => 'En este video';

  @override
  String get videoEditorEffectCategoryRecent => 'Recientes';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Agregar $effect a favoritos';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Quitar $effect de favoritos';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect agregado a favoritos';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect quitado de favoritos';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'No se pudieron actualizar tus favoritos. Probá de nuevo.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Color del fundido, de negro a blanco';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Suavidad del borde';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Cantidad de barras';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Cantidad de pliegues';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Intensidad del desenfoque';

  @override
  String get videoEditorEffectShapeTvGlow => 'Tamaño del brillo';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Desgaste de la película';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Forma de los bloques, de cuadrados a franjas';

  @override
  String get videoEditorEffectShapePixelateSize => 'Tamaño de píxel';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Cantidad de láminas';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Cantidad de láminas';

  @override
  String get videoEditorEffectShapeInkDrops => 'Cantidad de gotas de tinta';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Tamaño de los dientes';

  @override
  String get videoEditorEffectShapeFogDensity => 'Densidad del vaho';

  @override
  String get videoEditorEffectShapeWipes => 'Número de pasadas';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Tamaño de los copos';

  @override
  String get videoEditorEffectShapeCoinSize => 'Tamaño de la moneda';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Tamaño de los globos';

  @override
  String get videoEditorEffectShapeCloudSize => 'Tamaño de las nubes';

  @override
  String get videoEditorEffectShapePetalSize => 'Tamaño de los pétalos';

  @override
  String get videoEditorEffectFadeIn => 'Fundido de entrada';

  @override
  String get videoEditorEffectFadeOut => 'Fundido de salida';

  @override
  String get videoEditorEffectCircleOpen => 'Apertura en círculo';

  @override
  String get videoEditorEffectCircleClose => 'Cierre en círculo';

  @override
  String get videoEditorEffectCinemaOpen => 'Apertura de cine';

  @override
  String get videoEditorEffectCinemaClose => 'Cierre de cine';

  @override
  String get videoEditorEffectCurtainOpen => 'Abrir telón';

  @override
  String get videoEditorEffectCurtainClose => 'Cerrar telón';

  @override
  String get videoEditorEffectFocusIn => 'Enfocar';

  @override
  String get videoEditorEffectFocusOut => 'Desenfocar';

  @override
  String get videoEditorEffectTvOn => 'Encendido de TV';

  @override
  String get videoEditorEffectTvOff => 'Apagado de TV';

  @override
  String get videoEditorEffectCountdown => 'Cuenta regresiva';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch de entrada';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch de salida';

  @override
  String get videoEditorEffectPixelateIn => 'Pixelado de entrada';

  @override
  String get videoEditorEffectPixelateOut => 'Pixelado de salida';

  @override
  String get videoEditorEffectShutterOpen => 'Abrir obturador';

  @override
  String get videoEditorEffectShutterClose => 'Cerrar obturador';

  @override
  String get videoEditorEffectBlindsOpen => 'Abrir persiana';

  @override
  String get videoEditorEffectBlindsClose => 'Cerrar persiana';

  @override
  String get videoEditorEffectEyesOpen => 'Abrir los ojos';

  @override
  String get videoEditorEffectEyesClose => 'Cerrar los ojos';

  @override
  String get videoEditorEffectInkIn => 'Tinta de entrada';

  @override
  String get videoEditorEffectInkOut => 'Tinta de salida';

  @override
  String get videoEditorEffectZipperOpen => 'Abrir cremallera';

  @override
  String get videoEditorEffectZipperClose => 'Cerrar cremallera';

  @override
  String get videoEditorEffectBurnIn => 'Quemado de entrada';

  @override
  String get videoEditorEffectBurnOut => 'Quemado de salida';

  @override
  String get videoEditorEffectFoggyGlass => 'Vidrio empañado';

  @override
  String get videoEditorEffectFoggedUp => 'Vidrio que se empaña';

  @override
  String get videoEditorEffectSnowWiper => 'Limpiaparabrisas';

  @override
  String get videoEditorEffectSnowedIn => 'Cubierto de nieve';

  @override
  String get videoEditorEffectDayNight => 'Día y noche';

  @override
  String get videoEditorEffectFourSeasons => 'Cuatro estaciones';

  @override
  String get videoEditorEffectCube => 'Cubo';

  @override
  String get videoEditorEffectBurningMotion => 'Movimiento en llamas';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mosaico de emojis';

  @override
  String get videoEditorEffectSandDrawing => 'Dibujo en la arena';

  @override
  String get videoEditorEffectSnowCover => 'Manto de nieve';

  @override
  String get videoEditorEffectSparkler => 'Bengala';

  @override
  String get videoEditorEffectGhosts => 'Fantasmas';

  @override
  String get videoEditorEffectEndlessZoom => 'Zoom infinito';

  @override
  String get videoEditorEffectZoetrope => 'Zoótropo';

  @override
  String get videoEditorEffectDoodleNotebook => 'Cuaderno de garabatos';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh de corazones';

  @override
  String get videoEditorEffectConfettiCannon => 'Cañón de confeti';

  @override
  String get videoEditorEffectScratchOff => 'Raspar';

  @override
  String get videoEditorEffectScratchCard => 'Tarjeta para raspar';

  @override
  String get videoEditorEffectBalloonsAway => 'Globos que se van';

  @override
  String get videoEditorEffectBalloonWall => 'Pared de globos';

  @override
  String get videoEditorEffectCloudsPart => 'Nubes que se abren';

  @override
  String get videoEditorEffectCloudsClose => 'Nubes que se cierran';

  @override
  String get videoEditorEffectPetalsAway => 'Pétalos al viento';

  @override
  String get videoEditorEffectRosePetals => 'Pétalos de rosa';

  @override
  String get videoEditorFilterCategoryNatural => 'Natural';

  @override
  String get videoEditorFilterCategoryVibrant => 'Intenso';

  @override
  String get videoEditorFilterCategoryWarm => 'Cálido';

  @override
  String get videoEditorFilterCategoryCool => 'Frío';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Blanco y negro';

  @override
  String get videoEditorFilterCategoryTints => 'Tonos';

  @override
  String get videoEditorEffectSearchHint => 'Buscar efectos';

  @override
  String get videoEditorEffectSearchNoResults =>
      'No se encontraron efectos. Probá con otra palabra.';

  @override
  String get videoEditorFilterSearchHint => 'Buscar filtros';

  @override
  String get videoEditorFilterSearchNoResults =>
      'No se encontraron filtros. Probá con otra palabra.';

  @override
  String get videoEditorPickerSearchClose => 'Cerrar búsqueda';

  @override
  String get videoEditorFilterSettingsOpen => 'Ajustes del filtro';

  @override
  String get videoEditorFilterLightTitle => 'Luz';

  @override
  String get videoEditorFilterLightReset => 'Restablecer luz';

  @override
  String get videoEditorFilterColorReset => 'Restablecer color';

  @override
  String get videoEditorFilterOverlayTitle => 'Superposición';

  @override
  String get videoEditorFilterOverlayReset => 'Restablecer superposición';

  @override
  String get videoEditorFilterCastTitle => 'Dominante de color';

  @override
  String get videoEditorFilterCastReset => 'Restablecer dominante de color';

  @override
  String get videoEditorFilterBalanceTitle => 'Balance de color';

  @override
  String get videoEditorFilterBalanceReset => 'Restablecer balance de color';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Cantidad';

  @override
  String get videoEditorDropsSizeLabel => 'Tamaño';

  @override
  String get videoEditorDropsSpeedLabel => 'Velocidad';

  @override
  String get videoEditorDropsFrostLabel => 'Esmerilado';

  @override
  String get videoEditorDropsFringesLabel => 'Bordes de color';

  @override
  String get videoEditorDropsShuffle => 'Mezclar';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Solo un efecto de Tiempo o Datamosh a la vez. Dos juntos se verían distintos al exportar, así que aquí hemos reemplazado el otro.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Solo un efecto de Tiempo o Datamosh a la vez. Dos juntos se verían distintos al exportar.';

  @override
  String get videoEditorEffectsOnBeat => 'Al ritmo';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Buscando el ritmo…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Este sonido no tiene un ritmo constante';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Agregá música o activá el sonido de un clip';

  @override
  String get videoEditorEffectsFollowSound => 'Seguir el sonido';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Desactivado';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Todo';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Graves';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Medios';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Agudos';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Escuchando el sonido…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'No se pudo leer el sonido, así que el efecto queda igual';

  @override
  String get videoEditorEffectSettingsOpen => 'Ajustes del efecto';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Ajustes: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Duración';

  @override
  String get videoEditorEffectHitRepeat => 'Repetir';

  @override
  String get videoEditorEffectHitOnce =>
      'Una vez, donde empieza el efecto en la línea de tiempo';

  @override
  String get videoEditorEffectHitInterval => 'Intervalo';

  @override
  String get videoEditorEffectLookTitle => 'Aspecto';

  @override
  String get videoEditorEffectHitHorizontal => 'Posición horizontal';

  @override
  String get videoEditorEffectHitVertical => 'Posición vertical';

  @override
  String get videoEditorEffectHitReach => 'Alcance';

  @override
  String get videoEditorEffectHitShake => 'Sacudida';

  @override
  String get videoEditorEffectHitPunch => 'Golpe de zoom';

  @override
  String get videoEditorEffectLookReset => 'Restablecer aspecto';

  @override
  String get videoEditorEffectTimingTitle => 'Tiempos';

  @override
  String get videoEditorEffectTimingReset => 'Restablecer tiempos';

  @override
  String get videoEditorEffectMotionTitle => 'Movimiento';

  @override
  String get videoEditorEffectMotionReset => 'Restablecer movimiento';

  @override
  String get videoEditorEffectSettingFocus => 'Enfoque';

  @override
  String get videoEditorEffectSettingWidth => 'Ancho';

  @override
  String get videoEditorEffectSettingDirection => 'Dirección';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertical';

  @override
  String get videoEditorEffectSettingClockwise => 'Horario';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Antihorario';

  @override
  String get videoEditorEffectSettingZoomIn => 'Acercar';

  @override
  String get videoEditorEffectSettingZoomOut => 'Alejar';

  @override
  String get videoEditorEffectSettingSpacing => 'Espaciado';

  @override
  String get videoEditorEffectSettingAngle => 'Ángulo';

  @override
  String get videoEditorEffectSettingHue => 'Tono';

  @override
  String get videoEditorEffectSettingLength => 'Longitud';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensibilidad';

  @override
  String get videoEditorEffectSettingPosition => 'Posición';

  @override
  String get videoEditorEffectSettingWind => 'Viento';

  @override
  String get videoEditorEffectSettingDotSize => 'Tamaño de los puntos';

  @override
  String get videoEditorEffectSettingOutline => 'Contorno';

  @override
  String get videoEditorEffectSettingDepth => 'Profundidad';

  @override
  String get videoEditorEffectSettingLevels => 'Niveles';

  @override
  String get videoEditorEffectSettingPixelSize => 'Tamaño de píxel';

  @override
  String get videoEditorEffectSettingOffset => 'Desplazamiento';

  @override
  String get videoEditorEffectSettingBrushSize => 'Tamaño del pincel';

  @override
  String get videoEditorEffectSettingDensity => 'Densidad';

  @override
  String get videoEditorEffectSettingGrain => 'Grano';

  @override
  String get videoEditorEffectSettingGrid => 'Cuadrícula';

  @override
  String get videoEditorEffectSettingLayers => 'Capas';

  @override
  String get videoEditorEffectSettingShadow => 'Sombra';

  @override
  String get videoEditorEffectSettingFirstInk => 'Primera tinta';

  @override
  String get videoEditorEffectSettingSecondInk => 'Segunda tinta';

  @override
  String get videoEditorEffectSettingLeftLight => 'Luz izquierda';

  @override
  String get videoEditorEffectSettingRightLight => 'Luz derecha';

  @override
  String get videoEditorEffectSettingColors => 'Colores';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Originales';

  @override
  String get videoEditorEffectSettingSingleColor => 'Un color';

  @override
  String get videoEditorEffectSettingDelay => 'Retraso';

  @override
  String get videoEditorEffectSettingDown => 'Hacia abajo';

  @override
  String get videoEditorEffectSettingUp => 'Hacia arriba';

  @override
  String get videoEditorEffectSettingRight => 'Hacia la derecha';

  @override
  String get videoEditorEffectSettingLeft => 'Hacia la izquierda';

  @override
  String get videoEditorEffectSettingFrequency => 'Frecuencia';

  @override
  String get videoEditorEffectSettingDistance => 'Distancia';

  @override
  String get videoEditorEffectSettingScanlines => 'Líneas de escaneo';

  @override
  String get videoEditorEffectSettingGrainSize => 'Tamaño del grano';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Parpadeo';

  @override
  String get videoEditorEffectSettingGlow => 'Resplandor';

  @override
  String get videoEditorEffectSettingVignette => 'Viñeta';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Longitud de onda';

  @override
  String get videoEditorEffectSettingRecLight => 'REC parpadeante';

  @override
  String get videoEditorEffectSettingDateStamp => 'Fecha impresa';

  @override
  String get videoEditorEffectSettingDate => 'Fecha';

  @override
  String get videoEditorEffectSettingDateFormat => 'Formato';

  @override
  String get videoEditorEffectSettingTime => 'Hora';

  @override
  String get videoEditorEffectSettingLightShade => 'Tono claro';

  @override
  String get videoEditorEffectSettingDarkShade => 'Tono oscuro';

  @override
  String get videoEditorEffectSettingRange => 'Rango';

  @override
  String get videoEditorEffectSettingSoftness => 'Suavidad';

  @override
  String get videoEditorEffectSettingShape => 'Forma';

  @override
  String get videoEditorEffectSettingLoop => 'Infinito';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Más emojis';

  @override
  String get videoEditorEffectSettingRoll => 'Inclinación';

  @override
  String get videoEditorEffectSettingStrength => 'Intensidad';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect al ritmo';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Abrir editor de ajustes';

  @override
  String get videoEditorTuneBrightness => 'Brillo';

  @override
  String get videoEditorTuneContrast => 'Contraste';

  @override
  String get videoEditorTuneSaturation => 'Saturación';

  @override
  String get videoEditorTuneExposure => 'Exposición';

  @override
  String get videoEditorTuneHue => 'Tono';

  @override
  String get videoEditorTuneTemperature => 'Temperatura';

  @override
  String get videoEditorTuneTint => 'Matiz';

  @override
  String get videoEditorTuneFade => 'Desvanecer';

  @override
  String get videoEditorTuneHighlights => 'Luces';

  @override
  String get videoEditorTuneShadows => 'Sombras';

  @override
  String get videoEditorTuneVibrance => 'Intensidad';

  @override
  String get videoEditorTuneSharpen => 'Nitidez';

  @override
  String get videoEditorTuneColor => 'Color';

  @override
  String get videoEditorTuneCurve => 'Curva';

  @override
  String get videoEditorTuneLightness => 'Luminancia';

  @override
  String get videoEditorTuneColorRed => 'Rojo';

  @override
  String get videoEditorTuneColorOrange => 'Naranja';

  @override
  String get videoEditorTuneColorYellow => 'Amarillo';

  @override
  String get videoEditorTuneColorGreen => 'Verde';

  @override
  String get videoEditorTuneColorAqua => 'Aguamarina';

  @override
  String get videoEditorTuneColorBlue => 'Azul';

  @override
  String get videoEditorTuneColorPurple => 'Morado';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Negros';

  @override
  String get videoEditorTuneCurveMidtones => 'Tonos medios';

  @override
  String get videoEditorTuneCurveWhites => 'Blancos';

  @override
  String get videoEditorTuneChanged => 'Cambiado';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Agregar';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Abrir biblioteca';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Abrir editor de audio';

  @override
  String get videoEditorCaptionsLabel => 'Subtítulos';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Abrir el editor de subtítulos';

  @override
  String get videoEditorCaptionsStyleTab => 'Estilo';

  @override
  String get videoEditorCaptionsCcOnly => 'Solo CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Quien vea el video puede activar o desactivar los subtítulos.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Los subtítulos forman parte del video y siempre se ven.';

  @override
  String get videoEditorCaptionsCueStart => 'Inicio';

  @override
  String get videoEditorCaptionsCueEnd => 'Fin';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Posición en el video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Personal';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Estilo personalizado';

  @override
  String get videoEditorCaptionsCustomApply => 'Aplicar';

  @override
  String get videoEditorCaptionsCustomFont => 'Fuente';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Color de texto';

  @override
  String get videoEditorCaptionsCustomBackground => 'Fondo';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Color de fondo';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Color de resaltado';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animación';

  @override
  String get videoEditorCaptionsAnimationNone => 'Ninguna';

  @override
  String get videoEditorCaptionsAnimationFade => 'Fundido';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Resorte';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Subtítulos';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Escuchando…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Convertimos tu audio en sugerencias de subtítulos.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'Los subtítulos están listos';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'No hemos oído ninguna voz';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Aun así puedes escribir los subtítulos tú mismo.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'El reconocimiento de voz no está disponible en este dispositivo';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Puedes escribir los subtítulos tú mismo.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'El reconocimiento de voz no está permitido';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Actívalo en Ajustes o escribe los subtítulos tú mismo.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'La transcripción no ha funcionado esta vez';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Puedes escribir los subtítulos tú mismo.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Escribir los subtítulos yo mismo';

  @override
  String get videoEditorCaptionsAddCue => 'Añadir subtítulo';

  @override
  String get videoEditorCaptionsCueTextHint => 'Texto del subtítulo';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Eliminar todos los subtítulos';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      '¿Eliminar los subtítulos?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Se perderán todo el texto y los tiempos.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Cerrar el editor de subtítulos';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Confirmar subtítulos';

  @override
  String get videoEditorCaptionsPresetTitle => 'Estilo de subtítulos';

  @override
  String get videoEditorCaptionsPresetSaved => 'Guardados';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Estilos guardados';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Guardar estilo actual';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Todavía no guardaste nada. Armá un estilo personal, guardalo acá y reusá ese look en tu próximo video.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'No pudimos cargar tus estilos guardados.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nombre del estilo';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Guardar estilo';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Guardar';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle =>
      'Cambiar nombre del estilo';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Cambiar nombre';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Los subtítulos que ya usan este estilo conservan su look.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Aplicar $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Más opciones para $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Arrastrá para reordenar $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Guardado como «$name»';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'No pudimos guardar el estilo.';

  @override
  String get videoEditorTitleStylesLabel => 'Estilos';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Estilos guardados para este texto';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Todavía no guardaste nada. Dale a tu texto el look que te guste, guardalo acá y reusalo en tu próximo video.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Los textos que ya usan este estilo conservan su look.';

  @override
  String get videoEditorEffectStylesTitle => 'Estilos de efectos';

  @override
  String get videoEditorEffectStylesReadyMade => 'Listos para usar';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Video casero';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Cine mudo';

  @override
  String get videoEditorEffectStyleDaydream => 'Ensueño';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Atardecer de verano';

  @override
  String get videoEditorEffectStyleClubNight => 'Noche de club';

  @override
  String get videoEditorEffectStyleNeonRain => 'Lluvia de neón';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Noche embrujada';

  @override
  String get videoEditorEffectStyleComicAction => 'Acción de cómic';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Guardar los efectos de este video';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Aplicar un estilo reemplaza los efectos de este video. Con Deshacer los recuperás.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Primero agregale un efecto a este video y después guardá el look acá.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Todavía no guardaste nada. Guardá acá tu mezcla de efectos y dale el mismo look a tu próximo video con un toque.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Los videos que ya usan este estilo conservan sus efectos.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Clásico';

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
  String get videoEditorCaptionsPresetHeadline => 'Titular';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Máquina de escribir';

  @override
  String get videoEditorCaptionsPresetMarker => 'Rotulador';

  @override
  String get videoEditorCaptionsPresetScript => 'Caligrafía';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegante';

  @override
  String get videoEditorCaptionsPresetBubble => 'Burbuja';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neón';

  @override
  String get videoEditorCaptionsPresetBold => 'Negrita';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Soñador';

  @override
  String get videoEditorCaptionsPresetOcean => 'Océano';

  @override
  String get videoEditorCaptionsPresetSunny => 'Soleado';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Manuscrita';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Sello';

  @override
  String get videoEditorCaptionsPresetOutline => 'Contorno';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Foco';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimalista';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Resaltador';

  @override
  String get videoEditorCaptionsPresetGlow => 'Brillo';

  @override
  String get videoEditorCaptionsPresetComic => 'Cómic';

  @override
  String get videoEditorCaptionsPresetCandy => 'Caramelo';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Cine';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Palabra en caja';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Palabra pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Para cantar';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprónter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Una palabra';

  @override
  String get videoEditorCaptionsPresetTyping => 'Tecleo';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Cine amarillo';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Abrir editor de texto';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Abrir editor de dibujo';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Desenfoca o pixela parte del video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Abrir editor de filtros';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Abrir editor de stickers';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizador';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Agregá un visualizador que se mueve con el sonido';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Color del visualizador';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Barras';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Espejo';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Onda';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Círculo';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Voz';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Bloques';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Burbuja';

  @override
  String get videoEditorAudioVisualizerAdd => 'Agregar visualizador';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Densidad';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Menos';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Más';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reacción';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Tranquila';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Viva';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Ancho de barra';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Fina';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Ancha';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Ritmo de ejemplo';

  @override
  String get videoEditorSaveDraftTitle => '¿Guardar tu borrador?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Guarda tus ediciones para más tarde o descártalas y sal del editor.';

  @override
  String get videoEditorSaveDraftButton => 'Guardar borrador';

  @override
  String get videoEditorDiscardChangesButton => 'Descartar cambios';

  @override
  String get videoEditorKeepEditingButton => 'Seguir editando';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Zona para soltar y eliminar capa';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Suelta para eliminar la capa';

  @override
  String get videoEditorDoneLabel => 'Listo';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Reproducir o pausar video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Posición de división no válida. Ambos clips deben durar al menos $minDurationMs ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Guardar clip seleccionado';

  @override
  String get videoEditorSaveClip => 'Guardar clip';

  @override
  String get videoEditorClipSavedSuccess => 'Clip guardado en la biblioteca';

  @override
  String get videoEditorClipSaveFailed => 'No se pudo guardar el clip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Selector de color';

  @override
  String get videoEditorUndoSemanticLabel => 'Deshacer';

  @override
  String get videoEditorRedoSemanticLabel => 'Rehacer';

  @override
  String get videoEditorTextColorSemanticLabel => 'Color de texto';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Alineación de texto';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Fondo de texto';

  @override
  String get videoEditorTextDontWrap => 'No ajustar';

  @override
  String get videoEditorTextWrapAtEdges => 'Ajustar a los bordes';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Estilo de texto';

  @override
  String get videoEditorTextOutline => 'Contorno';

  @override
  String get videoEditorTextOutlineThickness => 'Grosor del contorno';

  @override
  String get videoEditorTextOutlineColor => 'Color del contorno';

  @override
  String get videoEditorTextShadow => 'Sombra';

  @override
  String get videoEditorTextShadowStrength => 'Intensidad de la sombra';

  @override
  String get videoEditorTextShadowColor => 'Color de la sombra';

  @override
  String get videoEditorTextLook => 'Efecto';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Brillo';

  @override
  String get videoEditorTextLookHollow => 'Hueco';

  @override
  String get videoEditorTextLookChrome => 'Cromo';

  @override
  String get videoEditorTextLookBreathe => 'Respiro';

  @override
  String get videoEditorTextLookEclipse => 'Eclipse';

  @override
  String get videoEditorTextLookOnFire => 'En llamas';

  @override
  String get videoEditorTextLookGold => 'Oro';

  @override
  String get videoEditorTextLookFillUp => 'Llenado';

  @override
  String get videoEditorTextLookDrip => 'Goteo';

  @override
  String get videoEditorTextLookPixel => 'Píxel';

  @override
  String get videoEditorTextLookJelly => 'Gelatina';

  @override
  String get videoEditorTextLookZoomTrail => 'Estela';

  @override
  String get videoEditorTextLookSnowedIn => 'Nevado';

  @override
  String get videoEditorTextLookDancing => 'Baile';

  @override
  String get videoEditorTextLookScramble => 'Descifrado';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Código';

  @override
  String get videoEditorTextLookSplitFlap => 'Panel';

  @override
  String get videoEditorTextLookEarthquake => 'Terremoto';

  @override
  String get videoEditorTextLookShatter => 'Añicos';

  @override
  String get videoEditorTextLookCoinFlip => 'Moneda';

  @override
  String get videoEditorTextLookDomino => 'Dominó';

  @override
  String get videoEditorTextLookOnStrings => 'Con hilos';

  @override
  String get videoEditorTextLookRansomNote => 'Recortes';

  @override
  String get videoEditorTextLookMagnifier => 'Lupa';

  @override
  String get videoEditorTextLookLeopard => 'Leopardo';

  @override
  String get videoEditorTextLookDiscoBall => 'Bola disco';

  @override
  String get videoEditorTextLookSprayPaint => 'Espray';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Caída';

  @override
  String get videoEditorTextLookBlownAway => 'Al viento';

  @override
  String get videoEditorTextLookGooglyEyes => 'Ojos saltones';

  @override
  String get videoEditorTextLookLittleLegs => 'Patitas';

  @override
  String get videoEditorTextLookRedacted => 'Censurado';

  @override
  String get videoEditorTextLookClouds => 'Nubes';

  @override
  String get videoEditorTextLookWordTiles => 'Fichas de letras';

  @override
  String get videoEditorTextLookSparkler => 'Bengala';

  @override
  String get videoEditorTextLookContourLines => 'Curvas de nivel';

  @override
  String get videoEditorTextLookSlotMachine => 'Tragaperras';

  @override
  String get videoEditorTextLookPopcorn => 'Palomitas';

  @override
  String get videoEditorTextLookWhirlwind => 'Torbellino';

  @override
  String get videoEditorTextLookParachutes => 'Paracaídas';

  @override
  String get videoEditorTextLookStrength => 'Intensidad del efecto';

  @override
  String get videoEditorTextLineHeight => 'Interlineado';

  @override
  String get videoEditorTextLetterSpacing => 'Espaciado entre letras';

  @override
  String get videoEditorTextBold => 'Negrita';

  @override
  String get videoEditorTextItalic => 'Cursiva';

  @override
  String get videoEditorTextUnderline => 'Subrayado';

  @override
  String get videoEditorTextStrikethrough => 'Tachado';

  @override
  String get videoEditorTextUppercase => 'Mayúsculas';

  @override
  String get videoEditorTextCurve => 'Curva';

  @override
  String get videoEditorTextStyleFormat => 'Formato';

  @override
  String get videoEditorTextThickness => 'Grosor';

  @override
  String get videoEditorTextStrength => 'Intensidad';

  @override
  String get videoEditorTextStyleInUse => 'En uso';

  @override
  String get videoEditorTextFillSolid => 'Sólido';

  @override
  String get videoEditorTextFillGradient => 'Degradado';

  @override
  String get videoEditorTextGradientPresets => 'Predefinidos';

  @override
  String get videoEditorTextGradientColors => 'Colores';

  @override
  String get videoEditorTextGradientAddColor => 'Agregar color';

  @override
  String get videoEditorTextGradientRemoveColor => 'Quitar el último color';

  @override
  String get videoEditorTextGradientSunset => 'Atardecer';

  @override
  String get videoEditorTextGradientOcean => 'Océano';

  @override
  String get videoEditorTextGradientRainbow => 'Arcoíris';

  @override
  String get videoEditorTextGradientMint => 'Menta';

  @override
  String get videoEditorTextGradientCandy => 'Caramelo';

  @override
  String get videoEditorTextGradientAurora => 'Aurora';

  @override
  String get videoEditorTextGradientLeftToRight => 'De izquierda a derecha';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'De arriba a la izquierda a abajo a la derecha';

  @override
  String get videoEditorTextGradientTopToBottom => 'De arriba abajo';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'De arriba a la derecha a abajo a la izquierda';

  @override
  String get videoEditorTextGradientRightToLeft => 'De derecha a izquierda';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'De abajo a la derecha a arriba a la izquierda';

  @override
  String get videoEditorTextGradientBottomToTop => 'De abajo arriba';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'De abajo a la izquierda a arriba a la derecha';

  @override
  String get videoEditorFontSemanticLabel => 'Fuente';

  @override
  String get videoEditorFontCategorySans => 'Sin serifa';

  @override
  String get videoEditorFontCategoryHeadline => 'Titulares';

  @override
  String get videoEditorFontCategoryScript => 'Caligráfica y manuscrita';

  @override
  String get videoEditorFontCategorySerif => 'Con serifa';

  @override
  String get videoEditorFontCategoryEffect => 'Contorno y efectos';

  @override
  String get videoEditorFontCategoryMono => 'Mono y tecno';

  @override
  String get videoEditorFontCategoryThemed => 'Temáticas';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Otros alfabetos';

  @override
  String get videoEditorStickerCategoryParty => 'Fiesta y música';

  @override
  String get videoEditorStickerCategoryHands => 'Manos y caras';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro y tecnología';

  @override
  String get videoEditorStickerCategoryTravel => 'Deporte y viajes';

  @override
  String get videoEditorStickerCategorySigns => 'Señales';

  @override
  String get videoEditorStickerCategoryEveryday => 'Día a día y belleza';

  @override
  String get videoEditorNoStickersFound => 'No se encontraron stickers';

  @override
  String get videoEditorNoStickersAvailable => 'No hay stickers disponibles';

  @override
  String get videoEditorFailedLoadStickers =>
      'No se pudieron cargar los stickers';

  @override
  String get videoEditorVoiceOverLabel => 'Voz en off';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Grabación $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Grabar una voz en off';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Iniciar grabación';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Detener grabación';

  @override
  String get videoEditorVoiceOverHint =>
      'Toca para grabar. Añade todas las tomas que quieras.';

  @override
  String get videoEditorCensorHint => 'Arrastra sobre lo que quieras ocultar.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grabaciones',
      one: '1 grabación',
      zero: 'Aún no hay grabaciones',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Eliminar última grabación';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Se necesita acceso al micrófono';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Permite el acceso al micrófono para grabar una voz en off.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Abrir ajustes';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Grabación iniciada';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Grabación guardada';

  @override
  String get videoEditorVoiceOverTooLong =>
      'La grabación es más larga que tu video';

  @override
  String get videoEditorPlaySemanticLabel => 'Reproducir';

  @override
  String get videoEditorPauseSemanticLabel => 'Pausar';

  @override
  String get videoEditorVolumeSemanticLabel => 'Ajustar volumen';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volumen $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Desliza para ajustar';

  @override
  String get videoEditorDetachLabel => 'Separar';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Separar el clip seleccionado de la línea de tiempo';

  @override
  String get videoEditorDetachTitle => 'Separar clip';

  @override
  String get videoEditorDetachDescription =>
      'El clip pasa al lienzo, donde podés ubicarlo donde quieras. ¿Qué ocupa su lugar en la línea de tiempo?';

  @override
  String get videoEditorDetachReplaceRemove => 'Nada';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Cerrar el hueco: todo lo que sigue empieza antes.';

  @override
  String get videoEditorDetachReplaceColor => 'Color';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Mantiene un color sólido lo que duró el clip.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Sacá una foto para que ocupe su lugar.';

  @override
  String get videoEditorDetachedClipLabel => 'Clip separado';

  @override
  String get videoEditorDetachProgressLabel => 'Separando tu clip…';

  @override
  String get videoEditorDetachFailed =>
      'No se pudo separar ese clip. Tu línea de tiempo queda igual.';

  @override
  String get videoEditorFreezeFrameLabel => 'Congelar';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Congelar el fotograma bajo el cabezal de reproducción';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Congelando el fotograma…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'No se pudo congelar ese fotograma. Tu línea de tiempo queda igual.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Mueve el cabezal de reproducción al clip seleccionado para congelar un fotograma.';

  @override
  String get videoEditorDetachImagePickFailed => 'No se pudo cargar esa foto.';

  @override
  String get videoEditorReattachLabel => 'Devolver';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Devolver el clip seleccionado a la línea de tiempo';

  @override
  String get videoEditorBackdropLabel => 'Fondo';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Cambiar el fondo que ocupa este lugar';

  @override
  String get videoEditorBackdropTitle => 'Cambiar fondo';

  @override
  String get videoEditorBackdropDescription =>
      'Este lugar mantiene una imagen fija todo lo que duraba el clip que separaste. ¿Qué querés que muestre?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Elegí un color sólido, o ajustá el que ya está.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Sacá una foto nueva para ocupar el lugar.';

  @override
  String get videoEditorBackdropProgressLabel => 'Cambiando el fondo…';

  @override
  String get videoEditorBackdropFailed =>
      'No se pudo cambiar ese fondo. El lugar sigue con el de antes.';

  @override
  String get videoEditorChromaKeyLabel => 'Máscara de color';

  @override
  String get videoEditorChromaKeyTitle => 'Máscara de color';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Configurá una máscara de color para este clip';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Descartar los cambios de la máscara de color';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel =>
      'Aplicar la máscara de color';

  @override
  String get videoEditorOpacityLabel => 'Opacidad';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Ajustá qué tan transparente es la capa seleccionada';

  @override
  String get videoEditorBlendLabel => 'Mezcla';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Mezclá la capa seleccionada con el video de abajo';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Multiplicar';

  @override
  String get videoEditorBlendModeScreen => 'Trama';

  @override
  String get videoEditorBlendModeOverlay => 'Superponer';

  @override
  String get videoEditorBlendModeSoftLight => 'Luz suave';

  @override
  String get videoEditorBlendModeDarken => 'Oscurecer';

  @override
  String get videoEditorBlendModeLighten => 'Aclarar';

  @override
  String get videoEditorBlendModeAdd => 'Sumar';

  @override
  String get videoEditorBlendModeDifference => 'Diferencia';

  @override
  String get videoEditorShapeMaskLabel => 'Máscara de forma';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Mostrar el elemento seleccionado dentro de una forma';

  @override
  String get videoEditorShapeMaskHint =>
      'Arrastrá para mover la forma. Pellizcá para cambiar su tamaño o girarla, o arrastrá un control para estirarla.';

  @override
  String get videoEditorShapeMaskNone => 'Ninguna';

  @override
  String get videoEditorShapeMaskCustom => 'Personalizada';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Tocá para poner puntos alrededor del área.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Tocá el primer punto para cerrar la forma.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Arrastrá un punto para moverlo. Arrastrá un círculo pequeño para agregar un punto.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Eliminar punto';

  @override
  String get videoEditorShapeMaskCircle => 'Círculo';

  @override
  String get videoEditorShapeMaskRectangle => 'Rectángulo';

  @override
  String get videoEditorShapeMaskHeart => 'Corazón';

  @override
  String get videoEditorShapeMaskStar => 'Estrella';

  @override
  String get videoEditorShapeMaskTriangle => 'Triángulo';

  @override
  String get videoEditorShapeMaskDiamond => 'Rombo';

  @override
  String get videoEditorShapeMaskHexagon => 'Hexágono';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Globo';

  @override
  String get videoEditorShapeMaskLinear => 'Lineal';

  @override
  String get videoEditorShapeMaskInvert => 'Invertir';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Suavidad';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Nítido';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Suave';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Esquinas';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Rectas';

  @override
  String get videoEditorShapeMaskCornersRound => 'Redondeadas';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Agregá un fotograma clave, mové el cabezal de reproducción y después volvé a abrir la máscara para mover, escalar, girar o suavizar la forma. Se desliza de un fotograma clave al siguiente.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Editar fotogramas clave de la máscara de forma';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Fondo';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Detectar automáticamente';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Verde';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Azul';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Color a enmascarar';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Cantidad';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Cuánto del color enmascarado desaparece';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Borde suave';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Suaviza el recorte para que el pelo no quede dentado';

  @override
  String get videoEditorChromaKeySpillLabel => 'Quitar tono';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Quita el tono del color enmascarado de tu sujeto';

  @override
  String get videoEditorChromaKeyFineTune => 'Ajuste fino';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Sustituir por';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Nada';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Negro';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Color';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Lo que hay detrás del clip se ve a través.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      '¿Querés cambiar el fondo? Sirve un color fuerte o una pared blanca con luz pareja, siempre que llene todo el cuadro y no lo tengas puesto.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'No encontramos un solo color parejo en los bordes del cuadro. Elegí el color a mano.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Leer el clip tardó demasiado. Probá «Detectar automáticamente» de nuevo, o elegí el color a mano.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Tocá el color que querés quitar';

  @override
  String get videoEditorChromaKeyDetecting => 'Buscando el color a quitar…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Elegir un clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Tu biblioteca está vacía. Guarda un clip primero y luego úsalo de fondo.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'No se pudo cargar esa imagen.';

  @override
  String get videoEditorChromaKeyRemove => 'Quitar la máscara de color';

  @override
  String get videoEditorChromaKeyFailed =>
      'No se pudo aplicar la máscara de color. Tu clip queda igual.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'No se pudo quitar la máscara de color. Tu clip queda igual.';

  @override
  String get videoEditorChromaKeyApplying => 'Aplicando la máscara de color…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Este dispositivo no puede mostrar la vista previa en vivo. Tus ajustes se aplican igualmente al exportar.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Eliminar';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Eliminar elemento seleccionado';

  @override
  String get videoEditorStopMotionFramesPerImageLabel =>
      'Fotogramas por imagen';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotogramas',
      one: '1 fotograma',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Fotogramas';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count fotogramas por imagen';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Fotograma de stop motion $position de $total';
  }

  @override
  String get videoEditorEditLabel => 'Editar';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Editar elemento seleccionado';

  @override
  String get videoEditorDuplicateLabel => 'Duplicar';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplicar elemento seleccionado';

  @override
  String get videoEditorCombineLabel => 'Combinar';

  @override
  String get videoEditorSeparateLabel => 'Desagrupar';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Desagrupá el dibujo en sus trazos';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Combina los dibujos seleccionados en una capa';

  @override
  String get videoEditorSplitLabel => 'Dividir';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Dividir clip seleccionado';

  @override
  String get videoEditorExtractAudioLabel => 'Extraer audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio del clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Extraer audio del clip y silenciar el original';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'No se puede extraer el audio: el clip no está disponible localmente.';

  @override
  String get videoEditorExtractAudioFailed =>
      'No se pudo extraer el audio. Por favor, inténtalo de nuevo.';

  @override
  String get videoEditorSpeedLabel => 'Velocidad';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Establecer la velocidad de reproducción del clip seleccionado';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Establecer la velocidad de reproducción del sonido seleccionado';

  @override
  String get videoEditorReverseLabel => 'Invertir';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Activar o desactivar la reproducción inversa del clip seleccionado';

  @override
  String get videoEditorReverseProgressLabel =>
      'Un momento, estamos invirtiendo tu clip';

  @override
  String get videoEditorTransformLabel => 'Transformar';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Recortar, girar o voltear el clip seleccionado';

  @override
  String get videoEditorTransformProgressLabel =>
      'Un momento, estamos transformando tu clip';

  @override
  String get videoEditorTransformFailed =>
      'No se pudo transformar el clip. Inténtalo de nuevo.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'No se puede transformar: el clip no está disponible localmente.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Recortar, girar o voltear el fotograma seleccionado';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Un momento, estamos transformando tu fotograma';

  @override
  String get videoEditorTransformFrameFailed =>
      'No se pudo transformar el fotograma. Inténtalo de nuevo.';

  @override
  String get videoEditorTransformRotateLabel => 'Girar';

  @override
  String get videoEditorTransformFlipLabel => 'Voltear';

  @override
  String get videoEditorTransformResetLabel => 'Restablecer';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Aplicar transformación';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Cancelar transformación';

  @override
  String get videoEditorTransformPlayLabel => 'Reproducir';

  @override
  String get videoEditorTransformPauseLabel => 'Pausar';

  @override
  String get videoEditorReverseNoLocalFile =>
      'No se puede invertir: el clip no está disponible localmente.';

  @override
  String get videoEditorReverseFailed =>
      'No se pudo invertir el clip. Por favor, inténtalo de nuevo.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerán';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Activar o desactivar el bumerán del clip seleccionado';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Convertir los clips seleccionados en un bumerán';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Un momento, estamos armando tu bumerán';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Un bumerán reproduce tu video dos veces. Recortalo primero a $seconds s o menos.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'No se puede hacer el bumerán: el clip no está disponible localmente.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'El video original ya no está, así que este clip sigue siendo un bumerán.';

  @override
  String get videoEditorBoomerangFailed =>
      'No se pudo hacer el bumerán. Probá de nuevo.';

  @override
  String get videoEditorStabilizeLabel => 'Estabilizar';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Activar o desactivar la estabilización del clip seleccionado';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Un momento, estamos estabilizando tu clip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Hace un leve zoom para estabilizar la toma.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Un momento, estamos recuperando el original';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'No se puede estabilizar: el clip no está disponible localmente.';

  @override
  String get videoEditorStabilizeFailed =>
      'No se pudo estabilizar el clip. Intentá de nuevo.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'El video original ya no está, así que este clip sigue estabilizado.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'No se pudo desactivar la estabilización. Intentá de nuevo.';

  @override
  String get videoEditorSpeedSheetTitle => 'Velocidad del clip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Velocidad del sonido';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Velocidad $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constante';

  @override
  String get videoEditorSpeedModeCurve => 'Curva';

  @override
  String get videoEditorSpeedSmoothTitle => 'Cámara lenta suave';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Mezcla cuadros para que la cámara lenta fluya. Los movimientos rápidos pueden dejar fantasmas.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Bajá el clip a menos de 1× para suavizarlo.';

  @override
  String get videoEditorSpeedCurveCustom => 'Personalizada';

  @override
  String get videoEditorSpeedCurveMontage => 'Montaje';

  @override
  String get videoEditorSpeedCurveHero => 'Héroe';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Entrada rápida';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Salida rápida';

  @override
  String get videoEditorSpeedCurveHint =>
      'Arrastrá un punto hacia arriba para acelerar y hacia abajo para frenar';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Punto de velocidad $index de $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Dura $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Fundido';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Establecer el fundido de entrada y salida del sonido seleccionado';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Establecer el fundido de entrada y salida del efecto seleccionado';

  @override
  String get videoEditorFadeSheetTitle => 'Fundido de entrada y salida';

  @override
  String get videoEditorFadeInLabel => 'Fundido de entrada';

  @override
  String get videoEditorFadeOutLabel => 'Fundido de salida';

  @override
  String get videoEditorDuckingLabel => 'Atenuación';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Bajar el sonido seleccionado mientras alguien habla';

  @override
  String get videoEditorFitClipsLabel => 'Ajustar clips';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Ajustar los clips a este sonido';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Desvincular los clips de este sonido';

  @override
  String get videoEditorClipsFitToSound =>
      'Los clips encajan con el sonido. Si recortás uno, los demás se ajustan.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Clips desvinculados del sonido.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Hay demasiados clips para este sonido.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clips vinculados a este sonido';

  @override
  String get videoEditorDuckingSheetTitle => 'Lugar para las voces';

  @override
  String get videoEditorDuckingSwitchLabel => 'Bajar mientras alguien habla';

  @override
  String get videoEditorDuckingDescription =>
      'Baja cada vez que habla la voz en off y después vuelve.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Grabá una voz en off y este sonido va a bajar cada vez que hables.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Cuánto más bajo';

  @override
  String get videoEditorVoiceEffectLabel => 'Voz';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Agregá un efecto de voz al sonido seleccionado';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Efectos de voz';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Ardilla';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Grave';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Eco';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Teléfono';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megáfono';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Bajo el agua';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Tono';

  @override
  String get videoEditorVoiceEffectOriginalDescription => 'Tal como se grabó';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Aguda y chillona';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Grave y poderosa';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Plana y metálica';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'Rebota una y otra vez';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Resuena como en una sala enorme';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Fina, como por un teléfono viejo';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Fuerte y rasposa';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Apagada y ondulante';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Lenta, grave y soñadora';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Menos ruido';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Quita el siseo, los ventiladores y el ruido del ambiente';

  @override
  String get videoEditorVoiceEffectApplying => 'Aplicando el efecto de voz';

  @override
  String get videoEditorVoiceEffectFailed =>
      'No se pudo cambiar la voz. Probá de nuevo.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Cambia los graves, medios y agudos del clip seleccionado';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Cambia los graves, medios y agudos del sonido seleccionado';

  @override
  String get videoEditorEqualizerSheetTitle => 'Ecualizador';

  @override
  String get videoEditorEqualizerVoice => 'Voz clara';

  @override
  String get videoEditorEqualizerBassy => 'Más graves';

  @override
  String get videoEditorEqualizerBright => 'Más brillante';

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
      'Arrastra un punto hacia arriba o hacia abajo';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Bajar $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Subir $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transición';

  @override
  String get videoEditorTransitionNone => 'Ninguna';

  @override
  String get videoEditorTransitionDissolve => 'Disolvencia';

  @override
  String get videoEditorTransitionFadeToBlack => 'Fundido a negro';

  @override
  String get videoEditorTransitionFadeToWhite => 'Fundido a blanco';

  @override
  String get videoEditorTransitionSlide => 'Deslizar';

  @override
  String get videoEditorTransitionPush => 'Empujar';

  @override
  String get videoEditorTransitionWipe => 'Barrido';

  @override
  String get videoEditorTransitionZoomIn => 'Acercar';

  @override
  String get videoEditorTransitionZoomOut => 'Alejar';

  @override
  String get videoEditorTransitionSpin => 'Girar';

  @override
  String get videoEditorTransitionWhipPan => 'Paneo rápido';

  @override
  String get videoEditorTransitionBlur => 'Desenfocar';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Destello';

  @override
  String get videoEditorTransitionIris => 'Iris';

  @override
  String get videoEditorTransitionStretch => 'Estirar';

  @override
  String get videoEditorTransitionLightLeak => 'Fuga de luz';

  @override
  String get videoEditorTransitionClockWipe => 'Barrido de reloj';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Barrido diagonal';

  @override
  String get videoEditorTransitionFlip => 'Voltear';

  @override
  String get videoEditorTransitionCube => 'Cubo';

  @override
  String get videoEditorTransitionInk => 'Tinta';

  @override
  String get videoEditorTransitionGlass => 'Vidrio roto';

  @override
  String get videoEditorTransitionWave => 'Onda de agua';

  @override
  String get videoEditorTransitionSmoke => 'Humo';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Editar transición';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Transición de bucle';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Editar transición de bucle';

  @override
  String get videoEditorTransitionDuration => 'Duración';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Acortada para no superponerse con la transición adyacente.';

  @override
  String get videoEditorTransitionCurve => 'Curva';

  @override
  String get videoEditorTransitionDirection => 'Dirección';

  @override
  String get videoEditorTransitionDirectionLeft => 'Izquierda';

  @override
  String get videoEditorTransitionDirectionRight => 'Derecha';

  @override
  String get videoEditorTransitionDirectionUp => 'Arriba';

  @override
  String get videoEditorTransitionDirectionDown => 'Abajo';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Arriba a la izquierda';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Arriba a la derecha';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Abajo a la izquierda';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Abajo a la derecha';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Curva de animación $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animación';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Editar animación de capa';

  @override
  String get videoEditorKeyframeAdd => 'Agregar fotograma clave';

  @override
  String get videoEditorKeyframeRemove => 'Quitar fotograma clave';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Ir al fotograma clave en $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Fotogramas clave';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Editar fotogramas clave de la capa';

  @override
  String get videoEditorKeyframesHint =>
      'Agregá un fotograma clave, mové el cabezal de reproducción y después mové, escalá o girá la capa. Se desliza de un fotograma clave al siguiente.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Agregá un fotograma clave, mové el cabezal de reproducción y después arrastrá, acercá o girá el video. Se desliza de un fotograma clave al siguiente.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Desplazar, acercar y girar el clip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Cabezal de reproducción en el clip';

  @override
  String get videoEditorTrackLabel => 'Seguir';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Hacer que la capa siga algo que se mueve';

  @override
  String get videoEditorTrackRegionHint =>
      'Encuadrá lo que esto tiene que seguir';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Cambiar el tamaño del recuadro';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Empezar a seguir';

  @override
  String get videoEditorTrackProgressLabel => 'Siguiéndolo por el clip…';

  @override
  String get videoEditorTrackUnavailable =>
      'El seguimiento no funciona en este clip.';

  @override
  String get videoEditorTrackNotFollowed =>
      'No se pudo seguir eso. Encuadrá algo con más detalle.';

  @override
  String get videoEditorTrackFailed =>
      'El seguimiento no funcionó. Probá de nuevo.';

  @override
  String get videoEditorTrackLostPartway =>
      'Se perdió a mitad de camino. La capa se queda quieta desde ahí.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Hacer que el efecto siga algo que se mueve';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Se perdió a mitad de camino. El efecto se queda quieto desde ahí.';

  @override
  String get videoEditorEffectFollowsFramed => 'Sigue lo que encuadraste';

  @override
  String get videoEditorEffectStopFollowing => 'Dejar de seguir';

  @override
  String get videoEditorLoopLabel => 'Alinear bucle';

  @override
  String get videoEditorLoopSemanticLabel => 'Alinear bucle';

  @override
  String get videoEditorLoopAlreadySmooth => 'Esto ya hace un bucle suave.';

  @override
  String get videoEditorLoopFailed =>
      'No pudimos revisar el bucle. Probá de nuevo.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'No se puede alinear este bucle';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Alinear bucle hace coincidir el final de tu video con el principio, para que se repita sin un salto visible.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Acá la última imagen es demasiado distinta de la primera. Funciona mejor cuando el video termina como empezó.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Necesita clips de video simples, sin transiciones, curvas de velocidad, máscaras, fotogramas clave, fotos ni stop motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Solo funciona con videos de hasta $seconds segundos.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Tu última edición todavía se está procesando. Probá de nuevo en un momento.';

  @override
  String get videoEditorKeyframeEffect => 'Efecto';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Movimiento del fotograma clave $from al $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Entrada';

  @override
  String get videoEditorLayerAnimationLeave => 'Salida';

  @override
  String get videoEditorLayerAnimationFade => 'Fundido';

  @override
  String get videoEditorLayerAnimationScale => 'Escala';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Escalar desde';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Bucle';

  @override
  String get videoEditorLayerAnimationWiggle => 'Balanceo';

  @override
  String get videoEditorLayerAnimationBounce => 'Rebote';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Máquina de escribir';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Palabra a palabra';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Trazo a trazo';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulso';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Encoger hasta';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Inclinación';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Altura';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'De lado';

  @override
  String get videoEditorLayerAnimationFlipOver => 'De arriba abajo';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Punto personalizado';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Tocá el video donde querés que empiece el deslizamiento';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Tocá el video donde querés que termine el deslizamiento';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Terminar edición de la línea de tiempo';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel =>
      'Reproducir vista previa';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Pausar vista previa';

  @override
  String get videoEditorAudioUntitledSound => 'Sonido sin título';

  @override
  String get videoEditorAudioUseSound => 'Usar';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Abrir detalles del sonido';

  @override
  String get videoEditorAudioFileMissing =>
      'El archivo de audio ya no está en el dispositivo';

  @override
  String get videoEditorAudioUntitled => 'Sin título';

  @override
  String get videoEditorAudioAddAudio => 'Agregar audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'No hay sonidos disponibles';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Los sonidos aparecerán aquí cuando los creadores compartan audio';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'No se pudieron cargar los sonidos';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Selecciona el segmento de audio para tu video';

  @override
  String get videoEditorAudioSnapToBeat => 'Ajustar al ritmo';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tiempos',
      many: '$count tiempos',
      one: '1 tiempo',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Duración del bucle';

  @override
  String get videoEditorAudioCategoryCommunity => 'Comunidad';

  @override
  String get videoEditorAudioCategoryMySounds => 'Mis sonidos';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Efectos';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Herramienta borrador';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Herramienta marcador';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Herramienta lápiz';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Herramienta neón';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Herramienta arcoíris';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Herramienta caligrafía';

  @override
  String get videoEditorTimelineLabel => 'Línea de tiempo';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Evita colocar contenido detrás de estas áreas.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originales';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'No pudimos descargar la animación de $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'No pudimos descargar un efecto de este video. La vista previa se reproduce sin él.';

  @override
  String get videoEditorLookBlocked =>
      'Un efecto de este video ya no está disponible, así que no se va a ver.';

  @override
  String get videoEditorEffectUnsupported =>
      'Un efecto de este video no funciona en este dispositivo, así que no se va a ver.';

  @override
  String get videoEditorStickersStill => 'Fijos';

  @override
  String get videoEditorStickersAnimated => 'Animados';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Stickers fijos o animados';

  @override
  String get videoEditorStickerSearchHint => 'Buscar stickers...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Mención';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Sonido';

  @override
  String get videoEditorSocialStickerMentionSample => 'tunombre';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Elegí a alguien';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Se le menciona en tu publicación y recibe una notificación.';

  @override
  String get videoEditorSocialStickerCrew => 'Grupo';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first y $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count más',
      many: '+$count más',
      one: '+$count más',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Sofi';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Mateo';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Agregá a alguien';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Quitar a $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Arrastrá para reordenar $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Agregá al menos dos personas.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'No entran más personas en un sticker.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Se menciona a todas las personas en tu publicación y reciben una notificación.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Escribí un hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'También se suma a los hashtags de tu publicación.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Una línea de la letra (opcional)';

  @override
  String get videoEditorSocialStickerLink => 'Enlace';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Dirección web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Título (opcional)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'La dirección se suma a tu publicación.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Eso todavía no es una dirección web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Todas mis recetas';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Título';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Elegí una de tus listas públicas. Al tocar el sticker, se abre.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Todavía no tenés listas públicas. Acá aparecen las listas que hacés públicas en tu perfil.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Nadie más ve tus listas privadas. Hacé pública una en tu perfil para elegirla acá.';

  @override
  String get videoEditorSocialStickerChallenge => 'Reto';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Al tocarlo, abren el reto y pueden sumarse.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interactivos';

  @override
  String get videoEditorSocialStickerCountdown => 'Cuenta regresiva';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Verano';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      '¿Para qué es la cuenta regresiva?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Quienes miren ven el tiempo que falta y pueden poner un recordatorio.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Ese momento ya pasó. Elegí uno nuevo.';

  @override
  String get videoEditorSocialStickerRsvp => 'Voy';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sesión de skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => '¿Qué se viene?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Quienes miran pueden decir que van y recibir un recordatorio cuando empiece.';

  @override
  String get videoEditorSocialStickerReply => 'Respuesta';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Al tocarlo, ven a qué estás respondiendo.';

  @override
  String get videoEditorSocialStickerPoll => 'Encuesta';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Deslizador';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => '¿Cuál?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Sí';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'No';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine se lanzó en…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      '¿Cuánta hambre tenés?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Hacé una pregunta';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Respuesta $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Quitar la respuesta $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Marcar la respuesta $number como correcta';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Agregar respuesta';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Quienes miren ven los resultados cuando votan. Los votos son públicos.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Marcá la respuesta correcta. Quienes miren la ven cuando eligen una.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Quienes miren arrastran el emoji para responder y ven dónde queda en promedio.';

  @override
  String get videoEditorSocialStickerQuestion => 'Pregunta';

  @override
  String get videoEditorSocialStickerAddYours => 'Sumá el tuyo';

  @override
  String get videoEditorSocialStickerReplies => 'Respuestas';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Preguntame lo que quieras';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Mostrá tu setup de escritorio';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Respondé con un video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Tu pregunta';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      '¿Qué tiene que mostrar la gente?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Título';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Las respuestas te llegan como mensajes privados.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Quienes miren responden con un video propio. Cada respuesta lleva este hashtag y enlaza a tu video.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Muestra quiénes respondieron a este video con un video. Al tocarlo, se ven las respuestas.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Quién puede responder';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Todo el mundo';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Amistades';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Solo yo';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Solo las personas que seguís pueden sumar el suyo. El resto ve el sticker cuando alguien ya lo haya hecho.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'El sticker solo muestra respuestas en video de las personas que seguís. El resto lo ve cuando alguna de ellas haya respondido.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Solo vos podés sumar el tuyo. Nadie más ve el sticker hasta que lo hagas.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'El sticker solo muestra tus propias respuestas en video. Nadie más lo ve hasta que respondas.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Este sticker se queda dentro de este recuadro para que se pueda tocar';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nota';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Vinilo';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Casete';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Ecualizador';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Reproductor';

  @override
  String get videoEditorInfoStickerTime => 'Hora';

  @override
  String get videoEditorInfoStickerDate => 'Fecha';

  @override
  String get videoEditorInfoStickerLocation => 'Ubicación';

  @override
  String get videoEditorInfoStickerWeather => 'Clima';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitud';

  @override
  String get videoEditorInfoStickerBattery => 'Batería';

  @override
  String get videoEditorInfoStickerStyleLight => 'Claro';

  @override
  String get videoEditorInfoStickerStyleDark => 'Oscuro';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Verde';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Contorno';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analógico';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Vidrio';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Amarillo';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neón';

  @override
  String get videoEditorInfoStickerStylePlain => 'Simple';

  @override
  String get videoEditorInfoStickerChangePlace => 'Cambiar lugar';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'La búsqueda de lugares no está disponible en este dispositivo.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Grabación · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Ahora · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Hoy · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Contador de días';

  @override
  String get videoEditorInfoStickerSun => 'Sol';

  @override
  String get videoEditorInfoStickerMoon => 'Luna';

  @override
  String get videoEditorInfoStickerRecTimer => 'Temporizador REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Película';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Videocámara';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Día $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Día $day de $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Día';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Total de días (opcional)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bandera';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globo';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Mapa';

  @override
  String get videoEditorInfoStickerMoonNew => 'Luna nueva';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Luna creciente';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Cuarto creciente';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Gibosa creciente';

  @override
  String get videoEditorInfoStickerMoonFull => 'Luna llena';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Gibosa menguante';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Cuarto menguante';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Luna menguante';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Buscá una ciudad o un lugar';

  @override
  String get videoEditorInfoStickerPlaceNoResults =>
      'No se encontraron lugares';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'No se pudo buscar lugares. Probá de nuevo.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'En tu video solo va el nombre del lugar, nunca tu ubicación exacta.';

  @override
  String get videoEditorInfoStickerLoading => 'Cargando…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'No se pudo cargar. Probá de nuevo.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Datos de MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'No hay clima para videos más viejos, así que este es el clima de ahora.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Soleado';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Noche despejada';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy =>
      'Parcialmente nublado';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Nublado';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Niebla';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Lluvia';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Chubascos';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Nieve';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Tormenta';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Los horarios están en la zona horaria de tu teléfono.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatura';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unidad';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Nivel de batería';

  @override
  String get videoEditorInfoStickerAdd => 'Agregar sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Seleccionar fuente';

  @override
  String get videoEditorFontUnknown => 'Desconocida';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'El cabezal de reproducción debe estar dentro del clip seleccionado para dividir.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Recortar inicio';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Recortar fin';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Arrastra los controles para ajustar la duración del clip';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Arrastrando clip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index de $total, $duration segundos';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Mantén presionado para reordenar';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Mover a la izquierda';

  @override
  String get videoEditorTimelineClipMoveRight => 'Mover a la derecha';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index de $total, seleccionado';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index de $total, no seleccionado';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Seleccionar';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Seleccionar varios clips';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Finalizar selección';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips seleccionados',
      one: '1 clip seleccionado',
      zero: 'Ningún clip seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Terminar de seleccionar dibujos';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Eliminar los dibujos seleccionados';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dibujos seleccionados',
      one: '1 dibujo seleccionado',
      zero: 'No hay dibujos seleccionados',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Terminar de seleccionar stickers';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Eliminar los stickers seleccionados';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers seleccionados',
      many: '$count de stickers seleccionados',
      one: '1 sticker seleccionado',
      zero: 'No hay stickers seleccionados',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Combina los stickers seleccionados en una capa';

  @override
  String get videoEditorCopyStyleLabel => 'Copiar estilo';

  @override
  String get videoEditorPasteStyleLabel => 'Pegar estilo';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Copiar el estilo de este clip';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Copiar el estilo de esta capa';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Pegar el estilo copiado en este clip';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Pegar el estilo copiado en esta capa';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Pegar el estilo copiado en los clips seleccionados';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Pegar el estilo copiado en las capas seleccionadas';

  @override
  String get videoEditorStyleCopied => 'Estilo copiado';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'No se pudo pegar la máscara de color en $count clips. El resto del estilo quedó aplicado.',
      many:
          'No se pudo pegar la máscara de color en $count de clips. El resto del estilo quedó aplicado.',
      one:
          'No se pudo pegar la máscara de color en $count clip. El resto del estilo quedó aplicado.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capas seleccionadas',
      many: '$count de capas seleccionadas',
      one: '$count capa seleccionada',
      zero: 'No hay capas seleccionadas',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Eliminar las capas seleccionadas';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Terminar de seleccionar capas';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Seleccionar varias capas';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers',
      many: '$count de stickers',
      one: '1 sticker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Combinar';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Combinar clips seleccionados';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Eliminar clips seleccionados';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Eliminar fotogramas seleccionados';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Invertir fotogramas seleccionados';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplicar fotogramas seleccionados';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Tu video necesita al menos ${seconds}s: captura algunos fotogramas más.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Un momento, estamos combinando tus clips';

  @override
  String get videoEditorMergeFailed =>
      'No se pudieron combinar los clips. Inténtalo de nuevo.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Un momento, estamos convirtiendo tus fotos en un clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'No se pudieron convertir esas fotos en un clip. Tu línea de tiempo queda igual.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Un momento, estamos convirtiendo tu clip en fotos';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'No se pudo convertir ese clip en fotos. Tu línea de tiempo queda igual.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'No se encontraron esas fotos. Tu línea de tiempo queda igual.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Mantén presionado para arrastrar';

  @override
  String get videoEditorVideoTimelineSemanticLabel =>
      'Línea de tiempo de video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes m $seconds s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, seleccionado';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Cerrar selector de color';

  @override
  String get videoEditorPickColorTitle => 'Elegir color';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Confirmar color';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Elegir un color del video';

  @override
  String get videoEditorEyedropperHint =>
      'Tocá y arrastrá para elegir un color';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Dejar de elegir un color';

  @override
  String get videoEditorHueSemanticLabel => 'Tono';

  @override
  String get videoEditorLevelSemanticLabel => 'Nivel';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Tamaño del pincel';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Ajustes de animación';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animación';

  @override
  String get videoEditorDrawFrameModeLabel => 'Dibujar fotograma a fotograma';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Cada dibujo se ve un momento y después lo reemplaza el siguiente, como un libro animado.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Duración del fotograma';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Hasta el final';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Mostrar fotogramas anteriores';

  @override
  String get videoEditorDrawOnionSkinOff => 'Desactivado';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Fotograma $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Fotograma $current de $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Fotograma anterior';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Fotograma siguiente';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Cerrar detalles de la publicación';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Cerrar diálogo de ayuda';

  @override
  String get videoMetadataGotItButton => '¡Entendido!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Se alcanzó el límite de 64 KB. Elimina parte del contenido para continuar.';

  @override
  String get videoMetadataExpirationLabel => 'Expiración';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Seleccionar tiempo de expiración';

  @override
  String get videoMetadataScheduleLabel => 'Hora de publicación';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Elegir la hora de publicación';

  @override
  String get videoMetadataScheduleNow => 'Ahora';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Hoy a las $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Mañana a las $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Elegir fecha y hora';

  @override
  String get videoMetadataSchedulePickerTitle => '¿Cuándo querés que salga?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Dejá al menos $minutes minutos.',
      one: 'Dejá al menos $minutes minuto.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Eso es a más de $days días. Elegí algo más cerca.',
      one: 'Eso es a más de $days día. Elegí algo más cerca.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Programar';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Programa este video para $time';
  }

  @override
  String get videoAudienceLabel => 'Audiencia';

  @override
  String get videoAudienceEveryone => 'Todo el mundo';

  @override
  String get videoAudienceOnlyMe => 'Solo yo';

  @override
  String get videoAudienceLocalHelp =>
      'Se guarda en Borradores solo en este dispositivo. Elige «Todo el mundo» para publicar.';

  @override
  String get videoAudiencePrivateHelp =>
      'Sube el video, pero solo tú lo ves en Divine. Puedes hacerlo público más tarde.';

  @override
  String get privateVideoUploaded =>
      'Tu video está subido y solo tú lo ves. En tu perfil tiene un candado.';

  @override
  String get privateVideoHideTitle => '¿Hacer privado este video?';

  @override
  String get privateVideoHideMessage =>
      'Desaparece de los feeds, la búsqueda y tu perfil público en Divine. Los me gusta, comentarios y loops se conservan y vuelven si lo hacés público otra vez. Las copias fuera de Divine, o las que alguien guardó, pueden seguir en línea.';

  @override
  String get privateVideoHideConfirm => 'Hacer privado';

  @override
  String get privateVideoHidden =>
      'Ahora solo vos podés ver este video en Divine. En tu perfil aparece con un candado.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'El video ya está oculto en Divine, pero el archivo todavía se abre con el enlace directo.';

  @override
  String get privateVideoFileOpenTitle => 'El archivo del video sigue abierto';

  @override
  String get privateVideoFileOpenMessage =>
      'La publicación está oculta, pero el archivo todavía se puede ver con el enlace directo.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Puede que este video no esté oculto del todo';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Es posible que otras personas todavía lo vean o abran el archivo con el enlace directo. Si reintentar no funciona, espera unos minutos.';

  @override
  String get privateVideoChangeFailed =>
      'No se pudo cambiar quién puede ver este video. Probá de nuevo.';

  @override
  String get privateVideoLimitReached =>
      'Llegaste al límite de videos privados. Primero hacé público alguno.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine no tiene este video, así que no se puede ocultar. Si lo acabas de publicar, inténtalo de nuevo en unos minutos.';

  @override
  String get privateVideoShowTitle => '¿Hacer público este video?';

  @override
  String get privateVideoShowMessage =>
      'Todo el mundo puede verlo de nuevo, con sus me gusta, comentarios y loops. Puede tardar hasta 10 minutos en aparecer en todos lados.';

  @override
  String get privateVideoPostMessage =>
      'Se publicará ahora y todo el mundo podrá verlo.';

  @override
  String get privateVideoShowConfirm => 'Hacer público';

  @override
  String get privateVideoPublicAgain =>
      'Tu video es público otra vez. Puede tardar hasta 10 minutos en aparecer en todos lados.';

  @override
  String get privateVideoNotice => 'Solo vos podés ver este video en Divine.';

  @override
  String get privateVideoNotFound => 'Este no es uno de tus videos privados.';

  @override
  String get profilePrivateLabel => 'Privado';

  @override
  String get profilePrivateLoadFailed =>
      'No se pudieron cargar tus videos privados';

  @override
  String get videoMetadataTitleLabel => 'Título';

  @override
  String get videoMetadataDescriptionLabel => 'Descripción';

  @override
  String get videoMetadataTagsLabel => 'Etiquetas';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Eliminar etiqueta $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Advertencia de contenido';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Seleccionar advertencias de contenido';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Selecciona todo lo que aplique a tu contenido';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Se queda activado: tu video tiene un efecto parpadeante';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Se queda activado: tu video parpadea rápido';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Revisando si tu video tiene luces parpadeantes…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Se queda activado: no se pudo revisar si tu video parpadea';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Agregamos una advertencia de luces intermitentes';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Tu video parpadea lo bastante rápido como para afectar a personas sensibles a las luces intermitentes.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Permite que otros guarden y reutilicen el audio de este video.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Permitir que otras personas usen este video';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Pueden agregarlo a sus clips y publicarlo, con crédito para vos.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'La licencia de este sonido no permite reutilizarlo.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Tu video ya está publicado, pero el sonido no. Edita el video para compartirlo.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Colaboradores';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Agregar colaborador';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Seguidores mutuos';

  @override
  String get videoMetadataInspiredByLabel => 'Inspirado en';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'Establecer inspirado en';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'No se puede hacer referencia a este creador.';

  @override
  String get videoMetadataPostDetailsTitle => 'Detalles de la publicación';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Guardado en la biblioteca';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'No se pudo guardar';

  @override
  String get videoMetadataGoToLibraryButton => 'Ir a la biblioteca';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Botón guardar para más tarde';

  @override
  String get videoMetadataSavingVideoHint => 'Guardando video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Guardar video en borradores y $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Guardar video en borradores. Aún no hay video procesado, así que no se añade copia a $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Guardar para más tarde';

  @override
  String get videoMetadataPostSemanticLabel => 'Botón publicar';

  @override
  String get videoMetadataPublishVideoHint => 'Publicar video en el feed';

  @override
  String get videoMetadataPostingVideoHint => 'Preparando tu video';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Compartir también en mi feed';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Desactivado mantiene este video solo en el hilo de comentarios.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Completa el formulario para habilitar';

  @override
  String get videoMetadataPostButton => 'Publicar';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Abrir pantalla de vista previa de la publicación';

  @override
  String get videoMetadataShareTitle => 'Compartir';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Detalles del video';

  @override
  String get videoMetadataClassicDoneButton => 'Listo';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Reproducir vista previa';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Pausar vista previa';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Cerrar vista previa de video';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Eliminar';

  @override
  String get fullscreenFeedRemovedMessage => 'Video eliminado';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Aquí ya no queda nada que reproducir';

  @override
  String get settingsBadgesTitle => 'Insignias';

  @override
  String get settingsBadgesSubtitle =>
      'Aceptá premios y revisá el estado de las insignias que emitiste.';

  @override
  String get badgesTitle => 'Insignias';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Seguir comunidad';

  @override
  String get badgeSubscribedAction => 'Siguiendo comunidad';

  @override
  String get badgeAcceptedHoldersTitle => 'Personas de esta comunidad';

  @override
  String get badgeSubscriptionLoadError =>
      'No se pudieron cargar tus suscripciones a insignias. Inténtalo de nuevo.';

  @override
  String get badgesLoadError => 'No se pudieron cargar las insignias';

  @override
  String get badgesUpdateError => 'No se pudo actualizar la insignia';

  @override
  String get badgesAwardedEmptyTitle => 'Todavía no hay insignias otorgadas';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Cuando alguien te otorgue una insignia de Nostr, va a aparecer acá.';

  @override
  String get badgesStatusAccepted => 'Aceptada';

  @override
  String get badgesStatusNotAccepted => 'Sin aceptar';

  @override
  String get badgesActionRemove => 'Quitar';

  @override
  String get badgesActionAccept => 'Aceptar';

  @override
  String get badgesActionReject => 'Rechazar';

  @override
  String get badgesIssuedEmptyTitle => 'Todavía no emitiste ninguna insignia';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Las insignias que emitas van a mostrar el estado de aceptación acá.';

  @override
  String get badgesIssuedNoRecipients =>
      'No se encontraron destinatarios para este premio.';

  @override
  String get badgesRecipientAcceptedStatus => 'Aceptada por el destinatario';

  @override
  String get badgesRecipientWaitingStatus => 'Esperando al destinatario';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ocultas ($count)',
      one: 'Oculta (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Restaurar';

  @override
  String get badgesHiddenSnackbar => 'Insignia oculta';

  @override
  String get badgesHiddenSnackbarUndo => 'Deshacer';

  @override
  String get badgesTabAwarded => 'Recibidas';

  @override
  String get badgesTabCreated => 'Creadas';

  @override
  String get badgesTabIssued => 'Entregadas';

  @override
  String get badgesCreateAction => 'Nueva insignia';

  @override
  String get badgesCreatedEmptyTitle => 'Todavía no creaste ninguna';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Creá una y dásela a alguien que se la ganó.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entregada a $count personas',
      one: 'Entregada a 1 persona',
      zero: 'Sin entregar todavía',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Nueva insignia';

  @override
  String get badgeEditorEditTitle => 'Editar insignia';

  @override
  String get badgeEditorNameLabel => 'Nombre';

  @override
  String get badgeEditorNameHint => 'Roba escenas';

  @override
  String get badgeEditorIdentifierLabel => 'Identificador';

  @override
  String get badgeEditorIdentifierHelp =>
      'Es parte de la dirección de la insignia, así que queda fijo una vez creada.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Ya tenés una insignia con este identificador. Editá esa: publicar acá la reemplazaría.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Cada insignia necesita un identificador: escribí uno si el nombre no lo completó.';

  @override
  String get badgeEditorDescriptionLabel => 'Descripción';

  @override
  String get badgeEditorDescriptionHint =>
      'Para quien se roba el scroll con un solo loop.';

  @override
  String get badgeEditorArtworkLabel => 'Arte';

  @override
  String get badgeEditorArtworkAdd => 'Agregar arte';

  @override
  String get badgeEditorArtworkReplace => 'Reemplazar';

  @override
  String get badgeEditorArtworkError => 'No se pudo subir esa imagen';

  @override
  String get badgeEditorArtworkRequired => 'Toda insignia necesita un arte.';

  @override
  String get badgeEditorArtworkRemove => 'Quitar el arte';

  @override
  String get badgeEditorArtworkSheetTitle => 'Arte de la insignia';

  @override
  String get badgeDetailDeleteAction => 'Borrar insignia';

  @override
  String get badgeDetailDeleteTitle => '¿Borrar esta insignia?';

  @override
  String get badgeDetailDeleteBody =>
      'Esto les pide a los relés que saquen la insignia y todas las entregas que hiciste. Los relés pueden negarse, y quien la fijó la mantiene en su perfil hasta que la saque.';

  @override
  String get badgeDetailDeleteConfirm => 'Borrar';

  @override
  String get badgeEditorSaveAction => 'Publicar insignia';

  @override
  String get badgeEditorSaveError => 'No se pudo publicar la insignia';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays no respondieron, así que publicar podría reemplazar una insignia que no podemos ver. No se publicó nada. Probá de nuevo o quitá esos relays.',
      many:
          '$relays no respondieron, así que publicar podría reemplazar una insignia que no podemos ver. No se publicó nada. Probá de nuevo o quitá esos relays.',
      one:
          '$relays no respondió, así que publicar podría reemplazar una insignia que no podemos ver. No se publicó nada. Probá de nuevo o quitá ese relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'El relay de Divine no respondió, así que publicar podría reemplazar una insignia que no podemos ver. No se publicó nada. Probá de nuevo en un momento.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'No pudimos contactar a ninguno de tus relays, así que no se publicó nada. Revisá tu conexión y probá de nuevo.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Esta insignia ya no está en tus relays, así que no hay nada que actualizar. Puede que se haya borrado en otra app.';

  @override
  String get relaysManageAction => 'Gestionar relays';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays no respondieron, así que no se cambió nada. Probá de nuevo o quitá esos relays.',
      many:
          '$relays no respondieron, así que no se cambió nada. Probá de nuevo o quitá esos relays.',
      one:
          '$relays no respondió, así que no se cambió nada. Probá de nuevo o quitá ese relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'El relay de Divine no respondió, así que no se cambió nada. Probá de nuevo en un momento.';

  @override
  String get relaysUnreachableNothingChanged =>
      'No pudimos contactar a ninguno de tus relays, así que no se cambió nada. Revisá tu conexión y probá de nuevo.';

  @override
  String get badgeEditorLoadError => 'No se pudo cargar esta insignia';

  @override
  String get badgeDetailTitle => 'Insignia';

  @override
  String get badgeDetailMadeBy => 'Creada por';

  @override
  String get badgeDetailWatchSeriesAction =>
      'Ver la serie de momentos destacados';

  @override
  String get badgeDetailRecipientsTitle => 'Entregada a';

  @override
  String get badgeDetailNoRecipients => 'Todavía no la tiene nadie.';

  @override
  String get badgeDetailAwardAction => 'Entregar esta insignia';

  @override
  String get badgeDetailEditAction => 'Editar insignia';

  @override
  String get badgeDetailShareAction => 'Compartir';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Mirá esta insignia en Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Quitar la insignia';

  @override
  String get badgeDetailRevokeTitle => '¿Quitarle esta insignia?';

  @override
  String get badgeDetailRevokeBody =>
      'Esto les pide a los relés que saquen la entrega que le hiciste a esta persona. Los relés pueden negarse, y si ya fijó la insignia, la mantiene en su perfil hasta que la saque. En cualquier caso, no se le avisa.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Esto les pide a los relés que saquen la entrega que te hiciste a vos mismo, y quita la insignia de tu perfil. Si los relés se niegan a borrarla, no cambia nada.';

  @override
  String get badgeDetailRevokeConfirm => 'Quitar';

  @override
  String get badgeDetailRevokeSuccess => 'Insignia retirada';

  @override
  String get badgeDetailBlockClaimantsAction =>
      'Bloquear a quienes llevan la insignia';

  @override
  String get badgeDetailBlockClaimantsTitle =>
      'Bloquear a quienes llevan la insignia';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'No pudimos cargar a quienes llevan esta insignia';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Ahora mismo nadie lleva esta insignia';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'No encontramos a nadie a quien bloquear ahora mismo.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Bloquear $count cuentas?',
      one: '¿Bloquear 1 cuenta?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Esto bloquea las $count cuentas que llevan esta insignia ahora mismo. Sus publicaciones no van a aparecer en tus feeds y no les vamos a avisar.',
      one: 'Esto bloquea la cuenta que lleva esta insignia ahora mismo. Sus publicaciones no van a aparecer en tus feeds y no le vamos a avisar.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloquear $count cuentas',
      one: 'Bloquear 1 cuenta',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle =>
      'Bloquear a quienes lleven la insignia en el futuro';

  @override
  String get badgeAutoBlockHelp =>
      'Este dispositivo busca nuevas aceptaciones cuando volvés. Los bloqueos se sincronizan entre dispositivos. Desactivar esta opción en Seguridad conserva los bloqueos actuales.';

  @override
  String get badgeAutoBlockEnabled =>
      'El bloqueo automático está activado para esta insignia.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Cuentas con la insignia bloqueadas';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'No pudimos bloquear a quienes llevan la insignia';

  @override
  String get badgeDetailLoadError => 'No se pudo cargar esta insignia';

  @override
  String get badgeDetailMissing =>
      'No encontramos esta insignia en ningún relé.';

  @override
  String get badgeDetailActionError => 'Eso no salió';

  @override
  String get badgeAwardTitle => 'Entregar insignia';

  @override
  String get badgeAwardPickAction => 'Elegir personas';

  @override
  String get badgeAwardManualLabel => 'O pegá claves';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Elegí al menos a una persona.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entregar a $count personas',
      one: 'Entregar a 1 persona',
      zero: 'Entregar insignia',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Entregar';

  @override
  String get badgeAwardToProfileAwarded => 'Entregada';

  @override
  String get badgeAwardToProfileSuccess => 'Insignia entregada';

  @override
  String get profileBadgeAwardedBy => 'Entregada por';

  @override
  String get profileBadgeRecipients => 'Destinatarios';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count más';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Insignia $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Insignia';

  @override
  String get profileBadgeFooterBody =>
      'Las insignias son pequeños premios que cualquiera puede crear en Nostr. Regalale una a un amigo, a un creador o a alguien que te alegró el día.';

  @override
  String get profileBadgeFooterLink => 'Crea tu propia insignia';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Guía para familias';

  @override
  String get minorAccountReviewWelcomeTitle =>
      '¿Todavía no tienes 16? No pasa nada.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Nos falta un paso más';

  @override
  String get minorAccountReviewModerationBody =>
      'Nos pidieron mirar esta cuenta con más detalle porque podría ser de alguien menor de 16 años. Este proceso mantiene privados los siguientes pasos y te señala el camino adecuado para tu edad.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Las reglas no son iguales en todas partes';

  @override
  String get minorAccountReviewRulesBody =>
      'Cada país y región trata de forma distinta el uso de redes sociales por parte de adolescentes. Por eso pedimos a las familias que vayan despacio, comprueben los datos y elijan juntas el siguiente paso.';

  @override
  String get minorAccountReviewApproachTitle => 'Cómo lo ve Divine';

  @override
  String get minorAccountReviewApproachBody =>
      'Creemos que los hábitos digitales sanos vienen de parar, reflexionar y llevar la atención hacia cosas mejores, no de espiar a los hijos ni de convertir a los padres en vigilantes. La investigación también lo respalda.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Más para familias';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Lee la política de Divine para menores';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Visita la guía de Divine para familias: consejos prácticos, herramientas de conversación y recursos para que los adolescentes usen las redes con más seguridad.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Ver guías y consejos para familias';

  @override
  String get minorAccountReviewFooter =>
      'Si tienes 16 años o más y llegaste aquí por error, escribe al soporte de Divine para que lo revise una persona de verdad.';

  @override
  String get minorAccountReviewTitle => 'Revisión de la cuenta';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Comprobando el estado de la cuenta...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Espera mientras confirmamos el estado actual de la revisión de esta cuenta.';

  @override
  String get minorAccountReviewDefaultTitle => 'Hace falta revisar la cuenta';

  @override
  String get minorAccountReviewDefaultBody =>
      'Tenemos que revisar esta cuenta antes de que pueda usar Divine con normalidad.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ID del caso: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ID del caso';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Qué está limitado ahora mismo';

  @override
  String get minorAccountReviewRestrictionPosting => 'Publicar está en pausa';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Comentarios, me gusta, reposts y seguimientos están en pausa';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Empezar o responder mensajes normales está en pausa';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'El soporte y tu mensaje de moderación siguen disponibles';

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
      'Abrir el mensaje de moderación';

  @override
  String get minorAccountReviewOpenReviewPage => 'Abrir la página de revisión';

  @override
  String get minorAccountReviewCheckAgain => 'Comprobar otra vez';

  @override
  String get minorAccountReviewLogOut => 'Cerrar sesión';

  @override
  String get minorAccountReviewNextStepTitle => 'Siguiente paso';

  @override
  String get minorAccountReviewNextStepBody =>
      'Abre el centro de soporte o tu mensaje de moderación si necesitas ayuda con esta revisión.';

  @override
  String get minorAccountReviewInProgressTitle => 'Revisión en curso';

  @override
  String get minorAccountReviewInProgressBody =>
      'Por ahora tenemos lo que necesitamos. Nuestro equipo está revisando este caso antes de devolver el acceso normal a la cuenta.';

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
  String get minorAccountReviewUnder13Title => 'Cuentas de menores de 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Si esta cuenta es de alguien menor de 13 años, un padre, madre o tutor tiene que escribir a $supportEmail e incluir el ID del caso.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Todavía no podemos darte una cuenta';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine no está hecho para menores de 13 años, y las reglas de redes sociales de todo el mundo nos atan las manos.\n\nEn internet muchas cosas te empujan a mentir para conseguir lo que quieres, y eso lo detestamos. Es la lección equivocada para la vida, y aquí no te la vamos a enseñar.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Lo que puede hacer tu familia en su lugar';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Un padre, madre o tutor puede llevar la cuenta y publicar, y tú puedes salir en los videos con ellos sin problema. Queremos que las familias disfruten Divine de la forma que les funcione.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Cuando cumplas 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Según las reglas de donde vives, quizá puedas volver y pedir tu propia cuenta. En ese caso, si tienes entre 13 y 15 años, necesitarás el permiso de un padre, madre o tutor.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Por qué no te vamos a decir que simplemente vuelvas atrás';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Gran parte de internet está armada para premiar a la gente por decir lo que sea que les permita pasar la barrera. No nos parece bien. Sí, podrías volver atrás y decir que tenés más edad de la que tenés, pero eso no sería honesto, y no te vamos a enseñar a mentir para conseguir lo que querés.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Estamos tratando de ayudar a los jóvenes a usar Divine de maneras que sean saludables y positivas para ellos y para quienes los rodean. También tenemos que cumplir leyes que son distintas en cada lugar. Así que, si sos menor de 13, la respuesta es que hoy no podés tener tu propia cuenta.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Instrucciones de soporte para familias';

  @override
  String get minorAccountReviewErrorTitle =>
      'No pudimos cargar el estado de revisión de tu cuenta.';

  @override
  String get minorAccountReviewErrorBody => 'Inténtalo de nuevo en un momento.';

  @override
  String get minorAccountReviewTryAgain => 'Inténtalo de nuevo';

  @override
  String get minorAccountReviewBackToReview =>
      'Volver a la revisión de la cuenta';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Soporte para familias';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Un padre, madre o tutor tiene que contactar con Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Para las cuentas que probablemente sean de menores de 13 años, el siguiente paso es que un padre, madre o tutor escriba un correo.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Correo de soporte';

  @override
  String get minorAccountReviewCopySupportEmail =>
      'Copiar el correo de soporte';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'Correo de soporte copiado';

  @override
  String get minorAccountReviewCopyCaseId => 'Copiar el ID del caso';

  @override
  String get minorAccountReviewCaseIdCopied => 'ID del caso copiado';

  @override
  String get minorAccountReviewUnavailable => 'No disponible';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Pide al padre, madre o tutor que incluya el ID del caso y explique que contacta con Divine por esta revisión de cuenta.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Revisión de cuenta de menor de 13 para el caso $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Hola, soporte de Divine:\n\nsoy el padre, madre o tutor de un menor de 13 años y escribo por el caso de revisión de cuenta $caseId.\n\nGracias.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulación de revisión de cuenta de menor';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Estado actual';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Restringida ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Activa';

  @override
  String get devOptionsMinorReviewStateLoading => 'Cargando...';

  @override
  String get devOptionsMinorReviewStateError => 'Error al cargar el estado';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Borrar la anulación de la simulación';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Volver a usar el backend o el estado activo por defecto';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Simular caso de revisión 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Cuenta restringida con vía de contacto del tutor';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simular caso de soporte de menor de 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Cuenta restringida con instrucciones solo por correo del tutor';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulación de revisión de cuenta de menor borrada';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Caso simulado de soporte de menor de 13 activado';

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
      'Simulación de menor protegido';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Estado actual';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Menor protegido (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'No protegido';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Cargando…';

  @override
  String get devOptionsProtectedMinorStateError => 'Error al leer el estado';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Sin anulación (estado real de la cuenta)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Anulación: protegido forzado';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Anulación: no protegido forzado';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simular menor protegido (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Fuerza el estado de menor protegido para probar las protecciones #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simular persona adulta';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Fuerza no protegido (un no explícito, distinto de no tener anulación)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Borrar la anulación';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Volver al estado real de la cuenta que da Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Estado de menor protegido forzado';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Estado de menor protegido desactivado';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Anulación de menor protegido borrada';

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
  String get commentsRecordVideoButtonLabel => 'Grabar comentario en video';

  @override
  String get commentsOpenVideoLabel => 'Abrir comentario en video';

  @override
  String get commentsMuteVideoReplyLabel => 'Silenciar respuesta en video';

  @override
  String get commentsUnmuteVideoReplyLabel =>
      'Activar sonido de la respuesta en video';

  @override
  String get commentsOpenReplyParentLabel =>
      'Abrir el video al que responde esto';

  @override
  String get commentsReplyParentSectionTitle => 'En respuesta a';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Responder a $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Responder al video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Cuenta $platform verificada: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Cuentas verificadas';

  @override
  String get profileEditGetVerifiedCta => 'Verifícate';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Conecta tus redes sociales para que sepan que eres tú.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Visitar el sitio web: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'No se pudo abrir el sitio web';

  @override
  String get videoMetadataEditCoverTitle => 'Editar portada';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Descartar cambios de portada';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Usar el fotograma seleccionado como portada del vídeo';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Desliza el video para seleccionar el fotograma de portada';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episodio $number de $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Cortar aquí';

  @override
  String get videoEditorSeriesRemoveCut => 'Quitar corte';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Corte entre el episodio $first y el episodio $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Serie 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Un minuto, en episodios';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Los videos de Divine duran hasta 6,3 segundos, así que tu minuto se corta en episodios que se publican en orden como una serie. ¿Preferís otros cortes? Movelos o agregá más en el editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Buscar o añadir etiquetas';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Añade etiquetas para que otros descubran tu vídeo';

  @override
  String get videoMetadataTagsPickerNoResults => 'Sin etiquetas coincidentes';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Los hashtags pueden tener hasta $max caracteres.',
      many: 'Los hashtags pueden tener hasta $max de caracteres.',
      one: 'Los hashtags pueden tener hasta $max carácter.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Puedes añadir hasta $max hashtags.',
      many: 'Puedes añadir hasta $max de hashtags.',
      one: 'Puedes añadir hasta $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Puedes añadir hasta $max hashtags.',
      many: 'Puedes añadir hasta $max de hashtags.',
      one: 'Puedes añadir hasta $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quitá $count para hacer lugar.',
      many: 'Quitá $count para hacer lugar.',
      one: 'Quitá uno para hacer lugar.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count de $max caracteres',
      many: '$count de $max de caracteres',
      one: '$count de $max carácter',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Añadir «#$tag»';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, de un sticker de tu video';
  }

  @override
  String get authUnder16Prefix => '¿Todavía no tenés 16? No hay problema. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Por esto';

  @override
  String get generalSettingsHoldToRecord => 'Mantener para grabar';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'La grabación empieza al mantener pulsado y se detiene al soltar';

  @override
  String get settingsBackUpRecordings => 'Respaldar grabaciones en tu galería';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Guarda una copia de cada grabación nueva en tu galería. Otras apps y los respaldos de fotos en la nube pueden verla ahí.';

  @override
  String get settingsMirrorFrontCamera => 'Espejar cámara frontal';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Guarda los clips de la cámara frontal tal como se ven en la vista previa. El texto en la toma se lee al revés.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos publicados en tu perfil',
      one: 'Video publicado en tu perfil',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Enviar mensaje';

  @override
  String get emojiPickerSearchHint => 'Buscar';

  @override
  String get emojiCategoryRecent => 'Recientes';

  @override
  String get emojiCategorySmileys => 'Emoticonos y personas';

  @override
  String get emojiCategoryAnimals => 'Animales y naturaleza';

  @override
  String get emojiCategoryFood => 'Comida y bebida';

  @override
  String get emojiCategoryActivities => 'Actividades';

  @override
  String get emojiCategoryTravel => 'Viajes y lugares';

  @override
  String get emojiCategoryObjects => 'Objetos';

  @override
  String get emojiCategorySymbols => 'Símbolos';

  @override
  String get emojiCategoryFlags => 'Banderas';

  @override
  String get videoEditorMarkerLabel => 'Marcador';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Añadir marcador a la línea de tiempo';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Quitar marcador de la línea de tiempo';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Quitar marcador en la posición de reproducción';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => '¿Eliminar marcador?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Esto quita el marcador de la línea de tiempo. Tu edición permanece intacta.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Silenciar o activar todas las pistas';

  @override
  String get videoEditorSplitFailed =>
      'Error al dividir. Por favor, inténtalo de nuevo.';

  @override
  String get videoEditEditSubtitles => 'Editar subtítulos';

  @override
  String get subtitleEditorTitle => 'Editar subtítulos';

  @override
  String get subtitleEditorSave => 'Guardar';

  @override
  String get subtitleEditorProcessing =>
      'Los subtítulos todavía se están generando. Volvé en un momento.';

  @override
  String get subtitleEditorNoSpeech =>
      'No se detectó habla en este video, así que no hay nada para subtitular.';

  @override
  String get subtitleEditorWriteOwn => 'Escribilos vos';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Este video ya tiene subtítulos. Si escribís unos nuevos, al guardar se reemplazan los anteriores.';

  @override
  String get subtitleEditorAddCue => 'Agregar una línea';

  @override
  String get subtitleEditorRemoveCue => 'Quitar esta línea';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Ahora mismo el vídeo no se puede reproducir, pero aún puedes corregir los subtítulos.';

  @override
  String get subtitleEditorPlayPreview => 'Reproducir el vídeo';

  @override
  String get subtitleEditorPausePreview => 'Pausar el vídeo';

  @override
  String get subtitleEditorInvalidHint =>
      'Cada línea necesita texto y un fin posterior a su inicio.';

  @override
  String get subtitleEditorLoadError =>
      'No se pudieron cargar los subtítulos. Intentá de nuevo.';

  @override
  String get subtitleEditorSaveSuccess => 'Subtítulos actualizados';

  @override
  String get subtitleEditorSaveError =>
      'No se pudieron guardar los subtítulos. Intentá de nuevo.';

  @override
  String get subtitleEditorRetry => 'Reintentar';

  @override
  String get subtitleEditorCueHint => 'Texto del subtítulo';

  @override
  String get imageCropEditorRotateLabel => 'Girar';

  @override
  String get imageCropEditorFlipLabel => 'Voltear';

  @override
  String get imageCropEditorResetLabel => 'Restablecer';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Cancelar recorte';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Aplicar recorte';

  @override
  String get imageCropEditorProcessing => 'Aplicando recorte…';

  @override
  String get backgroundUploadNotificationTitle => 'Subiendo video';

  @override
  String get monetizationSettingsTitle => 'Apoyo a creadores';

  @override
  String get monetizationSettingsSubtitle =>
      'Añade enlaces de propina y suscripción';

  @override
  String get monetizationSettingsIntroTitle => 'Solo enlaces externos';

  @override
  String get monetizationSettingsIntroBody =>
      'Añade destinos que controles tú. Divine nunca gestiona el pago ni desbloquea contenido en la app con estos enlaces.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enlaces activos en tu perfil',
      one: '1 enlace activo en tu perfil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Enviar una propina';

  @override
  String get monetizationSettingsSubscriptionSection => 'Suscribirse / apoyar';

  @override
  String get monetizationSettingsSave => 'Guardar los enlaces de apoyo';

  @override
  String get monetizationSettingsSaving => 'Guardando...';

  @override
  String get monetizationSettingsSaved => 'Enlaces de apoyo actualizados';

  @override
  String get monetizationSettingsSaveFailed =>
      'No se pudieron guardar los enlaces de apoyo. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Añade un identificador o una URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Ese enlace no tiene buena pinta.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Usa un enlace de este servicio.';

  @override
  String get monetizationSettingsHintCashApp =>
      '\$cashtag o enlace de cash.app';

  @override
  String get monetizationSettingsHintPayPal =>
      'Identificador o enlace de PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Identificador o enlace de Venmo';

  @override
  String get monetizationSettingsHintPatreon =>
      'Identificador o enlace de Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Dominio o enlace de Substack';

  @override
  String get monetizationSettingsHintMedium =>
      'Identificador o enlace de Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Identificador o enlace de Open Collective';

  @override
  String get profileSupportSheetTitle => 'Apoyar a este creador';

  @override
  String get profileSupportSheetBody =>
      'Estos enlaces se abren fuera de Divine. Nada de esto desbloquea contenido en la app.';

  @override
  String get profileSupportTipSection => 'Enviar una propina';

  @override
  String get profileSupportSubscriptionSection => 'Suscribirse / apoyar';

  @override
  String get profileSupportButtonLabel => 'Apoyar';

  @override
  String get monetizationTipsSettingsTitle => 'Propinas';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Añade enlaces opcionales de propina';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Solo propinas opcionales';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Las propinas son regalos opcionales entre personas. No desbloquean contenido, suscripciones, funciones, posición, visibilidad ni acceso en Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enlaces de propina activos en tu perfil',
      one: '1 enlace de propina activo en tu perfil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Guardar los enlaces de propina';

  @override
  String get monetizationTipsSettingsSaved => 'Enlaces de propina actualizados';

  @override
  String get profileTipButtonLabel => 'Propina';

  @override
  String get profileTipSheetTitle => 'Dar propina a este creador';

  @override
  String get profileTipSheetBody =>
      'Los enlaces de propina se abren fuera de Divine. Son opcionales y no desbloquean contenido, suscripciones, funciones ni acceso en Divine.';

  @override
  String get settingsStorageTitle => 'Almacenamiento';

  @override
  String get settingsStorageUsedByDivine => 'Usado por Divine';

  @override
  String get settingsStorageCacheLegend => 'Caché';

  @override
  String get settingsStorageOtherLegend => 'Otras apps y sistema';

  @override
  String get settingsStorageFreeLegend => 'Espacio libre';

  @override
  String get settingsStorageFreeUpSpace => 'Liberar espacio';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Liberar $size';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Tus clips y borradores se mantienen.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '¿Liberar $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Se borrarán los videos en caché, las miniaturas y los archivos que ya no usa ningún clip ni borrador. Tus clips y borradores se mantienen.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Liberar';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Espacio liberado: $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Caché de videos';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Los videos que ves se guardan un tiempo para que empiecen al instante la próxima vez.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automático, hasta $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Hasta $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Solucionar problemas';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Revisa tus clips o restablece los datos de la app';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips no se pueden reproducir',
      many: '$count clips no se pueden reproducir',
      one: '$count clip no se puede reproducir',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Falta el archivo de video. Toca para quitarlo.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips eliminados',
      many: '$count clips eliminados',
      one: '$count clip eliminado',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Todavía ocupan $size. Tocá para vaciar la papelera.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Incluye clips de tus otras cuentas en este dispositivo.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grabaciones no están en tu biblioteca',
      many: '$count grabaciones no están en tu biblioteca',
      one: '$count grabación no está en tu biblioteca',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size en uso. Tocá para eliminar.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count grabaciones?',
      many: '¿Eliminar $count grabaciones?',
      one: '¿Eliminar $count grabación?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ningún clip ni borrador usa estas grabaciones, pero siguen siendo tus videos. Eliminarlas libera $size. No se puede deshacer.',
      many:
          'Ningún clip ni borrador usa estas grabaciones, pero siguen siendo tus videos. Eliminarlas libera $size. No se puede deshacer.',
      one:
          'Ningún clip ni borrador usa esta grabación, pero sigue siendo tu video. Eliminarla libera $size. No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Grabaciones eliminadas';

  @override
  String get settingsStorageChecking => 'Comprobando…';

  @override
  String get settingsStorageMeasuring => 'Calculando…';

  @override
  String get settingsStorageContentSectionTitle => 'Tus clips y borradores';

  @override
  String get settingsStorageLibraryDescription =>
      'Busca clips dañados cuyo archivo de video falta.';

  @override
  String get settingsStorageScanButton => 'Comprobar biblioteca';

  @override
  String get settingsStorageLibraryHealthy => 'No se encontraron clips dañados';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Clips dañados eliminados';

  @override
  String get settingsStorageError => 'Algo salió mal';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Caché máxima de videos';

  @override
  String get settingsStorageAutoCacheTitle =>
      'Ajustar el tamaño automáticamente';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Se achica a medida que tu teléfono se llena para ayudar a mantener espacio libre.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Usando hasta $size para videos';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Más chico de lo normal porque a tu teléfono le queda poco espacio';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count videos';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      '¿Eliminar clips dañados?';

  @override
  String get settingsStorageRepairDescription =>
      'Si la app se cierra o se comporta raro, restablecer sus datos locales suele arreglarlo. Tus clips y borradores se quedan.';

  @override
  String get settingsStorageRepairButton => 'Restablecer datos de la app';

  @override
  String get settingsStorageRepairConfirmTitle =>
      '¿Restablecer datos de la app?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Esto borra los datos del feed en caché y los archivos temporales. Tus clips, borradores, ajustes y sesión se quedan, pero tendrás que reiniciar la app después.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Se borrarán $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Restablecer';

  @override
  String get settingsStorageRepairInProgress => 'Restableciendo…';

  @override
  String get settingsStorageRepairSuccess =>
      'Listo: reinicia la app para terminar.';

  @override
  String get settingsStorageRepairFailure =>
      'No se pudo restablecer todo. Inténtalo de nuevo tras reiniciar.';

  @override
  String get nostrSettingsSignatureVerification => 'Verificación de firma';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Elige cuándo Divine comprueba las firmas de eventos de los relays. Los ID de evento siempre se validan primero.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Todos los relays';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Lo más seguro. Verifica la firma de cada evento de relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relays no confiables';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Omite las comprobaciones de relays que ya estén en tu conjunto configurado.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Relays que no son de Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Confía en los relays de Divine y verifica el resto.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Comparte tus videos en otras plataformas';

  @override
  String get crosspostingSignInRequired =>
      'Inicia sesión con Divine para gestionar el crossposting';

  @override
  String get crosspostingLoadFailed =>
      'No se pudieron cargar tus ajustes de crossposting';

  @override
  String get crosspostingNoPlatforms =>
      'Ahora mismo no hay plataformas de crossposting disponibles';

  @override
  String get crosspostingRetry => 'Reintentar';

  @override
  String get crosspostingNotConnected => 'Sin conexión';

  @override
  String get crosspostingConnected => 'Conectado';

  @override
  String get crosspostingNeedsReconnect => 'Necesita reconectarse';

  @override
  String get crosspostingConnect => 'Conectar';

  @override
  String get crosspostingReconnect => 'Reconectar';

  @override
  String get crosspostingDisconnect => 'Desconectar';

  @override
  String get crosspostingModeOff => 'Desactivado';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle => 'Eliges tú en cada video';

  @override
  String get crosspostingModeAutomatic => 'Automático';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Los videos futuros se publican solos — solo los que publiques después de activar esto';

  @override
  String get crosspostingNotConnectedError =>
      'Conecta esta plataforma primero para cambiar cómo publica.';

  @override
  String get crosspostingGenericError => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'La página de inicio de sesión nunca respondió. Si terminaste de conectar ahí, actualiza — puede que tu cuenta ya esté vinculada.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform conectado';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'No se pudo conectar $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'La conexión se canceló en $platform';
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
      'Si apoyás a Divine, desbloqueás más packs de stickers para videos y chats.';

  @override
  String get supporterJoinLabel => 'Hacete supporter';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name es $badge';
  }

  @override
  String get supporterLightboxBadge => 'Supporter de Divine';

  @override
  String get supporterLightboxBody =>
      'Apoya a la app independiente por un internet más abierto y creativo.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Ayuda a que Divine siga independiente';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Impulsa funciones nuevas y geniales';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Da vida a una comunidad más creativa';

  @override
  String get supporterLightboxMaybeLater => 'Quizás más tarde';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Supporters de Divine';

  @override
  String get supporterTileSubtitle =>
      'Apoyá Divine con una suscripción opcional.';

  @override
  String get supporterHeroTitle => 'Mantené Divine en marcha';

  @override
  String get supporterActiveBadge =>
      'Sos supporter de Divine. Gracias por mantener esto en marcha.';

  @override
  String get supporterPreparingCheckout => 'Preparando el pago…';

  @override
  String get supporterPurchasePending =>
      'Tu compra está pendiente de aprobación.';

  @override
  String get supporterPurchaseConfirming => 'Confirmando tu apoyo…';

  @override
  String get supporterStoreChecking => 'Revisando la tienda…';

  @override
  String get supporterUnavailable =>
      'Las suscripciones de supporter no están disponibles acá por ahora.';

  @override
  String get supporterStoreNotInThisBuild =>
      'En esta versión de Divine, las membresías van por Google Play o la App Store. Ya vienen otras formas de apoyar a Divine.';

  @override
  String get supporterPricePerMonth => 'por mes';

  @override
  String get supporterPricePerYear => 'por año';

  @override
  String supporterSavePercent(String percent) {
    return 'Ahorrá $percent';
  }

  @override
  String get supporterRestorePurchases => 'Restaurar compras';

  @override
  String get supporterTermsOfUse => 'Términos de uso';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Los planes se renuevan automáticamente al precio indicado hasta que los canceles. Cancelá cuando quieras desde la configuración de suscripciones de App Store, al menos 24 horas antes de la próxima renovación.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Los planes se renuevan automáticamente al precio indicado hasta que los canceles. Cancelá cuando quieras desde la configuración de suscripciones de Google Play, al menos 24 horas antes de la próxima renovación.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'La suscripción de Supporter incluye la confirmación de Divine. Cuando te suscribas como Supporter, cancelá la suscripción aparte a la confirmación de Divine en la configuración de App Store para que no te cobren las dos.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'La suscripción de Supporter incluye la confirmación de Divine. Cuando te suscribas como Supporter, cancelá la suscripción aparte a la confirmación de Divine en la configuración de Google Play para que no te cobren las dos.';

  @override
  String get supporterDismissError => 'Descartar error';

  @override
  String get supporterErrorStoreUnavailable =>
      'La tienda no está disponible en este dispositivo.';

  @override
  String get supporterErrorPurchaseFailed =>
      'La compra no se completó. No se te cobró nada.';

  @override
  String get supporterErrorOfferChanged =>
      'El precio o la oferta cambió antes de que pagaras. No se te cobró nada. Revisá los planes e intentá de nuevo.';

  @override
  String get supporterErrorPurchasePending =>
      'Tu compra está pendiente de aprobación.';

  @override
  String get supporterErrorRestoreFailed =>
      'No se encontró ninguna suscripción de supporter para restaurar.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Esta compra pertenece a otra cuenta de Divine.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine no pudo confirmar tu estado de supporter ahora mismo.';

  @override
  String get supporterErrorUnknown => 'Algo salió mal. Intentá de nuevo.';

  @override
  String get profileNotifyBellOff => 'Avisarme de nuevos vines';

  @override
  String get profileNotifyBellOn => 'Dejar de avisarme de nuevos vines';

  @override
  String get profileNotifyUpdateFailed => 'No se pudo guardar. ¿Reintentar?';

  @override
  String get savedSoundYourLabel => 'Tu etiqueta';

  @override
  String get savedSoundAddHashtags => 'Añadir hashtags';

  @override
  String get savedSoundDeviceOnly => 'Guardado en este dispositivo';

  @override
  String get savedSoundDetailsRetry =>
      'No se pudieron guardar esos datos. Toca para reintentar.';

  @override
  String get savedSoundFallbackTitle => 'Sonido guardado';

  @override
  String get savedSoundPreviewAction => 'Escuchar el sonido';

  @override
  String get savedSoundEditAction => 'Editar los datos del sonido';

  @override
  String get savedSoundRemoveAction => 'Quitar el sonido guardado';

  @override
  String get savedSoundOpenAction => 'Abrir el sonido';

  @override
  String get savedSoundReuseUnavailable =>
      'Ya no se puede usar en videos nuevos';

  @override
  String get savedSoundClearHashtagFilter => 'Borrar el filtro de hashtags';

  @override
  String get soundAllowRemix =>
      'Permitir que otras personas remezclen este sonido';

  @override
  String get soundReuseUnavailable =>
      'Este sonido no se puede remezclar ahora mismo.';

  @override
  String get soundPublicCredit => 'Crédito público del sonido';

  @override
  String get soundCreditRequired =>
      'Añade el crédito público del sonido antes de publicar.';

  @override
  String get soundSharedAs => 'Compartido como';

  @override
  String get soundOwnWork => 'Este sonido lo hice yo';

  @override
  String soundCreatorBy(String creator) {
    return 'De $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Compartido por $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Se permite remezclar';

  @override
  String get soundCreditOnly => 'Solo crédito';

  @override
  String get soundCreditTitleLabel => 'Título del sonido';

  @override
  String get soundCreditCreatorLabel => 'Creador';

  @override
  String get soundCreditSourceUrlLabel => 'URL de origen';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtags públicos';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Cancelar selección de etiquetas';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Aplicar etiquetas seleccionadas';

  @override
  String get userPickerCancelSemanticLabel => 'Cancelar selección de usuarios';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Confirmar usuarios seleccionados';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Borrar selección de usuarios';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Cancelar selección de advertencias de contenido';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Aplicar advertencias de contenido seleccionadas';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Cerrar el editor de vídeo';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Continuar a los detalles de la publicación';

  @override
  String get videoEditorWatermarkLabel => 'Marca de agua';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Descartar cambios en $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Aplicar cambios en $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Eliminar audio';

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
  String get verifyTitle => 'Cuentas verificadas';

  @override
  String get verifySignedOutMessage =>
      'Iniciá sesión para vincular tus cuentas.';

  @override
  String get verifyIntro =>
      'Vinculá las cuentas que ya tenés, así saben que sos vos.';

  @override
  String get verifyLoadFailed => 'No se pudieron cargar tus vínculos.';

  @override
  String get verifyRetry => 'Reintentar';

  @override
  String get verifyLinkedSectionTitle => 'Vinculadas';

  @override
  String get verifyVerifierUnreachable =>
      'No pudimos contactar al verificador, así que aparecen sin comprobar.';

  @override
  String get verifyAddSectionTitle => 'Agregar una cuenta';

  @override
  String get verifyAllPlatformsLinked => 'Ya vinculaste todo lo que admitimos.';

  @override
  String get verifyStatusVerified => 'Verificada';

  @override
  String get verifyStatusUnverified => 'Sin verificar';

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
      'Obtené una marca de confirmación en tu perfil que muestra tus cuentas vinculadas. Vinculá tus cuentas al iniciar sesión en ellas.';

  @override
  String get verifyConfirmationIncludedTitle => 'Qué incluye';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Marca de confirmación en tu perfil';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Vinculá cuentas al iniciar sesión';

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
  String get verifyGetConfirmation => 'Obtené la confirmación de Divine';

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
    return 'Desvincular la cuenta de $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '¿Desvincular $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity deja de aparecer en tu perfil. Podés vincularla de nuevo más adelante, pero vas a tener que iniciar sesión o publicar una prueba nueva.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Desvincular';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Vincular tu cuenta de $platform';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Un toque';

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
    return 'Iniciá sesión en $platform y nosotros hacemos el resto. No se publica nada.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Continuar con $platform';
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
  String get verifyConnectProofTitle => 'O publicá una prueba';

  @override
  String get verifyConnectProofExplainer =>
      'Publicá tu npub en tu cuenta y después pegá el enlace a esa publicación.';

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
  String get verifyNpubLabel => 'Tu npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Copiar tu npub';

  @override
  String get verifyNpubCopied => 'npub copiado';

  @override
  String get verifyIdentityLabel => 'Nombre de la cuenta';

  @override
  String get verifyProofLabel => 'Enlace a tu publicación';

  @override
  String get verifyConnectProofCta => 'Comprobar y vincular';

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
      'No pudimos contactar al verificador. Probá de nuevo en un momento.';

  @override
  String get verifyErrorOauthFailed => 'No salió. Probá otra vez.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Escribí tu handle primero.';

  @override
  String get verifyErrorPublishFailed =>
      'Verificada, pero ningún relay aceptó la actualización. Probá de nuevo.';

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
      'El inicio de sesión de un toque todavía no está configurado acá. Usá la prueba de abajo.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Creá un gist público con tu npub en el primer archivo y pegá el enlace del gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Publicá tu npub en un canal de Discord que nuestro bot pueda leer y pegá el enlace del mensaje. Una invitación al servidor no prueba nada.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tuiteá tu npub desde esa cuenta y pegá el enlace del tuit.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Publicá tu npub desde esa cuenta y pegá el enlace. El nombre de la cuenta necesita la instancia — mastodon.social/@example, no solo example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Se vincula el canal, no tu cuenta de Telegram. Primero necesita un enlace público (Telegram crea los nuevos como privados). Publicá tu npub ahí y pegá el enlace del mensaje.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      '¿Iniciaste sesión arriba? No hace falta nada más. Si no, publicá tu npub y pegá el enlace de esa publicación.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Poné tu npub en la descripción de un video y pegá el enlace de ese video.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Poné tu npub en la descripción de un video y pegá el enlace de ese video.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform quedó vinculada.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Eso es un canal privado o una invitación. Dale al canal un enlace público y después pegá el enlace del mensaje.';

  @override
  String get verifyErrorRemoveFailed =>
      'No se pudo desvincular. Probá de nuevo.';

  @override
  String get verifyErrorLinksUnreadable =>
      'No pudimos leer tus vínculos actuales, así que no se cambió nada. Revisá tu conexión y probá de nuevo.';

  @override
  String get verifyChannelLabel => 'Nombre del canal';

  @override
  String get verifyHowItWorksTitle => '¿Cómo funciona?';

  @override
  String get verifyHowItWorksIntro =>
      'Pensalo como un apretón de manos entre dos cuentas:';

  @override
  String get verifyHowItWorksYourSide =>
      'Tu perfil de Divine dice: «Soy @example en Twitter».';

  @override
  String get verifyHowItWorksOtherSide =>
      'Tu cuenta de Twitter confirma: «Sí, ese perfil de Divine es mío».';

  @override
  String get verifyHowItWorksBothSides =>
      'Revisamos los dos lados. Si coinciden, quedás verificado. Nadie puede falsearlo: alguien puede copiar tu nombre y tu foto, pero no puede publicar desde tu cuenta real.';

  @override
  String get verifyHowItWorksOwnership =>
      'Los vínculos viven en tu propia identidad Nostr, así que podés quitarlos desde acá cuando quieras.';

  @override
  String get generalSettingsSectionIdentity => 'Identidad';

  @override
  String get libraryFilterAll => 'Todos';

  @override
  String get libraryFilterArchive => 'Archivo';

  @override
  String get libraryFilterDeleted => 'Eliminados';

  @override
  String get libraryCategoryNewChipLabel => 'Nueva';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Crear una categoría';

  @override
  String get libraryCategoryCreateTitle => 'Nueva categoría';

  @override
  String get libraryCategoryCreateAction => 'Crear';

  @override
  String get libraryCategoryRenameTitle => 'Cambiar el nombre de la categoría';

  @override
  String get libraryCategoryRenameAction => 'Cambiar nombre';

  @override
  String get libraryCategoryDeleteAction => 'Eliminar categoría';

  @override
  String get libraryCategoryNameLabel => 'Nombre de la categoría';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Tus clips se quedan. Solo vuelven a Todos.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Cambiar el nombre o eliminar esta categoría';

  @override
  String get libraryCategoryMoveTitle => 'Mover a';

  @override
  String get libraryCategoryMoveNone => 'Sin categoría';

  @override
  String get libraryCategoryMoveNewCategory => 'Nueva categoría';

  @override
  String get libraryArchiveAction => 'Archivar';

  @override
  String get libraryUnarchiveAction => 'Desarchivar';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Mantener en estas categorías?',
      one: '¿Mantener en esta categoría?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Mantener en $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Mantener en sus categorías';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Quitar de $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Quitar de sus categorías';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Mover los clips seleccionados';

  @override
  String get libraryCategoryEmptyTitle => 'Aquí todavía no hay nada';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Selecciona algunos clips y muévelos a esta categoría.';

  @override
  String get libraryArchiveEmptyTitle => 'Nada archivado';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Los clips archivados esperan aquí, fuera de tu biblioteca principal.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips movidos a $name',
      one: '1 clip movido a $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips fuera de su categoría',
      one: '1 clip fuera de su categoría',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips archivados',
      one: '1 clip archivado',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips de vuelta en tu biblioteca',
      one: '1 clip de vuelta en tu biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Cambiar correo';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Lleva tu cuenta a otra dirección';

  @override
  String get accountSettingsChangePassword => 'Cambiar contraseña';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Elige una nueva contraseña para iniciar sesión';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Tu sesión caducó. Inicia sesión otra vez para hacer este cambio.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Iniciaste sesión con Google o Apple, así que todavía no tenés contraseña. Te podemos mandar un enlace por correo para crear una.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'Mandame un enlace por correo';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Revisá tu correo: ahí vas a encontrar un enlace para crear tu contraseña.';

  @override
  String get accountCredentialsRateLimited =>
      'Demasiados intentos. Espera unos minutos.';

  @override
  String get accountCredentialsNetwork =>
      'No pudimos conectar con Divine. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get accountCredentialsUnknown => 'No funcionó. Inténtalo de nuevo.';

  @override
  String get changePasswordSubtitle =>
      'Escribe tu contraseña actual y luego elige una nueva.';

  @override
  String get changePasswordCurrentLabel => 'Contraseña actual';

  @override
  String get changePasswordWrongCurrent => 'Esa no es tu contraseña actual.';

  @override
  String get changePasswordSuccess => 'Contraseña cambiada.';

  @override
  String get changeEmailSubtitle =>
      'Te vamos a mandar un enlace a tu nueva dirección. Si ya tenés un correo en tu cuenta, también te vamos a mandar un enlace ahí.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'En tu cuenta: $email';
  }

  @override
  String get changeEmailNewLabel => 'Nuevo correo';

  @override
  String get changeEmailPasswordLabel => 'Tu contraseña';

  @override
  String get changeEmailSameAsCurrent => 'Esa ya es tu dirección de correo.';

  @override
  String get changeEmailWrongPassword => 'Esa no es tu contraseña.';

  @override
  String get changeEmailSubmit => 'Pedir confirmación';

  @override
  String get changeEmailSentTitle => 'Revisá tu correo';

  @override
  String changeEmailSentMessage(String email) {
    return 'Abrí el enlace en $email. Si ya tenés un correo en tu cuenta, abrí también el enlace que te llegue ahí.';
  }

  @override
  String get changeEmailSentExpiry => 'Cada enlace vence después de 24 horas.';

  @override
  String get changeEmailSentDone => 'Entendido';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount videos',
      one: '$formattedCount video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Mutuo';

  @override
  String get socialProofFollowsYou => 'Te sigue';

  @override
  String get socialProofYouFollow => 'Siguiendo';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount seguidores',
      one: '$formattedCount seguidor',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Los videos no se están cargando.\nEs cosa nuestra, no tuya: ya estamos en ello.';

  @override
  String get feedOfflineMessage =>
      'Estás sin conexión.\nRevisa tu conexión e inténtalo de nuevo.';

  @override
  String get dbFailureTitle => 'no se pudo desbloquear tu base de datos local';

  @override
  String get dbFailureAdviceResettable =>
      'Reiniciar no va a arreglar esto. Restablecer la base de datos local de abajo le da a Divine un comienzo limpio — tu cuenta se mantiene.';

  @override
  String get dbFailureAdviceRestart =>
      'Reiniciá Divine después de desbloquear tu dispositivo. Si esto sigue pasando, actualizá la app o contactá con soporte.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Probá reiniciar Divine una vez. Si esto sigue pasando, actualizá la app o contactá con soporte. Tus datos locales siguen acá.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnóstico: $code';
  }

  @override
  String get dbFailureCloseApp => 'cerrar Divine';

  @override
  String get dbFailureResetAction => 'restablecer base de datos local';

  @override
  String get dbFailureConfirmTitle => '¿restablecer tu base de datos local?';

  @override
  String get dbFailureConfirmBody =>
      'Tu cuenta se mantiene. Los borradores y clips guardados en este dispositivo se eliminan — los mensajes y feeds vuelven desde la red.';

  @override
  String get dbFailureResetConfirm => 'restablecer base de datos local ahora';

  @override
  String get dbFailureCancel => 'cancelar';

  @override
  String get dbFailureResetFailed =>
      'Eso no funcionó. Cerrá Divine y probá de nuevo.';

  @override
  String get dbFailureResetDoneTitle => 'base de datos local restablecida';

  @override
  String get dbFailureResetDoneBody =>
      'Cerrá Divine y volvé a abrirlo — el próximo inicio crea una base de datos local nueva.';

  @override
  String get authSignInOptionsInfo =>
      'Acerca de las opciones de inicio de sesión';

  @override
  String get authShowPassword => 'Mostrar contraseña';

  @override
  String get authHidePassword => 'Ocultar contraseña';

  @override
  String get followUserSemanticLabel => 'Seguir usuario';

  @override
  String get unfollowUserSemanticLabel => 'Dejar de seguir al usuario';

  @override
  String get commentsLoadingSemanticLabel => 'Cargando comentarios';

  @override
  String get analyticsWindowAll => 'Todo';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Seguir usuario $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Dejar de seguir al usuario $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / mes';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / año';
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
  String get updateGentleTitle => 'Nueva versión';

  @override
  String updateGentleBody(String version) {
    return 'Ya salió la $version';
  }

  @override
  String get updateModerateTitle =>
      'Hay una actualización desde la última vez que miraste';

  @override
  String get updateUrgentTitle => 'Te faltan correcciones importantes';

  @override
  String get requiredUpdateTitle => 'Es hora de actualizar Divine';

  @override
  String get requiredUpdateBody =>
      'Esta versión tiene un problema y no podemos dejar que siga funcionando. Actualizá para continuar. Tus borradores y clips quedan en este dispositivo.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Esta versión ya no se puede usar';

  @override
  String get requiredUpdateUnavailableBody =>
      'Tiene un problema y no podemos dejar que siga funcionando, y todavía no encontramos una actualización para este dispositivo. Probá de nuevo más tarde o contactá a soporte. No borres la app o vas a perder tus borradores y clips.';

  @override
  String get updateNotNow => 'Ahora no';

  @override
  String get updateAction => 'Actualizar';

  @override
  String get announcementViewContest => 'Ver concurso';

  @override
  String get featuredFeedUnavailable =>
      'Este feed destacado ya no está disponible.';

  @override
  String updateNewIn(String version) {
    return 'Novedades de $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Actualización disponible';

  @override
  String get soundUploadChooseFile => 'Elegir un archivo de audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV o FLAC';

  @override
  String get soundUploadChangeFile => 'Cambiar';

  @override
  String get soundUploadReuseNotice =>
      'Cualquiera en Divine puede usar este sonido en sus videos. Siempre aparecés como creador.';

  @override
  String get soundUploadShareAction => 'Compartir sonido';

  @override
  String get soundUploadShared =>
      'Tu sonido ya está publicado y guardado en Sonidos.';

  @override
  String get soundUploadFailed =>
      'No se pudo compartir ese sonido. Probá de nuevo.';

  @override
  String get soundUploadSignInFirst =>
      'Iniciá sesión para compartir un sonido.';

  @override
  String get soundUploadAccountRestricted =>
      'Tu cuenta está restringida, así que este sonido no se pudo compartir.';

  @override
  String get savedSoundDeleteConfirmTitle => '¿Eliminar este sonido?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Es tuyo, así que desaparece de las listas de sonidos y los créditos de Divine para todos. El archivo de audio en sí sigue disponible en su enlace por ahora, y los videos que ya lo usan conservan su audio.';

  @override
  String get savedSoundDeleteForEveryone => 'Eliminar para todos';

  @override
  String get savedSoundRemoveLocallyOnly => 'Solo quitarlo de Sonidos';

  @override
  String get savedSoundDeleted => 'Sonido eliminado';

  @override
  String get savedSoundDeleteFailed =>
      'No se pudo eliminar ese sonido. Probá de nuevo.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Solo podés eliminar los sonidos que compartiste.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Volver a guardar en Sonidos';

  @override
  String get crosspostingBenefitTitle => 'Lleva tus loops a todas partes';

  @override
  String get crosspostingBenefitBody =>
      'Publica una vez en Divine y comparte directo en Instagram. Tu gente ya está ahí afuera — sal a conocerla. Cada loop que envías lleva un pequeño enlace a casa, para que el próximo creador también nos encuentre.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Conectar $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Configúralo una vez';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Cada loop nuevo que publicas se envía a $platform por ti — sin toques extra. Solo aplica a los loops que publiques después de activarlo.';
  }

  @override
  String get crosspostingAutoEnable => 'Activar automático';

  @override
  String get settingsAccountTitle => 'Cuenta';

  @override
  String get settingsWhatYouSeeTitle => 'Lo que ves';

  @override
  String get settingsCreateShareTitle => 'Crear y compartir';

  @override
  String get settingsPrivacySafetyTitle => 'Privacidad y seguridad';

  @override
  String get settingsAppPreferencesTitle => 'Preferencias de la app';

  @override
  String get settingsConnectionsTitle => 'Conexiones';

  @override
  String get settingsHelpAboutTitle => 'Ayuda y acerca de Divine';

  @override
  String get settingsCreatorToolsSection => 'Herramientas para creadores';

  @override
  String get settingsNostrNetworkSection => 'Red Nostr';

  @override
  String get settingsAboutDivineSection => 'Acerca de Divine';

  @override
  String get settingsAdvancedSection => 'Avanzado';

  @override
  String get settingsAccountSubtitle =>
      'Inicio de sesión, identidad, claves y datos de la cuenta';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Idioma, subtítulos, formato de video y filtros';

  @override
  String get settingsCreateShareSubtitle =>
      'Grabación, publicación y herramientas para creadores';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Datos de uso, moderación y cuentas bloqueadas';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Apariencia, idioma, almacenamiento y opciones avanzadas';

  @override
  String get settingsConnectionsSubtitle =>
      'Apps, relés, servidores multimedia y permisos';

  @override
  String get settingsHelpAboutSubtitle =>
      'Soporte, información legal y detalles de la app';

  @override
  String get settingsDiscordTitle => 'Unite a nuestro servidor de Discord';

  @override
  String get settingsDiscordSubtitle =>
      'Charlá con el equipo y la comunidad de Divine';

  @override
  String get settingsDiscordOpenError => 'No se pudo abrir Discord';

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
      other: '$count personas',
      many: '$count personas',
      one: '$count persona',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      many: '$count miembros',
      one: '$count miembro',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Ver todos';

  @override
  String get peopleListsLoadFailed => 'No se pudo cargar esta lista.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Sumá personas a una lista y sus videos más nuevos llegan a un solo feed que cualquiera puede ver.';

  @override
  String get peopleListsPublicNotice =>
      'Esta lista es pública. Cualquiera puede ver su nombre, descripción y las personas que incluye.';

  @override
  String get peopleListsPeopleLabel => 'Personas';

  @override
  String get peopleListsPeopleNone => 'No agregaste personas';

  @override
  String get peopleListsSessionChanged =>
      'Tu cuenta o el acceso a la lista cambió. Volvé a abrir esta página para continuar.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Privada, $count',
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
          'Reconectá estas cuentas en los ajustes de crosspost para seguir publicando: $platforms.',
      many:
          'Reconectá estas cuentas en los ajustes de crosspost para seguir publicando: $platforms.',
      one:
          'Reconectá $platforms en los ajustes de crosspost para seguir publicando.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Traducción automática';

  @override
  String get ideasNeedIdeas => '¿Necesitas ideas?';

  @override
  String get ideasHide => 'Ocultar ideas';

  @override
  String get ideasFromVideo => 'De mi video';

  @override
  String get ideasSurprise => 'Sorpréndeme';

  @override
  String get ideasPrepare => 'Preparar sugerencias en el dispositivo';

  @override
  String get ideasUnavailable =>
      'Ahora no hay ideas del video disponibles. Prueba Sorpréndeme.';

  @override
  String get ideasSourceVideo => 'Basado en tu video';

  @override
  String get ideasSourceTranscript => 'Basado en tu transcripción';

  @override
  String get ideasSourcePremade => 'Un poco de inspiración';

  @override
  String get ideasUseBoth => 'Usar ambos';

  @override
  String get ideasMore => 'Más ideas';

  @override
  String get ideasGenerateTranscript => 'Generar transcripción';

  @override
  String get ideasEditTranscript => 'Editar transcripción';

  @override
  String get ideasTranscript => 'Transcripción para ideas';

  @override
  String get ideasTranscriptionNotice =>
      'La transcripción usa el servicio de Divine, con una alternativa en el dispositivo. Las sugerencias de texto se quedan en tu teléfono. Esto no añade subtítulos a tu publicación.';

  @override
  String get ideasApplied => 'Idea añadida. Hazla tuya.';

  @override
  String get ideasUndo => 'Deshacer';

  @override
  String get ideasTitleOne => 'Un pequeño momento';

  @override
  String get ideasDescriptionOne => 'Me apetecía compartir esto.';

  @override
  String get ideasTitleTwo => 'Aquí va';

  @override
  String get ideasDescriptionTwo => 'Compartiendo un pedacito de mi día.';

  @override
  String get ideasTitleThree => 'Para verlo en bucle';

  @override
  String get ideasDescriptionThree => 'Un momento que merece quedarse.';

  @override
  String get ideasTitleFour => 'Lo hice yo';

  @override
  String get ideasDescriptionFour => 'Un pequeño aporte mío.';

  @override
  String get ideasTitleFive => 'Sin grandes explicaciones';

  @override
  String get ideasDescriptionFive => 'Solo quería compartirlo.';

  @override
  String get ideasTitleSix => 'Un poquito de hoy';

  @override
  String get ideasDescriptionSix => 'Lo dejo por aquí.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salas, $displayCount mensajes sin leer',
      many: 'Salas, $displayCount mensajes sin leer',
      one: 'Salas, $displayCount mensaje sin leer',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount sin leer',
      many: '$displayCount sin leer',
      one: '$displayCount sin leer',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mensajes sin leer',
      many: '$displayCount mensajes sin leer',
      one: '$displayCount mensaje sin leer',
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
      other: '$displayCount personas',
      many: '$displayCount personas',
      one: '$displayCount persona',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mensajes',
      many: '$displayCount mensajes',
      one: '$displayCount mensaje',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Últimas 24 h';

  @override
  String get messagesRoomLoading => 'Buscando actividad…';

  @override
  String get messagesRoomLoadFailed => 'No se pudo cargar la actividad.';

  @override
  String get messagesRoomEmpty => 'No hay mensajes recientes. Saludá.';

  @override
  String get messagesDirect => 'Directos';

  @override
  String get messagesRooms => 'Salas';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Salas ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Salas públicas de prueba';

  @override
  String get messagesPublicTestDisclosure =>
      'Estas salas de prueba son públicas. Cualquiera con acceso puede leer tus mensajes.';

  @override
  String get messagesNoRooms => 'Todavía no hay salas';

  @override
  String get messagesRoomConnectionError =>
      'No se pudo conectar con esta sala. Verificá tu conexión e intentá de nuevo.';

  @override
  String get followedHashtagsTitle => 'Hashtags que sigues';

  @override
  String get manageHashtags => 'Gestionar hashtags';

  @override
  String get followedHashtagsEmpty =>
      'Sigue un hashtag desde su página para encontrarlo aquí.';

  @override
  String get soundRequestAction => 'Solicitar este sonido';

  @override
  String get soundRequestTitle => 'Alguien quiere usar tu sonido';

  @override
  String get soundRequestDescription =>
      'Activa la reutilización del sonido de este video para que cualquiera pueda crear con él.';

  @override
  String get soundRequestEnable => 'Permitir reutilizar el sonido';

  @override
  String get soundRequestSent => 'Sonido solicitado';

  @override
  String get soundReadyTitle => 'El sonido que pediste está listo';

  @override
  String get soundReadyDescription =>
      'Úsalo en tu próximo video o guárdalo en tu biblioteca de sonidos.';

  @override
  String get soundReadyUse => 'Usar este sonido';

  @override
  String get soundReadySave => 'Guardar en Mis sonidos';

  @override
  String get soundRequestSaved => 'Guardado';

  @override
  String get inboxRequestsMarkAllReadShort => 'Marcar todo como leído';

  @override
  String get inboxRequestsDismissed => 'Apartados';

  @override
  String get inboxRequestsDismissedEmpty => 'No hay nada apartado';

  @override
  String get inboxRequestDismiss => 'Apartar';

  @override
  String get inboxRequestRestore => 'Restaurar';

  @override
  String get inboxThreadMarkRead => 'Marcar como leído';

  @override
  String get inboxThreadMarkedRead => 'Marcado como leído';

  @override
  String get videoEditorLayoutLabel => 'Diseño';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Acomodar clips en pantalla dividida';

  @override
  String get videoEditorMakeSquareLabel => 'Cuadrado';

  @override
  String get videoEditorMakeVerticalLabel => 'Vertical';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Hacer el video cuadrado';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Hacer el video vertical';

  @override
  String get videoEditorMadeSquareAnnouncement => 'El video ahora es cuadrado';

  @override
  String get videoEditorMadeVerticalAnnouncement =>
      'El video ahora es vertical';

  @override
  String get videoEditorLayoutTitle => 'Diseño';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Cerrar diseño';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Colocar diseño';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Lado a lado';

  @override
  String get videoEditorLayoutPresetStacked => 'Apilados';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Tres filas';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Uno sobre dos';

  @override
  String get videoEditorLayoutPresetGrid => 'Cuadrícula de cuatro';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Tres lado a lado';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Dos sobre uno';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Uno al lado de dos';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Dos al lado de uno';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Uno sobre tres';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Imagen en imagen, arriba a la izquierda';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Imagen en imagen, arriba a la derecha';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Imagen en imagen, abajo a la izquierda';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Imagen en imagen, abajo a la derecha';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Lado a lado en diagonal';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Apilados en diagonal';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Tres filas en diagonal';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Cuatro lado a lado';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Cuatro filas';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Tres sobre uno';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Uno al lado de tres';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Tres al lado de uno';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Ventana redonda, arriba a la izquierda';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Ventana redonda, arriba a la derecha';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Ventana redonda, abajo a la izquierda';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Ventana redonda, abajo a la derecha';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Dos ventanas redondas';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Tres ventanas redondas';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Celda $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Celda $number, vacía';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel =>
      'Reemplazar el clip de la celda';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Quitar el clip de la celda';

  @override
  String get videoEditorLayoutGapLabel => 'Espacio';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Color del borde';

  @override
  String get videoEditorLayoutApplying => 'Acomodando tu diseño…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Paso $step de $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'No se pudo colocar el diseño. Probá de nuevo.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Algunos clips no entraron: todas las celdas están llenas.';

  @override
  String userRowPosted(String time) {
    return 'Publicado $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Salir del grupo';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Miembros del grupo';

  @override
  String get inboxRenameGroup => 'Cambiar nombre del grupo';

  @override
  String get inboxGroupNameLabel => 'Nombre del grupo';

  @override
  String get inboxRenameGroupSave => 'Guardar';

  @override
  String get inboxRenameGroupFailed =>
      'No se pudo cambiar el nombre del grupo. Probá de nuevo.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Cambiaste el nombre del grupo a “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender cambió el nombre del grupo a “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'El grupo ahora se llama “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => '¿Salir del grupo?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Desaparece de tu bandeja de entrada y los mensajes nuevos no lo van a traer de vuelta. Escribí de nuevo en el grupo para volver. Nadie más se entera.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Salir';

  @override
  String get inboxLeftGroup => 'Saliste del grupo';

  @override
  String get listPrivateConversionTooLarge =>
      'Esta lista es demasiado grande para hacerla privada. Quitá algunos videos primero. Tus cambios siguen acá y no se guardaron.';

  @override
  String get listsDiscoveryLoadingLabel => 'Cargando listas';

  @override
  String get listsDiscoveryEmpty =>
      'Esta vez no apareció ninguna lista. Deslizá para actualizar.';

  @override
  String get listSearchPeopleUnavailable =>
      'Las listas de personas no están disponibles ahora.';

  @override
  String get listSearchVideosUnavailable =>
      'Las listas de videos no están disponibles ahora.';

  @override
  String get authAccountCleanupFailed =>
      'No se pudieron borrar los datos de la cuenta anterior. Probá de nuevo.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Buscar personas';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Eliminar a $name de la lista';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'No se pudo actualizar la lista. Probá de nuevo.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Añadir a $name a la lista';
  }

  @override
  String get listMakePublicLabel => 'Hacer pública';

  @override
  String get listMakePublicSubtitle =>
      'Dejá que otras personas vean esta lista';

  @override
  String get listVideoNotAdded =>
      'Tu lista se creó, pero este video no se añadió.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Al hacer privada esta lista, también se eliminan sus colaboradores.';

  @override
  String get listVideoPendingSync =>
      'Tu lista y tu video están guardados acá. El video está esperando a sincronizarse.';

  @override
  String get listRetrySync => 'Sincronizar ahora';

  @override
  String get listRelayBlocked =>
      'El relay rechazó este cambio. Tus cambios quedaron guardados en este dispositivo.';

  @override
  String get listConflictNotice =>
      'Esta lista cambió en otro lugar. Tus cambios locales siguen guardados acá.';

  @override
  String get listUseLatestVersion => 'Usar la última lista sincronizada';

  @override
  String get listDiscardDraftConfirmation =>
      'Esto descarta tus cambios locales y los reemplaza con la última lista sincronizada.';

  @override
  String get listDiscardLocalEdits => 'Descartar cambios locales';

  @override
  String get listPermissionsUnconfirmed =>
      'No se pudo confirmar este cambio. Probá de nuevo.';

  @override
  String get listRecoveryPending =>
      'Esta lista tiene cambios pendientes de sincronización.';

  @override
  String get listPermissionsRecoveryPending =>
      'Tu cambio fue aceptado. Tocá Sincronizar ahora para terminar de guardarlo. La edición está pausada hasta entonces.';

  @override
  String get listRecoveryReadOnly =>
      'Algunos cambios guardados en las listas de videos necesitan recuperarse. Podés ver las listas de videos, pero la edición está pausada.';

  @override
  String get listAddToLists => 'Añadir a listas';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'La eliminación de tu cuenta sigue en curso, pero no pudimos cerrar tu sesión. Volvé a intentarlo.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Tu cuenta de Divine fue eliminada, pero tu sesión sigue abierta en este dispositivo. Volvé a intentarlo.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Bucle suavizado';

  @override
  String get videoEditorLoopRepairProgress => 'Alineando tu bucle…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Bucle suavizado. Se quitaron $seconds s.';
  }

  @override
  String get notificationFromDivine => 'De Divine';

  @override
  String get announcementUnavailable => 'Este anuncio ya no está disponible.';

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
  String get creatorHighlightLabel => 'Tu momento del día';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Videos que creaste hoy: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Días de creación esta semana: $count. Seguí así.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visualizaciones totales hasta ahora de los videos que publicaste esta semana: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'El más visto de los videos que publicaste esta semana';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visualizaciones hasta ahora: $countString, y siguen sumando.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Me gusta hasta ahora en los videos que publicaste esta semana: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Comentarios hasta ahora en los videos que publicaste esta semana: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Mirá tus estadísticas';

  @override
  String get creatorHighlightInvite => 'Traé a tu gente';

  @override
  String get inviteFriendsTitle => 'Traé a tu gente';

  @override
  String get inviteFriendsMessageLabel => 'Tu mensaje';

  @override
  String get inviteFriendsDefaultMessage =>
      '¿Te acordás de Vine? ¡Volvió y prohibieron la IA!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Tu enlace se agrega al final: $url';
  }

  @override
  String get inviteFriendsShare => 'Compartir';

  @override
  String get inviteFriendsShareFailed =>
      'No se pudo abrir el menú para compartir. Probá de nuevo.';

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
      '¡Hagamos un video juntos! Abrí Divine, sumate a mi sala y filmá tu parte.';

  @override
  String get collabRoomJoinDmBody => '¡Me sumo! Ya quiero filmar mi parte.';

  @override
  String get collabRoomDeclineDmBody => 'Esta vez no puedo. ¡Que lo disfruten!';

  @override
  String get collabRoomLeaveDmBody => 'Salí de nuestra sala de video.';

  @override
  String get collabRoomStartedDmBody =>
      '¡Estamos filmando! Abrí Divine y filmá tu parte.';

  @override
  String get collabRoomPostedDmBody =>
      '¡Nuestro video ya está publicado! Gracias por ser parte.';

  @override
  String get collabRoomCancelledDmBody => 'Cancelé nuestra sala de video.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Nuestra sala de video cambió. Abrí Divine para ver qué hay de nuevo.';

  @override
  String get collabRoomCameraMode => 'Juntos';

  @override
  String get collabRoomTitle => 'Hacelo en equipo';

  @override
  String get collabRoomMissing => 'Esta sala ya no está.';

  @override
  String get collabRoomYou => 'Vos';

  @override
  String get collabRoomHost => 'Anfitrión';

  @override
  String get collabRoomStatusInvited => 'Invitado';

  @override
  String get collabRoomStatusJoined => 'Adentro';

  @override
  String get collabRoomStatusPartIn => 'Parte lista';

  @override
  String get collabRoomStatusDeclined => 'No puede';

  @override
  String get collabRoomStatusLeft => 'Se fue';

  @override
  String get collabRoomStatusRemoved => 'No está en esta';

  @override
  String get collabRoomPickLayout => 'Elegí un diseño';

  @override
  String get collabRoomStartButton => 'Empezar a filmar';

  @override
  String get collabRoomStartHint =>
      'Empezá cuando alguien se sume. Quien no se haya sumado para entonces se queda afuera esta vez.';

  @override
  String get collabRoomWaitingForHost =>
      'Esperando a que quien organiza empiece a filmar.';

  @override
  String get collabRoomJoinButton => 'Sumarme';

  @override
  String get collabRoomLeaveButton => 'Salir de la sala';

  @override
  String get collabRoomFilmPartButton => 'Filmar mi parte';

  @override
  String get collabRoomRefilmPartButton => 'Filmarla de nuevo';

  @override
  String get collabRoomFilmHint =>
      'Cada persona filma su propia parte. Se recorta con la forma de tu celda.';

  @override
  String get collabRoomComposeButton => 'Armar el video';

  @override
  String get collabRoomComposeWaiting => 'Esperando la parte de todos.';

  @override
  String get collabRoomSoundHint => 'Tocá una parte para usar su sonido.';

  @override
  String get collabRoomSoundSemanticLabel => 'Usar el sonido de esta parte';

  @override
  String get collabRoomRemoveMember => 'Quitar';

  @override
  String get collabRoomCancelButton => 'Cancelar la sala';

  @override
  String get collabRoomCancelConfirmTitle => '¿Cancelar este video?';

  @override
  String get collabRoomCancelConfirmBody => 'La sala se cierra para todos.';

  @override
  String get collabRoomPickNewLayout =>
      'Alguien quedó afuera. Elegí un diseño para quienes siguen.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Se sumó alguien. Elegí un diseño para todos.';

  @override
  String get collabRoomComposing => 'Armando el video…';

  @override
  String get collabRoomComposeFailed =>
      'No se pudo armar el video. Probá de nuevo.';

  @override
  String get collabRoomPosted =>
      'Este video ya está publicado. ¡Bien hecho, equipo!';

  @override
  String get collabRoomCancelled => 'Esta sala se canceló.';

  @override
  String get collabRoomActionFailed =>
      'No se pudo enviar. Revisá tu conexión y probá de nuevo.';

  @override
  String get collabRoomRemovedYou => 'No estás en esta.';

  @override
  String get collabRoomDeclinedYou => 'Dijiste que no a esta.';

  @override
  String get collabRoomPartSent =>
      'Tu parte ya está. Quien organiza arma todo.';

  @override
  String get collabRoomPartTitle => 'Tu parte';

  @override
  String get collabRoomPartRendering => 'Preparando tu parte…';

  @override
  String get collabRoomPartRenderFailed => 'No se pudo preparar tu parte.';

  @override
  String get collabRoomPartSendButton => 'Enviar mi parte';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Subiendo tu parte… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Subida. Lista para enviar.';

  @override
  String get collabRoomInviteAgain => 'Invitar de nuevo';

  @override
  String get collabRoomLeaveConfirmTitle => '¿Salir de esta sala?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Solo el anfitrión puede volver a invitarte.';

  @override
  String get collabRoomPartSendFailed =>
      'No se pudo enviar tu parte. Probá de nuevo.';

  @override
  String get collabRoomLobbyTitle => 'Hagan un video juntos';

  @override
  String get collabRoomLobbyBody =>
      'Invitá hasta 3 amigos. Cada persona filma su propia parte y todo se junta en un video en pantalla dividida.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Vos y hasta 3 personas más. Un video en pantalla dividida.';

  @override
  String get collabRoomLobbyInvite => 'Invitar amigos';

  @override
  String get collabRoomInvitePickerTitle => '¿Quiénes se suman?';

  @override
  String get collabRoomTileHosting => 'Tu sala';

  @override
  String get collabRoomTileGuest => 'La sala de alguien más';

  @override
  String collabRoomTileOwner(String name) {
    return 'La sala de $name';
  }

  @override
  String get collabRoomTileInvited => 'Te invitaron';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Filmando las partes · $done de $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Esperando que se sume gente';

  @override
  String get collabRoomPhaseReady => 'Todo listo para filmar';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Esperando a que quien organiza empiece a filmar';

  @override
  String get collabRoomCreateFailed =>
      'No se pudieron enviar las invitaciones. Probá de nuevo.';

  @override
  String get collabRoomInviteCardTitle => 'Hagamos un video juntos';

  @override
  String get collabRoomInviteCardBody =>
      'Sumate a la sala y cada persona filma su propia parte.';

  @override
  String get collabRoomOpenButton => 'Abrir sala';

  @override
  String get collabRoomCallMute => 'Silenciar';

  @override
  String get collabRoomCallUnmute => 'Activar sonido';

  @override
  String get collabRoomCallCameraOn => 'Prender cámara';

  @override
  String get collabRoomCallCameraOff => 'Apagar cámara';

  @override
  String get collabRoomCallConnecting => 'Conectando tu llamada…';

  @override
  String get collabRoomCallFailed =>
      'No se pudo iniciar la llamada. Revisá que Divine pueda usar tu micrófono.';

  @override
  String get collabRoomCallUnreachable =>
      'No se pudo conectar con los demás. Revisá tu conexión y probá de nuevo.';

  @override
  String get collabRoomCallJoin => 'Unirte a la llamada';

  @override
  String get collabRoomCallCameraFailed => 'No se pudo prender tu cámara.';

  @override
  String get collabRoomCallMuted => 'Silenciado';

  @override
  String get collabRoomSwapSeatHint =>
      'Tocá dos lugares del diseño para intercambiarlos.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Intercambiar este lugar';

  @override
  String get collabRoomArrangementSideBySide => 'Lado a lado';

  @override
  String get collabRoomArrangementSeries => 'Una tras otra';

  @override
  String get collabRoomPartLengthLabel => 'Cada parte';

  @override
  String get collabRoomSwapOrderHint =>
      'Tocá dos partes para cambiar el orden.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Cada persona filma su propia parte, de hasta $seconds s. Las partes se reproducen una tras otra.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Ya están todas las partes. ¡Armá el video!';

  @override
  String get badgeDiscoveryTitle => 'Las insignias unen a las personas';

  @override
  String get badgeDiscoveryBody =>
      'Cualquiera puede crear y otorgar insignias. Vos elegís cuáles aparecen en tu perfil. Explorá una insignia para conocer su comunidad y seguir a sus integrantes.';

  @override
  String get badgeDiscoveryMyBadges => 'Mis insignias';

  @override
  String get badgeDiscoveryEmpty =>
      'Todavía no encontramos comunidades. Deslizá hacia abajo para volver a intentar.';

  @override
  String get badgeCommunityFollowHint =>
      'Agrega videos de la comunidad a tu feed Siguiendo. Seguí a las personas por separado.';

  @override
  String get badgeOfficialLabel => 'Oficial';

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
    return 'Más información en $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Vídeos de $badgeName';
  }

  @override
  String get menuBarEdit => 'Edición';

  @override
  String get menuBarUndo => 'Deshacer';

  @override
  String get menuBarRedo => 'Rehacer';

  @override
  String get menuBarCut => 'Cortar';

  @override
  String get menuBarCopy => 'Copiar';

  @override
  String get menuBarPaste => 'Pegar';

  @override
  String get menuBarSelectAll => 'Seleccionar todo';

  @override
  String get menuBarView => 'Visualización';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Video anterior';

  @override
  String get menuBarNextVideo => 'Video siguiente';

  @override
  String get menuBarPlayPause => 'Reproducir/Pausar';

  @override
  String get menuBarMute => 'Silenciar';

  @override
  String get menuBarUnmute => 'Activar sonido';

  @override
  String get menuBarWindow => 'Ventana';

  @override
  String get menuBarHelp => 'Ayuda';

  @override
  String get emailConfirmationTitle => 'Confirmá tu email';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Te mandamos un enlace a $email. Tocalo para desbloquear los mensajes y no perder nunca el acceso a tu cuenta.';
  }

  @override
  String get emailConfirmationResendButton => 'Reenviar email';

  @override
  String emailConfirmationNotice(String email) {
    return '¡Ya entraste! Revisá $email para confirmar tu cuenta.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Confirmación solicitada. Revisá tu bandeja de entrada.';

  @override
  String get emailConfirmationResendFailed =>
      'No pudimos mandarlo. Probá de nuevo en un rato.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Confirmá tu email para empezar a mandar mensajes';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Tocá el enlace que te mandamos a $email. Después, los mensajes son todos tuyos.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Buscá el enlace de confirmación en tu bandeja de entrada.';

  @override
  String get emailConfirmationDone =>
      'Email confirmado. Ya tenés los mensajes desbloqueados.';

  @override
  String get emailConfirmationLinkConfirmed => 'Email confirmado.';

  @override
  String get emailConfirmationAddEmailTitle => 'Agregá un email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Tu cuenta no tiene email por ahora. Agregá uno para no perder nunca el acceso.';

  @override
  String get emailConfirmationAddEmailButton => 'Agregar email';

  @override
  String get emailConfirmationSendBlocked =>
      'Confirmá tu email para mandar mensajes.';

  @override
  String get emailConfirmationCapReached =>
      'Ese es el límite por hora para cuentas nuevas. Confirmá tu email para levantarlo.';

  @override
  String get findPeopleTitle => 'Encontrar personas';

  @override
  String get findPeopleDescription =>
      'Seguí a creadores activos y archivos recuperados de Vine.';

  @override
  String get findPeopleSuggested => 'Sugerido para vos';

  @override
  String get findPeopleArchive => 'Archivo recuperado de Vine';

  @override
  String get findPeopleEmpty =>
      'No hay más sugerencias por ahora. Probá buscar a alguien.';

  @override
  String get findPeopleDismiss => 'Descartar sugerencia';

  @override
  String get findPeopleLoadMore => 'Cargar más';

  @override
  String get findPeopleContinueWatching => 'Seguir viendo';

  @override
  String get settingsSearchHint => 'Buscar en ajustes';

  @override
  String get settingsSearchNoResults =>
      'No se encontraron ajustes. Probá con otra palabra.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'tamaño de letra fuente zoom agrandar achicar letras más grandes más chicas accesibilidad';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema modo oscuro modo claro colores';

  @override
  String get libraryBackupTitle => 'Copia de la biblioteca';

  @override
  String get settingsStorageBackupDescription =>
      'Pasá tus clips y borradores a otro dispositivo. Sus credenciales de contenido van con ellos.';

  @override
  String get settingsStorageBackupButton => 'Respaldar o restaurar';

  @override
  String get libraryBackupIntro =>
      'Guardá tus clips y borradores en un solo archivo y restauralos en otro dispositivo. Las credenciales de contenido se quedan con tus clips.';

  @override
  String get libraryBackupEncryptionNote =>
      'El archivo está cifrado. Solo tu cuenta puede abrirlo.';

  @override
  String get libraryBackupBackUpButton => 'Respaldar biblioteca';

  @override
  String get libraryBackupRestoreButton => 'Restaurar desde una copia';

  @override
  String get libraryBackupPreparing => 'Preparando tu biblioteca…';

  @override
  String get libraryBackupWriting => 'Guardando la copia…';

  @override
  String get libraryBackupReading => 'Abriendo la copia…';

  @override
  String get libraryBackupRestoring => 'Restaurando la biblioteca…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Dejá Divine abierto hasta que termine.';

  @override
  String get libraryBackupSavedTitle => 'Copia guardada';

  @override
  String get libraryBackupRestoredTitle => 'Biblioteca restaurada';

  @override
  String get libraryBackupSizeLabel => 'Tamaño';

  @override
  String get libraryBackupLeftOutTitle => 'Algunos clips quedan afuera';

  @override
  String get libraryBackupLeftOutIntro =>
      'Una copia solo guarda clips con credenciales de contenido y borradores cuyos clips las tienen todos, así todo lo que restaura sigue probando que se grabó con Divine. Estos no pueden entrar:';

  @override
  String get libraryBackupLeftOutLabel => 'Clips omitidos';

  @override
  String get libraryBackupBackUpRestButton => 'Respaldar el resto';

  @override
  String get libraryBackupNothingLeft =>
      'Todavía nada puede entrar en una copia.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Su archivo de video ya no está en este dispositivo.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'No se pudieron agregar sus credenciales de contenido ahora, quizás porque estás sin conexión. Respaldá de nuevo más tarde para incluirlo.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Esta versión de Divine no puede agregar credenciales de contenido.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Los clips de stop motion están hechos con fotos, que no pueden llevar credenciales de contenido.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'No tiene credenciales de contenido y Divine no puede agregarlas después.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Sus credenciales de contenido no confirman que se grabó con Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Borradores omitidos';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Uno de sus clips ya no está en este dispositivo.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'No se pudieron agregar ahora las credenciales de contenido de uno de sus clips, quizás porque estás sin conexión. Respaldá de nuevo más tarde para incluirlo.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Uno de sus clips no tiene credenciales de contenido y Divine no puede agregarlas después.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Las credenciales de contenido de uno de sus clips no confirman que se grabó con Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Ya están en este dispositivo';

  @override
  String get libraryBackupUnreadableLabel => 'Omitidos, no se pudieron leer';

  @override
  String get libraryBackupUnprovenLabel =>
      'Omitidos, sin credenciales de contenido válidas';

  @override
  String get libraryBackupDoneButton => 'Listo';

  @override
  String get libraryBackupUnavailable =>
      'Tu cuenta todavía no está lista. Probá de nuevo en un momento.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Todavía no hay nada para respaldar.';

  @override
  String get libraryBackupSignerFailed =>
      'No se pudo acceder a la clave de tu cuenta. Revisá tu conexión y probá de nuevo.';

  @override
  String get libraryBackupCheckUnavailable =>
      'No se pudieron comprobar las credenciales de contenido. Conectate a internet y probá de nuevo.';

  @override
  String get libraryBackupWrongAccount =>
      'Esta copia es de otra cuenta. Iniciá sesión con esa cuenta para restaurarla.';

  @override
  String get libraryBackupNotABackup =>
      'Este archivo no es una copia de Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Esta copia es de una versión más nueva de Divine. Actualizá la app y probá de nuevo.';

  @override
  String get libraryBackupDamaged =>
      'Esta copia está dañada. No se restauró nada.';

  @override
  String get libraryBackupStorageFailed =>
      'No se pudo leer o escribir el archivo. Fijate si hay espacio suficiente y probá de nuevo.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'La configuración de contenido NSFW se administra en divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Este video tiene restricción de edad. Administra la configuración de contenido para adultos en divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine tiene tolerancia cero ante contenido objetable o usuarios abusivos.';

  @override
  String get cameraTipsOpenLabel => 'Tips de 6 segundos';

  @override
  String get cameraTipsSheetTitle => 'Tips de 6 segundos';

  @override
  String get cameraTipsAttribution => 'Tutoriales de @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Para esta herramienta';

  @override
  String get cameraTipsMoreSection => 'Más tips de 6 segundos';

  @override
  String get cameraTipsAllSection => 'Mirá tutoriales de 6 segundos';

  @override
  String get cameraTipsLoadErrorTitle => 'No se pudieron cargar los tutoriales';

  @override
  String get cameraTipsLoadErrorRetry => 'Probá de nuevo';

  @override
  String get cameraTipsEmptyMessage =>
      'Volvé pronto para ver nuevos tutoriales de 6 segundos de @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Reproducir tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'Pausar tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Cerrar reproductor del tutorial';

  @override
  String get cameraTipsFullscreenLabel => 'Ver tutorial en pantalla completa';

  @override
  String get cameraTipsExitFullscreenLabel => 'Salir de pantalla completa';

  @override
  String get cameraTipsLoadingLabel => 'Cargando tutoriales';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Música: $work de $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Autor';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author en $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licencia';

  @override
  String get cameraTipsCreditEdited => 'Editada para este tutorial';

  @override
  String get cameraTipsVideoUnavailable => 'Vista previa no disponible ahora';

  @override
  String get cameraTipsQuickTipCapture =>
      'Tocá o mantené el obturador para grabar clips de hasta 6 segundos y después pulilos en el editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Tocá el obturador para sacar cuadro por cuadro y armar una animación en bucle.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Invitá amigos para filmar juntos un bucle de 6 segundos en pantalla dividida.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Tocá y mantené en cualquier parte de la vista cuadrada para grabar bucles instantáneos de 6 segundos.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Cada video de Divine se graba en la app para que el feed siga siendo hecho por personas.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Recortá clips, sumá sonidos, dibujá o agregá stickers — tu borrador queda a salvo mientras explorás.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Estilizá textos y arrastralos a cualquier lugar del cuadro.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Dibujá directo sobre el video, destacá momentos o tapá zonas que quieras ocultar.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Sumá menciones, consignas o stickers de respuesta para que otros se sumen a tu bucle.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Superponé música, sonidos propios o voz en off y sincronizalos con tus clips.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Organizá clips en pantalla dividida o separalos como capas flotantes.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Combiná efectos visuales, filtros o ajustes de color para darle tu propio estilo al bucle.';

  @override
  String get videoRecorderShutterHintCapture => 'Tocá o mantené para filmar';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Tocá para capturar un cuadro';

  @override
  String get videoRecorderShutterHintClassic =>
      'Tocá y mantené donde sea para filmar';

  @override
  String get walletTitle => 'Billetera';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu y Zaps';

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
      'La billetera no está disponible para esta cuenta.';

  @override
  String get walletApprovalNeededTitle => 'Aprobar configuración de billetera';

  @override
  String get walletApprovalNeededBody =>
      'Tu firmante necesita permiso para configurar tu billetera Cashu.';

  @override
  String get walletApprovalNeededAction => 'Intentar de nuevo';

  @override
  String get walletPendingRecoveryNotice =>
      'Comprobando un pago anterior en segundo plano. Actualiza si tu saldo parece incompleto.';

  @override
  String get walletRefreshTooltip => 'Actualizar billetera';

  @override
  String get walletDepositAction => 'Depositar';

  @override
  String get walletWithdrawAction => 'Retirar';

  @override
  String get walletReceiveTokenAction => 'Recibir token';

  @override
  String get walletSendTokenAction => 'Enviar token';

  @override
  String get walletDepositTitle => 'Depositar vía Lightning';

  @override
  String get walletAmountSatsLabel => 'Cantidad (sats)';

  @override
  String get walletCreateInvoiceAction => 'Crear factura';

  @override
  String get walletInvoiceReadyTitle => 'Factura Lightning';

  @override
  String get walletCopyInvoiceAction => 'Copiar factura';

  @override
  String get walletInvoiceCopied => 'Factura copiada al portapapeles';

  @override
  String get walletCheckPaymentAction => 'Comprobar pago';

  @override
  String get walletDismissAction => 'Cerrar';

  @override
  String get walletWithdrawTitle => 'Pagar factura Lightning';

  @override
  String get walletInvoiceInputLabel => 'Factura BOLT11';

  @override
  String get walletPayInvoiceAction => 'Pagar factura';

  @override
  String get walletReceiveTokenTitle => 'Canjear token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Canjear';

  @override
  String get walletSendTokenTitle => 'Crear token Cashu';

  @override
  String get walletExportTokenAction => 'Crear token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu listo';

  @override
  String get walletCopyTokenAction => 'Copiar token';

  @override
  String get walletTokenCopied => 'Token copiado al portapapeles';

  @override
  String get walletLightningAddressCopied => 'Dirección Lightning copiada';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'Aún no hay mints configurados.';

  @override
  String get walletAddMintAction => 'Añadir mint';

  @override
  String get walletAddMintTitle => 'Añadir mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL del mint';

  @override
  String get walletHistorySectionTitle => 'Actividad reciente';

  @override
  String get walletHistoryEmpty => 'Aún no hay actividad en la billetera.';

  @override
  String get walletHistoryReceived => 'Recibido';

  @override
  String get walletHistorySent => 'Enviado';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count sats a tu billetera',
      many: 'Se añadieron $count sats a tu billetera',
      one: 'Se añadió $count sat a tu billetera',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Factura aún no pagada. Paga la factura y vuelve a comprobar.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se canjearon $count sats',
      many: 'Se canjearon $count sats',
      one: 'Se canjeó $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se creó un token de $count sats',
      many: 'Se creó un token de $count sats',
      one: 'Se creó un token de $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se pagaron $count sats',
      many: 'Se pagaron $count sats',
      one: 'Se pagó $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'El pago está pendiente de confirmación.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'El estado del pago es incierto: los fondos podrían seguir en tránsito. Actualiza tu billetera antes de reintentar.';

  @override
  String get walletFeedbackMintAdded => 'Mint añadido';

  @override
  String get walletPaymentInsufficientBalance =>
      'No tienes suficientes sats para cubrir el importe y las comisiones.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Esta persona no puede recibir Zaps.';

  @override
  String get walletGenericError => 'La operación de la billetera falló';

  @override
  String get walletNotReadyError =>
      'La billetera aún no está lista. Abre Billetera en Ajustes para terminar la configuración.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Enviar Zap a $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Enviar un Zap';

  @override
  String get zapCustomAmountLabel => 'Cantidad personalizada (sats)';

  @override
  String get zapCommentLabel => 'Nota (puede ser pública)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enviar $count sats',
      many: 'Enviar $count sats',
      one: 'Enviar $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Saldo insuficiente. Deposita sats vía Lightning para continuar.';

  @override
  String get zapAddSatsAction => 'Añadir sats vía Lightning';

  @override
  String get zapSendingLabel => 'Enviando Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enviaste $count sats',
      many: 'Enviaste $count sats',
      one: 'Enviaste $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap pendiente de confirmación';

  @override
  String get zapUncertainTitle => 'Estado del Zap incierto';

  @override
  String get zapUncertainBody =>
      'Este pago puede seguir en tránsito. No reintentes a ciegas: actualiza tu billetera para verificar antes de enviar de nuevo.';

  @override
  String get zapFailedTitle => 'Error al enviar Zap';

  @override
  String get zapDoneAction => 'Listo';

  @override
  String get zapRetryAction => 'Intentar de nuevo';

  @override
  String get zapCancelAction => 'Cancelar';

  @override
  String get walletPaymentSendingDisabled =>
      'El envío de Zaps está desactivado para esta cuenta.';

  @override
  String get walletPaymentInvalidInput =>
      'Comprueba la factura o el token e inténtalo de nuevo.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Mueve primero los fondos de tu billetera';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Tu billetera todavía tiene sats en ecash. Retira o exporta tu saldo antes de eliminar esta cuenta — las claves de firma eliminadas no se pueden recuperar.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Un pago de la billetera aún se está completando en segundo plano. Abre tu billetera y actualiza hasta que termine antes de eliminar esta cuenta.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Tienes un token de Cashu exportado que aún no se ha cobrado. Comprueba su estado o recupéralo antes de eliminar esta cuenta.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Existe un archivo local de billetera en este dispositivo, pero no se pudo leer su clave de cifrado. Revisa tu billetera antes de eliminar esta cuenta.';

  @override
  String get walletOpenWalletAction => 'Abrir billetera';

  @override
  String get walletCustodyDisclosure =>
      'Los saldos de ecash los custodia tu mint de Cashu, no Divine. Divine no puede recuperar fondos si un mint cierra o deja de aceptar tokens.';

  @override
  String get walletWithdrawOnlyNotice =>
      'El envío de Zaps y los nuevos depósitos están desactivados para esta cuenta. Aún puedes retirar o exportar tu saldo restante.';

  @override
  String get walletTakeBackTokenAction => 'Recuperar';

  @override
  String get walletReviewPaymentAction => 'Revisar pago';

  @override
  String get walletReviewTokenAction => 'Revisar token';

  @override
  String get walletPreviewAmountLabel => 'Importe';

  @override
  String get walletWithdrawFeeReserveLabel => 'Reserva máxima de comisión';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Editar';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Este token proviene de un mint desconocido ($mintHost). Canjea tokens solo de mints en los que confíes.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Tienes una factura de depósito de Lightning activa que aún no ha caducado. Abre tu billetera y comprueba el pago antes de eliminar esta cuenta.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tu billetera todavía tiene $count sats. Retira o exporta tu saldo antes de eliminar esta cuenta — las claves de firma eliminadas no se pueden recuperar.',
      many:
          'Tu billetera todavía tiene $count sats. Retira o exporta tu saldo antes de eliminar esta cuenta — las claves de firma eliminadas no se pueden recuperar.',
      one:
          'Tu billetera todavía tiene $count sat. Retira o exporta tu saldo antes de eliminar esta cuenta — las claves de firma eliminadas no se pueden recuperar.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Eliminar de todos modos';

  @override
  String get walletDeleteAccountForfeitTitle =>
      '¿Perder los fondos de la billetera para siempre?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Eliminar esta cuenta borra permanentemente sus claves de firma. Cualquier saldo ecash restante o pago pendiente se perderá para siempre y Divine no podrá recuperarlo.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Eliminar esta cuenta borra permanentemente sus claves de firma. Tus $count sats restantes se perderán para siempre y Divine no podrá recuperarlos.',
      many:
          'Eliminar esta cuenta borra permanentemente sus claves de firma. Tus $count sats restantes se perderán para siempre y Divine no podrá recuperarlos.',
      one:
          'Eliminar esta cuenta borra permanentemente sus claves de firma. Tu $count sat restante se perderá para siempre y Divine no podrá recuperarlo.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Eliminar y perder fondos';

  @override
  String get yearInReviewTitle => '2026 en bucle';

  @override
  String get yearInReviewUnavailable => 'Tu resumen no está disponible.';

  @override
  String yearInReviewThrough(String date) {
    return 'Hasta el $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Mostrar mis estadísticas';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mi top $countString de videos por me gusta',
      many: 'Mi top $countString de videos por me gusta',
      one: 'Mi video con más me gusta',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Nos vemos en el próximo loop.';

  @override
  String get yearInReviewPreview => 'Crear mi resumen';

  @override
  String get yearInReviewSharePost => 'Compartir publicación';

  @override
  String get yearInReviewPublicPost =>
      'Cualquiera puede ver y compartir esta publicación.';

  @override
  String get yearInReviewPost => 'Publicar en Divine';

  @override
  String get yearInReviewCommunity => 'El año de Divine en loops';

  @override
  String get yearInReviewPosts => 'Videos que publiqué';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Personas que miraron desde el $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Algunos videos no estaban disponibles y quedaron fuera del resumen.';

  @override
  String get watchHistoryTitle => 'Historial';

  @override
  String get watchHistorySettingsSubtitle =>
      'Videos que viste en este dispositivo';

  @override
  String get watchHistoryEmptyTitle => 'Todavía no viste nada';

  @override
  String get watchHistoryEmptyMessage =>
      'Los videos que mirás aparecen acá, así podés volver a encontrarlos.';

  @override
  String get watchHistoryClearLabel => 'Borrar historial';

  @override
  String get watchHistoryClearConfirmTitle => '¿Borrar tu historial?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Se borra de este dispositivo y no se puede deshacer. Los videos que ya viste pueden volver a aparecer en tus feeds.';

  @override
  String get watchHistoryClearConfirmButton => 'Borrar';

  @override
  String get watchHistoryClearFailed =>
      'No se pudo borrar tu historial. Probá de nuevo.';

  @override
  String get desktopRailActivity => 'Actividad';

  @override
  String get desktopRailLibrary => 'Biblioteca';

  @override
  String get desktopRailCreate => 'Crear';

  @override
  String get desktopToggleAutoAdvance => 'Avance automático';

  @override
  String get desktopToggleReactions => 'Reacciones';

  @override
  String get desktopAboutMadeWith => 'Hecho con';

  @override
  String get desktopProvenanceVerified => 'Verificado';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Grabado con la cámara de Divine y firmado en el dispositivo.';

  @override
  String get desktopProvenanceHowWeVerify => 'Cómo verificamos';

  @override
  String get desktopMenuComment => 'Comentar';

  @override
  String get desktopCopyLink => 'Copiar enlace';

  @override
  String get desktopShareTitle => 'Compartir loop';

  @override
  String get desktopShareSendTo => 'Enviar a';

  @override
  String get desktopShareSaveToLibrary => 'Guardar en Biblioteca';

  @override
  String get desktopShareEscToClose => 'Esc para cerrar';

  @override
  String get desktopCreatorLatestLoops => 'Últimos loops';

  @override
  String get desktopCreatorOpenProfile => 'Abrir perfil';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Seguido por $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Seguido por $first y $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Seguido por $first, $second y $count más';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Perfil confirmado';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Mirá cómo está confirmado este perfil';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Este perfil confirmó el control de las cuentas de abajo.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'La confirmación de Divine confirma el control de cuentas vinculadas, no la identidad legal.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Abrir el perfil de $platform de $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Cuentas vinculadas';
}
