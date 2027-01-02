// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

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
  String get homeNewCreator => 'Novo criador';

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
    return 'Mudar para $account para abrir esta mensagem?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Mensagens diretas';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Mostre uma notificação sem o nome do remetente nem o texto da mensagem.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Esta mensagem não está disponível.';

  @override
  String get devOptionsClipRecovery => 'Recuperação de clipes';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Encontra gravações salvas em outra conta e arquivos de vídeo que nenhum registro referencia mais.';

  @override
  String get devOptionsClipRecoveryScan => 'Verificar';

  @override
  String get devOptionsClipRecoveryFailure => 'A recuperação de clipes falhou';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clipes',
      one: '$clips clipe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts rascunhos',
      one: '$drafts rascunho',
    );
    return 'Visíveis agora: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Ocultos em outras contas';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips clipes',
      one: '$clips clipe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts rascunhos',
      one: '$drafts rascunho',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Mover para esta conta';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Arquivos sem referência: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Reconstruir na biblioteca';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nada para recuperar';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes recuperados',
      one: '$count clipe recuperado',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Relatório de recuperação copiado';

  @override
  String get devOptionsStorageFootprint => 'Uso de armazenamento';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Todas as pastas em que o app escreve. Limpar o cache libera apenas uma parte.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Medir';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Total: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied =>
      'Relatório de armazenamento copiado';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Não foi possível medir o armazenamento';

  @override
  String get feedTuningMoreLabel => 'Mais como este';

  @override
  String get feedTuningLessLabel => 'Menos como este';

  @override
  String get feedTuningUndo => 'Desfazer';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Abrir o vídeo referenciado';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsSecureAccount => 'Proteja sua conta';

  @override
  String get settingsSessionExpired => 'Sessão expirada';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Entre novamente para recuperar o acesso completo';

  @override
  String get settingsAccountRestoreFailed =>
      'Não foi possível restaurar a conta';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Não conseguimos desbloquear essa conta neste dispositivo. Entrar nela de novo significa sair da conta que você está usando agora.';

  @override
  String get settingsCreatorAnalytics => 'Estatísticas de criador';

  @override
  String get settingsSupportCenter => 'Central de suporte';

  @override
  String get settingsNotifications => 'Notificações';

  @override
  String get settingsBlueskyPublishing => 'Publicação no Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Gerencie o crosspost para o Bluesky';

  @override
  String get settingsNostrSettings => 'Configurações do Nostr';

  @override
  String get settingsIntegratedApps => 'Apps integrados';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Apps de terceiros aprovados que rodam dentro do Divine';

  @override
  String get settingsExperimentalFeatures => 'Recursos experimentais';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Ajustes que podem dar chilique—experimente se estiver curioso.';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get settingsIntegrationPermissions => 'Permissões de integração';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Revise e revogue as aprovações de integração lembradas';

  @override
  String settingsVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get settingsVersionEmpty => 'Versão';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'O modo desenvolvedor já está ativado';

  @override
  String get settingsDeveloperModeEnabled => 'Modo desenvolvedor ativado!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Mais $count toques para ativar o modo desenvolvedor';
  }

  @override
  String get settingsShareDivine => 'Compartilhe Divine com seus amigos';

  @override
  String get settingsSwitchAccount => 'Trocar de conta';

  @override
  String get settingsAddAnotherAccount => 'Adicionar outra conta';

  @override
  String get settingsAccountSwitchFailed =>
      'Não foi possível trocar de conta. Tente novamente.';

  @override
  String get settingsUnsavedDraftsTitle => 'Rascunhos não salvos';

  @override
  String get settingsUploadInProgressTitle => 'Envio em andamento';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vídeos',
      one: 'vídeo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'seus vídeos ficam como rascunhos',
      one: 'seu vídeo fica como rascunho',
    );
    return 'Você ainda tem $count $_temp0 enviando. Trocar de conta interrompe o envio — $_temp1 nesta conta.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rascunhos não salvos',
      one: 'rascunho não salvo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'seus rascunhos',
      one: 'seu rascunho',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'eles',
      one: 'ele',
    );
    return 'Você tem $count $_temp0. Trocar de conta vai manter $_temp1, mas talvez você queira publicar ou revisar $_temp2 antes.';
  }

  @override
  String get settingsCancel => 'Cancelar';

  @override
  String get settingsSwitchAnyway => 'Trocar mesmo assim';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'A sessão dessa conta expirou. Entrar nela de novo significa sair da conta que você está usando agora.';

  @override
  String get settingsAppVersionLabel => 'Versão do app';

  @override
  String get settingsAppLanguage => 'Idioma do app';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (padrão do dispositivo)';
  }

  @override
  String get settingsAppLanguageTitle => 'Idioma do app';

  @override
  String get settingsAppLanguageDescription =>
      'Escolha o idioma da interface do app';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Usar idioma do dispositivo';

  @override
  String get settingsGeneralTitle => 'Configurações gerais';

  @override
  String get settingsContentSafetyTitle => 'Conteúdo e segurança';

  @override
  String get settingsPrivacySubtitle =>
      'Escolha quais dados de uso você compartilha';

  @override
  String get privacySettingsAnalyticsSection => 'Estatísticas';

  @override
  String get privacySettingsShareUsage => 'Compartilhar dados de uso';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Ajuda a gente a ver o que as pessoas realmente usam. Se você desligar, os dados na fila neste dispositivo são apagados. Os relatórios de falhas continuam sendo enviados para a gente corrigir bugs.';

  @override
  String get privacySettingsSaveFailed =>
      'Não deu para salvar. Os dados de uso ficam desativados por enquanto.';

  @override
  String get privacySettingsMessagesSection => 'Mensagens';

  @override
  String get privacySettingsTypingIndicators => 'Indicadores de digitação';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Veja quando alguém está digitando para você. Quando uma atualização permitir que o Divine compartilhe isso, as pessoas também vão ver quando você estiver digitando.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Não deu para salvar. Os indicadores de digitação ficam como estavam.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrações';

  @override
  String get generalSettingsSectionViewing => 'Visualização';

  @override
  String get generalSettingsSectionCreating => 'Criação';

  @override
  String get generalSettingsSectionApp => 'App';

  @override
  String get appearanceSettingsTitle => 'Aparência';

  @override
  String get appearanceSettingsSubtitle =>
      'Escolhe como o Divine aparece neste dispositivo';

  @override
  String get appearanceSettingsSystem => 'Padrão do sistema';

  @override
  String get appearanceSettingsLight => 'Claro';

  @override
  String get appearanceSettingsDark => 'Escuro';

  @override
  String get appearanceSettingsTextSize => 'Tamanho do texto';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Segue o tamanho do texto definido no seu dispositivo';

  @override
  String get appearanceSettingsTextSizeSmall => 'Pequeno';

  @override
  String get appearanceSettingsTextSizeMedium => 'Médio';

  @override
  String get appearanceSettingsTextSizeLarge => 'Grande';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Muito grande';

  @override
  String get generalSettingsClosedCaptions => 'Legendas';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Mostrar legendas quando os vídeos tiverem';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Só vídeos quadrados';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Mantenha os feeds no formato quadrado clássico';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loops',
      many: 'loops',
      one: 'loop',
    );
    return '$compactCount $_temp0 de todos os tempos';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount de todos os tempos';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Mostrar loops totais';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'O número de loops em todos os vídeos de quem os criou';

  @override
  String get generalSettingsShowVideoLoops => 'Mostrar loops do vídeo';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Quantas vezes o vídeo que você está assistindo se repetiu';

  @override
  String get generalSettingsShowPublishedDate => 'Mostrar data de publicação';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Quando o vídeo que você está assistindo foi publicado';

  @override
  String get contentPreferencesTitle => 'Preferências de conteúdo';

  @override
  String get contentPreferencesContentFilters => 'Filtros de conteúdo';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Gerencie os filtros de aviso de conteúdo';

  @override
  String get contentPreferencesContentLanguage => 'Idioma do conteúdo';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (padrão do dispositivo)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Marque seus vídeos com um idioma para que os espectadores possam filtrar o conteúdo.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Usar idioma do dispositivo (padrão)';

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
      'Liberar meu áudio para reutilização';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Quando ativado, outras pessoas podem usar o áudio dos seus vídeos';

  @override
  String get contentPreferencesMusicMode => 'Modo música';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Desliga a limpeza de ruído que achata os instrumentos. Melhor para música, mais bruto nas vozes.';

  @override
  String get contentPreferencesAccountLabels => 'Rótulos da conta';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Rótulos próprios para seu conteúdo';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Rótulos de conteúdo da conta';

  @override
  String get contentPreferencesClearAll => 'Limpar tudo';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Selecione tudo que se aplica à sua conta';

  @override
  String get contentPreferencesDoneNoLabels => 'Concluído (sem rótulos)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Concluído ($count selecionados)';
  }

  @override
  String get contentFiltersAdultContent => 'Conteúdo adulto';

  @override
  String get contentFiltersViolenceGore => 'VIOLÊNCIA E SANGUE';

  @override
  String get contentFiltersSubstances => 'Substâncias';

  @override
  String get contentFiltersOther => 'Outros';

  @override
  String get contentFiltersShow => 'Mostrar';

  @override
  String get contentFiltersWarn => 'Avisar';

  @override
  String get contentFiltersFilterOut => 'Filtrar';

  @override
  String get contentFiltersShowDescription => 'Passa normalmente';

  @override
  String get contentFiltersWarnDescription => 'Pergunta antes';

  @override
  String get contentFiltersFilterOutDescription => 'Nunca aparece';

  @override
  String get contentFiltersAgeGateTitle =>
      'Confirme que você tem 18 anos ou mais';

  @override
  String get contentFiltersAgeGateBody =>
      'Isso libera os filtros marcados com um cadeado.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Abrir $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Esta conta não está disponível';

  @override
  String get profileInvalidId => 'ID de perfil inválido';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName no Divine';
  }

  @override
  String get profileShareFailed =>
      'Falha ao compartilhar perfil. Por favor, tente novamente.';

  @override
  String get profileShowLessForYou => 'Ver menos desta conta em Para você';

  @override
  String get profileRestoreForYou =>
      'Voltar a ver esta conta normalmente em Para você';

  @override
  String get profileCopyPublicKey => 'Copiar chave pública (npub)';

  @override
  String get profileGetEmbedCode => 'Obter código de incorporação';

  @override
  String get profilePublicKeyCopied =>
      'Chave pública copiada para a área de transferência';

  @override
  String get profileEmbedCodeCopied =>
      'Código de incorporação copiado para a área de transferência';

  @override
  String get profileMoreTooltip => 'Mais';

  @override
  String get profileMoreSemanticLabel => 'Mais opções';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Fechar avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Fechar pré-visualização do avatar';

  @override
  String get profileFollowingLabel => 'Seguindo';

  @override
  String get profileFollowLabel => 'Seguir';

  @override
  String get profileBlockedLabel => 'Bloqueado';

  @override
  String get profileFollowersLabel => 'Seguidores';

  @override
  String get profileFollowingStatLabel => 'Seguindo';

  @override
  String get profileVideosLabel => 'Vídeos';

  @override
  String get profileCollabsLabel => 'Colaborações';

  @override
  String get profileLikedLabel => 'Curtidos';

  @override
  String get profileRepostsLabel => 'Reposts';

  @override
  String get profileListsLabel => 'Listas';

  @override
  String get profileCommentsLabel => 'Comentários';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count convites de colaborador ainda precisam ser enviados',
      one: '$count convite de colaborador ainda precisa ser enviado',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Mantivemos o convite na fila. Tente reenviá-lo aqui.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Para \"$title\". Tente reenviá-lo aqui.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Tentar novamente';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Tentando novamente';

  @override
  String get profileSaveFailedTitle =>
      'Suas alterações no perfil não foram enviadas';

  @override
  String get profileSaveFailedDetail =>
      'Nós as guardamos. Tente novamente para enviá-las agora.';

  @override
  String get profileSaveRetryAction => 'Tentar novamente';

  @override
  String get profileSaveRetryingAction => 'Tentando novamente';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays não responderam, então não dá para verificar se há alterações mais recentes no seu perfil. Tente de novo ou remova esses relays.',
      many:
          '$relays não responderam, então não dá para verificar se há alterações mais recentes no seu perfil. Tente de novo ou remova esses relays.',
      one:
          '$relays não respondeu, então não dá para verificar se há alterações mais recentes no seu perfil. Tente de novo ou remova esse relay.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'O relay do Divine não respondeu, então não dá para verificar se há alterações mais recentes no seu perfil. Tente de novo em instantes.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Não é possível reenviar o convite de colaborador agora.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count convites de colaborador ainda precisam ser enviados.',
      one: '$count convite de colaborador ainda precisa ser enviado.',
      zero: 'Convites de colaborador enviados.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colaboradores não podem receber convites.',
      one: '$count colaborador não pode receber convites.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count usuários';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Bloquear $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Quando você bloqueia alguém:';

  @override
  String get profileBlockBulletHidePosts =>
      'Os posts dessa pessoa não vão aparecer no seu feed.';

  @override
  String get profileBlockBulletCantView =>
      'Ela não poderá ver seu perfil, te seguir ou ver seus posts.';

  @override
  String get profileBlockBulletNoNotify =>
      'Ela não será notificada sobre essa mudança.';

  @override
  String get profileBlockBulletYouCanView =>
      'Você ainda poderá ver o perfil dela.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Bloquear $displayName';
  }

  @override
  String get profileCancelButton => 'Cancelar';

  @override
  String get profileLearnMore => 'Saiba mais';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Desbloquear $displayName?';
  }

  @override
  String get profileUnblockExplanation =>
      'Quando você desbloqueia essa pessoa:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Os posts dela vão voltar a aparecer no seu feed.';

  @override
  String get profileUnblockBulletCanView =>
      'Ela poderá ver seu perfil, te seguir e ver seus posts.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Ela não será notificada sobre essa mudança.';

  @override
  String get profileLearnMoreAt => 'Saiba mais em ';

  @override
  String get profileUnblockButton => 'Desbloquear';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Deixar de seguir $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Bloquear $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Desbloquear $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Denunciar $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Entregar um selo';

  @override
  String get profileCardUnwatched => 'Vídeos que você ainda não viu';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Entregar um selo a $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Adicionar $displayName a uma lista';
  }

  @override
  String get profileNoCollabsTitle => 'Sem colabs ainda';

  @override
  String get profileCollabsOwnEmpty =>
      'Vídeos em que você colabora vão aparecer aqui';

  @override
  String get profileCollabsOtherEmpty =>
      'Vídeos em que essa pessoa colabora vão aparecer aqui';

  @override
  String get profileErrorLoadingCollabs => 'Erro ao carregar vídeos de colab';

  @override
  String get profileNoSavedVideosTitle => 'Nada salvo ainda';

  @override
  String get profileSavedOwnEmpty =>
      'Salve vídeos pelo menu de compartilhamento e eles aparecem aqui.';

  @override
  String get profileErrorLoadingSaved => 'Erro ao carregar vídeos salvos';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Não deu para desbloquear seus favoritos privados, então alguns podem estar faltando. Puxe para baixo para tentar de novo.';

  @override
  String get profileNoCommentsOwnTitle => 'Nenhum comentário ainda';

  @override
  String get profileNoCommentsOtherTitle => 'Sem comentários';

  @override
  String get profileCommentsOwnEmpty =>
      'Seus comentários e respostas vão aparecer aqui';

  @override
  String get profileCommentsOtherEmpty =>
      'Os comentários e respostas dessa pessoa vão aparecer aqui';

  @override
  String get profileErrorLoadingComments => 'Erro ao carregar comentários';

  @override
  String get profileVideoRepliesSection => 'Respostas em vídeo';

  @override
  String get profileCommentsSection => 'Comentários';

  @override
  String get profileEditLabel => 'Editar';

  @override
  String get profileLibraryLabel => 'Biblioteca';

  @override
  String get profileNoLikedVideosTitle => 'Sem vídeos curtidos ainda';

  @override
  String get profileLikedOwnEmpty => 'Vídeos que você curtir vão aparecer aqui';

  @override
  String get profileLikedOtherEmpty =>
      'Vídeos que essa pessoa curtir vão aparecer aqui';

  @override
  String get profileErrorLoadingLiked => 'Erro ao carregar vídeos curtidos';

  @override
  String get profileNoRepostsTitle => 'Sem reposts ainda';

  @override
  String get profileRepostsOwnEmpty =>
      'Vídeos que você repostar vão aparecer aqui';

  @override
  String get profileRepostsOtherEmpty =>
      'Vídeos que essa pessoa repostar vão aparecer aqui';

  @override
  String get profileErrorLoadingReposts => 'Erro ao carregar vídeos repostados';

  @override
  String get profileNoVideosTitle => 'Sem vídeos ainda';

  @override
  String get profileVideoSearchLabel => 'Buscar vídeos';

  @override
  String get profileVideoSearchOwnTitle => 'Buscar nos seus vídeos';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Buscar nos vídeos de $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Encontre qualquer vídeo pelo título, pela descrição ou pelas hashtags.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Compartilhe seu primeiro vídeo para vê-lo aqui';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Este usuário ainda não compartilhou nenhum vídeo';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Miniatura do vídeo $number';
  }

  @override
  String get profileVideoPinnedValue => 'Fixado';

  @override
  String get profilePinSuccess => 'Fixado no topo do seu perfil.';

  @override
  String get profileUnpinSuccess => 'Desafixado. De volta ao lugar de sempre.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Você pode fixar até $count vídeos. Desafixe um para abrir espaço.',
      one: 'Você pode fixar $count vídeo. Desafixe-o para abrir espaço.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Não foi possível acessar a rede. Verifique sua conexão e tente novamente.';

  @override
  String get profilePinFailed =>
      'Não foi possível fixar esse vídeo. Tente de novo.';

  @override
  String get profileUnpinFailed =>
      'Não foi possível desafixar esse vídeo. Tente de novo.';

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
  String get profileShowMore => 'Mostrar mais';

  @override
  String get profileShowLess => 'Mostrar menos';

  @override
  String get dmMessageDisplayLimitReached =>
      'O restante desta mensagem não é apresentado.';

  @override
  String get profileCompleteYourProfile => 'Complete seu perfil';

  @override
  String get profileCompleteSubtitle =>
      'Adicione seu nome, bio e foto para começar';

  @override
  String get profilePleaseTryAgain => 'Por favor, tente novamente';

  @override
  String get profileSecureYourAccount => 'Proteja sua conta';

  @override
  String get profileSecureSubtitle =>
      'Adicione e-mail e senha para recuperar sua conta em qualquer dispositivo';

  @override
  String get profileRetryButton => 'Tentar novamente';

  @override
  String get profileSessionExpired => 'Sessão expirada';

  @override
  String get profileSignInToRestore =>
      'Entre novamente para recuperar o acesso completo';

  @override
  String get profileSignInButton => 'Entrar';

  @override
  String get profileMaybeLaterLabel => 'Talvez depois';

  @override
  String get profileSecurePrimaryButton => 'Adicionar e-mail e senha';

  @override
  String get profileCompletePrimaryButton => 'Atualizar seu perfil';

  @override
  String get profileLoopsLabel => 'Loops';

  @override
  String get profileLikesLabel => 'Curtidas';

  @override
  String get profileMyLibraryLabel => 'Minha biblioteca';

  @override
  String get profileMessageLabel => 'Mensagem';

  @override
  String get profileShareLabel => 'Compartilhar perfil';

  @override
  String get profileDeletedAccountName => 'Conta excluída';

  @override
  String get inboxActionReportVanishedAccount => 'Denunciar esta conta';

  @override
  String get inboxActionBlockVanishedAccount => 'Bloquear esta conta';

  @override
  String get inboxActionUnblockVanishedAccount => 'Desbloquear esta conta';

  @override
  String get inboxBlockedVanishedAccount => 'Esta conta foi bloqueada';

  @override
  String get inboxUnblockedVanishedAccount => 'Esta conta foi desbloqueada';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Isso remove a conversa da sua caixa de entrada. Se essa pessoa te enviar mensagem de novo, uma nova conversa começa.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Esta conta foi excluída';

  @override
  String get profileUserFallback => 'usuário';

  @override
  String get profileLinkCopied => 'Link do perfil copiado';

  @override
  String get profileSetupEditProfileTitle => 'Editar perfil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Configura o teu perfil antes de adicionares um endereço NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Criar perfil';

  @override
  String get profileSetupBackLabel => 'Voltar';

  @override
  String get profileSetupAboutNostr => 'Sobre o Nostr';

  @override
  String get profileSetupProfilePublished => 'Perfil publicado com sucesso!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Salvar alterações?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Salve suas edições antes de sair, ou descarte e siga em frente.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Salvar alterações';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Descartar alterações';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Continuar editando';

  @override
  String get profileSetupCreateNewProfile => 'Criar novo perfil?';

  @override
  String get profileSetupNoExistingProfile =>
      'Não encontramos um perfil existente nos seus relays. Publicar vai criar um novo perfil. Continuar?';

  @override
  String get profileSetupPublishButton => 'Publicar';

  @override
  String get profileSetupUsernameTaken =>
      'Esse nome de usuário acabou de ser pego. Escolha outro.';

  @override
  String get profileSetupClaimFailed =>
      'Falha ao reivindicar o nome de usuário. Tente novamente.';

  @override
  String get profileSetupPublishFailed =>
      'Falha ao publicar perfil. Tente novamente.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Não foi possível acessar a rede. Verifique sua conexão e tente novamente.';

  @override
  String get profileSetupDisplayNameLabel => 'Nome de exibição';

  @override
  String get profileSetupDisplayNameRequired =>
      'Por favor, insira um nome de exibição';

  @override
  String get profileSetupBioLabel => 'Bio (opcional)';

  @override
  String get profileSetupWebsiteLabel => 'Site (opcional)';

  @override
  String get profileSetupPublicKeyLabel => 'Chave pública (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nome de usuário (opcional)';

  @override
  String get profileSetupUsernameHelper =>
      'Use só letras (a-z), números e hifens: isso vira seu endereço web, seunome.divine.video. Espaços e símbolos podem ir em \"Nome de exibição\".';

  @override
  String get profileSetupSaveButton => 'Salvar';

  @override
  String get profileSetupSavingButton => 'Salvando...';

  @override
  String get profileSetupImageUrlTitle => 'Adicionar URL da imagem';

  @override
  String get profileSetupImageSelectionFailed =>
      'Falha ao selecionar a imagem. Cole uma URL de imagem abaixo.';

  @override
  String get profileSetupImagesTypeGroup => 'imagens';

  @override
  String get cameraPickErrorPermissionDenied =>
      'O acesso à câmera está desligado. Ative nas Configurações para tirar uma foto.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'O acesso à câmera não é permitido neste dispositivo.';

  @override
  String get cameraPickErrorBusy =>
      'O seletor já está aberto. Feche e tente novamente.';

  @override
  String get cameraPickErrorGeneric =>
      'Não foi possível abrir a câmera. Tente novamente.';

  @override
  String get profileSetupGotItButton => 'Entendi';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Não foi possível enviar a imagem. Tente novamente mais tarde.';

  @override
  String get profileSetupUploadNetworkError =>
      'Erro de rede: verifique sua conexão com a internet e tente novamente.';

  @override
  String get profileSetupUploadAuthError =>
      'Erro de autenticação: tente sair e entrar novamente.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Arquivo muito grande: escolha uma imagem menor (máx. 10 MB).';

  @override
  String get profileSetupUploadServerError =>
      'Não foi possível enviar a imagem. Nossos servidores estão temporariamente indisponíveis. Tente novamente em instantes.';

  @override
  String get profileSetupBannerClearButton => 'Remover banner';

  @override
  String get profileSetupBannerChangeColor => 'Cor do banner';

  @override
  String get profileSetupChangeBannerTitle => 'Mudar banner';

  @override
  String get profileSetupBannerColorPickerTitle => 'Alterar a cor do banner';

  @override
  String get profileSetupBannerColorCustom => 'Personalizada';

  @override
  String get profileSetupBannerColorNone => 'Sem cor';

  @override
  String get profileSetupBannerColorLime => 'Lima';

  @override
  String get profileSetupBannerColorYellow => 'Amarelo';

  @override
  String get profileSetupBannerColorViolet => 'Violeta';

  @override
  String get profileSetupBannerColorPink => 'Rosa';

  @override
  String get profileSetupBannerColorOrange => 'Laranja';

  @override
  String get profileSetupBannerColorPurple => 'Roxo';

  @override
  String get profileSetupAvatarClearButton => 'Remover a foto';

  @override
  String get profileSetupImageTakePhoto => 'Tirar foto';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Carregar da galeria';

  @override
  String get profileSetupImagePasteLink => 'Colar um link de imagem';

  @override
  String get profileSetupEditAvatarLabel => 'Editar foto de perfil';

  @override
  String get profileSetupEditBannerLabel => 'Editar banner';

  @override
  String get profileSetupUsernameChecking => 'Verificando disponibilidade...';

  @override
  String get profileSetupUsernameAvailable => 'Nome de usuário disponível!';

  @override
  String get profileSetupUsernameTakenIndicator => 'Nome de usuário já em uso';

  @override
  String get profileSetupUsernameReserved => 'Nome de usuário reservado';

  @override
  String get profileSetupContactSupport => 'Contatar suporte';

  @override
  String get profileSetupCheckAgain => 'Verificar novamente';

  @override
  String get profileSetupUsernameBurned =>
      'Este nome de usuário não está mais disponível';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'São permitidos apenas letras (a-z), números e hifens';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'O nome de usuário não pode começar nem terminar com hífen';

  @override
  String get profileSetupUsernameInvalidLength =>
      'O nome de usuário deve ter de 3 a 63 caracteres';

  @override
  String get profileSetupUsernameNetworkError =>
      'Não foi possível verificar a disponibilidade. Tente novamente.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Formato de nome de usuário inválido';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Falha ao verificar a disponibilidade';

  @override
  String get profileSetupUsernameReservedTitle => 'Nome de usuário reservado';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'O nome $username está reservado. Diga por que ele deveria ser seu.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'Ex.: é minha marca, nome artístico, etc.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Já entrou em contato com o suporte? Toque em \"Verificar novamente\" para ver se foi liberado pra você.';

  @override
  String get profileSetupSupportRequestSent =>
      'Solicitação de suporte enviada! Retornaremos em breve.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Não foi possível abrir o e-mail. Envie para: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Enviar solicitação';

  @override
  String get profileSetupUseOwnNip05 => 'Usar seu próprio endereço NIP-05';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Um nome como voce@seudominio.com que aponta para sua conta Nostr. Não tem domínio próprio? Pode pular: seu nome de usuário divine.video já resolve.';

  @override
  String get profileSetupNip05AddressLabel => 'Endereço NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Formato NIP-05 inválido (ex.: nome@dominio.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Use o campo de nome de usuário acima para divine.video';

  @override
  String get nostrSettingsNip05Address => 'Endereço NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Use seu nome de usuário do divine.video ou aponte seu identificador para um endereço NIP-05 em um domínio que você controla.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Salvar NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 salvo';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Não foi possível salvar o NIP-05. Tente de novo.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Usar seu próprio NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'O NIP-05 liga um nome como voce@seudominio.com à sua identidade no Nostr. Você precisa controlar o domínio e hospedar um arquivo de verificação no caminho certo. Se estiver errado, as pessoas não te encontram e seu identificador verificado some. Continue só se já tiver configurado isso.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Continuar';

  @override
  String get profileSetupNip05ConfirmCancel => 'Cancelar';

  @override
  String get profileSetupProfilePicturePreview =>
      'Pré-visualização da foto de perfil';

  @override
  String get nostrInfoIntroBuiltOn => 'O Divine é construído sobre o Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' um protocolo aberto e resistente à censura que permite que as pessoas se comuniquem online sem depender de uma única empresa ou plataforma. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Quando você se cadastra no Divine, ganha uma nova identidade Nostr.';

  @override
  String get nostrInfoOwnership =>
      'O Nostr permite que você seja dono do seu conteúdo, identidade e grafo social, que podem ser usados em vários apps. O resultado é mais escolha, menos aprisionamento e uma internet social mais saudável e resiliente.';

  @override
  String get nostrInfoLingo => 'Termos do Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Seu endereço público no Nostr. É seguro compartilhar e permite que outras pessoas te encontrem, sigam ou te enviem mensagens pelos apps Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Sua chave privada e prova de propriedade. Ela dá controle total da sua identidade Nostr, então ';

  @override
  String get nostrInfoNsecWarning => 'mantenha sempre em segredo!';

  @override
  String get nostrInfoUsernameLabel =>
      'Nome de usuário Nostr (endereço NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Um nome legível (como @nome.divine.video) que aponta para sua npub. Ele torna sua identidade Nostr mais fácil de reconhecer e verificar, parecido com um endereço de e-mail.';

  @override
  String get nostrInfoLearnMoreAt => 'Saiba mais em ';

  @override
  String get nostrInfoGotIt => 'Entendi!';

  @override
  String get videoGridRefreshLabel => 'Procurando mais vídeos';

  @override
  String get videoGridOptionsTitle => 'Opções do vídeo';

  @override
  String get videoGridEditVideo => 'Editar vídeo';

  @override
  String get videoGridPinVideo => 'Fixar vídeo';

  @override
  String get videoGridUnpinVideo => 'Desafixar vídeo';

  @override
  String get videoGridDeleteVideo => 'Excluir vídeo';

  @override
  String get videoGridDeletingContent => 'Excluindo conteúdo...';

  @override
  String get exploreTabFeatured => 'Destaques';

  @override
  String get exploreTabClassics => 'Clássicos';

  @override
  String get exploreTabLatest => 'Recentes';

  @override
  String get exploreTabNew => 'Novos';

  @override
  String get exploreTabNewDiviners => 'Novos Diviners';

  @override
  String get exploreTabPopular => 'Populares';

  @override
  String get exploreTabCategories => 'Categorias';

  @override
  String get exploreTabForYou => 'Para você';

  @override
  String get exploreTabLists => 'Listas';

  @override
  String get exploreTabIntegratedApps => 'Apps integrados';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Patrocinado por $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, com patrocínio';
  }

  @override
  String get featuredTabEmpty => 'Ainda não tem nada aqui. Volte em breve.';

  @override
  String get featuredTabLoadFailed => 'Não foi possível carregar esta coleção.';

  @override
  String get featuredTabRetry => 'Tentar de novo';

  @override
  String get exploreNoVideosAvailable => 'Nenhum vídeo disponível';

  @override
  String get exploreErrorLoadingLists =>
      'Erro ao carregar listas. Por favor, tente novamente.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos novos',
      one: '$count vídeo novo',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Reproduzir vídeo';

  @override
  String get videoPlayerMute => 'Silenciar vídeo';

  @override
  String get videoPlayerUnmute => 'Ativar som do vídeo';

  @override
  String get videoPlayerTapHint =>
      'Toque para reproduzir ou pausar. Toque duplo para curtir.';

  @override
  String get videoSettingsMenuOpen => 'Abrir configurações de reprodução';

  @override
  String get videoSettingsMenuClose => 'Fechar configurações de reprodução';

  @override
  String get videoSettingsCaptionsEnable => 'Ativar legendas';

  @override
  String get videoSettingsCaptionsDisable => 'Desativar legendas';

  @override
  String get videoSettingsAutoAdvanceOn => 'Avanço automático ativado';

  @override
  String get videoSettingsAutoAdvanceOff => 'Avanço automático desativado';

  @override
  String get videoSettingsCaptionsOn => 'Legendas ativadas';

  @override
  String get videoSettingsCaptionsOff => 'Legendas desativadas';

  @override
  String get videoSettingsReactionsOn => 'Reações ativadas';

  @override
  String get videoSettingsReactionsOff => 'Reações desativadas';

  @override
  String get videoSettingsReactionsEnable => 'Mostrar reações';

  @override
  String get videoSettingsReactionsDisable => 'Ocultar reações';

  @override
  String get feedReactionDismiss => 'Ocultar reação';

  @override
  String get feedReactionOpenComment => 'Abrir nos comentários';

  @override
  String get contentWarningLabel => 'Aviso de conteúdo';

  @override
  String get contentWarningNudity => 'Nudez';

  @override
  String get contentWarningSexualContent => 'Conteúdo sexual';

  @override
  String get contentWarningPornography => 'Pornografia';

  @override
  String get contentWarningGraphicMedia => 'Mídia gráfica';

  @override
  String get contentWarningViolence => 'Violência';

  @override
  String get contentWarningSelfHarm => 'Automutilação';

  @override
  String get contentWarningDrugUse => 'Uso de drogas';

  @override
  String get contentWarningAlcohol => 'Álcool';

  @override
  String get contentWarningTobacco => 'Tabaco';

  @override
  String get contentWarningGambling => 'Jogos de azar';

  @override
  String get contentWarningProfanity => 'Palavrões';

  @override
  String get contentWarningFlashingLights => 'Luzes piscantes';

  @override
  String get contentWarningAiGenerated => 'Gerado por IA';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Conteúdo sensível';

  @override
  String get contentWarningDescNudity => 'Contém nudez ou nudez parcial';

  @override
  String get contentWarningDescSexual => 'Contém conteúdo sexual';

  @override
  String get contentWarningDescPorn => 'Contém conteúdo pornográfico explícito';

  @override
  String get contentWarningDescGraphicMedia =>
      'Contém imagens gráficas ou perturbadoras';

  @override
  String get contentWarningDescViolence => 'Contém conteúdo violento';

  @override
  String get contentWarningDescSelfHarm => 'Contém referências à automutilação';

  @override
  String get contentWarningDescDrugs => 'Contém conteúdo relacionado a drogas';

  @override
  String get contentWarningDescAlcohol =>
      'Contém conteúdo relacionado a álcool';

  @override
  String get contentWarningDescTobacco =>
      'Contém conteúdo relacionado a tabaco';

  @override
  String get contentWarningDescGambling =>
      'Contém conteúdo relacionado a jogos de azar';

  @override
  String get contentWarningDescProfanity => 'Contém linguagem forte';

  @override
  String get contentWarningDescFlashingLights =>
      'Contém luzes piscantes (aviso de fotossensibilidade)';

  @override
  String get contentWarningDescAiGenerated => 'Este conteúdo foi gerado por IA';

  @override
  String get contentWarningDescSpoiler => 'Contém spoilers';

  @override
  String get contentWarningDescContentWarning =>
      'O criador marcou isso como sensível';

  @override
  String get contentWarningDescDefault => 'O criador sinalizou este conteúdo';

  @override
  String get contentWarningDetailsTitle => 'Avisos de conteúdo';

  @override
  String get contentWarningDetailsSubtitle =>
      'O criador aplicou os seguintes rótulos:';

  @override
  String get contentWarningManageFilters => 'Gerenciar filtros de conteúdo';

  @override
  String get contentWarningViewAnyway => 'Ver mesmo assim';

  @override
  String get contentWarningReportContentTooltip => 'Denunciar conteúdo';

  @override
  String get contentWarningBlockUserTooltip => 'Bloquear usuário';

  @override
  String get contentWarningBlockedTitle => 'Conteúdo bloqueado';

  @override
  String get contentWarningBlockedPolicy =>
      'Este conteúdo foi bloqueado por violar as políticas.';

  @override
  String get contentWarningNoticeTitle => 'Aviso de conteúdo';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Conteúdo potencialmente nocivo';

  @override
  String get contentWarningView => 'Ver';

  @override
  String get contentWarningReportAction => 'Denunciar';

  @override
  String get contentWarningHideAllLikeThis => 'Ocultar todo conteúdo parecido';

  @override
  String get contentWarningNoFilterYet =>
      'Ainda não há filtro salvo para este aviso.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Vamos ocultar posts assim a partir de agora.';

  @override
  String get communitySuggestTitle => 'Ajude a classificar este vídeo';

  @override
  String get communitySuggestSubtitle =>
      'Faltando um aviso de conteúdo? Sua sugestão é pública, assinada e não pode ser retirada.';

  @override
  String get communitySuggestSubmit => 'Sugerir';

  @override
  String get communitySuggestSuccess => 'Obrigado. Sua sugestão foi enviada.';

  @override
  String get communitySuggestFailure =>
      'Não foi possível enviar sua sugestão. Tente novamente.';

  @override
  String get communitySuggestAlready => 'Você já sugeriu';

  @override
  String get videoErrorNotFound => 'Vídeo não encontrado';

  @override
  String get videoErrorPlayback => 'Erro na reprodução do vídeo';

  @override
  String get videoErrorAgeRestricted => 'Conteúdo com restrição de idade';

  @override
  String get videoErrorUnavailable => 'Vídeo indisponível';

  @override
  String get videoErrorUnavailableBody =>
      'Este vídeo não está disponível no momento.';

  @override
  String get videoErrorRetry => 'Tentar novamente';

  @override
  String get videoErrorContentRestricted => 'Conteúdo restrito';

  @override
  String get videoErrorContentRestrictedBody =>
      'Este vídeo foi removido por violar nossas regras de conteúdo.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifique sua idade para ver este vídeo.';

  @override
  String get videoErrorSkip => 'Pular';

  @override
  String get videoErrorVerifyAgeButton => 'Verificar idade';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Não foi possível verificar sua idade. Por favor, tente novamente.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Não foi possível iniciar este vídeo. Tente novamente.';

  @override
  String get videoErrorAdultContentLocked =>
      'Este vídeo está disponível apenas para adultos.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Tempo de verificação esgotado. Verifique sua conexão ou tente novamente em breve.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'O conteúdo adulto está desativado';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Ative nos seus filtros de conteúdo para assistir a este vídeo.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Abrir filtros de conteúdo';

  @override
  String get videoDetailLoadError => 'Falha ao carregar o vídeo';

  @override
  String get videoDetailLoadErrorBody =>
      'Alguma coisa deu errado no caminho. Tenta de novo.';

  @override
  String get videoDetailNotFoundBody =>
      'Pode ter sido apagado, estar fora de alcance ou escondido pelas tuas definições.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Seus dados locais foram corrompidos';

  @override
  String get databaseCorruptionBody =>
      'Feche o Divine e abra de novo — a gente conserta automaticamente. A gente salva o que der dos seus rascunhos e clipes, o resto recarrega.';

  @override
  String get databaseCorruptionCloseButton => 'Fechar o Divine';

  @override
  String get videoDetailContextTitle => 'Vídeo compartilhado';

  @override
  String get videoDetailCloseSemanticLabel => 'Fechar reprodutor de vídeo';

  @override
  String get videoFollowButtonFollow => 'Seguir';

  @override
  String get audioAttributionOriginalSound => 'Som original';

  @override
  String get audioAttributionUnavailableSound => 'Som indisponível';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'com @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'com @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colaboradores',
      one: '$count colaborador',
    );
    return '$_temp0. Toque para ver o perfil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Pendente';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Colaborador pendente';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending pendente(s))';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Toque para ver o perfil.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Toque para ver vídeos com esta hashtag.';
  }

  @override
  String get listAttributionFallback => 'Lista';

  @override
  String get shareVideoLabel => 'Compartilhar vídeo';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Não foi possível enviar para $recipientName';
  }

  @override
  String get shareFailedToSend => 'Falha ao enviar vídeo';

  @override
  String get shareAddedToBookmarks => 'Adicionado aos favoritos';

  @override
  String get shareRemovedFromBookmarks => 'Removido dos favoritos';

  @override
  String get shareFailedToAddBookmark => 'Falha ao adicionar aos favoritos';

  @override
  String get shareFailedToRemoveBookmark => 'Falha ao remover dos favoritos';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Não deu para desbloquear seus favoritos privados, então nada mudou. Tente de novo daqui a pouco.';

  @override
  String get shareActionFailed => 'A ação falhou';

  @override
  String get shareWithTitle => 'Compartilhar com';

  @override
  String get shareFindPeople => 'Encontrar pessoas';

  @override
  String get shareFindPeopleMultiline => 'Encontrar\npessoas';

  @override
  String get shareDeliveryFailed => 'Ainda não foi possível enviar';

  @override
  String shareDeliveryHeld(String name) {
    return 'Será enviado quando for possível contactar $name';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Enviado';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name selecionado';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Enviar para $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Toque para enviar. Toque e segure para adicionar uma mensagem.';

  @override
  String get shareMessageHint => 'Adicione uma mensagem opcional...';

  @override
  String get videoActionUnlike => 'Descurtir vídeo';

  @override
  String get videoActionLike => 'Curtir vídeo';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Curtir';

  @override
  String get videoActionRepostLabel => 'Repostar';

  @override
  String get videoActionShareLabel => 'Compartilhar';

  @override
  String get videoActionReportLabel => 'Denunciar';

  @override
  String get videoActionReport => 'Denunciar vídeo';

  @override
  String get videoActionSave => 'Salvar vídeo';

  @override
  String get videoActionEdit => 'Editar vídeo';

  @override
  String get videoActionAboutLabel => 'Sobre';

  @override
  String get videoActionEnableAutoAdvance => 'Ativar avanço automático';

  @override
  String get videoActionDisableAutoAdvance => 'Desativar avanço automático';

  @override
  String get videoActionRemoveRepost => 'Remover repost';

  @override
  String get videoActionRepost => 'Repostar vídeo';

  @override
  String get videoActionViewComments => 'Ver comentários';

  @override
  String get videoActionMoreOptions => 'Mais opções';

  @override
  String get videoEngagementLikersTitle => 'Curtido por';

  @override
  String get videoEngagementRepostersTitle => 'Repostado por';

  @override
  String get videoEngagementLikersEmpty => 'Ainda sem curtidas';

  @override
  String get videoEngagementRepostersEmpty => 'Ainda sem reposts';

  @override
  String get videoEngagementLoadFailed => 'Não foi possível carregar a lista';

  @override
  String get videoEngagementListIncomplete => 'Não foi possível carregar todos';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Abrir detalhes do vídeo';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Abrir detalhes do vídeo';

  @override
  String get videoOverlayCommentBarHint => 'Adicionar comentário...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Adicionar um comentário';

  @override
  String get videoOverlayCommentBarSendLabel => 'Enviar comentário';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Comentário publicado';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Não foi possível publicar o comentário';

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
  String get metadataBadgeNotDivine => 'Não-Divine';

  @override
  String get metadataBadgeHumanMade => 'Feito por humano';

  @override
  String get metadataSoundsLabel => 'Sons';

  @override
  String get metadataLinksLabel => 'Links';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Sticker de link, abre $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Sticker de playlist, abre $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Sticker de desafio, abre $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Sticker de menção, abre o perfil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Sticker de hashtag, abre #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Sticker de som, abre o som';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Sticker de local, abre $place em um mapa';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Sticker de contagem regressiva, cria um lembrete';

  @override
  String get videoStickerReplySemanticLabel =>
      'Sticker de resposta, abre o que este vídeo responde';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Sticker de turma, mostra quem está neste vídeo';

  @override
  String get videoStickerCrewSheetTitle => 'Neste vídeo';

  @override
  String get videoStickerCrewSheetEmpty => 'Ninguém para mostrar aqui.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      many: '$count dias',
      one: '$count dia',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Lembrete criado. A gente avisa quando chegar a hora.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Lembrete removido.';

  @override
  String get videoStickerCountdownOver =>
      'Esta contagem regressiva já terminou.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Ative as notificações do Divine para receber o lembrete.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Chegou a hora! A contagem regressiva que você salvou acabou de terminar.';

  @override
  String get videoStickerRsvpButton => 'Eu vou';

  @override
  String get videoStickerRsvpGoingButton => 'Você vai';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vão',
      many: '$count vão',
      one: '$count vai',
      zero: 'Ninguém ainda',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count vão';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Eu vou: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Entre para confirmar presença.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Participar de eventos não está disponível para sua conta.';

  @override
  String get videoStickerRsvpFailed => 'Não foi enviado. Tente de novo.';

  @override
  String get videoStickerRsvpJoined =>
      'Presença confirmada! A gente te lembra quando começar.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Está começando. Você disse que ia.';

  @override
  String get videoStickerQuizRightAnswer => 'Resposta certa';

  @override
  String get videoStickerQuizWrongAnswer => 'Resposta errada';

  @override
  String get videoStickerPollSignInToVote => 'Entre para votar.';

  @override
  String get videoStickerPollNotReady =>
      'Ainda conectando. Tente de novo em instantes.';

  @override
  String get videoStickerPollVoteFailed =>
      'Seu voto não foi enviado. Tente de novo.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Os votos são públicos. Qualquer pessoa pode ver o que você escolheu.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votos',
      many: '$count de votos',
      one: '$count voto',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Toque para responder';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Responder: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Sua vez';

  @override
  String get videoStickerAddYoursWatchSeries => 'Assista à série';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Assista à série: $prompt';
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
    return 'Série $seriesName, episódio $episode de $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ep. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Episódio $episode';
  }

  @override
  String get seriesStripLabel => 'Episódios';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episódio $episode, assistido';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episódio $episode, em reprodução';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episódio $episode, ainda não assistido';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episódio $episode, novo';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episódio $episode, indisponível';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episódios',
      many: '$formatted episódios',
      one: '$formatted episódio',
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
  String get seriesSheetSeriesPage => 'Página da série';

  @override
  String get seriesSheetPlaying => 'Reproduzindo';

  @override
  String get seriesSheetNew => 'Novo';

  @override
  String get seriesStripShowAllEpisodes => 'Ver todos os episódios';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Vai começar pelo ep. $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Começar pelo ep. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Receber notificação quando o episódio $episode sair';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Vamos avisar você quando saírem novos episódios.';

  @override
  String get seriesShelfTitle => 'Séries';

  @override
  String get seriesShelfSeeAll => 'Ver todas';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Até o ep. $episode de $total';
  }

  @override
  String get seriesShelfEmpty => 'Ainda não há séries';

  @override
  String get exploreTabSeries => 'Séries';

  @override
  String get seriesDiscoveryEmptyTitle => 'Ainda não há séries';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Quando criadores começarem a postar episódios, as séries deles aparecem aqui.';

  @override
  String get seriesDiscoveryErrorTitle => 'Não foi possível carregar as séries';

  @override
  String get seriesDiscoveryErrorBody =>
      'Verifique sua conexão e tente novamente.';

  @override
  String get seriesDiscoveryRetry => 'Tentar novamente';

  @override
  String get seriesDiscoveryLoadingLabel => 'Carregando séries';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episódio $episode, o próximo';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Não foi possível criar sua série. Verifique sua conexão e tente novamente.';

  @override
  String get videoSeriesPartTooShort =>
      'Antes de publicar, faça cada episódio durar pelo menos meio segundo.';

  @override
  String get videoSeriesScheduled =>
      'Uma série 60s sai na hora, então não pode ter horário de publicação. Mude o horário para “Agora”.';

  @override
  String get videoMetadataSeriesLabel => 'Série';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Escolher uma série';

  @override
  String get videoMetadataSeriesNone => 'Nenhum';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · publicado como Ep. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Série sem título';

  @override
  String get videoSeriesPickerTitle => 'Adicionar a uma série';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios',
      many: '$count de episódios',
      one: '$count episódio',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'este vídeo vira o Ep. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'seria o Ep. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Sem série';

  @override
  String get seriesAddEpisodesAction => 'Adicionar episódios';

  @override
  String get seriesAddEpisodesHint =>
      'Toque nos vídeos na ordem em que eles devem passar.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adicionar $count episódios',
      many: 'Adicionar $count de episódios',
      one: 'Adicionar $count episódio',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios adicionados',
      many: '$count de episódios adicionados',
      one: '$count episódio adicionado',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Não foi possível adicionar $count vídeos. Tente novamente.',
      many: 'Não foi possível adicionar $count de vídeos. Tente novamente.',
      one: 'Não foi possível adicionar $count vídeo. Tente novamente.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Não há outros vídeos para adicionar';

  @override
  String get seriesCreateNext => 'Avançar';

  @override
  String get seriesCreateSkip => 'Pular';

  @override
  String get seriesCreateEmptyTitle => 'Adicionar episódios depois?';

  @override
  String get seriesCreateEmptyBody =>
      'Séries vazias não aparecem em Explorar nem no seu perfil público. Qualquer pessoa com o link pode abri-las.';

  @override
  String get seriesManageEpisodesTitle => 'Gerenciar episódios';

  @override
  String get seriesManageEpisodesEmpty => 'Nenhum episódio restante';

  @override
  String get seriesManageEpisodesSuccess => 'Episódios atualizados';

  @override
  String get seriesManageEpisodesFailure =>
      'Não foi possível salvar suas alterações. Tente novamente.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Publicado em $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Remover o episódio $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Remover o episódio $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Ele sai da série quando você salvar. O vídeo não será excluído.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Remover';

  @override
  String get seriesMoveEpisodesTitle => 'Mover para esta série?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos são episódios de outra série. Eles vão sair dela.',
      many:
          '$count de vídeos são episódios de outra série. Eles vão sair dela.',
      one: '$count vídeo é episódio de outra série. Ele vai sair dela.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Mover';

  @override
  String get videoSeriesNewSeries => 'Nova série';

  @override
  String get videoSeriesNameLabel => 'Nome da série';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Tags dos episódios';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Novos episódios começam com essas tags. Você ainda pode mudá-las em cada post.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participações',
      many: '$count de participações',
      one: '$count participação',
      zero: 'Comece você',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count participações';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Ver quem participou';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Sua vez: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respostas',
      many: '$count de respostas',
      one: '$count resposta',
      zero: 'Nenhuma resposta ainda',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count respostas';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assistir a $count respostas em vídeo',
      many: 'Assistir a $count de respostas em vídeo',
      one: 'Assistir a $count resposta em vídeo',
      zero: 'Respostas em vídeo, nenhuma ainda',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Assistir a $count respostas em vídeo';
  }

  @override
  String get videoStickerQuestionSignIn => 'Entre para responder.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Responder perguntas não está disponível para sua conta.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Responder';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Sua resposta';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Só $name vê sua resposta. Essa pessoa pode compartilhá-la em um vídeo, sem o seu nome.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Enviar';

  @override
  String get videoStickerQuestionAnswerSent => 'Resposta enviada.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Essa resposta é longa demais para enviar.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Sua resposta não foi enviada. Tente de novo.';

  @override
  String get videoStickerAddYoursSignIn => 'Entre para participar.';

  @override
  String get videoStickerRepliesManageTitle => 'Respostas em vídeo';

  @override
  String get videoStickerRepliesEmpty => 'Nenhuma resposta em vídeo ainda.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Não foi possível carregar as respostas.';

  @override
  String get videoStickerRepliesRetry => 'Tentar novamente';

  @override
  String get videoStickerRepliesPin => 'Fixar';

  @override
  String get videoStickerRepliesUnpin => 'Desafixar';

  @override
  String get videoStickerRepliesHide => 'Ocultar';

  @override
  String get videoStickerRepliesShow => 'Mostrar';

  @override
  String get videoStickerRepliesPinned => 'Fixada';

  @override
  String get videoStickerRepliesHidden => 'Oculta';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Não foi possível salvar. Tente de novo.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Assistir à resposta de $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Este link abre fora do Divine. Confira o endereço antes de continuar.';

  @override
  String get metadataOriginalSound => 'Som original';

  @override
  String get metadataVerificationLabel => 'Verificação';

  @override
  String get metadataDeviceAttestation => 'Atestação do dispositivo';

  @override
  String get metadataPgpSignature => 'Assinatura PGP';

  @override
  String get metadataC2paCredentials => 'Credenciais de conteúdo C2PA';

  @override
  String get metadataProofManifest => 'Manifesto de prova';

  @override
  String get metadataVerificationInfoTooltip =>
      'O que significam essas verificações?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle =>
      'O que significam essas verificações';

  @override
  String get metadataVerificationInfoIntro =>
      'Uma marca indica que essa parte da prova passou na verificação.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Uma atestação válida do dispositivo pode demonstrar que foi o verdadeiro app do Divine que processou este arquivo. Isso não mostra como as imagens foram filmadas.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Uma assinatura PGP válida ajuda a comprovar que o vídeo finalizado não mudou desde que foi assinado.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Um registro de origem no padrão do setor, que viaja dentro do arquivo — então apps além do Divine também conseguem verificar.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'O registro do ProofMode publicado com o vídeo: a impressão digital do arquivo e as provas que a acompanham.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Se faltar uma marca, não conseguimos confirmar essa parte. Isso não significa que o vídeo seja falso.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Saiba mais em $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: verificação aprovada';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: verificação não confirmada';
  }

  @override
  String get metadataCreatorLabel => 'Criador';

  @override
  String get metadataCollaboratorsLabel => 'Colaboradores';

  @override
  String get metadataInspiredByLabel => 'Inspirado em';

  @override
  String get metadataRepostedByLabel => 'Repostado por';

  @override
  String get metadataInListsLabel => 'Em listas';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count mais',
      many: '+$count mais',
      one: '+$count mais',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Ver todas';

  @override
  String get videoListsTitle => 'Listas com este vídeo';

  @override
  String get videoListsEmpty => 'Nenhuma lista pública encontrada';

  @override
  String get videoListsIncomplete =>
      'Mostrando as listas atualizadas mais recentemente.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count mais';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loops';
  }

  @override
  String get metadataLikesLabel => 'Curtidas';

  @override
  String get metadataCommentsLabel => 'Comentários';

  @override
  String get metadataRepostsLabel => 'Reposts';

  @override
  String get metadataVineStatsLabel => 'No Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loops · $likes curtidas · $comments comentários · $reposts reposts';
  }

  @override
  String get metadataDivineStatsLabel => 'No Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views visualizações · $likes curtidas · $comments comentários · $reposts reposts';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes curtidas · $comments comentários · $reposts reposts';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Publicado em $date';
  }

  @override
  String get devOptionsTitle => 'Opções do desenvolvedor';

  @override
  String get devOptionsDisableDeveloperMode =>
      'Desativar modo de desenvolvedor';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Ocultar opções de desenvolvedor das configurações';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Modo de desenvolvedor desativado';

  @override
  String get devOptionsShorebirdTitle => 'Patches do Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Patch em execução';

  @override
  String get devOptionsShorebirdNoPatch => 'Nenhum patch instalado';

  @override
  String get devOptionsShorebirdUnavailable => 'Indisponível nesta compilação';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Os patches só funcionam em uma compilação criada com shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Lendo o estado do patch…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Canal de testes ainda não verificado.';

  @override
  String get devOptionsShorebirdCheck => 'Verificar canal de testes';

  @override
  String get devOptionsShorebirdApply => 'Aplicar patch de testes';

  @override
  String get devOptionsShorebirdUseStable => 'Voltar às atualizações estáveis';

  @override
  String get devOptionsShorebirdChecking => 'Verificando o canal de testes…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Há um patch de testes pronto para aplicar.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Nenhum patch de testes para esta versão.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Baixado. Reinicie o app para carregá-lo.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Há uma reversão pronta. Reinicie para voltar à versão base.';

  @override
  String get devOptionsShorebirdApplying => 'Baixando e instalando…';

  @override
  String get devOptionsShorebirdApplied =>
      'Instalado. Reinicie o app para carregá-lo.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Nada foi instalado. Verifique o canal de testes e tente novamente.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Selecionando o canal estável…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Canal estável selecionado. Reinicie o app para verificar se há um patch estável.';

  @override
  String get devOptionsShorebirdFailure =>
      'Não funcionou. Verifique os registros para mais detalhes.';

  @override
  String get devOptionsPageLoadTimes => 'Tempos de carregamento de página';

  @override
  String get devOptionsNoPageLoads =>
      'Nenhum carregamento de página registrado ainda.\nNavegue pelo app para ver os dados de tempo.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Visível: ${visibleMs}ms  |  Dados: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Telas mais lentas';

  @override
  String get devOptionsVideoPlaybackFormat => 'Formato de reprodução de vídeo';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Trocar ambiente?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Trocar para $envName?\n\nIsso vai limpar o cache de vídeos e reconectar ao novo relay.';
  }

  @override
  String get devOptionsCancel => 'Cancelar';

  @override
  String get devOptionsSwitch => 'Trocar';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Trocado para $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Trocado para $formatName — cache limpo';
  }

  @override
  String get featureFlagTitle => 'Feature flags';

  @override
  String get featureFlagResetAllTooltip =>
      'Redefinir todas as flags para o padrão';

  @override
  String get featureFlagError => 'Erro';

  @override
  String get relaySettingsTitle => 'Relays';

  @override
  String get relaySettingsInfoTitle =>
      'O Divine é um sistema aberto - você controla suas conexões';

  @override
  String get relaySettingsInfoDescription =>
      'Estes relays distribuem seu conteúdo pela rede descentralizada Nostr. Você pode adicionar ou remover relays como quiser.';

  @override
  String get relaySettingsLearnMoreNostr => 'Saiba mais sobre o Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Encontre relays públicos em nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'App não funcional';

  @override
  String get relaySettingsRequiresRelay =>
      'O Divine precisa de pelo menos um relay para carregar vídeos, publicar conteúdo e sincronizar dados.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Restaurar relay padrão';

  @override
  String get relaySettingsAddCustomRelay => 'Adicionar relay personalizado';

  @override
  String get relaySettingsAddRelay => 'Adicionar relay';

  @override
  String get relaySettingsRetry => 'Tentar novamente';

  @override
  String get relaySettingsNoStats => 'Ainda não há estatísticas disponíveis';

  @override
  String get relaySettingsConnection => 'Conexão';

  @override
  String get relaySettingsConnected => 'Conectado';

  @override
  String get relaySettingsDisconnected => 'Desconectado';

  @override
  String get relaySettingsSessionDuration => 'Duração da sessão';

  @override
  String get relaySettingsLastConnected => 'Última conexão';

  @override
  String get relaySettingsDisconnectedLabel => 'Desconectado';

  @override
  String get relaySettingsReason => 'Motivo';

  @override
  String get relaySettingsActiveSubscriptions => 'Assinaturas ativas';

  @override
  String get relaySettingsTotalSubscriptions => 'Total de assinaturas';

  @override
  String get relaySettingsEventsReceived => 'Eventos recebidos';

  @override
  String get relaySettingsEventsSent => 'Eventos enviados';

  @override
  String get relaySettingsRequestsThisSession => 'Solicitações nesta sessão';

  @override
  String get relaySettingsFailedRequests => 'Solicitações falhas';

  @override
  String get relaySettingsLoadingRelayInfo =>
      'Carregando informações do relay...';

  @override
  String get relaySettingsAboutRelay => 'Sobre o relay';

  @override
  String get relaySettingsSupportedNips => 'NIPs suportados';

  @override
  String get relaySettingsSoftware => 'Software';

  @override
  String get relaySettingsViewWebsite => 'Ver site';

  @override
  String get relaySettingsRemoveRelayTitle => 'Remover relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Tem certeza que quer remover este relay?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Remover o relay do Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Remover o relay do Divine vai piorar a experiência no app. Vídeos, publicações e sincronização podem ficar menos confiáveis. Isso só deve ser feito por usuários experientes em Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Remover relay';

  @override
  String get relaySettingsCancel => 'Cancelar';

  @override
  String get relaySettingsRemove => 'Remover';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay removido: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Falha ao remover o relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Forçando reconexão do relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Conectado a $count relay(s)!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Falha ao conectar aos relays. Verifique sua conexão de rede.';

  @override
  String get relaySettingsStillConnecting =>
      'Ainda conectando aos relays. Aguarde um momento.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Salvo neste dispositivo. Vamos sincronizar com sua conta quando a publicação voltar a funcionar.';

  @override
  String get relaySettingsAddRelayTitle => 'Adicionar relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Digite a URL WebSocket do relay que você quer adicionar:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Navegue por relays públicos em nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Adicionar';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay adicionado: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Falha ao adicionar o relay. Verifique a URL e tente novamente.';

  @override
  String get relaySettingsInvalidUrl =>
      'A URL do relay deve começar com wss:// ou ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'A URL do relay precisa usar wss:// (ws:// só é permitido em localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay padrão restaurado: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Falha ao restaurar o relay padrão. Verifique sua conexão de rede.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'Não foi possível abrir o navegador';

  @override
  String get relaySettingsFailedToOpenLink => 'Falha ao abrir o link';

  @override
  String get relaySettingsExternalRelay => 'Relay externo';

  @override
  String get relaySettingsNotConnected => 'Não conectado';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Desconectado há $duration';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count inscrições';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count eventos';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return 'há $duration';
  }

  @override
  String get nostrSettingsIntro =>
      'O Divine usa o protocolo Nostr para publicação descentralizada. Seu conteúdo vive nos relays que você escolher, e suas chaves são sua identidade.';

  @override
  String get nostrSettingsSectionNetwork => 'Rede';

  @override
  String get nostrSettingsSectionAccount => 'Conta';

  @override
  String get nostrSettingsSectionDangerZone => 'Zona de perigo';

  @override
  String get nostrSettingsRelays => 'Relays';

  @override
  String get nostrSettingsRelaysSubtitle => 'Gerenciar conexões de relay Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnóstico de relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Depure conectividade de relay e problemas de rede';

  @override
  String get nostrSettingsMediaServers => 'Servidores de mídia';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Configurar servidores de upload Blossom';

  @override
  String get settingsDeveloperOptions => 'Opções de desenvolvedor';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Seletor de ambiente e opções de depuração';

  @override
  String get nostrSettingsKeyManagement => 'Gerenciamento de chaves';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Exporte, faça backup e restaure suas chaves Nostr';

  @override
  String get nostrSettingsClientAttribution => 'Atribuição do cliente';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Inclua uma tag de cliente Divine nos eventos que você publica para que outros apps Nostr possam atribuí-los corretamente. Sem ela, as denúncias que você envia têm menos peso quando nossos moderadores as analisam. Listas que você salva sem ela não aparecem em Explorar.';

  @override
  String get nostrSettingsMoveAccount => 'Mover sua conta';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Baixe seu arquivo e mova suas publicações e vídeos para outro relay ou servidor de mídia.';

  @override
  String get nostrSettingsRemoveKeys => 'Remover chaves do dispositivo';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Apague sua chave privada apenas deste dispositivo. Seu conteúdo continua nos relays, mas você vai precisar do backup da nsec para acessar sua conta de novo.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Não foi possível remover esta conta deste dispositivo. Tente novamente.';

  @override
  String get nostrSettingsDeleteAccount => 'Excluir conta e dados';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Envia solicitações de exclusão do seu conteúdo e desconecta você neste dispositivo. Relays, clientes, índices de busca e outros dispositivos conectados podem manter cópias.';

  @override
  String get relayDiagnosticTitle => 'Diagnósticos de relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Atualizar diagnósticos';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Última atualização: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Status do relay';

  @override
  String get relayDiagnosticInitialized => 'Inicializado';

  @override
  String get relayDiagnosticReady => 'Pronto';

  @override
  String get relayDiagnosticNotInitialized => 'Não inicializado';

  @override
  String get relayDiagnosticDatabaseEvents => 'Eventos do banco de dados';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Assinaturas ativas';

  @override
  String get relayDiagnosticExternalRelays => 'Relays externos';

  @override
  String get relayDiagnosticConfigured => 'Configurado';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay(s)';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Conectado';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Eventos de vídeo';

  @override
  String get relayDiagnosticHomeFeed => 'Feed principal';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count vídeos';
  }

  @override
  String get relayDiagnosticDiscovery => 'Descoberta';

  @override
  String get relayDiagnosticLoading => 'Carregando';

  @override
  String get relayDiagnosticYes => 'Sim';

  @override
  String get relayDiagnosticNo => 'Não';

  @override
  String get relayDiagnosticTestDirectQuery => 'Testar consulta direta';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Conectividade de rede';

  @override
  String get relayDiagnosticRunNetworkTest => 'Executar teste de rede';

  @override
  String get relayDiagnosticBlossomServer => 'Servidor Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Testar todos os endpoints';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Erro';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'URL base';

  @override
  String get relayDiagnosticSummary => 'Resumo';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (média ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Retestar tudo';

  @override
  String get relayDiagnosticRetrying => 'Tentando novamente...';

  @override
  String get relayDiagnosticRetryConnection => 'Tentar reconectar';

  @override
  String get relayDiagnosticTroubleshooting => 'Solução de problemas';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Status verde = Conectado e funcionando\n• Status vermelho = Falha na conexão\n• Se o teste de rede falhar, verifique a conexão com a internet\n• Se os relays estiverem configurados mas não conectados, toque em \"Tentar reconectar\"\n• Tire uma captura desta tela para debug';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Todos os endpoints REST estão saudáveis!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Alguns endpoints REST falharam - veja os detalhes acima';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Encontrados $count eventos de vídeo no banco de dados';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Consulta falhou. Por favor, tente novamente.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Conectado a $count relay(s)!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Falha ao conectar a qualquer relay';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Tentativa de reconexão falhou. Por favor, tente novamente.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Conectado e autenticado';

  @override
  String get relayDiagnosticConnectedOnly => 'Conectado';

  @override
  String get relayDiagnosticNotConnected => 'Não conectado';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Nenhum relay configurado';

  @override
  String get relayDiagnosticFailed => 'Falhou';

  @override
  String get notificationSettingsTitle => 'Notificações';

  @override
  String get notificationSettingsResetTooltip => 'Redefinir para o padrão';

  @override
  String get notificationSettingsDelivery => 'Entrega';

  @override
  String get notificationSettingsDeliveryInstant => 'Na hora';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Cada notificação, no momento em que acontece';

  @override
  String get notificationSettingsDeliverySummarized => 'Resumida';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Menos avisos: juntamos curtidas e reposts e ficamos em silêncio à noite';

  @override
  String get notificationSettingsTypes => 'Tipos de notificação';

  @override
  String get notificationSettingsLikes => 'Curtidas';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Quando alguém curte seus vídeos';

  @override
  String get notificationSettingsComments => 'Comentários';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Quando alguém comenta nos seus vídeos';

  @override
  String get notificationSettingsFollows => 'Seguidores';

  @override
  String get notificationSettingsFollowsSubtitle =>
      'Quando alguém começa a te seguir';

  @override
  String get notificationSettingsMentions => 'Menções';

  @override
  String get notificationSettingsMentionsSubtitle => 'Quando você é mencionado';

  @override
  String get notificationSettingsReposts => 'Reposts';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Quando alguém reposta seus vídeos';

  @override
  String get notificationSettingsNewPosts => 'Novos vines';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Quando alguém que você acompanha posta';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Mostrar a atividade do novo post na Tela Bloqueada';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Visualizações, curtidas e comentários da primeira hora do seu post';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'As Atividades ao Vivo estão desativadas para o Divine em Configurações do iPhone';

  @override
  String get notificationSettingsActions => 'Ações';

  @override
  String get notificationSettingsMarkAllAsRead => 'Marcar tudo como lido';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Marcar todas as notificações como lidas';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Todas as notificações marcadas como lidas';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Falha ao marcar todas como lidas';

  @override
  String get notificationSettingsResetToDefaults =>
      'Configurações redefinidas para o padrão';

  @override
  String get notificationSettingsAbout => 'Sobre as notificações';

  @override
  String get notificationSettingsAboutDescription =>
      'As notificações são alimentadas pelo protocolo Nostr. Atualizações em tempo real dependem da sua conexão com os relays Nostr. Algumas notificações podem ter atrasos.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Mostrar apenas vídeos hospedados pelo Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Ocultar vídeos servidos de outros hosts de mídia';

  @override
  String get safetySettingsModeration => 'Moderação';

  @override
  String get safetySettingsBlockedUsers => 'Usuários bloqueados';

  @override
  String get safetySettingsAgeVerification => 'Verificação de idade';

  @override
  String get safetySettingsAgeConfirmation =>
      'Confirmo que tenho 18 anos ou mais';

  @override
  String get safetySettingsAgeRequired => 'Necessário para ver conteúdo adulto';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Libera os filtros de álcool, tabaco, drogas, linguagem obscena e jogos de azar. As configurações de conteúdo NSFW são gerenciadas em divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Bloqueado para a sua conta';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Sua conta ainda não foi confirmada, então esta configuração está em espera.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Tentar novamente';

  @override
  String get safetySettingsAgeCheckInProgress => 'Verificando...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Não dá para verificar sua conta agora. Tente de novo daqui a pouco.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Serviço oficial de moderação (ativado por padrão)';

  @override
  String get safetySettingsPeopleIFollow => 'Pessoas que eu sigo';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Assinar rótulos de pessoas que você segue';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Adicionar rótulo personalizado';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Digite a npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Adicionar rótulo personalizado';

  @override
  String get safetySettingsRemoveLabeler => 'Remover rótulo';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Digite o endereço npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Nenhum usuário bloqueado';

  @override
  String get safetySettingsUnblock => 'Desbloquear';

  @override
  String get safetySettingsUserUnblocked => 'Usuário desbloqueado';

  @override
  String get safetySettingsCancel => 'Cancelar';

  @override
  String get safetySettingsAdd => 'Adicionar';

  @override
  String get analyticsTitle => 'Estatísticas de criador';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnósticos';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Alternar diagnósticos';

  @override
  String get analyticsRetry => 'Tentar novamente';

  @override
  String get analyticsUnableToLoad =>
      'Não foi possível carregar as estatísticas.';

  @override
  String get analyticsServerUnavailable =>
      'As estatísticas de criador estão com problemas no servidor. Tente de novo daqui a pouco.';

  @override
  String get analyticsConnectionIssue =>
      'As estatísticas de criador não conseguiram se conectar. Confira sua conexão e tente de novo.';

  @override
  String get analyticsSignInRequired =>
      'Entre para ver as estatísticas de criador.';

  @override
  String get analyticsViewDataUnavailable =>
      'As visualizações estão indisponíveis no relay para esses posts. As métricas de curtidas/comentários/reposts continuam precisas.';

  @override
  String get analyticsViewDataTitle => 'Dados de visualização';

  @override
  String get analyticsOlderVideosMissing =>
      'Só os seus vídeos mais recentes entram nesta conta. Os mais antigos não carregaram.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Atualizado $time • Os scores usam curtidas, comentários, reposts e views/loops do Funnelcake quando disponíveis.';
  }

  @override
  String get analyticsVideos => 'Vídeos';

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
  String get analyticsViews => 'Visualizações';

  @override
  String get analyticsUniqueViewers => 'Espectadores únicos';

  @override
  String get analyticsInteractions => 'Interações';

  @override
  String get analyticsEngagement => 'Engajamento';

  @override
  String get analyticsFollowers => 'Seguidores';

  @override
  String get analyticsAvgPerPost => 'Média/Post';

  @override
  String get analyticsInteractionMix => 'Mix de interações';

  @override
  String get analyticsLikes => 'Curtidas';

  @override
  String get analyticsComments => 'Comentários';

  @override
  String get analyticsReposts => 'Reposts';

  @override
  String get analyticsPerformanceHighlights => 'Destaques de desempenho';

  @override
  String get analyticsMostViewed => 'Mais visto';

  @override
  String get analyticsMostDiscussed => 'Mais comentado';

  @override
  String get analyticsMostReposted => 'Mais repostado';

  @override
  String get analyticsNoVideosYet => 'Sem vídeos ainda';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Dados de visualização indisponíveis';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count visualizações';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count comentários';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count reposts';
  }

  @override
  String get analyticsTopContent => 'Conteúdo em destaque';

  @override
  String get analyticsPublishPrompt =>
      'Publique alguns vídeos para ver o ranking.';

  @override
  String get analyticsYourSounds => 'Seus sons';

  @override
  String get analyticsYourSoundsExplainer =>
      'Vídeos que usam cada um dos seus sons, desde sempre. Os mais usados primeiro.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Ainda não há sons. Envie um ou deixe seu áudio disponível para reutilização e veja até onde ele vai.';

  @override
  String get analyticsEngagementRateExplainer =>
      '% à direita = taxa de engajamento (interações divididas por visualizações).';

  @override
  String get analyticsEngagementRateNoViews =>
      'A taxa de engajamento precisa de dados de visualização; os valores aparecem como N/A até as visualizações estarem disponíveis.';

  @override
  String get analyticsEngagementLabel => 'Engajamento';

  @override
  String get analyticsViewsUnavailable => 'visualizações indisponíveis';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interações';
  }

  @override
  String get analyticsPostAnalytics => 'Estatísticas do post';

  @override
  String get analyticsOpenPost => 'Abrir post';

  @override
  String get analyticsStatsOnTheirWay => 'As estatísticas estão a caminho';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Ainda sem visualizações · no ar há $minutes min',
      many: 'Ainda sem visualizações · no ar há $minutes min',
      one: 'Ainda sem visualizações · no ar há $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Não encontramos estatísticas desta publicação';

  @override
  String get analyticsViewPost => 'Ver publicação';

  @override
  String get analyticsStopLiveActivity => 'Parar a atividade na Tela Bloqueada';

  @override
  String get analyticsRecentDailyInteractions => 'Interações diárias recentes';

  @override
  String get analyticsNoActivityYet => 'Ainda sem atividade neste período.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interações = curtidas + comentários + reposts por data do post.';

  @override
  String get analyticsDailyBarExplainer =>
      'O tamanho da barra é relativo ao seu dia de maior engajamento nesta janela.';

  @override
  String get analyticsAudienceSnapshot => 'Resumo do público';

  @override
  String analyticsFollowersCount(String count) {
    return 'Seguidores: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Seguindo: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Detalhes do público por fonte/geografia/hora vão aparecer conforme o Funnelcake adicionar endpoints de estatísticas de público.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Sobre seu número de seguidores';

  @override
  String get analyticsSocialCountsInfoTitle => 'Sobre seu número de seguidores';

  @override
  String get analyticsFollowerCountsBody =>
      'Seu número de seguidores mostra as pessoas que seguem você no Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Saiba mais';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Saiba mais em $url';
  }

  @override
  String get analyticsRetention => 'Retenção';

  @override
  String get analyticsRetentionWithViews =>
      'A curva de retenção e o detalhamento de tempo de visualização vão aparecer assim que os dados de retenção por segundo/faixa chegarem do Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Dados de retenção indisponíveis até que as estatísticas de visualização + tempo de reprodução sejam retornadas pelo Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnósticos';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Total de vídeos: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Com visualizações: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Sem visualizações: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Hidratado (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Hidratado (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Fontes: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Fontes que falharam: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Usar dados de fixture';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'Criar uma nova conta Divine';

  @override
  String get authCreateNewAccountShort => 'Criar nova conta';

  @override
  String get authSignInDifferentAccount => 'Entrar com outra conta';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Esta chave já está vinculada a uma conta do Divine. Entre com seu e-mail para recuperá-la.';

  @override
  String get authUseAnotherAccount => 'Usar outra conta';

  @override
  String authContinueAs(String displayName) {
    return 'Continuar como $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Seus rascunhos e clipes estão salvos nesta conta';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Entrar aqui vai esconder esses rascunhos e clipes';

  @override
  String get authWatchClassicsAsGuest =>
      'Assistir aos clássicos como visitante';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Termos de Serviço';

  @override
  String get authPrivacyPolicy => 'Política de Privacidade';

  @override
  String get authTermsAnd => ', e ';

  @override
  String get authSafetyStandards => 'Padrões de Segurança';

  @override
  String get authAmberNotInstalled => 'O app Amber não está instalado';

  @override
  String get authAmberConnectionFailed => 'Falha ao conectar com o Amber';

  @override
  String get authPasswordResetSent =>
      'Se existir uma conta com esse e-mail, um link de redefinição de senha foi enviado.';

  @override
  String get authSignInTitle => 'Entrar';

  @override
  String get authEmailLabel => 'E-mail';

  @override
  String get authPasswordLabel => 'Senha';

  @override
  String get authConfirmPasswordLabel => 'Confirmar senha';

  @override
  String get authEmailRequired => 'O e-mail é obrigatório';

  @override
  String get authEmailInvalid => 'Insira um e-mail válido';

  @override
  String get authPasswordRequired => 'A senha é obrigatória';

  @override
  String get authConfirmPasswordRequired => 'Confirme sua senha';

  @override
  String get authPasswordsDoNotMatch => 'As senhas não coincidem';

  @override
  String get authForgotPassword => 'Esqueceu a senha?';

  @override
  String get authImportNostrKey => 'Importar chave Nostr';

  @override
  String get authConnectSignerApp => 'Conectar com um app signer';

  @override
  String get authSignInWithAmber => 'Entrar com Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Entrar com extensão do navegador';

  @override
  String get authNip07ConnectionFailed =>
      'Não foi possível conectar à sua extensão do navegador.';

  @override
  String get authNip07ExtensionNotFound =>
      'Nenhuma extensão do navegador encontrada. Instale Alby, nos2x ou outra extensão compatível com NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Opções de login';

  @override
  String get authInfoEmailPasswordTitle => 'E-mail e senha';

  @override
  String get authInfoEmailPasswordDescription =>
      'Entre com sua conta Divine. Se você se registrou com e-mail e senha, use-os aqui.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Já tem uma identidade Nostr? Importe sua chave privada nsec de outro cliente.';

  @override
  String get authInfoSignerAppTitle => 'App Signer';

  @override
  String get authInfoSignerAppDescription =>
      'Conecte-se usando um signer remoto compatível com NIP-46, como o nsecBunker, para maior segurança da chave.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Use o app signer Amber no Android para gerenciar suas chaves Nostr com segurança.';

  @override
  String get authInfoBrowserExtensionTitle => 'Extensão do Navegador';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Entre com uma extensão do navegador NIP-07 como Alby ou nos2x. Suas chaves ficam na extensão — Divine nunca as vê.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'E-mail ou senha incorretos. Tente de novo.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifique seu e-mail antes de entrar — confira o link na sua caixa de entrada.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Isso não parece um endereço de e-mail válido.';

  @override
  String get authSignInErrorNetwork =>
      'Não foi possível conectar ao servidor. Verifique sua conexão e tente de novo.';

  @override
  String get authSignInErrorGeneric => 'Algo deu errado. Tente de novo.';

  @override
  String get authContinueWithApple => 'Continuar com a Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'Continuar com o Google ou a Apple';

  @override
  String get authContinueWithGoogle => 'Continuar com o Google';

  @override
  String get authContinueWithNostr => 'Continuar com o Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Esta opção de login não está disponível neste dispositivo.';

  @override
  String get authSocialMailboxCodeTitle => 'Confira seu e-mail';

  @override
  String get authSocialMailboxCodeBody =>
      'Acabamos de enviar um código para confirmar que este endereço é seu. Digite-o para concluir o login. Ele vale por 5 minutos.';

  @override
  String get authSocialMailboxCodeLabel => 'Código';

  @override
  String get authSocialMailboxCodeSubmit => 'Continuar';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Esse código não funcionou ou expirou. Confira o código ou volte e comece de novo.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Já existe uma conta Divine com este e-mail. Entre com seu e-mail e senha.';

  @override
  String get authSocialSignInEmailMissing =>
      'Precisamos do seu e-mail para criar sua conta. Compartilhe ao entrar ou use e-mail e senha.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Este e-mail ainda não foi verificado. Verifique primeiro no Google ou na Apple e tente de novo.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Não sabe como entrou da última vez? ';

  @override
  String get authSignInOptionsHintCta => 'Ver todas as opções de login';

  @override
  String get authCreateAccountTitle => 'Criar conta';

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
  String get authContinueWithEmail => 'Continuar com e-mail';

  @override
  String get authSkipConfirmTitle => 'Conta sem backup';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Se você perder este dispositivo ou apagar os dados do app ou do navegador, poderá perder o acesso à sua conta para sempre.';

  @override
  String get authRecoveryReminder =>
      'Enquanto tiver acesso a este dispositivo, você pode adicionar um e-mail e uma senha nas configurações.';

  @override
  String get authAddEmailPassword => 'Adicionar e-mail e senha';

  @override
  String get authUseThisDeviceOnly => 'Usar apenas este dispositivo';

  @override
  String get authCompleteRegistration => 'Complete seu registro';

  @override
  String get authVerifying => 'Verificando...';

  @override
  String get authVerificationLinkSent =>
      'Enviamos um link de verificação para:';

  @override
  String get authClickVerificationLink =>
      'Clique no link no seu e-mail para\ncompletar o registro.';

  @override
  String get authPleaseWaitVerifying =>
      'Aguarde enquanto verificamos seu e-mail...';

  @override
  String get authWaitingForVerification => 'Aguardando verificação';

  @override
  String get authOpenEmailApp => 'Abrir app de e-mail';

  @override
  String get authVerificationPinPrompt =>
      'Ou digite o código de 6 dígitos do seu e-mail';

  @override
  String get authVerificationPinFieldLabel => 'Código de 6 dígitos';

  @override
  String get authVerificationPinSubmit => 'Verificar código';

  @override
  String get authVerificationResendPrompt => 'Não recebeu?';

  @override
  String get authVerificationResend => 'Reenviar';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Reenviar em $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Não conseguimos reenviar o e-mail. Tente novamente.';

  @override
  String get authVerificationResendExpired =>
      'Esse cadastro expirou. Comece de novo para receber um código novo.';

  @override
  String get authVerificationResendUnavailable =>
      'Não dá para reenviar agora. Use o código de 6 dígitos do e-mail que já enviamos.';

  @override
  String get authVerificationPollingStopped =>
      'Paramos de verificar por você. Digite o código de 6 dígitos do seu e-mail para concluir o login.';

  @override
  String get authWelcomeToDivine => 'Bem-vindo ao Divine!';

  @override
  String get authEmailVerified => 'Seu e-mail foi verificado.';

  @override
  String get authSigningYouIn => 'Entrando';

  @override
  String get authErrorTitle => 'Opa.';

  @override
  String get authVerificationFailed =>
      'Falhamos ao verificar seu e-mail.\nTente novamente.';

  @override
  String get authStartOver => 'Começar de novo';

  @override
  String get authEmailVerifiedLogin =>
      'E-mail verificado! Faça login para continuar.';

  @override
  String get authVerificationLinkExpired =>
      'Este link de verificação não é mais válido.';

  @override
  String get authVerificationConnectionError =>
      'Não foi possível verificar o e-mail. Verifique sua conexão e tente novamente.';

  @override
  String get authTryAgain => 'Tentar novamente';

  @override
  String get authContactSupport => 'Contatar suporte';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Não foi possível abrir $email';
  }

  @override
  String get authGeneratingConnection => 'Gerando conexão...';

  @override
  String get authConnectedAuthenticating => 'Conectado! Autenticando...';

  @override
  String get authConnectionTimedOut => 'Conexão expirou';

  @override
  String get authApproveConnection =>
      'Certifique-se de ter aprovado a conexão no seu app signer.';

  @override
  String get authConnectionCancelled => 'Conexão cancelada';

  @override
  String get authConnectionCancelledMessage => 'A conexão foi cancelada.';

  @override
  String get authConnectionFailed => 'Falha na conexão';

  @override
  String get authUnknownError => 'Ocorreu um erro desconhecido.';

  @override
  String get authNostrConnectStartFailed =>
      'Não foi possível alcançar o app signer. Verifique sua conexão e tente novamente.';

  @override
  String get authNostrConnectInvalidSession =>
      'Este link de conexão não é mais válido. Inicie um novo.';

  @override
  String get authNostrConnectSetupFailed =>
      'Quase lá — não conseguimos concluir seu acesso. Tente novamente.';

  @override
  String get authUrlCopied => 'URL copiada para a área de transferência';

  @override
  String get authConnectToDivine => 'Conectar ao Divine';

  @override
  String get authPasteBunkerUrl => 'Colar URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker inválida. Ela deve começar com bunker://';

  @override
  String get authScanSignerApp => 'Escaneie com seu\napp signer para conectar.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Aguardando conexão... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Copiar URL';

  @override
  String get authShare => 'Compartilhar';

  @override
  String get authAddBunker => 'Adicionar bunker';

  @override
  String get authCompatibleSignerApps => 'Apps signer compatíveis';

  @override
  String get authFailedToConnect => 'Falha ao conectar';

  @override
  String get authResetPasswordTitle => 'Redefinir senha';

  @override
  String get authResetPasswordSubtitle =>
      'Digite sua nova senha. Ela deve ter pelo menos 8 caracteres.';

  @override
  String get authNewPasswordLabel => 'Nova senha';

  @override
  String get authConfirmNewPasswordLabel => 'Confirmar nova senha';

  @override
  String get authPasswordTooShort => 'A senha deve ter pelo menos 8 caracteres';

  @override
  String get authPasswordTooWeak =>
      'Essa senha é fácil demais de adivinhar. Use pelo menos 8 caracteres e evite senhas comuns.';

  @override
  String get authPasswordResetSuccess =>
      'Senha redefinida com sucesso. Faça login.';

  @override
  String get authPasswordResetFailed => 'Falha ao redefinir a senha';

  @override
  String get authUnexpectedError =>
      'Ocorreu um erro inesperado. Tente novamente.';

  @override
  String get authUpdatePassword => 'Atualizar senha';

  @override
  String get authSecureAccountTitle => 'Proteger conta';

  @override
  String get authUnableToAccessKeys =>
      'Não foi possível acessar suas chaves. Tente novamente.';

  @override
  String get authRegistrationFailed => 'Falha no registro';

  @override
  String get authRegistrationComplete =>
      'Registro completo. Verifique seu e-mail.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Falha ao enviar o e-mail de redefinição.';

  @override
  String get authSending => 'Enviando...';

  @override
  String get authSignInButton => 'Entrar';

  @override
  String get authVerificationErrorTimeout =>
      'A verificação expirou. Tente se registrar novamente.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verificação falhou — código de autorização ausente.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verificação falhou. Tente novamente.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Erro de rede durante o login. Tente novamente.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verificação falhou. Tente se registrar novamente.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Falha no login. Tente entrar manualmente.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Este email já está registrado. Entre em vez disso.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Esse código não confere. Confira e tente novamente.';

  @override
  String get authVerificationErrorPinExpired =>
      'Esse código expirou. Toque em Reenviar para receber um novo.';

  @override
  String get authVerificationErrorPinLocked =>
      'Muitas tentativas. Toque em Reenviar para receber um novo código.';

  @override
  String get authVerificationErrorPinFailed =>
      'Não conseguimos verificar esse código. Tente novamente.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'A entrada de código não está disponível no momento. Toque no link do seu e-mail ou reenvie para receber um novo.';

  @override
  String get shareSheetSave => 'Salvar';

  @override
  String get shareSheetRemoveFromSaved => 'Remover dos salvos';

  @override
  String get shareSheetSaveToGallery => 'Salvar na galeria';

  @override
  String get shareSheetSaveWithWatermark => 'Salvar com marca d\'água';

  @override
  String get dmVideoUnavailable => 'Não foi possível abrir este vídeo';

  @override
  String get dmVideoSent => 'Vídeo enviado';

  @override
  String get dmVideoSendFailed => 'Não foi possível enviar o vídeo';

  @override
  String get dmVideoSendConnectionLost =>
      'Sua conexão caiu durante o envio. Tente novamente.';

  @override
  String get dmDraftSendConnectionLost =>
      'Sua conexão caiu durante o envio do rascunho. Tente novamente.';

  @override
  String get dmVideoSendServerError =>
      'Nosso servidor teve um problema. Tente de novo daqui a pouco.';

  @override
  String get dmDraftSendServerError =>
      'Nosso servidor teve um problema ao enviar o rascunho. Tente de novo daqui a pouco.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Este vídeo é grande demais para enviar. Escolha um com menos de $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clipe da sua biblioteca';

  @override
  String get dmAttachVideoFromGallery => 'Vídeo da sua galeria';

  @override
  String get dmAttachDraftFromLibrary => 'Rascunho da sua biblioteca';

  @override
  String get dmDraftPickerTitle => 'Adicionar rascunho';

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
  String get dmAttachRecordVideo => 'Gravar um vídeo';

  @override
  String get dmComposerAttachmentVideo => 'Vídeo';

  @override
  String get dmComposerAttachmentDraft => 'Rascunho';

  @override
  String get dmAttachSticker => 'Adicionar sticker';

  @override
  String get dmSticker => 'Sticker';

  @override
  String dmStickerLabel(String name) {
    return 'Sticker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'A pessoa pode usar o que você envia';

  @override
  String get dmClipBadge => 'Clipe';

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
      'Conferindo se este clipe foi gravado com o Divine…';

  @override
  String get dmClipNotVerified =>
      'Não conseguimos confirmar que isso foi gravado com a câmera do Divine, então não foi adicionado aos seus clipes.';

  @override
  String get dmClipCheckUnavailable =>
      'Não dá para verificar este clipe agora. Tente de novo daqui a pouco.';

  @override
  String get dmPendingVideoWaiting => 'Aguardando…';

  @override
  String get dmPendingVideoPreparing => 'Preparando…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Enviando arquivo $percent';
  }

  @override
  String get dmPendingVideoSending => 'Enviando…';

  @override
  String get dmPendingVideoRemove => 'Remover';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Enviando vídeo, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Não foi possível enviar o vídeo';

  @override
  String get dmClipNotVerifiedWarning =>
      'Não conseguimos confirmar que este clipe foi gravado com a câmera do Divine, então a pessoa não vai poder adicioná-lo aos clipes dela.';

  @override
  String get dmClipSendAnyway => 'Enviar mesmo assim';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Não foi possível verificar um clipe. Abra a conversa para enviá-lo mesmo assim.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clipe ainda não enviado';

  @override
  String get dmAttachReuseNotice =>
      'A pessoa pode adicionar o que você envia aos clipes dela e publicar, com crédito para você.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$sent de $total clipes enviados. O resto não foi enviado.',
      many: '$sent de $total de clipes enviados. O resto não foi enviado.',
      one: '$sent de $total clipe enviado. O resto não foi enviado.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Salvar vídeo';

  @override
  String get shareSheetAddToClips => 'Adicionar aos clipes';

  @override
  String get shareSheetNameClipTitle => 'Dê um nome a este clipe';

  @override
  String get shareSheetNameClipSubtitle =>
      'Escolha um nome que você vai reconhecer na sua biblioteca.';

  @override
  String get shareSheetClipTitleLabel => 'Título do clipe';

  @override
  String get shareSheetSaveClip => 'Salvar clipe';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" salvo nos clipes';
  }

  @override
  String get shareSheetUntitledClip => 'Clipe sem título';

  @override
  String get shareSheetAddToClipsFailed =>
      'Não foi possível adicionar aos clipes';

  @override
  String get remixBlockedByCreator => 'Essa pessoa não permite remixes.';

  @override
  String get remixConsentCheckFailed =>
      'Não foi possível verificar se este vídeo pode ser remixado. Tente de novo.';

  @override
  String get remixStartFailed =>
      'Não foi possível iniciar o remix. Tente de novo.';

  @override
  String get remixNoCameraProofTitle => 'Falta a prova da câmera';

  @override
  String get remixNoCameraProofBody =>
      'Não encontramos uma prova C2PA de que este vídeo foi gravado com a câmera do Divine. Sem essa prova, você não pode remixar o vídeo nem adicioná-lo aos seus clipes.';

  @override
  String get libraryClipNoCameraProof =>
      'Não encontramos uma prova C2PA de que este clipe foi gravado com a câmera do Divine. Sem essa prova, você não pode usá-lo. Ele continua na sua biblioteca.';

  @override
  String get libraryClipsNoCameraProof =>
      'Não encontramos uma prova C2PA de que alguns destes clipes foram gravados com a câmera do Divine. Tiramos esses clipes da sua seleção. Eles continuam na sua biblioteca.';

  @override
  String get remixSettingSaveFailed =>
      'Não foi possível atualizar sua configuração de remix. Tente de novo.';

  @override
  String get remixSettingAllowTitle =>
      'Permitir que outras pessoas remixem meus vídeos';

  @override
  String get remixSettingAllowSubtitle =>
      'Outras pessoas podem usar seus vídeos como clipes nos próprios posts.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Usa um clipe de $name';
  }

  @override
  String get metadataRemixAction => 'Remixar';

  @override
  String get remixWebAppNudge => 'Os remixes são feitos no app do Divine.';

  @override
  String get remixWebGetTheApp => 'Baixar o app';

  @override
  String get metadataRemixesLabel => 'Remixes';

  @override
  String get metadataReportRemix => 'Denunciar este remix';

  @override
  String get shareSheetAddToList => 'Adicionar à lista';

  @override
  String get shareSheetCopy => 'Copiar';

  @override
  String get shareSheetShareVia => 'Compartilhar via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON do evento';

  @override
  String get shareSheetEventId => 'ID do evento';

  @override
  String get shareSheetMoreActions => 'Mais ações';

  @override
  String get shareSheetCrosspost => 'Fazer crosspost';

  @override
  String get crosspostSheetTitle => 'Fazer crosspost deste vídeo';

  @override
  String get crosspostSheetSubtitle =>
      'Mande para suas plataformas conectadas. A publicação pode levar alguns minutos.';

  @override
  String get crosspostStarted =>
      'Publicando em outras plataformas em segundo plano.';

  @override
  String get crosspostSubmit => 'Fazer crosspost';

  @override
  String get crosspostStatusQueued => 'Na fila';

  @override
  String get crosspostStatusUploading => 'Enviando';

  @override
  String get crosspostStatusProcessing => 'Processando';

  @override
  String get crosspostStatusPosted => 'Publicado';

  @override
  String get crosspostStatusFailed => 'Falhou';

  @override
  String get crosspostStatusSkipped => 'Ignorado';

  @override
  String get crosspostStatusNeedsReauth => 'Reconexão necessária';

  @override
  String get crosspostViewPost => 'Ver publicação';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Reconecte o $platform nas configurações de crosspost para continuar publicando.';
  }

  @override
  String get crosspostReconnect => 'Reconectar';

  @override
  String get crosspostErrorNotOwner =>
      'Só é possível fazer crosspost dos seus próprios vídeos.';

  @override
  String get crosspostErrorNotEligible =>
      'Este vídeo não é elegível para crosspost.';

  @override
  String get crosspostErrorNotConnected =>
      'Essa plataforma não está conectada.';

  @override
  String get crosspostErrorUnauthorized =>
      'Reconecte sua conta e tente novamente.';

  @override
  String get crosspostErrorNetwork =>
      'Não foi possível acessar o crossposter. Tente novamente em instantes.';

  @override
  String get crosspostFailedGeneric => 'Falha no crosspost.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Ainda em andamento. Você pode fechar isso — a publicação continua em segundo plano.';

  @override
  String get crosspostDone => 'Concluído';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Salvo no rolo da câmera';

  @override
  String get watermarkDownloadShare => 'Compartilhar';

  @override
  String get watermarkDownloadDone => 'Concluído';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Acesso a fotos necessário';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Para salvar vídeos, permita o acesso a Fotos nas Configurações.';

  @override
  String get watermarkDownloadOpenSettings => 'Abrir Configurações';

  @override
  String get watermarkDownloadNotNow => 'Agora não';

  @override
  String get watermarkDownloadFailed => 'Download falhou';

  @override
  String get watermarkDownloadDismiss => 'Dispensar';

  @override
  String get watermarkDownloadStageDownloading => 'Baixando vídeo';

  @override
  String get watermarkDownloadStageWatermarking => 'Adicionando marca d\'água';

  @override
  String get watermarkDownloadStageSaving => 'Salvando no rolo da câmera';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Buscando o vídeo na rede...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Aplicando a marca d\'água do Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Salvando o vídeo com marca d\'água no seu rolo da câmera...';

  @override
  String get instagramStoryShareOpening => 'Abrindo o Instagram';

  @override
  String get instagramStoryShareFailed =>
      'Não deu para compartilhar no Instagram';

  @override
  String get shareMenuBookmarks => 'Favoritos';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count coleções de seguidos disponíveis';
  }

  @override
  String get peopleListsAddToList => 'Adicionar à lista';

  @override
  String get peopleListsEmptyTitle => 'Ainda sem listas';

  @override
  String get peopleListsEmptySubtitle =>
      'Cria uma lista para começar a agrupar pessoas.';

  @override
  String get peopleListsNewListTitle => 'Nova lista';

  @override
  String get peopleListsRouteTitle => 'Lista de pessoas';

  @override
  String get peopleListsListNameLabel => 'Nome da lista';

  @override
  String get peopleListsListNameHint => 'Amigos próximos';

  @override
  String get peopleListsCreateButton => 'Criar';

  @override
  String get peopleListsAddPeopleTitle => 'Adicionar pessoas';

  @override
  String get peopleListsAddPeopleTooltip => 'Adicionar pessoas';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Adicionar pessoas à lista';

  @override
  String get peopleListsListNotFoundTitle => 'Lista não encontrada';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Lista não encontrada. Pode ter sido eliminada.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Esta lista pode ter sido eliminada.';

  @override
  String get peopleListsNoPeopleTitle => 'Nenhuma pessoa nesta lista';

  @override
  String get peopleListsNoPeopleSubtitle => 'Adiciona pessoas para começar';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Ainda sem vídeos';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Os vídeos dos membros da lista aparecerão aqui';

  @override
  String get peopleListsFailedToLoadVideos => 'Falha ao carregar vídeos';

  @override
  String get peopleListsVideoNotAvailable => 'Vídeo não disponível';

  @override
  String get peopleListsErrorLoadingVideos => 'Erro ao carregar vídeos';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Nenhuma pessoa disponível para adicionar.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Adicionar a $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Não foi possível carregar as pessoas. Tente novamente.';

  @override
  String get peopleListsAddPeopleRetry => 'Tentar novamente';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Em $count listas',
      one: 'Em $count lista',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Remover $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'Será removido/a desta lista.';

  @override
  String get peopleListsRemove => 'Remover';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name removido/a da lista';
  }

  @override
  String get peopleListsUndo => 'Desfazer';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Perfil de $name. Pressão longa para remover.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Ver perfil de $name';
  }

  @override
  String get shareMenuEditVideo => 'Editar vídeo';

  @override
  String get shareMenuDeleteVideo => 'Excluir vídeo';

  @override
  String shareMenuVideoCount(int count) {
    return '$count vídeos';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Isso excluirá permanentemente este vídeo do Divine. Ele ainda pode aparecer em clientes Nostr de terceiros que usam outros relays.';

  @override
  String get shareMenuCancel => 'Cancelar';

  @override
  String get shareMenuDelete => 'Excluir';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'A exclusão ainda não está pronta. Tenta de novo daqui a pouco.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Só podes apagar os teus próprios vídeos.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Inicia sessão outra vez e tenta apagar.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Não foi possível assinar o pedido de exclusão. Tenta de novo.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'O relay não aceitou este pedido de exclusão. Tente de novo daqui a pouco.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Não foi possível falar com o relay. Verifique sua conexão e tente de novo.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Apagado. Nem todos os relays confirmaram, por isso ainda pode aparecer noutras apps.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Não foi possível apagar este vídeo. Tenta de novo.';

  @override
  String get shareMenuUpdate => 'Atualizar';

  @override
  String get shareMenuChangeCover => 'Alterar capa';

  @override
  String get shareMenuVideoUpdated => 'Vídeo atualizado com sucesso';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count convites de colaboradores não foram enviados.',
      one: '$count convite de colaborador não foi enviado.',
    );
    return 'Vídeo atualizado, mas $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Entre novamente e tente de novo.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Este vídeo não tem uma fonte reproduzível, então não pode ser editado.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Não foi possível assinar a atualização. Tente novamente.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'O relay não aceitou a atualização. Tente de novo em instantes.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Este vídeo mudou em outro dispositivo e agora tem tags ou pessoas colaboradoras demais. Abra de novo e remova algumas.';

  @override
  String get videoUpdateErrorGeneric =>
      'Não foi possível atualizar este vídeo. Tente novamente.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Excluir vídeo?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Removendo vídeo…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Vídeo excluído.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Vídeo excluído. Pode demorar um pouco até desaparecer de todos os lugares.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Vídeo excluído. Algumas cópias ainda podem estar disponíveis.';

  @override
  String get authSessionExpired => 'Sua sessão expirou. Entre novamente.';

  @override
  String get authAccountRestoreFailed =>
      'Não conseguimos desbloquear essa conta neste dispositivo. Entre novamente.';

  @override
  String get authSignInFailed => 'Falha ao entrar. Tente novamente.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Autenticação web não suportada no modo seguro. Use o app para celular para gerenciamento seguro de chaves.';

  @override
  String get webAuthEnterBunkerUri => 'Digite uma URI bunker';

  @override
  String get webAuthConnectTitle => 'Conectar ao Divine';

  @override
  String get webAuthChooseMethod =>
      'Escolha seu método preferido de autenticação Nostr';

  @override
  String get webAuthBrowserExtension => 'Extensão do navegador';

  @override
  String get webAuthRecommended => 'RECOMENDADO';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Conectar a um signer remoto';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Colar da área de transferência';

  @override
  String get webAuthConnectToBunker => 'Conectar ao bunker';

  @override
  String get webAuthNewToNostr => 'Novo no Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Instale uma extensão de navegador como Alby ou nos2x para a experiência mais fácil, ou use nsec bunker para assinatura remota segura.';

  @override
  String get soundsTitle => 'Sons';

  @override
  String get soundsSearchHint => 'Buscar sons...';

  @override
  String get soundsSearchResults => 'Resultados da busca';

  @override
  String get soundsNoSoundsFound => 'Nenhum som encontrado';

  @override
  String get soundsNoSoundsFoundDescription => 'Tente outro termo de busca';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sons encontrados',
      many: '$count de sons encontrados',
      one: '$count som encontrado',
      zero: 'Nenhum som encontrado',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Salvo em Sons';

  @override
  String get soundsAlreadySavedToLibrary => 'Já está em Sons';

  @override
  String get soundsSavedEmptyTitle => 'Nenhum som salvo ainda';

  @override
  String get soundsSavedEmptyDescription =>
      'Abra o som de um vídeo e toque em Salvar para guardá-lo aqui.';

  @override
  String get soundsAddSound => 'Adicionar som';

  @override
  String get soundsAddSoundHint => 'Importe um arquivo ou grave um';

  @override
  String get soundsAddSharePublicly => 'Compartilhar publicamente';

  @override
  String get soundsAddPromptDescription =>
      'Escolha um arquivo de áudio ou grave um som. Deixe-o privado em Meus sons ou compartilhe para qualquer pessoa no Divine usar.';

  @override
  String get soundsRecordAction => 'Gravar um som';

  @override
  String get soundsRecordAgainAction => 'Gravar de novo';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Gravação $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Permita o acesso ao microfone para gravar um som.';

  @override
  String get soundsRecordFailed => 'Não foi possível gravar. Tente de novo.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Dê um título ao seu som para compartilhá-lo.';

  @override
  String get soundsShareCoverLabel => 'Capa';

  @override
  String get soundsShareCoverDescription =>
      'Opcional. As pessoas veem a capa ao lado do seu som quando escolhem um.';

  @override
  String get soundsShareCoverAdd => 'Adicionar capa';

  @override
  String get soundsShareCoverReplace => 'Substituir';

  @override
  String get soundsShareCoverRemove => 'Remover a capa';

  @override
  String get soundsShareCoverSheetTitle => 'Capa do som';

  @override
  String get soundsImportUnsupportedFormat =>
      'Esse tipo de arquivo não é compatível. Tente MP3, M4A, AAC, WAV ou FLAC.';

  @override
  String get soundsImportUnreadable =>
      'Não foi possível ler esse arquivo de áudio.';

  @override
  String get soundsAddSilent =>
      'Não dá para ouvir nada nesse som, então ele não pode ser adicionado.';

  @override
  String get soundsImportAccountChanged =>
      'Você trocou de conta, então este som não foi adicionado.';

  @override
  String get soundsRemoveSavedSound => 'Remover som';

  @override
  String get savedSoundSaveAction => 'Salvar';

  @override
  String get savedSoundPausePreviewAction => 'Pausar prévia';

  @override
  String get savedSoundResumePreviewAction => 'Retomar prévia';

  @override
  String get savedSoundDetailsSheetTitle => 'Detalhes do som';

  @override
  String get savedSoundRemoveConfirmTitle => 'Remover este som?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Ele sai da sua biblioteca, mas você pode salvá-lo de novo em qualquer vídeo que o use.';

  @override
  String get soundsRemovedFromLibrary => 'Removido de Sons';

  @override
  String get soundsSaveFailed =>
      'Não foi possível salvar esse som. Tente de novo.';

  @override
  String get soundsRemoveFailed =>
      'Não foi possível remover esse som. Tente de novo.';

  @override
  String get soundSyncStatusFailed =>
      'Não foi possível sincronizar seus sons. Vamos tentar de novo.';

  @override
  String get soundSyncStatusLocked =>
      'Não dá para desbloquear sua biblioteca sincronizada neste dispositivo.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileMoreOptions => 'Mais opções';

  @override
  String profileBlockedUser(String name) {
    return '$name bloqueado';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name desbloqueado';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Deixou de seguir $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Não foi possível carregar seus vídeos';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Não foi possível carregar os vídeos';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Verifique sua conexão e tente de novo.';

  @override
  String get profileVideosLoadFailedRetry => 'Tentar novamente';

  @override
  String get profileFeedLoadMoreError =>
      'Não foi possível carregar mais vídeos. Puxe para atualizar.';

  @override
  String get notificationsTabAll => 'Todas';

  @override
  String get notificationsTabLikes => 'Curtidas';

  @override
  String get notificationsTabComments => 'Comentários';

  @override
  String get notificationsTabFollows => 'Seguidores';

  @override
  String get notificationsTabReposts => 'Reposts';

  @override
  String get notificationsFailedToLoad => 'Falha ao carregar notificações';

  @override
  String get notificationsRetry => 'Tentar novamente';

  @override
  String get notificationsRefreshError =>
      'Falha ao atualizar — mostrando o disponível';

  @override
  String get notificationsUnreadPrefix => 'Notificação não lida';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notificações não lidas',
      one: '$count notificação não lida',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Ver o perfil de $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Ver perfis';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Miniatura do vídeo $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Miniatura do vídeo';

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
  String get notificationsVideoUnavailable => 'Vídeo indisponível';

  @override
  String get feedFailedToLoadVideos => 'Falha ao carregar vídeos';

  @override
  String get feedRetry => 'Tentar novamente';

  @override
  String get feedNoFollowedUsers =>
      'Nenhum usuário seguido.\nSiga alguém para ver os vídeos dessa pessoa aqui.';

  @override
  String get feedModeForYou => 'Para você';

  @override
  String get feedModeNew => 'Novo';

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
  String get feedModeFollowing => 'Seguindo';

  @override
  String get feedModeClassics => 'Clássicos';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Modo do feed: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Autor do vídeo: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar do autor';

  @override
  String get userAvatarLabel => 'Avatar do perfil';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar de $name';
  }

  @override
  String get feedFilteredTitle => 'Não há mais vídeos para mostrar';

  @override
  String get feedHiddenCamera =>
      'Você só vê vídeos que confirmamos terem sido gravados com uma câmera. Não conseguimos confirmar isso nestes vídeos.';

  @override
  String get feedHiddenHost =>
      'Você só vê vídeos hospedados pelo Divine. Estes estão hospedados em outro lugar.';

  @override
  String get feedHiddenShape =>
      'Você só vê vídeos quadrados. Estes têm outro formato.';

  @override
  String get feedHiddenLabels =>
      'Os filtros de conteúdo e segurança ocultaram vídeos aqui.';

  @override
  String get feedHiddenBlocked =>
      'Bloqueios ou silenciamentos ocultaram vídeos aqui.';

  @override
  String get feedHiddenUnavailable =>
      'Estes vídeos não estão mais disponíveis ou não podem ser reproduzidos neste dispositivo. Tente outro feed.';

  @override
  String get feedReviewSettings => 'Revisar configurações';

  @override
  String get feedForYouEmpty =>
      'Seu feed Para você está vazio.\nExplore vídeos e siga criadores para personalizá-lo.';

  @override
  String get feedFollowingNothingNew =>
      'Nada de novo das pessoas que você segue.\nEncontre mais criadores de que goste e siga-os.';

  @override
  String get feedFollowingAllSeen =>
      'Você está em dia.\nVocê já viu todos os vídeos das pessoas que segue.';

  @override
  String get feedFollowingShowSeen => 'Ver de novo';

  @override
  String get feedLatestEmpty => 'Ainda não há vídeos novos.\nVolte em breve.';

  @override
  String get feedClassicEmpty => 'Ainda não há clássicos.\nVolte em breve.';

  @override
  String get feedExploreVideos => 'Explorar vídeos';

  @override
  String get feedLoadingMore => 'Carregando mais vídeos…';

  @override
  String get feedRefreshed => 'Feed atualizado';

  @override
  String get uploadUploadingVideo => 'Enviando vídeo';

  @override
  String get postPublishConfirmationTitle => 'Publicado no seu perfil';

  @override
  String get postPublishConfirmationView => 'Ver';

  @override
  String get postPublishConfirmationShare => 'Compartilhar';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniatura do vídeo que você acabou de publicar';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Mandar este loop para $platforms também?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Publique uma vez e apareça no $platform também.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Indo para $platforms automaticamente.';
  }

  @override
  String get userSearchNoResults => 'Nenhum usuário encontrado';

  @override
  String get userPickerFilterByNameHint => 'Filtrar por nome...';

  @override
  String get userPickerSearchByNameHint => 'Pesquisar por nome...';

  @override
  String get userPickerClearSearchSemantics => 'Limpar pesquisa';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name já adicionado';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Selecionar $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Remover $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Sua turma está por aí';

  @override
  String get userPickerEmptyFollowListBody =>
      'Siga pessoas com quem você combina. Quando elas seguirem você de volta, vocês podem colaborar.';

  @override
  String get userPickerGoBack => 'Voltar';

  @override
  String get userPickerTypeNameToSearch => 'Digite um nome para pesquisar';

  @override
  String get userPickerUnavailable =>
      'A busca de usuários está indisponível. Tente novamente mais tarde.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'A busca falhou. Tente novamente.';

  @override
  String get forgotPasswordTitle => 'Redefinir senha';

  @override
  String get forgotPasswordDescription =>
      'Digite seu endereço de e-mail e enviaremos um link para redefinir sua senha.';

  @override
  String get forgotPasswordEmailLabel => 'Endereço de e-mail';

  @override
  String get forgotPasswordCancel => 'Cancelar';

  @override
  String get forgotPasswordSendLink => 'Enviar link por e-mail';

  @override
  String get ageVerificationContentWarning => 'Aviso de conteúdo';

  @override
  String get ageVerificationTitle => 'Verificação de idade';

  @override
  String get ageVerificationAdultDescription =>
      'Este conteúdo foi sinalizado como podendo conter material adulto. Você precisa ter 18 anos ou mais para vê-lo.';

  @override
  String get ageVerificationCreationDescription =>
      'Para usar a câmera e criar conteúdo, você precisa ter pelo menos 16 anos.';

  @override
  String get ageVerificationAdultQuestion => 'Você tem 18 anos ou mais?';

  @override
  String get ageVerificationCreationQuestion => 'Você tem 16 anos ou mais?';

  @override
  String get ageVerificationNo => 'Não';

  @override
  String get ageVerificationYes => 'Sim';

  @override
  String get navHome => 'Início';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navInbox => 'Caixa de entrada';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navProfileLongPressHint => 'Reportar um bug';

  @override
  String get navMyProfile => 'Meu perfil';

  @override
  String get navNotifications => 'Notificações';

  @override
  String get navOpenCamera => 'Abrir câmera';

  @override
  String get navExploreClassics => 'Clássicos';

  @override
  String get navExploreTrending => 'Em alta';

  @override
  String get navExploreForYou => 'Para você';

  @override
  String get navExploreLists => 'Listas';

  @override
  String get routeErrorTitle => 'Erro';

  @override
  String get routeInvalidHashtag => 'Hashtag inválida';

  @override
  String get routeInvalidConversationId => 'ID de conversa inválido';

  @override
  String get routeInvalidRequestId => 'ID de solicitação inválido';

  @override
  String get routeInvalidListId => 'ID de lista inválido';

  @override
  String get routeInvalidUserId => 'ID de usuário inválido';

  @override
  String get routeInvalidVideoId => 'ID de vídeo inválido';

  @override
  String get routeInvalidSoundId => 'ID de som inválido';

  @override
  String get routeInvalidQuestion => 'Link de pergunta inválido';

  @override
  String get routeInvalidCategory => 'Categoria inválida';

  @override
  String get routeNoVideosToDisplay => 'Nenhum vídeo para exibir';

  @override
  String get routeGoHome => 'Ir para o início';

  @override
  String get routeInvalidProfileId => 'ID de perfil inválido';

  @override
  String get routeUnknownPath => 'Essa página não existe no app.';

  @override
  String get routeDefaultListName => 'Lista';

  @override
  String get supportTitle => 'Central de suporte';

  @override
  String get supportContactSupport => 'Contatar o suporte';

  @override
  String get supportAppealEmailSubject => 'Recurso sobre a conta';

  @override
  String get supportAppealEmailBody =>
      'Peço que revisem a decisão sobre a minha conta.\n\nMeu nome de usuário (opcional)\n\nO que aconteceu';

  @override
  String get supportContactSupportSubtitle =>
      'Inicie uma conversa ou veja mensagens anteriores';

  @override
  String get supportReportBug => 'Reportar um bug';

  @override
  String get supportReportBugSubtitle => 'Problemas técnicos com o app';

  @override
  String get supportRequestFeature => 'Pedir uma funcionalidade';

  @override
  String get supportRequestFeatureSubtitle =>
      'Sugira uma melhoria ou nova funcionalidade';

  @override
  String get supportSaveLogs => 'Salvar logs';

  @override
  String get supportSaveLogsSubtitle =>
      'Exportar logs para um arquivo para envio manual';

  @override
  String get supportClearLogs => 'Limpar logs';

  @override
  String get supportClearLogsSubtitle =>
      'Limpe os logs capturados e comece do zero';

  @override
  String get supportClearLogsConfirmTitle => 'Limpar os logs capturados?';

  @override
  String get supportClearLogsConfirmButton => 'Limpar';

  @override
  String get supportLogsCleared => 'Logs limpos';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Perguntas e respostas comuns';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Ajudamos pais e adolescentes a criar hábitos saudáveis online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'Como lidamos com contas por faixa etária';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Saiba mais sobre verificação e autenticidade';

  @override
  String get supportLoginRequired => 'Entre para contatar o suporte';

  @override
  String get supportExportingLogs => 'Exportando logs...';

  @override
  String get supportExportLogsFailed => 'Falha ao exportar logs';

  @override
  String get supportNoLogsToExport =>
      'Ainda não há logs — eles começam do zero sempre que você abre o app. Reproduza o problema e depois volte sem reiniciar o app.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logs encaminhados. Confira o app em que você compartilhou os logs.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Logs salvos em $path';
  }

  @override
  String get supportRevealLogsAction => 'Mostrar na pasta';

  @override
  String get supportCouldNotOpenMessages =>
      'Não foi possível abrir as mensagens de suporte';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Não foi possível abrir $pageName';
  }

  @override
  String get reportWhyReporting =>
      'Por que você está denunciando este conteúdo?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'O Divine vai agir sobre denúncias de conteúdo em até 24 horas, removendo o conteúdo e expulsando o usuário que o publicou.';

  @override
  String get reportPrivateNotice =>
      'Essa denúncia vai de forma privada para a equipe de moderação do Divine. Ela não é publicada.';

  @override
  String get reportIncludeMessageTitle => 'Incluir esta mensagem';

  @override
  String get reportIncludeMessageDescription =>
      'A equipe de moderação do Divine vai ver essa mensagem. Ela fica privada e não é publicada.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Essa mensagem é longa demais para incluir. Desmarque “$optionTitle” e tente novamente.';
  }

  @override
  String get reportDetailsTooLong =>
      'Seus detalhes são longos demais para enviar. Encurte e tente novamente.';

  @override
  String get reportBlockUser => 'Bloquear este usuário';

  @override
  String get reportCancel => 'Cancelar';

  @override
  String get reportSubmit => 'Denunciar';

  @override
  String get reportSelectReason =>
      'Selecione um motivo para denunciar este conteúdo';

  @override
  String get reportOtherRequiresDetails =>
      'Descreva o problema ao escolher Outro';

  @override
  String get reportDetailsRequired => 'Descreva o problema';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Apenas texto — não é possível anexar fotos ou GIFs aqui.';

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
  String get reportReasonSpam => 'Spam ou conteúdo indesejado';

  @override
  String get reportReasonSpamSubtitle => 'Conteúdo indesejado ou repetitivo';

  @override
  String get reportReasonImpersonation => 'Fingir ser outra pessoa';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Está se passando por outra pessoa';

  @override
  String get reportReasonHarassment => 'Assédio, bullying ou ameaças';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Respostas ou menções prejudiciais e indesejadas';

  @override
  String get reportReasonViolence => 'Conteúdo violento ou extremista';

  @override
  String get reportReasonViolenceSubtitle =>
      'Conteúdo violento, extremista ou prejudicial';

  @override
  String get reportReasonSexualContent => 'Conteúdo sexual ou adulto';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nudez, pornografia ou conteúdo explícito';

  @override
  String get reportReasonCopyright => 'Violação de direitos autorais';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Uso não autorizado de propriedade intelectual';

  @override
  String get reportReasonFalseInfo => 'Informações falsas';

  @override
  String get reportReasonFalseInfoSubtitle => 'Alegações enganosas ou falsas';

  @override
  String get reportReasonChildSafety => 'Violação da segurança de menores';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Preocupações gerais com a segurança de menores';

  @override
  String get reportReasonCsam => 'Abuso sexual infantil';

  @override
  String get reportReasonCsamSubtitle =>
      'Conteúdo que retrata abuso sexual de menores';

  @override
  String get reportReasonUnderageUser =>
      'Usuário aparenta ter menos de 16 anos';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'O titular da conta aparenta ser menor de idade';

  @override
  String get reportReasonAiGenerated => 'Conteúdo gerado por IA';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Conteúdo suspeito de ser gerado por IA';

  @override
  String get reportReasonOther => 'Outra violação de política';

  @override
  String get reportReasonOtherSubtitle => 'Violações não listadas acima';

  @override
  String get reportFailed =>
      'Falha ao denunciar conteúdo. Por favor, tente novamente.';

  @override
  String get reportReceivedTitle => 'Denúncia salva';

  @override
  String get reportReceivedThankYou =>
      'Obrigado por ajudar a manter o Divine seguro.';

  @override
  String get reportReceivedReviewNotice =>
      'Vamos enviar automaticamente quando você tiver conexão. Nossa equipe vai revisar sua denúncia e tomar as medidas adequadas. Você pode receber atualizações por mensagem direta.';

  @override
  String get reportContactModeration =>
      'Mandar mensagem para a equipe de moderação';

  @override
  String get reportLearnMoreAt => 'Saiba mais em';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Fechar';

  @override
  String listVideoCount(int count) {
    return '$count vídeos';
  }

  @override
  String listByAuthor(String name) {
    return 'por $name';
  }

  @override
  String get listDone => 'Concluído';

  @override
  String get listErrorLoading => 'Erro ao carregar listas';

  @override
  String get listCreateNewList => 'Criar nova lista';

  @override
  String get listTypeSheetTitle => 'Nova lista';

  @override
  String get listTypeVideoList => 'Lista de vídeos';

  @override
  String get listTypePeopleList => 'Lista de pessoas';

  @override
  String get listNewPeopleList => 'Nova lista de pessoas';

  @override
  String get listNameLabel => 'Nome da lista';

  @override
  String get listDescriptionLabel => 'Descrição (opcional)';

  @override
  String get listPrivateListSubtitle =>
      'Os vídeos ficam privados. Nome, descrição, tags e capa continuam visíveis.';

  @override
  String get listVisibilityPublic => 'Pública';

  @override
  String get listVisibilityPrivate => 'Privada';

  @override
  String get profileListsEmpty =>
      'Nenhuma lista ainda. Crie uma para os loops que você quer manter juntos.';

  @override
  String get seriesCoverLabel => 'Capa';

  @override
  String get seriesCoverPickerTitle => 'Escolher uma capa';

  @override
  String get seriesEditInfoAction => 'Editar info da série';

  @override
  String get seriesNameLabel => 'Nome da série';

  @override
  String get seriesMakePublicSubtitle =>
      'Deixe outras pessoas verem esta série';

  @override
  String get seriesSaveVideoAction => 'Salvar como um só vídeo';

  @override
  String get seriesSaveVideoBody =>
      'Todos os seus episódios em sequência, em um só vídeo.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Só $available de $total episódios estão disponíveis agora. Os outros não vão entrar no vídeo.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Baixando episódios: $done de $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Juntando seus episódios';

  @override
  String get seriesSaveVideoKeepOpen => 'Deixe o Divine aberto até terminar.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Não foi possível baixar todos os episódios. Verifique sua conexão e tente novamente.';

  @override
  String get seriesSaveVideoFailed =>
      'Não foi possível salvar sua série como um só vídeo. Tente novamente.';

  @override
  String get seriesEditVideoAction => 'Editar antes de salvar';

  @override
  String get seriesEditVideoPreparing => 'Preparando seus episódios';

  @override
  String get seriesEditVideoFailed =>
      'Não foi possível abrir sua série no editor. Tente novamente.';

  @override
  String get seriesDeleteAction => 'Excluir série';

  @override
  String get seriesDeleteConfirmTitle => 'Excluir série?';

  @override
  String get seriesDeleteConfirmBody =>
      'Isso remove a série dos relays. Os vídeos da série não serão excluídos.';

  @override
  String get seriesDeleteFailed => 'Não foi possível excluir a série';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Ao salvar, a capa que você escolheu será removida. Só você pode ver a lista de episódios. Nome, descrição e tags continuam visíveis.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Ao salvar, a capa que você escolheu será removida. A lista de episódios será criptografada para que só você possa vê-la. Nome, descrição e tags continuam visíveis, e cópias já compartilhadas podem persistir.';

  @override
  String get seriesEditTitle => 'Editar série';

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
  String get listShareButton => 'Compartilhar';

  @override
  String get listManageButton => 'Gerenciar';

  @override
  String get peopleListsManagePeopleButton => 'Gerenciar pessoas';

  @override
  String get listShareFailed =>
      'Não foi possível compartilhar esta lista. Tente de novo.';

  @override
  String get listSave => 'Salvar';

  @override
  String get listContinue => 'Continuar';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Não foi possível atualizar esta lista. Tente de novo.';

  @override
  String get listMakePrivateTitle => 'Tornar esta lista privada?';

  @override
  String get listMakePrivateWarning =>
      'Os vídeos são criptografados, então só você vai ver. Nome, descrição, tags e capa continuam visíveis, e cópias já compartilhadas podem persistir.';

  @override
  String get listMakePublicTitle => 'Tornar esta lista pública?';

  @override
  String get listMakePublicWarning =>
      'Qualquer pessoa com o link pode ver esta lista e os vídeos dela.';

  @override
  String listShareSubject(String name) {
    return '$name no Divine';
  }

  @override
  String get listCreate => 'Criar';

  @override
  String get listCreateFailed => 'Falha ao criar a lista';

  @override
  String get keyManagementTitle => 'Chaves Nostr';

  @override
  String get keyManagementWhatAreKeys => 'O que são chaves Nostr?';

  @override
  String get keyManagementExplanation =>
      'Sua identidade Nostr é um par de chaves criptográficas:\n\n• Sua chave pública (npub) é como seu nome de usuário - compartilhe à vontade\n• Sua chave privada (nsec) é como sua senha - mantenha em segredo!\n\nSua nsec permite acessar sua conta em qualquer app Nostr.';

  @override
  String get keyManagementImportTitle => 'Importar chave existente';

  @override
  String get keyManagementImportSubtitle =>
      'Já tem uma conta Nostr? Cole sua chave privada (nsec) para acessá-la aqui.';

  @override
  String get keyManagementImportButton => 'Importar chave';

  @override
  String get keyManagementImportWarning =>
      'Isso vai substituir sua chave atual!';

  @override
  String get keyManagementBackupTitle => 'Faça backup da sua chave';

  @override
  String get keyManagementBackupSubtitle =>
      'Salve sua chave privada (nsec) para usar sua conta em outros apps Nostr.';

  @override
  String get keyManagementCopyNsec => 'Copiar minha chave privada (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Nunca compartilhe sua nsec com ninguém!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Sua chave fica no serviço de login da Divine, não neste dispositivo. Confirme sua senha e nós a buscamos para você.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Sua chave é guardada pelo serviço de login da Divine. Digite a senha da sua conta e nós a buscamos.';

  @override
  String get keyManagementKeycastCopyKey => 'Copiar chave';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Seu dispositivo bloqueou a cópia, então sua chave não chegou à área de transferência.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Essa senha não confere. Tente novamente.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Tentativas demais. Fecha isto e começa de novo.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Pedidos de chave demais. Espera uns minutos e tenta de novo.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Sua sessão expirou. Entre novamente para copiar sua chave.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Verifique seu endereço de e-mail antes de copiar sua chave.';

  @override
  String get keyManagementKeycastDenied =>
      'A Divine cuida das chaves desta conta, então elas não podem ser copiadas aqui.';

  @override
  String get keyManagementKeycastNoKey =>
      'Não há nenhuma chave registrada para esta conta.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Não foi possível acessar o serviço de login. Tente novamente.';

  @override
  String get keyManagementRestrictedTitle =>
      'Suas chaves são gerenciadas pela Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Para manter sua conta segura, backup da chave e importação de outra chave não estão disponíveis aqui.';

  @override
  String get keyManagementPasteKey => 'Por favor, cole sua chave privada';

  @override
  String get keyManagementInvalidFormat =>
      'Formato de chave inválido. Deve começar com \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Importar esta chave?';

  @override
  String get keyManagementConfirmImportBody =>
      'Isso vai substituir sua identidade atual pela importada.\n\nSua chave atual será perdida a menos que você tenha feito backup antes.';

  @override
  String get keyManagementImportConfirm => 'Importar';

  @override
  String get keyManagementImportSuccess => 'Chave importada com sucesso!';

  @override
  String get keyManagementImportFailed =>
      'Falha ao importar chave. Por favor, tente novamente.';

  @override
  String get keyManagementExportSuccess =>
      'Chave privada copiada para a área de transferência!\n\nGuarde em um lugar seguro.';

  @override
  String get keyManagementExportFailed =>
      'Falha ao exportar chave. Por favor, tente novamente.';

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
  String get keyManagementYourPublicKeyLabel => 'Sua chave pública (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Copiar chave pública';

  @override
  String get keyManagementPublicKeyCopied => 'Chave pública copiada';

  @override
  String get saveOriginalSavedToCameraRoll => 'Salvo no rolo da câmera';

  @override
  String get saveOriginalShare => 'Compartilhar';

  @override
  String get saveOriginalDone => 'Concluído';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Acesso a fotos necessário';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Para salvar vídeos, permita o acesso a Fotos nas Configurações.';

  @override
  String get saveOriginalOpenSettings => 'Abrir Configurações';

  @override
  String get saveOriginalNotNow => 'Agora não';

  @override
  String get saveOriginalDownloadFailed => 'Download falhou';

  @override
  String get saveOriginalDismiss => 'Dispensar';

  @override
  String get saveOriginalDownloadingVideo => 'Baixando vídeo';

  @override
  String get saveOriginalSavingToCameraRoll => 'Salvando no rolo da câmera';

  @override
  String get saveOriginalFetchingVideo => 'Buscando o vídeo na rede...';

  @override
  String get saveOriginalSavingVideo =>
      'Salvando o vídeo original no seu rolo da câmera...';

  @override
  String get soundTitle => 'Som';

  @override
  String get soundOriginalSound => 'Som original';

  @override
  String get soundSourceVideo => 'Vídeo de origem';

  @override
  String get soundNoVideosYet => 'Sem vídeos ainda';

  @override
  String get soundBeFirstToUse => 'Seja o primeiro a usar este som!';

  @override
  String get soundFailedToLoadVideos => 'Falha ao carregar vídeos';

  @override
  String get soundRetry => 'Tentar novamente';

  @override
  String get soundVideosUnavailable => 'Vídeos indisponíveis';

  @override
  String get soundCouldNotLoadDetails =>
      'Não foi possível carregar os detalhes do vídeo';

  @override
  String get soundPreview => 'Pré-visualizar';

  @override
  String get soundStop => 'Parar';

  @override
  String get soundUseSound => 'Usar som';

  @override
  String get soundNoVideoCount => 'Sem vídeos ainda';

  @override
  String get soundOneVideo => '1 vídeo';

  @override
  String soundVideoCount(int count) {
    return '$count vídeos';
  }

  @override
  String get soundUnableToPreview =>
      'Não é possível pré-visualizar o som - sem áudio disponível';

  @override
  String get soundPreviewFailed =>
      'Falha ao reproduzir pré-visualização. Tente novamente.';

  @override
  String get soundViewSource => 'Ver origem';

  @override
  String get soundCreditEdited => 'editado';

  @override
  String get soundCloseTooltip => 'Fechar';

  @override
  String get legalTitle => 'Legal';

  @override
  String get legalTermsOfService => 'Termos de Serviço';

  @override
  String get legalTermsOfServiceSubtitle => 'Termos e condições de uso';

  @override
  String get legalPrivacyPolicy => 'Política de Privacidade';

  @override
  String get legalPrivacyPolicySubtitle => 'Como lidamos com seus dados';

  @override
  String get legalSafetyStandards => 'Padrões de Segurança';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Diretrizes da comunidade e segurança';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Política de direitos autorais e remoção';

  @override
  String get legalOpenSourceLicenses => 'Licenças de código aberto';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Atribuições de pacotes de terceiros';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Não foi possível abrir $pageName';
  }

  @override
  String get categoryAction => 'Ação';

  @override
  String get categoryAdventure => 'Aventura';

  @override
  String get categoryAnimals => 'Animais';

  @override
  String get categoryAnimation => 'Animação';

  @override
  String get categoryArchitecture => 'Arquitetura';

  @override
  String get categoryArt => 'Arte';

  @override
  String get categoryAutomotive => 'Carros';

  @override
  String get categoryAwardShow => 'Premiação';

  @override
  String get categoryAwards => 'Prêmios';

  @override
  String get categoryBaseball => 'Beisebol';

  @override
  String get categoryBasketball => 'Basquete';

  @override
  String get categoryBeauty => 'Beleza';

  @override
  String get categoryBeverage => 'Bebidas';

  @override
  String get categoryCars => 'Carros';

  @override
  String get categoryCelebration => 'Comemoração';

  @override
  String get categoryCelebrities => 'Celebridades';

  @override
  String get categoryCelebrity => 'Celebridade';

  @override
  String get categoryCityscape => 'Paisagem urbana';

  @override
  String get categoryComedy => 'Comédia';

  @override
  String get categoryConcert => 'Show';

  @override
  String get categoryCooking => 'Culinária';

  @override
  String get categoryCostume => 'Fantasia';

  @override
  String get categoryCrafts => 'Artesanato';

  @override
  String get categoryCrime => 'Crime';

  @override
  String get categoryCulture => 'Cultura';

  @override
  String get categoryDance => 'Dança';

  @override
  String get categoryDiy => 'Faça você mesmo';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Educação';

  @override
  String get categoryEmotional => 'Emocionante';

  @override
  String get categoryEmotions => 'Emoções';

  @override
  String get categoryEntertainment => 'Entretenimento';

  @override
  String get categoryEvent => 'Evento';

  @override
  String get categoryFamily => 'Família';

  @override
  String get categoryFans => 'Fãs';

  @override
  String get categoryFantasy => 'Fantasia';

  @override
  String get categoryFashion => 'Moda';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Cinema';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Comida';

  @override
  String get categoryFootball => 'Futebol americano';

  @override
  String get categoryFurniture => 'Móveis';

  @override
  String get categoryGaming => 'Games';

  @override
  String get categoryGolf => 'Golfe';

  @override
  String get categoryGrooming => 'Cuidados pessoais';

  @override
  String get categoryGuitar => 'Guitarra';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Saúde';

  @override
  String get categoryHockey => 'Hóquei';

  @override
  String get categoryHoliday => 'Feriado';

  @override
  String get categoryHome => 'Casa';

  @override
  String get categoryHomeImprovement => 'Reforma';

  @override
  String get categoryHorror => 'Terror';

  @override
  String get categoryHospital => 'Hospital';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Design de interiores';

  @override
  String get categoryInterview => 'Entrevista';

  @override
  String get categoryKids => 'Crianças';

  @override
  String get categoryLifestyle => 'Estilo de vida';

  @override
  String get categoryMagic => 'Mágica';

  @override
  String get categoryMakeup => 'Maquiagem';

  @override
  String get categoryMedical => 'Medicina';

  @override
  String get categoryMusic => 'Música';

  @override
  String get categoryMystery => 'Mistério';

  @override
  String get categoryNature => 'Natureza';

  @override
  String get categoryNews => 'Notícias';

  @override
  String get categoryOutdoor => 'Ar livre';

  @override
  String get categoryParty => 'Festa';

  @override
  String get categoryPeople => 'Pessoas';

  @override
  String get categoryPerformance => 'Performance';

  @override
  String get categoryPets => 'Pets';

  @override
  String get categoryPolitics => 'Política';

  @override
  String get categoryPrank => 'Pegadinha';

  @override
  String get categoryPranks => 'Pegadinhas';

  @override
  String get categoryRealityShow => 'Reality show';

  @override
  String get categoryRelationship => 'Relacionamento';

  @override
  String get categoryRelationships => 'Relacionamentos';

  @override
  String get categoryRomance => 'Romance';

  @override
  String get categorySchool => 'Escola';

  @override
  String get categoryScienceFiction => 'Ficção científica';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Compras';

  @override
  String get categorySkateboarding => 'Skate';

  @override
  String get categorySkincare => 'Cuidados com a pele';

  @override
  String get categorySoccer => 'Futebol';

  @override
  String get categorySocialGathering => 'Encontro';

  @override
  String get categorySocialMedia => 'Redes sociais';

  @override
  String get categorySports => 'Esportes';

  @override
  String get categoryTalkShow => 'Talk show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Tecnologia';

  @override
  String get categoryTelevision => 'Televisão';

  @override
  String get categoryToys => 'Brinquedos';

  @override
  String get categoryTransportation => 'Transporte';

  @override
  String get categoryTravel => 'Viagem';

  @override
  String get categoryUrban => 'Urbano';

  @override
  String get categoryViolence => 'Violência';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Luta livre';

  @override
  String get profileSetupUploadStaged =>
      'Enviada — toque em Salvar para aplicar';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName bloqueado(a)';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName desbloqueado(a)';
  }

  @override
  String get inboxRemovedConversation => 'Conversa removida';

  @override
  String get inboxRestorePausedTitle =>
      'Algumas conversas não terminaram de restaurar';

  @override
  String get conversationRestorePausedTitle =>
      'Esta conversa ainda não terminou de restaurar';

  @override
  String get inboxRestoreRetryAction => 'Tentar de novo';

  @override
  String get inboxRestoringMessages => 'Restaurando suas mensagens…';

  @override
  String get inboxEmptyTitle => 'Ainda sem mensagens';

  @override
  String get inboxEmptySubtitle => 'O botão + não morde.';

  @override
  String get inboxLoadErrorTitle => 'As mensagens não carregaram';

  @override
  String get inboxLoadErrorSubtitle => 'Verifique sua conexão e tente de novo.';

  @override
  String get inboxFilterAll => 'Todas';

  @override
  String get inboxFilterUnread => 'Não lidas';

  @override
  String get dmBlockedThreadTitle => 'Você bloqueou esta conta';

  @override
  String get dmBlockedThreadBody =>
      'As mensagens ficam aqui para você ler ou capturar a tela. Desbloqueie para responder.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Você bloqueou $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você bloqueou $count pessoas aqui',
      many: 'Você bloqueou $count pessoas aqui',
      one: 'Você bloqueou $count pessoa aqui',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'As mensagens ficam aqui para você ler ou fazer captura de tela. Desbloqueie pelo perfil para responder.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As mensagens dessas pessoas ficam ocultas aqui. Elas ainda podem ver o que você envia.',
      many: 'As mensagens dessas pessoas ficam ocultas aqui. Elas ainda podem ver o que você envia.',
      one: 'As mensagens dessa pessoa ficam ocultas aqui. Ela ainda pode ver o que você envia.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nova conversa sem essas pessoas',
      many: 'Nova conversa sem essas pessoas',
      one: 'Nova conversa sem essa pessoa',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Mensagem oculta';

  @override
  String get dmHiddenMessageShowAction => 'Mostrar';

  @override
  String get dmUnresolvedThreadTitle =>
      'Não foi possível carregar esta conversa';

  @override
  String get dmUnresolvedThreadBody =>
      'Volte e abra de novo. Você vai poder responder assim que carregar.';

  @override
  String get inboxFilterBlocked => 'Bloqueados';

  @override
  String get inboxBlockedEmptyTitle => 'Nenhuma conversa bloqueada';

  @override
  String get inboxBlockedEmptySubtitle =>
      'As contas que você bloquear aparecem aqui.';

  @override
  String get inboxBlockedNoMessages => 'Sem mensagens';

  @override
  String get inboxUnreadEmptyTitle => 'Você está em dia';

  @override
  String get inboxUnreadEmptySubtitle => 'Sem mensagens não lidas no momento.';

  @override
  String get inboxSearchHint => 'Pesquisar mensagens';

  @override
  String get inboxSupportRowTitle => 'Moderação da Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Bugs, moderação, questões de conta — estamos ouvindo.';

  @override
  String get inboxSearchEmptyTitle => 'Sem resultados';

  @override
  String get inboxSearchEmptySubtitle => 'Tente outro nome ou outra palavra.';

  @override
  String inboxActionReport(String displayName) {
    return 'Denunciar $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Bloquear $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Desbloquear $displayName';
  }

  @override
  String get inboxActionRemove => 'Remover conversa';

  @override
  String get inboxRemoveConfirmTitle => 'Remover conversa?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Isso remove sua conversa com $displayName da sua caixa de entrada. Se essa pessoa te enviar mensagem de novo, uma nova conversa começa.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Remover';

  @override
  String get inboxCollabInviteCardTitle => 'Convite para colaborar';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Vídeo sem título';

  @override
  String get clickableTextViewVideoLink => 'Ver vídeo';

  @override
  String get messageExternalLinkDialogTitle => 'Abrir link externo?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Este link leva a um site externo e pode não ser seguro:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Abrir';

  @override
  String get inboxCollabInviteCoPostButton => 'Co-publicar';

  @override
  String get inboxCollabInviteNotMineButton => 'Não é meu';

  @override
  String get inboxCollabInvitePreviewTitle => 'Convite para co-publicar';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Convite para co-publicar de $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Co-publicar adiciona este vídeo à sua linha do tempo como uma colaboração.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Aceito';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Ignorado';

  @override
  String get inboxCollabInviteAcceptError =>
      'Não foi possível aceitar. Tente novamente.';

  @override
  String get inboxCollabInviteSentStatus => 'Convite enviado';

  @override
  String get inboxSharedVideoPreview => 'Compartilhou um vídeo';

  @override
  String get inboxFileMessageFile => 'Arquivo';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable =>
      'O Divine ainda não consegue abrir isso.';

  @override
  String get inboxFilePreviewFile => 'Enviou um arquivo';

  @override
  String get inboxFilePreviewPhoto => 'Enviou uma foto';

  @override
  String get inboxFilePreviewVideo => 'Enviou um vídeo';

  @override
  String get inboxFilePreviewAudio => 'Enviou uma mensagem de áudio';

  @override
  String get inboxVoiceMessageLabel => 'Mensagem de voz';

  @override
  String get inboxVoiceMessagePlay => 'Reproduzir mensagem de voz';

  @override
  String get inboxVoiceMessagePause => 'Pausar mensagem de voz';

  @override
  String get inboxVoiceMessageLoading => 'Carregando mensagem de voz';

  @override
  String get inboxVoiceMessagePosition => 'Posição na mensagem de voz';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position de $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Não foi possível carregar esta mensagem de voz. Toque em reproduzir para tentar novamente.';

  @override
  String get inboxVoiceMessageGone =>
      'Esta mensagem de voz não está mais disponível.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Esta mensagem de voz não pode ser reproduzida aqui.';

  @override
  String get inboxConversationCollabInvitePreview => 'Convite para colaborar';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Você foi convidado(a) para colaborar em $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Você foi convidado(a) para colaborar em um vídeo: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count convites de colaborador não foram enviados.',
      one: '$count convite de colaborador não foi enviado.',
    );
    return 'Vídeo publicado, mas $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Não conseguimos identificar com quem é esta conversa. Abra-a de novo pela caixa de entrada.';

  @override
  String get dmSendBlockedMessage =>
      'Você só pode mandar mensagem para contas oficiais da Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Ninguém está lendo esta conversa. Envie uma mensagem para a Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage => 'Não foi possível excluir para todos.';

  @override
  String get dmDeleteRefusedDetails =>
      'Algumas pessoas talvez ainda consigam ver esta mensagem.';

  @override
  String get dmRetiredThreadClosedTitle => 'Esta conversa está encerrada.';

  @override
  String get dmFormerModerationAccountName => 'Conta de moderação anterior';

  @override
  String get dmNoteToSelfName => 'Eu';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Este aviso da Divine Moderation não pode ser removido.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Movemos a Divine Moderation para uma nova conta. Ninguém lê mais esta.';

  @override
  String get dmRetiredThreadOpenSupport =>
      'Enviar mensagem para a Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Falha ao enviar a mensagem';

  @override
  String get dmResendFailedMessage => 'Ainda não foi possível enviar';

  @override
  String get dmSendFailedSubtitle => 'Reenvie agora, ou pare de tentar.';

  @override
  String get dmSendFailedRetry => 'Tentar novamente';

  @override
  String get dmSendPartialMessage =>
      'Enviado, mas não sincronizou com seus outros dispositivos';

  @override
  String get dmConversationLoadError =>
      'Não foi possível carregar as mensagens';

  @override
  String get dmConversationTyping => 'Digitando…';

  @override
  String get dmMessageInputHint => 'Diga alguma coisa…';

  @override
  String get dmMessageBubbleSentHint => 'Mensagem enviada';

  @override
  String get dmMessageBubbleReceivedHint => 'Mensagem recebida';

  @override
  String get dmMessageBubbleLongPressHint => 'Ações da mensagem';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Reenviar ou excluir esta mensagem';

  @override
  String get dmMessageActionCopyText => 'Copiar texto';

  @override
  String get dmMessageActionCopyVideoUrl => 'Copiar URL do vídeo';

  @override
  String get dmMessageActionDeleteForEveryone => 'Excluir para todos';

  @override
  String get dmMessageActionReport => 'Denunciar';

  @override
  String get dmMessageActionRetrySend => 'Reenviar';

  @override
  String get dmMessageActionCancelSend => 'Parar de tentar';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Adicionar reação com emoji personalizado';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Mensagem para $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Responder a si mesmo…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Responder a este reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Respondeu à sua pergunta: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Você respondeu: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Responder com um vídeo';

  @override
  String get dmReelReplyViewChat => 'Ver conversa';

  @override
  String get dmReelReplySentAnnouncement => 'Resposta enviada';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Você reagiu $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Não foi possível enviar';

  @override
  String get dmReelReplyUnverified => 'Não foi possível confirmar o envio';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Sua reação: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name reagiu com $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Enviando reação: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Não foi possível enviar sua reação $emoji. Toque duas vezes para tentar de novo';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Tentando a reação de novo';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Conclua a remoção da reação anterior antes de adicionar outra.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reações';

  @override
  String get dmReactionsViewA11yLabel => 'Ver quem reagiu';

  @override
  String get dmReactionRemoveAction => 'Remover';

  @override
  String get dmReactionRetryAction => 'Tentar novamente';

  @override
  String get dmFormatBold => 'Negrito';

  @override
  String get dmFormatItalic => 'Itálico';

  @override
  String get dmFormatStrikethrough => 'Tachado';

  @override
  String get dmFormatCode => 'Código';

  @override
  String get dmStatusFailed => 'Falha ao enviar';

  @override
  String get dmStatusNotSentToEveryone => 'Não enviado para todos';

  @override
  String get dmStatusNotSent => 'Não enviado';

  @override
  String get inboxConversationActionsSheetLabel => 'Ações da conversa';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Conversa com $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Não lida, conversa com $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Mostrar ações da conversa';

  @override
  String get exploreSearchHint => 'Buscar...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count vídeos';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Falha ao atualizar assinatura. Por favor, tente novamente.';

  @override
  String get curatedListEmptyTitle => 'Sem vídeos nesta lista';

  @override
  String get curatedListEmptySubtitle => 'Adicione alguns vídeos pra começar';

  @override
  String get curatedListLoadingVideos => 'Carregando vídeos...';

  @override
  String get curatedListFailedToLoad => 'Falha ao carregar lista';

  @override
  String get curatedListVideoNotAvailable => 'Vídeo indisponível';

  @override
  String get curatedListActionsTooltip => 'Ações da lista';

  @override
  String get curatedListDeleteConfirmTitle => 'Excluir lista?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Isso remove a lista dos relays. Os vídeos na lista não serão excluídos.';

  @override
  String get curatedListDeletedSnack => 'Lista excluída';

  @override
  String get curatedListDeleteFailed => 'Não foi possível excluir a lista';

  @override
  String get peopleListsActionsTooltip => 'Ações da lista';

  @override
  String get listDeleteAction => 'Excluir lista';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Excluir lista?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Isso remove a lista para todos. As pessoas nela não deixarão de ser seguidas.';

  @override
  String get peopleListsDeleteFailed => 'Não foi possível excluir a lista';

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonSomethingWentWrong => 'Algo deu errado';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonBack => 'Voltar';

  @override
  String get commonReload => 'Recarregar';

  @override
  String get commonClose => 'Fechar';

  @override
  String get commonNotNow => 'Agora não';

  @override
  String get commonLoading => 'Carregando';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Não foi possível atualizar a capa. Tente novamente.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Capa atualizada';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Publicar sem as credenciais de conteúdo?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Não foi possível adicionar as credenciais de conteúdo a este vídeo. Gere novamente para tentar outra vez ou publique como está.';

  @override
  String get videoMetadataC2paMissingNote =>
      'As credenciais de conteúdo precisam de conexão com a internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'O serviço de credenciais de conteúdo não respondeu. Não é problema da sua conexão.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Gerar novamente';

  @override
  String get videoMetadataC2paMissingSkip => 'Ignorar';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Sem credenciais de conteúdo nesta versão';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Esta versão do Divine não consegue incorporar credenciais de conteúdo nos seus vídeos. Você ainda pode publicá-los normalmente.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Instale o Divine pela Zapstore ou pelo Google Play para adicionar credenciais de conteúdo.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Instale o Divine pela App Store para adicionar credenciais de conteúdo.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'A animação não foi baixada';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Não foi possível baixar a animação de $names. Tente novamente ou continue com a versão estática.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Usar versão estática';

  @override
  String get videoMetadataLooksMissingTitle => 'O efeito não foi baixado';

  @override
  String get videoMetadataLooksMissingBody =>
      'Não foi possível baixar um efeito deste vídeo. Tente novamente ou continue sem ele.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Continuar sem o efeito';

  @override
  String get videoMetadataGenerationFailed => 'Falha na geração';

  @override
  String get videoMetadataTags => 'Tags';

  @override
  String get videoMetadataExpiration => 'Validade';

  @override
  String get videoMetadataExpirationNotExpire => 'Não expira';

  @override
  String get videoMetadataExpirationOneDay => '1 dia';

  @override
  String get videoMetadataExpirationOneWeek => '1 semana';

  @override
  String get videoMetadataExpirationOneMonth => '1 mês';

  @override
  String get videoMetadataExpirationOneYear => '1 ano';

  @override
  String get videoMetadataExpirationOneDecade => '1 década';

  @override
  String get videoMetadataContentWarnings => 'Avisos de conteúdo';

  @override
  String get videoEditorStickers => 'Stickers';

  @override
  String get trendingTitle => 'Em alta';

  @override
  String get libraryDeleteConfirm => 'Excluir';

  @override
  String get libraryWebUnavailableHeadline => 'A biblioteca fica no app móvel';

  @override
  String get libraryWebUnavailableDescription =>
      'Rascunhos e clipes ficam no seu dispositivo — abra o Divine no celular para gerenciá-los.';

  @override
  String get librarySeriesGuideTitle => 'Como funcionam as séries';

  @override
  String get librarySeriesIntro =>
      'Uma série reúne seus vídeos para que as pessoas possam assistir a eles em ordem.';

  @override
  String get librarySeriesVisibility =>
      'O nome e a descrição da sua série são públicos mesmo antes de você adicionar o primeiro episódio.';

  @override
  String get librarySeriesAddHelp =>
      'Escolha os vídeos que você já publicou na ordem em que quer que eles sejam reproduzidos. Se você mover um vídeo para outra série, ele sai da primeira.';

  @override
  String get librarySeriesPostHelp =>
      'Escolha uma série em “Detalhes da postagem”. Um rascunho só vira episódio quando você publica o vídeo.';

  @override
  String get librarySeriesManageHelp =>
      'Toque em uma série para editar os detalhes. Se você remover um episódio da série, o vídeo continua no seu perfil.';

  @override
  String get librarySeriesOrderHelp =>
      'Arraste os seis pontinhos ao lado de um episódio para movê-lo. Depois, toque na marca de seleção para salvar as alterações. O primeiro vídeo é o episódio 1.';

  @override
  String get librarySeriesSignIn => 'Entre para criar e gerenciar séries.';

  @override
  String get librarySeriesEdit => 'Editar série';

  @override
  String get libraryNoDraftsForSeries => 'Não há rascunhos para adicionar';

  @override
  String get librarySeriesAddDrafts => 'Adicionar rascunhos';

  @override
  String get libraryTabDrafts => 'Rascunhos';

  @override
  String get libraryTabClips => 'Clipes';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'De outras pessoas';

  @override
  String get libraryScheduledSectionTitle => 'Agendados';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Sai $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Aguardando o servidor';

  @override
  String get libraryScheduledBadgeFailed => 'Não saiu';

  @override
  String get libraryScheduledBadgeUploading => 'Enviando';

  @override
  String get libraryScheduledRemoteTitle => 'Agendado em outro dispositivo';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Mais ações para $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Mudar o horário';

  @override
  String get libraryScheduledActionPublishNow => 'Publicar agora';

  @override
  String get libraryScheduledActionRetry => 'Tentar de novo';

  @override
  String get libraryScheduledActionCancel => 'Cancelar a publicação';

  @override
  String get libraryScheduledCancelTitle => 'Cancelar esta publicação?';

  @override
  String get libraryScheduledCancelMessage =>
      'Ela volta para os seus rascunhos. Nada é publicado.';

  @override
  String get libraryScheduledCancelConfirm => 'Sim, cancelar';

  @override
  String get libraryScheduledCancelKeep => 'Manter';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Cancelada. Está de volta nos seus rascunhos.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'Movida para o novo horário.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Publicada.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Tentando de novo.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Tarde demais — essa já saiu.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Não deu para falar com o relay. Tente de novo daqui a pouco.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Não funcionou. Tente de novo.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Excluir clipes selecionados';

  @override
  String get libraryCloseSemanticLabel => 'Fechar biblioteca';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Parar de selecionar clipes';

  @override
  String get librarySelectClipsSemanticLabel => 'Selecionar clipes';

  @override
  String get libraryGridSizeLabel => 'Tamanho da grade';

  @override
  String get libraryDisplayOptionsLabel => 'Ordenação e tamanho da grade';

  @override
  String get libraryMoreActionsSemanticLabel => 'Mais ações da biblioteca';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colunas',
      one: '$count coluna',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Selecionar';

  @override
  String get librarySortNewestCreation => 'Criação mais recente';

  @override
  String get librarySortOldestCreation => 'Criação mais antiga';

  @override
  String get librarySortLongestClip => 'Clipe mais longo';

  @override
  String get librarySortShortestClip => 'Clipe mais curto';

  @override
  String get librarySortSquareFirst => 'Quadrados primeiro';

  @override
  String get librarySortVerticalFirst => 'Verticais primeiro';

  @override
  String get libraryDeleteClipsWarning => 'Não dá para desfazer.';

  @override
  String get libraryPreparingVideo => 'Preparando vídeo...';

  @override
  String libraryCreateVideo(int count) {
    return 'Criar vídeo ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes',
      one: '$count clipe',
    );
    return '$_temp0 salvos em $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount salvos, $failureCount falharam';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Não foi possível salvar em $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Permissão negada para $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Adicionar clipes da sua galeria';

  @override
  String get libraryGalleryImportExplainerTitle => 'Traga seus clipes de volta';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Você só pode trazer de volta clipes gravados com a câmera do Divine. Primeiro verificamos cada um com C2PA, para que nada mais entre nos seus clipes.';

  @override
  String get libraryGalleryImportExplainerButton => 'Escolher clipes';

  @override
  String get libraryGalleryImportTitle => 'Adicionar da galeria';

  @override
  String get libraryGalleryImportItemWaiting => 'Aguardando…';

  @override
  String get libraryGalleryImportItemChecking => 'Verificando…';

  @override
  String get libraryGalleryImportItemAdded => 'Adicionado aos seus clipes';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Já está nos seus clipes';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Não foi possível confirmar que foi gravado com o Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Não dá para verificar agora. Tente de novo mais tarde.';

  @override
  String get libraryGalleryImportDone => 'Concluído';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Salvar os clipes selecionados na sua galeria';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clipes foram salvos sem a prova deles, então eles não podem voltar para os seus clipes.',
      many:
          '$count clipes foram salvos sem a prova deles, então eles não podem voltar para os seus clipes.',
      one:
          '$count clipe foi salvo sem a prova dele, então ele não pode voltar para os seus clipes.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Detalhes';

  @override
  String get libraryGallerySaveWarningTitle => 'Salvos sem prova';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Só podem voltar da sua galeria os clipes com prova de que foram gravados com o Divine. As cópias destes clipes foram salvas sem ela.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Não deu para adicionar a prova agora, talvez porque você estava offline. Tente de novo para salvar uma cópia com a prova.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Clipes em stop motion são feitos de fotos, que não podem ter prova.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Esta versão do Divine não consegue adicionar prova aos clipes.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Este clipe não tem prova, e o Divine não consegue adicioná-la depois.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Salvo com a prova';

  @override
  String get libraryGallerySaveSigning =>
      'Adicionando a prova aos seus clipes…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Salvando o clipe $current de $total…',
      many: 'Salvando o clipe $current de $total…',
      one: 'Salvando seu clipe…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes excluídos',
      one: '$count clipe excluído',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Desfazer';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Será excluído automaticamente em $daysLeft dias',
      one: 'Será excluído automaticamente amanhã',
      zero: 'Será excluído automaticamente hoje',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts =>
      'Não foi possível carregar os rascunhos';

  @override
  String get libraryCouldNotLoadClips => 'Não foi possível carregar os clipes';

  @override
  String get libraryOpenErrorDescription =>
      'Algo deu errado ao abrir a biblioteca. Tente de novo.';

  @override
  String get libraryNoDraftsYetTitle => 'Ainda não há rascunhos';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Vídeos salvos como rascunho aparecerão aqui';

  @override
  String get libraryNoSavedClipsTitle => 'Nenhum clipe salvo ainda';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Os clipes de outras pessoas que você salvar vão aparecer aqui.';

  @override
  String get libraryNoClipsYetTitle => 'Ainda não há clipes';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Seus clipes gravados aparecerão aqui';

  @override
  String get libraryDraftDeletedSnackbar => 'Rascunho excluído';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Falha ao excluir rascunho';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Rascunho duplicado';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Falha ao duplicar rascunho';

  @override
  String get libraryDraftInProgressBadge => 'Em andamento';

  @override
  String get libraryDraftActionPost => 'Publicar';

  @override
  String get libraryDraftActionEdit => 'Editar';

  @override
  String get libraryDraftActionDuplicate => 'Duplicar';

  @override
  String get libraryDraftActionConvertToClip => 'Converter em clipe';

  @override
  String get libraryDraftConvertingToClip => 'Convertendo em clipe...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Rascunho convertido em clipe';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Falha ao converter rascunho';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Não foi possível preparar o texto e os stickers deste rascunho. Abra no editor e tente de novo.';

  @override
  String get libraryDraftActionShare => 'Compartilhar rascunho';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Enviar um rascunho editável para $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Você compartilha os clipes originais e o histórico de edição. Quem receber pode ver os trechos cortados, editar a própria cópia, publicá-la ou enviá-la de volta.';

  @override
  String get libraryDraftShareFailed => 'Não foi possível enviar o rascunho.';

  @override
  String get libraryDraftShareTooLarge =>
      'O rascunho é grande demais para enviar.';

  @override
  String get dmSharedDraft => 'Rascunho compartilhado';

  @override
  String get dmOpenDraft => 'Importar e editar';

  @override
  String get dmDraftImportFailed => 'Não foi possível importar o rascunho.';

  @override
  String get libraryDraftSent => 'Rascunho enviado';

  @override
  String get libraryDraftActionDelete => 'Excluir rascunho';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (cópia $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Excluir rascunho';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Excluir \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Excluir clipe';

  @override
  String get libraryDeleteClipMessage => 'Excluir este clipe?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Primeiro ele vai para a lixeira, então você ainda pode restaurá-lo.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Gravar um vídeo';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Clipe de vídeo, $duration segundos';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Arquivado. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Ainda não está na sua galeria. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Na sua galeria sem credenciais de conteúdo. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Clipe em stop motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Selecionado, número $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Não selecionado';

  @override
  String get videoClipSemanticHintDisabled => 'Desabilitado';

  @override
  String get videoClipSemanticHintSelect => 'Toque para selecionar';

  @override
  String get videoClipSemanticHintDeselect => 'Toque para desmarcar';

  @override
  String get videoClipSemanticHintPreview => 'Toque para visualizar';

  @override
  String get routerInvalidCreator => 'Criador inválido';

  @override
  String get routerInvalidHashtagRoute => 'Rota de hashtag inválida';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Não foi possível carregar os vídeos';

  @override
  String get categoryGalleryNoVideosInCategory => 'Sem vídeos nesta categoria';

  @override
  String get categoryGallerySortOptionsLabel =>
      'Opções de ordenação da categoria';

  @override
  String get categoryGallerySortHot => 'Em alta';

  @override
  String get categoryGallerySortNew => 'Novos';

  @override
  String get categoryGallerySortClassic => 'Clássicos';

  @override
  String get categoryGallerySortForYou => 'Pra você';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Não foi possível carregar as categorias';

  @override
  String get categoriesNoCategoriesAvailable => 'Nenhuma categoria disponível';

  @override
  String get notificationsEmptyTitle => 'Sem atividade ainda';

  @override
  String get notificationsEmptySubtitle =>
      'Quando alguém interagir com seu conteúdo, você vê aqui';

  @override
  String get appsPermissionsTitle => 'Permissões de integração';

  @override
  String get appsPermissionsRevoke => 'Revogar';

  @override
  String get appsPermissionsEmptyTitle =>
      'Nenhuma permissão de integração salva';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Integrações aprovadas aparecem aqui depois que você lembra uma aprovação de acesso.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName quer sua aprovação';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Este app está pedindo acesso pelo sandbox aprovado do Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Origem';

  @override
  String get nostrAppPermissionMethod => 'Método';

  @override
  String get nostrAppPermissionCapability => 'Capacidade';

  @override
  String get nostrAppPermissionEventKind => 'Tipo de evento';

  @override
  String get nostrAppPermissionAllow => 'Permitir';

  @override
  String get appsDetailDefaultTitle => 'App integrado';

  @override
  String get appsDetailNotFoundTitle => 'Integração não encontrada';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Esta integração aprovada não está mais disponível no Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Como funciona';

  @override
  String get appsDetailHowItWorksBody =>
      'Este é um app de terceiros aprovado que roda dentro do Divine. O Divine só concede recursos revisados para esta integração e bloqueia a navegação para fora das origens aprovadas.';

  @override
  String get appsDetailAboutTitle => 'Sobre';

  @override
  String get appsDetailPrimaryOriginTitle => 'Origem principal';

  @override
  String get appsDetailApprovedOriginsTitle => 'Origens aprovadas';

  @override
  String get appsDetailCapabilitiesTitle => 'Recursos disponíveis';

  @override
  String get appsDetailAskBeforeTitle => 'Perguntar antes';

  @override
  String get appsDetailOpenButton => 'Abrir integração';

  @override
  String get appsDetailNoneDeclared => 'Nada declarado ainda';

  @override
  String get appsDirectoryTitle => 'Apps integrados';

  @override
  String get appsDirectoryIntroTitle => 'Apps de terceiros aprovados';

  @override
  String get appsDirectoryIntroBody =>
      'Apps de terceiros aprovados que rodam dentro do Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'Não foi possível carregar os apps integrados';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Puxe para tentar as integrações aprovadas de novo.';

  @override
  String get appsDirectoryEmptyTitle => 'Nenhuma integração aprovada ainda';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Apps de terceiros aprovados vão aparecer aqui conforme o Divine adicioná-los.';

  @override
  String get appsDirectoryRefresh => 'Atualizar';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Os apps integrados rodam no Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'As integrações aprovadas só estão disponíveis no celular por enquanto.';

  @override
  String get appsSandboxUnavailableTitle => 'Integração indisponível';

  @override
  String get appsSandboxUnavailableBody =>
      'Abra as integrações aprovadas pela aba Apps integrados para que o Divine possa aplicar a política de acesso correta.';

  @override
  String get appsSandboxLoadingTitle => 'Carregando integração';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Verificando a integração aprovada antes de abrir.';

  @override
  String get appsSandboxBlockedTitle => 'Bloqueado por segurança';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Esta integração tentou sair da origem aprovada.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Link do post copiado para a área de transferência';

  @override
  String get shareCopiedEventJson =>
      'JSON do evento Nostr copiado para a área de transferência';

  @override
  String get shareCopiedEventId =>
      'ID do evento Nostr copiado para a área de transferência';

  @override
  String get authHeroTaglineAuthentic => 'Momentos autênticos.';

  @override
  String get authHeroTaglineHuman => 'Criatividade humana.';

  @override
  String get keyImportFailedToImport =>
      'Falha ao importar a chave ou conectar o bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL de bunker inválida';

  @override
  String get keyImportInvalidFormat =>
      'Formato inválido. Use nsec..., hex, ncryptsec1... ou bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Formato de nsec inválido. Deve ter 63 caracteres';

  @override
  String get keyImportKeyFieldLabel => 'Chave privada ou URL de bunker';

  @override
  String get keyImportKeyRequired =>
      'Digite sua chave privada ou URL de bunker';

  @override
  String get keyImportPasswordRequired =>
      'Digite a senha desta chave criptografada';

  @override
  String get keyImportSecurityWarningBody =>
      'Nunca compartilhe sua chave privada com ninguém. Esta chave dá acesso total à sua identidade Nostr.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Mantenha sua chave privada em segurança!';

  @override
  String get keyImportSubtitle =>
      'Importe sua identidade Nostr existente usando sua chave privada ou uma URL de bunker.';

  @override
  String get keyImportTitle => 'Importe sua\nidentidade Nostr';

  @override
  String get commentAuthorYouIndicator => 'Você';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Ver o perfil de $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Excluir comentário';

  @override
  String get commentOptionsEditSemanticLabel => 'Editar comentário';

  @override
  String get commentOptionsFlagContentLabel => 'Sinalizar conteúdo';

  @override
  String get commentOptionsFlagContentSemanticLabel =>
      'Sinalizar este conteúdo';

  @override
  String get commentOptionsTitle => 'Opções';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Ainda estamos importando os comentários antigos do arquivo. Eles não estão prontos ainda.';

  @override
  String get commentsEmptyClassicVineTitle => 'Vine clássico';

  @override
  String get commentsInputEditingLabel => 'Editando';

  @override
  String get commentsInputSemanticHint => 'Adicionar um comentário';

  @override
  String get commentsInputSemanticHintEdit => 'Editar comentário';

  @override
  String get commentsInputSemanticHintReply => 'Adicionar uma resposta';

  @override
  String get commentsInputSemanticLabel => 'Campo de comentário';

  @override
  String get commentsInputSemanticLabelEdit => 'Campo de edição';

  @override
  String get commentsInputSemanticLabelReply => 'Campo de resposta';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Ver o perfil de $displayName';
  }

  @override
  String get classicsEmptyDescription =>
      'O arquivo Clássicos está sendo carregado';

  @override
  String get classicsEmptyTitle => 'Nenhum clássico encontrado';

  @override
  String get classicsErrorTitle => 'Falha ao carregar os Clássicos';

  @override
  String get classicsUnavailableDescription =>
      'Os Clássicos só estão disponíveis quando conectado aos relays Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Mude para um relay com Funnelcake nas Configurações para acessar o arquivo Clássicos.';

  @override
  String get classicsUnavailableTitle => 'Clássicos indisponíveis';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Seja o primeiro a postar um vídeo com esta hashtag!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Nenhum vídeo encontrado para #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Isso pode levar alguns instantes';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Carregando vídeos sobre #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Adicione hashtags... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Volte mais tarde para ver conteúdo novo';

  @override
  String get newDivinersTabEmptyTitle => 'Nenhum vídeo em Novos Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Nenhum vídeo em Recentes';

  @override
  String get popularVideosContextTitle => 'Vídeos populares';

  @override
  String get popularVideosEmptySubtitle =>
      'Volte mais tarde para ver conteúdo novo';

  @override
  String get popularVideosEmptyTitle => 'Nenhum vídeo em Vídeos populares';

  @override
  String get popularVideosErrorTitle => 'Falha ao carregar os vídeos em alta';

  @override
  String get popularVideosFeedSourceLabel => 'Fonte do feed popular';

  @override
  String get trendingHashtagsLoading => 'Carregando hashtags...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Ver vídeos marcados com $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Autor do vídeo: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Descrição do vídeo: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'A visão do Divine é dar a você uma verdadeira escolha algorítmica. Em vez de ficar preso a um único algoritmo de caixa-preta, você poderá escolher entre várias abordagens de recomendação:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Linha do tempo cronológica dos criadores que você segue';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Isso coloca você no controle da sua atenção, em vez de deixá-la nas mãos da plataforma. Você deve saber como seu feed é organizado e ter o poder de mudá-lo quando quiser.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Feeds personalizados criados pela comunidade para temas como música, comédia ou arte';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Feed \"Para você\" personalizado';

  @override
  String get forYouAlgorithmChoiceTitle => 'Seu algoritmo, sua escolha';

  @override
  String get forYouAlgorithmChoiceTrending => 'Conteúdo em alta e popular';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Sinal forte — você se engajou o suficiente para responder';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'O Divine presta atenção em como você interage com o conteúdo para entender o que você curte. Toda vez que você assiste a um vídeo, reage a ele, deixa um comentário ou o reposta, o sistema anota.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Como funciona';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Ações diferentes sinalizam níveis diferentes de interesse:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Se você ainda não construiu um histórico de visualização, mostramos uma mistura do que está popular e em alta no momento junto com envios recentes. Isso te dá um ótimo ponto de partida para explorar.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Conforme você assiste, curte e se engaja com o conteúdo, as recomendações vão ficando cada vez mais personalizadas. Com o tempo, seu feed Para você revela vídeos de criadores que você talvez nunca tivesse descoberto por conta própria.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Novo no Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Estamos construindo um sistema aberto em que desenvolvedores podem implementar os próprios algoritmos, e você pode escolher quais usar — ou não usar nenhum.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Código aberto e transparente';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Sinal médio — um jeito rápido de demonstrar apreço';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reações';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Sinal mais forte — compartilhar com seus seguidores é um endosso poderoso';

  @override
  String get forYouAlgorithmSubtitle =>
      'Movido pelo Gorse, um motor de recomendação de código aberto';

  @override
  String get forYouAlgorithmTitle => 'O algoritmo do Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Sinal leve — indica interesse básico';

  @override
  String get forYouEmptyDescription =>
      'Assista e curta alguns vídeos para receber recomendações personalizadas.';

  @override
  String get forYouEmptyTitle => 'Nenhuma recomendação ainda';

  @override
  String get forYouErrorTitle => 'Falha ao carregar as recomendações';

  @override
  String get forYouUnavailableDescription =>
      'As recomendações personalizadas exigem conexão com o Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Para você indisponível';

  @override
  String get inboxConversationOptionsLabel => 'Opções';

  @override
  String get inboxConversationViewProfileButton => 'Ver perfil';

  @override
  String get inboxMessageRequestsEmpty => 'Nenhuma solicitação de mensagem';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solicitações de mensagem, $count não lidas',
      many: 'Solicitações de mensagem, $count não lidas',
      one: 'Solicitações de mensagem, $count não lida',
      zero: 'Solicitações de mensagem',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Solicitações de mensagem';

  @override
  String get inboxMessagesTab => 'Mensagens';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Solicitação de mensagem de $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Enviou uma solicitação de mensagem';

  @override
  String get inboxRequestsMarkAllRead =>
      'Marcar todas as solicitações como lidas';

  @override
  String get inboxRequestsRemoveAll => 'Remover todas as solicitações';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Recusar e remover';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Solicitação de $displayName recusada';
  }

  @override
  String get messageRequestLoadFailed =>
      'Não foi possível carregar esta solicitação.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count seguidores';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count vídeos';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensagens',
      one: '$count mensagem',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Ver mensagens';

  @override
  String get messageRequestViewProfileButton => 'Ver perfil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName quer te enviar mensagem, e enviou $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Este grupo quer te enviar mensagem, e enviou $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Neste grupo';

  @override
  String get deleteAccountAccountChanged =>
      'Você trocou de conta, então nada foi excluído. Abra a exclusão de novo para a conta que você quer remover.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Para confirmar, digite:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Para confirmar, digite seu nome de usuário:';

  @override
  String get deleteAccountConfirmationHint => 'Digite DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Digite seu nome de usuário';

  @override
  String get deleteAccountDeleteAllContentButton => 'Excluir todo o conteúdo';

  @override
  String get accountDeletionRecoveryTitle => 'Excluindo sua conta';

  @override
  String get accountDeletionRecoveryBody =>
      'Não conseguimos concluir a exclusão da sua conta. Seu nome de usuário está reservado para você e ainda pode ser recuperado.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Recuperar meu nome de usuário';

  @override
  String get accountDeletionProcessingBody =>
      'A exclusão da sua conta pode levar até um dia. Você pode fechar o app ou usar outra conta enquanto concluímos.';

  @override
  String get accountDeletionOverdueBody =>
      'A exclusão da sua conta está demorando mais do que deveria. Fale com o suporte e nós a concluiremos.';

  @override
  String get accountDeletionOtherAccountPending =>
      'A exclusão de outra conta ainda está sendo processada neste dispositivo. Aguarde a conclusão antes de excluir esta conta.';

  @override
  String get accountDeletionCancellingBody =>
      'Estamos cancelando sua exclusão. Confira de novo antes de sair desta tela.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Ainda não conseguimos recuperar seu nome de usuário. Verifique sua conexão e tente de novo.';

  @override
  String get accountDeletionUsernameRestored =>
      'Seu nome de usuário foi recuperado. Sua conta não foi excluída.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Não conseguimos verificar o status da sua exclusão. Verifique sua conexão e tente de novo.';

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
      'A exclusão de conta não está disponível no momento. Nada foi excluído.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Não conseguimos concluir a exclusão da sua conta. Tente novamente.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Confirmação final';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Solicitações de exclusão enviadas, mas suas chaves podem não ter sido totalmente removidas deste dispositivo. Vá em Configurações → Chaves Nostr → Remover chaves para tentar de novo.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Solicitações de exclusão enviadas e você foi desconectado, mas alguns dados locais não puderam ser removidos deste dispositivo.';

  @override
  String get deleteAccountPreparingDeletion => 'Preparando a exclusão...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total eventos';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Isso remove o login local desta conta deste dispositivo. Não vai excluir sua conta Divine nem sua identidade Nostr.\n\nSeus rascunhos e clipes continuam salvos neste dispositivo para esta conta. Se esta for sua última conta local, você voltará para a tela de login.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Remover do dispositivo';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Remover esta conta deste dispositivo?';

  @override
  String get deleteAccountReauthRequired =>
      'Entre novamente para excluir sua conta. Nada foi excluído ainda.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'As solicitações de exclusão das suas publicações foram enviadas, mas não conseguimos concluir a exclusão da sua conta. Tente de novo daqui a pouco.';

  @override
  String get deleteAccountSuccess =>
      'Sua conta Divine foi excluída. Foram enviadas solicitações de exclusão para suas publicações no Nostr, mas alguns relays, clientes ou caches podem manter cópias.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Exclusão da conta solicitada. Não foi possível confirmar individualmente a exclusão de algumas publicações existentes.';

  @override
  String get deleteAccountWarningBody =>
      'Isso envia solicitações de exclusão da sua conta e do seu conteúdo, exclui sua conta Divine quando possível e desconecta você neste dispositivo. Alguns relays, clientes e índices de busca podem manter cópias. Outros dispositivos conectados continuam ativos até você remover as chaves lá. Os rascunhos e clipes salvos neste dispositivo para esta conta serão excluídos.';

  @override
  String get findPeopleNoContacts =>
      'Nenhum contato encontrado.\nComece a seguir pessoas para vê-las aqui.';

  @override
  String get geoBlockedCityLabel => 'Cidade';

  @override
  String get geoBlockedCountryLabel => 'País';

  @override
  String get geoBlockedDefaultReason =>
      'Este serviço não está disponível na sua região por causa de regulamentações locais.';

  @override
  String get geoBlockedLegalNotice =>
      'Respeitamos as leis e regulamentações locais. Esta restrição é baseada na localização do seu endereço IP.';

  @override
  String get geoBlockedRegionLabel => 'Região';

  @override
  String get geoBlockedTitle => 'Serviço indisponível';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Tentando enviar de novo…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Salvar nos rascunhos';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Salvo nos rascunhos';

  @override
  String get uploadFailureSheetTitle => 'Falha no envio';

  @override
  String get uploadFailureSheetTryAgainButton => 'Tentar novamente';

  @override
  String get videoEditorAudioImportAudio => 'Importar áudio';

  @override
  String get videoEditorAudioImportFailed => 'Falha ao importar o áudio.';

  @override
  String get publishErrorNotSignedIn =>
      'Entre na sua conta para publicar vídeos.';

  @override
  String get publishErrorNoRetry => 'Nenhum envio para tentar novamente.';

  @override
  String get publishErrorNoInternet =>
      'Sem conexão com a internet. Verifique seu Wi-Fi ou dados móveis e tente novamente.';

  @override
  String get publishErrorServerUnreachable =>
      'Não foi possível acessar o servidor. Tente novamente em instantes.';

  @override
  String get publishErrorTimeout =>
      'O tempo de envio esgotou. Tente uma conexão melhor ou um vídeo menor.';

  @override
  String get publishErrorTls =>
      'Falha na conexão segura. Verifique sua rede — Wi-Fi público pode bloquear envios.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'O servidor de mídia ($serverName) não está disponível. Você pode escolher outro nas configurações.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'O arquivo de vídeo é grande demais para o servidor. Tente cortá-lo ou reduzir a qualidade.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'O servidor de mídia ($serverName) teve um erro interno. Você pode escolher outro nas configurações.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'O servidor de mídia ($serverName) está temporariamente fora do ar. Tente novamente em breve ou escolha outro nas configurações.';
  }

  @override
  String get publishErrorForbidden =>
      'Você não tem permissão para enviar para este servidor.';

  @override
  String get publishErrorFileNotFound =>
      'Não foi possível encontrar o arquivo de vídeo. Ele pode ter sido excluído. Grave de novo e tente novamente.';

  @override
  String get publishErrorLowStorage =>
      'Não há espaço suficiente no seu dispositivo. Libere espaço e tente novamente.';

  @override
  String get publishErrorThumbnailFailed =>
      'O vídeo foi enviado, mas não foi possível preparar a miniatura. Tente novamente.';

  @override
  String get publishErrorNostrPublishFailed =>
      'O vídeo foi enviado, mas não foi possível publicar o post. Verifique suas configurações de relay e tente novamente.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'O vídeo foi enviado, mas o áudio dele não está liberado para reutilização. Escolha outro áudio para publicar.';

  @override
  String get publishErrorInterrupted =>
      'Este envio foi interrompido. Quer tentar de novo?';

  @override
  String get publishErrorAccountChanged =>
      'Este vídeo é de outra conta. Volte para essa conta para publicá-lo.';

  @override
  String get publishErrorScheduleRejected =>
      'O relay não conseguiu guardar esta publicação para depois. Escolha outro horário ou publique agora.';

  @override
  String get publishErrorGeneric => 'Algo deu errado. Tente novamente.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Este episódio foi publicado, mas ainda não está na sua série. Tente novamente para adicioná-lo.';

  @override
  String get publishErrorRateLimited =>
      'Muitos envios agora. Espere um momento e tente novamente.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Sua sessão de envio expirou. Tente novamente.';

  @override
  String get publishErrorPermissionDenied =>
      'O Divine não tem permissão para enviar. Verifique as permissões do app nas suas configurações e tente novamente.';

  @override
  String get publishErrorOutOfMemory =>
      'Seu dispositivo está com pouca memória. Feche alguns apps e tente novamente.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Não foi possível preparar o texto e os stickers deste rascunho. Abra no editor e poste de novo.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Sua conta não pode publicar um sticker de pergunta, porque as respostas chegam como mensagens privadas. Remova-o e publique de novo.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Sua conta não pode publicar um sticker de evento. Remova-o e publique de novo.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Seu dispositivo não consegue exportar tantos clipes separados de uma vez. Devolva alguns à linha do tempo e tente novamente.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Seu dispositivo não consegue exportar tantos clipes separados de uma vez. Abra o rascunho no editor, devolva alguns à linha do tempo e poste de novo.';

  @override
  String get publishErrorUnknownServer => 'Servidor desconhecido';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtro: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Nenhum resultado encontrado para \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Ver vídeos marcados com $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Som: $soundName de $creatorName. Toque para ver os detalhes do som.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Som original de $creatorName. Toque para usar este som.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Som: $soundName de $creatorName. Toque para ver os detalhes.';
  }

  @override
  String get soundDetailLoadError =>
      'Falha ao carregar o som. Por favor, tente novamente.';

  @override
  String get soundDetailNotFoundMessage =>
      'Não foi possível encontrar este som';

  @override
  String get soundDetailNotFoundTitle => 'Som não encontrado';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loops';
  }

  @override
  String get originalSoundUnavailableBody =>
      'O áudio deste vídeo não está disponível separadamente.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Som original - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'Viner OG';

  @override
  String get profileBadgeOgVinerBody =>
      'Essa pessoa postou um Vine original que a Divine encontrou no arquivo. Não é um selo de verificação de conta.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Marca de verificação do perfil';

  @override
  String get profileBadgeCheckmarkBody =>
      'A Divine dá essa marca às contas da equipe. É separado do NIP-05, dos links de conta verificados e do status de Viner OG.';

  @override
  String get unfollowConfirmButton => 'Deixar de seguir';

  @override
  String get videoClipSaveFailed => 'Falha ao salvar o clipe';

  @override
  String videoClipSaveTo(String destination) {
    return 'Salvar em $destination';
  }

  @override
  String get videoClipDelete => 'Excluir clipe';

  @override
  String get bugReportSendReport => 'Enviar relatório';

  @override
  String get supportSubjectRequiredLabel => 'Assunto *';

  @override
  String get supportPublicSubmissionTitle => 'Publicação pública no GitHub';

  @override
  String get supportPublicSubmissionMessage =>
      'O que você escrever aqui, junto com informações básicas do dispositivo, como o modelo do seu celular e a versão do app, será publicado no GitHub para que a equipe possa trabalhar nos problemas dos nossos repositórios públicos. Sua conta e os logs de diagnóstico do app ficam em sigilo com a nossa equipe de suporte. Não inclua nada que você não queira que seja público.';

  @override
  String get supportRequiredHelper => 'Obrigatório';

  @override
  String get supportFieldLimitReached =>
      'Esse é o tamanho máximo. O que passou disso não foi adicionado.';

  @override
  String get bugReportSubjectHint => 'Resumo curto do problema';

  @override
  String get bugReportDescriptionRequiredLabel => 'O que aconteceu? *';

  @override
  String get bugReportDescriptionHint =>
      'Descreva o problema que você encontrou';

  @override
  String get bugReportStepsLabel => 'Passos para reproduzir';

  @override
  String get bugReportStepsHint =>
      '1. Vá para...\n2. Toque em...\n3. Veja o erro';

  @override
  String get bugReportExpectedBehaviorLabel => 'Comportamento esperado';

  @override
  String get bugReportExpectedBehaviorHint => 'O que deveria ter acontecido?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Informações do dispositivo e logs serão incluídos automaticamente.';

  @override
  String get bugReportProfileHoldTip =>
      'Atalho: quando a barra inferior estiver visível, pressione e segure sua foto de perfil para reportar um bug de qualquer tela.';

  @override
  String get bugReportSuccessMessage =>
      'Valeu! Recebemos seu relatório e vamos usar pra deixar o Divine melhor.';

  @override
  String get bugReportAttachImages => 'Anexar imagens';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count de $max imagens selecionadas';
  }

  @override
  String get bugReportRemoveImage => 'Remover imagem';

  @override
  String get bugReportUploadFailed =>
      'Não conseguimos enviar a imagem escolhida. Tente de novo ou mande o relato sem ela.';

  @override
  String get bugReportSendFailed =>
      'Falha ao enviar relatório de bug. Tente novamente mais tarde.';

  @override
  String get featureRequestSendRequest => 'Enviar pedido';

  @override
  String get featureRequestSubjectHint => 'Resumo curto da sua ideia';

  @override
  String get featureRequestDescriptionRequiredLabel => 'O que você quer? *';

  @override
  String get featureRequestDescriptionHint =>
      'Descreva o recurso que você quer';

  @override
  String get featureRequestUsefulnessLabel => 'Como isso seria útil?';

  @override
  String get featureRequestUsefulnessHint =>
      'Explique o benefício que esse recurso traria';

  @override
  String get featureRequestWhenLabel => 'Quando você usaria isso?';

  @override
  String get featureRequestWhenHint =>
      'Descreva as situações em que isso ajudaria';

  @override
  String get featureRequestSuccessMessage =>
      'Valeu! Recebemos seu pedido de recurso e vamos avaliar.';

  @override
  String get featureRequestSendFailed =>
      'Falha ao enviar pedido de recurso. Tente novamente mais tarde.';

  @override
  String get notificationFollowBack => 'Seguir de volta';

  @override
  String get followingTitle => 'Seguindo';

  @override
  String followingTitleForName(String displayName) {
    return 'Quem $displayName segue';
  }

  @override
  String get followingFailedToLoadList => 'Falha ao carregar lista de seguindo';

  @override
  String get followingEmptyTitle => 'Ainda não segue ninguém';

  @override
  String get followersTitle => 'Seguidores';

  @override
  String followersTitleForName(String displayName) {
    return 'Seguidores de $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Falha ao carregar lista de seguidores';

  @override
  String get followersEmptyTitle => 'Sem seguidores ainda';

  @override
  String get followersUpdateFollowFailed =>
      'Falha ao atualizar status de seguir. Tente novamente.';

  @override
  String get followersSortSemanticLabel => 'Ordenar seguidores';

  @override
  String get followingSortSemanticLabel => 'Ordenar seguidos';

  @override
  String get followSortTitle => 'Ordenar por';

  @override
  String get followSortSmart => 'Inteligente';

  @override
  String get followSortNewest => 'Mais recentes primeiro';

  @override
  String get followSortOldest => 'Mais antigos primeiro';

  @override
  String get newMessageTitle => 'Nova mensagem';

  @override
  String get newMessageFindPeople => 'Encontrar pessoas';

  @override
  String get newMessageNoContacts =>
      'Nenhum contato encontrado.\nSiga pessoas para vê-las aqui.';

  @override
  String get newMessageNoUsersFound => 'Nenhum usuário encontrado';

  @override
  String get newMessageNewGroup => 'Novo grupo';

  @override
  String get newMessageStartChat => 'Iniciar conversa';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esse é o máximo: $count pessoas, contando com você.',
      many: 'Esse é o máximo: $count pessoas, contando com você.',
      one: 'Esse é o máximo: $count pessoa, contando com você.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Conta indisponível';

  @override
  String get userNotAvailableBody => 'Esta conta não está disponível agora.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Falha ao salvar configurações. Tente novamente.';

  @override
  String get blossomValidServerUrl =>
      'Insira uma URL de servidor válida (ex.: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Configurações do Blossom salvas';

  @override
  String get blossomSaveTooltip => 'Salvar';

  @override
  String get blossomAboutTitle => 'Sobre o Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom é um protocolo descentralizado de armazenamento de mídia que permite enviar vídeos para qualquer servidor compatível. Por padrão, os vídeos são enviados para o servidor Blossom do Divine. Ative a opção abaixo para usar um servidor personalizado.';

  @override
  String get blossomUseCustomServer => 'Usar servidor Blossom personalizado';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Os vídeos serão enviados para seu servidor Blossom personalizado';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Seus vídeos estão sendo enviados para o servidor Blossom do Divine';

  @override
  String get blossomCustomServerUrl => 'URL do servidor Blossom personalizado';

  @override
  String get blossomCustomServerHelper =>
      'Insira a URL do seu servidor Blossom personalizado';

  @override
  String get blossomPopularServers => 'Servidores Blossom populares';

  @override
  String get blossomServerUrlMustUseHttps =>
      'A URL do servidor Blossom precisa usar https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Falha ao atualizar configuração de crosspost';

  @override
  String get blueskySignInRequired =>
      'Entre para gerenciar as configurações do Bluesky';

  @override
  String get blueskyPublishVideos => 'Publicar vídeos no Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Seus vídeos serão publicados no Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Seus vídeos não serão publicados no Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Seus vídeos antigos também serão publicados';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Quando você ativar isso, o Divine começará a enviar seus vídeos antigos para o Bluesky, dos mais antigos primeiro, sem correr com o limite diário.';

  @override
  String get blueskyHandle => 'Handle do Bluesky';

  @override
  String get blueskyDid => 'DID do Bluesky';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Conta provisionada e pronta';

  @override
  String get blueskyStatusPending => 'Provisionando conta...';

  @override
  String get blueskyStatusFailed => 'Falha ao provisionar conta';

  @override
  String get blueskyStatusDisabled => 'Conta desativada';

  @override
  String get blueskyStatusNotLinked => 'Nenhuma conta do Bluesky vinculada';

  @override
  String get blueskyUsernameRequired =>
      'Configure um identificador divine.video antes de publicar no Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publicar no Bluesky exige um identificador usuario.divine.video já reservado.';

  @override
  String get blueskyUsernameSyncPending =>
      'Seu identificador Divine foi reservado. Estamos ligando ele ao Bluesky – tente de novo daqui a pouco.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Não conseguimos verificar seu identificador Divine. Tente de novo.';

  @override
  String get blueskySetUpHandle => 'Configurar';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Publicar no Bluesky está temporariamente indisponível. Tente de novo.';

  @override
  String get searchSomethingWentWrong => 'Algo deu errado';

  @override
  String get searchTryAgain => 'Tentar novamente';

  @override
  String get searchForLists => 'Buscar listas';

  @override
  String get searchFindCuratedVideoLists =>
      'Encontre listas de vídeos selecionados';

  @override
  String get searchEnterQuery => 'Digite uma busca';

  @override
  String get searchDiscoverSomethingInteresting => 'Descubra algo interessante';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Pessoas';

  @override
  String get searchPeopleLoadingLabel => 'Carregando resultados de pessoas';

  @override
  String get searchTagsSectionHeader => 'Tags';

  @override
  String get searchTagsLoadingLabel => 'Carregando resultados de tags';

  @override
  String get searchVideosSectionHeader => 'Vídeos';

  @override
  String get searchVideosLoadingLabel => 'Carregando resultados de vídeos';

  @override
  String get searchVideosSortOptionsLabel => 'Ordenar resultados de vídeo';

  @override
  String get searchVideosSortTrending => 'Em alta';

  @override
  String get searchVideosSortLoops => 'Mais loops';

  @override
  String get searchVideosSortEngagement => 'Mais engajamento';

  @override
  String get searchVideosSortRecent => 'Recentes';

  @override
  String get searchListsSectionHeader => 'Listas';

  @override
  String get searchListsLoadingLabel => 'Carregando resultados de listas';

  @override
  String get cameraAgeRestriction =>
      'Você precisa ter 16 anos ou mais para criar conteúdo';

  @override
  String get keyImportInsecureBunkerRelay =>
      'O relay do bunker precisa usar wss:// (ws:// só é permitido em localhost)';

  @override
  String get timeNow => 'agora';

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
  String get timeVerboseNow => 'Agora';

  @override
  String timeAgo(String time) {
    return '$time atrás';
  }

  @override
  String get timeToday => 'Hoje';

  @override
  String get timeYesterday => 'Ontem';

  @override
  String get timeJustNow => 'agora mesmo';

  @override
  String timeMinutesAgo(int count) {
    return '${count}min atrás';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h atrás';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d atrás';
  }

  @override
  String get draftTimeJustNow => 'Agora mesmo';

  @override
  String get contentLabelNudity => 'Nudez';

  @override
  String get contentLabelSexualContent => 'Conteúdo sexual';

  @override
  String get contentLabelPornography => 'Pornografia';

  @override
  String get contentLabelGraphicMedia => 'Conteúdo gráfico';

  @override
  String get contentLabelViolence => 'Violência';

  @override
  String get contentLabelSelfHarm => 'Automutilação/Suicídio';

  @override
  String get contentLabelDrugUse => 'Uso de drogas';

  @override
  String get contentLabelAlcohol => 'Álcool';

  @override
  String get contentLabelTobacco => 'Tabaco/Tabagismo';

  @override
  String get contentLabelGambling => 'Jogos de azar';

  @override
  String get contentLabelProfanity => 'Linguagem obscena';

  @override
  String get contentLabelHateSpeech => 'Discurso de ódio';

  @override
  String get contentLabelHarassment => 'Assédio';

  @override
  String get contentLabelFlashingLights => 'Luzes piscantes';

  @override
  String get contentLabelAiGenerated => 'Gerado por IA';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Golpe/Fraude';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Enganoso';

  @override
  String get contentLabelSensitiveContent => 'Conteúdo sensível';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName curtiu seu vídeo';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName curtiu um vídeo em que marcaram você';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName curtiram seu comentário';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName curtiu seu comentário';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName comentou no seu vídeo';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName começou a seguir você';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName mencionou você';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName repostou seu vídeo';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName postou um novo vine';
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
      other: '$count dos seus vines',
      one: 'seu vine',
    );
    return '$actorName adicionou $_temp0 em $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName respondeu ao teu comentário';
  }

  @override
  String get notificationAndConnector => 'e';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mais $count pessoas',
      one: 'mais $count pessoa',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Você tem uma nova atualização';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed =>
      'Não foi possível carregar os comentários';

  @override
  String get commentsErrorNotAuthenticatedComment => 'Entre para comentar';

  @override
  String get commentsErrorPostCommentFailed =>
      'Não foi possível publicar o comentário';

  @override
  String get commentsErrorPostReplyFailed =>
      'Não foi possível publicar a resposta';

  @override
  String get commentsErrorEditFailed => 'Não foi possível editar o comentário';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'Entre para interagir';

  @override
  String get commentsErrorVoteFailed => 'Não foi possível votar no comentário';

  @override
  String get commentsErrorBlockFailed => 'Não foi possível bloquear a pessoa';

  @override
  String get commentsErrorDeleteFailed =>
      'Não foi possível excluir o comentário';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentários',
      one: '$count comentário',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novos',
      many: '$count novos',
      one: '$count novo',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Publicando…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'A tua resposta em vídeo está a ser publicada';

  @override
  String get commentsSortRecent => 'Recentes';

  @override
  String get commentsSortTop => 'Melhores';

  @override
  String get commentsSortSemanticLabel => 'Ordenação dos comentários';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Mostrar comentários ocultos';

  @override
  String get commentsHiddenNotice =>
      'O criador ocultou estes comentários de propósito.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Você ocultou estes comentários no Divine. Outros apps e sites ainda podem mostrá-los, então denuncie o que for prejudicial.';

  @override
  String get commentHiddenReportPrompt =>
      'Quer denunciar este comentário também?';

  @override
  String get commentHiddenReportAction => 'Denunciar';

  @override
  String get commentHiddenByCreator => 'Oculto pelo criador';

  @override
  String get commentHiddenByYou => 'Oculto por você';

  @override
  String get commentOptionsHideLabel => 'Ocultar comentário';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Ocultar este comentário no seu vídeo';

  @override
  String get commentOptionsShowLabel => 'Mostrar comentário';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Mostrar este comentário de novo no seu vídeo';

  @override
  String get commentsErrorModerationFailed =>
      'Não foi possível atualizar os comentários ocultos. Tente de novo.';

  @override
  String get commentReply => 'Responder';

  @override
  String get commentReplySemanticLabel => 'Responder ao comentário';

  @override
  String get commentUpvoteLabel => 'Votar a favor do comentário';

  @override
  String get commentRemoveUpvoteLabel => 'Remover voto a favor';

  @override
  String get commentDownvoteLabel => 'Votar contra o comentário';

  @override
  String get commentRemoveDownvoteLabel => 'Remover voto contra';

  @override
  String get commentsInputHint => 'Adicionar comentário...';

  @override
  String get commentsInputHintEdit => 'Editar comentário...';

  @override
  String get commentsEmptyTitle => 'Ainda não há comentários';

  @override
  String get commentsEmptySubtitle => 'Comece a festa!';

  @override
  String get draftUntitled => 'Sem título';

  @override
  String get contentWarningNone => 'Nenhum';

  @override
  String get textBackgroundNone => 'Nenhum';

  @override
  String get textBackgroundSolid => 'Sólido';

  @override
  String get textBackgroundHighlight => 'Destaque';

  @override
  String get textBackgroundTransparent => 'Transparente';

  @override
  String get textAlignLeft => 'Esquerda';

  @override
  String get textAlignRight => 'Direita';

  @override
  String get textAlignCenter => 'Centro';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'A câmera ainda não é compatível na web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'A captura e a gravação com câmera ainda não estão disponíveis na versão web.';

  @override
  String get cameraPermissionBackToFeed => 'Voltar ao feed';

  @override
  String get cameraCouldNotStart => 'Não foi possível iniciar a câmera';

  @override
  String get cameraNotAllowedOnMac =>
      'O Divine só grava com a câmera do seu Mac ou com o seu iPhone.\nSe você tem um MacBook, abra a tampa. Se não, aproxime o iPhone e tente de novo.';

  @override
  String get cameraUnsupportedPlatform =>
      'A câmera ainda não está disponível nesta plataforma.\nVocê ainda pode navegar e assistir aos vídeos.';

  @override
  String get cameraPermissionErrorTitle => 'Erro de permissão';

  @override
  String get cameraPermissionErrorDescription =>
      'Ocorreu um erro ao verificar as permissões.';

  @override
  String get cameraPermissionRetry => 'Tentar novamente';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Permitir acesso à câmera e ao microfone';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Isso permite capturar e editar vídeos direto no app, nada além disso.';

  @override
  String get cameraPermissionGoToSettings => 'Ir para configurações';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Por que seis segundos?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Clipes curtos abrem espaço para a espontaneidade. O formato de 6 segundos ajuda você a capturar momentos autênticos enquanto acontecem.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Entendi!';

  @override
  String get videoRecorderUploadTitle => 'Por que sem upload?';

  @override
  String get videoRecorderUploadBody =>
      'O que você vê no Divine é feito por humanos: cru e capturado no momento. Diferente das plataformas que permitem uploads muito produzidos ou gerados por IA, priorizamos a autenticidade da experiência câmera-direta.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Ao manter a criação dentro do app, podemos garantir melhor que o conteúdo é real e sem edição. Não estamos abrindo uploads da galeria externa neste momento para proteger essa autenticidade e manter nossa comunidade livre de conteúdo sintético tanto quanto possível.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Mude para Capture ou Classic para gravar algo real.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Saiba como a verificação funciona';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Encontramos trabalho em andamento';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Você gostaria de continuar de onde parou?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Sim, continuar';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Não, iniciar um novo vídeo';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Não foi possível restaurar seu rascunho';

  @override
  String get videoRecorderStopRecordingTooltip => 'Parar gravação';

  @override
  String get videoRecorderStartRecordingTooltip => 'Iniciar gravação';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Gravando. Toque em qualquer lugar para parar';

  @override
  String get videoRecorderTapToStartLabel =>
      'Toque em qualquer lugar para iniciar a gravação';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Excluir último clipe';

  @override
  String get videoRecorderSwitchCameraLabel => 'Trocar câmera';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Gravar com as duas câmeras';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Inverter câmeras';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Alternar entre retrato e quadrado';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoom para $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Alternar grade';

  @override
  String get videoRecorderSoundLockedHint =>
      'Seus clipes estão sincronizados com este som. Exclua-os para escolher outro.';

  @override
  String get videoRecorderClipDeletedMessage => 'Clipe movido para a lixeira';

  @override
  String get videoRecorderClipUndoLabel => 'Desfazer';

  @override
  String get libraryTrashEmptyTitle => 'A lixeira está vazia';

  @override
  String get libraryTrashEmptySubtitle =>
      'Os clipes excluídos ficam aqui por 30 dias antes de serem removidos permanentemente.';

  @override
  String get libraryTrashRestoreLabel => 'Restaurar';

  @override
  String get libraryTrashDeleteNowLabel => 'Excluir agora';

  @override
  String get libraryTrashEmptyAllLabel => 'Esvaziar lixeira';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Excluir clipe agora?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Isso remove o clipe da lixeira imediatamente.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Esvaziar lixeira?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes',
      one: '$count clipe',
    );
    return 'Isso exclui permanentemente da lixeira $_temp0 agora mesmo.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes restaurados',
      many: '$count de clipes restaurados',
      one: 'Clipe restaurado',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes excluídos permanentemente',
      many: '$count de clipes excluídos permanentemente',
      one: 'Clipe excluído permanentemente',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Fechar gravador de vídeo';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Continuar para o editor de vídeo';

  @override
  String get videoRecorderCameraPreviewLabel => 'Pré-visualização da câmara';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Focar a câmara';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Mudar para o modo $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Não foi possível criar o vídeo. Tente novamente.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restam $count fotos',
      one: 'Resta $count foto',
      zero: 'Nenhuma foto restante',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Alternar flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Alternar temporizador';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Alternar proporção';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'Inverter';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Proporção';

  @override
  String get videoRecorderRailTimerLabel => 'Temporizador';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Quadro fantasma';

  @override
  String get videoRecorderGhostFrameOff => 'Desativado';

  @override
  String get videoRecorderGhostFrameLastTake => 'Última tomada';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Veja onde sua última tomada terminou e continue exatamente dali.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Início do loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Veja o primeiro quadro do seu vídeo e termine nele para um loop sem cortes.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Câmera dupla';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Mostrar opções da câmera';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Ocultar opções da câmera';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Abrir configurações da câmera';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Configurações';

  @override
  String get videoRecorderCameraSettingsTitle => 'Configurações da câmera';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Visor';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Grade';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Mostra linhas que dividem a imagem em terços';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Terços';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Metades';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Mostra linhas no meio para telas divididas';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Quartos';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Mostra linhas que dividem a imagem em quartos';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Quadrados';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Mostra uma grade fina de quadradinhos';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Nível';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Mostra uma linha que fica verde quando a câmera está reta';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Exposição';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Brilho';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'Travar exposição';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Mantém o mesmo brilho de um clipe para outro';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Reforço com pouca luz';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Clareia cenas escuras, mas o vídeo pode ficar travado nelas';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Câmera lenta';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Velocidade normal';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf =>
      'Metade da velocidade';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Um quarto da velocidade';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Um oitavo da velocidade';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed a $fps fps, sem som';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Indisponível enquanto houver áudio adicionado';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Exposição manual';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Ajuste o ISO e a velocidade do obturador manualmente. Brilho, reforço com pouca luz e flash automático são desligados.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel =>
      'Velocidade do obturador';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator de segundo';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Foco';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Travar foco';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Mantém o foco na distância atual';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Foco manual';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Ajuste o foco manualmente. As bordas nítidas ficam vermelhas enquanto você arrasta.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Distância';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Perto';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Longe';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection =>
      'Balanço de branco';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Luz';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Automático';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Lâmpada';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Fluorescente';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Luz do dia';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Nublado';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Travar balanço de branco';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Mantém as mesmas cores de um clipe para outro';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Só no Automático';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Balanço de branco manual';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Ajuste a temperatura de cor e a tonalidade manualmente.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Estilo';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Aparece no editor, não no visor';

  @override
  String get videoRecorderFilterOriginal => 'Original';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Mostrar filtros';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Escolha um filtro ao lado do botão de gravar ou deslize no visor';

  @override
  String get videoRecorderNextFilterAction => 'Próximo filtro';

  @override
  String get videoRecorderPreviousFilterAction => 'Filtro anterior';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtro: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Microfone';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automático';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'A câmera escolhe o microfone';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Microfone do celular';

  @override
  String get videoRecorderMicrophoneWired => 'Com fio';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, grava com menos qualidade';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Redefinir tudo';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Exposição, foco e balanço de branco voltam para o automático quando você inverte a câmera ou a fecha.';

  @override
  String get videoRecorderStabilizationLabel => 'Estabilização';

  @override
  String get videoRecorderStabilizationModeOff => 'Desativada';

  @override
  String get videoRecorderStabilizationModeStandard => 'Padrão';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Cinematográfica';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Cinematográfica ampliada';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Otimizada para visualização';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Baixa latência';

  @override
  String get videoRecorderStabilizationModeAuto => 'Automática';

  @override
  String get videoRecorderFlashValueOff => 'Desativado';

  @override
  String get videoRecorderFlashValueOn => 'Ativado';

  @override
  String get videoRecorderFlashValueAuto => 'Automático';

  @override
  String get videoRecorderTimerValueOff => 'Desativado';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 segundos';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 segundos';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 segundos';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Quadrado';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Vertical';

  @override
  String get videoRecorderCameraValueFront => 'Câmera frontal';

  @override
  String get videoRecorderCameraValueBack => 'Câmera traseira';

  @override
  String get videoRecorderLibraryEmptyLabel =>
      'Biblioteca de clipes, sem clipes';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Abrir biblioteca de clipes, $clipCount clipes',
      one: 'Abrir biblioteca de clipes, $clipCount clipe',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Abrir biblioteca de stop motion, $frameCount quadros',
      one: 'Abrir biblioteca de stop motion, $frameCount quadro',
      zero: 'Abrir biblioteca de stop motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Câmera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Abrir câmera';

  @override
  String get videoEditorLibraryLabel => 'Biblioteca';

  @override
  String get videoEditorTextLabel => 'Texto';

  @override
  String get videoEditorDrawLabel => 'Desenhar';

  @override
  String get videoEditorCensorLabel => 'Censurar';

  @override
  String get videoEditorBlurLabel => 'Desfocar';

  @override
  String get videoEditorFilterLabel => 'Filtro';

  @override
  String get videoEditorTuneLabel => 'Ajustar';

  @override
  String get videoEditorEffectsLabel => 'Efeitos';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Abrir editor de efeitos';

  @override
  String get videoEditorEffectNone => 'Nenhum';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixelar';

  @override
  String get videoEditorEffectRgbSplit => 'Divisão RGB';

  @override
  String get videoEditorEffectTvStatic => 'Estática';

  @override
  String get videoEditorEffectPixelPulse => 'Pulso de pixels';

  @override
  String get videoEditorEffectOldFilm => 'Filme antigo';

  @override
  String get videoEditorEffectStrobe => 'Estroboscópio';

  @override
  String get videoEditorEffectNegativeFlash => 'Flash negativo';

  @override
  String get videoEditorEffectVignette => 'Vinheta';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch em blocos';

  @override
  String get videoEditorEffectFilmGrain => 'Grão de filme';

  @override
  String get videoEditorEffectSignalInterference => 'Interferência';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Tremor';

  @override
  String get videoEditorEffectZoomPulse => 'Pulso de zoom';

  @override
  String get videoEditorEffectMirror => 'Espelho';

  @override
  String get videoEditorEffectKaleidoscope => 'Caleidoscópio';

  @override
  String get videoEditorEffectSplitScreen => 'Tela dividida';

  @override
  String get videoEditorEffectWave => 'Onda';

  @override
  String get videoEditorEffectGlow => 'Fulgor';

  @override
  String get videoEditorEffectEcho => 'Eco';

  @override
  String get videoEditorEffectTimeSplit => 'Tempo dividido';

  @override
  String get videoEditorEffectTimeMirror => 'Espelho do tempo';

  @override
  String get videoEditorEffectLenticular => 'Cartão lenticular';

  @override
  String get videoEditorEffectLongExposure => 'Longa exposição';

  @override
  String get videoEditorEffectMotionOnly => 'Só movimento';

  @override
  String get videoEditorEffectStutter => 'Picotado';

  @override
  String get videoEditorEffectTimeWarp => 'Distorção temporal';

  @override
  String get videoEditorEffectCloneTrail => 'Rastro de clones';

  @override
  String get videoEditorEffectTapeRewind => 'Rebobinar fita';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Ordenação de pixels';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Estiramento de pixels';

  @override
  String get videoEditorEffectFisheye => 'Olho de peixe';

  @override
  String get videoEditorEffectPinch => 'Aperto';

  @override
  String get videoEditorEffectDrops => 'Gotas';

  @override
  String get videoEditorEffectLightLeak => 'Vazamento de luz';

  @override
  String get videoEditorEffectLightRays => 'Raios de luz';

  @override
  String get videoEditorEffectAnamorphic => 'Anamórfico';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Luz de janela';

  @override
  String get videoEditorEffectSpotlight => 'Holofote';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Relâmpago';

  @override
  String get videoEditorEffectLensFlare => 'Reflexo de lente';

  @override
  String get videoEditorEffectPoliceLights => 'Luzes de polícia';

  @override
  String get videoEditorEffectAurora => 'Aurora boreal';

  @override
  String get videoEditorEffectFirelight => 'Luz da fogueira';

  @override
  String get videoEditorEffectBlackLight => 'Luz negra';

  @override
  String get videoEditorEffectInstantPhoto => 'Foto instantânea';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Tela quebrada';

  @override
  String get videoEditorEffectDigitalRain => 'Chuva digital';

  @override
  String get videoEditorEffectChalkboard => 'Lousa';

  @override
  String get videoEditorEffectUnderwater => 'Debaixo d\'água';

  @override
  String get videoEditorEffectBlackHole => 'Buraco negro';

  @override
  String get videoEditorEffectInsectEye => 'Olho de inseto';

  @override
  String get videoEditorEffectStarGlint => 'Brilho de estrela';

  @override
  String get videoEditorEffectTilt3d => 'Inclinação 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Janela travada';

  @override
  String get videoEditorEffectPixelDust => 'Poeira de pixels';

  @override
  String get videoEditorEffectRobotVision => 'Visão de robô';

  @override
  String get videoEditorEffectKnitted => 'Tricô';

  @override
  String get videoEditorEffectLineRelief => 'Relevo de linhas';

  @override
  String get videoEditorEffectFunhouseMirror => 'Espelho maluco';

  @override
  String get videoEditorEffectMirrorLake => 'Lago espelhado';

  @override
  String get videoEditorEffectFrost => 'Geada';

  @override
  String get videoEditorEffectNeonFrame => 'Moldura neon';

  @override
  String get videoEditorEffectPassingCar => 'Carro passando';

  @override
  String get videoEditorEffectPhotoRain => 'Chuva de fotos';

  @override
  String get videoEditorEffectScratchArt => 'Arte de raspar';

  @override
  String get videoEditorEffectVinyl => 'Disco de vinil';

  @override
  String get videoEditorEffectSandstorm => 'Tempestade de areia';

  @override
  String get videoEditorEffectSnow => 'Neve';

  @override
  String get videoEditorEffectConfetti => 'Confete';

  @override
  String get videoEditorEffectHearts => 'Corações';

  @override
  String get videoEditorEffectSparkles => 'Brilhos';

  @override
  String get videoEditorEffectRain => 'Chuva';

  @override
  String get videoEditorEffectLeaves => 'Folhas';

  @override
  String get videoEditorEffectBlossoms => 'Pétalas';

  @override
  String get videoEditorEffectBubbles => 'Bolhas';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Notas';

  @override
  String get videoEditorEffectStars => 'Estrelas';

  @override
  String get videoEditorEffectFireflies => 'Vaga-lumes';

  @override
  String get videoEditorEffectEmbers => 'Brasas';

  @override
  String get videoEditorEffectMoney => 'Dinheiro';

  @override
  String get videoEditorEffectBalloons => 'Balões';

  @override
  String get videoEditorEffectEmojiRain => 'Chuva de emojis';

  @override
  String get videoEditorEffectFireworks => 'Fogos de artifício';

  @override
  String get videoEditorEffectFog => 'Névoa';

  @override
  String get videoEditorEffectButterflies => 'Borboletas';

  @override
  String get videoEditorEffectFlames => 'Chamas';

  @override
  String get videoEditorEffectShootingStars => 'Estrelas cadentes';

  @override
  String get videoEditorEffectPaperPlanes => 'Aviões de papel';

  @override
  String get videoEditorEffectStreamers => 'Serpentinas';

  @override
  String get videoEditorEffectDandelions => 'Dentes-de-leão';

  @override
  String get videoEditorEffectBats => 'Morcegos';

  @override
  String get videoEditorEffectStarFlight => 'Voo estelar';

  @override
  String get videoEditorEffectColorPowder => 'Pó colorido';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Desfoque de zoom';

  @override
  String get videoEditorEffectSpinBlur => 'Desfoque de giro';

  @override
  String get videoEditorEffectHandheldSway => 'Câmera na mão';

  @override
  String get videoEditorEffectSpeedLines => 'Linhas de velocidade';

  @override
  String get videoEditorEffectShockwave => 'Onda de choque';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Batimento cardíaco';

  @override
  String get videoEditorEffectSlowZoom => 'Zoom lento';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Onda de energia';

  @override
  String get videoEditorEffectSmokeBurst => 'Explosão de fumaça';

  @override
  String get videoEditorEffectComic => 'Quadrinhos';

  @override
  String get videoEditorEffectSwirl => 'Redemoinho';

  @override
  String get videoEditorEffectRipple => 'Ondulação';

  @override
  String get videoEditorEffectFlutedGlass => 'Vidro canelado';

  @override
  String get videoEditorEffectFrostedGlass => 'Vidro fosco';

  @override
  String get videoEditorEffectTunnel => 'Túnel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Túnel em espiral';

  @override
  String get videoEditorEffectHeatHaze => 'Miragem de calor';

  @override
  String get videoEditorEffectShatteredGlass => 'Vidro estilhaçado';

  @override
  String get videoEditorEffectTinyPlanet => 'Pequeno planeta';

  @override
  String get videoEditorEffectEightBit => '8 bits';

  @override
  String get videoEditorEffectAnaglyph => 'Óculos 3D';

  @override
  String get videoEditorEffectCamcorder => 'Filmadora';

  @override
  String get videoEditorEffectHandheld => 'Tela de videogame portátil';

  @override
  String get videoEditorEffectFilmBurn => 'Filme queimado';

  @override
  String get videoEditorEffectLedWall => 'Painel de LED';

  @override
  String get videoEditorEffectCctv => 'Câmera de segurança';

  @override
  String get videoEditorEffectRiso => 'Risografia';

  @override
  String get videoEditorEffectPopArt => 'Pop art';

  @override
  String get videoEditorEffectPaperCut => 'Papel recortado';

  @override
  String get videoEditorEffectCrossStitch => 'Ponto cruz';

  @override
  String get videoEditorEffectBricks => 'Blocos';

  @override
  String get videoEditorEffectWatercolor => 'Aquarela';

  @override
  String get videoEditorEffectOilPaint => 'Pintura a óleo';

  @override
  String get videoEditorEffectPencilSketch => 'Esboço a lápis';

  @override
  String get videoEditorEffectNeonEdges => 'Contornos neon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Vitral';

  @override
  String get videoEditorEffectThermal => 'Térmica';

  @override
  String get videoEditorEffectNightVision => 'Visão noturna';

  @override
  String get videoEditorEffectXRay => 'Raio-X';

  @override
  String get videoEditorEffectHologram => 'Holograma';

  @override
  String get videoEditorEffectEmboss => 'Relevo';

  @override
  String get videoEditorEffectBlueprint => 'Desenho técnico';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Filme quente';

  @override
  String get videoEditorEffectSlideFilm => 'Filme slide';

  @override
  String get videoEditorEffectCoolFilm => 'Filme frio';

  @override
  String get videoEditorEffectMatte => 'Fosco';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Processo cruzado';

  @override
  String get videoEditorEffectGoldenHour => 'Hora dourada';

  @override
  String get videoEditorEffectMoonlight => 'Luar';

  @override
  String get videoEditorEffectSilver => 'Prata';

  @override
  String get videoEditorEffectInfrared => 'Infravermelho';

  @override
  String get videoEditorEffectHorror => 'Terror';

  @override
  String get videoEditorEffectColorSplash => 'Cor seletiva';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Ciclo arco-íris';

  @override
  String get videoEditorEffectCategoryRetro => 'Retrô';

  @override
  String get videoEditorEffectCategoryArt => 'Arte';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distorção';

  @override
  String get videoEditorEffectCategoryLight => 'Luz';

  @override
  String get videoEditorEffectCategoryMotion => 'Movimento';

  @override
  String get videoEditorEffectCategoryTime => 'Tempo';

  @override
  String get videoEditorEffectCategoryParticles => 'Partículas';

  @override
  String get videoEditorEffectCategoryLooks => 'Looks';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favoritos';

  @override
  String get videoEditorEffectCategoryOnVideo => 'Neste vídeo';

  @override
  String get videoEditorEffectCategoryRecent => 'Recentes';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Adicionar $effect aos favoritos';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Remover $effect dos favoritos';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect adicionado aos favoritos';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect removido dos favoritos';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Não foi possível atualizar seus favoritos. Tente de novo.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Cor do fade, do preto ao branco';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Suavidade da borda';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Número de barras';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Número de dobras';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Intensidade do desfoque';

  @override
  String get videoEditorEffectShapeTvGlow => 'Tamanho do brilho';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Desgaste do filme';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Forma dos blocos, de quadrados a faixas';

  @override
  String get videoEditorEffectShapePixelateSize => 'Tamanho do pixel';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Número de lâminas';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Número de lâminas';

  @override
  String get videoEditorEffectShapeInkDrops => 'Número de gotas de tinta';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Tamanho dos dentes';

  @override
  String get videoEditorEffectShapeFogDensity => 'Densidade do embaçado';

  @override
  String get videoEditorEffectShapeWipes => 'Número de passadas';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Tamanho dos flocos';

  @override
  String get videoEditorEffectShapeCoinSize => 'Tamanho da moeda';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Tamanho dos balões';

  @override
  String get videoEditorEffectShapeCloudSize => 'Tamanho das nuvens';

  @override
  String get videoEditorEffectShapePetalSize => 'Tamanho das pétalas';

  @override
  String get videoEditorEffectFadeIn => 'Fade de entrada';

  @override
  String get videoEditorEffectFadeOut => 'Fade de saída';

  @override
  String get videoEditorEffectCircleOpen => 'Abertura em círculo';

  @override
  String get videoEditorEffectCircleClose => 'Fechamento em círculo';

  @override
  String get videoEditorEffectCinemaOpen => 'Abertura de cinema';

  @override
  String get videoEditorEffectCinemaClose => 'Fechamento de cinema';

  @override
  String get videoEditorEffectCurtainOpen => 'Abrir cortina';

  @override
  String get videoEditorEffectCurtainClose => 'Fechar cortina';

  @override
  String get videoEditorEffectFocusIn => 'Focar';

  @override
  String get videoEditorEffectFocusOut => 'Desfocar';

  @override
  String get videoEditorEffectTvOn => 'Ligar TV';

  @override
  String get videoEditorEffectTvOff => 'Desligar TV';

  @override
  String get videoEditorEffectCountdown => 'Contagem regressiva';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch de entrada';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch de saída';

  @override
  String get videoEditorEffectPixelateIn => 'Pixelado de entrada';

  @override
  String get videoEditorEffectPixelateOut => 'Pixelado de saída';

  @override
  String get videoEditorEffectShutterOpen => 'Abrir obturador';

  @override
  String get videoEditorEffectShutterClose => 'Fechar obturador';

  @override
  String get videoEditorEffectBlindsOpen => 'Abrir persiana';

  @override
  String get videoEditorEffectBlindsClose => 'Fechar persiana';

  @override
  String get videoEditorEffectEyesOpen => 'Abrir os olhos';

  @override
  String get videoEditorEffectEyesClose => 'Fechar os olhos';

  @override
  String get videoEditorEffectInkIn => 'Tinta de entrada';

  @override
  String get videoEditorEffectInkOut => 'Tinta de saída';

  @override
  String get videoEditorEffectZipperOpen => 'Abrir zíper';

  @override
  String get videoEditorEffectZipperClose => 'Fechar zíper';

  @override
  String get videoEditorEffectBurnIn => 'Queima de entrada';

  @override
  String get videoEditorEffectBurnOut => 'Queima de saída';

  @override
  String get videoEditorEffectFoggyGlass => 'Vidro embaçado';

  @override
  String get videoEditorEffectFoggedUp => 'Vidro embaçando';

  @override
  String get videoEditorEffectSnowWiper => 'Limpador de neve';

  @override
  String get videoEditorEffectSnowedIn => 'Coberto de neve';

  @override
  String get videoEditorEffectDayNight => 'Dia e noite';

  @override
  String get videoEditorEffectFourSeasons => 'Quatro estações';

  @override
  String get videoEditorEffectCube => 'Cubo';

  @override
  String get videoEditorEffectBurningMotion => 'Movimento em chamas';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mosaico de emojis';

  @override
  String get videoEditorEffectSandDrawing => 'Desenho na areia';

  @override
  String get videoEditorEffectSnowCover => 'Manto de neve';

  @override
  String get videoEditorEffectSparkler => 'Vela estrelinha';

  @override
  String get videoEditorEffectGhosts => 'Fantasmas';

  @override
  String get videoEditorEffectEndlessZoom => 'Zoom infinito';

  @override
  String get videoEditorEffectZoetrope => 'Zootrópio';

  @override
  String get videoEditorEffectDoodleNotebook => 'Caderno de rabiscos';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh de corações';

  @override
  String get videoEditorEffectConfettiCannon => 'Canhão de confete';

  @override
  String get videoEditorEffectScratchOff => 'Raspar';

  @override
  String get videoEditorEffectScratchCard => 'Raspadinha';

  @override
  String get videoEditorEffectBalloonsAway => 'Balões voando';

  @override
  String get videoEditorEffectBalloonWall => 'Parede de balões';

  @override
  String get videoEditorEffectCloudsPart => 'Nuvens se abrindo';

  @override
  String get videoEditorEffectCloudsClose => 'Nuvens se fechando';

  @override
  String get videoEditorEffectPetalsAway => 'Pétalas ao vento';

  @override
  String get videoEditorEffectRosePetals => 'Pétalas de rosa';

  @override
  String get videoEditorFilterCategoryNatural => 'Natural';

  @override
  String get videoEditorFilterCategoryVibrant => 'Vibrante';

  @override
  String get videoEditorFilterCategoryWarm => 'Quente';

  @override
  String get videoEditorFilterCategoryCool => 'Frio';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'P&B';

  @override
  String get videoEditorFilterCategoryTints => 'Tons';

  @override
  String get videoEditorEffectSearchHint => 'Buscar efeitos';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Nenhum efeito encontrado. Tente outra palavra.';

  @override
  String get videoEditorFilterSearchHint => 'Buscar filtros';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Nenhum filtro encontrado. Tente outra palavra.';

  @override
  String get videoEditorPickerSearchClose => 'Fechar busca';

  @override
  String get videoEditorFilterSettingsOpen => 'Ajustes do filtro';

  @override
  String get videoEditorFilterLightTitle => 'Luz';

  @override
  String get videoEditorFilterLightReset => 'Redefinir luz';

  @override
  String get videoEditorFilterColorReset => 'Redefinir cor';

  @override
  String get videoEditorFilterOverlayTitle => 'Sobreposição';

  @override
  String get videoEditorFilterOverlayReset => 'Redefinir sobreposição';

  @override
  String get videoEditorFilterCastTitle => 'Dominante de cor';

  @override
  String get videoEditorFilterCastReset => 'Redefinir dominante de cor';

  @override
  String get videoEditorFilterBalanceTitle => 'Equilíbrio de cor';

  @override
  String get videoEditorFilterBalanceReset => 'Redefinir equilíbrio de cor';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Quantidade';

  @override
  String get videoEditorDropsSizeLabel => 'Tamanho';

  @override
  String get videoEditorDropsSpeedLabel => 'Velocidade';

  @override
  String get videoEditorDropsFrostLabel => 'Fosco';

  @override
  String get videoEditorDropsFringesLabel => 'Bordas coloridas';

  @override
  String get videoEditorDropsShuffle => 'Embaralhar';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Só um efeito de Tempo ou Datamosh de cada vez. Dois juntos ficariam diferentes depois de exportar, por isso substituímos o outro aqui.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Só um efeito de Tempo ou Datamosh de cada vez. Dois juntos ficariam diferentes depois de exportar.';

  @override
  String get videoEditorEffectsOnBeat => 'No ritmo';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Procurando o ritmo…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Este som não tem um ritmo constante';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Adicione música ou ative o som de um clipe';

  @override
  String get videoEditorEffectsFollowSound => 'Seguir o som';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Desativado';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Tudo';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Graves';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Médios';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Agudos';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Ouvindo o som…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Não foi possível ler o som, então o efeito fica constante';

  @override
  String get videoEditorEffectSettingsOpen => 'Ajustes do efeito';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Ajustes: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Duração';

  @override
  String get videoEditorEffectHitRepeat => 'Repetir';

  @override
  String get videoEditorEffectHitOnce =>
      'Uma vez, onde o efeito começa na linha do tempo';

  @override
  String get videoEditorEffectHitInterval => 'Intervalo';

  @override
  String get videoEditorEffectLookTitle => 'Aparência';

  @override
  String get videoEditorEffectHitHorizontal => 'Posição horizontal';

  @override
  String get videoEditorEffectHitVertical => 'Posição vertical';

  @override
  String get videoEditorEffectHitReach => 'Alcance';

  @override
  String get videoEditorEffectHitShake => 'Tremor';

  @override
  String get videoEditorEffectHitPunch => 'Impacto de zoom';

  @override
  String get videoEditorEffectLookReset => 'Redefinir aparência';

  @override
  String get videoEditorEffectTimingTitle => 'Tempo';

  @override
  String get videoEditorEffectTimingReset => 'Redefinir tempo';

  @override
  String get videoEditorEffectMotionTitle => 'Movimento';

  @override
  String get videoEditorEffectMotionReset => 'Redefinir movimento';

  @override
  String get videoEditorEffectSettingFocus => 'Foco';

  @override
  String get videoEditorEffectSettingWidth => 'Largura';

  @override
  String get videoEditorEffectSettingDirection => 'Direção';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertical';

  @override
  String get videoEditorEffectSettingClockwise => 'Sentido horário';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Sentido anti-horário';

  @override
  String get videoEditorEffectSettingZoomIn => 'Aproximar';

  @override
  String get videoEditorEffectSettingZoomOut => 'Afastar';

  @override
  String get videoEditorEffectSettingSpacing => 'Espaçamento';

  @override
  String get videoEditorEffectSettingAngle => 'Ângulo';

  @override
  String get videoEditorEffectSettingHue => 'Matiz';

  @override
  String get videoEditorEffectSettingLength => 'Comprimento';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensibilidade';

  @override
  String get videoEditorEffectSettingPosition => 'Posição';

  @override
  String get videoEditorEffectSettingWind => 'Vento';

  @override
  String get videoEditorEffectSettingDotSize => 'Tamanho dos pontos';

  @override
  String get videoEditorEffectSettingOutline => 'Contorno';

  @override
  String get videoEditorEffectSettingDepth => 'Profundidade';

  @override
  String get videoEditorEffectSettingLevels => 'Níveis';

  @override
  String get videoEditorEffectSettingPixelSize => 'Tamanho do pixel';

  @override
  String get videoEditorEffectSettingOffset => 'Deslocamento';

  @override
  String get videoEditorEffectSettingBrushSize => 'Tamanho do pincel';

  @override
  String get videoEditorEffectSettingDensity => 'Densidade';

  @override
  String get videoEditorEffectSettingGrain => 'Granulação';

  @override
  String get videoEditorEffectSettingGrid => 'Grade';

  @override
  String get videoEditorEffectSettingLayers => 'Camadas';

  @override
  String get videoEditorEffectSettingShadow => 'Sombra';

  @override
  String get videoEditorEffectSettingFirstInk => 'Primeira tinta';

  @override
  String get videoEditorEffectSettingSecondInk => 'Segunda tinta';

  @override
  String get videoEditorEffectSettingLeftLight => 'Luz esquerda';

  @override
  String get videoEditorEffectSettingRightLight => 'Luz direita';

  @override
  String get videoEditorEffectSettingColors => 'Cores';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Originais';

  @override
  String get videoEditorEffectSettingSingleColor => 'Uma cor';

  @override
  String get videoEditorEffectSettingDelay => 'Atraso';

  @override
  String get videoEditorEffectSettingDown => 'Para baixo';

  @override
  String get videoEditorEffectSettingUp => 'Para cima';

  @override
  String get videoEditorEffectSettingRight => 'Para a direita';

  @override
  String get videoEditorEffectSettingLeft => 'Para a esquerda';

  @override
  String get videoEditorEffectSettingFrequency => 'Frequência';

  @override
  String get videoEditorEffectSettingDistance => 'Distância';

  @override
  String get videoEditorEffectSettingScanlines => 'Linhas de varredura';

  @override
  String get videoEditorEffectSettingGrainSize => 'Tamanho do grão';

  @override
  String get videoEditorEffectSettingSepia => 'Sépia';

  @override
  String get videoEditorEffectSettingFlicker => 'Cintilação';

  @override
  String get videoEditorEffectSettingGlow => 'Fulgor';

  @override
  String get videoEditorEffectSettingVignette => 'Vinheta';

  @override
  String get videoEditorEffectSettingTempo => 'Ritmo';

  @override
  String get videoEditorEffectSettingWavelength => 'Comprimento de onda';

  @override
  String get videoEditorEffectSettingRecLight => 'REC piscando';

  @override
  String get videoEditorEffectSettingDateStamp => 'Data na imagem';

  @override
  String get videoEditorEffectSettingDate => 'Data';

  @override
  String get videoEditorEffectSettingDateFormat => 'Formato';

  @override
  String get videoEditorEffectSettingTime => 'Hora';

  @override
  String get videoEditorEffectSettingLightShade => 'Tom claro';

  @override
  String get videoEditorEffectSettingDarkShade => 'Tom escuro';

  @override
  String get videoEditorEffectSettingRange => 'Alcance';

  @override
  String get videoEditorEffectSettingSoftness => 'Suavidade';

  @override
  String get videoEditorEffectSettingShape => 'Forma';

  @override
  String get videoEditorEffectSettingLoop => 'Infinito';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Mais emojis';

  @override
  String get videoEditorEffectSettingRoll => 'Inclinação';

  @override
  String get videoEditorEffectSettingStrength => 'Intensidade';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect no ritmo';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Abrir editor de ajustes';

  @override
  String get videoEditorTuneBrightness => 'Brilho';

  @override
  String get videoEditorTuneContrast => 'Contraste';

  @override
  String get videoEditorTuneSaturation => 'Saturação';

  @override
  String get videoEditorTuneExposure => 'Exposição';

  @override
  String get videoEditorTuneHue => 'Matiz';

  @override
  String get videoEditorTuneTemperature => 'Temperatura';

  @override
  String get videoEditorTuneTint => 'Tonalidade';

  @override
  String get videoEditorTuneFade => 'Esmaecer';

  @override
  String get videoEditorTuneHighlights => 'Realces';

  @override
  String get videoEditorTuneShadows => 'Sombras';

  @override
  String get videoEditorTuneVibrance => 'Vibração';

  @override
  String get videoEditorTuneSharpen => 'Nitidez';

  @override
  String get videoEditorTuneColor => 'Cor';

  @override
  String get videoEditorTuneCurve => 'Curva';

  @override
  String get videoEditorTuneLightness => 'Luminância';

  @override
  String get videoEditorTuneColorRed => 'Vermelho';

  @override
  String get videoEditorTuneColorOrange => 'Laranja';

  @override
  String get videoEditorTuneColorYellow => 'Amarelo';

  @override
  String get videoEditorTuneColorGreen => 'Verde';

  @override
  String get videoEditorTuneColorAqua => 'Água-marinha';

  @override
  String get videoEditorTuneColorBlue => 'Azul';

  @override
  String get videoEditorTuneColorPurple => 'Roxo';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Pretos';

  @override
  String get videoEditorTuneCurveMidtones => 'Meios-tons';

  @override
  String get videoEditorTuneCurveWhites => 'Brancos';

  @override
  String get videoEditorTuneChanged => 'Alterado';

  @override
  String get videoEditorAudioLabel => 'Áudio';

  @override
  String get videoEditorAddTitle => 'Adicionar';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Abrir biblioteca';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Abrir editor de áudio';

  @override
  String get videoEditorCaptionsLabel => 'Legendas';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Abrir o editor de legendas';

  @override
  String get videoEditorCaptionsStyleTab => 'Estilo';

  @override
  String get videoEditorCaptionsCcOnly => 'Só CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Quem assiste pode ativar e desativar as legendas.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'As legendas fazem parte do vídeo e ficam sempre visíveis.';

  @override
  String get videoEditorCaptionsCueStart => 'Início';

  @override
  String get videoEditorCaptionsCueEnd => 'Fim';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Posição no vídeo';

  @override
  String get videoEditorCaptionsPresetCustom => 'Person.';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Estilo personalizado';

  @override
  String get videoEditorCaptionsCustomApply => 'Aplicar';

  @override
  String get videoEditorCaptionsCustomFont => 'Fonte';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Cor do texto';

  @override
  String get videoEditorCaptionsCustomBackground => 'Fundo';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Cor do fundo';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Cor de destaque';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animação';

  @override
  String get videoEditorCaptionsAnimationNone => 'Nenhuma';

  @override
  String get videoEditorCaptionsAnimationFade => 'Fade';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Mola';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaokê';

  @override
  String get videoEditorCaptionsEditTitle => 'Legendas';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Ouvindo…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Transformamos seu áudio em sugestões de legenda.';

  @override
  String get videoEditorCaptionsReadyAnnouncement =>
      'As legendas estão prontas';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Não ouvimos nenhuma fala';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Você ainda pode escrever as legendas.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'O reconhecimento de voz não está disponível neste aparelho';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Você pode escrever as legendas.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'O reconhecimento de voz não está permitido';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Ative-o nos Ajustes ou escreva as legendas.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'A transcrição não funcionou desta vez';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Você pode escrever as legendas.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Escrever as legendas eu mesmo';

  @override
  String get videoEditorCaptionsAddCue => 'Adicionar legenda';

  @override
  String get videoEditorCaptionsCueTextHint => 'Texto da legenda';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Remover todas as legendas';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Remover as legendas?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Todo o texto e os tempos serão perdidos.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Fechar o editor de legendas';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Confirmar legendas';

  @override
  String get videoEditorCaptionsPresetTitle => 'Estilo das legendas';

  @override
  String get videoEditorCaptionsPresetSaved => 'Salvos';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Estilos salvos';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Salvar estilo atual';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Nada salvo ainda. Monte um estilo personalizado, salve aqui e reaproveite o visual no próximo vídeo.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Não foi possível carregar seus estilos salvos.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nome do estilo';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Salvar estilo';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Salvar';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Renomear estilo';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Renomear';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Excluir “$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'As legendas que já usam esse estilo mantêm o visual.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Aplicar $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Mais opções para $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Arraste para reordenar $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Salvo como “$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Não foi possível salvar o estilo.';

  @override
  String get videoEditorTitleStylesLabel => 'Estilos';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Estilos salvos para este texto';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Nada salvo ainda. Deixe o texto do jeito que você gosta, salve aqui e reaproveite o visual no próximo vídeo.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Os textos que já usam esse estilo mantêm o visual.';

  @override
  String get videoEditorEffectStylesTitle => 'Estilos de efeitos';

  @override
  String get videoEditorEffectStylesReadyMade => 'Prontos para usar';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Vídeo caseiro';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Cinema mudo';

  @override
  String get videoEditorEffectStyleDaydream => 'Devaneio';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Tarde de verão';

  @override
  String get videoEditorEffectStyleClubNight => 'Noite na balada';

  @override
  String get videoEditorEffectStyleNeonRain => 'Chuva de neon';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Noite assombrada';

  @override
  String get videoEditorEffectStyleComicAction => 'Ação de quadrinhos';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Salvar os efeitos deste vídeo';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Aplicar um estilo substitui os efeitos deste vídeo. Use Desfazer para recuperá-los.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Primeiro adicione um efeito a este vídeo e depois salve o visual aqui.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Nada salvo ainda. Salve aqui sua mistura de efeitos e dê o mesmo visual ao próximo vídeo com um toque.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Os vídeos que já usam esse estilo mantêm os efeitos.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Clássico';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Karaokê';

  @override
  String get videoEditorCaptionsPresetPop => 'Pop';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'Spring';

  @override
  String get videoEditorCaptionsPresetMono => 'Mono';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Manchete';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Máquina de escrever';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marcador';

  @override
  String get videoEditorCaptionsPresetScript => 'Caligrafia';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retrô';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegante';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bolha';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Negrito';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Sonhador';

  @override
  String get videoEditorCaptionsPresetOcean => 'Oceano';

  @override
  String get videoEditorCaptionsPresetSunny => 'Ensolarado';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Manuscrito';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serifa';

  @override
  String get videoEditorCaptionsPresetStamp => 'Carimbo';

  @override
  String get videoEditorCaptionsPresetOutline => 'Contorno';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Holofote';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimalista';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Marca-texto';

  @override
  String get videoEditorCaptionsPresetGlow => 'Brilho';

  @override
  String get videoEditorCaptionsPresetComic => 'Quadrinhos';

  @override
  String get videoEditorCaptionsPresetCandy => 'Doce';

  @override
  String get videoEditorCaptionsPresetArcade => 'Fliperama';

  @override
  String get videoEditorCaptionsPresetCinema => 'Cinema';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Palavra na caixa';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Palavra pop';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Cante junto';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Uma palavra';

  @override
  String get videoEditorCaptionsPresetTyping => 'Digitação';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Cinema amarelo';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Abrir editor de texto';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Abrir editor de desenho';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Desfoque ou pixele parte do vídeo';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Abrir editor de filtros';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Abrir editor de stickers';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizador';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Adicione um visualizador que se move com o som';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Cor do visualizador';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Barras';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Espelho';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Onda';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Círculo';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Voz';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blocos';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Bolha';

  @override
  String get videoEditorAudioVisualizerAdd => 'Adicionar visualizador';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Densidade';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Menos';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Mais';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reação';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Calma';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Viva';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Largura das barras';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Finas';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Largas';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Ritmo de exemplo';

  @override
  String get videoEditorSaveDraftTitle => 'Salvar seu rascunho?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Guarde suas edições para depois ou descarte-as e saia do editor.';

  @override
  String get videoEditorSaveDraftButton => 'Salvar rascunho';

  @override
  String get videoEditorDiscardChangesButton => 'Descartar alterações';

  @override
  String get videoEditorKeepEditingButton => 'Continuar editando';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Área para soltar e excluir camada';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Solte para excluir a camada';

  @override
  String get videoEditorDoneLabel => 'Concluído';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Reproduzir ou pausar vídeo';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Posição de divisão inválida. Ambos os clipes devem ter pelo menos $minDurationMs ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Salvar clipe selecionado';

  @override
  String get videoEditorSaveClip => 'Salvar clipe';

  @override
  String get videoEditorClipSavedSuccess => 'Clipe salvo na biblioteca';

  @override
  String get videoEditorClipSaveFailed => 'Falha ao salvar clipe';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Seletor de cor';

  @override
  String get videoEditorUndoSemanticLabel => 'Desfazer';

  @override
  String get videoEditorRedoSemanticLabel => 'Refazer';

  @override
  String get videoEditorTextColorSemanticLabel => 'Cor do texto';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Alinhamento do texto';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Fundo do texto';

  @override
  String get videoEditorTextDontWrap => 'Não quebrar';

  @override
  String get videoEditorTextWrapAtEdges => 'Quebrar nas bordas';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Estilo do texto';

  @override
  String get videoEditorTextOutline => 'Contorno';

  @override
  String get videoEditorTextOutlineThickness => 'Espessura do contorno';

  @override
  String get videoEditorTextOutlineColor => 'Cor do contorno';

  @override
  String get videoEditorTextShadow => 'Sombra';

  @override
  String get videoEditorTextShadowStrength => 'Intensidade da sombra';

  @override
  String get videoEditorTextShadowColor => 'Cor da sombra';

  @override
  String get videoEditorTextLook => 'Efeito';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Brilho';

  @override
  String get videoEditorTextLookHollow => 'Vazado';

  @override
  String get videoEditorTextLookChrome => 'Cromado';

  @override
  String get videoEditorTextLookBreathe => 'Respiração';

  @override
  String get videoEditorTextLookEclipse => 'Eclipse';

  @override
  String get videoEditorTextLookOnFire => 'Em chamas';

  @override
  String get videoEditorTextLookGold => 'Ouro';

  @override
  String get videoEditorTextLookFillUp => 'Enchendo';

  @override
  String get videoEditorTextLookDrip => 'Escorrido';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Gelatina';

  @override
  String get videoEditorTextLookZoomTrail => 'Rastro';

  @override
  String get videoEditorTextLookSnowedIn => 'Nevado';

  @override
  String get videoEditorTextLookDancing => 'Dançante';

  @override
  String get videoEditorTextLookScramble => 'Embaralhado';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Código';

  @override
  String get videoEditorTextLookSplitFlap => 'Painel';

  @override
  String get videoEditorTextLookEarthquake => 'Terremoto';

  @override
  String get videoEditorTextLookShatter => 'Estilhaços';

  @override
  String get videoEditorTextLookCoinFlip => 'Moeda';

  @override
  String get videoEditorTextLookDomino => 'Dominó';

  @override
  String get videoEditorTextLookOnStrings => 'Nos fios';

  @override
  String get videoEditorTextLookRansomNote => 'Recortes';

  @override
  String get videoEditorTextLookMagnifier => 'Lupa';

  @override
  String get videoEditorTextLookLeopard => 'Leopardo';

  @override
  String get videoEditorTextLookDiscoBall => 'Globo espelhado';

  @override
  String get videoEditorTextLookSprayPaint => 'Spray';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Tombo';

  @override
  String get videoEditorTextLookBlownAway => 'Ao vento';

  @override
  String get videoEditorTextLookGooglyEyes => 'Olhinhos';

  @override
  String get videoEditorTextLookLittleLegs => 'Perninhas';

  @override
  String get videoEditorTextLookRedacted => 'Tarjado';

  @override
  String get videoEditorTextLookClouds => 'Nuvens';

  @override
  String get videoEditorTextLookWordTiles => 'Peças de letras';

  @override
  String get videoEditorTextLookSparkler => 'Estrelinha';

  @override
  String get videoEditorTextLookContourLines => 'Curvas de nível';

  @override
  String get videoEditorTextLookSlotMachine => 'Caça-níqueis';

  @override
  String get videoEditorTextLookPopcorn => 'Pipoca';

  @override
  String get videoEditorTextLookWhirlwind => 'Redemoinho';

  @override
  String get videoEditorTextLookParachutes => 'Paraquedas';

  @override
  String get videoEditorTextLookStrength => 'Intensidade do efeito';

  @override
  String get videoEditorTextLineHeight => 'Altura da linha';

  @override
  String get videoEditorTextLetterSpacing => 'Espaçamento entre letras';

  @override
  String get videoEditorTextBold => 'Negrito';

  @override
  String get videoEditorTextItalic => 'Itálico';

  @override
  String get videoEditorTextUnderline => 'Sublinhado';

  @override
  String get videoEditorTextStrikethrough => 'Tachado';

  @override
  String get videoEditorTextUppercase => 'Maiúsculas';

  @override
  String get videoEditorTextCurve => 'Curvatura';

  @override
  String get videoEditorTextStyleFormat => 'Formato';

  @override
  String get videoEditorTextThickness => 'Espessura';

  @override
  String get videoEditorTextStrength => 'Intensidade';

  @override
  String get videoEditorTextStyleInUse => 'Em uso';

  @override
  String get videoEditorTextFillSolid => 'Sólido';

  @override
  String get videoEditorTextFillGradient => 'Gradiente';

  @override
  String get videoEditorTextGradientPresets => 'Predefinidos';

  @override
  String get videoEditorTextGradientColors => 'Cores';

  @override
  String get videoEditorTextGradientAddColor => 'Adicionar cor';

  @override
  String get videoEditorTextGradientRemoveColor => 'Remover a última cor';

  @override
  String get videoEditorTextGradientSunset => 'Pôr do sol';

  @override
  String get videoEditorTextGradientOcean => 'Oceano';

  @override
  String get videoEditorTextGradientRainbow => 'Arco-íris';

  @override
  String get videoEditorTextGradientMint => 'Menta';

  @override
  String get videoEditorTextGradientCandy => 'Doce';

  @override
  String get videoEditorTextGradientAurora => 'Aurora';

  @override
  String get videoEditorTextGradientLeftToRight => 'Da esquerda para a direita';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'De cima à esquerda para baixo à direita';

  @override
  String get videoEditorTextGradientTopToBottom => 'De cima para baixo';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'De cima à direita para baixo à esquerda';

  @override
  String get videoEditorTextGradientRightToLeft => 'Da direita para a esquerda';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'De baixo à direita para cima à esquerda';

  @override
  String get videoEditorTextGradientBottomToTop => 'De baixo para cima';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'De baixo à esquerda para cima à direita';

  @override
  String get videoEditorFontSemanticLabel => 'Fonte';

  @override
  String get videoEditorFontCategorySans => 'Sem serifa';

  @override
  String get videoEditorFontCategoryHeadline => 'Títulos';

  @override
  String get videoEditorFontCategoryScript => 'Cursiva e manuscrita';

  @override
  String get videoEditorFontCategorySerif => 'Com serifa';

  @override
  String get videoEditorFontCategoryEffect => 'Contorno e efeitos';

  @override
  String get videoEditorFontCategoryMono => 'Mono e tech';

  @override
  String get videoEditorFontCategoryThemed => 'Temáticas';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Outros alfabetos';

  @override
  String get videoEditorStickerCategoryParty => 'Festa e música';

  @override
  String get videoEditorStickerCategoryHands => 'Mãos e rostos';

  @override
  String get videoEditorStickerCategoryRetro => 'Retrô e tecnologia';

  @override
  String get videoEditorStickerCategoryTravel => 'Esporte e viagens';

  @override
  String get videoEditorStickerCategorySigns => 'Placas';

  @override
  String get videoEditorStickerCategoryEveryday => 'Dia a dia e beleza';

  @override
  String get videoEditorNoStickersFound => 'Nenhum sticker encontrado';

  @override
  String get videoEditorNoStickersAvailable => 'Nenhum sticker disponível';

  @override
  String get videoEditorFailedLoadStickers => 'Falha ao carregar stickers';

  @override
  String get videoEditorVoiceOverLabel => 'Narração';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Gravação $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Gravar uma narração';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Iniciar gravação';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Parar gravação';

  @override
  String get videoEditorVoiceOverHint =>
      'Toque para gravar. Adicione quantas tomadas quiser.';

  @override
  String get videoEditorCensorHint => 'Arraste sobre o que você quer esconder.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gravações',
      one: '$count gravação',
      zero: 'Ainda sem gravações',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Excluir última gravação';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Acesso ao microfone necessário';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Permita o acesso ao microfone para gravar uma narração.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Abrir configurações';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Gravação iniciada';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Gravação salva';

  @override
  String get videoEditorVoiceOverTooLong =>
      'A gravação é mais longa que o seu vídeo';

  @override
  String get videoEditorPlaySemanticLabel => 'Reproduzir';

  @override
  String get videoEditorPauseSemanticLabel => 'Pausar';

  @override
  String get videoEditorVolumeSemanticLabel => 'Ajustar volume';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Deslize para ajustar';

  @override
  String get videoEditorDetachLabel => 'Separar';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Separar o clipe selecionado da linha do tempo';

  @override
  String get videoEditorDetachTitle => 'Separar clipe';

  @override
  String get videoEditorDetachDescription =>
      'O clipe vai para a tela, onde você pode colocar onde quiser. O que fica no lugar dele na linha do tempo?';

  @override
  String get videoEditorDetachReplaceRemove => 'Nada';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Fechar o buraco: tudo depois dele começa antes.';

  @override
  String get videoEditorDetachReplaceColor => 'Cor';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Segura uma cor sólida pelo tempo que o clipe durava.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Tire uma foto para segurar o lugar dele.';

  @override
  String get videoEditorDetachedClipLabel => 'Clipe separado';

  @override
  String get videoEditorDetachProgressLabel => 'Separando o seu clipe…';

  @override
  String get videoEditorDetachFailed =>
      'Não foi possível separar esse clipe. Sua linha do tempo fica igual.';

  @override
  String get videoEditorFreezeFrameLabel => 'Congelar';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Congelar o quadro sob a cabeça de reprodução';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Congelando o quadro…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Não foi possível congelar esse quadro. Sua linha do tempo fica igual.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Mova a cabeça de reprodução para o clipe selecionado para congelar um quadro.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Não foi possível carregar essa foto.';

  @override
  String get videoEditorReattachLabel => 'Devolver';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Devolver o clipe selecionado à linha do tempo';

  @override
  String get videoEditorBackdropLabel => 'Fundo';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Mudar o fundo que segura esse lugar';

  @override
  String get videoEditorBackdropTitle => 'Mudar fundo';

  @override
  String get videoEditorBackdropDescription =>
      'Esse lugar segura uma imagem parada pelo tempo que o clipe separado durava. O que ele deve mostrar?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Escolha uma cor sólida, ou ajuste a que já está aí.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Tire uma foto nova para segurar o lugar.';

  @override
  String get videoEditorBackdropProgressLabel => 'Mudando o fundo…';

  @override
  String get videoEditorBackdropFailed =>
      'Não foi possível mudar esse fundo. O lugar continua com o de antes.';

  @override
  String get videoEditorChromaKeyLabel => 'Máscara de cor';

  @override
  String get videoEditorChromaKeyTitle => 'Máscara de cor';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Configurar uma máscara de cor para este clipe';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Descartar as alterações da máscara de cor';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel =>
      'Aplicar a máscara de cor';

  @override
  String get videoEditorOpacityLabel => 'Opacidade';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Ajustar a transparência da camada selecionada';

  @override
  String get videoEditorBlendLabel => 'Mesclar';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Mesclar a camada selecionada com o vídeo abaixo';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Multiplicação';

  @override
  String get videoEditorBlendModeScreen => 'Tela';

  @override
  String get videoEditorBlendModeOverlay => 'Sobrepor';

  @override
  String get videoEditorBlendModeSoftLight => 'Luz suave';

  @override
  String get videoEditorBlendModeDarken => 'Escurecer';

  @override
  String get videoEditorBlendModeLighten => 'Clarear';

  @override
  String get videoEditorBlendModeAdd => 'Adicionar';

  @override
  String get videoEditorBlendModeDifference => 'Diferença';

  @override
  String get videoEditorShapeMaskLabel => 'Máscara de forma';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Mostrar o item selecionado dentro de uma forma';

  @override
  String get videoEditorShapeMaskHint =>
      'Arraste para mover a forma. Faça um movimento de pinça para redimensionar ou girar, ou arraste uma alça para esticar.';

  @override
  String get videoEditorShapeMaskNone => 'Nenhuma';

  @override
  String get videoEditorShapeMaskCustom => 'Personalizada';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Toque para colocar pontos ao redor da área.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Toque no primeiro ponto para fechar a forma.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Arraste um ponto para movê-lo. Arraste um círculo pequeno para adicionar um ponto.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Excluir ponto';

  @override
  String get videoEditorShapeMaskCircle => 'Círculo';

  @override
  String get videoEditorShapeMaskRectangle => 'Retângulo';

  @override
  String get videoEditorShapeMaskHeart => 'Coração';

  @override
  String get videoEditorShapeMaskStar => 'Estrela';

  @override
  String get videoEditorShapeMaskTriangle => 'Triângulo';

  @override
  String get videoEditorShapeMaskDiamond => 'Losango';

  @override
  String get videoEditorShapeMaskHexagon => 'Hexágono';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Balão';

  @override
  String get videoEditorShapeMaskLinear => 'Linear';

  @override
  String get videoEditorShapeMaskInvert => 'Inverter';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Suavidade';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Nítida';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Suave';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Cantos';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Retos';

  @override
  String get videoEditorShapeMaskCornersRound => 'Arredondados';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Adicione um quadro-chave, mova a cabeça de reprodução e depois abra a máscara de novo para mover, redimensionar, girar ou suavizar a forma. Ela desliza de um quadro-chave para o outro.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Editar quadros-chave da máscara de forma';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Fundo';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Detetar automaticamente';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Verde';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Azul';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Cor a mascarar';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Intensidade';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Quanto da cor mascarada desaparece';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Borda suave';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Suaviza o recorte para o cabelo não ficar serrilhado';

  @override
  String get videoEditorChromaKeySpillLabel => 'Remover tom';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Tira o tom da cor mascarada do primeiro plano';

  @override
  String get videoEditorChromaKeyFineTune => 'Ajuste fino';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Substituir por';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Nada';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Preto';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Cor';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clipe';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'O que estiver atrás do clipe aparece através dele.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Quer trocar o fundo? Funciona uma cor forte ou uma parede branca com luz uniforme, desde que preencha todo o quadro e você não esteja usando essa cor.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Não achamos uma cor uniforme nas bordas do quadro. Escolha a cor na mão.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Ler o clipe demorou demais. Tente Detetar automaticamente de novo, ou escolha a cor na mão.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Toque na cor que você quer remover';

  @override
  String get videoEditorChromaKeyDetecting => 'Procurando a cor para remover…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Escolher um clipe';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'A tua biblioteca está vazia. Guarda primeiro um clipe e depois usa-o como fundo.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Não foi possível carregar essa imagem.';

  @override
  String get videoEditorChromaKeyRemove => 'Remover a máscara de cor';

  @override
  String get videoEditorChromaKeyFailed =>
      'Não foi possível aplicar a máscara de cor. Seu clipe continua igual.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Não foi possível remover a máscara de cor. Seu clipe continua igual.';

  @override
  String get videoEditorChromaKeyApplying => 'Aplicando a máscara de cor…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Este dispositivo não consegue mostrar a pré-visualização ao vivo. As tuas definições aplicam-se na mesma ao exportar.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clipe $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Excluir';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Excluir item selecionado';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Quadros por imagem';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quadros',
      one: '$count quadro',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Quadros';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count quadros por imagem';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Quadro de stop motion $position de $total';
  }

  @override
  String get videoEditorEditLabel => 'Editar';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Editar item selecionado';

  @override
  String get videoEditorDuplicateLabel => 'Duplicar';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplicar item selecionado';

  @override
  String get videoEditorCombineLabel => 'Combinar';

  @override
  String get videoEditorSeparateLabel => 'Desagrupar';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Desagrupar o desenho nos seus traços';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Combinar os desenhos selecionados numa camada';

  @override
  String get videoEditorSplitLabel => 'Dividir';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Dividir clipe selecionado';

  @override
  String get videoEditorExtractAudioLabel => 'Extrair áudio';

  @override
  String get videoEditorClipAudioTitle => 'Áudio do clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Extrair áudio do clipe e silenciar o original';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Não é possível extrair o áudio: o clipe não está disponível localmente.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Não foi possível extrair o áudio. Por favor, tente novamente.';

  @override
  String get videoEditorSpeedLabel => 'Velocidade';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Definir a velocidade de reprodução do clipe selecionado';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Definir a velocidade de reprodução do som selecionado';

  @override
  String get videoEditorReverseLabel => 'Inverter';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Ativar ou desativar a reprodução inversa para o clipe selecionado';

  @override
  String get videoEditorReverseProgressLabel =>
      'Um momento, estamos invertendo seu clipe';

  @override
  String get videoEditorTransformLabel => 'Transformar';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Cortar, girar ou inverter o clipe selecionado';

  @override
  String get videoEditorTransformProgressLabel =>
      'Um momento, estamos transformando seu clipe';

  @override
  String get videoEditorTransformFailed =>
      'Não foi possível transformar o clipe. Tente novamente.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Não é possível transformar: o clipe não está disponível localmente.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Cortar, girar ou espelhar o quadro selecionado';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Um momento, estamos transformando seu quadro';

  @override
  String get videoEditorTransformFrameFailed =>
      'Não foi possível transformar o quadro. Tente novamente.';

  @override
  String get videoEditorTransformRotateLabel => 'Girar';

  @override
  String get videoEditorTransformFlipLabel => 'Inverter';

  @override
  String get videoEditorTransformResetLabel => 'Redefinir';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Aplicar transformação';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Cancelar transformação';

  @override
  String get videoEditorTransformPlayLabel => 'Reproduzir';

  @override
  String get videoEditorTransformPauseLabel => 'Pausar';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Não é possível inverter: o clipe não está disponível localmente.';

  @override
  String get videoEditorReverseFailed =>
      'Não foi possível inverter o clipe. Por favor, tente novamente.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerangue';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Ativar ou desativar o bumerangue do clipe selecionado';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Transformar os clipes selecionados em um bumerangue';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Um momento, estamos criando seu bumerangue';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Um bumerangue reproduz seu vídeo duas vezes. Corte para $seconds s ou menos primeiro.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Não é possível criar o bumerangue: o clipe não está disponível localmente.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'O vídeo original não está mais aqui, então este clipe continua sendo um bumerangue.';

  @override
  String get videoEditorBoomerangFailed =>
      'Não foi possível criar o bumerangue. Tente novamente.';

  @override
  String get videoEditorStabilizeLabel => 'Estabilizar';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Ativar ou desativar a estabilização do clipe selecionado';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Um momento, estamos estabilizando seu clipe';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Aproxima um pouco a imagem para estabilizar a cena.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Um momento, estamos trazendo o original de volta';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Não é possível estabilizar: o clipe não está disponível localmente.';

  @override
  String get videoEditorStabilizeFailed =>
      'Não foi possível estabilizar o clipe. Tente novamente.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'O vídeo original não está mais aqui, então este clipe continua estabilizado.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Não foi possível desativar a estabilização. Tente novamente.';

  @override
  String get videoEditorSpeedSheetTitle => 'Velocidade do clipe';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Velocidade do som';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Velocidade $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Constante';

  @override
  String get videoEditorSpeedModeCurve => 'Curva';

  @override
  String get videoEditorSpeedSmoothTitle => 'Câmera lenta suave';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Mistura quadros para a câmera lenta fluir. Movimentos rápidos podem deixar fantasmas.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Deixe o clipe abaixo de 1× para suavizar.';

  @override
  String get videoEditorSpeedCurveCustom => 'Personalizada';

  @override
  String get videoEditorSpeedCurveMontage => 'Montagem';

  @override
  String get videoEditorSpeedCurveHero => 'Herói';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Entrada rápida';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Saída rápida';

  @override
  String get videoEditorSpeedCurveHint =>
      'Arraste um ponto para cima para acelerar e para baixo para desacelerar';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Ponto de velocidade $index de $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Dura $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Fade';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Definir o fade in e o fade out do som selecionado';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Definir o fade in e o fade out do efeito selecionado';

  @override
  String get videoEditorFadeSheetTitle => 'Fade in e fade out';

  @override
  String get videoEditorFadeInLabel => 'Fade in';

  @override
  String get videoEditorFadeOutLabel => 'Fade out';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Abaixar o som selecionado enquanto alguém fala';

  @override
  String get videoEditorFitClipsLabel => 'Ajustar clipes';

  @override
  String get videoEditorFitClipsSemanticLabel => 'Ajustar os clipes a este som';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Desvincular os clipes deste som';

  @override
  String get videoEditorClipsFitToSound =>
      'Os clipes se encaixam no som. Se você cortar um, os outros se ajustam.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Clipes desvinculados do som.';

  @override
  String get videoEditorClipsCannotFitSound => 'Clipes demais para este som.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Clipes vinculados a este som';

  @override
  String get videoEditorDuckingSheetTitle => 'Espaço para as vozes';

  @override
  String get videoEditorDuckingSwitchLabel => 'Abaixar enquanto alguém fala';

  @override
  String get videoEditorDuckingDescription =>
      'Fica mais baixo sempre que a narração fala e depois volta.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Grave uma narração e este som vai abaixar sempre que você falar.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Quanto mais baixo';

  @override
  String get videoEditorVoiceEffectLabel => 'Voz';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Adicionar um efeito de voz ao som selecionado';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Efeitos de voz';

  @override
  String get videoEditorVoiceEffectOriginal => 'Original';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Esquilo';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Grave';

  @override
  String get videoEditorVoiceEffectRobot => 'Robô';

  @override
  String get videoEditorVoiceEffectEcho => 'Eco';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefone';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafone';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Debaixo d\'água';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Tom';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Do jeito que foi gravada';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Aguda e esganiçada';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Grave e poderosa';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Monótona e metálica';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Vai e volta, de novo e de novo';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Ressoa como em um grande salão';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Fina, como em um telefone antigo';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Alta e chiada';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Abafada e ondulante';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Lenta, grave e sonhadora';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Menos ruído';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Remove chiado, ventiladores e ruído do ambiente';

  @override
  String get videoEditorVoiceEffectApplying => 'Aplicando efeito de voz';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Não foi possível mudar a voz. Tente de novo.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Altere os graves, médios e agudos do clipe selecionado';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Altere os graves, médios e agudos do som selecionado';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizador';

  @override
  String get videoEditorEqualizerVoice => 'Voz nítida';

  @override
  String get videoEditorEqualizerBassy => 'Mais graves';

  @override
  String get videoEditorEqualizerBright => 'Mais brilho';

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
      'Arraste um ponto para cima ou para baixo';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Diminuir $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Aumentar $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transição';

  @override
  String get videoEditorTransitionNone => 'Nenhuma';

  @override
  String get videoEditorTransitionDissolve => 'Dissolução';

  @override
  String get videoEditorTransitionFadeToBlack => 'Esmaecer para preto';

  @override
  String get videoEditorTransitionFadeToWhite => 'Esmaecer para branco';

  @override
  String get videoEditorTransitionSlide => 'Deslizar';

  @override
  String get videoEditorTransitionPush => 'Empurrar';

  @override
  String get videoEditorTransitionWipe => 'Varredura';

  @override
  String get videoEditorTransitionZoomIn => 'Aproximar';

  @override
  String get videoEditorTransitionZoomOut => 'Afastar';

  @override
  String get videoEditorTransitionSpin => 'Girar';

  @override
  String get videoEditorTransitionWhipPan => 'Pan rápido';

  @override
  String get videoEditorTransitionBlur => 'Desfocar';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Clarão';

  @override
  String get videoEditorTransitionIris => 'Íris';

  @override
  String get videoEditorTransitionStretch => 'Esticar';

  @override
  String get videoEditorTransitionLightLeak => 'Vazamento de luz';

  @override
  String get videoEditorTransitionClockWipe => 'Varredura de relógio';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Varredura diagonal';

  @override
  String get videoEditorTransitionFlip => 'Virar';

  @override
  String get videoEditorTransitionCube => 'Cubo';

  @override
  String get videoEditorTransitionInk => 'Tinta';

  @override
  String get videoEditorTransitionGlass => 'Vidro quebrado';

  @override
  String get videoEditorTransitionWave => 'Onda de água';

  @override
  String get videoEditorTransitionSmoke => 'Fumaça';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Editar transição';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Transição de loop';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Editar transição de loop';

  @override
  String get videoEditorTransitionDuration => 'Duração';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Encurtada para não se sobrepor à transição adjacente.';

  @override
  String get videoEditorTransitionCurve => 'Curva';

  @override
  String get videoEditorTransitionDirection => 'Direção';

  @override
  String get videoEditorTransitionDirectionLeft => 'Esquerda';

  @override
  String get videoEditorTransitionDirectionRight => 'Direita';

  @override
  String get videoEditorTransitionDirectionUp => 'Cima';

  @override
  String get videoEditorTransitionDirectionDown => 'Baixo';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Cima à esquerda';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Cima à direita';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Baixo à esquerda';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Baixo à direita';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Curva de animação $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animação';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Editar animação da camada';

  @override
  String get videoEditorKeyframeAdd => 'Adicionar quadro-chave';

  @override
  String get videoEditorKeyframeRemove => 'Remover quadro-chave';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Ir para o quadro-chave em $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Quadros-chave';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Editar quadros-chave da camada';

  @override
  String get videoEditorKeyframesHint =>
      'Adicione um quadro-chave, mova a cabeça de reprodução e depois mova, redimensione ou gire a camada. Ela desliza de um quadro-chave para o outro.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Adicione um quadro-chave, mova a cabeça de reprodução e depois arraste, amplie ou gire o vídeo. Ele desliza de um quadro-chave para o outro.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Mover, ampliar e girar o clipe';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Cabeça de reprodução no clipe';

  @override
  String get videoEditorTrackLabel => 'Rastrear';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Fazer a camada seguir algo em movimento';

  @override
  String get videoEditorTrackRegionHint => 'Enquadre o que isso deve seguir';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Redimensionar o quadro';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Começar a rastrear';

  @override
  String get videoEditorTrackProgressLabel => 'Seguindo pelo clipe…';

  @override
  String get videoEditorTrackUnavailable =>
      'O rastreamento não funciona neste clipe.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Não deu para seguir isso. Enquadre algo com mais detalhes.';

  @override
  String get videoEditorTrackFailed =>
      'O rastreamento não funcionou. Tente de novo.';

  @override
  String get videoEditorTrackLostPartway =>
      'Perdeu de vista no meio do caminho. A camada fica parada a partir daí.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Fazer o efeito seguir algo em movimento';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Perdeu de vista no meio do caminho. O efeito fica parado a partir daí.';

  @override
  String get videoEditorEffectFollowsFramed => 'Segue o que você enquadrou';

  @override
  String get videoEditorEffectStopFollowing => 'Parar de seguir';

  @override
  String get videoEditorLoopLabel => 'Alinhar loop';

  @override
  String get videoEditorLoopSemanticLabel => 'Alinhar loop';

  @override
  String get videoEditorLoopAlreadySmooth => 'Isso já faz um loop suave.';

  @override
  String get videoEditorLoopFailed =>
      'Não foi possível verificar o loop. Tente de novo.';

  @override
  String get videoEditorLoopUnavailableTitle => 'Não dá para alinhar este loop';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Alinhar loop faz o fim do seu vídeo combinar com o início, para ele se repetir sem um salto visível.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Aqui, a última imagem é diferente demais da primeira. Funciona melhor quando o vídeo termina como começou.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'É preciso usar clipes de vídeo simples, sem transições, curvas de velocidade, máscaras, quadros-chave, fotos ou stop motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Só funciona com vídeos de até $seconds segundos.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Sua última edição ainda está sendo processada. Tente de novo daqui a pouco.';

  @override
  String get videoEditorKeyframeEffect => 'Efeito';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Movimento do quadro-chave $from ao $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Entrada';

  @override
  String get videoEditorLayerAnimationLeave => 'Saída';

  @override
  String get videoEditorLayerAnimationFade => 'Fundido';

  @override
  String get videoEditorLayerAnimationScale => 'Escala';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Escalar de';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Loop';

  @override
  String get videoEditorLayerAnimationWiggle => 'Balanço';

  @override
  String get videoEditorLayerAnimationBounce => 'Quique';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Máquina de escrever';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Palavra por palavra';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Traço a traço';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulsar';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Encolher até';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Inclinação';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Altura';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'De lado';

  @override
  String get videoEditorLayerAnimationFlipOver => 'De cima para baixo';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Ponto personalizado';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Toque no vídeo de onde isso deve deslizar';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Toque no vídeo para onde isso deve deslizar';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Finalizar edição da linha do tempo';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Reproduzir prévia';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Pausar prévia';

  @override
  String get videoEditorAudioUntitledSound => 'Som sem título';

  @override
  String get videoEditorAudioUseSound => 'Usar';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Abrir detalhes do som';

  @override
  String get videoEditorAudioFileMissing =>
      'O arquivo de áudio não está mais neste aparelho';

  @override
  String get videoEditorAudioUntitled => 'Sem título';

  @override
  String get videoEditorAudioAddAudio => 'Adicionar áudio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Nenhum som disponível';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Os sons aparecerão aqui quando criadores compartilharem áudio';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Falha ao carregar sons';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Selecione o trecho de áudio para seu vídeo';

  @override
  String get videoEditorAudioSnapToBeat => 'Encaixar no ritmo';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count batidas',
      many: '$count batidas',
      one: '$count batida',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Duração do loop';

  @override
  String get videoEditorAudioCategoryCommunity => 'Comunidade';

  @override
  String get videoEditorAudioCategoryMySounds => 'Meus sons';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Efeitos';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Ferramenta borracha';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Ferramenta marcador';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Ferramenta lápis';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Ferramenta neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Ferramenta arco-íris';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Ferramenta caligrafia';

  @override
  String get videoEditorTimelineLabel => 'Linha do tempo';

  @override
  String get videoEditorVideoLabel => 'Vídeo';

  @override
  String get videoEditorFeedPreviewContent =>
      'Evite posicionar conteúdo atrás dessas áreas.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originais';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Não foi possível baixar a animação de $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Não foi possível baixar um efeito deste vídeo. A prévia toca sem ele.';

  @override
  String get videoEditorLookBlocked =>
      'Um efeito deste vídeo não está mais disponível e não vai aparecer.';

  @override
  String get videoEditorEffectUnsupported =>
      'Um efeito deste vídeo não funciona neste aparelho e não vai aparecer.';

  @override
  String get videoEditorStickersStill => 'Estáticos';

  @override
  String get videoEditorStickersAnimated => 'Animados';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Stickers estáticos ou animados';

  @override
  String get videoEditorStickerSearchHint => 'Buscar stickers...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Social';

  @override
  String get videoEditorSocialStickerMention => 'Menção';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Som';

  @override
  String get videoEditorSocialStickerMentionSample => 'seunome';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Escolher alguém';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'A pessoa é mencionada no seu post e recebe uma notificação.';

  @override
  String get videoEditorSocialStickerCrew => 'Turma';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first e $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count pessoas',
      many: '+$count pessoas',
      one: '+$count pessoa',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Ana';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Pedro';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Adicionar alguém';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Remover $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Arraste para reordenar $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Adicione pelo menos duas pessoas.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Não cabe mais ninguém em um sticker.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Cada pessoa é mencionada no seu post e recebe uma notificação.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Digite uma hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Também entra nas hashtags do seu post.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Um verso da letra (opcional)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Endereço web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Título (opcional)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'O endereço entra no seu post.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Isso ainda não é um endereço web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample =>
      'Todas as minhas receitas';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Título';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Escolha uma das suas listas públicas. Quem tocar no sticker abre a lista.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Nenhuma lista pública ainda. As listas que você deixa públicas no seu perfil aparecem aqui.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Quem assiste não vê listas privadas. Deixe uma pública no seu perfil para escolher aqui.';

  @override
  String get videoEditorSocialStickerChallenge => 'Desafio';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Quem tocar nele abre o desafio e pode participar.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interativos';

  @override
  String get videoEditorSocialStickerCountdown => 'Contagem regressiva';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Verão';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Para que é a contagem regressiva?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Quem assiste vê o tempo que falta e pode criar um lembrete.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Esse momento já passou. Escolha um novo.';

  @override
  String get videoEditorSocialStickerRsvp => 'Eu vou';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sessão de skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'O que vai rolar?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Quem assiste pode confirmar presença e receber um lembrete quando começar.';

  @override
  String get videoEditorSocialStickerReply => 'Resposta';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Quem tocar nele vê o que você está respondendo.';

  @override
  String get videoEditorSocialStickerPoll => 'Enquete';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Controle deslizante';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Qual?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Sim';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Não';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'O Vine foi lançado em…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Qual é o nível da sua fome?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Faça uma pergunta';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Resposta $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Remover resposta $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Marcar a resposta $number como certa';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Adicionar resposta';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Quem assiste vê os resultados depois de votar. Os votos são públicos.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Marque a resposta certa. Quem assiste a vê depois de responder.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Quem assiste arrasta o emoji para responder e vê onde ele fica na média.';

  @override
  String get videoEditorSocialStickerQuestion => 'Pergunta';

  @override
  String get videoEditorSocialStickerAddYours => 'Sua vez';

  @override
  String get videoEditorSocialStickerReplies => 'Respostas';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Me pergunte qualquer coisa';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Mostre seu setup de mesa';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Responda com um vídeo';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Sua pergunta';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'O que as pessoas devem mostrar?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Título';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'As respostas chegam para você como mensagens privadas.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Quem assiste responde com um vídeo próprio. Cada resposta ganha esta hashtag e leva de volta ao seu vídeo.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Mostra quem respondeu a este vídeo com um vídeo. Quem assiste toca nele para ver as respostas.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Quem pode responder';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Todo mundo';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Amizades';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Só eu';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Só as pessoas que você segue podem participar. As demais veem o sticker assim que alguém participar.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'O sticker só mostra respostas em vídeo das pessoas que você segue. As demais o veem assim que uma delas responder.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Só você pode participar. Ninguém mais vê o sticker até você participar.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'O sticker só mostra as suas respostas em vídeo. Ninguém mais o vê até você responder.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Este sticker fica nesta área para que quem assiste possa tocar nele';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nota';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Vinil';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Fita cassete';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizador';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Player';

  @override
  String get videoEditorInfoStickerTime => 'Hora';

  @override
  String get videoEditorInfoStickerDate => 'Data';

  @override
  String get videoEditorInfoStickerLocation => 'Local';

  @override
  String get videoEditorInfoStickerWeather => 'Clima';

  @override
  String get videoEditorInfoStickerAltitude => 'Altitude';

  @override
  String get videoEditorInfoStickerBattery => 'Bateria';

  @override
  String get videoEditorInfoStickerStyleLight => 'Claro';

  @override
  String get videoEditorInfoStickerStyleDark => 'Escuro';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Verde';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Contorno';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analógico';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Vidro';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Amarelo';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Simples';

  @override
  String get videoEditorInfoStickerChangePlace => 'Trocar local';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'A busca de lugares não está disponível neste aparelho.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Gravação · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Agora · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Hoje · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Contador de dias';

  @override
  String get videoEditorInfoStickerSun => 'Sol';

  @override
  String get videoEditorInfoStickerMoon => 'Lua';

  @override
  String get videoEditorInfoStickerRecTimer => 'Timer REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Filme';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Filmadora';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Dia $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Dia $day de $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Dia';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Total de dias (opcional)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Alfinete';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bandeira';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globo';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Mapa';

  @override
  String get videoEditorInfoStickerMoonNew => 'Lua nova';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Lua crescente';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Quarto crescente';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Crescente gibosa';

  @override
  String get videoEditorInfoStickerMoonFull => 'Lua cheia';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Minguante gibosa';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Quarto minguante';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Lua minguante';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Pesquise uma cidade ou um lugar';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Nenhum lugar encontrado';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Não foi possível pesquisar lugares. Tente de novo.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Só o nome do lugar vai para o seu vídeo, nunca a sua localização exata.';

  @override
  String get videoEditorInfoStickerLoading => 'Carregando…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Não foi possível carregar. Tente de novo.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Dados do MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Não há clima para vídeos mais antigos, então este é o clima de agora.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Ensolarado';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Noite limpa';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy =>
      'Parcialmente nublado';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Nublado';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Neblina';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Chuva';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Pancadas de chuva';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Neve';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Tempestade';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Os horários estão no fuso horário do seu celular.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatura';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unidade';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Nível da bateria';

  @override
  String get videoEditorInfoStickerAdd => 'Adicionar sticker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Selecionar fonte';

  @override
  String get videoEditorFontUnknown => 'Desconhecida';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'A cabeça de reprodução deve estar dentro do clipe selecionado para dividir.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Aparar início';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Aparar fim';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Arraste as alças para ajustar a duração do clipe';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Arrastando clipe $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clipe $index de $total, $duration segundos';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Pressione e segure para reordenar';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Mover para a esquerda';

  @override
  String get videoEditorTimelineClipMoveRight => 'Mover para a direita';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clipe $index de $total, selecionado';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clipe $index de $total, não selecionado';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Selecionar';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Selecionar vários clipes';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Concluir seleção';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes selecionados',
      one: '$count clipe selecionado',
      zero: 'Nenhum clipe selecionado',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Concluir a seleção de desenhos';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Eliminar os desenhos selecionados';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count desenhos selecionados',
      one: '$count desenho selecionado',
      zero: 'Nenhum desenho selecionado',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Concluir a seleção de stickers';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Eliminar os stickers selecionados';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers selecionados',
      many: '$count de stickers selecionados',
      one: '$count sticker selecionado',
      zero: 'Nenhum sticker selecionado',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Combinar os stickers selecionados numa camada';

  @override
  String get videoEditorCopyStyleLabel => 'Copiar estilo';

  @override
  String get videoEditorPasteStyleLabel => 'Colar estilo';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Copiar o estilo deste clipe';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Copiar o estilo desta camada';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Colar o estilo copiado neste clipe';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Colar o estilo copiado nesta camada';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Colar o estilo copiado nos clipes selecionados';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Colar o estilo copiado nas camadas selecionadas';

  @override
  String get videoEditorStyleCopied => 'Estilo copiado';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Não foi possível colar a máscara de cor em $count clipes. O resto do estilo foi aplicado.',
      many:
          'Não foi possível colar a máscara de cor em $count de clipes. O resto do estilo foi aplicado.',
      one:
          'Não foi possível colar a máscara de cor em $count clipe. O resto do estilo foi aplicado.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count camadas selecionadas',
      many: '$count de camadas selecionadas',
      one: '$count camada selecionada',
      zero: 'Nenhuma camada selecionada',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Excluir as camadas selecionadas';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Concluir a seleção de camadas';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Selecionar várias camadas';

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
  String get videoEditorMergeLabel => 'Mesclar';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Mesclar clipes selecionados';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Excluir clipes selecionados';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Excluir quadros selecionados';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Inverter quadros selecionados';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplicar quadros selecionados';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Seu vídeo precisa de pelo menos ${seconds}s — capture mais alguns quadros.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Um momento, estamos mesclando seus clipes';

  @override
  String get videoEditorMergeFailed =>
      'Não foi possível mesclar os clipes. Tente novamente.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Um momento, estamos transformando suas fotos em um clipe';

  @override
  String get videoEditorLibraryImportFailed =>
      'Não foi possível transformar essas fotos em um clipe. Sua linha do tempo fica igual.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Um momento, estamos transformando seu clipe em fotos';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Não foi possível transformar esse clipe em fotos. Sua linha do tempo fica igual.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Não foi possível encontrar essas fotos. Sua linha do tempo fica igual.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Pressione e segure para arrastar';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Linha do tempo do vídeo';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, selecionada';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel =>
      'Fechar seletor de cor';

  @override
  String get videoEditorPickColorTitle => 'Escolher cor';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Confirmar cor';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Escolher uma cor do vídeo';

  @override
  String get videoEditorEyedropperHint =>
      'Toque e arraste para escolher uma cor';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Parar de escolher uma cor';

  @override
  String get videoEditorHueSemanticLabel => 'Matiz';

  @override
  String get videoEditorLevelSemanticLabel => 'Nível';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Tamanho do pincel';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel =>
      'Configurações da animação';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animação';

  @override
  String get videoEditorDrawFrameModeLabel => 'Desenhar quadro a quadro';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Cada desenho aparece por um instante e depois o próximo assume, como um flipbook.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Duração do quadro';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Até o fim';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Mostrar quadros anteriores';

  @override
  String get videoEditorDrawOnionSkinOff => 'Desativado';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Quadro $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Quadro $current de $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Quadro anterior';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Próximo quadro';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Fechar detalhes da publicação';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Fechar diálogo de ajuda';

  @override
  String get videoMetadataGotItButton => 'Entendi!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Limite de 64 KB atingido. Remova parte do conteúdo para continuar.';

  @override
  String get videoMetadataExpirationLabel => 'Expiração';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Selecionar tempo de expiração';

  @override
  String get videoMetadataScheduleLabel => 'Horário da publicação';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Escolher o horário da publicação';

  @override
  String get videoMetadataScheduleNow => 'Agora';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Hoje às $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Amanhã às $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Escolher data e hora';

  @override
  String get videoMetadataSchedulePickerTitle => 'Quando deve sair?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Deixe pelo menos $minutes minutos.',
      one: 'Deixe pelo menos $minutes minuto.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Isso é a mais de $days dias. Escolha algo mais perto.',
      one: 'Isso é a mais de $days dia. Escolha algo mais perto.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Agendar';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Agenda este vídeo para $time';
  }

  @override
  String get videoAudienceLabel => 'Público';

  @override
  String get videoAudienceEveryone => 'Todo mundo';

  @override
  String get videoAudienceOnlyMe => 'Só eu';

  @override
  String get videoAudienceLocalHelp =>
      'Salvo nos rascunhos apenas neste dispositivo. Escolha Todo mundo para publicar.';

  @override
  String get videoAudiencePrivateHelp =>
      'Envia o vídeo, mas só você pode vê-lo no Divine. Você pode torná-lo público depois.';

  @override
  String get privateVideoUploaded =>
      'Seu vídeo foi enviado, e só você pode vê-lo. No seu perfil, ele tem um cadeado.';

  @override
  String get privateVideoHideTitle => 'Tornar este vídeo privado?';

  @override
  String get privateVideoHideMessage =>
      'Ele some dos feeds, da busca e do seu perfil público no Divine. Curtidas, comentários e loops ficam guardados e voltam se você tornar o vídeo público de novo. Cópias fora do Divine, ou que alguém salvou, podem continuar online.';

  @override
  String get privateVideoHideConfirm => 'Tornar privado';

  @override
  String get privateVideoHidden =>
      'Agora só você vê este vídeo no Divine. No seu perfil, ele aparece com um cadeado.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'O vídeo já está oculto no Divine, mas o arquivo ainda abre com o link direto.';

  @override
  String get privateVideoFileOpenTitle =>
      'O arquivo do vídeo ainda está aberto';

  @override
  String get privateVideoFileOpenMessage =>
      'O post está oculto, mas o arquivo ainda pode ser reproduzido com o link direto.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Este vídeo pode não estar totalmente oculto';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Outras pessoas talvez ainda possam vê-lo ou abrir o arquivo com o link direto. Se tentar novamente não resolver, espere alguns minutos.';

  @override
  String get privateVideoChangeFailed =>
      'Não deu para mudar quem pode ver este vídeo. Tente de novo.';

  @override
  String get privateVideoLimitReached =>
      'Você chegou ao limite de vídeos privados. Torne um deles público primeiro.';

  @override
  String get privateVideoNotOnDivine =>
      'O Divine não tem este vídeo, então não dá para ocultar. Se você acabou de publicar, tente novamente em alguns minutos.';

  @override
  String get privateVideoShowTitle => 'Tornar este vídeo público?';

  @override
  String get privateVideoShowMessage =>
      'Todo mundo pode ver de novo, com curtidas, comentários e loops. Pode levar até 10 minutos para aparecer em todo lugar.';

  @override
  String get privateVideoPostMessage =>
      'Ele será publicado agora, e todo mundo poderá vê-lo.';

  @override
  String get privateVideoShowConfirm => 'Tornar público';

  @override
  String get privateVideoPublicAgain =>
      'Seu vídeo é público de novo. Pode levar até 10 minutos para aparecer em todo lugar.';

  @override
  String get privateVideoNotice => 'Só você vê este vídeo no Divine.';

  @override
  String get privateVideoNotFound => 'Este não é um dos seus vídeos privados.';

  @override
  String get profilePrivateLabel => 'Privado';

  @override
  String get profilePrivateLoadFailed =>
      'Não deu para carregar seus vídeos privados';

  @override
  String get videoMetadataTitleLabel => 'Título';

  @override
  String get videoMetadataDescriptionLabel => 'Descrição';

  @override
  String get videoMetadataTagsLabel => 'Tags';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Excluir tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Aviso de conteúdo';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Selecionar avisos de conteúdo';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Selecione tudo que se aplica ao seu conteúdo';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Fica ativado: o seu vídeo tem um efeito piscante';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Fica ativado: seu vídeo pisca rápido';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Verificando se seu vídeo tem luzes piscantes…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Fica ativado: não foi possível verificar se seu vídeo pisca';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Adicionamos um aviso de luzes piscantes';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Seu vídeo pisca rápido o bastante para afetar pessoas sensíveis a luzes piscantes.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Permita que outros salvem e reutilizem o áudio deste vídeo.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Permitir que outras pessoas usem este vídeo';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Elas podem adicioná-lo aos clipes delas e publicar, com crédito para você.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'A licença deste som não permite a reutilização.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Seu vídeo está no ar, mas o som não foi publicado. Edite o vídeo para compartilhar o som.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Colaboradores';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel =>
      'Adicionar colaborador';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Seguidores mútuos';

  @override
  String get videoMetadataInspiredByLabel => 'Inspirado por';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Definir inspirado por';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Este criador não pode ser referenciado.';

  @override
  String get videoMetadataPostDetailsTitle => 'Detalhes da postagem';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Salvo na biblioteca';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Falha ao salvar';

  @override
  String get videoMetadataGoToLibraryButton => 'Ir para a biblioteca';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Botão salvar para depois';

  @override
  String get videoMetadataSavingVideoHint => 'Salvando vídeo...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Salvar vídeo nos rascunhos e $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Salvar vídeo nos rascunhos. Ainda não há vídeo renderizado, então nenhuma cópia é adicionada a $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Salvar para depois';

  @override
  String get videoMetadataPostSemanticLabel => 'Botão publicar';

  @override
  String get videoMetadataPublishVideoHint => 'Publicar vídeo no feed';

  @override
  String get videoMetadataPostingVideoHint => 'Preparando o seu vídeo';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Compartilhar também no meu feed';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Desligado mantém este vídeo apenas na conversa de comentários.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Preencha o formulário para habilitar';

  @override
  String get videoMetadataPostButton => 'Publicar';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Abrir tela de pré-visualização da postagem';

  @override
  String get videoMetadataShareTitle => 'Compartilhar';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Detalhes do vídeo';

  @override
  String get videoMetadataClassicDoneButton => 'Concluído';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Reproduzir prévia';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Pausar prévia';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Fechar prévia do vídeo';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Remover';

  @override
  String get fullscreenFeedRemovedMessage => 'Vídeo removido';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Não há mais nada para reproduzir aqui';

  @override
  String get settingsBadgesTitle => 'Badges';

  @override
  String get settingsBadgesSubtitle =>
      'Aceite premiações e veja o status das badges emitidas.';

  @override
  String get badgesTitle => 'Badges';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Seguir comunidade';

  @override
  String get badgeSubscribedAction => 'Seguindo comunidade';

  @override
  String get badgeAcceptedHoldersTitle => 'Pessoas desta comunidade';

  @override
  String get badgeSubscriptionLoadError =>
      'Não foi possível carregar suas assinaturas de emblemas. Tente novamente.';

  @override
  String get badgesLoadError => 'Não foi possível carregar as badges';

  @override
  String get badgesUpdateError => 'Não foi possível atualizar a badge';

  @override
  String get badgesAwardedEmptyTitle => 'Nenhuma badge recebida ainda';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Quando alguém te der uma badge Nostr, ela aparece aqui.';

  @override
  String get badgesStatusAccepted => 'Aceita';

  @override
  String get badgesStatusNotAccepted => 'Não aceita';

  @override
  String get badgesActionRemove => 'Remover';

  @override
  String get badgesActionAccept => 'Aceitar';

  @override
  String get badgesActionReject => 'Recusar';

  @override
  String get badgesIssuedEmptyTitle => 'Nenhuma badge emitida ainda';

  @override
  String get badgesIssuedEmptySubtitle =>
      'As badges que você emitir vão mostrar o status de aceitação aqui.';

  @override
  String get badgesIssuedNoRecipients =>
      'Nenhum destinatário encontrado para esta premiação.';

  @override
  String get badgesRecipientAcceptedStatus => 'Aceita pelo destinatário';

  @override
  String get badgesRecipientWaitingStatus => 'Aguardando destinatário';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ocultos ($count)',
      one: 'Oculto ($count)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Restaurar';

  @override
  String get badgesHiddenSnackbar => 'Selo oculto';

  @override
  String get badgesHiddenSnackbarUndo => 'Desfazer';

  @override
  String get badgesTabAwarded => 'Recebidos';

  @override
  String get badgesTabCreated => 'Criados';

  @override
  String get badgesTabIssued => 'Entregues';

  @override
  String get badgesCreateAction => 'Novo selo';

  @override
  String get badgesCreatedEmptyTitle => 'Nenhum selo criado ainda';

  @override
  String get badgesCreatedEmptySubtitle => 'Crie um e entregue a quem merece.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entregue a $count pessoas',
      one: 'Entregue a $count pessoa',
      zero: 'Ainda não entregue',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Novo selo';

  @override
  String get badgeEditorEditTitle => 'Editar selo';

  @override
  String get badgeEditorNameLabel => 'Nome';

  @override
  String get badgeEditorNameHint => 'Rouba a cena';

  @override
  String get badgeEditorIdentifierLabel => 'Identificador';

  @override
  String get badgeEditorIdentifierHelp =>
      'Faz parte do endereço do selo, então fica fixo depois que ele existe.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Você já tem um selo com este identificador. Edite aquele — publicar aqui iria substituí-lo.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Todo selo precisa de um identificador — digite um se o nome não preencheu.';

  @override
  String get badgeEditorDescriptionLabel => 'Descrição';

  @override
  String get badgeEditorDescriptionHint =>
      'Para quem rouba a cena com um único loop.';

  @override
  String get badgeEditorArtworkLabel => 'Arte';

  @override
  String get badgeEditorArtworkAdd => 'Adicionar arte';

  @override
  String get badgeEditorArtworkReplace => 'Substituir';

  @override
  String get badgeEditorArtworkError => 'Não foi possível enviar essa imagem';

  @override
  String get badgeEditorArtworkRequired => 'Todo selo precisa de uma arte.';

  @override
  String get badgeEditorArtworkRemove => 'Remover a arte';

  @override
  String get badgeEditorArtworkSheetTitle => 'Arte do selo';

  @override
  String get badgeDetailDeleteAction => 'Excluir selo';

  @override
  String get badgeDetailDeleteTitle => 'Excluir este selo?';

  @override
  String get badgeDetailDeleteBody =>
      'Isso pede aos relays que removam o selo e todas as entregas que você fez. Os relays podem recusar, e quem fixou continua com ele no perfil até tirar.';

  @override
  String get badgeDetailDeleteConfirm => 'Excluir';

  @override
  String get badgeEditorSaveAction => 'Publicar selo';

  @override
  String get badgeEditorSaveError => 'Não foi possível publicar o selo';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays não responderam, então publicar poderia substituir um selo que não conseguimos ver. Nada foi publicado. Tente de novo ou remova esses relays.',
      many:
          '$relays não responderam, então publicar poderia substituir um selo que não conseguimos ver. Nada foi publicado. Tente de novo ou remova esses relays.',
      one:
          '$relays não respondeu, então publicar poderia substituir um selo que não conseguimos ver. Nada foi publicado. Tente de novo ou remova esse relay.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'O relay do Divine não respondeu, então publicar poderia substituir um selo que não conseguimos ver. Nada foi publicado. Tente de novo em instantes.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Não conseguimos falar com nenhum dos seus relays, então nada foi publicado. Verifique sua conexão e tente de novo.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Este selo não está mais nos seus relays, então não há nada para atualizar. Talvez tenha sido excluído em outro app.';

  @override
  String get relaysManageAction => 'Gerenciar relays';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays não responderam, então nada foi alterado. Tente de novo ou remova esses relays.',
      many:
          '$relays não responderam, então nada foi alterado. Tente de novo ou remova esses relays.',
      one:
          '$relays não respondeu, então nada foi alterado. Tente de novo ou remova esse relay.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'O relay do Divine não respondeu, então nada foi alterado. Tente de novo em instantes.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Não conseguimos falar com nenhum dos seus relays, então nada foi alterado. Verifique sua conexão e tente de novo.';

  @override
  String get badgeEditorLoadError => 'Não foi possível carregar este selo';

  @override
  String get badgeDetailTitle => 'Selo';

  @override
  String get badgeDetailMadeBy => 'Criado por';

  @override
  String get badgeDetailWatchSeriesAction => 'Assistir à série de destaques';

  @override
  String get badgeDetailRecipientsTitle => 'Entregue a';

  @override
  String get badgeDetailNoRecipients => 'Ninguém tem este ainda.';

  @override
  String get badgeDetailAwardAction => 'Entregar este selo';

  @override
  String get badgeDetailEditAction => 'Editar selo';

  @override
  String get badgeDetailShareAction => 'Compartilhar';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Olha este selo no Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Retirar o selo';

  @override
  String get badgeDetailRevokeTitle => 'Retirar este selo?';

  @override
  String get badgeDetailRevokeBody =>
      'Isso pede aos relays que removam a entrega que você fez a esta pessoa. Os relays podem recusar, e se ela já fixou o selo, ele continua no perfil até que o tire. De qualquer forma, ela não é avisada.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Isso pede aos relays que removam a entrega que você fez a si mesmo e tira o selo do seu perfil. Se os relays recusarem a exclusão, nada muda.';

  @override
  String get badgeDetailRevokeConfirm => 'Retirar';

  @override
  String get badgeDetailRevokeSuccess => 'Selo retirado';

  @override
  String get badgeDetailBlockClaimantsAction => 'Bloquear quem usa o selo';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Bloquear quem usa o selo';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Não foi possível carregar quem usa este selo';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Ninguém está usando este selo agora';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Não encontramos ninguém para bloquear agora.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloquear $count contas?',
      one: 'Bloquear $count conta?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Isso bloqueia as $count contas que estão usando este selo agora. Os posts delas não vão aparecer no seu feed e elas não serão notificadas.',
      one: 'Isso bloqueia a conta que está usando este selo agora. Os posts dessa pessoa não vão aparecer no seu feed e ela não será notificada.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloquear $count contas',
      one: 'Bloquear $count conta',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Bloquear quem aceitar o selo no futuro';

  @override
  String get badgeAutoBlockHelp =>
      'Este dispositivo verifica novas aceitações quando você volta. Os bloqueios são sincronizados entre dispositivos. Desativar esta opção em Segurança mantém os bloqueios atuais.';

  @override
  String get badgeAutoBlockEnabled =>
      'O bloqueio automático está ativo para este selo.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Contas com o selo bloqueadas';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Não foi possível bloquear quem usa o selo';

  @override
  String get badgeDetailLoadError => 'Não foi possível carregar este selo';

  @override
  String get badgeDetailMissing => 'Não achamos este selo em nenhum relay.';

  @override
  String get badgeDetailActionError => 'Isso não deu certo';

  @override
  String get badgeAwardTitle => 'Entregar selo';

  @override
  String get badgeAwardPickAction => 'Escolher pessoas';

  @override
  String get badgeAwardManualLabel => 'Ou cole chaves';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Escolha pelo menos uma pessoa.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entregar a $count pessoas',
      one: 'Entregar a $count pessoa',
      zero: 'Entregar selo',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Entregar';

  @override
  String get badgeAwardToProfileAwarded => 'Entregue';

  @override
  String get badgeAwardToProfileSuccess => 'Selo entregue';

  @override
  String get profileBadgeAwardedBy => 'Entregue por';

  @override
  String get profileBadgeRecipients => 'Destinatários';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count mais';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Selo $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Selo';

  @override
  String get profileBadgeFooterBody =>
      'Badges são pequenos prêmios que qualquer pessoa pode criar no Nostr. Dê uma para um amigo, um criador ou alguém que alegrou o seu dia.';

  @override
  String get profileBadgeFooterLink => 'Crie o seu próprio selo';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Guia para famílias';

  @override
  String get minorAccountReviewWelcomeTitle => 'Ainda não tem 16? Tudo bem.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Falta mais um passo';

  @override
  String get minorAccountReviewModerationBody =>
      'Pediram que a gente olhasse esta conta com mais atenção, porque ela pode ser de alguém com menos de 16 anos. Este fluxo mantém os próximos passos privados e mostra o caminho certo para a sua idade.';

  @override
  String get minorAccountReviewRulesTitle =>
      'As regras não são iguais em todo lugar';

  @override
  String get minorAccountReviewRulesBody =>
      'Países e regiões tratam de formas diferentes o uso de redes sociais por adolescentes. Por isso pedimos que as famílias parem um pouco, confiram os fatos e escolham o próximo passo juntas.';

  @override
  String get minorAccountReviewApproachTitle => 'Como a Divine enxerga isso';

  @override
  String get minorAccountReviewApproachBody =>
      'Acreditamos que hábitos saudáveis com tecnologia vêm de pausar, refletir e redirecionar a atenção para coisas melhores — não de vigiar crianças ou transformar pais em fiscais. As pesquisas também apontam nessa direção.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Mais para famílias';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Leia a política da Divine para crianças';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Veja o guia da Divine para famílias com dicas práticas, ferramentas de conversa e materiais que ajudam adolescentes a usar redes sociais com mais segurança.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Acesse guias e dicas para famílias';

  @override
  String get minorAccountReviewFooter =>
      'Se você tem 16 anos ou mais e chegou aqui por engano, fale com o suporte da Divine para que uma pessoa de verdade analise.';

  @override
  String get minorAccountReviewTitle => 'Análise da conta';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Verificando o status da conta...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Aguarde enquanto confirmamos o status atual da análise desta conta.';

  @override
  String get minorAccountReviewDefaultTitle => 'Análise da conta necessária';

  @override
  String get minorAccountReviewDefaultBody =>
      'Precisamos analisar esta conta antes que ela possa usar a Divine normalmente.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ID do caso: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ID do caso';

  @override
  String get minorAccountReviewRestrictionsTitle => 'O que está restrito agora';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Postar e publicar estão pausados';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Comentários, curtidas, reposts e seguidas estão pausados';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Iniciar e responder mensagens comuns está pausado';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'O suporte e sua mensagem da moderação continuam disponíveis';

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
      'Abrir a mensagem da moderação';

  @override
  String get minorAccountReviewOpenReviewPage => 'Abrir a página de análise';

  @override
  String get minorAccountReviewCheckAgain => 'Verificar de novo';

  @override
  String get minorAccountReviewLogOut => 'Sair';

  @override
  String get minorAccountReviewNextStepTitle => 'Próximo passo';

  @override
  String get minorAccountReviewNextStepBody =>
      'Abra a central de suporte ou sua mensagem da moderação se precisar de ajuda com esta análise.';

  @override
  String get minorAccountReviewInProgressTitle => 'Análise em andamento';

  @override
  String get minorAccountReviewInProgressBody =>
      'Por enquanto temos o que precisamos. Nossa equipe está analisando este caso antes de devolver o acesso normal à conta.';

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
  String get minorAccountReviewUnder13Title => 'Contas de menores de 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Se esta conta for de alguém com menos de 13 anos, um pai, mãe ou responsável precisa escrever para $supportEmail informando o ID do caso.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Ainda não podemos te dar uma conta';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'A Divine não foi feita para crianças com menos de 13 anos, e as regras de redes sociais pelo mundo amarram nossas mãos.\n\nMuita coisa na internet empurra você a mentir para conseguir o que quer, e a gente detesta isso. É a lição errada para a vida, e não vamos ensiná-la aqui.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'O que sua família pode fazer no lugar';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Um pai, mãe ou responsável pode ficar com a conta e fazer as postagens — e você pode, sim, aparecer nos vídeos com eles. Queremos que as famílias curtam a Divine do jeito que faz sentido para elas.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Quando você fizer 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Dependendo das regras de onde você mora, talvez dê para voltar e pedir sua própria conta. Nesse caso, se você tiver entre 13 e 15 anos, vai precisar do consentimento de um pai, mãe ou responsável.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Por que a gente não vai só te mandar voltar';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Boa parte da internet é feita para recompensar quem diz o que for preciso para passar pela porteira. A gente não acha isso legal. Sim, você poderia voltar e dizer que é mais velho do que é, mas isso não seria honesto, e a gente não vai te ensinar a mentir para conseguir o que quer.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'A gente quer ajudar os jovens a usar o Divine de formas que sejam saudáveis e positivas para eles e para quem está ao redor. Também precisamos seguir leis que são diferentes em cada lugar. Então, se você tem menos de 13 anos, a resposta é que você não pode ter sua própria conta hoje.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Instruções de suporte para responsáveis';

  @override
  String get minorAccountReviewErrorTitle =>
      'Não conseguimos carregar o status da análise da sua conta.';

  @override
  String get minorAccountReviewErrorBody => 'Tente de novo daqui a pouco.';

  @override
  String get minorAccountReviewTryAgain => 'Tentar de novo';

  @override
  String get minorAccountReviewBackToReview => 'Voltar para a análise da conta';

  @override
  String get minorAccountReviewUnder13SupportTitle =>
      'Suporte para responsáveis';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Um pai, mãe ou responsável precisa falar com a Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Para contas que provavelmente são de menores de 13 anos, o próximo passo é o contato do responsável por e-mail.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'E-mail do suporte';

  @override
  String get minorAccountReviewCopySupportEmail => 'Copiar e-mail do suporte';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'E-mail do suporte copiado';

  @override
  String get minorAccountReviewCopyCaseId => 'Copiar ID do caso';

  @override
  String get minorAccountReviewCaseIdCopied => 'ID do caso copiado';

  @override
  String get minorAccountReviewUnavailable => 'Indisponível';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Peça ao responsável que inclua o ID do caso e explique que está falando com a Divine sobre esta análise de conta.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Análise de conta de menor de 13 para o caso $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Olá, suporte da Divine,\n\nsou o responsável por uma criança com menos de 13 anos e estou entrando em contato sobre o caso de análise de conta $caseId.\n\nObrigado.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulação de análise de conta de menor';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Estado atual';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Restrito ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Ativo';

  @override
  String get devOptionsMinorReviewStateLoading => 'Carregando...';

  @override
  String get devOptionsMinorReviewStateError => 'Erro ao carregar o estado';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Limpar a substituição da simulação';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Voltar a usar o backend ou o estado ativo padrão';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Simular caso de análise 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Conta restrita com caminho de contato do responsável';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simular caso de suporte de menor de 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Conta restrita com instruções só por e-mail do responsável';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulação de análise de conta de menor limpa';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Caso simulado de suporte de menor de 13 ativado';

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
      'Simulação de menor protegido';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Estado atual';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Menor protegido (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Não protegido';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Carregando…';

  @override
  String get devOptionsProtectedMinorStateError => 'Erro ao ler o estado';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Sem substituição (estado real da conta)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Substituição: protegido forçado';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Substituição: não protegido forçado';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simular menor protegido (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Force o estado de menor protegido para testar as proteções #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simular pessoa adulta';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Force não protegido (um não explícito, diferente de não ter substituição)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Limpar substituição';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Voltar ao estado real da conta vindo do Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Estado de menor protegido forçado';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Estado de menor protegido desativado';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Substituição de menor protegido limpa';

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
  String get commentsRecordVideoButtonLabel => 'Gravar comentário em vídeo';

  @override
  String get commentsOpenVideoLabel => 'Abrir comentário em vídeo';

  @override
  String get commentsMuteVideoReplyLabel => 'Silenciar resposta em vídeo';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Ativar som da resposta em vídeo';

  @override
  String get commentsOpenReplyParentLabel =>
      'Abrir o vídeo ao qual isto responde';

  @override
  String get commentsReplyParentSectionTitle => 'Em resposta a';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Responder a $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Responder ao vídeo';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Conta $platform verificada: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Contas verificadas';

  @override
  String get profileEditGetVerifiedCta => 'Verifique-se';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Conecte suas redes sociais para que as pessoas saibam que é você mesmo.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Abrir site: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Não foi possível abrir o site';

  @override
  String get videoMetadataEditCoverTitle => 'Editar capa';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Descartar alterações da capa';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Usar o fotograma selecionado como capa do vídeo';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Percorra o vídeo para selecionar o quadro de capa';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episódio $number de $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Cortar aqui';

  @override
  String get videoEditorSeriesRemoveCut => 'Remover corte';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Corte entre o episódio $first e o episódio $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Série 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Um minuto, em episódios';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Os vídeos do Divine duram até 6,3 segundos, então o seu minuto é cortado em episódios publicados em ordem como uma série. Quer outros cortes? Mova ou adicione cortes no editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Pesquisar ou adicionar tags';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Adiciona tags para que outros descubram o teu vídeo';

  @override
  String get videoMetadataTagsPickerNoResults => 'Sem tags correspondentes';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'As hashtags podem ter até $max caracteres.',
      many: 'As hashtags podem ter até $max de caracteres.',
      one: 'As hashtags podem ter até $max caractere.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Você pode adicionar até $max hashtags.',
      many: 'Você pode adicionar até $max de hashtags.',
      one: 'Você pode adicionar até $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Você pode adicionar até $max hashtags.',
      many: 'Você pode adicionar até $max de hashtags.',
      one: 'Você pode adicionar até $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remova $count para abrir espaço.',
      many: 'Remova $count para abrir espaço.',
      one: 'Remova uma para abrir espaço.',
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
      one: '$count de $max caractere',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Adicionar «#$tag»';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, de um sticker no seu vídeo';
  }

  @override
  String get authUnder16Prefix => 'Ainda não tem 16 anos? Tudo bem. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'É por isso';

  @override
  String get generalSettingsHoldToRecord => 'Segurar para gravar';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'A gravação começa ao manter pressionado e para ao soltar';

  @override
  String get settingsBackUpRecordings =>
      'Fazer backup das gravações na galeria';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Salva uma cópia de cada nova gravação na sua galeria. Outros apps e backups de fotos na nuvem podem vê-la lá.';

  @override
  String get settingsMirrorFrontCamera => 'Espelhar câmera frontal';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Salva os clipes da câmera frontal do jeito que aparecem na prévia. Textos na cena ficam invertidos.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos publicados no seu perfil',
      one: 'Vídeo publicado no seu perfil',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Enviar mensagem';

  @override
  String get emojiPickerSearchHint => 'Pesquisar';

  @override
  String get emojiCategoryRecent => 'Recentes';

  @override
  String get emojiCategorySmileys => 'Smileys e pessoas';

  @override
  String get emojiCategoryAnimals => 'Animais e natureza';

  @override
  String get emojiCategoryFood => 'Comida e bebida';

  @override
  String get emojiCategoryActivities => 'Atividades';

  @override
  String get emojiCategoryTravel => 'Viagens e lugares';

  @override
  String get emojiCategoryObjects => 'Objetos';

  @override
  String get emojiCategorySymbols => 'Símbolos';

  @override
  String get emojiCategoryFlags => 'Bandeiras';

  @override
  String get videoEditorMarkerLabel => 'Marcador';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Adicionar marcador à linha do tempo';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Remover marcador da linha do tempo';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Remover marcador no cursor de reprodução';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Excluir marcador?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Isso remove o marcador da linha do tempo. Sua edição permanece intacta.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Silenciar ou ativar todas as faixas';

  @override
  String get videoEditorSplitFailed => 'Falha na divisão. Tente novamente.';

  @override
  String get videoEditEditSubtitles => 'Editar legendas';

  @override
  String get subtitleEditorTitle => 'Editar legendas';

  @override
  String get subtitleEditorSave => 'Salvar';

  @override
  String get subtitleEditorProcessing =>
      'As legendas ainda estão sendo geradas. Volte daqui a pouco.';

  @override
  String get subtitleEditorNoSpeech =>
      'Nenhuma fala foi detectada neste vídeo, então não há nada para legendar.';

  @override
  String get subtitleEditorWriteOwn => 'Escreva você mesmo';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Este vídeo já tem legendas. Se você escrever novas, as antigas serão substituídas ao salvar.';

  @override
  String get subtitleEditorAddCue => 'Adicionar uma linha';

  @override
  String get subtitleEditorRemoveCue => 'Remover esta linha';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'O vídeo não dá para reproduzir agora, mas ainda podes corrigir as legendas.';

  @override
  String get subtitleEditorPlayPreview => 'Reproduzir o vídeo';

  @override
  String get subtitleEditorPausePreview => 'Pausar o vídeo';

  @override
  String get subtitleEditorInvalidHint =>
      'Cada linha precisa de texto e de um fim depois do início.';

  @override
  String get subtitleEditorLoadError =>
      'Não foi possível carregar as legendas. Tente novamente.';

  @override
  String get subtitleEditorSaveSuccess => 'Legendas atualizadas';

  @override
  String get subtitleEditorSaveError =>
      'Não foi possível salvar as legendas. Tente novamente.';

  @override
  String get subtitleEditorRetry => 'Tentar novamente';

  @override
  String get subtitleEditorCueHint => 'Texto da legenda';

  @override
  String get imageCropEditorRotateLabel => 'Girar';

  @override
  String get imageCropEditorFlipLabel => 'Inverter';

  @override
  String get imageCropEditorResetLabel => 'Redefinir';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Cancelar recorte';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Aplicar recorte';

  @override
  String get imageCropEditorProcessing => 'Aplicando recorte…';

  @override
  String get backgroundUploadNotificationTitle => 'Enviando vídeo';

  @override
  String get monetizationSettingsTitle => 'Apoio a criadores';

  @override
  String get monetizationSettingsSubtitle =>
      'Adicione links de gorjeta e assinatura';

  @override
  String get monetizationSettingsIntroTitle => 'Só links externos';

  @override
  String get monetizationSettingsIntroBody =>
      'Adicione destinos que você mesmo controla. A Divine nunca processa o pagamento nem libera conteúdo no app por esses links.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links ativos no seu perfil',
      one: '$count link ativo no seu perfil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Mandar gorjeta';

  @override
  String get monetizationSettingsSubscriptionSection => 'Assinar / apoiar';

  @override
  String get monetizationSettingsSave => 'Salvar links de apoio';

  @override
  String get monetizationSettingsSaving => 'Salvando...';

  @override
  String get monetizationSettingsSaved => 'Links de apoio atualizados';

  @override
  String get monetizationSettingsSaveFailed =>
      'Não foi possível salvar os links de apoio. Verifique sua conexão e tente de novo.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Adicione um identificador ou URL.';

  @override
  String get monetizationSettingsErrorInvalid => 'Esse link não parece certo.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Use um link deste serviço.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag ou link do cash.app';

  @override
  String get monetizationSettingsHintPayPal =>
      'Identificador ou link do PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Identificador ou link do Venmo';

  @override
  String get monetizationSettingsHintPatreon =>
      'Identificador ou link do Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Domínio ou link do Substack';

  @override
  String get monetizationSettingsHintMedium =>
      'Identificador ou link do Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Identificador ou link do Open Collective';

  @override
  String get profileSupportSheetTitle => 'Apoiar este criador';

  @override
  String get profileSupportSheetBody =>
      'Estes links abrem fora da Divine. Nada aqui libera conteúdo no app.';

  @override
  String get profileSupportTipSection => 'Mandar gorjeta';

  @override
  String get profileSupportSubscriptionSection => 'Assinar / apoiar';

  @override
  String get profileSupportButtonLabel => 'Apoiar';

  @override
  String get monetizationTipsSettingsTitle => 'Gorjetas';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Adicione links opcionais de gorjeta';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Só gorjetas opcionais';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Gorjetas são presentes opcionais entre pessoas. Elas não liberam conteúdo, assinaturas, recursos, ranking, visibilidade nem acesso na Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links de gorjeta ativos no seu perfil',
      one: '$count link de gorjeta ativo no seu perfil',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Salvar links de gorjeta';

  @override
  String get monetizationTipsSettingsSaved => 'Links de gorjeta atualizados';

  @override
  String get profileTipButtonLabel => 'Gorjeta';

  @override
  String get profileTipSheetTitle => 'Dar gorjeta a este criador';

  @override
  String get profileTipSheetBody =>
      'Os links de gorjeta abrem fora da Divine. São opcionais e não liberam conteúdo, assinaturas, recursos nem acesso na Divine.';

  @override
  String get settingsStorageTitle => 'Armazenamento';

  @override
  String get settingsStorageUsedByDivine => 'Usado pelo Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Outros apps e sistema';

  @override
  String get settingsStorageFreeLegend => 'Espaço livre';

  @override
  String get settingsStorageFreeUpSpace => 'Liberar espaço';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Liberar $size';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Seus clipes e rascunhos continuam aqui.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Liberar $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Isso remove vídeos em cache, miniaturas e arquivos que nenhum clipe ou rascunho usa mais. Seus clipes e rascunhos continuam aqui.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Liberar';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size liberados';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Cache de vídeos';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Os vídeos que você assiste ficam guardados por um tempo para começarem na hora da próxima vez.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automático, até $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Até $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Resolver problemas';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Verifique seus clipes ou redefina os dados do app';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes não podem ser reproduzidos',
      many: '$count clipes não podem ser reproduzidos',
      one: '$count clipe não pode ser reproduzido',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'O arquivo de vídeo sumiu. Toque para remover.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes excluídos',
      many: '$count clipes excluídos',
      one: '$count clipe excluído',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Ainda ocupando $size. Toque para esvaziar a lixeira.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Isso inclui clipes das suas outras contas neste dispositivo.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gravações não estão na sua biblioteca',
      many: '$count gravações não estão na sua biblioteca',
      one: '$count gravação não está na sua biblioteca',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size em uso. Toque para excluir.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count gravações?',
      many: 'Excluir $count gravações?',
      one: 'Excluir $count gravação?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nenhum clipe ou rascunho usa estas gravações, mas elas ainda são vídeos seus. Excluir libera $size. Não dá para desfazer.',
      many:
          'Nenhum clipe ou rascunho usa estas gravações, mas elas ainda são vídeos seus. Excluir libera $size. Não dá para desfazer.',
      one:
          'Nenhum clipe ou rascunho usa esta gravação, mas ela ainda é um vídeo seu. Excluir libera $size. Não dá para desfazer.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Gravações excluídas';

  @override
  String get settingsStorageChecking => 'Verificando…';

  @override
  String get settingsStorageMeasuring => 'Calculando…';

  @override
  String get settingsStorageContentSectionTitle => 'Seus clipes e rascunhos';

  @override
  String get settingsStorageLibraryDescription =>
      'Verificar clipes quebrados cujo arquivo de vídeo está faltando.';

  @override
  String get settingsStorageScanButton => 'Verificar biblioteca';

  @override
  String get settingsStorageLibraryHealthy =>
      'Nenhum clipe quebrado encontrado';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Clipes quebrados removidos';

  @override
  String get settingsStorageError => 'Algo deu errado';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Cache de vídeos máximo';

  @override
  String get settingsStorageAutoCacheTitle =>
      'Ajustar o tamanho automaticamente';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Diminui conforme seu celular enche para ajudar a manter espaço livre.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Usando até $size para vídeos';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Menor que o normal porque seu celular está com pouco espaço';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count vídeos';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Remover clipes quebrados?';

  @override
  String get settingsStorageRepairDescription =>
      'Se o app trava ou age de forma estranha, redefinir os dados locais costuma resolver. Seus clipes e rascunhos ficam.';

  @override
  String get settingsStorageRepairButton => 'Redefinir dados do app';

  @override
  String get settingsStorageRepairConfirmTitle => 'Redefinir dados do app?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Isso apaga os dados do feed em cache e os arquivos temporários. Seus clipes, rascunhos, configurações e login ficam, mas você terá que reiniciar o app depois.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size serão removidos';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Redefinir';

  @override
  String get settingsStorageRepairInProgress => 'Redefinindo…';

  @override
  String get settingsStorageRepairSuccess =>
      'Pronto — reinicie o app para concluir.';

  @override
  String get settingsStorageRepairFailure =>
      'Não foi possível redefinir tudo. Tente de novo após reiniciar.';

  @override
  String get nostrSettingsSignatureVerification => 'Verificação de assinatura';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Escolha quando o Divine verifica as assinaturas de eventos dos relays. Os IDs de evento são sempre validados primeiro.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Todos os relays';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Mais seguro. Verifique a assinatura de cada evento de relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relays não confiáveis';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Pule as verificações para relays que já estão no seu pool configurado.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Relays que não são Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Confie nos relays Divine, verifique o restante.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Compartilhe seus vídeos em outras plataformas';

  @override
  String get crosspostingSignInRequired =>
      'Entre com o Divine para gerenciar o crossposting';

  @override
  String get crosspostingLoadFailed =>
      'Não deu para carregar suas configurações de crossposting';

  @override
  String get crosspostingNoPlatforms =>
      'Nenhuma plataforma de crossposting está disponível agora';

  @override
  String get crosspostingRetry => 'Tentar novamente';

  @override
  String get crosspostingNotConnected => 'Não conectado';

  @override
  String get crosspostingConnected => 'Conectado';

  @override
  String get crosspostingNeedsReconnect => 'Precisa reconectar';

  @override
  String get crosspostingConnect => 'Conectar';

  @override
  String get crosspostingReconnect => 'Reconectar';

  @override
  String get crosspostingDisconnect => 'Desconectar';

  @override
  String get crosspostingModeOff => 'Desativado';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle => 'Você escolhe em cada vídeo';

  @override
  String get crosspostingModeAutomatic => 'Automático';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Os próximos vídeos são publicados sozinhos — só os publicados depois que você ativar isso';

  @override
  String get crosspostingNotConnectedError =>
      'Conecte esta plataforma primeiro para mudar como ela publica.';

  @override
  String get crosspostingGenericError => 'Algo deu errado. Tente de novo.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'A página de login nunca respondeu. Se você terminou de conectar lá, atualize — sua conta pode já estar vinculada.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform conectado';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Não deu para conectar $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'A conexão foi cancelada no $platform';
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
      'Apoiadores desbloqueiam pacotes extras de stickers para vídeos e conversas.';

  @override
  String get supporterJoinLabel => 'Apoiar o Divine';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name está entre os $badge';
  }

  @override
  String get supporterLightboxBadge => 'Apoiadores do Divine';

  @override
  String get supporterLightboxBody =>
      'Apoia o app independente por uma internet mais aberta e criativa.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Ajuda a manter o Divine independente';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Apoia novos recursos incríveis';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Fortalece uma comunidade mais criativa';

  @override
  String get supporterLightboxMaybeLater => 'Talvez depois';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Apoiadores do Divine';

  @override
  String get supporterTileSubtitle =>
      'Apoie o Divine com uma assinatura opcional.';

  @override
  String get supporterHeroTitle => 'Mantenha o Divine rodando';

  @override
  String get supporterActiveBadge =>
      'Você é um apoiador do Divine. Obrigado por manter isso no ar.';

  @override
  String get supporterPreparingCheckout => 'Preparando o pagamento…';

  @override
  String get supporterPurchasePending =>
      'Sua compra está aguardando aprovação.';

  @override
  String get supporterPurchaseConfirming => 'Confirmando seu apoio…';

  @override
  String get supporterStoreChecking => 'Verificando a loja…';

  @override
  String get supporterUnavailable =>
      'As assinaturas de apoiador não estão disponíveis aqui no momento.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Nesta versão do Divine, as assinaturas passam pelo Google Play ou pela App Store. Outras formas de apoiar o Divine estão a caminho.';

  @override
  String get supporterPricePerMonth => 'por mês';

  @override
  String get supporterPricePerYear => 'por ano';

  @override
  String supporterSavePercent(String percent) {
    return 'Economize $percent';
  }

  @override
  String get supporterRestorePurchases => 'Restaurar compras';

  @override
  String get supporterTermsOfUse => 'Termos de uso';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Os planos são renovados automaticamente pelo preço mostrado até você cancelar. Cancele quando quiser nas configurações de assinaturas da App Store, pelo menos 24 horas antes da próxima renovação.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Os planos são renovados automaticamente pelo preço mostrado até você cancelar. Cancele quando quiser nas configurações de assinaturas do Google Play, pelo menos 24 horas antes da próxima renovação.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'A assinatura de apoiador inclui o Divine Confirmation. Depois de assinar o plano de apoiador, cancele a assinatura separada do Divine Confirmation nas configurações da App Store para não pagar pelas duas.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'A assinatura de apoiador inclui o Divine Confirmation. Depois de assinar o plano de apoiador, cancele a assinatura separada do Divine Confirmation nas configurações da Google Play para não pagar pelas duas.';

  @override
  String get supporterDismissError => 'Dispensar erro';

  @override
  String get supporterErrorStoreUnavailable =>
      'A loja não está disponível neste dispositivo.';

  @override
  String get supporterErrorPurchaseFailed =>
      'A compra não foi concluída. Você não foi cobrado.';

  @override
  String get supporterErrorOfferChanged =>
      'O preço ou a oferta mudou antes do pagamento. Você não foi cobrado. Confira os planos e tente novamente.';

  @override
  String get supporterErrorPurchasePending =>
      'Sua compra está aguardando aprovação.';

  @override
  String get supporterErrorRestoreFailed =>
      'Nenhuma assinatura de apoiador foi encontrada para restaurar.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Esta compra pertence a outra conta Divine.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'O Divine não conseguiu confirmar o status de apoiador no momento.';

  @override
  String get supporterErrorUnknown => 'Algo deu errado. Tente novamente.';

  @override
  String get profileNotifyBellOff => 'Avisar sobre novos vines';

  @override
  String get profileNotifyBellOn => 'Parar de avisar sobre novos vines';

  @override
  String get profileNotifyUpdateFailed =>
      'Não foi possível salvar. Tentar de novo?';

  @override
  String get savedSoundYourLabel => 'Sua etiqueta';

  @override
  String get savedSoundAddHashtags => 'Adicionar hashtags';

  @override
  String get savedSoundDeviceOnly => 'Salvo neste aparelho';

  @override
  String get savedSoundDetailsRetry =>
      'Não foi possível salvar esses dados. Toque para tentar de novo.';

  @override
  String get savedSoundFallbackTitle => 'Som salvo';

  @override
  String get savedSoundPreviewAction => 'Ouvir o som';

  @override
  String get savedSoundEditAction => 'Editar dados do som';

  @override
  String get savedSoundRemoveAction => 'Remover som salvo';

  @override
  String get savedSoundOpenAction => 'Abrir o som';

  @override
  String get savedSoundReuseUnavailable =>
      'Não pode mais ser usado em vídeos novos';

  @override
  String get savedSoundClearHashtagFilter => 'Limpar filtro de hashtag';

  @override
  String get soundAllowRemix => 'Permitir que outras pessoas remixem este som';

  @override
  String get soundReuseUnavailable => 'Este som não pode ser remixado agora.';

  @override
  String get soundPublicCredit => 'Crédito público do som';

  @override
  String get soundCreditRequired =>
      'Adicione o crédito público do som antes de publicar.';

  @override
  String get soundSharedAs => 'Compartilhado como';

  @override
  String get soundOwnWork => 'Fui eu que fiz este som';

  @override
  String soundCreatorBy(String creator) {
    return 'Por $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Compartilhado por $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remix permitido';

  @override
  String get soundCreditOnly => 'Só crédito';

  @override
  String get soundCreditTitleLabel => 'Título do som';

  @override
  String get soundCreditCreatorLabel => 'Criador';

  @override
  String get soundCreditSourceUrlLabel => 'URL de origem';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtags públicas';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Cancelar seleção de tags';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Aplicar tags selecionadas';

  @override
  String get userPickerCancelSemanticLabel =>
      'Cancelar seleção de utilizadores';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Confirmar utilizadores selecionados';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Limpar seleção de utilizadores';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Cancelar seleção de avisos de conteúdo';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Aplicar avisos de conteúdo selecionados';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Fechar o editor de vídeo';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Continuar para os detalhes da publicação';

  @override
  String get videoEditorWatermarkLabel => 'Marca d\'água';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Descartar alterações em $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Aplicar alterações em $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Remover áudio';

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
  String get verifyTitle => 'Contas verificadas';

  @override
  String get verifySignedOutMessage => 'Entre para vincular suas contas.';

  @override
  String get verifyIntro =>
      'Vincule as contas que você já tem, assim todo mundo sabe que é você mesmo.';

  @override
  String get verifyLoadFailed => 'Não deu para carregar seus vínculos.';

  @override
  String get verifyRetry => 'Tentar de novo';

  @override
  String get verifyLinkedSectionTitle => 'Vinculadas';

  @override
  String get verifyVerifierUnreachable =>
      'Não conseguimos falar com o verificador, então tudo aparece como não checado.';

  @override
  String get verifyAddSectionTitle => 'Adicionar uma conta';

  @override
  String get verifyAllPlatformsLinked =>
      'Você já vinculou tudo o que a gente suporta.';

  @override
  String get verifyStatusVerified => 'Verificada';

  @override
  String get verifyStatusUnverified => 'Não verificada';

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
      'Ganhe um selo de confirmação no seu perfil que mostra suas contas vinculadas. Vincule as contas fazendo login em cada uma.';

  @override
  String get verifyConfirmationIncludedTitle => 'O que está incluído';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Selo de confirmação no seu perfil';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Vincular contas fazendo login';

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
  String get verifyGetConfirmation => 'Assine o Divine Confirmation';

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
    return 'Desvincular a conta $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Desvincular $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity deixa de aparecer no seu perfil. Você pode vincular de novo depois, mas vai precisar entrar na conta ou publicar uma prova nova.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Desvincular';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Vincular sua conta do $platform';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Um toque';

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
    return 'Entre no $platform que a gente cuida do resto. Nada é publicado.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Continuar com $platform';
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
  String get verifyConnectProofTitle => 'Ou publique uma prova';

  @override
  String get verifyConnectProofExplainer =>
      'Publique seu npub na sua conta e depois cole o link desse post.';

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
  String get verifyNpubLabel => 'Seu npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Copiar seu npub';

  @override
  String get verifyNpubCopied => 'npub copiado';

  @override
  String get verifyIdentityLabel => 'Nome da conta';

  @override
  String get verifyProofLabel => 'Link do seu post';

  @override
  String get verifyConnectProofCta => 'Checar e vincular';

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
      'Verificador fora do ar. Tente de novo daqui a pouco.';

  @override
  String get verifyErrorOauthFailed => 'Não rolou. Tenta mais uma vez.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Digite seu handle primeiro.';

  @override
  String get verifyErrorPublishFailed =>
      'Verificada, mas nenhum relay aceitou a atualização. Tente de novo.';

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
      'O login de um toque ainda não está configurado aqui. Use a prova abaixo.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Crie um gist público com seu npub no primeiro arquivo e cole o link do gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Publique seu npub num canal do Discord que nosso bot consiga ler e cole o link da mensagem. Um convite de servidor não prova nada.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tuíte seu npub dessa conta e cole o link do tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Publique seu npub dessa conta e cole o link. O nome da conta precisa da instância — mastodon.social/@example, não só example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'O canal é que fica vinculado, não sua conta do Telegram. Ele precisa primeiro de um link público (o Telegram cria os novos como privados). Publique seu npub lá e cole o link da mensagem.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Entrou lá em cima? Não precisa de mais nada. Senão publique seu npub e cole o link do post.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Coloque seu npub na legenda de um vídeo e cole o link desse vídeo.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Coloque seu npub na descrição de um vídeo e cole o link desse vídeo.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform está vinculada.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Isso é um canal privado ou um convite. Dê ao canal um link público e depois cole o link da mensagem.';

  @override
  String get verifyErrorRemoveFailed =>
      'Não deu para desvincular. Tente de novo.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Não conseguimos ler seus vínculos atuais, então nada foi alterado. Verifique sua conexão e tente de novo.';

  @override
  String get verifyChannelLabel => 'Nome do canal';

  @override
  String get verifyHowItWorksTitle => 'Como funciona?';

  @override
  String get verifyHowItWorksIntro =>
      'Pense nisso como um aperto de mão entre duas contas:';

  @override
  String get verifyHowItWorksYourSide =>
      'Seu perfil Divine diz: “Sou @example no Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Sua conta do Twitter confirma: “Sim, esse perfil Divine é meu.”';

  @override
  String get verifyHowItWorksBothSides =>
      'Verificamos os dois lados. Se baterem, você está verificado. Ninguém consegue forjar: dá para copiar seu nome e sua foto, mas não para postar da sua conta real.';

  @override
  String get verifyHowItWorksOwnership =>
      'Os vínculos ficam na sua própria identidade Nostr, então você pode removê-los aqui quando quiser.';

  @override
  String get generalSettingsSectionIdentity => 'Identidade';

  @override
  String get libraryFilterAll => 'Todos';

  @override
  String get libraryFilterArchive => 'Arquivo';

  @override
  String get libraryFilterDeleted => 'Excluídos';

  @override
  String get libraryCategoryNewChipLabel => 'Nova';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Criar uma categoria';

  @override
  String get libraryCategoryCreateTitle => 'Nova categoria';

  @override
  String get libraryCategoryCreateAction => 'Criar';

  @override
  String get libraryCategoryRenameTitle => 'Renomear categoria';

  @override
  String get libraryCategoryRenameAction => 'Renomear';

  @override
  String get libraryCategoryDeleteAction => 'Excluir categoria';

  @override
  String get libraryCategoryNameLabel => 'Nome da categoria';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Excluir “$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Seus clipes continuam aqui. Eles só voltam para Todos.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Renomear ou excluir esta categoria';

  @override
  String get libraryCategoryMoveTitle => 'Mover para';

  @override
  String get libraryCategoryMoveNone => 'Sem categoria';

  @override
  String get libraryCategoryMoveNewCategory => 'Nova categoria';

  @override
  String get libraryArchiveAction => 'Arquivar';

  @override
  String get libraryUnarchiveAction => 'Desarquivar';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Manter nestas categorias?',
      one: 'Manter nesta categoria?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Manter em $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Manter nas suas categorias';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Remover de $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Remover das suas categorias';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Mover os clipes selecionados';

  @override
  String get libraryCategoryEmptyTitle => 'Ainda não tem nada aqui';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Escolha alguns clipes e mova para esta categoria.';

  @override
  String get libraryArchiveEmptyTitle => 'Nada arquivado';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Os clipes arquivados ficam aqui, fora da sua biblioteca principal.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes movidos para $name',
      one: '$count clipe movido para $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes fora da categoria',
      one: '$count clipe fora da categoria',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes arquivados',
      one: '$count clipe arquivado',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes de volta na biblioteca',
      one: '$count clipe de volta na biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Alterar e-mail';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Leve sua conta para outro endereço';

  @override
  String get accountSettingsChangePassword => 'Alterar senha';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Escolha uma nova senha para entrar';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Sua sessão expirou. Entre de novo para fazer essa alteração.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Você entrou com o Google ou a Apple, então ainda não tem senha. Podemos enviar um link por e-mail para você criar uma.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Enviar link por e-mail';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Confira seu e-mail: lá está o link para criar sua senha.';

  @override
  String get accountCredentialsRateLimited =>
      'Tentativas demais. Espere alguns minutos.';

  @override
  String get accountCredentialsNetwork =>
      'Não deu para falar com a Divine. Confira sua conexão e tente de novo.';

  @override
  String get accountCredentialsUnknown => 'Não funcionou. Tente de novo.';

  @override
  String get changePasswordSubtitle =>
      'Digite sua senha atual e escolha uma nova.';

  @override
  String get changePasswordCurrentLabel => 'Senha atual';

  @override
  String get changePasswordWrongCurrent => 'Essa não é a sua senha atual.';

  @override
  String get changePasswordSuccess => 'Senha alterada.';

  @override
  String get changeEmailSubtitle =>
      'Vamos mandar um link para seu novo endereço. Se sua conta já tiver um e-mail, vamos mandar um link para ele também.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Na sua conta: $email';
  }

  @override
  String get changeEmailNewLabel => 'Novo e-mail';

  @override
  String get changeEmailPasswordLabel => 'Sua senha';

  @override
  String get changeEmailSameAsCurrent => 'Esse já é o seu endereço de e-mail.';

  @override
  String get changeEmailWrongPassword => 'Essa não é a sua senha.';

  @override
  String get changeEmailSubmit => 'Pedir confirmação';

  @override
  String get changeEmailSentTitle => 'Confira seu e-mail';

  @override
  String changeEmailSentMessage(String email) {
    return 'Abra o link que chegou em $email. Se sua conta já tiver um e-mail, abra também o link que chegou por lá.';
  }

  @override
  String get changeEmailSentExpiry => 'Cada link expira após 24 horas.';

  @override
  String get changeEmailSentDone => 'Entendi';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount vídeos',
      one: '$formattedCount vídeo',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Mútuo';

  @override
  String get socialProofFollowsYou => 'Segue você';

  @override
  String get socialProofYouFollow => 'Você segue';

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
      'Os vídeos não estão carregando.\nO problema é nosso, não seu — já estamos resolvendo.';

  @override
  String get feedOfflineMessage =>
      'Você está offline.\nVerifique sua conexão e tente de novo.';

  @override
  String get dbFailureTitle =>
      'não foi possível desbloquear seu banco de dados local';

  @override
  String get dbFailureAdviceResettable =>
      'Reiniciar não vai resolver. Redefinir o banco de dados local abaixo dá ao Divine um começo limpo — sua conta permanece.';

  @override
  String get dbFailureAdviceRestart =>
      'Reinicie o Divine depois de desbloquear seu dispositivo. Se continuar acontecendo, atualize o app ou fale com o suporte.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Tente reiniciar o Divine uma vez. Se isso continuar acontecendo, atualize o app ou entre em contato com o suporte. Seus dados locais continuam aqui.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnóstico: $code';
  }

  @override
  String get dbFailureCloseApp => 'fechar o Divine';

  @override
  String get dbFailureResetAction => 'redefinir banco de dados local';

  @override
  String get dbFailureConfirmTitle => 'redefinir seu banco de dados local?';

  @override
  String get dbFailureConfirmBody =>
      'Sua conta permanece. Rascunhos e clipes salvos neste dispositivo são excluídos — mensagens e feeds voltam da rede.';

  @override
  String get dbFailureResetConfirm => 'redefinir banco de dados local agora';

  @override
  String get dbFailureCancel => 'cancelar';

  @override
  String get dbFailureResetFailed =>
      'Isso não funcionou. Feche o Divine e tente de novo.';

  @override
  String get dbFailureResetDoneTitle => 'banco de dados local redefinido';

  @override
  String get dbFailureResetDoneBody =>
      'Feche o Divine e abra de novo — a próxima inicialização cria um banco de dados local novo.';

  @override
  String get authSignInOptionsInfo => 'Sobre as opções de login';

  @override
  String get authShowPassword => 'Mostrar senha';

  @override
  String get authHidePassword => 'Ocultar senha';

  @override
  String get followUserSemanticLabel => 'Seguir usuário';

  @override
  String get unfollowUserSemanticLabel => 'Deixar de seguir usuário';

  @override
  String get commentsLoadingSemanticLabel => 'Carregando comentários';

  @override
  String get analyticsWindowAll => 'Tudo';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Seguir usuário $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Deixar de seguir usuário $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / mês';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / ano';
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
  String get updateGentleTitle => 'Nova atualização';

  @override
  String updateGentleBody(String version) {
    return 'A versão $version chegou';
  }

  @override
  String get updateModerateTitle =>
      'Há uma atualização desde a última vez que você verificou';

  @override
  String get updateUrgentTitle => 'Você está sem correções importantes';

  @override
  String get requiredUpdateTitle => 'Hora de atualizar o Divine';

  @override
  String get requiredUpdateBody =>
      'Esta versão tem um problema e não dá para deixar ela rodando. Atualize para continuar. Seus rascunhos e clipes ficam neste dispositivo.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Esta versão não pode mais ser usada';

  @override
  String get requiredUpdateUnavailableBody =>
      'Ela tem um problema e não dá para deixar ela rodando, e ainda não encontramos uma atualização para este dispositivo. Tente de novo mais tarde ou fale com o suporte. Não apague o app, senão você perde seus rascunhos e clipes.';

  @override
  String get updateNotNow => 'Agora não';

  @override
  String get updateAction => 'Atualizar';

  @override
  String get announcementViewContest => 'Ver concurso';

  @override
  String get featuredFeedUnavailable =>
      'Este feed em destaque não está mais disponível.';

  @override
  String updateNewIn(String version) {
    return 'Novidades na versão $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Atualização disponível';

  @override
  String get soundUploadChooseFile => 'Escolher um arquivo de áudio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV ou FLAC';

  @override
  String get soundUploadChangeFile => 'Trocar';

  @override
  String get soundUploadReuseNotice =>
      'Qualquer pessoa no Divine pode usar este som nos vídeos dela. Você recebe o crédito toda vez.';

  @override
  String get soundUploadShareAction => 'Compartilhar som';

  @override
  String get soundUploadShared => 'Seu som está no ar e salvo em Sons.';

  @override
  String get soundUploadFailed =>
      'Não foi possível compartilhar esse som. Tente de novo.';

  @override
  String get soundUploadSignInFirst =>
      'Entre na sua conta para compartilhar um som.';

  @override
  String get soundUploadAccountRestricted =>
      'Sua conta está restrita, então este som não pôde ser compartilhado.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Excluir este som?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Ele é seu, então some das listas de sons e dos créditos do Divine para todo mundo. O arquivo de áudio em si continua no link dele por enquanto, e os vídeos que já usam esse som continuam com o áudio.';

  @override
  String get savedSoundDeleteForEveryone => 'Excluir para todo mundo';

  @override
  String get savedSoundRemoveLocallyOnly => 'Só remover de Sons';

  @override
  String get savedSoundDeleted => 'Som excluído';

  @override
  String get savedSoundDeleteFailed =>
      'Não foi possível excluir esse som. Tente de novo.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Você só pode excluir sons que você compartilhou.';

  @override
  String get audioPickerTypeGroup => 'Áudio';

  @override
  String get soundUploadRetrySaveAction => 'Tentar salvar em Sons de novo';

  @override
  String get crosspostingBenefitTitle => 'Leve seus loops para todo lugar';

  @override
  String get crosspostingBenefitBody =>
      'Publique uma vez no Divine e compartilhe direto no Instagram. Sua galera já está lá fora — vá encontrá-los. Cada loop que você envia carrega um pequeno link para casa, para que o próximo criador também nos encontre.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Conectar $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Configure uma vez';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Cada loop novo que você publica vai para $platform por você — sem toques extras. Só vale para loops que você publicar depois de ativar isso.';
  }

  @override
  String get crosspostingAutoEnable => 'Ativar automático';

  @override
  String get settingsAccountTitle => 'Conta';

  @override
  String get settingsWhatYouSeeTitle => 'O que você vê';

  @override
  String get settingsCreateShareTitle => 'Criar e compartilhar';

  @override
  String get settingsPrivacySafetyTitle => 'Privacidade e segurança';

  @override
  String get settingsAppPreferencesTitle => 'Preferências do app';

  @override
  String get settingsConnectionsTitle => 'Conexões';

  @override
  String get settingsHelpAboutTitle => 'Ajuda e sobre o Divine';

  @override
  String get settingsCreatorToolsSection => 'Ferramentas para criadores';

  @override
  String get settingsNostrNetworkSection => 'Rede Nostr';

  @override
  String get settingsAboutDivineSection => 'Sobre o Divine';

  @override
  String get settingsAdvancedSection => 'Avançado';

  @override
  String get settingsAccountSubtitle =>
      'Login, identidade, chaves e dados da conta';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Idioma, legendas, formato de vídeo e filtros';

  @override
  String get settingsCreateShareSubtitle =>
      'Gravação, publicação e ferramentas para criadores';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Dados de uso, moderação e contas bloqueadas';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Aparência, idioma, armazenamento e opções avançadas';

  @override
  String get settingsConnectionsSubtitle =>
      'Apps, relays, servidores de mídia e permissões';

  @override
  String get settingsHelpAboutSubtitle =>
      'Suporte, informações legais e detalhes do app';

  @override
  String get settingsDiscordTitle => 'Entre no nosso servidor do Discord';

  @override
  String get settingsDiscordSubtitle =>
      'Converse com a equipe e a comunidade do Divine';

  @override
  String get settingsDiscordOpenError => 'Não foi possível abrir o Discord';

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
      other: '$count pessoas',
      many: '$count pessoas',
      one: '$count pessoa',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membros',
      many: '$count membros',
      one: '$count membro',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Ver todo mundo';

  @override
  String get peopleListsLoadFailed => 'Não foi possível carregar esta lista.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Adicione pessoas a uma lista e os vídeos mais novos delas vão para um só feed que qualquer pessoa pode ver.';

  @override
  String get peopleListsPublicNotice =>
      'Esta lista é pública. Qualquer pessoa pode ver o nome, a descrição e as pessoas nela.';

  @override
  String get peopleListsPeopleLabel => 'Pessoas';

  @override
  String get peopleListsPeopleNone => 'Nenhuma pessoa adicionada';

  @override
  String get peopleListsSessionChanged =>
      'Sua conta ou seu acesso à lista mudou. Abra esta página novamente para continuar.';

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
          'Reconecte estas contas nas configurações de crosspost para continuar publicando: $platforms.',
      many:
          'Reconecte estas contas nas configurações de crosspost para continuar publicando: $platforms.',
      one:
          'Reconecte o $platforms nas configurações de crosspost para continuar publicando.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Tradução automática';

  @override
  String get ideasNeedIdeas => 'Precisa de ideias?';

  @override
  String get ideasHide => 'Ocultar ideias';

  @override
  String get ideasFromVideo => 'Do meu vídeo';

  @override
  String get ideasSurprise => 'Surpreenda-me';

  @override
  String get ideasPrepare => 'Preparar sugestões no dispositivo';

  @override
  String get ideasUnavailable =>
      'As ideias do vídeo não estão disponíveis agora. Tente Surpreenda-me.';

  @override
  String get ideasSourceVideo => 'Com base no seu vídeo';

  @override
  String get ideasSourceTranscript => 'Com base na sua transcrição';

  @override
  String get ideasSourcePremade => 'Um pouco de inspiração';

  @override
  String get ideasUseBoth => 'Usar ambos';

  @override
  String get ideasMore => 'Mais ideias';

  @override
  String get ideasGenerateTranscript => 'Gerar transcrição';

  @override
  String get ideasEditTranscript => 'Editar transcrição';

  @override
  String get ideasTranscript => 'Transcrição para ideias';

  @override
  String get ideasTranscriptionNotice =>
      'A transcrição usa o serviço da Divine, com alternativa no dispositivo. As sugestões de texto ficam no seu celular. Isso não adiciona legendas à publicação.';

  @override
  String get ideasApplied => 'Ideia adicionada. Dê o seu toque.';

  @override
  String get ideasUndo => 'Desfazer';

  @override
  String get ideasTitleOne => 'Um pequeno momento';

  @override
  String get ideasDescriptionOne => 'Deu vontade de compartilhar.';

  @override
  String get ideasTitleTwo => 'Lá vai';

  @override
  String get ideasDescriptionTwo => 'Compartilhando um pedacinho do meu dia.';

  @override
  String get ideasTitleThree => 'Para ver em loop';

  @override
  String get ideasDescriptionThree => 'Um momento que vale guardar.';

  @override
  String get ideasTitleFour => 'Eu que fiz';

  @override
  String get ideasDescriptionFour => 'Um pouquinho de mim.';

  @override
  String get ideasTitleFive => 'Sem grandes explicações';

  @override
  String get ideasDescriptionFive => 'Só queria compartilhar.';

  @override
  String get ideasTitleSix => 'Um pouco de hoje';

  @override
  String get ideasDescriptionSix => 'Vou deixar isso aqui.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salas, $displayCount mensagens não lidas',
      many: 'Salas, $displayCount mensagens não lidas',
      one: 'Salas, $displayCount mensagem não lida',
      zero: 'Salas, $displayCount mensagens não lidas',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Não lidas: $displayCount',
      many: 'Não lidas: $displayCount',
      one: 'Não lida: $displayCount',
      zero: 'Não lidas: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mensagens não lidas',
      many: '$displayCount mensagens não lidas',
      one: '$displayCount mensagem não lida',
      zero: '$displayCount mensagens não lidas',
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
      other: '$displayCount pessoas',
      many: '$displayCount pessoas',
      one: '$displayCount pessoa',
      zero: '$displayCount pessoas',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mensagens',
      many: '$displayCount mensagens',
      one: '$displayCount mensagem',
      zero: '$displayCount mensagens',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Últimas 24 h';

  @override
  String get messagesRoomLoading => 'Conferindo a atividade…';

  @override
  String get messagesRoomLoadFailed => 'Não foi possível carregar a atividade.';

  @override
  String get messagesRoomEmpty => 'Não há mensagens recentes. Dê um oi.';

  @override
  String get messagesDirect => 'Diretas';

  @override
  String get messagesRooms => 'Salas';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Salas ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Salas públicas de teste';

  @override
  String get messagesPublicTestDisclosure =>
      'Estas salas de teste são públicas. Qualquer pessoa com acesso pode ler suas mensagens.';

  @override
  String get messagesNoRooms => 'Ainda não há salas';

  @override
  String get messagesRoomConnectionError =>
      'Não foi possível acessar esta sala. Verifique sua conexão e tente novamente.';

  @override
  String get followedHashtagsTitle => 'Hashtags que você segue';

  @override
  String get manageHashtags => 'Gerenciar hashtags';

  @override
  String get followedHashtagsEmpty =>
      'Siga uma hashtag na página dela para encontrá-la aqui.';

  @override
  String get soundRequestAction => 'Solicitar este som';

  @override
  String get soundRequestTitle => 'Alguém quer usar seu som';

  @override
  String get soundRequestDescription =>
      'Permita a reutilização do som deste vídeo para que qualquer pessoa possa criar com ele.';

  @override
  String get soundRequestEnable => 'Permitir reutilização do som';

  @override
  String get soundRequestSent => 'Som solicitado';

  @override
  String get soundReadyTitle => 'O som que você pediu está pronto';

  @override
  String get soundReadyDescription =>
      'Use no seu próximo vídeo ou salve na sua biblioteca de sons.';

  @override
  String get soundReadyUse => 'Usar este som';

  @override
  String get soundReadySave => 'Salvar em Meus sons';

  @override
  String get soundRequestSaved => 'Salvo';

  @override
  String get inboxRequestsMarkAllReadShort => 'Marcar tudo como lido';

  @override
  String get inboxRequestsDismissed => 'Dispensadas';

  @override
  String get inboxRequestsDismissedEmpty => 'Nenhuma conversa dispensada';

  @override
  String get inboxRequestDismiss => 'Dispensar';

  @override
  String get inboxRequestRestore => 'Restaurar';

  @override
  String get inboxThreadMarkRead => 'Marcar como lida';

  @override
  String get inboxThreadMarkedRead => 'Marcado como lida';

  @override
  String get videoEditorLayoutLabel => 'Layout';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Organizar clipes em tela dividida';

  @override
  String get videoEditorMakeSquareLabel => 'Quadrado';

  @override
  String get videoEditorMakeVerticalLabel => 'Vertical';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Deixar o vídeo quadrado';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Deixar o vídeo vertical';

  @override
  String get videoEditorMadeSquareAnnouncement => 'O vídeo agora é quadrado';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'O vídeo agora é vertical';

  @override
  String get videoEditorLayoutTitle => 'Layout';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Fechar layout';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Inserir layout';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Lado a lado';

  @override
  String get videoEditorLayoutPresetStacked => 'Empilhados';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Três linhas';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Um sobre dois';

  @override
  String get videoEditorLayoutPresetGrid => 'Grade de quatro';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Três lado a lado';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Dois sobre um';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Um ao lado de dois';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Dois ao lado de um';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Um sobre três';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Imagem na imagem, no canto superior esquerdo';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Imagem na imagem, no canto superior direito';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Imagem na imagem, no canto inferior esquerdo';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Imagem na imagem, no canto inferior direito';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Lado a lado na diagonal';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Empilhados na diagonal';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Três linhas na diagonal';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Quatro lado a lado';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Quatro linhas';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Três sobre um';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Um ao lado de três';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Três ao lado de um';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Janela redonda, no canto superior esquerdo';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Janela redonda, no canto superior direito';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Janela redonda, no canto inferior esquerdo';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Janela redonda, no canto inferior direito';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Duas janelas redondas';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Três janelas redondas';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Célula $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Célula $number, vazia';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel =>
      'Substituir o clipe da célula';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Remover o clipe da célula';

  @override
  String get videoEditorLayoutGapLabel => 'Espaçamento';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Cor da borda';

  @override
  String get videoEditorLayoutApplying => 'Organizando seu layout…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Etapa $step de $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Não foi possível inserir o layout. Tente de novo.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Alguns clipes não couberam: todas as células estão cheias.';

  @override
  String userRowPosted(String time) {
    return 'Publicado $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Sair do grupo';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Membros do grupo';

  @override
  String get inboxRenameGroup => 'Renomear grupo';

  @override
  String get inboxGroupNameLabel => 'Nome do grupo';

  @override
  String get inboxRenameGroupSave => 'Salvar';

  @override
  String get inboxRenameGroupFailed =>
      'Não foi possível renomear o grupo. Tente de novo.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Você renomeou o grupo para “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender renomeou o grupo para “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'O grupo agora se chama “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Sair do grupo?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Ele some da sua caixa de entrada, e novas mensagens não vão trazê-lo de volta. Escreva no grupo de novo para voltar. Ninguém mais é avisado.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Sair';

  @override
  String get inboxLeftGroup => 'Você saiu do grupo';

  @override
  String get listPrivateConversionTooLarge =>
      'Esta lista é grande demais para se tornar privada. Remova alguns vídeos primeiro. Suas alterações continuam aqui e ainda não foram salvas.';

  @override
  String get listsDiscoveryLoadingLabel => 'Carregando listas';

  @override
  String get listsDiscoveryEmpty =>
      'Nenhuma lista deu as caras desta vez. Puxe para atualizar.';

  @override
  String get listSearchPeopleUnavailable =>
      'As listas de pessoas estão indisponíveis no momento.';

  @override
  String get listSearchVideosUnavailable =>
      'As listas de vídeos estão indisponíveis no momento.';

  @override
  String get authAccountCleanupFailed =>
      'Não foi possível limpar os dados da conta anterior. Tente novamente.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Pesquisar pessoas';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Remover $name da lista';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Não foi possível atualizar a lista. Tente de novo.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Adicionar $name à lista';
  }

  @override
  String get listMakePublicLabel => 'Tornar pública';

  @override
  String get listMakePublicSubtitle => 'Deixe outras pessoas verem esta lista';

  @override
  String get listVideoNotAdded =>
      'Sua lista foi criada, mas este vídeo não foi adicionado.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Tornar esta lista privada também remove seus colaboradores.';

  @override
  String get listVideoPendingSync =>
      'Sua lista e seu vídeo estão salvos aqui. O vídeo está aguardando a sincronização.';

  @override
  String get listRetrySync => 'Sincronizar agora';

  @override
  String get listRelayBlocked =>
      'O relay recusou essa alteração. Suas edições estão salvas neste dispositivo.';

  @override
  String get listConflictNotice =>
      'Esta lista mudou em outro lugar. Suas alterações locais continuam salvas aqui.';

  @override
  String get listUseLatestVersion => 'Usar a lista sincronizada mais recente';

  @override
  String get listDiscardDraftConfirmation =>
      'Isso descarta suas alterações locais e as substitui pela lista sincronizada mais recente.';

  @override
  String get listDiscardLocalEdits => 'Descartar alterações locais';

  @override
  String get listPermissionsUnconfirmed =>
      'Não foi possível confirmar esta alteração. Tente novamente.';

  @override
  String get listRecoveryPending =>
      'Esta lista tem alterações aguardando sincronização.';

  @override
  String get listPermissionsRecoveryPending =>
      'Sua alteração foi aceita. Toque em Sincronizar agora para terminar de salvá-la. A edição está pausada até lá.';

  @override
  String get listRecoveryReadOnly =>
      'Algumas alterações salvas nas listas de vídeos precisam ser recuperadas. Você pode ver as listas de vídeos, mas a edição está pausada.';

  @override
  String get listAddToLists => 'Adicionar às listas';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'A exclusão da sua conta está em andamento, mas não conseguimos concluir a saída. Tente de novo.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Sua conta Divine foi excluída, mas sua sessão ainda está aberta neste dispositivo. Tente de novo.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loop suavizado';

  @override
  String get videoEditorLoopRepairProgress => 'Alinhando seu loop…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loop suavizado. $seconds s removidos.';
  }

  @override
  String get notificationFromDivine => 'Da Divine';

  @override
  String get announcementUnavailable =>
      'Este anúncio não está mais disponível.';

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
  String get creatorHighlightLabel => 'Seu destaque do dia';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Vídeos que você criou hoje: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Dias de criação nesta semana: $count. Continue assim.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visualizações totais até agora dos vídeos que você publicou nesta semana: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'O mais assistido entre os vídeos que você publicou nesta semana';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Visualizações até agora: $countString, e contando.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Curtidas até agora nos vídeos que você publicou nesta semana: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Comentários até agora nos vídeos que você publicou nesta semana: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Veja suas estatísticas';

  @override
  String get creatorHighlightInvite => 'Chame sua galera';

  @override
  String get inviteFriendsTitle => 'Chame sua galera';

  @override
  String get inviteFriendsMessageLabel => 'Sua mensagem';

  @override
  String get inviteFriendsDefaultMessage =>
      'Lembra do Vine? Voltou e proibiram a IA!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Seu link é adicionado no final: $url';
  }

  @override
  String get inviteFriendsShare => 'Compartilhar';

  @override
  String get inviteFriendsShareFailed =>
      'Não foi possível abrir o compartilhamento. Tente de novo.';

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
      'Bora fazer um vídeo juntos! Abra o Divine, entre na minha sala e filme a sua parte.';

  @override
  String get collabRoomJoinDmBody =>
      'Tô dentro! Não vejo a hora de filmar a minha parte.';

  @override
  String get collabRoomDeclineDmBody => 'Dessa vez não dá. Divirtam-se!';

  @override
  String get collabRoomLeaveDmBody => 'Saí da nossa sala de vídeo.';

  @override
  String get collabRoomStartedDmBody =>
      'Estamos filmando! Abra o Divine e filme a sua parte.';

  @override
  String get collabRoomPostedDmBody =>
      'Nosso vídeo está no ar! Valeu por fazer parte.';

  @override
  String get collabRoomCancelledDmBody => 'Cancelei a nossa sala de vídeo.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Nossa sala de vídeo mudou. Abra o Divine para ver as novidades.';

  @override
  String get collabRoomCameraMode => 'Juntos';

  @override
  String get collabRoomTitle => 'Façam juntos';

  @override
  String get collabRoomMissing => 'Essa sala não existe mais.';

  @override
  String get collabRoomYou => 'Você';

  @override
  String get collabRoomHost => 'Anfitrião';

  @override
  String get collabRoomStatusInvited => 'Convidado';

  @override
  String get collabRoomStatusJoined => 'Dentro';

  @override
  String get collabRoomStatusPartIn => 'Parte enviada';

  @override
  String get collabRoomStatusDeclined => 'Não pode';

  @override
  String get collabRoomStatusLeft => 'Saiu';

  @override
  String get collabRoomStatusRemoved => 'Fora dessa';

  @override
  String get collabRoomPickLayout => 'Escolha um layout';

  @override
  String get collabRoomStartButton => 'Começar a filmar';

  @override
  String get collabRoomStartHint =>
      'Comece assim que alguém entrar. Quem não tiver entrado até lá fica de fora dessa vez.';

  @override
  String get collabRoomWaitingForHost =>
      'Esperando quem organiza começar a filmar.';

  @override
  String get collabRoomJoinButton => 'Entrar';

  @override
  String get collabRoomLeaveButton => 'Sair da sala';

  @override
  String get collabRoomFilmPartButton => 'Filmar minha parte';

  @override
  String get collabRoomRefilmPartButton => 'Filmar de novo';

  @override
  String get collabRoomFilmHint =>
      'Cada pessoa filma a própria parte. Ela é cortada no formato da sua célula.';

  @override
  String get collabRoomComposeButton => 'Juntar tudo';

  @override
  String get collabRoomComposeWaiting => 'Esperando a parte de todo mundo.';

  @override
  String get collabRoomSoundHint => 'Toque numa parte para usar o som dela.';

  @override
  String get collabRoomSoundSemanticLabel => 'Usar o som desta parte';

  @override
  String get collabRoomRemoveMember => 'Remover';

  @override
  String get collabRoomCancelButton => 'Cancelar';

  @override
  String get collabRoomCancelConfirmTitle => 'Cancelar este vídeo?';

  @override
  String get collabRoomCancelConfirmBody => 'A sala fecha para todo mundo.';

  @override
  String get collabRoomPickNewLayout =>
      'Alguém saiu. Escolha um layout para quem ficou.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Alguém entrou. Escolha um layout para todo mundo.';

  @override
  String get collabRoomComposing => 'Juntando tudo…';

  @override
  String get collabRoomComposeFailed =>
      'Não foi possível juntar o vídeo. Tente de novo.';

  @override
  String get collabRoomPosted => 'Este vídeo está no ar. Mandaram bem, galera!';

  @override
  String get collabRoomCancelled => 'Esta sala foi cancelada.';

  @override
  String get collabRoomActionFailed =>
      'Não deu certo. Confira sua conexão e tente de novo.';

  @override
  String get collabRoomRemovedYou => 'Você não está nessa.';

  @override
  String get collabRoomDeclinedYou => 'Você recusou essa.';

  @override
  String get collabRoomPartSent =>
      'Sua parte chegou. Quem organiza junta tudo.';

  @override
  String get collabRoomPartTitle => 'Sua parte';

  @override
  String get collabRoomPartRendering => 'Preparando sua parte…';

  @override
  String get collabRoomPartRenderFailed =>
      'Não foi possível preparar sua parte.';

  @override
  String get collabRoomPartSendButton => 'Enviar minha parte';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Enviando sua parte… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Enviada. Pronta para mandar.';

  @override
  String get collabRoomInviteAgain => 'Convidar de novo';

  @override
  String get collabRoomLeaveConfirmTitle => 'Sair desta sala?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Só o anfitrião pode te convidar de volta.';

  @override
  String get collabRoomPartSendFailed =>
      'Não foi possível enviar sua parte. Tente de novo.';

  @override
  String get collabRoomLobbyTitle => 'Façam um vídeo juntos';

  @override
  String get collabRoomLobbyBody =>
      'Convide até 3 amigos. Cada pessoa filma a própria parte, e tudo vira um vídeo em tela dividida.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Você e até 3 pessoas. Um vídeo em tela dividida.';

  @override
  String get collabRoomLobbyInvite => 'Convidar amigos';

  @override
  String get collabRoomInvitePickerTitle => 'Quem tá dentro?';

  @override
  String get collabRoomTileHosting => 'Sua sala';

  @override
  String get collabRoomTileGuest => 'Sala de um amigo';

  @override
  String collabRoomTileOwner(String name) {
    return 'Sala de $name';
  }

  @override
  String get collabRoomTileInvited => 'Você tem um convite';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Filmando as partes · $done de $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Esperando o pessoal entrar';

  @override
  String get collabRoomPhaseReady => 'Tudo pronto para filmar';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Esperando quem organiza começar a filmar';

  @override
  String get collabRoomCreateFailed =>
      'Não foi possível enviar os convites. Tente de novo.';

  @override
  String get collabRoomInviteCardTitle => 'Bora fazer um vídeo juntos';

  @override
  String get collabRoomInviteCardBody =>
      'Entre na sala, e cada pessoa filma a própria parte.';

  @override
  String get collabRoomOpenButton => 'Abrir sala';

  @override
  String get collabRoomCallMute => 'Silenciar';

  @override
  String get collabRoomCallUnmute => 'Ativar som';

  @override
  String get collabRoomCallCameraOn => 'Ligar câmera';

  @override
  String get collabRoomCallCameraOff => 'Desligar câmera';

  @override
  String get collabRoomCallConnecting => 'Conectando sua chamada…';

  @override
  String get collabRoomCallFailed =>
      'Não foi possível iniciar a chamada. Confira se o Divine pode usar seu microfone.';

  @override
  String get collabRoomCallUnreachable =>
      'Não foi possível conectar com os outros. Confira sua conexão e tente de novo.';

  @override
  String get collabRoomCallJoin => 'Entrar na chamada';

  @override
  String get collabRoomCallCameraFailed => 'Não foi possível ligar sua câmera.';

  @override
  String get collabRoomCallMuted => 'Silenciado';

  @override
  String get collabRoomSwapSeatHint =>
      'Toque em dois lugares do layout para trocá-los.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Trocar este lugar';

  @override
  String get collabRoomArrangementSideBySide => 'Lado a lado';

  @override
  String get collabRoomArrangementSeries => 'Uma depois da outra';

  @override
  String get collabRoomPartLengthLabel => 'Cada parte';

  @override
  String get collabRoomSwapOrderHint =>
      'Toque em duas partes para trocar a ordem.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Cada pessoa filma a própria parte, de até ${seconds}s. As partes passam uma depois da outra.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Todas as partes chegaram. Junte tudo!';

  @override
  String get badgeDiscoveryTitle => 'Emblemas aproximam pessoas';

  @override
  String get badgeDiscoveryBody =>
      'Qualquer pessoa pode criar e conceder emblemas. Você escolhe quais aparecem no seu perfil. Explore um emblema para conhecer sua comunidade e seguir as pessoas dela.';

  @override
  String get badgeDiscoveryMyBadges => 'Meus emblemas';

  @override
  String get badgeDiscoveryEmpty =>
      'Nenhuma comunidade encontrada ainda. Puxe para baixo para tentar de novo.';

  @override
  String get badgeCommunityFollowHint =>
      'Adiciona vídeos da comunidade ao seu feed Seguindo. Siga as pessoas individualmente.';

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
    return 'Saiba mais em $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Vídeos de $badgeName';
  }

  @override
  String get menuBarEdit => 'Editar';

  @override
  String get menuBarUndo => 'Desfazer';

  @override
  String get menuBarRedo => 'Refazer';

  @override
  String get menuBarCut => 'Recortar';

  @override
  String get menuBarCopy => 'Copiar';

  @override
  String get menuBarPaste => 'Colar';

  @override
  String get menuBarSelectAll => 'Selecionar Tudo';

  @override
  String get menuBarView => 'Visualizar';

  @override
  String get menuBarVideo => 'Vídeo';

  @override
  String get menuBarPreviousVideo => 'Vídeo Anterior';

  @override
  String get menuBarNextVideo => 'Próximo Vídeo';

  @override
  String get menuBarPlayPause => 'Reproduzir/Pausar';

  @override
  String get menuBarMute => 'Silenciar';

  @override
  String get menuBarUnmute => 'Ativar Som';

  @override
  String get menuBarWindow => 'Janela';

  @override
  String get menuBarHelp => 'Ajuda';

  @override
  String get emailConfirmationTitle => 'Confirme seu e-mail';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Enviamos um link para $email. Toque nele para desbloquear as mensagens e garantir que você sempre consiga voltar para sua conta.';
  }

  @override
  String get emailConfirmationResendButton => 'Reenviar e-mail';

  @override
  String emailConfirmationNotice(String email) {
    return 'Pronto, você entrou! Abra $email para confirmar sua conta.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Confirmação solicitada. Confira sua caixa de entrada.';

  @override
  String get emailConfirmationResendFailed =>
      'Não deu para enviar. Tente de novo daqui a pouco.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Confirme seu e-mail para começar a mandar mensagens';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Toque no link que enviamos para $email. Aí as mensagens são todas suas.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Procure o link de confirmação na sua caixa de entrada.';

  @override
  String get emailConfirmationDone =>
      'E-mail confirmado. Mensagens desbloqueadas.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-mail confirmado.';

  @override
  String get emailConfirmationAddEmailTitle => 'Adicione um e-mail';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Sua conta está sem e-mail no momento. Adicione um para sempre conseguir voltar.';

  @override
  String get emailConfirmationAddEmailButton => 'Adicionar e-mail';

  @override
  String get emailConfirmationSendBlocked =>
      'Confirme seu e-mail para mandar mensagens.';

  @override
  String get emailConfirmationCapReached =>
      'Esse é o limite por hora para contas novas. Confirme seu e-mail para liberar.';

  @override
  String get findPeopleTitle => 'Encontrar pessoas';

  @override
  String get findPeopleDescription =>
      'Siga criadores ativos e arquivos restaurados do Vine.';

  @override
  String get findPeopleSuggested => 'Sugestão para você';

  @override
  String get findPeopleArchive => 'Arquivo restaurado do Vine';

  @override
  String get findPeopleEmpty =>
      'Não há mais sugestões por enquanto. Tente procurar alguém.';

  @override
  String get findPeopleDismiss => 'Dispensar sugestão';

  @override
  String get findPeopleLoadMore => 'Carregar mais';

  @override
  String get findPeopleContinueWatching => 'Continuar assistindo';

  @override
  String get settingsSearchHint => 'Buscar nas configurações';

  @override
  String get settingsSearchNoResults =>
      'Nenhuma configuração encontrada. Tente outra palavra.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'tamanho da fonte letra zoom aumentar diminuir letras maiores menores acessibilidade';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema modo escuro modo claro cores';

  @override
  String get libraryBackupTitle => 'Backup da biblioteca';

  @override
  String get settingsStorageBackupDescription =>
      'Leve seus clipes e rascunhos para outro dispositivo. As credenciais de conteúdo vão junto.';

  @override
  String get settingsStorageBackupButton => 'Fazer backup ou restaurar';

  @override
  String get libraryBackupIntro =>
      'Salve seus clipes e rascunhos em um único arquivo e restaure-o em outro dispositivo. As credenciais de conteúdo continuam com seus clipes.';

  @override
  String get libraryBackupEncryptionNote =>
      'O arquivo é criptografado. Só a sua conta consegue abri-lo.';

  @override
  String get libraryBackupBackUpButton => 'Fazer backup da biblioteca';

  @override
  String get libraryBackupRestoreButton => 'Restaurar de um backup';

  @override
  String get libraryBackupPreparing => 'Preparando sua biblioteca…';

  @override
  String get libraryBackupWriting => 'Salvando o backup…';

  @override
  String get libraryBackupReading => 'Abrindo o backup…';

  @override
  String get libraryBackupRestoring => 'Restaurando a biblioteca…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Deixe o Divine aberto até terminar.';

  @override
  String get libraryBackupSavedTitle => 'Backup salvo';

  @override
  String get libraryBackupRestoredTitle => 'Biblioteca restaurada';

  @override
  String get libraryBackupSizeLabel => 'Tamanho';

  @override
  String get libraryBackupLeftOutTitle => 'Alguns clipes ficam de fora';

  @override
  String get libraryBackupLeftOutIntro =>
      'Um backup só guarda clipes com credenciais de conteúdo e rascunhos em que todos os clipes as têm, para que tudo o que ele restaura continue provando que foi gravado com o Divine. Estes não podem entrar:';

  @override
  String get libraryBackupLeftOutLabel => 'Clipes deixados de fora';

  @override
  String get libraryBackupBackUpRestButton => 'Fazer backup do resto';

  @override
  String get libraryBackupNothingLeft => 'Nada pode entrar em um backup ainda.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'O arquivo de vídeo dele não está mais neste dispositivo.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Não foi possível adicionar as credenciais de conteúdo dele agora, talvez porque você está offline. Faça o backup de novo mais tarde para incluí-lo.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Esta versão do Divine não consegue adicionar credenciais de conteúdo.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Clipes em stop motion são feitos de fotos, que não podem ter credenciais de conteúdo.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Ele não tem credenciais de conteúdo, e o Divine não consegue adicioná-las depois.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'As credenciais de conteúdo dele não confirmam que foi gravado com o Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Rascunhos deixados de fora';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Um dos clipes dele não está mais neste dispositivo.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Não foi possível adicionar agora as credenciais de conteúdo de um dos clipes dele, talvez porque você está offline. Faça o backup de novo mais tarde para incluí-lo.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Um dos clipes dele não tem credenciais de conteúdo, e o Divine não consegue adicioná-las depois.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'As credenciais de conteúdo de um dos clipes dele não confirmam que foi gravado com o Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Já estão neste dispositivo';

  @override
  String get libraryBackupUnreadableLabel => 'Ignorados, não puderam ser lidos';

  @override
  String get libraryBackupUnprovenLabel =>
      'Ignorados, sem credenciais de conteúdo válidas';

  @override
  String get libraryBackupDoneButton => 'Concluído';

  @override
  String get libraryBackupUnavailable =>
      'Sua conta ainda não está pronta. Tente de novo daqui a pouco.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Ainda não há nada para fazer backup.';

  @override
  String get libraryBackupSignerFailed =>
      'Não foi possível acessar a chave da sua conta. Confira sua conexão e tente de novo.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Não foi possível verificar as credenciais de conteúdo. Conecte-se à internet e tente de novo.';

  @override
  String get libraryBackupWrongAccount =>
      'Este backup é de outra conta. Entre com essa conta para restaurá-lo.';

  @override
  String get libraryBackupNotABackup =>
      'Este arquivo não é um backup do Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Este backup é de uma versão mais nova do Divine. Atualize o app e tente de novo.';

  @override
  String get libraryBackupDamaged =>
      'Este backup está danificado. Nada foi restaurado.';

  @override
  String get libraryBackupStorageFailed =>
      'Não foi possível ler ou gravar o arquivo. Confira se há espaço suficiente e tente de novo.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'As configurações de conteúdo NSFW são gerenciadas em divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Este vídeo tem restrição de idade. Gerencie as configurações de conteúdo adulto em divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' O Divine não tolera conteúdo impróprio nem usuários abusivos.';

  @override
  String get cameraTipsOpenLabel => 'Dicas de 6 segundos';

  @override
  String get cameraTipsSheetTitle => 'Dicas de 6 segundos';

  @override
  String get cameraTipsAttribution => 'Tutoriais por @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Para esta ferramenta';

  @override
  String get cameraTipsMoreSection => 'Mais dicas de 6 segundos';

  @override
  String get cameraTipsAllSection => 'Assista aos tutoriais de 6 segundos';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Não foi possível carregar os tutoriais';

  @override
  String get cameraTipsLoadErrorRetry => 'Tentar novamente';

  @override
  String get cameraTipsEmptyMessage =>
      'Volte em breve para novos tutoriais de 6 segundos de @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Reproduzir tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'Pausar tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Fechar player do tutorial';

  @override
  String get cameraTipsFullscreenLabel => 'Ver tutorial em tela cheia';

  @override
  String get cameraTipsExitFullscreenLabel => 'Sair da tela cheia';

  @override
  String get cameraTipsLoadingLabel => 'Carregando tutoriais';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Música: $work de $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Criador';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author no $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licença';

  @override
  String get cameraTipsCreditEdited => 'Editada para este tutorial';

  @override
  String get cameraTipsVideoUnavailable => 'Prévia indisponível no momento';

  @override
  String get cameraTipsQuickTipCapture =>
      'Toque ou segure o botão para gravar clipes de até 6 segundos e depois ajuste no editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Toque no botão para capturar um quadro por vez e montar uma animação em loop.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Convide amigos para gravar juntos um loop de 6 segundos em tela dividida.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Toque e segure em qualquer lugar da prévia quadrada para gravar loops instantâneos de 6 segundos.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Todo vídeo no Divine é gravado no app para manter o feed feito por pessoas.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Corte clipes, adicione sons, desenhe ou coloque figurinhas — seu rascunho fica salvo enquanto você explora.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Estilize textos sobrepostos e arraste para qualquer ponto do quadro.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Desenhe direto no vídeo, destaque momentos ou cubra áreas que quiser esconder.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Adicione menções, desafios ou figurinhas de resposta para que outros entrem no seu loop.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Combine música, sons personalizados ou narração e sincronize com seus clipes.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Organize clipes em tela dividida ou destaque clipes como camadas flutuantes.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Combine efeitos visuais, filtros ou ajustes de cor para dar seu estilo ao loop.';

  @override
  String get videoRecorderShutterHintCapture => 'Toque ou segure para filmar';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Toque para capturar um quadro';

  @override
  String get videoRecorderShutterHintClassic =>
      'Toque e segure em qualquer lugar para filmar';

  @override
  String get walletTitle => 'Carteira';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu e Zaps';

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
      'A carteira não está disponível para esta conta.';

  @override
  String get walletApprovalNeededTitle => 'Aprovar configuração da carteira';

  @override
  String get walletApprovalNeededBody =>
      'Seu assinador precisa de permissão para configurar sua carteira Cashu.';

  @override
  String get walletApprovalNeededAction => 'Tentar novamente';

  @override
  String get walletPendingRecoveryNotice =>
      'Verificando um pagamento anterior em segundo plano. Atualize se seu saldo parecer incompleto.';

  @override
  String get walletRefreshTooltip => 'Atualizar carteira';

  @override
  String get walletDepositAction => 'Depositar';

  @override
  String get walletWithdrawAction => 'Sacar';

  @override
  String get walletReceiveTokenAction => 'Receber token';

  @override
  String get walletSendTokenAction => 'Enviar token';

  @override
  String get walletDepositTitle => 'Depositar via Lightning';

  @override
  String get walletAmountSatsLabel => 'Valor (sats)';

  @override
  String get walletCreateInvoiceAction => 'Criar fatura';

  @override
  String get walletInvoiceReadyTitle => 'Fatura Lightning';

  @override
  String get walletCopyInvoiceAction => 'Copiar fatura';

  @override
  String get walletInvoiceCopied =>
      'Fatura copiada para a área de transferência';

  @override
  String get walletCheckPaymentAction => 'Verificar pagamento';

  @override
  String get walletDismissAction => 'Fechar';

  @override
  String get walletWithdrawTitle => 'Pagar fatura Lightning';

  @override
  String get walletInvoiceInputLabel => 'Fatura BOLT11';

  @override
  String get walletPayInvoiceAction => 'Pagar fatura';

  @override
  String get walletReceiveTokenTitle => 'Resgatar token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Resgatar';

  @override
  String get walletSendTokenTitle => 'Criar token Cashu';

  @override
  String get walletExportTokenAction => 'Criar token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu pronto';

  @override
  String get walletCopyTokenAction => 'Copiar token';

  @override
  String get walletTokenCopied => 'Token copiado para a área de transferência';

  @override
  String get walletLightningAddressCopied => 'Endereço Lightning copiado';

  @override
  String get walletMintsSectionTitle => 'Mints';

  @override
  String get walletNoMintsConfigured => 'Nenhum mint configurado ainda.';

  @override
  String get walletAddMintAction => 'Adicionar mint';

  @override
  String get walletAddMintTitle => 'Adicionar mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL do mint';

  @override
  String get walletHistorySectionTitle => 'Atividade recente';

  @override
  String get walletHistoryEmpty => 'Nenhuma atividade na carteira ainda.';

  @override
  String get walletHistoryReceived => 'Recebido';

  @override
  String get walletHistorySent => 'Enviado';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats adicionados à sua carteira',
      many: '$count sats adicionados à sua carteira',
      one: '$count sat adicionado à sua carteira',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Fatura ainda não paga. Pague a fatura e verifique novamente.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats resgatados',
      many: '$count sats resgatados',
      one: '$count sat resgatado',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Token de $count sats criado',
      many: 'Token de $count sats criado',
      one: 'Token de $count sat criado',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats pagos',
      many: '$count sats pagos',
      one: '$count sat pago',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'O pagamento aguarda confirmação.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'O status do pagamento é incerto — os fundos podem ainda estar em trânsito. Atualize sua carteira antes de tentar novamente.';

  @override
  String get walletFeedbackMintAdded => 'Mint adicionado';

  @override
  String get walletPaymentInsufficientBalance =>
      'Não há sats suficientes para cobrir o valor e as taxas.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Esta pessoa não pode receber Zaps.';

  @override
  String get walletGenericError => 'A operação da carteira falhou';

  @override
  String get walletNotReadyError =>
      'A carteira ainda não está pronta. Abra Carteira em Configurações para concluir.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Enviar Zap para $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Enviar um Zap';

  @override
  String get zapCustomAmountLabel => 'Valor personalizado (sats)';

  @override
  String get zapCommentLabel => 'Nota (pode ser pública)';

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
      'Saldo insuficiente. Deposite sats via Lightning para continuar.';

  @override
  String get zapAddSatsAction => 'Adicionar sats via Lightning';

  @override
  String get zapSendingLabel => 'Enviando Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zap de $count sats enviado',
      many: 'Zap de $count sats enviado',
      one: 'Zap de $count sat enviado',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap aguardando confirmação';

  @override
  String get zapUncertainTitle => 'Status do Zap incerto';

  @override
  String get zapUncertainBody =>
      'Este pagamento pode ainda estar em trânsito. Não tente novamente sem verificar — atualize sua carteira primeiro.';

  @override
  String get zapFailedTitle => 'Falha ao enviar Zap';

  @override
  String get zapDoneAction => 'Concluir';

  @override
  String get zapRetryAction => 'Tentar novamente';

  @override
  String get zapCancelAction => 'Cancelar';

  @override
  String get walletPaymentSendingDisabled =>
      'O envio de Zaps está desativado para esta conta.';

  @override
  String get walletPaymentInvalidInput =>
      'Verifique a fatura ou o token e tente novamente.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Mova primeiro os fundos da sua carteira';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Sua carteira ainda contém sats em ecash. Retire ou exporte seu saldo antes de excluir esta conta — chaves de assinatura excluídas não podem ser recuperadas.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Um pagamento da carteira ainda está sendo concluído em segundo plano. Abra sua carteira e atualize até terminar antes de excluir esta conta.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Você tem um token Cashu exportado que ainda não foi resgatado. Verifique o status ou recupere-o antes de excluir esta conta.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Existe um arquivo local de carteira neste dispositivo, mas não foi possível ler sua chave de criptografia. Verifique sua carteira antes de excluir esta conta.';

  @override
  String get walletOpenWalletAction => 'Abrir carteira';

  @override
  String get walletCustodyDisclosure =>
      'Os saldos de ecash ficam sob custódia do seu mint Cashu, não da Divine. A Divine não pode recuperar fundos se um mint fechar ou deixar de honrar tokens.';

  @override
  String get walletWithdrawOnlyNotice =>
      'O envio de Zaps e novos depósitos estão desativados para esta conta. Você ainda pode sacar ou exportar o saldo restante.';

  @override
  String get walletTakeBackTokenAction => 'Recuperar de volta';

  @override
  String get walletReviewPaymentAction => 'Revisar pagamento';

  @override
  String get walletReviewTokenAction => 'Revisar token';

  @override
  String get walletPreviewAmountLabel => 'Valor';

  @override
  String get walletWithdrawFeeReserveLabel => 'Reserva máxima de taxa';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Editar';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Este token é de um mint desconhecido ($mintHost). Resgate apenas tokens de mints em que você confia.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Você tem uma fatura de depósito Lightning ativa que ainda não expirou. Abra sua carteira e verifique o pagamento antes de excluir esta conta.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sua carteira ainda contém $count sats. Saque ou exporte seu saldo antes de excluir esta conta — chaves de assinatura excluídas não podem ser recuperadas.',
      many:
          'Sua carteira ainda contém $count sats. Saque ou exporte seu saldo antes de excluir esta conta — chaves de assinatura excluídas não podem ser recuperadas.',
      one:
          'Sua carteira ainda contém $count sat. Saque ou exporte seu saldo antes de excluir esta conta — chaves de assinatura excluídas não podem ser recuperadas.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Excluir mesmo assim';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Perder permanentemente os fundos da carteira?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Excluir esta conta apaga permanentemente suas chaves de assinatura. Qualquer saldo ecash restante ou pagamento pendente será perdido para sempre e não poderá ser recuperado pela Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Excluir esta conta apaga permanentemente suas chaves de assinatura. Seus $count sats restantes serão perdidos para sempre e não poderão ser recuperados pela Divine.',
      many:
          'Excluir esta conta apaga permanentemente suas chaves de assinatura. Seus $count sats restantes serão perdidos para sempre e não poderão ser recuperados pela Divine.',
      one:
          'Excluir esta conta apaga permanentemente suas chaves de assinatura. Seu $count sat restante será perdido para sempre e não poderá ser recuperado pela Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Excluir e perder fundos';

  @override
  String get yearInReviewTitle => '2026 em loop';

  @override
  String get yearInReviewUnavailable => 'Seu resumo não está disponível.';

  @override
  String yearInReviewThrough(String date) {
    return 'Até $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Mostrar minhas estatísticas';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Meu top $countString de vídeos por curtidas',
      many: 'Meu top $countString de vídeos por curtidas',
      one: 'Meu vídeo com mais curtidas',
      zero: 'Meu top $countString de vídeos por curtidas',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'A gente se vê no próximo loop.';

  @override
  String get yearInReviewPreview => 'Criar meu resumo';

  @override
  String get yearInReviewSharePost => 'Compartilhar publicação';

  @override
  String get yearInReviewPublicPost =>
      'Qualquer pessoa pode assistir a esta publicação e compartilhá-la.';

  @override
  String get yearInReviewPost => 'Publicar no Divine';

  @override
  String get yearInReviewCommunity => 'O ano do Divine em loops';

  @override
  String get yearInReviewPosts => 'Vídeos que publiquei';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Pessoas que assistiram desde $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Alguns vídeos estavam indisponíveis e ficaram fora do resumo.';

  @override
  String get watchHistoryTitle => 'Histórico';

  @override
  String get watchHistorySettingsSubtitle =>
      'Vídeos que você assistiu neste dispositivo';

  @override
  String get watchHistoryEmptyTitle => 'Nada assistido ainda';

  @override
  String get watchHistoryEmptyMessage =>
      'Os vídeos que você assiste aparecem aqui, para você encontrar de novo.';

  @override
  String get watchHistoryClearLabel => 'Limpar histórico';

  @override
  String get watchHistoryClearConfirmTitle => 'Limpar seu histórico?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Ele será apagado deste dispositivo e não dá para desfazer. Vídeos que você já viu podem voltar a aparecer nos seus feeds.';

  @override
  String get watchHistoryClearConfirmButton => 'Limpar';

  @override
  String get watchHistoryClearFailed =>
      'Não foi possível limpar seu histórico. Tente novamente.';

  @override
  String get desktopRailActivity => 'Atividade';

  @override
  String get desktopRailLibrary => 'Biblioteca';

  @override
  String get desktopRailCreate => 'Criar';

  @override
  String get desktopToggleAutoAdvance => 'Avanço automático';

  @override
  String get desktopToggleReactions => 'Reações';

  @override
  String get desktopAboutMadeWith => 'Feito com';

  @override
  String get desktopProvenanceVerified => 'Verificado';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Gravado com a câmera do Divine e assinado no aparelho.';

  @override
  String get desktopProvenanceHowWeVerify => 'Como verificamos';

  @override
  String get desktopMenuComment => 'Comentar';

  @override
  String get desktopCopyLink => 'Copiar link';

  @override
  String get desktopShareTitle => 'Compartilhar loop';

  @override
  String get desktopShareSendTo => 'Enviar para';

  @override
  String get desktopShareSaveToLibrary => 'Salvar na Biblioteca';

  @override
  String get desktopShareEscToClose => 'Esc para fechar';

  @override
  String get desktopCreatorLatestLoops => 'Loops mais recentes';

  @override
  String get desktopCreatorOpenProfile => 'Abrir perfil';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Seguido por $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Seguido por $first e $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Seguido por $first, $second e mais $count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Perfil confirmado';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Veja como este perfil foi confirmado';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Este perfil confirmou o controle das contas abaixo.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'O Divine Confirmation confirma o controle das contas vinculadas, não a identidade legal.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Abrir perfil do $platform para $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Contas vinculadas';
}
