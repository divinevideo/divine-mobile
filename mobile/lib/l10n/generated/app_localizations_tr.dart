// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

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
  String get homeNewCreator => 'Yeni içerik üreticisi';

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
    return 'Bu mesajı açmak için $account hesabına geçilsin mi?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Özel mesajlar';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Gönderenin adını veya mesaj içeriğini göstermeden bildirim gönder.';

  @override
  String get dmNotificationMessageUnavailable => 'Bu mesaj kullanılamıyor.';

  @override
  String get devOptionsClipRecovery => 'Klip kurtarma';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Başka bir hesap altında saklanan kayıtları ve artık hiçbir kaydın işaret etmediği video dosyalarını bulur.';

  @override
  String get devOptionsClipRecoveryScan => 'Tara';

  @override
  String get devOptionsClipRecoveryFailure => 'Klip kurtarma başarısız oldu';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return 'Şu anda görünen: $clips klip, $drafts taslak';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Diğer hesaplarda gizli';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '$clips klip, $drafts taslak';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Bu hesaba taşı';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Referans verilmeyen dosyalar: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Kitaplıkta yeniden oluştur';

  @override
  String get devOptionsClipRecoveryEmpty => 'Kurtarılacak bir şey yok';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return '$count klip kurtarıldı';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Kurtarma raporu kopyalandı';

  @override
  String get devOptionsStorageFootprint => 'Depolama kullanımı';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Uygulamanın yazdığı her klasör. Önbelleği temizlemek bunun yalnızca bir kısmını boşaltır.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Ölç';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Toplam: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Depolama raporu kopyalandı';

  @override
  String get devOptionsStorageFootprintFailure => 'Depolama ölçülemedi';

  @override
  String get feedTuningMoreLabel => 'Bunun gibi daha fazla';

  @override
  String get feedTuningLessLabel => 'Bunun gibi daha az';

  @override
  String get feedTuningUndo => 'Geri al';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Atıfta bulunulan videoyu aç';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsSecureAccount => 'Hesabını Güvenceye Al';

  @override
  String get settingsSessionExpired => 'Oturum Sona Erdi';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Tam erişimi geri almak için tekrar giriş yap';

  @override
  String get settingsAccountRestoreFailed => 'Hesap geri yüklenemedi';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Bu cihazda o hesabın kilidini açamadık. Yeniden giriş yapmak, şu an kullandığın hesaptan çıkmak demek.';

  @override
  String get settingsCreatorAnalytics => 'İçerik Üretici Analitikleri';

  @override
  String get settingsSupportCenter => 'Destek Merkezi';

  @override
  String get settingsNotifications => 'Bildirimler';

  @override
  String get settingsBlueskyPublishing => 'Bluesky Yayınlama';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Bluesky\'a çapraz paylaşımı yönet';

  @override
  String get settingsNostrSettings => 'Nostr Ayarları';

  @override
  String get settingsIntegratedApps => 'Entegre Uygulamalar';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Divine içinde çalışan onaylı üçüncü taraf uygulamalar';

  @override
  String get settingsExperimentalFeatures => 'Deneysel Özellikler';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Takılabilecek düzenlemeler—meraklıysan deneyebilirsin.';

  @override
  String get settingsLegal => 'Yasal';

  @override
  String get settingsIntegrationPermissions => 'Entegrasyon İzinleri';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Hatırlanan entegrasyon onaylarını gözden geçir ve iptal et';

  @override
  String settingsVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String get settingsVersionEmpty => 'Sürüm';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Geliştirici modu zaten etkin';

  @override
  String get settingsDeveloperModeEnabled =>
      'Geliştirici modu etkinleştirildi!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Geliştirici modunu etkinleştirmek için $count dokunuş daha';
  }

  @override
  String get settingsShareDivine => 'Divine\'ı arkadaşlarınla paylaş';

  @override
  String get settingsSwitchAccount => 'Hesap değiştir';

  @override
  String get settingsAddAnotherAccount => 'Başka hesap ekle';

  @override
  String get settingsAccountSwitchFailed =>
      'Hesaplar değiştirilemedi. Lütfen tekrar dene.';

  @override
  String get settingsUnsavedDraftsTitle => 'Kaydedilmemiş Taslaklar';

  @override
  String get settingsUploadInProgressTitle => 'Yükleme sürüyor';

  @override
  String settingsUploadInProgressMessage(int count) {
    return 'Hâlâ $count video yükleniyor. Hesap değiştirmek yüklemeyi durdurur — videoların bu hesapta taslak olarak kalır.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    return '$count kaydedilmemiş taslağınız var. Hesap değiştirmek taslağınızı saklayacaktır, ancak önce yayınlamak veya gözden geçirmek isteyebilirsiniz.';
  }

  @override
  String get settingsCancel => 'İptal';

  @override
  String get settingsSwitchAnyway => 'Yine de Değiştir';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'O hesabın oturumu doldu. Yeniden giriş yapmak, şu an kullandığın hesaptan çıkmak demek.';

  @override
  String get settingsAppVersionLabel => 'Uygulama sürümü';

  @override
  String get settingsAppLanguage => 'Uygulama Dili';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (cihaz varsayılanı)';
  }

  @override
  String get settingsAppLanguageTitle => 'Uygulama Dili';

  @override
  String get settingsAppLanguageDescription => 'Uygulama arayüzü için dili seç';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Cihaz dilini kullan';

  @override
  String get settingsGeneralTitle => 'Genel Ayarlar';

  @override
  String get settingsContentSafetyTitle => 'İçerik ve Güvenlik';

  @override
  String get settingsPrivacySubtitle =>
      'Hangi kullanım verilerini paylaştığını seç';

  @override
  String get privacySettingsAnalyticsSection => 'Analitik';

  @override
  String get privacySettingsShareUsage => 'Kullanım verilerini paylaş';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'İnsanların gerçekte neyi kullandığını görmemize yardımcı olur. Kapatırsan bu cihazda sırada bekleyen veriler silinir. Hataları düzeltebilmemiz için çökme raporları gönderilmeye devam eder.';

  @override
  String get privacySettingsSaveFailed =>
      'Bunu kaydedemedik. Kullanım verileri şimdilik kapalı kalıyor.';

  @override
  String get privacySettingsMessagesSection => 'Mesajlar';

  @override
  String get privacySettingsTypingIndicators => 'Yazıyor göstergeleri';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Biri sana yazarken gör. Bir güncelleme Divine\'ın bunu paylaşmasına izin verdiğinde, sen yazarken onlar da görecek.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Bunu kaydedemedik. Yazıyor göstergeleri olduğu gibi kalıyor.';

  @override
  String get generalSettingsSectionIntegrations => 'Entegrasyonlar';

  @override
  String get generalSettingsSectionViewing => 'İzleme';

  @override
  String get generalSettingsSectionCreating => 'Oluşturma';

  @override
  String get generalSettingsSectionApp => 'Uygulama';

  @override
  String get appearanceSettingsTitle => 'Görünüm';

  @override
  String get appearanceSettingsSubtitle =>
      'Divine\'ın bu cihazda nasıl görüneceğini seç';

  @override
  String get appearanceSettingsSystem => 'Sistem varsayılanı';

  @override
  String get appearanceSettingsLight => 'Açık';

  @override
  String get appearanceSettingsDark => 'Koyu';

  @override
  String get appearanceSettingsTextSize => 'Metin boyutu';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Cihazında ayarlı metin boyutunu izler';

  @override
  String get appearanceSettingsTextSizeSmall => 'Küçük';

  @override
  String get appearanceSettingsTextSizeMedium => 'Orta';

  @override
  String get appearanceSettingsTextSizeLarge => 'Büyük';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Çok büyük';

  @override
  String get generalSettingsClosedCaptions => 'Altyazılar';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Videolarda altyazı varsa göster';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Sadece kare videolar';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Akışları klasik kare formatta tut';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'döngü',
      one: 'döngü',
    );
    return 'toplam $compactCount $_temp0';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return 'toplam $compactCount';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Toplam döngü sayısını göster';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'İçerik üreticisinin tüm videolarındaki döngü sayısı';

  @override
  String get generalSettingsShowVideoLoops => 'Video döngülerini göster';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'İzlediğin videonun kaç kez döngüye girdiği';

  @override
  String get generalSettingsShowPublishedDate => 'Yayınlanma tarihini göster';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'İzlediğin videonun ne zaman yayınlandığı';

  @override
  String get contentPreferencesTitle => 'İçerik Tercihleri';

  @override
  String get contentPreferencesContentFilters => 'İçerik Filtreleri';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'İçerik uyarı filtrelerini yönet';

  @override
  String get contentPreferencesContentLanguage => 'İçerik Dili';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (cihaz varsayılanı)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'İzleyicilerin içeriği filtreleyebilmesi için videolarını bir dille etiketle.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Cihaz dilini kullan (varsayılan)';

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
  String get contentPreferencesAudioSharing => 'Sesimi yeniden kullanıma aç';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Etkinleştirildiğinde başkaları videolarındaki sesi kullanabilir';

  @override
  String get contentPreferencesMusicMode => 'Müzik modu';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Enstrümanları ezen gürültü temizlemesini kapatır. Müzik için daha iyi, sesler için daha ham.';

  @override
  String get contentPreferencesAccountLabels => 'Hesap Etiketleri';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'İçeriğini kendin etiketle';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Hesap İçerik Etiketleri';

  @override
  String get contentPreferencesClearAll => 'Tümünü Temizle';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Hesabın için geçerli olanların hepsini seç';

  @override
  String get contentPreferencesDoneNoLabels => 'Bitti (Etiket Yok)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Bitti ($count seçildi)';
  }

  @override
  String get contentFiltersAdultContent => 'Yetişkin içeriği';

  @override
  String get contentFiltersViolenceGore => 'ŞİDDET VE KAN';

  @override
  String get contentFiltersSubstances => 'Maddeler';

  @override
  String get contentFiltersOther => 'Diğer';

  @override
  String get contentFiltersShow => 'Göster';

  @override
  String get contentFiltersWarn => 'Uyar';

  @override
  String get contentFiltersFilterOut => 'Filtrele';

  @override
  String get contentFiltersShowDescription => 'Her zamanki gibi oynar';

  @override
  String get contentFiltersWarnDescription => 'Önce sana sorar';

  @override
  String get contentFiltersFilterOutDescription => 'Hiç görünmez';

  @override
  String get contentFiltersAgeGateTitle =>
      '18 yaşında veya daha büyük olduğunu doğrula';

  @override
  String get contentFiltersAgeGateBody => 'Bu, kilit işaretli filtreleri açar.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage bölümünü aç';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'Bu hesap kullanılamıyor';

  @override
  String get profileInvalidId => 'Geçersiz profil kimliği';

  @override
  String profileShareSubject(String displayName) {
    return 'Divine\'de $displayName';
  }

  @override
  String get profileShareFailed => 'Profil paylaşılamadı. Lütfen tekrar dene.';

  @override
  String get profileShowLessForYou =>
      'Senin için akışında bu hesaptan daha az göster';

  @override
  String get profileRestoreForYou =>
      'Senin için akışında bu hesabı eskisi gibi göster';

  @override
  String get profileCopyPublicKey => 'Açık anahtarı (npub) kopyala';

  @override
  String get profileGetEmbedCode => 'Gömme kodunu al';

  @override
  String get profilePublicKeyCopied => 'Açık anahtar panoya kopyalandı';

  @override
  String get profileEmbedCodeCopied => 'Gömme kodu panoya kopyalandı';

  @override
  String get profileMoreTooltip => 'Daha fazla';

  @override
  String get profileMoreSemanticLabel => 'Daha fazla seçenek';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Avatarı kapat';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Avatar önizlemesini kapat';

  @override
  String get profileFollowingLabel => 'Takip ediliyor';

  @override
  String get profileFollowLabel => 'Takip et';

  @override
  String get profileBlockedLabel => 'Engellendi';

  @override
  String get profileFollowersLabel => 'Takipçiler';

  @override
  String get profileFollowingStatLabel => 'Takip edilen';

  @override
  String get profileVideosLabel => 'Videolar';

  @override
  String get profileCollabsLabel => 'İşbirlikleri';

  @override
  String get profileLikedLabel => 'Beğenilenler';

  @override
  String get profileRepostsLabel => 'Yeniden Paylaşımlar';

  @override
  String get profileListsLabel => 'Listeler';

  @override
  String get profileCommentsLabel => 'Yorumlar';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count iş birlikçi daveti hâlâ gönderilmeyi bekliyor',
      one: '1 iş birlikçi daveti hâlâ gönderilmeyi bekliyor',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Daveti kuyrukta tuttuk. Buradan tekrar dene.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return '\"$title\" için. Buradan tekrar dene.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Tekrar dene';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Tekrar deneniyor';

  @override
  String get profileSaveFailedTitle => 'Profil değişikliklerin gönderilmedi';

  @override
  String get profileSaveFailedDetail =>
      'Onları sakladık. Şimdi göndermek için tekrar dene.';

  @override
  String get profileSaveRetryAction => 'Tekrar dene';

  @override
  String get profileSaveRetryingAction => 'Tekrar deneniyor';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays yanıt vermedi, bu yüzden profilinde daha yeni değişiklikler olup olmadığını kontrol edemiyoruz. Tekrar dene ya da o röleleri kaldır.',
      one:
          '$relays yanıt vermedi, bu yüzden profilinde daha yeni değişiklikler olup olmadığını kontrol edemiyoruz. Tekrar dene ya da o röleyi kaldır.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine\'ın rölesi yanıt vermedi, bu yüzden profilinde daha yeni değişiklikler olup olmadığını kontrol edemiyoruz. Birazdan tekrar dene.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'İş birlikçi davetini tekrar deneme şu anda kullanılamıyor.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count iş birlikçi daveti hâlâ gönderilmeyi bekliyor.',
      one: '1 iş birlikçi daveti hâlâ gönderilmeyi bekliyor.',
      zero: 'İş birlikçi davetleri gönderildi.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count iş birlikçi davet alamıyor.',
      one: '1 iş birlikçi davet alamıyor.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count kullanıcı';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '$displayName engellensin mi?';
  }

  @override
  String get profileBlockExplanation => 'Bir kullanıcıyı engellediğinde:';

  @override
  String get profileBlockBulletHidePosts =>
      'Gönderileri akışında görünmeyecek.';

  @override
  String get profileBlockBulletCantView =>
      'Profilini görüntüleyemeyecek, seni takip edemeyecek veya gönderilerini göremeyecek.';

  @override
  String get profileBlockBulletNoNotify =>
      'Bu değişiklik hakkında bilgilendirilmeyecek.';

  @override
  String get profileBlockBulletYouCanView =>
      'Onun profilini görüntülemeye devam edebileceksin.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '$displayName engelle';
  }

  @override
  String get profileCancelButton => 'İptal';

  @override
  String get profileLearnMore => 'Daha Fazla Bilgi';

  @override
  String profileUnblockTitle(String displayName) {
    return '$displayName engeli kaldırılsın mı?';
  }

  @override
  String get profileUnblockExplanation =>
      'Bu kullanıcının engelini kaldırdığında:';

  @override
  String get profileUnblockBulletShowPosts => 'Gönderileri akışında görünecek.';

  @override
  String get profileUnblockBulletCanView =>
      'Profilini görüntüleyebilecek, seni takip edebilecek ve gönderilerini görebilecek.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Bu değişiklik hakkında bilgilendirilmeyecek.';

  @override
  String get profileLearnMoreAt => 'Daha fazla bilgi: ';

  @override
  String get profileUnblockButton => 'Engeli kaldır';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayName takipten çık';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '$displayName engelle';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '$displayName engelini kaldır';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayName adlı kullanıcıyı bildir';
  }

  @override
  String get profileCardAwardBadge => 'Rozet ver';

  @override
  String get profileCardUnwatched => 'Henüz izlemediğin videolar';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayName adlı kullanıcıya rozet ver';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayName kişisini listeye ekle';
  }

  @override
  String get profileNoCollabsTitle => 'Henüz İşbirliği Yok';

  @override
  String get profileCollabsOwnEmpty =>
      'İşbirliği yaptığın videolar burada görünecek';

  @override
  String get profileCollabsOtherEmpty =>
      'İşbirliği yaptıkları videolar burada görünecek';

  @override
  String get profileErrorLoadingCollabs =>
      'İşbirliği videoları yüklenirken hata';

  @override
  String get profileNoSavedVideosTitle => 'Henüz kaydedilmiş bir şey yok';

  @override
  String get profileSavedOwnEmpty =>
      'Paylaşım menüsünden videoları yer imlerine ekle, burada görünsünler.';

  @override
  String get profileErrorLoadingSaved => 'Kaydedilen videolar yüklenirken hata';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Gizli yer imlerinin kilidini açamadık, bu yüzden bazıları eksik olabilir. Tekrar denemek için aşağı çek.';

  @override
  String get profileNoCommentsOwnTitle => 'Henüz Yorum Yok';

  @override
  String get profileNoCommentsOtherTitle => 'Yorum Yok';

  @override
  String get profileCommentsOwnEmpty =>
      'Yorumların ve yanıtların burada görünecek';

  @override
  String get profileCommentsOtherEmpty =>
      'Yorumları ve yanıtları burada görünecek';

  @override
  String get profileErrorLoadingComments => 'Yorumlar yüklenirken hata';

  @override
  String get profileVideoRepliesSection => 'Video Yanıtları';

  @override
  String get profileCommentsSection => 'Yorumlar';

  @override
  String get profileEditLabel => 'Düzenle';

  @override
  String get profileLibraryLabel => 'Kütüphane';

  @override
  String get profileNoLikedVideosTitle => 'Henüz Beğenilen Video Yok';

  @override
  String get profileLikedOwnEmpty => 'Beğendiğin videolar burada görünecek';

  @override
  String get profileLikedOtherEmpty => 'Beğendikleri videolar burada görünecek';

  @override
  String get profileErrorLoadingLiked => 'Beğenilen videolar yüklenirken hata';

  @override
  String get profileNoRepostsTitle => 'Henüz Yeniden Paylaşım Yok';

  @override
  String get profileRepostsOwnEmpty =>
      'Yeniden paylaştığın videolar burada görünecek';

  @override
  String get profileRepostsOtherEmpty =>
      'Yeniden paylaştıkları videolar burada görünecek';

  @override
  String get profileErrorLoadingReposts =>
      'Yeniden paylaşılan videolar yüklenirken hata';

  @override
  String get profileNoVideosTitle => 'Henüz Video Yok';

  @override
  String get profileVideoSearchLabel => 'Video ara';

  @override
  String get profileVideoSearchOwnTitle => 'Videolarında ara';

  @override
  String profileVideoSearchTitle(String name) {
    return '$name videolarında ara';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Başlığı, açıklaması veya hashtag\'leriyle istediğin videoyu bul.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'İlk videonu paylaş ki burada görelim';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Bu kullanıcı henüz video paylaşmadı';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Video küçük resmi $number';
  }

  @override
  String get profileVideoPinnedValue => 'Sabitlenmiş';

  @override
  String get profilePinSuccess => 'Profilinin en üstüne sabitlendi.';

  @override
  String get profileUnpinSuccess =>
      'Sabitleme kaldırıldı. Her zamanki yerine döndü.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'En fazla $count video sabitleyebilirsin. Yer açmak için birinin sabitlemesini kaldır.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Ağa ulaşılamadı. Bağlantını kontrol et ve tekrar dene.';

  @override
  String get profilePinFailed => 'Bu video sabitlenemedi. Tekrar dene.';

  @override
  String get profileUnpinFailed =>
      'Bu videonun sabitlemesi kaldırılamadı. Tekrar dene.';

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
  String get profileShowMore => 'Daha fazla göster';

  @override
  String get profileShowLess => 'Daha az göster';

  @override
  String get dmMessageDisplayLimitReached =>
      'Bu mesajın geri kalanı gösterilmiyor.';

  @override
  String get profileCompleteYourProfile => 'Profilini Tamamla';

  @override
  String get profileCompleteSubtitle =>
      'Başlamak için adını, biyografini ve resmini ekle';

  @override
  String get profilePleaseTryAgain => 'Lütfen tekrar dene';

  @override
  String get profileSecureYourAccount => 'Hesabını Güvenceye Al';

  @override
  String get profileSecureSubtitle =>
      'Hesabını her cihazdan kurtarmak için e-posta ve parola ekle';

  @override
  String get profileRetryButton => 'Tekrar Dene';

  @override
  String get profileSessionExpired => 'Oturum Sona Erdi';

  @override
  String get profileSignInToRestore =>
      'Tam erişimi geri almak için tekrar giriş yap';

  @override
  String get profileSignInButton => 'Giriş yap';

  @override
  String get profileMaybeLaterLabel => 'Belki Sonra';

  @override
  String get profileSecurePrimaryButton => 'E-posta ve Şifre Ekle';

  @override
  String get profileCompletePrimaryButton => 'Profilini Güncelle';

  @override
  String get profileLoopsLabel => 'Loop\'lar';

  @override
  String get profileLikesLabel => 'Beğeniler';

  @override
  String get profileMyLibraryLabel => 'Kütüphanem';

  @override
  String get profileMessageLabel => 'Mesaj';

  @override
  String get profileShareLabel => 'Profili paylaş';

  @override
  String get profileDeletedAccountName => 'Silinmiş hesap';

  @override
  String get inboxActionReportVanishedAccount => 'Bu hesabı bildir';

  @override
  String get inboxActionBlockVanishedAccount => 'Bu hesabı engelle';

  @override
  String get inboxActionUnblockVanishedAccount => 'Bu hesabın engelini kaldır';

  @override
  String get inboxBlockedVanishedAccount => 'Bu hesap engellendi';

  @override
  String get inboxUnblockedVanishedAccount => 'Bu hesabın engeli kaldırıldı';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Bu, sohbeti gelen kutundan kaldırır. Sana tekrar yazarsa yeni bir sohbet başlar.';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'Bu hesap silindi';

  @override
  String get profileUserFallback => 'kullanıcı';

  @override
  String get profileLinkCopied => 'Profil bağlantısı kopyalandı';

  @override
  String get profileSetupEditProfileTitle => 'Profili Düzenle';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'NIP-05 adresi eklemeden önce profilini oluştur.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Profil oluştur';

  @override
  String get profileSetupBackLabel => 'Geri';

  @override
  String get profileSetupAboutNostr => 'Nostr Hakkında';

  @override
  String get profileSetupProfilePublished => 'Profil başarıyla yayınlandı!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Değişiklikler kaydedilsin mi?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Çıkmadan önce düzenlemelerini kaydet ya da at ve yoluna devam et.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Değişiklikleri kaydet';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Değişiklikleri at';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Düzenlemeye devam et';

  @override
  String get profileSetupCreateNewProfile => 'Yeni profil oluşturulsun mu?';

  @override
  String get profileSetupNoExistingProfile =>
      'Rölelerinizde mevcut bir profil bulamadık. Yayınlamak yeni bir profil oluşturacak. Devam edilsin mi?';

  @override
  String get profileSetupPublishButton => 'Yayınla';

  @override
  String get profileSetupUsernameTaken =>
      'Kullanıcı adı az önce alındı. Lütfen başka birini seç.';

  @override
  String get profileSetupClaimFailed =>
      'Kullanıcı adı alınamadı. Lütfen tekrar dene.';

  @override
  String get profileSetupPublishFailed =>
      'Profil yayınlanamadı. Lütfen tekrar dene.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Ağa ulaşılamadı. Bağlantını kontrol et ve tekrar dene.';

  @override
  String get profileSetupDisplayNameLabel => 'Görünen Ad';

  @override
  String get profileSetupDisplayNameRequired => 'Lütfen bir görünen ad gir';

  @override
  String get profileSetupBioLabel => 'Biyografi (Opsiyonel)';

  @override
  String get profileSetupWebsiteLabel => 'Web sitesi (isteğe bağlı)';

  @override
  String get profileSetupPublicKeyLabel => 'Açık anahtar (npub)';

  @override
  String get profileSetupUsernameLabel => 'Kullanıcı Adı (Opsiyonel)';

  @override
  String get profileSetupUsernameHelper =>
      'Sadece harf (a-z), rakam ve tire kullan: bu senin web adresin olacak, seninadin.divine.video. Boşluk ve simgeleri Görünen Ad alanında kullanabilirsin.';

  @override
  String get profileSetupSaveButton => 'Kaydet';

  @override
  String get profileSetupSavingButton => 'Kaydediliyor...';

  @override
  String get profileSetupImageUrlTitle => 'Görsel URL\'si ekle';

  @override
  String get profileSetupImageSelectionFailed =>
      'Görsel seçimi başarısız oldu. Lütfen aşağıya bir görsel URL\'si yapıştır.';

  @override
  String get profileSetupImagesTypeGroup => 'görseller';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Kamera erişimi kapalı. Fotoğraf çekmek için Ayarlar\'dan aç.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Bu cihazda kamera erişimine izin verilmiyor.';

  @override
  String get cameraPickErrorBusy => 'Seçici zaten açık. Kapat ve tekrar dene.';

  @override
  String get cameraPickErrorGeneric => 'Kamera açılamadı. Tekrar dene.';

  @override
  String get profileSetupGotItButton => 'Anlaşıldı';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Görsel yüklenemedi. Lütfen daha sonra tekrar dene.';

  @override
  String get profileSetupUploadNetworkError =>
      'Ağ hatası: Lütfen internet bağlantını kontrol et ve tekrar dene.';

  @override
  String get profileSetupUploadAuthError =>
      'Kimlik doğrulama hatası: Lütfen çıkış yapıp tekrar giriş yap.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Dosya çok büyük: Lütfen daha küçük bir görsel seç (maks. 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Görsel yüklenemedi. Sunucularımız geçici olarak kullanılamıyor. Lütfen birazdan tekrar dene.';

  @override
  String get profileSetupBannerClearButton => 'Afişi temizle';

  @override
  String get profileSetupBannerChangeColor => 'Afiş rengi';

  @override
  String get profileSetupChangeBannerTitle => 'Afişi değiştir';

  @override
  String get profileSetupBannerColorPickerTitle => 'Afiş rengini değiştir';

  @override
  String get profileSetupBannerColorCustom => 'Özel';

  @override
  String get profileSetupBannerColorNone => 'Renk yok';

  @override
  String get profileSetupBannerColorLime => 'Misket limonu';

  @override
  String get profileSetupBannerColorYellow => 'Sarı';

  @override
  String get profileSetupBannerColorViolet => 'Menekşe';

  @override
  String get profileSetupBannerColorPink => 'Pembe';

  @override
  String get profileSetupBannerColorOrange => 'Turuncu';

  @override
  String get profileSetupBannerColorPurple => 'Mor';

  @override
  String get profileSetupAvatarClearButton => 'Fotoğrafı kaldır';

  @override
  String get profileSetupImageTakePhoto => 'Fotoğraf çek';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Galeriden yükle';

  @override
  String get profileSetupImagePasteLink => 'Görsel bağlantısı yapıştır';

  @override
  String get profileSetupEditAvatarLabel => 'Profil fotoğrafını düzenle';

  @override
  String get profileSetupEditBannerLabel => 'Afişi düzenle';

  @override
  String get profileSetupUsernameChecking => 'Uygunluk kontrol ediliyor...';

  @override
  String get profileSetupUsernameAvailable => 'Kullanıcı adı uygun!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Kullanıcı adı zaten alınmış';

  @override
  String get profileSetupUsernameReserved => 'Kullanıcı adı ayrılmış';

  @override
  String get profileSetupContactSupport => 'Destek ile iletişime geç';

  @override
  String get profileSetupCheckAgain => 'Tekrar kontrol et';

  @override
  String get profileSetupUsernameBurned =>
      'Bu kullanıcı adı artık kullanılamıyor';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Sadece harfler (a-z), rakamlar ve tire kullanılabilir';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Kullanıcı adı tireyle başlayamaz veya bitemez';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Kullanıcı adı 3-63 karakter olmalı';

  @override
  String get profileSetupUsernameNetworkError =>
      'Uygunluk kontrol edilemedi. Lütfen tekrar dene.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Geçersiz kullanıcı adı formatı';

  @override
  String get profileSetupUsernameCheckFailed => 'Uygunluk kontrolü başarısız';

  @override
  String get profileSetupUsernameReservedTitle => 'Kullanıcı adı ayrılmış';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return '$username adı ayrılmış. Neden senin olması gerektiğini anlat.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'örn. Marka adım, sahne adım vb.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Desteğe zaten başvurdun mu? Sana verilip verilmediğini görmek için \"Tekrar kontrol et\"e dokun.';

  @override
  String get profileSetupSupportRequestSent =>
      'Destek talebi gönderildi! Kısa sürede döneriz.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'E-posta açılamadı. Şuraya gönder: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Talebi gönder';

  @override
  String get profileSetupUseOwnNip05 => 'Kendi NIP-05 adresini kullan';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'you@yourdomain.com gibi, Nostr hesabına işaret eden bir ad. Kendi alan adın yok mu? Bunu atla: divine.video kullanıcı adın bu işi zaten görüyor.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 Adresi';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Geçersiz NIP-05 formatı (örn. ad@alanadi.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'divine.video için yukarıdaki kullanıcı adı alanını kullan';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 adresi';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'divine.video kullanıcı adını kullan ya da kullanıcı adını kontrol ettiğin bir alan adındaki NIP-05 adresine yönlendir.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05\'i kaydet';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 kaydedildi';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 kaydedilemedi. Lütfen tekrar dene.';

  @override
  String get profileSetupNip05ConfirmTitle =>
      'Kendi NIP-05\'ini mi kullanacaksın?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05, you@yourdomain.com gibi bir adı Nostr kimliğinle eşleştirir. Alan adını kontrol etmen ve doğru yola bir doğrulama dosyası koyman gerekir. Yanlış olursa insanlar seni bulamaz ve doğrulanmış kullanıcı adın kaybolur. Yalnızca bunu ayarladıysan devam et.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Devam';

  @override
  String get profileSetupNip05ConfirmCancel => 'İptal';

  @override
  String get profileSetupProfilePicturePreview => 'Profil resmi önizlemesi';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine Nostr üzerine kuruludur,';

  @override
  String get nostrInfoIntroDescription =>
      ' tek bir şirkete veya platforma bağlı kalmadan insanların çevrimiçi iletişim kurmasını sağlayan, sansüre dayanıklı açık bir protokoldür. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Divine\'e kaydolduğunda yeni bir Nostr kimliği alırsın.';

  @override
  String get nostrInfoOwnership =>
      'Nostr, içeriğine, kimliğine ve sosyal grafiğine sahip olmana izin verir ve bunları birçok uygulamada kullanabilirsin. Sonuç: daha fazla seçenek, daha az kilitlenme ve daha sağlıklı, dayanıklı bir sosyal internet.';

  @override
  String get nostrInfoLingo => 'Nostr terimleri:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Genel Nostr adresin. Paylaşmak güvenlidir; başkalarının seni bulmasını, takip etmesini veya mesaj göndermesini sağlar.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Özel anahtarın ve sahiplik kanıtın. Nostr kimliğin üzerinde tam kontrol verir, bu yüzden ';

  @override
  String get nostrInfoNsecWarning => 'her zaman gizli tut!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr kullanıcı adı (NIP-05 adresi):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Npub\'ına bağlanan insan tarafından okunabilir bir ad (örneğin @ad.divine.video). Nostr kimliğini tanımayı ve doğrulamayı kolaylaştırır, tıpkı bir e-posta adresi gibi.';

  @override
  String get nostrInfoLearnMoreAt => 'Daha fazla bilgi: ';

  @override
  String get nostrInfoGotIt => 'Anlaşıldı!';

  @override
  String get videoGridRefreshLabel => 'Daha fazla video aranıyor';

  @override
  String get videoGridOptionsTitle => 'Video Seçenekleri';

  @override
  String get videoGridEditVideo => 'Videoyu Düzenle';

  @override
  String get videoGridPinVideo => 'Videoyu Sabitle';

  @override
  String get videoGridUnpinVideo => 'Sabitlemeyi Kaldır';

  @override
  String get videoGridDeleteVideo => 'Videoyu Sil';

  @override
  String get videoGridDeletingContent => 'İçerik siliniyor...';

  @override
  String get exploreTabFeatured => 'Öne çıkanlar';

  @override
  String get exploreTabClassics => 'Klasikler';

  @override
  String get exploreTabLatest => 'Son Eklenenler';

  @override
  String get exploreTabNew => 'Yeni';

  @override
  String get exploreTabNewDiviners => 'Yeni Diviners';

  @override
  String get exploreTabPopular => 'Popüler';

  @override
  String get exploreTabCategories => 'Kategoriler';

  @override
  String get exploreTabForYou => 'Sana Özel';

  @override
  String get exploreTabLists => 'Listeler';

  @override
  String get exploreTabIntegratedApps => 'Entegre Uygulamalar';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return '$sponsor sponsorluğunda';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsorlu';
  }

  @override
  String get featuredTabEmpty =>
      'Burada henüz bir şey yok. Yakında tekrar bak.';

  @override
  String get featuredTabLoadFailed => 'Bu koleksiyon yüklenemedi.';

  @override
  String get featuredTabRetry => 'Tekrar dene';

  @override
  String get exploreNoVideosAvailable => 'Hiç video yok';

  @override
  String get exploreErrorLoadingLists =>
      'Listeler yüklenirken hata. Lütfen tekrar dene.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yeni video',
      one: '1 yeni video',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Videoyu oynat';

  @override
  String get videoPlayerMute => 'Videoyu sessize al';

  @override
  String get videoPlayerUnmute => 'Videonun sesini aç';

  @override
  String get videoPlayerTapHint =>
      'Oynatmak veya duraklatmak için dokunun. Beğenmek için çift dokunun.';

  @override
  String get videoSettingsMenuOpen => 'Oynatma ayarlarını aç';

  @override
  String get videoSettingsMenuClose => 'Oynatma ayarlarını kapat';

  @override
  String get videoSettingsCaptionsEnable => 'Altyazıyı etkinleştir';

  @override
  String get videoSettingsCaptionsDisable => 'Altyazıyı devre dışı bırak';

  @override
  String get videoSettingsAutoAdvanceOn => 'Otomatik ilerleme açık';

  @override
  String get videoSettingsAutoAdvanceOff => 'Otomatik ilerleme kapalı';

  @override
  String get videoSettingsCaptionsOn => 'Altyazı açık';

  @override
  String get videoSettingsCaptionsOff => 'Altyazı kapalı';

  @override
  String get videoSettingsReactionsOn => 'Tepkiler açık';

  @override
  String get videoSettingsReactionsOff => 'Tepkiler kapalı';

  @override
  String get videoSettingsReactionsEnable => 'Tepkileri göster';

  @override
  String get videoSettingsReactionsDisable => 'Tepkileri gizle';

  @override
  String get feedReactionDismiss => 'Tepkiyi gizle';

  @override
  String get feedReactionOpenComment => 'Yorumlarda aç';

  @override
  String get contentWarningLabel => 'İçerik Uyarısı';

  @override
  String get contentWarningNudity => 'Çıplaklık';

  @override
  String get contentWarningSexualContent => 'Cinsel İçerik';

  @override
  String get contentWarningPornography => 'Pornografi';

  @override
  String get contentWarningGraphicMedia => 'Açık Görüntüler';

  @override
  String get contentWarningViolence => 'Şiddet';

  @override
  String get contentWarningSelfHarm => 'Kendine Zarar Verme';

  @override
  String get contentWarningDrugUse => 'Uyuşturucu Kullanımı';

  @override
  String get contentWarningAlcohol => 'Alkol';

  @override
  String get contentWarningTobacco => 'Tütün';

  @override
  String get contentWarningGambling => 'Kumar';

  @override
  String get contentWarningProfanity => 'Küfür';

  @override
  String get contentWarningFlashingLights => 'Yanıp Sönen Işıklar';

  @override
  String get contentWarningAiGenerated => 'Yapay Zeka Üretimi';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Hassas İçerik';

  @override
  String get contentWarningDescNudity =>
      'Çıplaklık veya kısmi çıplaklık içerir';

  @override
  String get contentWarningDescSexual => 'Cinsel içerik barındırır';

  @override
  String get contentWarningDescPorn => 'Açık pornografik içerik barındırır';

  @override
  String get contentWarningDescGraphicMedia =>
      'Açık veya rahatsız edici görüntüler içerir';

  @override
  String get contentWarningDescViolence => 'Şiddet içeriği barındırır';

  @override
  String get contentWarningDescSelfHarm =>
      'Kendine zarar verme referansları içerir';

  @override
  String get contentWarningDescDrugs =>
      'Uyuşturucuyla ilgili içerik barındırır';

  @override
  String get contentWarningDescAlcohol => 'Alkolle ilgili içerik barındırır';

  @override
  String get contentWarningDescTobacco => 'Tütünle ilgili içerik barındırır';

  @override
  String get contentWarningDescGambling => 'Kumarla ilgili içerik barındırır';

  @override
  String get contentWarningDescProfanity => 'Ağır dil içerir';

  @override
  String get contentWarningDescFlashingLights =>
      'Yanıp sönen ışıklar içerir (fotosensitivite uyarısı)';

  @override
  String get contentWarningDescAiGenerated =>
      'Bu içerik yapay zeka tarafından oluşturulmuştur';

  @override
  String get contentWarningDescSpoiler => 'Spoiler içerir';

  @override
  String get contentWarningDescContentWarning =>
      'İçerik üretici bunu hassas olarak işaretledi';

  @override
  String get contentWarningDescDefault =>
      'İçerik üretici bu içeriği işaretledi';

  @override
  String get contentWarningDetailsTitle => 'İçerik Uyarıları';

  @override
  String get contentWarningDetailsSubtitle =>
      'İçerik üretici bu etiketleri uyguladı:';

  @override
  String get contentWarningManageFilters => 'İçerik filtrelerini yönet';

  @override
  String get contentWarningViewAnyway => 'Yine de Görüntüle';

  @override
  String get contentWarningReportContentTooltip => 'İçeriği Bildir';

  @override
  String get contentWarningBlockUserTooltip => 'Kullanıcıyı Engelle';

  @override
  String get contentWarningBlockedTitle => 'İçerik Engellendi';

  @override
  String get contentWarningBlockedPolicy =>
      'Bu içerik politika ihlalleri nedeniyle engellendi.';

  @override
  String get contentWarningNoticeTitle => 'İçerik Bildirimi';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Potansiyel Olarak Zararlı İçerik';

  @override
  String get contentWarningView => 'Görüntüle';

  @override
  String get contentWarningReportAction => 'Bildir';

  @override
  String get contentWarningHideAllLikeThis => 'Bunun gibi tüm içerikleri gizle';

  @override
  String get contentWarningNoFilterYet =>
      'Bu uyarı için henüz kayıtlı filtre yok.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Bundan sonra böyle gönderileri gizleyeceğiz.';

  @override
  String get communitySuggestTitle => 'Bunu sınıflandırmaya yardım et';

  @override
  String get communitySuggestSubtitle =>
      'İçerik uyarısı mı eksik? Önerin herkese açık, imzalı ve geri alınamaz.';

  @override
  String get communitySuggestSubmit => 'Öner';

  @override
  String get communitySuggestSuccess => 'Teşekkürler. Önerin gönderildi.';

  @override
  String get communitySuggestFailure => 'Önerin gönderilemedi. Tekrar dene.';

  @override
  String get communitySuggestAlready => 'Bunu önerdin';

  @override
  String get videoErrorNotFound => 'Video bulunamadı';

  @override
  String get videoErrorPlayback => 'Video oynatma hatası';

  @override
  String get videoErrorAgeRestricted => 'Yaş kısıtlamalı içerik';

  @override
  String get videoErrorUnavailable => 'Video kullanılamıyor';

  @override
  String get videoErrorUnavailableBody => 'Bu video şu anda kullanılamıyor.';

  @override
  String get videoErrorRetry => 'Tekrar Dene';

  @override
  String get videoErrorContentRestricted => 'İçerik kısıtlandı';

  @override
  String get videoErrorContentRestrictedBody =>
      'Bu video, içerik kurallarımızı ihlal ettiği için kaldırıldı.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Bu videoyu görüntülemek için yaşını doğrula.';

  @override
  String get videoErrorSkip => 'Atla';

  @override
  String get videoErrorVerifyAgeButton => 'Yaşı doğrula';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Yaşın doğrulanamadı. Lütfen tekrar dene.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Bu video başlatılamadı. Lütfen tekrar dene.';

  @override
  String get videoErrorAdultContentLocked =>
      'Bu video yalnızca yetişkinler için kullanılabilir.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Doğrulama zaman aşımına uğradı. Bağlantını kontrol et ya da birazdan tekrar dene.';

  @override
  String get videoErrorAdultContentHiddenTitle => 'Yetişkin içeriği kapalı';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Bu videoyu izlemek için İçerik Filtreleri\'nden aç.';

  @override
  String get videoErrorAdultContentHiddenAction => 'İçerik Filtreleri\'ni aç';

  @override
  String get videoDetailLoadError => 'Video yüklenemedi';

  @override
  String get videoDetailLoadErrorBody =>
      'Yolda bir şeyler ters gitti. Bir daha dene.';

  @override
  String get videoDetailNotFoundBody =>
      'Silinmiş, ulaşılamıyor ya da ayarların yüzünden gizlenmiş olabilir.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Yerel verilerin bozuldu';

  @override
  String get databaseCorruptionBody =>
      'Divine\'ı kapatıp yeniden aç — bunu otomatik olarak onarıyoruz. Taslaklarından ve kliplerinden kurtarabildiğimizi saklıyoruz, gerisi yeniden yükleniyor.';

  @override
  String get databaseCorruptionCloseButton => 'Divine\'ı kapat';

  @override
  String get videoDetailContextTitle => 'Paylaşılan video';

  @override
  String get videoDetailCloseSemanticLabel => 'Video oynatıcıyı kapat';

  @override
  String get videoFollowButtonFollow => 'Takip et';

  @override
  String get audioAttributionOriginalSound => 'Orijinal ses';

  @override
  String get audioAttributionUnavailableSound => 'Ses kullanılamıyor';

  @override
  String videoCollaboratorWithOne(String name) {
    return '@$name ile';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return '@$name +$count ile';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count işbirlikçi',
      one: '1 işbirlikçi',
    );
    return '$_temp0. Profili görmek için dokun.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Beklemede';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Bekleyen ortak yapımcı';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending beklemede)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Profili görmek için dokun.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Bu hashtag\'e sahip videoları görmek için dokun.';
  }

  @override
  String get listAttributionFallback => 'Liste';

  @override
  String get shareVideoLabel => 'Videoyu paylaş';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Gönderilemedi: $recipientName';
  }

  @override
  String get shareFailedToSend => 'Video gönderilemedi';

  @override
  String get shareAddedToBookmarks => 'Yer imlerine eklendi';

  @override
  String get shareRemovedFromBookmarks => 'Yer imlerinden kaldırıldı';

  @override
  String get shareFailedToAddBookmark => 'Yer imi eklenemedi';

  @override
  String get shareFailedToRemoveBookmark => 'Yer imi kaldırılamadı';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Gizli yer imlerinin kilidini açamadık, bu yüzden hiçbir şey değişmedi. Biraz sonra tekrar dene.';

  @override
  String get shareActionFailed => 'İşlem başarısız';

  @override
  String get shareWithTitle => 'Şununla paylaş';

  @override
  String get shareFindPeople => 'Kişi bul';

  @override
  String get shareFindPeopleMultiline => 'Kişi\nbul';

  @override
  String get shareDeliveryFailed => 'Henüz gönderilemedi';

  @override
  String shareDeliveryHeld(String name) {
    return '$name erişilebilir olduğunda gönderilecek';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Gönderildi';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name seçildi';
  }

  @override
  String shareRecipientSendTo(String name) {
    return '$name adlı kişiye gönder';
  }

  @override
  String get shareRecipientGestureHint =>
      'Göndermek için dokun. Mesaj eklemek için basılı tut.';

  @override
  String get shareMessageHint => 'Opsiyonel mesaj ekle...';

  @override
  String get videoActionUnlike => 'Beğenmekten vazgeç';

  @override
  String get videoActionLike => 'Videoyu beğen';

  @override
  String get videoActionAutoLabel => 'Otomatik';

  @override
  String get videoActionLikeLabel => 'Beğen';

  @override
  String get videoActionRepostLabel => 'Yeniden Paylaş';

  @override
  String get videoActionShareLabel => 'Paylaş';

  @override
  String get videoActionReportLabel => 'Bildir';

  @override
  String get videoActionReport => 'Videoyu bildir';

  @override
  String get videoActionSave => 'Videoyu kaydet';

  @override
  String get videoActionEdit => 'Videoyu düzenle';

  @override
  String get videoActionAboutLabel => 'Hakkında';

  @override
  String get videoActionEnableAutoAdvance => 'Otomatik ilerlemeyi etkinleştir';

  @override
  String get videoActionDisableAutoAdvance =>
      'Otomatik ilerlemeyi devre dışı bırak';

  @override
  String get videoActionRemoveRepost => 'Yeniden paylaşımı kaldır';

  @override
  String get videoActionRepost => 'Videoyu yeniden paylaş';

  @override
  String get videoActionViewComments => 'Yorumları görüntüle';

  @override
  String get videoActionMoreOptions => 'Daha fazla seçenek';

  @override
  String get videoEngagementLikersTitle => 'Beğenenler';

  @override
  String get videoEngagementRepostersTitle => 'Repost edenler';

  @override
  String get videoEngagementLikersEmpty => 'Henüz beğeni yok';

  @override
  String get videoEngagementRepostersEmpty => 'Henüz repost yok';

  @override
  String get videoEngagementLoadFailed => 'Liste yüklenemedi';

  @override
  String get videoEngagementListIncomplete => 'Herkes yüklenemedi';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Video detaylarını aç';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Video detaylarını aç';

  @override
  String get videoOverlayCommentBarHint => 'Yorum ekle...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Yorum ekle';

  @override
  String get videoOverlayCommentBarSendLabel => 'Yorumu gönder';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Yorum yayınlandı';

  @override
  String get videoOverlayCommentPostFailedSnackbar => 'Yorum yayınlanamadı';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'döngüler',
      one: 'döngü',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Divine Değil';

  @override
  String get metadataBadgeHumanMade => 'İnsan Yapımı';

  @override
  String get metadataSoundsLabel => 'Sesler';

  @override
  String get metadataLinksLabel => 'Bağlantılar';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Bağlantı çıkartması, $url adresini açar';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Oynatma listesi çıkartması, $title listesini açar';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Meydan okuma çıkartması, $title sayfasını açar';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Bahsetme çıkartması, profili açar';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Hashtag çıkartması, #$hashtag etiketini açar';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Ses çıkartması, sesi açar';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Konum çıkartması, $place yerini haritada açar';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Geri sayım çıkartması, hatırlatıcı kurar';

  @override
  String get videoStickerReplySemanticLabel =>
      'Yanıt çıkartması, bu videonun yanıt verdiği şeyi açar';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Ekip çıkartması, bu videoda kimlerin olduğunu gösterir';

  @override
  String get videoStickerCrewSheetTitle => 'Bu videoda';

  @override
  String get videoStickerCrewSheetEmpty => 'Burada gösterilecek kimse yok.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
      one: '$count gün',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Hatırlatıcı kuruldu. Zamanı gelince haber veririz.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Hatırlatıcı kaldırıldı.';

  @override
  String get videoStickerCountdownOver => 'Bu geri sayım sona erdi.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Hatırlatıcıyı almak için Divine bildirimlerini aç.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Zamanı geldi! Kaydettiğin geri sayım az önce bitti.';

  @override
  String get videoStickerRsvpButton => 'Katılıyorum';

  @override
  String get videoStickerRsvpGoingButton => 'Katılıyorsun';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişi katılıyor',
      one: '$count kişi katılıyor',
      zero: 'Henüz kimse yok',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count kişi katılıyor';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Katılıyorum: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Katıldığını söylemek için giriş yap.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Hesabın için etkinliklere katılma kullanılamıyor.';

  @override
  String get videoStickerRsvpFailed => 'Gönderilemedi. Tekrar dene.';

  @override
  String get videoStickerRsvpJoined =>
      'Katılıyorsun! Başladığında hatırlatırız.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Şimdi başlıyor. Katılacağını söylemiştin.';

  @override
  String get videoStickerQuizRightAnswer => 'Doğru cevap';

  @override
  String get videoStickerQuizWrongAnswer => 'Yanlış cevap';

  @override
  String get videoStickerPollSignInToVote => 'Oy vermek için giriş yap.';

  @override
  String get videoStickerPollNotReady =>
      'Hâlâ bağlanıyor. Birazdan tekrar dene.';

  @override
  String get videoStickerPollVoteFailed =>
      'Verdiğin oy gönderilemedi. Tekrar dene.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Oylar herkese açık. Herkes neyi seçtiğini görebilir.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oy',
      one: '1 oy',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Yanıtlamak için dokun';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Yanıtla: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Sıra sende';

  @override
  String get videoStickerAddYoursWatchSeries => 'Seriyi izle';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Seriyi izle: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return '$episode. bölüm / $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return '$seriesName serisi, $episode. bölüm / $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return '$episode. bölüm';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return '$episode. bölüm';
  }

  @override
  String get seriesStripLabel => 'Bölümler';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return '$episode. bölüm, izlendi';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return '$episode. bölüm, oynatılıyor';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return '$episode. bölüm, henüz izlenmedi';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return '$episode. bölüm, yeni';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return '$episode. bölüm, kullanılamıyor';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted bölüm',
      one: '$formatted bölüm',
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
  String get seriesSheetSeriesPage => 'Seri sayfası';

  @override
  String get seriesSheetPlaying => 'Oynatılıyor';

  @override
  String get seriesSheetNew => 'Yeni';

  @override
  String get seriesStripShowAllEpisodes => 'Tüm bölümleri göster';

  @override
  String seriesStartNudgeMessage(String episode) {
    return '$episode. bölümden mi başlıyorsun?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return '$first. bölümden başla';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return '$episode. bölüm çıkınca bildirim al';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Yeni bölümler çıkınca sana haber vereceğiz.';

  @override
  String get seriesShelfTitle => 'Seriler';

  @override
  String get seriesShelfSeeAll => 'Tümünü gör';

  @override
  String seriesShelfProgress(String episode, String total) {
    return '$total bölümün $episode. bölümüne kadar';
  }

  @override
  String get seriesShelfEmpty => 'Henüz seri yok';

  @override
  String get exploreTabSeries => 'Seriler';

  @override
  String get seriesDiscoveryEmptyTitle => 'Henüz seri yok';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Üreticiler bölüm paylaşmaya başladığında serileri burada görünür.';

  @override
  String get seriesDiscoveryErrorTitle => 'Seriler yüklenemedi';

  @override
  String get seriesDiscoveryErrorBody => 'Bağlantını kontrol edip tekrar dene.';

  @override
  String get seriesDiscoveryRetry => 'Tekrar dene';

  @override
  String get seriesDiscoveryLoadingLabel => 'Seriler yükleniyor';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return '$episode. bölüm, sıradaki';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Serin oluşturulamadı. Bağlantını kontrol edip tekrar dene.';

  @override
  String get videoSeriesPartTooShort =>
      'Paylaşmadan önce her bölümün en az yarım saniye sürdüğünden emin ol.';

  @override
  String get videoSeriesScheduled =>
      '60s Seri hemen yayınlanır, bu yüzden paylaşım saati olamaz. Paylaşım saatini “Şimdi” yap.';

  @override
  String get videoMetadataSeriesLabel => 'Seri';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Seri seç';

  @override
  String get videoMetadataSeriesNone => 'Yok';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · $episode. bölüm olarak paylaşılır';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Adsız seri';

  @override
  String get videoSeriesPickerTitle => 'Seriye ekle';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bölüm',
      one: '$count bölüm',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'bu video $episode. bölüm olur';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return '$episode. bölüm olurdu';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Seri yok';

  @override
  String get seriesAddEpisodesAction => 'Bölüm ekle';

  @override
  String get seriesAddEpisodesHint =>
      'Videolara, oynatılmasını istediğin sırayla dokun.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bölüm ekle',
      one: '$count bölüm ekle',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bölüm eklendi',
      one: '$count bölüm eklendi',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video eklenemedi. Tekrar dene.',
      one: '$count video eklenemedi. Tekrar dene.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Eklenecek başka video yok';

  @override
  String get seriesCreateNext => 'İleri';

  @override
  String get seriesCreateSkip => 'Atla';

  @override
  String get seriesCreateEmptyTitle => 'Bölümleri daha sonra mı ekleyeceksin?';

  @override
  String get seriesCreateEmptyBody =>
      'Boş seriler Keşfet’te veya herkese açık profilinde görünmez. Bağlantıya sahip herkes onları açabilir.';

  @override
  String get seriesManageEpisodesTitle => 'Bölümleri yönet';

  @override
  String get seriesManageEpisodesEmpty => 'Bölüm kalmadı';

  @override
  String get seriesManageEpisodesSuccess => 'Bölümler güncellendi';

  @override
  String get seriesManageEpisodesFailure =>
      'Değişikliklerin kaydedilemedi. Tekrar dene.';

  @override
  String seriesEpisodePosted(String date) {
    return '$date tarihinde paylaşıldı';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return '$episode. bölümü kaldır';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return '$episode. bölüm kaldırılsın mı?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Kaydettiğinde seriden çıkar. Video silinmez.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Kaldır';

  @override
  String get seriesMoveEpisodesTitle => 'Bu seriye taşınsın mı?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video başka bir serinin bölümü. O seriden çıkarılacaklar.',
      one: '$count video başka bir serinin bölümü. O seriden çıkarılacak.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Taşı';

  @override
  String get videoSeriesNewSeries => 'Yeni seri';

  @override
  String get videoSeriesNameLabel => 'Seri adı';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Bölüm etiketleri';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Yeni bölümler bu etiketlerle başlar. Her gönderide yine de değiştirebilirsin.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişi katıldı',
      one: '$count kişi katıldı',
      zero: 'İlk sen ol',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count kişi katıldı';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel =>
      'Kimlerin katıldığını gör';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Sıra sende: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yanıt',
      one: '$count yanıt',
      zero: 'Henüz yanıt yok',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count yanıt';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video yanıtını izle',
      one: '$count video yanıtını izle',
      zero: 'Video yanıtları, henüz yok',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '$count video yanıtını izle';
  }

  @override
  String get videoStickerQuestionSignIn => 'Yanıtlamak için giriş yap.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Hesabın için soruları yanıtlama kullanılamıyor.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Yanıtla';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Yanıtın';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Yanıtını yalnızca $name görür. Bunu bir videoda, adın olmadan paylaşabilir.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Gönder';

  @override
  String get videoStickerQuestionAnswerSent => 'Yanıt gönderildi.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Bu yanıt göndermek için çok uzun.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Yanıtın gönderilemedi. Tekrar dene.';

  @override
  String get videoStickerAddYoursSignIn => 'Katılmak için giriş yap.';

  @override
  String get videoStickerRepliesManageTitle => 'Video yanıtları';

  @override
  String get videoStickerRepliesEmpty => 'Henüz video yanıtı yok.';

  @override
  String get videoStickerRepliesLoadFailed => 'Yanıtlar yüklenemedi.';

  @override
  String get videoStickerRepliesRetry => 'Tekrar dene';

  @override
  String get videoStickerRepliesPin => 'Sabitle';

  @override
  String get videoStickerRepliesUnpin => 'Sabitlemeyi kaldır';

  @override
  String get videoStickerRepliesHide => 'Gizle';

  @override
  String get videoStickerRepliesShow => 'Göster';

  @override
  String get videoStickerRepliesPinned => 'Sabitlenmiş';

  @override
  String get videoStickerRepliesHidden => 'Gizlenmiş';

  @override
  String get videoStickerRepliesSaveFailed => 'Kaydedilemedi. Tekrar dene.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return '$name kişisinin yanıtını izle';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Bu bağlantı Divine dışında açılır. Devam etmeden önce adresi kontrol et.';

  @override
  String get metadataOriginalSound => 'Orijinal ses';

  @override
  String get metadataVerificationLabel => 'Doğrulama';

  @override
  String get metadataDeviceAttestation => 'Cihaz tasdik';

  @override
  String get metadataPgpSignature => 'PGP imzası';

  @override
  String get metadataC2paCredentials => 'C2PA İçerik Kimlik Bilgileri';

  @override
  String get metadataProofManifest => 'Kanıt manifestosu';

  @override
  String get metadataVerificationInfoTooltip =>
      'Bu kontroller ne anlama geliyor?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Bu kontroller ne anlama geliyor';

  @override
  String get metadataVerificationInfoIntro =>
      'Onay işareti, kanıtın o bölümünün kontrolden geçtiğini gösterir.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Geçerli bir cihaz tasdiki, bu dosyayı gerçek Divine uygulamasının işlediğini gösterebilir. Bu, görüntülerin nasıl çekildiğini göstermez.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Geçerli bir PGP imzası, tamamlanmış videonun imzalandığından beri değişmediğini belirlemeye yardımcı olur.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Dosyanın içinde taşınan, sektör standardında bir köken kaydı — böylece Divine dışındaki uygulamalar da doğrulayabilir.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Videoyla birlikte yayınlanan ProofMode kaydı: dosyanın parmak izi ve ona eşlik eden kanıtlar.';

  @override
  String get metadataVerificationInfoFootnote =>
      'İşaret yoksa o bölümü doğrulayamadık demektir. Bu, videonun sahte olduğu anlamına gelmez.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Daha fazla bilgi: $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: doğrulandı';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: doğrulanamadı';
  }

  @override
  String get metadataCreatorLabel => 'İçerik üretici';

  @override
  String get metadataCollaboratorsLabel => 'İşbirlikçiler';

  @override
  String get metadataInspiredByLabel => 'İlham alındı';

  @override
  String get metadataRepostedByLabel => 'Yeniden paylaşan';

  @override
  String get metadataInListsLabel => 'Bulunduğu listeler';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count daha',
      one: '+$count daha',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Tümünü gör';

  @override
  String get videoListsTitle => 'Bu videonun bulunduğu listeler';

  @override
  String get videoListsEmpty => 'Herkese açık liste bulunamadı';

  @override
  String get videoListsIncomplete =>
      'En son güncellenen listeler gösteriliyor.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count daha';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Döngüler';
  }

  @override
  String get metadataLikesLabel => 'Beğeniler';

  @override
  String get metadataCommentsLabel => 'Yorumlar';

  @override
  String get metadataRepostsLabel => 'Yeniden Paylaşımlar';

  @override
  String get metadataVineStatsLabel => 'Vine\'da';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops döngü · $likes beğeni · $comments yorum · $reposts yeniden paylaşım';
  }

  @override
  String get metadataDivineStatsLabel => 'Divine\'da';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views görüntüleme · $likes beğeni · $comments yorum · $reposts yeniden paylaşım';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes beğeni · $comments yorum · $reposts yeniden paylaşım';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return '$date tarihinde paylaşıldı';
  }

  @override
  String get devOptionsTitle => 'Geliştirici Seçenekleri';

  @override
  String get devOptionsDisableDeveloperMode =>
      'Geliştirici Modunu Devre Dışı Bırak';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Geliştirici seçeneklerini ayarlardan gizle';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Geliştirici modu devre dışı bırakıldı';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird yamaları';

  @override
  String get devOptionsShorebirdPatchLabel => 'Çalışan yama';

  @override
  String get devOptionsShorebirdNoPatch => 'Yüklü yama yok';

  @override
  String get devOptionsShorebirdUnavailable => 'Bu derlemede kullanılamıyor';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Yamalar yalnızca shorebird release ile oluşturulan derlemelerde çalışır.';

  @override
  String get devOptionsShorebirdLoading => 'Yama durumu okunuyor…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Hazırlama kanalı henüz kontrol edilmedi.';

  @override
  String get devOptionsShorebirdCheck => 'Hazırlama kanalını kontrol et';

  @override
  String get devOptionsShorebirdApply => 'Hazırlama yamasını uygula';

  @override
  String get devOptionsShorebirdUseStable => 'Kararlı güncellemelere dön';

  @override
  String get devOptionsShorebirdChecking =>
      'Hazırlama kanalı kontrol ediliyor…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Uygulanmaya hazır bir hazırlama yaması var.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Bu sürüm için hazırlama yaması yok.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'İndirildi. Yüklemek için uygulamayı yeniden başlatın.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Bir geri alma hazır. Temel sürüme dönmek için yeniden başlatın.';

  @override
  String get devOptionsShorebirdApplying => 'İndiriliyor ve yükleniyor…';

  @override
  String get devOptionsShorebirdApplied =>
      'Yüklendi. Çalıştırmak için uygulamayı yeniden başlatın.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Hiçbir şey yüklenmedi. Hazırlama kanalını kontrol edip tekrar deneyin.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Kararlı kanal seçiliyor…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Kararlı kanal seçildi. Kararlı bir yamayı kontrol etmek için uygulamayı yeniden başlat.';

  @override
  String get devOptionsShorebirdFailure =>
      'İşlem başarısız oldu. Ayrıntılar için günlükleri kontrol edin.';

  @override
  String get devOptionsPageLoadTimes => 'Sayfa Yükleme Süreleri';

  @override
  String get devOptionsNoPageLoads =>
      'Henüz sayfa yüklemesi kaydedilmedi.\nZamanlama verisini görmek için uygulamada gezin.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Görünür: ${visibleMs}ms  |  Veri: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'En Yavaş Ekranlar';

  @override
  String get devOptionsVideoPlaybackFormat => 'Video Oynatma Formatı';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Ortam Değiştirilsin mi?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return '$envName ortamına geçilsin mi?\n\nBu işlem önbelleğe alınmış video verisini temizleyecek ve yeni röleye bağlanacaktır.';
  }

  @override
  String get devOptionsCancel => 'İptal';

  @override
  String get devOptionsSwitch => 'Değiştir';

  @override
  String devOptionsSwitchedTo(String envName) {
    return '$envName ortamına geçildi';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return '$formatName formatına geçildi — önbellek temizlendi';
  }

  @override
  String get featureFlagTitle => 'Özellik Bayrakları';

  @override
  String get featureFlagResetAllTooltip =>
      'Tüm bayrakları varsayılanlara sıfırla';

  @override
  String get featureFlagError => 'Hata';

  @override
  String get relaySettingsTitle => 'Röleler';

  @override
  String get relaySettingsInfoTitle =>
      'Divine açık bir sistemdir - bağlantılarını sen kontrol edersin';

  @override
  String get relaySettingsInfoDescription =>
      'Bu röleler içeriğini merkeziyetsiz Nostr ağı üzerinde dağıtır. İstediğin kadar röle ekleyebilir veya kaldırabilirsin.';

  @override
  String get relaySettingsLearnMoreNostr => 'Nostr hakkında daha fazla bilgi →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Herkese açık röleleri nostr.co.uk adresinde bul →';

  @override
  String get relaySettingsAppNotFunctional => 'Uygulama Çalışmıyor';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine, videoları yüklemek, içerik paylaşmak ve veriyi senkronize etmek için en az bir röleye ihtiyaç duyar.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Varsayılan Röleyi Geri Yükle';

  @override
  String get relaySettingsAddCustomRelay => 'Özel Röle Ekle';

  @override
  String get relaySettingsAddRelay => 'Röle Ekle';

  @override
  String get relaySettingsRetry => 'Tekrar Dene';

  @override
  String get relaySettingsNoStats => 'Henüz istatistik mevcut değil';

  @override
  String get relaySettingsConnection => 'Bağlantı';

  @override
  String get relaySettingsConnected => 'Bağlı';

  @override
  String get relaySettingsDisconnected => 'Bağlantı Kesildi';

  @override
  String get relaySettingsSessionDuration => 'Oturum Süresi';

  @override
  String get relaySettingsLastConnected => 'Son Bağlantı';

  @override
  String get relaySettingsDisconnectedLabel => 'Bağlantı Kesildi';

  @override
  String get relaySettingsReason => 'Sebep';

  @override
  String get relaySettingsActiveSubscriptions => 'Aktif Abonelikler';

  @override
  String get relaySettingsTotalSubscriptions => 'Toplam Abonelikler';

  @override
  String get relaySettingsEventsReceived => 'Alınan Olaylar';

  @override
  String get relaySettingsEventsSent => 'Gönderilen Olaylar';

  @override
  String get relaySettingsRequestsThisSession => 'Bu Oturumdaki İstekler';

  @override
  String get relaySettingsFailedRequests => 'Başarısız İstekler';

  @override
  String get relaySettingsLoadingRelayInfo => 'Röle bilgisi yükleniyor...';

  @override
  String get relaySettingsAboutRelay => 'Röle Hakkında';

  @override
  String get relaySettingsSupportedNips => 'Desteklenen NIP\'ler';

  @override
  String get relaySettingsSoftware => 'Yazılım';

  @override
  String get relaySettingsViewWebsite => 'Web Sitesini Görüntüle';

  @override
  String get relaySettingsRemoveRelayTitle => 'Röle Kaldırılsın mı?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Bu röleyi kaldırmak istediğinden emin misin?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Divine rölesi kaldırılsın mı?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Divine\'ın rölesini kaldırmak uygulama deneyimini kötüleştirir. Videolar, paylaşım ve senkronizasyon daha az güvenilir olabilir. Bunu yalnızca deneyimli Nostr kullanıcıları yapmalı.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Röleyi kaldır';

  @override
  String get relaySettingsCancel => 'İptal';

  @override
  String get relaySettingsRemove => 'Kaldır';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Röle kaldırıldı: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Röle kaldırılamadı';

  @override
  String get relaySettingsForcingReconnection =>
      'Röle yeniden bağlantısı zorlanıyor...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return '$count röleye bağlandı!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Rölelere bağlanılamadı. Lütfen ağ bağlantını kontrol et.';

  @override
  String get relaySettingsStillConnecting =>
      'Rölelere hâlâ bağlanılıyor. Biraz bekle.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Bu cihazda kaydedildi. Yayınlama tekrar çalıştığında hesabınla eşitleyeceğiz.';

  @override
  String get relaySettingsAddRelayTitle => 'Röle Ekle';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Eklemek istediğin rölenin WebSocket URL\'sini gir:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Herkese açık rölelere nostr.co.uk adresinden göz at';

  @override
  String get relaySettingsAdd => 'Ekle';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Röle eklendi: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Röle eklenemedi. Lütfen URL\'yi kontrol et ve tekrar dene.';

  @override
  String get relaySettingsInvalidUrl =>
      'Röle URL\'si wss:// veya ws:// ile başlamalı';

  @override
  String get relaySettingsInsecureUrl =>
      'Röle URL\'si wss:// kullanmalı (ws:// sadece localhost için izinli)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Varsayılan röle geri yüklendi: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Varsayılan röle geri yüklenemedi. Lütfen ağ bağlantını kontrol et.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Tarayıcı açılamadı';

  @override
  String get relaySettingsFailedToOpenLink => 'Bağlantı açılamadı';

  @override
  String get relaySettingsExternalRelay => 'Harici röle';

  @override
  String get relaySettingsNotConnected => 'Bağlı değil';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return '$duration önce bağlantı kesildi';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count abonelik';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count olay';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration önce';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine, merkeziyetsiz yayıncılık için Nostr protokolünü kullanır. İçeriğin seçtiğin rölelerde yaşar ve anahtarların senin kimliğindir.';

  @override
  String get nostrSettingsSectionNetwork => 'Ağ';

  @override
  String get nostrSettingsSectionAccount => 'Hesap';

  @override
  String get nostrSettingsSectionDangerZone => 'Tehlikeli Bölge';

  @override
  String get nostrSettingsRelays => 'Röleler';

  @override
  String get nostrSettingsRelaysSubtitle => 'Nostr röle bağlantılarını yönet';

  @override
  String get nostrSettingsRelayDiagnostics => 'Röle Tanılaması';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Röle bağlantısı ve ağ sorunlarını ayıkla';

  @override
  String get nostrSettingsMediaServers => 'Medya Sunucuları';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Blossom yükleme sunucularını yapılandır';

  @override
  String get settingsDeveloperOptions => 'Geliştirici Seçenekleri';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Ortam değiştirici ve hata ayıklama ayarları';

  @override
  String get nostrSettingsKeyManagement => 'Anahtar Yönetimi';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Nostr anahtarlarını dışa aktar, yedekle ve geri yükle';

  @override
  String get nostrSettingsClientAttribution => 'İstemci Atfı';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Yayınladığın etkinliklere Divine istemci etiketini ekle, böylece diğer Nostr uygulamaları bunları doğru şekilde atfedebilir. O olmadan gönderdiğin bildirimler, moderatörlerimiz incelerken daha az ağırlık taşır. Onsuz kaydettiğin listeler Keşfet’te görünmez.';

  @override
  String get nostrSettingsMoveAccount => 'Hesabını taşı';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Arşivini indir ve gönderilerini ve videolarını başka bir relay\'e veya medya sunucusuna taşı.';

  @override
  String get nostrSettingsRemoveKeys => 'Anahtarları Cihazdan Kaldır';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Özel anahtarını yalnızca bu cihazdan sil. İçeriğin rölelerde kalır, ancak hesabına tekrar erişmek için nsec yedeğine ihtiyacın olur.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Bu hesap bu cihazdan kaldırılamadı. Lütfen tekrar dene.';

  @override
  String get nostrSettingsDeleteAccount => 'Hesabı ve Verileri Sil';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'İçeriğin için silme istekleri gönderir ve bu cihazda oturumunu kapatır. Röleler, istemciler, arama dizinleri ve oturum açmış diğer cihazlar kopyaları saklayabilir.';

  @override
  String get relayDiagnosticTitle => 'Röle Tanılamaları';

  @override
  String get relayDiagnosticRefreshTooltip => 'Tanılamaları yenile';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Son yenileme: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Röle Durumu';

  @override
  String get relayDiagnosticInitialized => 'Başlatıldı';

  @override
  String get relayDiagnosticReady => 'Hazır';

  @override
  String get relayDiagnosticNotInitialized => 'Başlatılmadı';

  @override
  String get relayDiagnosticDatabaseEvents => 'Veritabanı Olayları';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Aktif Abonelikler';

  @override
  String get relayDiagnosticExternalRelays => 'Harici Röleler';

  @override
  String get relayDiagnosticConfigured => 'Yapılandırıldı';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count röle';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Bağlı';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Video Olayları';

  @override
  String get relayDiagnosticHomeFeed => 'Ana Akış';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video';
  }

  @override
  String get relayDiagnosticDiscovery => 'Keşif';

  @override
  String get relayDiagnosticLoading => 'Yükleniyor';

  @override
  String get relayDiagnosticYes => 'Evet';

  @override
  String get relayDiagnosticNo => 'Hayır';

  @override
  String get relayDiagnosticTestDirectQuery => 'Doğrudan Sorguyu Test Et';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Ağ Bağlantısı';

  @override
  String get relayDiagnosticRunNetworkTest => 'Ağ Testini Çalıştır';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom Sunucusu';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Tüm Uç Noktaları Test Et';

  @override
  String get relayDiagnosticStatus => 'Durum';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Hata';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'Temel URL';

  @override
  String get relayDiagnosticSummary => 'Özet';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount başarılı (ort. ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Hepsini Yeniden Test Et';

  @override
  String get relayDiagnosticRetrying => 'Yeniden deneniyor...';

  @override
  String get relayDiagnosticRetryConnection => 'Bağlantıyı Yeniden Dene';

  @override
  String get relayDiagnosticTroubleshooting => 'Sorun Giderme';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Yeşil durum = Bağlı ve çalışıyor\n• Kırmızı durum = Bağlantı başarısız\n• Ağ testi başarısız olursa, internet bağlantısını kontrol et\n• Röleler yapılandırılmış ancak bağlı değilse \"Bağlantıyı Yeniden Dene\"ye dokun\n• Hata ayıklama için bu ekranın ekran görüntüsünü al';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Tüm REST uç noktaları sağlıklı!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Bazı REST uç noktaları başarısız oldu - ayrıntıları yukarıda gör';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Veritabanında $count video olayı bulundu';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Sorgu başarısız. Lütfen tekrar dene.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return '$count röleye bağlandı!';
  }

  @override
  String get relayDiagnosticFailedToConnect => 'Hiçbir röleye bağlanılamadı';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Bağlantı yeniden denemesi başarısız. Lütfen tekrar dene.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Bağlı ve Kimlik Doğrulandı';

  @override
  String get relayDiagnosticConnectedOnly => 'Bağlı';

  @override
  String get relayDiagnosticNotConnected => 'Bağlı değil';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Yapılandırılmış röle yok';

  @override
  String get relayDiagnosticFailed => 'Başarısız';

  @override
  String get notificationSettingsTitle => 'Bildirimler';

  @override
  String get notificationSettingsResetTooltip => 'Varsayılanlara sıfırla';

  @override
  String get notificationSettingsDelivery => 'Teslimat';

  @override
  String get notificationSettingsDeliveryInstant => 'Anında';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Her bildirim, olduğu anda';

  @override
  String get notificationSettingsDeliverySummarized => 'Özet';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Daha az bildirim: beğenileri ve yeniden paylaşımları bir araya toplar, geceleri sessiz kalırız';

  @override
  String get notificationSettingsTypes => 'Bildirim Türleri';

  @override
  String get notificationSettingsLikes => 'Beğeniler';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Biri videolarını beğendiğinde';

  @override
  String get notificationSettingsComments => 'Yorumlar';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Biri videolarına yorum yaptığında';

  @override
  String get notificationSettingsFollows => 'Takipler';

  @override
  String get notificationSettingsFollowsSubtitle => 'Biri seni takip ettiğinde';

  @override
  String get notificationSettingsMentions => 'Bahsetmeler';

  @override
  String get notificationSettingsMentionsSubtitle => 'Senden bahsedildiğinde';

  @override
  String get notificationSettingsReposts => 'Yeniden Paylaşımlar';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Biri videolarını yeniden paylaştığında';

  @override
  String get notificationSettingsNewPosts => 'Yeni vine\'lar';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'İzlediğin biri paylaştığında';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Yeni gönderi hareketini Kilit Ekranı\'nda göster';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Gönderinin ilk saatindeki görüntülenme, beğeni ve yorumlar';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Divine için Canlı Etkinlikler iPhone Ayarları\'nda kapalı';

  @override
  String get notificationSettingsActions => 'İşlemler';

  @override
  String get notificationSettingsMarkAllAsRead =>
      'Tümünü Okundu Olarak İşaretle';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Tüm bildirimleri okundu olarak işaretle';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Tüm bildirimler okundu olarak işaretlendi';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Tümünü okundu olarak işaretleme başarısız';

  @override
  String get notificationSettingsResetToDefaults =>
      'Ayarlar varsayılanlara sıfırlandı';

  @override
  String get notificationSettingsAbout => 'Bildirimler Hakkında';

  @override
  String get notificationSettingsAboutDescription =>
      'Bildirimler Nostr protokolüyle desteklenir. Gerçek zamanlı güncellemeler Nostr rölelerine olan bağlantına bağlıdır. Bazı bildirimler gecikebilir.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Yalnızca Divine\'de barındırılan videoları göster';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Diğer medya sunucularından sunulan videoları gizle';

  @override
  String get safetySettingsModeration => 'Moderasyon';

  @override
  String get safetySettingsBlockedUsers => 'Engellenen kullanıcılar';

  @override
  String get safetySettingsAgeVerification => 'Yaş doğrulama';

  @override
  String get safetySettingsAgeConfirmation =>
      '18 yaş veya üzerinde olduğumu onaylıyorum';

  @override
  String get safetySettingsAgeRequired =>
      'Yetişkin içeriği görüntülemek için gereklidir';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Alkol, tütün, uyuşturucu, küfür ve kumar filtrelerinin kilidini açar. NSFW içerik ayarları divine.video üzerinden yönetilir.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Hesabın için kilitli';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Hesabın henüz onaylanmadı, bu yüzden bu ayar beklemede.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Tekrar dene';

  @override
  String get safetySettingsAgeCheckInProgress => 'Kontrol ediliyor...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Hesabın şu an kontrol edilemiyor. Biraz sonra tekrar dene.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Resmi moderasyon hizmeti (varsayılan olarak açık)';

  @override
  String get safetySettingsPeopleIFollow => 'Takip ettiğim kişiler';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Takip ettiğin kişilerin etiketlerine abone ol';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Özel Etiketleyici Ekle';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub gir...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Özel etiketleyici ekle';

  @override
  String get safetySettingsRemoveLabeler => 'Etiketleyiciyi kaldır';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'npub adresi gir';

  @override
  String get safetySettingsNoBlockedUsers => 'Engellenmiş kullanıcı yok';

  @override
  String get safetySettingsUnblock => 'Engeli kaldır';

  @override
  String get safetySettingsUserUnblocked => 'Kullanıcının engeli kaldırıldı';

  @override
  String get safetySettingsCancel => 'İptal';

  @override
  String get safetySettingsAdd => 'Ekle';

  @override
  String get analyticsTitle => 'İçerik Üretici Analitikleri';

  @override
  String get analyticsDiagnosticsTooltip => 'Tanılamalar';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Tanılamaları aç/kapat';

  @override
  String get analyticsRetry => 'Tekrar Dene';

  @override
  String get analyticsUnableToLoad => 'Analitikler yüklenemiyor.';

  @override
  String get analyticsServerUnavailable =>
      'İçerik üretici analitiklerinde sunucu sorunu var. Lütfen birazdan tekrar dene.';

  @override
  String get analyticsConnectionIssue =>
      'İçerik üretici analitikleri bağlanamadı. Bağlantını kontrol et ve tekrar dene.';

  @override
  String get analyticsSignInRequired =>
      'İçerik üretici analitiklerini görmek için giriş yap.';

  @override
  String get analyticsViewDataUnavailable =>
      'Görüntüleme verileri bu gönderiler için röleden şu anda alınamıyor. Beğeni/yorum/yeniden paylaşım metrikleri hala doğrudur.';

  @override
  String get analyticsViewDataTitle => 'Görüntüleme Verileri';

  @override
  String get analyticsOlderVideosMissing =>
      'Burada yalnızca en yeni videoların sayılıyor. Daha eskiler yüklenmedi.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Güncellendi $time • Skorlar mümkün olduğunda Funnelcake\'ten gelen beğeni, yorum, yeniden paylaşım ve görüntüleme/döngü verilerini kullanır.';
  }

  @override
  String get analyticsVideos => 'Videolar';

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
  String get analyticsViews => 'Görüntülenme';

  @override
  String get analyticsUniqueViewers => 'Tekil izleyici';

  @override
  String get analyticsInteractions => 'Etkileşimler';

  @override
  String get analyticsEngagement => 'Etkileşim Oranı';

  @override
  String get analyticsFollowers => 'Takipçiler';

  @override
  String get analyticsAvgPerPost => 'Gönderi Ort.';

  @override
  String get analyticsInteractionMix => 'Etkileşim Dağılımı';

  @override
  String get analyticsLikes => 'Beğeniler';

  @override
  String get analyticsComments => 'Yorumlar';

  @override
  String get analyticsReposts => 'Yeniden Paylaşımlar';

  @override
  String get analyticsPerformanceHighlights => 'Performans Öne Çıkanları';

  @override
  String get analyticsMostViewed => 'En çok görüntülenen';

  @override
  String get analyticsMostDiscussed => 'En çok tartışılan';

  @override
  String get analyticsMostReposted => 'En çok yeniden paylaşılan';

  @override
  String get analyticsNoVideosYet => 'Henüz video yok';

  @override
  String get analyticsViewDataUnavailableShort => 'Görüntüleme verileri yok';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count görüntülenme';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count yorum';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count yeniden paylaşım';
  }

  @override
  String get analyticsTopContent => 'En İyi İçerik';

  @override
  String get analyticsPublishPrompt =>
      'Sıralamaları görmek için birkaç video yayınla.';

  @override
  String get analyticsYourSounds => 'Seslerin';

  @override
  String get analyticsYourSoundsExplainer =>
      'Seslerinin her birini kullanan videolar, tüm zamanlar. En çok kullanılanlar önce.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Henüz ses yok. Bir tane yükle ya da sesini yeniden kullanıma aç, sonra ne kadar yayıldığını izle.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Sağ taraftaki % = Etkileşim Oranı (etkileşimlerin görüntülenmeye bölümü).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Etkileşim Oranı görüntüleme verisi gerektirir; değerler görüntüleme mevcut olana kadar Yok olarak görünür.';

  @override
  String get analyticsEngagementLabel => 'Etkileşim';

  @override
  String get analyticsViewsUnavailable => 'görüntüleme yok';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count etkileşim';
  }

  @override
  String get analyticsPostAnalytics => 'Gönderi Analitikleri';

  @override
  String get analyticsOpenPost => 'Gönderiyi Aç';

  @override
  String get analyticsStatsOnTheirWay => 'İstatistikler yolda';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Henüz izlenme yok · $minutes dk süredir yayında',
      one: 'Henüz izlenme yok · $minutes dk süredir yayında',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => 'Bu gönderi için istatistik bulamıyoruz';

  @override
  String get analyticsViewPost => 'Gönderiyi gör';

  @override
  String get analyticsStopLiveActivity => 'Kilit Ekranı hareketini durdur';

  @override
  String get analyticsRecentDailyInteractions => 'Son Günlük Etkileşimler';

  @override
  String get analyticsNoActivityYet => 'Bu aralıkta henüz etkinlik yok.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Etkileşimler = gönderi tarihine göre beğeni + yorum + yeniden paylaşım.';

  @override
  String get analyticsDailyBarExplainer =>
      'Çubuk uzunluğu bu penceredeki en yüksek gününe göredir.';

  @override
  String get analyticsAudienceSnapshot => 'Kitle Özeti';

  @override
  String analyticsFollowersCount(String count) {
    return 'Takipçiler: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Takip edilenler: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Kaynak/coğrafya/zaman ayrıntıları, Funnelcake kitle analitik uç noktalarını ekledikçe doldurulacak.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Takipçi sayın hakkında';

  @override
  String get analyticsSocialCountsInfoTitle => 'Takipçi sayın hakkında';

  @override
  String get analyticsFollowerCountsBody =>
      'Takipçi sayın, Divine\'da seni takip eden kişileri gösterir.';

  @override
  String get analyticsSocialCountsLearnMore => 'Daha fazla bilgi';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Daha fazla bilgi: $url';
  }

  @override
  String get analyticsRetention => 'Elde Tutma';

  @override
  String get analyticsRetentionWithViews =>
      'Elde tutma eğrisi ve izleme süresi dağılımı, Funnelcake\'ten saniye/kova başına elde tutma geldiğinde görünecek.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Elde tutma verileri, Funnelcake tarafından görüntüleme + izleme süresi analitikleri dönene kadar mevcut değildir.';

  @override
  String get analyticsDiagnostics => 'Tanılamalar';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Toplam video: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Görüntülenmeli: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Görüntülenme eksik: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Beslenmiş (toplu): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Beslenmiş (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Kaynaklar: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Başarısız kaynaklar: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Sabit test verisini kullan';

  @override
  String get analyticsNa => 'Yok';

  @override
  String get authCreateNewAccount => 'Yeni bir Divine hesabı oluştur';

  @override
  String get authCreateNewAccountShort => 'Yeni hesap oluştur';

  @override
  String get authSignInDifferentAccount => 'Farklı bir hesapla giriş yap';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Bu anahtar zaten bir Divine hesabına bağlı. Hesabını kurtarmak için e-postanla giriş yap.';

  @override
  String get authUseAnotherAccount => 'Başka bir hesap kullan';

  @override
  String authContinueAs(String displayName) {
    return '$displayName olarak devam et';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Taslakların ve kliplerin bu hesaba kaydedildi';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Buradan giriş yaparsan o taslaklar ve klipler gizlenir';

  @override
  String get authWatchClassicsAsGuest => 'Klasikleri misafir olarak izle';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Hizmet Şartları';

  @override
  String get authPrivacyPolicy => 'Gizlilik Politikası';

  @override
  String get authTermsAnd => ' ve ';

  @override
  String get authSafetyStandards => 'Güvenlik Standartları';

  @override
  String get authAmberNotInstalled => 'Amber uygulaması yüklü değil';

  @override
  String get authAmberConnectionFailed => 'Amber ile bağlanılamadı';

  @override
  String get authPasswordResetSent =>
      'Bu e-posta ile bir hesap varsa, bir parola sıfırlama bağlantısı gönderildi.';

  @override
  String get authSignInTitle => 'Giriş yap';

  @override
  String get authEmailLabel => 'E-posta';

  @override
  String get authPasswordLabel => 'Parola';

  @override
  String get authConfirmPasswordLabel => 'Parolayı onayla';

  @override
  String get authEmailRequired => 'E-posta gereklidir';

  @override
  String get authEmailInvalid => 'Geçerli bir e-posta girin';

  @override
  String get authPasswordRequired => 'Parola gereklidir';

  @override
  String get authConfirmPasswordRequired => 'Lütfen parolanızı onaylayın';

  @override
  String get authPasswordsDoNotMatch => 'Parolalar eşleşmiyor';

  @override
  String get authForgotPassword => 'Parolanı mı unuttun?';

  @override
  String get authImportNostrKey => 'Nostr anahtarını içe aktar';

  @override
  String get authConnectSignerApp => 'Bir imzalama uygulaması ile bağlan';

  @override
  String get authSignInWithAmber => 'Amber ile giriş yap';

  @override
  String get authSignInWithBrowserExtension =>
      'Tarayıcı uzantısı ile giriş yap';

  @override
  String get authNip07ConnectionFailed => 'Tarayıcı uzantınıza bağlanılamadı.';

  @override
  String get authNip07ExtensionNotFound =>
      'Tarayıcı uzantısı bulunamadı. Alby, nos2x veya NIP-07 uyumlu başka bir uzantı yükleyin.';

  @override
  String get authSignInOptionsTitle => 'Giriş seçenekleri';

  @override
  String get authInfoEmailPasswordTitle => 'E-posta ve Parola';

  @override
  String get authInfoEmailPasswordDescription =>
      'Divine hesabınla giriş yap. E-posta ve parolayla kaydoldunsa onları burada kullan.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Zaten bir Nostr kimliğin var mı? nsec özel anahtarını başka bir istemciden içe aktar.';

  @override
  String get authInfoSignerAppTitle => 'İmzalama Uygulaması';

  @override
  String get authInfoSignerAppDescription =>
      'Geliştirilmiş anahtar güvenliği için nsecBunker gibi NIP-46 uyumlu bir uzaktan imzalayıcı kullanarak bağlan.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Nostr anahtarlarını güvenli şekilde yönetmek için Android\'deki Amber imzalama uygulamasını kullan.';

  @override
  String get authInfoBrowserExtensionTitle => 'Tarayıcı Uzantısı';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Alby veya nos2x gibi bir NIP-07 tarayıcı uzantısıyla giriş yapın. Anahtarlarınız uzantıda kalır — Divine bunları asla görmez.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'E-posta veya şifre yanlış. Tekrar dene.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Giriş yapmadan önce e-postanı doğrula — bağlantı için gelen kutunu kontrol et.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Bu geçerli bir e-posta adresi gibi görünmüyor.';

  @override
  String get authSignInErrorNetwork =>
      'Sunucuya ulaşılamıyor. Bağlantını kontrol edip tekrar dene.';

  @override
  String get authSignInErrorGeneric =>
      'Bir şeyler ters gitti. Lütfen tekrar dene.';

  @override
  String get authContinueWithApple => 'Apple ile devam et';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Google veya Apple ile devam et';

  @override
  String get authContinueWithGoogle => 'Google ile devam et';

  @override
  String get authContinueWithNostr => 'Nostr ile devam et';

  @override
  String get authSocialSignInUnavailable =>
      'Bu giriş seçeneği bu cihazda kullanılamıyor.';

  @override
  String get authSocialMailboxCodeTitle => 'E-postanı kontrol et';

  @override
  String get authSocialMailboxCodeBody =>
      'Bu adresin sana ait olduğunu doğrulamak için az önce bir kod gönderdik. Girişi tamamlamak için kodu gir. Kod 5 dakika geçerli.';

  @override
  String get authSocialMailboxCodeLabel => 'Kod';

  @override
  String get authSocialMailboxCodeSubmit => 'Devam';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Bu kod çalışmadı ya da süresi doldu. Kontrol et ya da geri dönüp baştan başla.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Bu e-postayla zaten bir Divine hesabı var. E-posta ve parolanla giriş yap.';

  @override
  String get authSocialSignInEmailMissing =>
      'Hesabını oluşturmak için e-postana ihtiyacımız var. Giriş yaparken paylaş ya da e-posta ve parola kullan.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Bu e-posta henüz doğrulanmadı. Önce Google veya Apple\'da doğrula, sonra tekrar dene.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Geçen sefer nasıl giriş yaptığını hatırlamıyor musun? ';

  @override
  String get authSignInOptionsHintCta => 'Tüm giriş seçeneklerini gör';

  @override
  String get authCreateAccountTitle => 'Hesap oluştur';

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
  String get authContinueWithEmail => 'E-posta ile devam et';

  @override
  String get authSkipConfirmTitle => 'Yedeksiz hesap';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Bu cihazı kaybedersen veya uygulama ya da tarayıcı verilerini silersen hesabına erişimini kalıcı olarak kaybedebilirsin.';

  @override
  String get authRecoveryReminder =>
      'Bu cihaza erişimin varken Ayarlar’dan e-posta adresi ve şifre ekleyebilirsin.';

  @override
  String get authAddEmailPassword => 'E-posta ve parola ekle';

  @override
  String get authUseThisDeviceOnly => 'Yalnızca bu cihazı kullan';

  @override
  String get authCompleteRegistration => 'Kaydını tamamla';

  @override
  String get authVerifying => 'Doğrulanıyor...';

  @override
  String get authVerificationLinkSent =>
      'Şu adrese doğrulama bağlantısı gönderdik:';

  @override
  String get authClickVerificationLink =>
      'Kaydı tamamlamak için\nlütfen e-postandaki bağlantıya tıkla.';

  @override
  String get authPleaseWaitVerifying =>
      'Lütfen e-postan doğrulanırken bekle...';

  @override
  String get authWaitingForVerification => 'Doğrulama bekleniyor';

  @override
  String get authOpenEmailApp => 'E-posta uygulamasını aç';

  @override
  String get authVerificationPinPrompt =>
      'Ya da e-postana gelen 6 haneli kodu gir';

  @override
  String get authVerificationPinFieldLabel => '6 haneli kod';

  @override
  String get authVerificationPinSubmit => 'Kodu doğrula';

  @override
  String get authVerificationResendPrompt => 'Kod gelmedi mi?';

  @override
  String get authVerificationResend => 'Tekrar Gönder';

  @override
  String authVerificationResendCooldown(String time) {
    return '$time sonra tekrar gönder';
  }

  @override
  String get authVerificationResendFailed =>
      'E-posta tekrar gönderilemedi. Yeniden dene.';

  @override
  String get authVerificationResendExpired =>
      'Bu kayıt süresi doldu. Yeni bir kod almak için baştan başla.';

  @override
  String get authVerificationResendUnavailable =>
      'Şu anda yeniden gönderme yapılamıyor. Sana zaten gönderdiğimiz e-postadaki 6 haneli kodu kullan.';

  @override
  String get authVerificationPollingStopped =>
      'Senin için kontrol etmeyi bıraktık. Girişi tamamlamak için e-postandaki 6 haneli kodu gir.';

  @override
  String get authWelcomeToDivine => 'Divine\'a Hoş Geldin!';

  @override
  String get authEmailVerified => 'E-postan doğrulandı.';

  @override
  String get authSigningYouIn => 'Giriş yapılıyor';

  @override
  String get authErrorTitle => 'Olamaz.';

  @override
  String get authVerificationFailed =>
      'E-postanı doğrulayamadık.\nLütfen tekrar dene.';

  @override
  String get authStartOver => 'Baştan başla';

  @override
  String get authEmailVerifiedLogin =>
      'E-posta doğrulandı! Devam etmek için giriş yap.';

  @override
  String get authVerificationLinkExpired =>
      'Bu doğrulama bağlantısı artık geçerli değil.';

  @override
  String get authVerificationConnectionError =>
      'E-posta doğrulanamıyor. Lütfen bağlantını kontrol et ve tekrar dene.';

  @override
  String get authTryAgain => 'Tekrar dene';

  @override
  String get authContactSupport => 'Destekle iletişime geç';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email açılamadı';
  }

  @override
  String get authGeneratingConnection => 'Bağlantı oluşturuluyor...';

  @override
  String get authConnectedAuthenticating => 'Bağlandı! Kimlik doğrulanıyor...';

  @override
  String get authConnectionTimedOut => 'Bağlantı zaman aşımı';

  @override
  String get authApproveConnection =>
      'İmzalama uygulamanda bağlantıyı onayladığından emin ol.';

  @override
  String get authConnectionCancelled => 'Bağlantı iptal edildi';

  @override
  String get authConnectionCancelledMessage => 'Bağlantı iptal edildi.';

  @override
  String get authConnectionFailed => 'Bağlantı başarısız';

  @override
  String get authUnknownError => 'Bilinmeyen bir hata oluştu.';

  @override
  String get authNostrConnectStartFailed =>
      'İmzalama uygulamasına ulaşılamadı. Bağlantını kontrol et ve tekrar dene.';

  @override
  String get authNostrConnectInvalidSession =>
      'Bu bağlantı artık geçerli değil. Yeni bir tane oluştur.';

  @override
  String get authNostrConnectSetupFailed =>
      'Az kaldı — girişini tamamlayamadık. Tekrar dene.';

  @override
  String get authUrlCopied => 'URL panoya kopyalandı';

  @override
  String get authConnectToDivine => 'Divine\'a Bağlan';

  @override
  String get authPasteBunkerUrl => 'bunker:// URL\'sini yapıştır';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl =>
      'Geçersiz bunker URL\'si. bunker:// ile başlamalıdır';

  @override
  String get authScanSignerApp => 'Bağlanmak için\nimzalama uygulamanla tara.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Bağlantı bekleniyor... ${seconds}sn';
  }

  @override
  String get authCopyUrl => 'URL\'yi Kopyala';

  @override
  String get authShare => 'Paylaş';

  @override
  String get authAddBunker => 'Bunker ekle';

  @override
  String get authCompatibleSignerApps => 'Uyumlu imzalama uygulamaları';

  @override
  String get authFailedToConnect => 'Bağlanılamadı';

  @override
  String get authResetPasswordTitle => 'Parolayı Sıfırla';

  @override
  String get authResetPasswordSubtitle =>
      'Lütfen yeni parolanı gir. En az 8 karakter olmalıdır.';

  @override
  String get authNewPasswordLabel => 'Yeni Parola';

  @override
  String get authConfirmNewPasswordLabel => 'Yeni parolayı onayla';

  @override
  String get authPasswordTooShort => 'Parola en az 8 karakter olmalı';

  @override
  String get authPasswordTooWeak =>
      'Bu parolayı tahmin etmek çok kolay. En az 8 karakter kullan ve yaygın parolalardan kaçın.';

  @override
  String get authPasswordResetSuccess =>
      'Parola sıfırlama başarılı. Lütfen giriş yap.';

  @override
  String get authPasswordResetFailed => 'Parola sıfırlama başarısız';

  @override
  String get authUnexpectedError =>
      'Beklenmeyen bir hata oluştu. Lütfen tekrar dene.';

  @override
  String get authUpdatePassword => 'Parolayı güncelle';

  @override
  String get authSecureAccountTitle => 'Güvenli hesap';

  @override
  String get authUnableToAccessKeys =>
      'Anahtarlarına erişilemiyor. Lütfen tekrar dene.';

  @override
  String get authRegistrationFailed => 'Kayıt başarısız';

  @override
  String get authRegistrationComplete =>
      'Kayıt tamamlandı. Lütfen e-postanı kontrol et.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'Sıfırlama e-postası gönderilemedi.';

  @override
  String get authSending => 'Gönderiliyor...';

  @override
  String get authSignInButton => 'Giriş yap';

  @override
  String get authVerificationErrorTimeout =>
      'Doğrulama zaman aşımına uğradı. Lütfen tekrar kaydolmayı dene.';

  @override
  String get authVerificationErrorMissingCode =>
      'Doğrulama başarısız — yetkilendirme kodu eksik.';

  @override
  String get authVerificationErrorPollFailed =>
      'Doğrulama başarısız. Lütfen tekrar dene.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Giriş sırasında ağ hatası. Lütfen tekrar dene.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Doğrulama başarısız. Lütfen tekrar kaydolmayı dene.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Giriş başarısız. Lütfen manuel olarak giriş yapmayı dene.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Bu e-posta zaten kayıtlı. Bunun yerine giriş yap.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Kod eşleşmedi. Kontrol edip tekrar dene.';

  @override
  String get authVerificationErrorPinExpired =>
      'Kodun süresi doldu. Yeni kod almak için Tekrar Gönder\'e dokun.';

  @override
  String get authVerificationErrorPinLocked =>
      'Çok fazla deneme. Yeni kod almak için Tekrar Gönder\'e dokun.';

  @override
  String get authVerificationErrorPinFailed =>
      'Kod doğrulanamadı. Lütfen tekrar dene.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Kod girişi şu anda kullanılamıyor. E-postandaki bağlantıya dokun ya da yenisini almak için tekrar gönder.';

  @override
  String get shareSheetSave => 'Kaydet';

  @override
  String get shareSheetRemoveFromSaved => 'Kaydı kaldır';

  @override
  String get shareSheetSaveToGallery => 'Galeriye Kaydet';

  @override
  String get shareSheetSaveWithWatermark => 'Filigranlı Kaydet';

  @override
  String get dmVideoUnavailable => 'Video açılamadı';

  @override
  String get dmVideoSent => 'Video gönderildi';

  @override
  String get dmVideoSendFailed => 'Video gönderilemedi';

  @override
  String get dmVideoSendConnectionLost =>
      'Gönderirken bağlantın koptu. Tekrar dene.';

  @override
  String get dmDraftSendConnectionLost =>
      'Taslağı gönderirken bağlantın koptu. Tekrar dene.';

  @override
  String get dmVideoSendServerError =>
      'Sunucumuzda bir aksilik oldu. Birazdan tekrar dene.';

  @override
  String get dmDraftSendServerError =>
      'Taslak gönderilirken sunucumuzda bir aksilik oldu. Birazdan tekrar dene.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Bu video göndermek için çok büyük. $maxMegabytes MB\'den küçük bir video seç';
  }

  @override
  String get dmAttachClipFromLibrary => 'Kütüphanenden klip';

  @override
  String get dmAttachVideoFromGallery => 'Galerinden video';

  @override
  String get dmAttachDraftFromLibrary => 'Kütüphanenden taslak';

  @override
  String get dmDraftPickerTitle => 'Taslak ekle';

  @override
  String get dmComposerShowEmoji => 'Emojileri göster';

  @override
  String get dmComposerShowKeyboard => 'Klavyeyi göster';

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
  String get dmAttachRecordVideo => 'Video kaydet';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Taslak';

  @override
  String get dmAttachSticker => 'Çıkartma ekle';

  @override
  String get dmSticker => 'Çıkartma';

  @override
  String dmStickerLabel(String name) {
    return 'Çıkartma: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Gönderdiklerini kullanabilirler';

  @override
  String get dmClipBadge => 'Klip';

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
      'Bu klibin Divine ile çekildiği kontrol ediliyor…';

  @override
  String get dmClipNotVerified =>
      'Bunun Divine kamerasıyla çekildiğini doğrulayamadık, bu yüzden kliplerine eklenmedi.';

  @override
  String get dmClipCheckUnavailable =>
      'Bu klip şu an kontrol edilemiyor. Biraz sonra tekrar dene.';

  @override
  String get dmPendingVideoWaiting => 'Bekliyor…';

  @override
  String get dmPendingVideoPreparing => 'Hazırlanıyor…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Yükleniyor $percent';
  }

  @override
  String get dmPendingVideoSending => 'Gönderiliyor…';

  @override
  String get dmPendingVideoRemove => 'Kaldır';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Video gönderiliyor, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Video gönderilemedi';

  @override
  String get dmClipNotVerifiedWarning =>
      'Bu klibin Divine kamerasıyla çekildiğini doğrulayamadık, bu yüzden kendi kliplerine ekleyemezler.';

  @override
  String get dmClipSendAnyway => 'Yine de gönder';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Bir klip doğrulanamadı. Yine de göndermek için sohbeti aç.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Klip henüz gönderilmedi';

  @override
  String get dmAttachReuseNotice =>
      'Gönderdiklerini kendi kliplerine ekleyip paylaşabilirler; seni de kaynak olarak gösterirler.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total klipten $sent tanesi gönderildi. Kalanlar gönderilemedi.',
      one: '$total klipten $sent tanesi gönderildi. Kalanlar gönderilemedi.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Videoyu Kaydet';

  @override
  String get shareSheetAddToClips => 'Kliplere ekle';

  @override
  String get shareSheetNameClipTitle => 'Bu klibi adlandır';

  @override
  String get shareSheetNameClipSubtitle =>
      'Kütüphanende tanıyacağın bir ad seç.';

  @override
  String get shareSheetClipTitleLabel => 'Klip başlığı';

  @override
  String get shareSheetSaveClip => 'Klibi kaydet';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" kliplere kaydedildi';
  }

  @override
  String get shareSheetUntitledClip => 'Başlıksız klip';

  @override
  String get shareSheetAddToClipsFailed => 'Kliplere eklenemedi';

  @override
  String get remixBlockedByCreator =>
      'Bu içerik üreticisi remikse izin vermiyor.';

  @override
  String get remixConsentCheckFailed =>
      'Bu videonun remikslenip remikslenemeyeceği kontrol edilemedi. Tekrar dene.';

  @override
  String get remixStartFailed => 'Remiks başlatılamadı. Tekrar dene.';

  @override
  String get remixNoCameraProofTitle => 'Kamera kanıtı eksik';

  @override
  String get remixNoCameraProofBody =>
      'Bu videonun Divine kamerasıyla çekildiğine dair bir C2PA kanıtı bulamadık. Bu kanıt olmadan videoyu remiksleyemez veya kliplerine ekleyemezsin.';

  @override
  String get libraryClipNoCameraProof =>
      'Bu klibin Divine kamerasıyla çekildiğine dair bir C2PA kanıtı bulamadık. Bu kanıt olmadan klibi kullanamazsın. Klip kütüphanende kalıyor.';

  @override
  String get libraryClipsNoCameraProof =>
      'Bu kliplerden bazılarının Divine kamerasıyla çekildiğine dair bir C2PA kanıtı bulamadık. Onları seçiminden çıkardık. Klipler kütüphanende kalıyor.';

  @override
  String get remixSettingSaveFailed =>
      'Remiks ayarın güncellenemedi. Tekrar dene.';

  @override
  String get remixSettingAllowTitle =>
      'Başkalarının videolarımı remikslemesine izin ver';

  @override
  String get remixSettingAllowSubtitle =>
      'Başkaları videolarını kendi gönderilerinde klip olarak kullanabilir.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return '$name kullanıcısının bir klibini kullanıyor';
  }

  @override
  String get metadataRemixAction => 'Remiksle';

  @override
  String get remixWebAppNudge => 'Remiks Divine uygulamasında yapılır.';

  @override
  String get remixWebGetTheApp => 'Uygulamayı indir';

  @override
  String get metadataRemixesLabel => 'Remiksler';

  @override
  String get metadataReportRemix => 'Bu remiksi bildir';

  @override
  String get shareSheetAddToList => 'Listeye Ekle';

  @override
  String get shareSheetCopy => 'Kopyala';

  @override
  String get shareSheetShareVia => 'Şununla paylaş';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Olay JSON\'u';

  @override
  String get shareSheetEventId => 'Olay Kimliği';

  @override
  String get shareSheetMoreActions => 'Daha fazla işlem';

  @override
  String get shareSheetCrosspost => 'Çapraz Paylaş';

  @override
  String get crosspostSheetTitle => 'Bu videoyu çapraz paylaş';

  @override
  String get crosspostSheetSubtitle =>
      'Bağlı platformlarına gönder. Paylaşım birkaç dakika sürebilir.';

  @override
  String get crosspostStarted =>
      'Diğer platformlarda arka planda paylaşılıyor.';

  @override
  String get crosspostSubmit => 'Çapraz Paylaş';

  @override
  String get crosspostStatusQueued => 'Sırada';

  @override
  String get crosspostStatusUploading => 'Yükleniyor';

  @override
  String get crosspostStatusProcessing => 'İşleniyor';

  @override
  String get crosspostStatusPosted => 'Paylaşıldı';

  @override
  String get crosspostStatusFailed => 'Başarısız';

  @override
  String get crosspostStatusSkipped => 'Atlandı';

  @override
  String get crosspostStatusNeedsReauth => 'Yeniden bağlantı gerekli';

  @override
  String get crosspostViewPost => 'Gönderiyi görüntüle';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Paylaşmaya devam etmek için çapraz paylaşım ayarlarından $platform hesabını yeniden bağla.';
  }

  @override
  String get crosspostReconnect => 'Yeniden Bağla';

  @override
  String get crosspostErrorNotOwner =>
      'Yalnızca kendi videoların çapraz paylaşılabilir.';

  @override
  String get crosspostErrorNotEligible =>
      'Bu video çapraz paylaşım için uygun değil.';

  @override
  String get crosspostErrorNotConnected => 'Bu platform bağlı değil.';

  @override
  String get crosspostErrorUnauthorized =>
      'Hesabını yeniden bağla, sonra tekrar dene.';

  @override
  String get crosspostErrorNetwork =>
      'Çapraz paylaşım servisine ulaşılamadı. Birazdan tekrar dene.';

  @override
  String get crosspostFailedGeneric => 'Çapraz paylaşım başarısız oldu.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Hâlâ çalışıyoruz. Bunu kapatabilirsin — paylaşım arka planda devam edecek.';

  @override
  String get crosspostDone => 'Bitti';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Kamera Rulosuna Kaydedildi';

  @override
  String get watermarkDownloadShare => 'Paylaş';

  @override
  String get watermarkDownloadDone => 'Bitti';

  @override
  String get watermarkDownloadPhotosAccessNeeded =>
      'Fotoğraf Erişimi Gerekiyor';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Videoları kaydetmek için Ayarlar\'dan Fotoğraf erişimine izin ver.';

  @override
  String get watermarkDownloadOpenSettings => 'Ayarları Aç';

  @override
  String get watermarkDownloadNotNow => 'Şimdi Değil';

  @override
  String get watermarkDownloadFailed => 'İndirme Başarısız';

  @override
  String get watermarkDownloadDismiss => 'Kapat';

  @override
  String get watermarkDownloadStageDownloading => 'Video İndiriliyor';

  @override
  String get watermarkDownloadStageWatermarking => 'Filigran Ekleniyor';

  @override
  String get watermarkDownloadStageSaving => 'Kamera Rulosuna Kaydediliyor';

  @override
  String get watermarkDownloadStageDownloadingDesc => 'Video ağdan alınıyor...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Divine filigranı uygulanıyor...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Filigranlı video kamera rulosuna kaydediliyor...';

  @override
  String get instagramStoryShareOpening => 'Instagram Açılıyor';

  @override
  String get instagramStoryShareFailed => 'Instagram\'da paylaşılamadı';

  @override
  String get shareMenuBookmarks => 'Yer İmleri';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count takip seti mevcut';
  }

  @override
  String get peopleListsAddToList => 'Listeye ekle';

  @override
  String get peopleListsEmptyTitle => 'Henüz liste yok';

  @override
  String get peopleListsEmptySubtitle =>
      'Kişileri gruplamaya başlamak için bir liste oluştur.';

  @override
  String get peopleListsNewListTitle => 'Yeni liste';

  @override
  String get peopleListsRouteTitle => 'Kişi listesi';

  @override
  String get peopleListsListNameLabel => 'Liste adı';

  @override
  String get peopleListsListNameHint => 'Yakın arkadaşlar';

  @override
  String get peopleListsCreateButton => 'Oluştur';

  @override
  String get peopleListsAddPeopleTitle => 'Kişi ekle';

  @override
  String get peopleListsAddPeopleTooltip => 'Kişi ekle';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Listeye kişi ekle';

  @override
  String get peopleListsListNotFoundTitle => 'Liste bulunamadı';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Liste bulunamadı. Silinmiş olabilir.';

  @override
  String get peopleListsListDeletedSubtitle => 'Bu liste silinmiş olabilir.';

  @override
  String get peopleListsNoPeopleTitle => 'Bu listede kişi yok';

  @override
  String get peopleListsNoPeopleSubtitle => 'Başlamak için kişi ekle';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Henüz video yok';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Liste üyelerinin videoları burada görünecek';

  @override
  String get peopleListsFailedToLoadVideos => 'Videolar yüklenemedi';

  @override
  String get peopleListsVideoNotAvailable => 'Video kullanılamıyor';

  @override
  String get peopleListsErrorLoadingVideos =>
      'Videolar yüklenirken hata oluştu';

  @override
  String get peopleListsNoPeopleToAdd => 'Eklenecek kişi bulunamadı.';

  @override
  String peopleListsAddToListName(String name) {
    return '$name listesine ekle';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Kişiler yüklenemedi. Lütfen tekrar dene.';

  @override
  String get peopleListsAddPeopleRetry => 'Tekrar dene';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listede',
      one: '1 listede',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '$name kaldırılsın mı?';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'Bu kişi listeden kaldırılacak.';

  @override
  String get peopleListsRemove => 'Kaldır';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name listeden kaldırıldı';
  }

  @override
  String get peopleListsUndo => 'Geri al';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return '$name profili. Kaldırmak için uzun bas.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return '$name profilini görüntüle';
  }

  @override
  String get shareMenuEditVideo => 'Videoyu Düzenle';

  @override
  String get shareMenuDeleteVideo => 'Videoyu Sil';

  @override
  String shareMenuVideoCount(int count) {
    return '$count video';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Bu video Divine\'dan kalıcı olarak silinir. Diğer röleleri kullanan üçüncü taraf Nostr istemcilerinde hâlâ görünebilir.';

  @override
  String get shareMenuCancel => 'İptal';

  @override
  String get shareMenuDelete => 'Sil';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Silme henüz hazır değil. Birazdan tekrar dene.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Yalnızca kendi videolarını silebilirsin.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Tekrar giriş yap, sonra silmeyi dene.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Silme isteği imzalanamadı. Tekrar dene.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Röle bu silme isteğini kabul etmedi. Birazdan tekrar dene.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Röleye ulaşılamadı. Bağlantını kontrol edip tekrar dene.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Silindi. Tüm relay\'ler onaylamadı, bu yüzden başka uygulamalarda hâlâ görünebilir.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Bu video silinemedi. Tekrar dene.';

  @override
  String get shareMenuUpdate => 'Güncelle';

  @override
  String get shareMenuChangeCover => 'Kapağı Değiştir';

  @override
  String get shareMenuVideoUpdated => 'Video başarıyla güncellendi';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count katılımcı daveti gönderilmedi.',
      one: '1 katılımcı daveti gönderilmedi.',
    );
    return 'Video güncellendi, ancak $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Tekrar giriş yap, sonra yeniden dene.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Bu videonun oynatılabilir bir kaynağı yok, bu yüzden düzenlenemiyor.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Değişiklik imzalanamadı. Tekrar dene.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Relay değişikliği kabul etmedi. Birazdan tekrar dene.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Bu video başka bir cihazda değişti ve artık çok fazla etiketi ya da işbirlikçisi var. Tekrar aç ve birkaçını kaldır.';

  @override
  String get videoUpdateErrorGeneric => 'Bu video güncellenemedi. Tekrar dene.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Video Silinsin mi?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Video kaldırılıyor…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video silindi.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video silindi. Her yerden kaybolması biraz zaman alabilir.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video silindi. Bazı kopyalar hâlâ erişilebilir olabilir.';

  @override
  String get authSessionExpired =>
      'Oturumun sona erdi. Lütfen tekrar giriş yap.';

  @override
  String get authAccountRestoreFailed =>
      'Bu cihazda o hesabın kilidini açamadık. Tekrar giriş yap.';

  @override
  String get authSignInFailed => 'Giriş başarısız. Lütfen tekrar dene.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Web kimlik doğrulaması güvenli modda desteklenmiyor. Güvenli anahtar yönetimi için lütfen mobil uygulamayı kullan.';

  @override
  String get webAuthEnterBunkerUri => 'Lütfen bir bunker URI\'si gir';

  @override
  String get webAuthConnectTitle => 'Divine\'a Bağlan';

  @override
  String get webAuthChooseMethod =>
      'Tercih ettiğin Nostr kimlik doğrulama yöntemini seç';

  @override
  String get webAuthBrowserExtension => 'Tarayıcı Uzantısı';

  @override
  String get webAuthRecommended => 'ÖNERİLEN';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Uzak bir imzalayıcıya bağlan';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Panodan yapıştır';

  @override
  String get webAuthConnectToBunker => 'Bunker\'a Bağlan';

  @override
  String get webAuthNewToNostr => 'Nostr\'da yeni misin?';

  @override
  String get webAuthNostrHelp =>
      'En kolay deneyim için Alby veya nos2x gibi bir tarayıcı uzantısı yükle veya güvenli uzaktan imzalama için nsec bunker kullan.';

  @override
  String get soundsTitle => 'Sesler';

  @override
  String get soundsSearchHint => 'Ses ara...';

  @override
  String get soundsSearchResults => 'Arama Sonuçları';

  @override
  String get soundsNoSoundsFound => 'Hiç ses bulunamadı';

  @override
  String get soundsNoSoundsFoundDescription => 'Farklı bir arama terimi dene';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ses bulundu',
      one: '$count ses bulundu',
      zero: 'Hiç ses bulunamadı',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Seslere kaydedildi';

  @override
  String get soundsAlreadySavedToLibrary => 'Zaten Seslerde';

  @override
  String get soundsSavedEmptyTitle => 'Henüz kaydedilmiş ses yok';

  @override
  String get soundsSavedEmptyDescription =>
      'Bir videonun sesini aç ve burada saklamak için Kaydet\'e dokun.';

  @override
  String get soundsAddSound => 'Ses ekle';

  @override
  String get soundsAddSoundHint => 'Bir dosya içe aktar ya da kendin kaydet';

  @override
  String get soundsAddSharePublicly => 'Herkese açık paylaş';

  @override
  String get soundsAddPromptDescription =>
      'Bir ses dosyası seç ya da ses kaydet. Seslerim\'de gizli tut ya da Divine\'daki herkes kullanabilsin diye paylaş.';

  @override
  String get soundsRecordAction => 'Ses kaydet';

  @override
  String get soundsRecordAgainAction => 'Yeniden kaydet';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Kayıt $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Ses kaydetmek için mikrofon erişimine izin ver.';

  @override
  String get soundsRecordFailed => 'Kayıt yapılamadı. Tekrar dene.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Paylaşmak için sesine bir başlık ver.';

  @override
  String get soundsShareCoverLabel => 'Kapak';

  @override
  String get soundsShareCoverDescription =>
      'İsteğe bağlı. İnsanlar ses seçerken senin sesinin yanında görür.';

  @override
  String get soundsShareCoverAdd => 'Kapak ekle';

  @override
  String get soundsShareCoverReplace => 'Değiştir';

  @override
  String get soundsShareCoverRemove => 'Kapağı kaldır';

  @override
  String get soundsShareCoverSheetTitle => 'Ses kapağı';

  @override
  String get soundsImportUnsupportedFormat =>
      'Bu dosya türü desteklenmiyor. MP3, M4A, AAC, WAV veya FLAC dene.';

  @override
  String get soundsImportUnreadable => 'Bu ses dosyası okunamadı.';

  @override
  String get soundsAddSilent =>
      'Bu seste hiçbir şey duyulmuyor, bu yüzden eklenemez.';

  @override
  String get soundsImportAccountChanged =>
      'Hesap değiştirdin, bu yüzden ses eklenmedi.';

  @override
  String get soundsRemoveSavedSound => 'Sesi kaldır';

  @override
  String get savedSoundSaveAction => 'Kaydet';

  @override
  String get savedSoundPausePreviewAction => 'Önizlemeyi duraklat';

  @override
  String get savedSoundResumePreviewAction => 'Önizlemeye devam et';

  @override
  String get savedSoundDetailsSheetTitle => 'Ses ayrıntıları';

  @override
  String get savedSoundRemoveConfirmTitle => 'Bu ses kaldırılsın mı?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Kitaplığından kaybolur, ama onu kullanan herhangi bir videodan tekrar kaydedebilirsin.';

  @override
  String get soundsRemovedFromLibrary => 'Seslerden kaldırıldı';

  @override
  String get soundsSaveFailed => 'O ses kaydedilemedi. Tekrar dene.';

  @override
  String get soundsRemoveFailed => 'O ses kaldırılamadı. Tekrar dene.';

  @override
  String get soundSyncStatusFailed =>
      'Sesleriniz eşitlenemedi. Tekrar deneyeceğiz.';

  @override
  String get soundSyncStatusLocked =>
      'Eşitlenen kitaplığınız bu cihazda açılamıyor.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Daha fazla seçenek';

  @override
  String profileBlockedUser(String name) {
    return '$name engellendi';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name engeli kaldırıldı';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$name takipten çıkarıldı';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Videoların yüklenemedi';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Videolar yüklenemedi';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Bağlantını kontrol edip tekrar dene.';

  @override
  String get profileVideosLoadFailedRetry => 'Tekrar dene';

  @override
  String get profileFeedLoadMoreError =>
      'Daha fazla video yüklenemedi. Yenilemek için aşağı çek.';

  @override
  String get notificationsTabAll => 'Tümü';

  @override
  String get notificationsTabLikes => 'Beğeniler';

  @override
  String get notificationsTabComments => 'Yorumlar';

  @override
  String get notificationsTabFollows => 'Takipler';

  @override
  String get notificationsTabReposts => 'Yeniden Paylaşımlar';

  @override
  String get notificationsFailedToLoad => 'Bildirimler yüklenemedi';

  @override
  String get notificationsRetry => 'Tekrar Dene';

  @override
  String get notificationsRefreshError =>
      'Yenileme başarısız — mevcut olanlar gösteriliyor';

  @override
  String get notificationsUnreadPrefix => 'Okunmamış bildirim';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count okunmamış bildirim',
      one: '1 okunmamış bildirim',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return '$displayName profilini görüntüle';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Profilleri görüntüle';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return '$title için video küçük resmi';
  }

  @override
  String get notificationsVideoThumbnail => 'Video küçük resmi';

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
  String get notificationsVideoUnavailable => 'Video kullanılamıyor';

  @override
  String get feedFailedToLoadVideos => 'Videolar yüklenemedi';

  @override
  String get feedRetry => 'Tekrar Dene';

  @override
  String get feedNoFollowedUsers =>
      'Takip edilen kullanıcı yok.\nVideolarını burada görmek için birini takip et.';

  @override
  String get feedModeForYou => 'Senin için';

  @override
  String get feedModeNew => 'Yeni';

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
  String get feedModeFollowing => 'Takip';

  @override
  String get feedModeClassics => 'Klasikler';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Akış modu: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Video yazarı: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Yazar avatarı';

  @override
  String get userAvatarLabel => 'Profil avatarı';

  @override
  String userAvatarNamedLabel(String name) {
    return '$name avatarı';
  }

  @override
  String get feedFilteredTitle => 'Gösterilecek video kalmadı';

  @override
  String get feedHiddenCamera =>
      'Yalnızca kamerayla çekildiğini doğruladığımız videoları görüyorsun. Bu videolar için bunu doğrulayamadık.';

  @override
  String get feedHiddenHost =>
      'Yalnızca Divine\'de barındırılan videoları görüyorsun. Bu videolar başka bir yerde barındırılıyor.';

  @override
  String get feedHiddenShape =>
      'Yalnızca kare videoları görüyorsun. Bu videoların biçimi farklı.';

  @override
  String get feedHiddenLabels =>
      'İçerik ve güvenlik filtreleri burada videoları gizledi.';

  @override
  String get feedHiddenBlocked =>
      'Engelleme veya sessize alma ayarları burada videoları gizledi.';

  @override
  String get feedHiddenUnavailable =>
      'Bu videolar artık mevcut değil veya bu cihazda oynatılamıyor. Başka bir akış dene.';

  @override
  String get feedReviewSettings => 'Ayarları gözden geçir';

  @override
  String get feedForYouEmpty =>
      'Sana Özel akışın boş.\nVideolar keşfet ve içerik üreticileri takip ederek akışını şekillendir.';

  @override
  String get feedFollowingNothingNew =>
      'Takip ettiğin kişilerden yeni bir şey yok.\nBeğendiğin daha fazla içerik üreticisini bulup takip et.';

  @override
  String get feedFollowingAllSeen =>
      'Her şeyi gördün.\nTakip ettiğin kişilerin tüm videolarını izledin.';

  @override
  String get feedFollowingShowSeen => 'Tekrar izle';

  @override
  String get feedLatestEmpty =>
      'Henüz yeni video yok.\nYakında tekrar kontrol et.';

  @override
  String get feedClassicEmpty =>
      'Henüz klasik yok.\nYakında tekrar kontrol et.';

  @override
  String get feedExploreVideos => 'Videoları Keşfet';

  @override
  String get feedLoadingMore => 'Daha fazla video yükleniyor…';

  @override
  String get feedRefreshed => 'Akış yenilendi';

  @override
  String get uploadUploadingVideo => 'Video yükleniyor';

  @override
  String get postPublishConfirmationTitle => 'Profiline yayınlandı';

  @override
  String get postPublishConfirmationView => 'Görüntüle';

  @override
  String get postPublishConfirmationShare => 'Paylaş';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Az önce yayınladığın videonun küçük resmi';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Bu loop\'u $platforms hesabına da gönderelim mi?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Bir kez paylaş, $platform hesabında da görün.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Otomatik olarak $platforms hesabına gidiyor.';
  }

  @override
  String get userSearchNoResults => 'Kullanıcı bulunamadı';

  @override
  String get userPickerFilterByNameHint => 'Ada göre filtrele...';

  @override
  String get userPickerSearchByNameHint => 'Ada göre ara...';

  @override
  String get userPickerClearSearchSemantics => 'Aramayı temizle';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name zaten eklendi';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '$name seç';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '$name kaldır';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Ekibin dışarıda';

  @override
  String get userPickerEmptyFollowListBody =>
      'Aynı frekansta olduğun kişileri takip et. Onlar da seni takip ettiğinde birlikte üretim yapabilirsiniz.';

  @override
  String get userPickerGoBack => 'Geri dön';

  @override
  String get userPickerTypeNameToSearch => 'Aramak için bir isim yaz';

  @override
  String get userPickerUnavailable =>
      'Kullanıcı araması kullanılamıyor. Lütfen daha sonra tekrar dene.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Arama başarısız oldu. Lütfen tekrar dene.';

  @override
  String get forgotPasswordTitle => 'Parolayı Sıfırla';

  @override
  String get forgotPasswordDescription =>
      'E-posta adresini gir, parolanı sıfırlamak için sana bir bağlantı gönderelim.';

  @override
  String get forgotPasswordEmailLabel => 'E-posta Adresi';

  @override
  String get forgotPasswordCancel => 'İptal';

  @override
  String get forgotPasswordSendLink => 'Sıfırlama Bağlantısı Gönder';

  @override
  String get ageVerificationContentWarning => 'İçerik Uyarısı';

  @override
  String get ageVerificationTitle => 'Yaş Doğrulama';

  @override
  String get ageVerificationAdultDescription =>
      'Bu içerik potansiyel olarak yetişkin içeriği barındırmak üzere işaretlendi. Görüntülemek için 18 yaş veya üzerinde olmalısın.';

  @override
  String get ageVerificationCreationDescription =>
      'Kamerayı kullanmak ve içerik oluşturmak için en az 16 yaşında olmalısın.';

  @override
  String get ageVerificationAdultQuestion => '18 yaşında veya üzerinde misin?';

  @override
  String get ageVerificationCreationQuestion =>
      '16 yaşında veya üzerinde misin?';

  @override
  String get ageVerificationNo => 'Hayır';

  @override
  String get ageVerificationYes => 'Evet';

  @override
  String get navHome => 'Ana Sayfa';

  @override
  String get navExplore => 'Keşfet';

  @override
  String get navInbox => 'Gelen Kutusu';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'hata bildirmek';

  @override
  String get navMyProfile => 'Profilim';

  @override
  String get navNotifications => 'Bildirimler';

  @override
  String get navOpenCamera => 'Kamerayı aç';

  @override
  String get navExploreClassics => 'Klasikler';

  @override
  String get navExploreTrending => 'Trend';

  @override
  String get navExploreForYou => 'Sana Özel';

  @override
  String get navExploreLists => 'Listeler';

  @override
  String get routeErrorTitle => 'Hata';

  @override
  String get routeInvalidHashtag => 'Geçersiz etiket';

  @override
  String get routeInvalidConversationId => 'Geçersiz sohbet kimliği';

  @override
  String get routeInvalidRequestId => 'Geçersiz istek kimliği';

  @override
  String get routeInvalidListId => 'Geçersiz liste kimliği';

  @override
  String get routeInvalidUserId => 'Geçersiz kullanıcı kimliği';

  @override
  String get routeInvalidVideoId => 'Geçersiz video kimliği';

  @override
  String get routeInvalidSoundId => 'Geçersiz ses kimliği';

  @override
  String get routeInvalidQuestion => 'Geçersiz soru bağlantısı';

  @override
  String get routeInvalidCategory => 'Geçersiz kategori';

  @override
  String get routeNoVideosToDisplay => 'Gösterilecek video yok';

  @override
  String get routeGoHome => 'Ana sayfaya git';

  @override
  String get routeInvalidProfileId => 'Geçersiz profil kimliği';

  @override
  String get routeUnknownPath => 'Bu sayfa uygulamada yok.';

  @override
  String get routeDefaultListName => 'Liste';

  @override
  String get supportTitle => 'Destek Merkezi';

  @override
  String get supportContactSupport => 'Destekle İletişime Geç';

  @override
  String get supportAppealEmailSubject => 'Hesap kararına itiraz';

  @override
  String get supportAppealEmailBody =>
      'Hesabımla ilgili kararı yeniden değerlendirmenizi rica ediyorum.\n\nKullanıcı adım (isteğe bağlı)\n\nNe oldu';

  @override
  String get supportContactSupportSubtitle =>
      'Bir sohbet başlat veya geçmiş mesajları gör';

  @override
  String get supportReportBug => 'Hata Bildir';

  @override
  String get supportReportBugSubtitle => 'Uygulamayla ilgili teknik sorunlar';

  @override
  String get supportRequestFeature => 'Özellik İste';

  @override
  String get supportRequestFeatureSubtitle =>
      'Bir iyileştirme veya yeni özellik öner';

  @override
  String get supportSaveLogs => 'Günlükleri Kaydet';

  @override
  String get supportSaveLogsSubtitle =>
      'Manuel göndermek için günlükleri dosyaya aktar';

  @override
  String get supportClearLogs => 'Günlükleri temizle';

  @override
  String get supportClearLogsSubtitle =>
      'Kaydedilen günlükleri sil ve sıfırdan başla';

  @override
  String get supportClearLogsConfirmTitle =>
      'Kaydedilen günlükler temizlensin mi?';

  @override
  String get supportClearLogsConfirmButton => 'Temizle';

  @override
  String get supportLogsCleared => 'Günlükler temizlendi';

  @override
  String get supportFaq => 'SSS';

  @override
  String get supportFaqSubtitle => 'Sık sorulan sorular ve cevapları';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Ebeveynlerin ve gençlerin sağlıklı çevrimiçi alışkanlıklar kazanmasına yardımcı oluyoruz';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'Hesapları yaşa göre nasıl ele alıyoruz';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Doğrulama ve gerçeklik hakkında bilgi edin';

  @override
  String get supportLoginRequired => 'Destekle iletişime geçmek için giriş yap';

  @override
  String get supportExportingLogs => 'Günlükler dışa aktarılıyor...';

  @override
  String get supportExportLogsFailed => 'Günlükler dışa aktarılamadı';

  @override
  String get supportNoLogsToExport =>
      'Henüz günlük yok — uygulama her açıldığında sıfırdan başlarlar. Sorunu yeniden oluştur, ardından uygulamayı yeniden başlatmadan geri dön.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Günlükler aktarıldı. Paylaştığın uygulamayı kontrol et.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Günlükler $path konumuna kaydedildi';
  }

  @override
  String get supportRevealLogsAction => 'Klasörde göster';

  @override
  String get supportCouldNotOpenMessages => 'Destek mesajları açılamadı';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageName açılamadı';
  }

  @override
  String get reportWhyReporting => 'Bu içeriği neden bildiriyorsun?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine, içerik bildirimlerine 24 saat içinde içeriği kaldırarak ve söz konusu içeriği sağlayan kullanıcıyı çıkararak işlem yapar.';

  @override
  String get reportPrivateNotice =>
      'Bu bildirim gizli olarak Divine moderasyon ekibine gider. Herkese açık olarak yayınlanmaz.';

  @override
  String get reportIncludeMessageTitle => 'Bu mesajı ekle';

  @override
  String get reportIncludeMessageDescription =>
      'Divine moderasyon ekibi bunu görecek. Gizli kalır ve herkese açık olarak yayınlanmaz.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Bu mesaj eklenemeyecek kadar uzun. “$optionTitle” işaretini kaldırıp tekrar dene.';
  }

  @override
  String get reportDetailsTooLong =>
      'Ayrıntıların gönderilemeyecek kadar uzun. Kısaltıp tekrar dene.';

  @override
  String get reportBlockUser => 'Bu kullanıcıyı engelle';

  @override
  String get reportCancel => 'İptal';

  @override
  String get reportSubmit => 'Bildir';

  @override
  String get reportSelectReason =>
      'Lütfen bu içeriği bildirmek için bir sebep seç';

  @override
  String get reportOtherRequiresDetails =>
      '«Diğer»i seçtiğinde lütfen sorunu açıkla';

  @override
  String get reportDetailsRequired => 'Lütfen sorunu açıkla';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Yalnızca metin — buraya fotoğraf veya GIF eklenemez.';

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
  String get reportReasonSpam => 'Spam veya İstenmeyen İçerik';

  @override
  String get reportReasonSpamSubtitle => 'İstenmeyen veya tekrarlayan içerik';

  @override
  String get reportReasonImpersonation => 'Başkasının kimliğine bürünme';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Başka biriymiş gibi davranma';

  @override
  String get reportReasonHarassment => 'Taciz, Zorbalık veya Tehdit';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Zararlı ve istenmeyen yanıtlar veya bahsetmeler';

  @override
  String get reportReasonViolence => 'Şiddet veya Aşırı İçerik';

  @override
  String get reportReasonViolenceSubtitle =>
      'Şiddet, aşırılıkçı veya zararlı içerik';

  @override
  String get reportReasonSexualContent => 'Cinsel veya Yetişkin İçerik';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Çıplaklık, porno veya müstehcen içerik';

  @override
  String get reportReasonCopyright => 'Telif Hakkı İhlali';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Fikri mülkiyetin izinsiz kullanımı';

  @override
  String get reportReasonFalseInfo => 'Yanlış Bilgi';

  @override
  String get reportReasonFalseInfoSubtitle => 'Yanıltıcı veya yanlış iddialar';

  @override
  String get reportReasonChildSafety => 'Çocuk Güvenliği İhlali';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Reşit olmayanların güvenliğiyle ilgili genel endişeler';

  @override
  String get reportReasonCsam => 'Çocuğa yönelik cinsel istismar';

  @override
  String get reportReasonCsamSubtitle =>
      'Reşit olmayanlara yönelik cinsel istismarı gösteren içerik';

  @override
  String get reportReasonUnderageUser =>
      'Kullanıcı 16 Yaşından Küçük Görünüyor';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Hesap sahibi reşit değil gibi görünüyor';

  @override
  String get reportReasonAiGenerated => 'Yapay Zeka Üretimi İçerik';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Yapay zeka tarafından oluşturulduğundan şüphelenilen içerik';

  @override
  String get reportReasonOther => 'Diğer Politika İhlali';

  @override
  String get reportReasonOtherSubtitle => 'Yukarıda listelenmeyen ihlaller';

  @override
  String get reportFailed => 'İçerik bildirilemedi. Lütfen tekrar dene.';

  @override
  String get reportReceivedTitle => 'Bildirim kaydedildi';

  @override
  String get reportReceivedThankYou =>
      'Divine\'ı güvenli tutmaya yardımcı olduğun için teşekkürler.';

  @override
  String get reportReceivedReviewNotice =>
      'İnternete bağlandığında otomatik olarak göndereceğiz. Ekibimiz bildirimini inceleyecek ve uygun adımı atacak. Direkt mesaj yoluyla güncelleme alabilirsin.';

  @override
  String get reportContactModeration => 'Moderasyon ekibine mesaj gönder';

  @override
  String get reportLearnMoreAt => 'Daha fazla bilgi:';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Kapat';

  @override
  String listVideoCount(int count) {
    return '$count video';
  }

  @override
  String listByAuthor(String name) {
    return '$name tarafından';
  }

  @override
  String get listDone => 'Bitti';

  @override
  String get listErrorLoading => 'Listeler yüklenirken hata';

  @override
  String get listCreateNewList => 'Yeni Liste Oluştur';

  @override
  String get listTypeSheetTitle => 'Yeni liste';

  @override
  String get listTypeVideoList => 'Video listesi';

  @override
  String get listTypePeopleList => 'Kişi listesi';

  @override
  String get listNewPeopleList => 'Yeni kişi listesi';

  @override
  String get listNameLabel => 'Liste Adı';

  @override
  String get listDescriptionLabel => 'Açıklama (opsiyonel)';

  @override
  String get listPrivateListSubtitle =>
      'Videolar gizli kalır. Ad, açıklama, etiketler ve kapak görünür kalır.';

  @override
  String get listVisibilityPublic => 'Herkese açık';

  @override
  String get listVisibilityPrivate => 'Özel';

  @override
  String get profileListsEmpty =>
      'Henüz liste yok. Bir arada tutmak istediğin döngüler için bir tane oluştur.';

  @override
  String get seriesCoverLabel => 'Kapak';

  @override
  String get seriesCoverPickerTitle => 'Kapak seç';

  @override
  String get seriesEditInfoAction => 'Seri bilgilerini düzenle';

  @override
  String get seriesNameLabel => 'Seri Adı';

  @override
  String get seriesMakePublicSubtitle => 'Başkaları bu seriyi görebilsin';

  @override
  String get seriesSaveVideoAction => 'Tek video olarak kaydet';

  @override
  String get seriesSaveVideoBody => 'Tüm bölümlerin art arda, tek bir videoda.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Şu anda $total bölümden yalnızca $available tanesi kullanılabilir. Diğerleri videoda olmayacak.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Bölümler indiriliyor: $done/$total';
  }

  @override
  String get seriesSaveVideoJoining => 'Bölümlerin birleştiriliyor';

  @override
  String get seriesSaveVideoKeepOpen => 'Bitene kadar Divine\'ı açık tut.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Bölümlerin hepsi indirilemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get seriesSaveVideoFailed =>
      'Serin tek video olarak kaydedilemedi. Tekrar dene.';

  @override
  String get seriesEditVideoAction => 'Kaydetmeden önce düzenle';

  @override
  String get seriesEditVideoPreparing => 'Bölümlerin hazırlanıyor';

  @override
  String get seriesEditVideoFailed =>
      'Serin düzenleyicide açılamadı. Tekrar dene.';

  @override
  String get seriesDeleteAction => 'Seriyi sil';

  @override
  String get seriesDeleteConfirmTitle => 'Seri silinsin mi?';

  @override
  String get seriesDeleteConfirmBody =>
      'Bu, seriyi rölelerden kaldırır. Serideki videolar silinmez.';

  @override
  String get seriesDeleteFailed => 'Seri silinemedi';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Kaydettiğinde seçtiğin kapak kaldırılır. Bölüm listesini yalnızca sen görebilirsin. Ad, açıklama ve etiketler görünür kalır.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Kaydettiğinde seçtiğin kapak kaldırılır. Bölüm listesi şifrelenir, böylece listeyi yalnızca sen görebilirsin. Ad, açıklama ve etiketler görünür kalır. Daha önce paylaşılan kopyalar kalabilir.';

  @override
  String get seriesEditTitle => 'Seriyi düzenle';

  @override
  String get listEditTitle => 'Listeyi düzenle';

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
  String get listShareButton => 'Paylaş';

  @override
  String get listManageButton => 'Yönet';

  @override
  String get peopleListsManagePeopleButton => 'Kişileri yönet';

  @override
  String get listShareFailed => 'Bu liste paylaşılamadı. Tekrar dene.';

  @override
  String get listSave => 'Kaydet';

  @override
  String get listContinue => 'Devam';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'Bu liste güncellenemedi. Tekrar dene.';

  @override
  String get listMakePrivateTitle => 'Bu liste özel yapılsın mı?';

  @override
  String get listMakePrivateWarning =>
      'Videolar şifrelenir, böylece onları yalnızca sen görürsün. Ad, açıklama, etiketler ve kapak görünür kalır; daha önce paylaşılan kopyalar kalabilir.';

  @override
  String get listMakePublicTitle => 'Bu liste herkese açık yapılsın mı?';

  @override
  String get listMakePublicWarning =>
      'Bağlantıya sahip herkes bu listeyi ve videolarını görebilir.';

  @override
  String listShareSubject(String name) {
    return 'Divine\'da $name';
  }

  @override
  String get listCreate => 'Oluştur';

  @override
  String get listCreateFailed => 'Liste oluşturulamadı';

  @override
  String get keyManagementTitle => 'Nostr Anahtarları';

  @override
  String get keyManagementWhatAreKeys => 'Nostr anahtarları nedir?';

  @override
  String get keyManagementExplanation =>
      'Nostr kimliğin bir kriptografik anahtar çiftidir:\n\n• Açık anahtarın (npub) kullanıcı adın gibidir - gönül rahatlığıyla paylaş\n• Özel anahtarın (nsec) parolan gibidir - gizli tut!\n\nnsec\'in herhangi bir Nostr uygulamasında hesabına erişmeni sağlar.';

  @override
  String get keyManagementImportTitle => 'Mevcut Anahtarı İçe Aktar';

  @override
  String get keyManagementImportSubtitle =>
      'Zaten bir Nostr hesabın mı var? Özel anahtarını (nsec) yapıştırarak burada eriş.';

  @override
  String get keyManagementImportButton => 'Anahtarı İçe Aktar';

  @override
  String get keyManagementImportWarning => 'Bu mevcut anahtarını değiştirecek!';

  @override
  String get keyManagementBackupTitle => 'Anahtarını Yedekle';

  @override
  String get keyManagementBackupSubtitle =>
      'Hesabını diğer Nostr uygulamalarında kullanmak için özel anahtarını (nsec) kaydet.';

  @override
  String get keyManagementCopyNsec => 'Özel Anahtarımı (nsec) Kopyala';

  @override
  String get keyManagementNeverShare => 'nsec\'ini asla kimseyle paylaşma!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Anahtarın bu cihazda değil, Divine\'ın giriş servisinde tutuluyor. Şifreni onayla, biz de anahtarı getirelim.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Anahtarın Divine\'ın giriş servisinde tutuluyor. Hesap şifreni gir, biz de getirelim.';

  @override
  String get keyManagementKeycastCopyKey => 'Anahtarı kopyala';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Cihazın kopyalamayı engelledi, bu yüzden anahtarın panoya ulaşmadı.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Şifre eşleşmiyor. Tekrar dene.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Çok fazla deneme oldu. Bunu kapat ve baştan başla.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Çok fazla anahtar isteği oldu. Birkaç dakika bekleyip tekrar dene.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Oturumun sona erdi. Anahtarını kopyalamak için tekrar giriş yap.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Anahtarını kopyalamadan önce e-posta adresini doğrula.';

  @override
  String get keyManagementKeycastDenied =>
      'Bu hesabın anahtarlarını Divine yönetiyor, bu yüzden burada kopyalanamaz.';

  @override
  String get keyManagementKeycastNoKey =>
      'Bu hesap için kayıtlı bir anahtar yok.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Giriş servisine ulaşılamadı. Lütfen tekrar dene.';

  @override
  String get keyManagementRestrictedTitle =>
      'Anahtarların Divine tarafından yönetiliyor';

  @override
  String get keyManagementRestrictedBody =>
      'Hesabını güvende tutmak için anahtar yedekleme ve farklı bir anahtar içe aktarma burada kullanılamıyor.';

  @override
  String get keyManagementPasteKey => 'Lütfen özel anahtarını yapıştır';

  @override
  String get keyManagementInvalidFormat =>
      'Geçersiz anahtar formatı. \"nsec1\" ile başlamalı';

  @override
  String get keyManagementConfirmImportTitle => 'Bu Anahtar İçe Aktarılsın mı?';

  @override
  String get keyManagementConfirmImportBody =>
      'Bu mevcut kimliğini içe aktarılan kimlikle değiştirecek.\n\nÖnce yedeklemediysen mevcut anahtarın kaybolacak.';

  @override
  String get keyManagementImportConfirm => 'İçe Aktar';

  @override
  String get keyManagementImportSuccess => 'Anahtar başarıyla içe aktarıldı!';

  @override
  String get keyManagementImportFailed =>
      'Anahtar içe aktarılamadı. Lütfen tekrar dene.';

  @override
  String get keyManagementExportSuccess =>
      'Özel anahtar panoya kopyalandı!\n\nGüvenli bir yerde sakla.';

  @override
  String get keyManagementExportFailed =>
      'Anahtar dışa aktarılamadı. Lütfen tekrar dene.';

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
  String get keyManagementYourPublicKeyLabel => 'Açık anahtarın (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Açık anahtarı kopyala';

  @override
  String get keyManagementPublicKeyCopied => 'Açık anahtar kopyalandı';

  @override
  String get saveOriginalSavedToCameraRoll => 'Kamera Rulosuna Kaydedildi';

  @override
  String get saveOriginalShare => 'Paylaş';

  @override
  String get saveOriginalDone => 'Bitti';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Fotoğraf Erişimi Gerekiyor';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Videoları kaydetmek için Ayarlar\'dan Fotoğraf erişimine izin ver.';

  @override
  String get saveOriginalOpenSettings => 'Ayarları Aç';

  @override
  String get saveOriginalNotNow => 'Şimdi Değil';

  @override
  String get saveOriginalDownloadFailed => 'İndirme Başarısız';

  @override
  String get saveOriginalDismiss => 'Kapat';

  @override
  String get saveOriginalDownloadingVideo => 'Video İndiriliyor';

  @override
  String get saveOriginalSavingToCameraRoll => 'Kamera Rulosuna Kaydediliyor';

  @override
  String get saveOriginalFetchingVideo => 'Video ağdan alınıyor...';

  @override
  String get saveOriginalSavingVideo =>
      'Orijinal video kamera rulosuna kaydediliyor...';

  @override
  String get soundTitle => 'Ses';

  @override
  String get soundOriginalSound => 'Orijinal ses';

  @override
  String get soundSourceVideo => 'Kaynak video';

  @override
  String get soundNoVideosYet => 'Henüz video yok';

  @override
  String get soundBeFirstToUse => 'Bu sesi kullanan ilk kişi ol!';

  @override
  String get soundFailedToLoadVideos => 'Videolar yüklenemedi';

  @override
  String get soundRetry => 'Tekrar Dene';

  @override
  String get soundVideosUnavailable => 'Videolar kullanılamıyor';

  @override
  String get soundCouldNotLoadDetails => 'Video ayrıntıları yüklenemedi';

  @override
  String get soundPreview => 'Önizleme';

  @override
  String get soundStop => 'Durdur';

  @override
  String get soundUseSound => 'Sesi Kullan';

  @override
  String get soundNoVideoCount => 'Henüz video yok';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count video';
  }

  @override
  String get soundUnableToPreview => 'Ses önizlenemiyor - ses mevcut değil';

  @override
  String get soundPreviewFailed => 'Önizleme oynatılamadı. Lütfen tekrar dene.';

  @override
  String get soundViewSource => 'Kaynağı gör';

  @override
  String get soundCreditEdited => 'düzenlendi';

  @override
  String get soundCloseTooltip => 'Kapat';

  @override
  String get legalTitle => 'Yasal';

  @override
  String get legalTermsOfService => 'Hizmet Şartları';

  @override
  String get legalTermsOfServiceSubtitle => 'Kullanım şartları ve koşulları';

  @override
  String get legalPrivacyPolicy => 'Gizlilik Politikası';

  @override
  String get legalPrivacyPolicySubtitle => 'Verilerini nasıl ele alıyoruz';

  @override
  String get legalSafetyStandards => 'Güvenlik Standartları';

  @override
  String get legalSafetyStandardsSubtitle => 'Topluluk kuralları ve güvenlik';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Telif hakkı ve kaldırma politikası';

  @override
  String get legalOpenSourceLicenses => 'Açık Kaynak Lisansları';

  @override
  String get legalOpenSourceLicensesSubtitle => 'Üçüncü taraf paket atıfları';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageName açılamadı';
  }

  @override
  String get categoryAction => 'Aksiyon';

  @override
  String get categoryAdventure => 'Macera';

  @override
  String get categoryAnimals => 'Hayvanlar';

  @override
  String get categoryAnimation => 'Animasyon';

  @override
  String get categoryArchitecture => 'Mimari';

  @override
  String get categoryArt => 'Sanat';

  @override
  String get categoryAutomotive => 'Otomotiv';

  @override
  String get categoryAwardShow => 'Ödül Töreni';

  @override
  String get categoryAwards => 'Ödüller';

  @override
  String get categoryBaseball => 'Beyzbol';

  @override
  String get categoryBasketball => 'Basketbol';

  @override
  String get categoryBeauty => 'Güzellik';

  @override
  String get categoryBeverage => 'İçecek';

  @override
  String get categoryCars => 'Arabalar';

  @override
  String get categoryCelebration => 'Kutlama';

  @override
  String get categoryCelebrities => 'Ünlüler';

  @override
  String get categoryCelebrity => 'Ünlü';

  @override
  String get categoryCityscape => 'Şehir Manzarası';

  @override
  String get categoryComedy => 'Komedi';

  @override
  String get categoryConcert => 'Konser';

  @override
  String get categoryCooking => 'Yemek Pişirme';

  @override
  String get categoryCostume => 'Kostüm';

  @override
  String get categoryCrafts => 'El Sanatları';

  @override
  String get categoryCrime => 'Suç';

  @override
  String get categoryCulture => 'Kültür';

  @override
  String get categoryDance => 'Dans';

  @override
  String get categoryDiy => 'Kendin Yap';

  @override
  String get categoryDrama => 'Dram';

  @override
  String get categoryEducation => 'Eğitim';

  @override
  String get categoryEmotional => 'Duygusal';

  @override
  String get categoryEmotions => 'Duygular';

  @override
  String get categoryEntertainment => 'Eğlence';

  @override
  String get categoryEvent => 'Etkinlik';

  @override
  String get categoryFamily => 'Aile';

  @override
  String get categoryFans => 'Hayranlar';

  @override
  String get categoryFantasy => 'Fantastik';

  @override
  String get categoryFashion => 'Moda';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Yemek';

  @override
  String get categoryFootball => 'Amerikan Futbolu';

  @override
  String get categoryFurniture => 'Mobilya';

  @override
  String get categoryGaming => 'Oyun';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Bakım';

  @override
  String get categoryGuitar => 'Gitar';

  @override
  String get categoryHalloween => 'Cadılar Bayramı';

  @override
  String get categoryHealth => 'Sağlık';

  @override
  String get categoryHockey => 'Hokey';

  @override
  String get categoryHoliday => 'Tatil';

  @override
  String get categoryHome => 'Ev';

  @override
  String get categoryHomeImprovement => 'Ev Tadilatı';

  @override
  String get categoryHorror => 'Korku';

  @override
  String get categoryHospital => 'Hastane';

  @override
  String get categoryHumor => 'Mizah';

  @override
  String get categoryInteriorDesign => 'İç Tasarım';

  @override
  String get categoryInterview => 'Röportaj';

  @override
  String get categoryKids => 'Çocuklar';

  @override
  String get categoryLifestyle => 'Yaşam Tarzı';

  @override
  String get categoryMagic => 'Sihir';

  @override
  String get categoryMakeup => 'Makyaj';

  @override
  String get categoryMedical => 'Tıbbi';

  @override
  String get categoryMusic => 'Müzik';

  @override
  String get categoryMystery => 'Gizem';

  @override
  String get categoryNature => 'Doğa';

  @override
  String get categoryNews => 'Haberler';

  @override
  String get categoryOutdoor => 'Açık Hava';

  @override
  String get categoryParty => 'Parti';

  @override
  String get categoryPeople => 'İnsanlar';

  @override
  String get categoryPerformance => 'Performans';

  @override
  String get categoryPets => 'Evcil Hayvanlar';

  @override
  String get categoryPolitics => 'Siyaset';

  @override
  String get categoryPrank => 'Şaka';

  @override
  String get categoryPranks => 'Şakalar';

  @override
  String get categoryRealityShow => 'Reality Şov';

  @override
  String get categoryRelationship => 'İlişki';

  @override
  String get categoryRelationships => 'İlişkiler';

  @override
  String get categoryRomance => 'Romantik';

  @override
  String get categorySchool => 'Okul';

  @override
  String get categoryScienceFiction => 'Bilim Kurgu';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Alışveriş';

  @override
  String get categorySkateboarding => 'Kaykay';

  @override
  String get categorySkincare => 'Cilt Bakımı';

  @override
  String get categorySoccer => 'Futbol';

  @override
  String get categorySocialGathering => 'Sosyal Toplantı';

  @override
  String get categorySocialMedia => 'Sosyal Medya';

  @override
  String get categorySports => 'Spor';

  @override
  String get categoryTalkShow => 'Talk Şov';

  @override
  String get categoryTech => 'Tek';

  @override
  String get categoryTechnology => 'Teknoloji';

  @override
  String get categoryTelevision => 'Televizyon';

  @override
  String get categoryToys => 'Oyuncaklar';

  @override
  String get categoryTransportation => 'Ulaşım';

  @override
  String get categoryTravel => 'Seyahat';

  @override
  String get categoryUrban => 'Şehir';

  @override
  String get categoryViolence => 'Şiddet';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlog';

  @override
  String get categoryWrestling => 'Güreş';

  @override
  String get profileSetupUploadStaged =>
      'Yüklendi — uygulamak için Kaydet\'e dokunun';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName engellendi';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName engeli kaldırıldı';
  }

  @override
  String get inboxRemovedConversation => 'Sohbet kaldırıldı';

  @override
  String get inboxRestorePausedTitle => 'Bazı sohbetler tam geri yüklenmedi';

  @override
  String get conversationRestorePausedTitle => 'Bu sohbet tam geri yüklenmedi';

  @override
  String get inboxRestoreRetryAction => 'Yeniden dene';

  @override
  String get inboxRestoringMessages => 'Mesajların geri yükleniyor…';

  @override
  String get inboxEmptyTitle => 'Henüz mesaj yok';

  @override
  String get inboxEmptySubtitle => '+ tuşu ısırmaz.';

  @override
  String get inboxLoadErrorTitle => 'Mesajlar yüklenemedi';

  @override
  String get inboxLoadErrorSubtitle => 'Bağlantını kontrol edip tekrar dene.';

  @override
  String get inboxFilterAll => 'Tümü';

  @override
  String get inboxFilterUnread => 'Okunmamış';

  @override
  String get dmBlockedThreadTitle => 'Bu hesabı engelledin';

  @override
  String get dmBlockedThreadBody =>
      'Mesajlar burada kalır, böylece okuyabilir veya ekran görüntüsü alabilirsin. Yanıtlamak için engeli kaldır.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return '$name adlı kişiyi engelledin';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Burada $count kişiyi engelledin',
      one: 'Burada $count kişiyi engelledin',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Mesajlar burada kalır, böylece okuyabilir veya ekran görüntüsü alabilirsin. Yanıtlamak için engeli kişinin profilinden kaldır.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu kişilerin mesajları burada gizlenir. Gönderdiğin mesajları yine de görebilirler.',
      one: 'Bu kişinin mesajları burada gizlenir. Gönderdiğin mesajları yine de görebilir.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu kişiler olmadan yeni sohbet başlat',
      one: 'Bu kişi olmadan yeni sohbet başlat',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Gizlenmiş mesaj';

  @override
  String get dmHiddenMessageShowAction => 'Göster';

  @override
  String get dmUnresolvedThreadTitle => 'Bu sohbet yüklenemedi';

  @override
  String get dmUnresolvedThreadBody =>
      'Geri dön ve tekrar aç. Yüklenince yanıtlayabilirsin.';

  @override
  String get inboxFilterBlocked => 'Engellenenler';

  @override
  String get inboxBlockedEmptyTitle => 'Engellenmiş sohbet yok';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Engellediğin hesaplar burada görünür.';

  @override
  String get inboxBlockedNoMessages => 'Mesaj yok';

  @override
  String get inboxUnreadEmptyTitle => 'Her şeyi okudun';

  @override
  String get inboxUnreadEmptySubtitle => 'Şu anda okunmamış mesaj yok.';

  @override
  String get inboxSearchHint => 'Mesajlarda ara';

  @override
  String get inboxSupportRowTitle => 'Divine Moderasyonu';

  @override
  String get inboxSupportRowSubtitle =>
      'Hatalar, moderasyon, hesap meseleleri — dinliyoruz.';

  @override
  String get inboxSearchEmptyTitle => 'Sonuç yok';

  @override
  String get inboxSearchEmptySubtitle => 'Başka bir isim veya kelime dene.';

  @override
  String inboxActionReport(String displayName) {
    return '$displayName kullanıcısını bildir';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '$displayName kullanıcısını engelle';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '$displayName kullanıcısının engelini kaldır';
  }

  @override
  String get inboxActionRemove => 'Sohbeti kaldır';

  @override
  String get inboxRemoveConfirmTitle => 'Sohbet kaldırılsın mı?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Bu, $displayName ile olan sohbetini gelen kutundan kaldırır. Sana tekrar yazarsa yeni bir sohbet başlar.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Kaldır';

  @override
  String get inboxCollabInviteCardTitle => 'İşbirliği daveti';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Başlıksız video';

  @override
  String get clickableTextViewVideoLink => 'Videoyu görüntüle';

  @override
  String get messageExternalLinkDialogTitle => 'Harici bağlantı açılsın mı?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Bu bağlantı harici bir siteye gidiyor ve güvenli olmayabilir:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Aç';

  @override
  String get inboxCollabInviteCoPostButton => 'Birlikte paylaş';

  @override
  String get inboxCollabInviteNotMineButton => 'Benim değil';

  @override
  String get inboxCollabInvitePreviewTitle => 'Birlikte paylaşma daveti';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return '$displayName tarafından birlikte paylaşma daveti';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Birlikte paylaşmak bu videoyu iş birliği olarak zaman çizelgene ekler.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Kabul edildi';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Yoksayıldı';

  @override
  String get inboxCollabInviteAcceptError => 'Kabul edilemedi. Tekrar dene.';

  @override
  String get inboxCollabInviteSentStatus => 'Davet gönderildi';

  @override
  String get inboxSharedVideoPreview => 'Bir video paylaştı';

  @override
  String get inboxFileMessageFile => 'Dosya';

  @override
  String get inboxFileMessagePhoto => 'Fotoğraf';

  @override
  String get inboxFileMessageUnopenable => 'Divine bunu henüz açamıyor.';

  @override
  String get inboxFilePreviewFile => 'Bir dosya gönderdi';

  @override
  String get inboxFilePreviewPhoto => 'Bir fotoğraf gönderdi';

  @override
  String get inboxFilePreviewVideo => 'Bir video gönderdi';

  @override
  String get inboxFilePreviewAudio => 'Bir sesli mesaj gönderdi';

  @override
  String get inboxVoiceMessageLabel => 'Sesli mesaj';

  @override
  String get inboxVoiceMessagePlay => 'Sesli mesajı oynat';

  @override
  String get inboxVoiceMessagePause => 'Sesli mesajı duraklat';

  @override
  String get inboxVoiceMessageLoading => 'Sesli mesaj yükleniyor';

  @override
  String get inboxVoiceMessagePosition => 'Sesli mesajdaki konum';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position / $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Bu sesli mesaj yüklenemedi. Tekrar denemek için oynata dokun.';

  @override
  String get inboxVoiceMessageGone => 'Bu sesli mesaj artık kullanılamıyor.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Bu sesli mesaj burada oynatılamıyor.';

  @override
  String get inboxConversationCollabInvitePreview => 'İşbirliği daveti';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return '$title üzerinde işbirliği yapmaya davet edildin: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Bir videoda işbirliği yapmaya davet edildin: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count iş birlikçi daveti gönderilemedi.',
      one: '1 iş birlikçi daveti gönderilemedi.',
    );
    return 'Video paylaşıldı ama $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Bu sohbetin kiminle olduğunu anlayamadık. Gelen kutundan tekrar aç.';

  @override
  String get dmSendBlockedMessage =>
      'Yalnızca resmi Divine hesaplarına mesaj gönderebilirsin';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Bu sohbeti kimse okumuyor. Bunun yerine Divine Moderation\'a yazın.';

  @override
  String get dmDeleteRefusedMessage => 'Herkesten silinemedi.';

  @override
  String get dmDeleteRefusedDetails => 'Bazı kişiler bu mesajı hâlâ görebilir.';

  @override
  String get dmRetiredThreadClosedTitle => 'Bu sohbet kapatıldı.';

  @override
  String get dmFormerModerationAccountName => 'Eski moderasyon hesabı';

  @override
  String get dmNoteToSelfName => 'Ben';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Bu Divine Moderation bildirimi kaldırılamaz.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Divine Moderation\'ı yeni bir hesaba taşıdık. Bu hesabı artık kimse okumuyor.';

  @override
  String get dmRetiredThreadOpenSupport => 'Divine Moderation\'a mesaj gönder';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Mesaj gönderilemedi';

  @override
  String get dmResendFailedMessage => 'Yine gönderilemedi';

  @override
  String get dmSendFailedSubtitle =>
      'Şimdi tekrar gönder ya da denemeyi durdur.';

  @override
  String get dmSendFailedRetry => 'Tekrar Dene';

  @override
  String get dmSendPartialMessage =>
      'Gönderildi, ama diğer cihazlarınla eşitlenmedi';

  @override
  String get dmConversationLoadError => 'Mesajlar yüklenemedi';

  @override
  String get dmConversationTyping => 'Yazıyor…';

  @override
  String get dmMessageInputHint => 'Bir şeyler yaz…';

  @override
  String get dmMessageBubbleSentHint => 'Gönderilen mesaj';

  @override
  String get dmMessageBubbleReceivedHint => 'Alınan mesaj';

  @override
  String get dmMessageBubbleLongPressHint => 'Mesaj işlemleri';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Bu mesajı yeniden gönder veya sil';

  @override
  String get dmMessageActionCopyText => 'Metni kopyala';

  @override
  String get dmMessageActionCopyVideoUrl => 'Video URL\'sini kopyala';

  @override
  String get dmMessageActionDeleteForEveryone => 'Herkes için sil';

  @override
  String get dmMessageActionReport => 'Bildir';

  @override
  String get dmMessageActionRetrySend => 'Yeniden gönder';

  @override
  String get dmMessageActionCancelSend => 'Denemeyi durdur';

  @override
  String get dmReactionAddCustomA11yLabel => 'Özel emoji tepkisi ekle';

  @override
  String dmReelReplyComposerHint(String name) {
    return '$name kişisine mesaj…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Kendine yanıt ver…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Bu reel\'e yanıt ver';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Sorduğun soruyu yanıtladı: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Yanıtladın: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Videoyla yanıtla';

  @override
  String get dmReelReplyViewChat => 'Sohbeti gör';

  @override
  String get dmReelReplySentAnnouncement => 'Yanıt gönderildi';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return '$emoji ile tepki verildi';
  }

  @override
  String get dmReelReplyFailed => 'Gönderilemedi';

  @override
  String get dmReelReplyUnverified => 'Gönderim doğrulanamadı';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Senin tepkin: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name $emoji ile tepki verdi';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Tepki gönderiliyor: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return '$emoji tepkin gönderilemedi. Tekrar denemek için çift dokun';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Tepki yeniden deneniyor';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Başka bir tepki eklemeden önce önceki tepkinizi kaldırmayı tamamlayın.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Tepkiler';

  @override
  String get dmReactionsViewA11yLabel => 'Kimlerin tepki verdiğini gör';

  @override
  String get dmReactionRemoveAction => 'Kaldır';

  @override
  String get dmReactionRetryAction => 'Yeniden dene';

  @override
  String get dmFormatBold => 'Kalın';

  @override
  String get dmFormatItalic => 'İtalik';

  @override
  String get dmFormatStrikethrough => 'Üstü çizili';

  @override
  String get dmFormatCode => 'Kod';

  @override
  String get dmStatusFailed => 'Gönderilemedi';

  @override
  String get dmStatusNotSentToEveryone => 'Herkese gönderilmedi';

  @override
  String get dmStatusNotSent => 'Gönderilmedi';

  @override
  String get inboxConversationActionsSheetLabel => 'Sohbet işlemleri';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '$displayName ile sohbet';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Okunmamış, $displayName ile sohbet';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Sohbet işlemlerini göster';

  @override
  String get exploreSearchHint => 'Ara...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count video';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Abonelik güncellenemedi. Lütfen tekrar dene.';

  @override
  String get curatedListEmptyTitle => 'Bu listede video yok';

  @override
  String get curatedListEmptySubtitle => 'Başlamak için birkaç video ekle';

  @override
  String get curatedListLoadingVideos => 'Videolar yükleniyor...';

  @override
  String get curatedListFailedToLoad => 'Liste yüklenemedi';

  @override
  String get curatedListVideoNotAvailable => 'Video mevcut değil';

  @override
  String get curatedListActionsTooltip => 'Liste işlemleri';

  @override
  String get curatedListDeleteConfirmTitle => 'Liste silinsin mi?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Bu, listeyi rölelerden kaldırır. Listedeki videolar silinmez.';

  @override
  String get curatedListDeletedSnack => 'Liste silindi';

  @override
  String get curatedListDeleteFailed => 'Liste silinemedi';

  @override
  String get peopleListsActionsTooltip => 'Liste işlemleri';

  @override
  String get listDeleteAction => 'Listeyi sil';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Liste silinsin mi?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Bu, listeyi herkes için kaldırır. Listedeki kişiler takipten çıkarılmaz.';

  @override
  String get peopleListsDeleteFailed => 'Liste silinemedi';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonSomethingWentWrong => 'Bir hata oluştu';

  @override
  String get commonDelete => 'Sil';

  @override
  String get commonCancel => 'İptal';

  @override
  String get commonBack => 'Geri';

  @override
  String get commonReload => 'Yeniden yükle';

  @override
  String get commonClose => 'Kapat';

  @override
  String get commonNotNow => 'Şimdi Değil';

  @override
  String get commonLoading => 'Yükleniyor';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Kapak güncellenemedi. Tekrar dene.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Kapak güncellendi';

  @override
  String get videoMetadataC2paMissingTitle =>
      'İçerik kimlik bilgileri olmadan paylaşılsın mı?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Bu videoya içerik kimlik bilgilerini ekleyemedik. Yeniden denemek için yeniden oluştur ya da olduğu gibi paylaş.';

  @override
  String get videoMetadataC2paMissingNote =>
      'İçerik kimlik bilgileri internet bağlantısı gerektirir.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'İçerik kimlik bilgisi servisi yanıt vermedi. Sorun senin bağlantında değil.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Yeniden oluştur';

  @override
  String get videoMetadataC2paMissingSkip => 'Atla';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Bu sürümde içerik kimlik bilgileri yok';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Divine\'ın bu sürümü videolarına içerik kimlik bilgileri ekleyemiyor. Yine de onları her zamanki gibi paylaşabilirsin.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'İçerik kimlik bilgileri eklemek için Divine\'ı Zapstore veya Google Play\'den yükle.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'İçerik kimlik bilgileri eklemek için Divine\'ı App Store\'dan yükle.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animasyon indirilemedi';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Şunun animasyonunu indiremedik: $names. Tekrar dene veya sabit sürümle devam et.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Sabit sürümü kullan';

  @override
  String get videoMetadataLooksMissingTitle => 'Efekt indirilemedi';

  @override
  String get videoMetadataLooksMissingBody =>
      'Bu videodaki bir efekti indiremedik. Tekrar dene veya onsuz devam et.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Efekt olmadan devam et';

  @override
  String get videoMetadataGenerationFailed => 'Oluşturma başarısız';

  @override
  String get videoMetadataTags => 'Etiketler';

  @override
  String get videoMetadataExpiration => 'Son Kullanma';

  @override
  String get videoMetadataExpirationNotExpire => 'Süresi dolmaz';

  @override
  String get videoMetadataExpirationOneDay => '1 gün';

  @override
  String get videoMetadataExpirationOneWeek => '1 hafta';

  @override
  String get videoMetadataExpirationOneMonth => '1 ay';

  @override
  String get videoMetadataExpirationOneYear => '1 yıl';

  @override
  String get videoMetadataExpirationOneDecade => '1 on yıl';

  @override
  String get videoMetadataContentWarnings => 'İçerik Uyarıları';

  @override
  String get videoEditorStickers => 'Çıkartmalar';

  @override
  String get trendingTitle => 'Gündemde';

  @override
  String get libraryDeleteConfirm => 'Sil';

  @override
  String get libraryWebUnavailableHeadline => 'Kitaplık mobil uygulamada';

  @override
  String get libraryWebUnavailableDescription =>
      'Taslaklar ve klipler cihazında saklanır; yönetmek için Divine’ı telefonda aç.';

  @override
  String get librarySeriesGuideTitle => 'Seriler nasıl çalışır?';

  @override
  String get librarySeriesIntro =>
      'Bir seri, başkalarının sırayla izleyebileceği videolarını bir araya getirir.';

  @override
  String get librarySeriesVisibility =>
      'İlk bölümü eklemeden önce bile serinin adı ve açıklaması herkese açıktır.';

  @override
  String get librarySeriesAddHelp =>
      'Paylaştığın videoları oynatılmasını istediğin sırayla seç. Bir videoyu başka bir seriye taşıdığında video ilk seriden çıkar.';

  @override
  String get librarySeriesPostHelp =>
      '“Gönderi ayrıntıları” bölümünde bir seri seç. Taslak ancak paylaştığında bölüm olur.';

  @override
  String get librarySeriesManageHelp =>
      'Ayrıntılarını düzenlemek için seriye dokun. Bir bölümü seriden çıkardığında video profilinde kalır.';

  @override
  String get librarySeriesOrderHelp =>
      'Bir bölümü taşımak için yanındaki altı noktayı sürükle, ardından değişiklikleri kaydetmek için onay işaretine dokun. İlk video 1. bölüm olur.';

  @override
  String get librarySeriesSignIn =>
      'Seri oluşturmak ve serilerini yönetmek için giriş yap.';

  @override
  String get librarySeriesEdit => 'Seriyi düzenle';

  @override
  String get libraryNoDraftsForSeries => 'Ekleyebileceğin taslak yok';

  @override
  String get librarySeriesAddDrafts => 'Taslak ekle';

  @override
  String get libraryTabDrafts => 'Taslaklar';

  @override
  String get libraryTabClips => 'Klipler';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Başkalarından';

  @override
  String get libraryScheduledSectionTitle => 'Zamanlanmış';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$time çıkıyor';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Sunucu bekleniyor';

  @override
  String get libraryScheduledBadgeFailed => 'Çıkmadı';

  @override
  String get libraryScheduledBadgeUploading => 'Yükleniyor';

  @override
  String get libraryScheduledRemoteTitle => 'Başka bir cihazda zamanlandı';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return '$title için diğer işlemler';
  }

  @override
  String get libraryScheduledActionReschedule => 'Saati değiştir';

  @override
  String get libraryScheduledActionPublishNow => 'Şimdi paylaş';

  @override
  String get libraryScheduledActionRetry => 'Tekrar dene';

  @override
  String get libraryScheduledActionCancel => 'Paylaşımı iptal et';

  @override
  String get libraryScheduledCancelTitle => 'Bu paylaşımı iptal edelim mi?';

  @override
  String get libraryScheduledCancelMessage =>
      'Taslaklarına geri döner. Hiçbir şey yayınlanmaz.';

  @override
  String get libraryScheduledCancelConfirm => 'Evet, iptal et';

  @override
  String get libraryScheduledCancelKeep => 'Kalsın';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'İptal edildi. Taslaklarına geri döndü.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Yeni saate taşındı.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Paylaşıldı.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Tekrar deniyoruz.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Çok geç, o çoktan çıktı.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Relay’e ulaşılamadı. Birazdan tekrar dene.';

  @override
  String get libraryScheduledActionFailedSnackbar => 'Olmadı. Tekrar dene.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Seçili klipleri sil';

  @override
  String get libraryCloseSemanticLabel => 'Kitaplığı kapat';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Klip seçimini bitir';

  @override
  String get librarySelectClipsSemanticLabel => 'Klip seç';

  @override
  String get libraryGridSizeLabel => 'Izgara boyutu';

  @override
  String get libraryDisplayOptionsLabel => 'Sıralama ve ızgara boyutu';

  @override
  String get libraryMoreActionsSemanticLabel => 'Diğer kütüphane işlemleri';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sütun',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Seç';

  @override
  String get librarySortNewestCreation => 'En yeni oluşturulan';

  @override
  String get librarySortOldestCreation => 'En eski oluşturulan';

  @override
  String get librarySortLongestClip => 'En uzun klip';

  @override
  String get librarySortShortestClip => 'En kısa klip';

  @override
  String get librarySortSquareFirst => 'Önce kare';

  @override
  String get librarySortVerticalFirst => 'Önce dikey';

  @override
  String get libraryDeleteClipsWarning => 'Geri alınamaz.';

  @override
  String get libraryPreparingVideo => 'Video hazırlanıyor...';

  @override
  String libraryCreateVideo(int count) {
    return 'Video oluştur ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip',
      one: '1 klip',
    );
    return '$_temp0 $destination konumuna kaydedildi';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount kaydedildi, $failureCount başarısız';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return '$destination konumuna kaydedilemedi';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination izni reddedildi';
  }

  @override
  String get libraryGalleryImportLabel => 'Galerinden klip ekle';

  @override
  String get libraryGalleryImportExplainerTitle => 'Kliplerini geri getir';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Yalnızca Divine kamerasıyla çektiğin klipleri geri getirebilirsin. Kliplerine başka bir şey karışmasın diye her birini önce C2PA ile doğruluyoruz.';

  @override
  String get libraryGalleryImportExplainerButton => 'Klip seç';

  @override
  String get libraryGalleryImportTitle => 'Galeriden ekle';

  @override
  String get libraryGalleryImportItemWaiting => 'Bekliyor…';

  @override
  String get libraryGalleryImportItemChecking => 'Kontrol ediliyor…';

  @override
  String get libraryGalleryImportItemAdded => 'Kliplerine eklendi';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'Zaten kliplerinde';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Divine ile çekildiği doğrulanamadı';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Şu an kontrol edilemiyor. Daha sonra tekrar dene.';

  @override
  String get libraryGalleryImportDone => 'Tamam';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Seçili klipleri galerine kaydet';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count klip kanıtı olmadan kaydedildi, bu yüzden kliplerine geri dönemez.',
      one: '1 klip kanıtı olmadan kaydedildi, bu yüzden kliplerine geri dönemez.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Ayrıntılar';

  @override
  String get libraryGallerySaveWarningTitle => 'Kanıtsız kaydedildi';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Galerinden yalnızca Divine ile çekildiğini kanıtlayan klipler geri dönebilir. Bu kliplerin kopyaları bu kanıt olmadan kaydedildi.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Kanıtı şu an eklenemedi, belki çevrimdışı olduğun için. Kanıtlı bir kopya kaydetmek için tekrar dene.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Stop motion klipler fotoğraflardan oluşur ve fotoğraflar kanıt taşıyamaz.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Divine\'ın bu sürümü kliplere kanıt ekleyemiyor.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Bu klibin kanıtı yok ve Divine sonradan ekleyemez.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Kanıtıyla kaydedildi';

  @override
  String get libraryGallerySaveSigning => 'Kliplerine kanıt ekleniyor…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Klip $current/$total kaydediliyor…',
      one: 'Klibin kaydediliyor…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip silindi',
      one: '1 klip silindi',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Geri al';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: '$daysLeft gün içinde otomatik olarak silinir',
      one: 'Yarın otomatik olarak silinir',
      zero: 'Bugün otomatik olarak silinir',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Taslaklar yüklenemedi';

  @override
  String get libraryCouldNotLoadClips => 'Klipler yüklenemedi';

  @override
  String get libraryOpenErrorDescription =>
      'Kitaplık açılırken bir sorun oldu. Tekrar deneyebilirsin.';

  @override
  String get libraryNoDraftsYetTitle => 'Henüz taslak yok';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Taslak olarak kaydettiğin videolar burada görünür';

  @override
  String get libraryNoSavedClipsTitle => 'Henüz kayıtlı klip yok';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Diğer kişilere ait klipleri kaydettiğinde burada görebilirsin.';

  @override
  String get libraryNoClipsYetTitle => 'Henüz klip yok';

  @override
  String get libraryNoClipsYetSubtitle => 'Kaydettiğin videolar burada görünür';

  @override
  String get libraryDraftDeletedSnackbar => 'Taslak silindi';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Taslak silinemedi';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Taslak çoğaltıldı';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'Taslak çoğaltılamadı';

  @override
  String get libraryDraftInProgressBadge => 'Devam ediyor';

  @override
  String get libraryDraftActionPost => 'Paylaş';

  @override
  String get libraryDraftActionEdit => 'Düzenle';

  @override
  String get libraryDraftActionDuplicate => 'Çoğalt';

  @override
  String get libraryDraftActionConvertToClip => 'Klibe dönüştür';

  @override
  String get libraryDraftConvertingToClip => 'Klibe dönüştürülüyor...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Taslak klibe dönüştürüldü';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Taslak dönüştürülemedi';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Bu taslaktaki yazı ve çıkartmalar hazırlanamadı. Düzenleyicide aç ve tekrar dene.';

  @override
  String get libraryDraftActionShare => 'Taslağı paylaş';

  @override
  String libraryDraftShareConfirm(String name) {
    return '$name adlı hesaba düzenlenebilir taslak gönderilsin mi?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Orijinal klipleri ve düzenleme geçmişini paylaşıyorsun. Alıcı kestiğin kısımları görebilir, kendi kopyasını düzenleyebilir, paylaşabilir veya sana geri gönderebilir.';

  @override
  String get libraryDraftShareFailed => 'Taslak gönderilemedi.';

  @override
  String get libraryDraftShareTooLarge =>
      'Taslak gönderilemeyecek kadar büyük.';

  @override
  String get dmSharedDraft => 'Paylaşılan taslak';

  @override
  String get dmOpenDraft => 'İçe aktar ve düzenle';

  @override
  String get dmDraftImportFailed => 'Taslak içe aktarılamadı.';

  @override
  String get libraryDraftSent => 'Taslak gönderildi';

  @override
  String get libraryDraftActionDelete => 'Taslağı sil';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (kopya $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Taslağı sil';

  @override
  String libraryDeleteDraftMessage(String title) {
    return '\"$title\" silinsin mi?';
  }

  @override
  String get libraryDeleteClipTitle => 'Klibi sil';

  @override
  String get libraryDeleteClipMessage => 'Bu klibi silmek istiyor musun?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Klip önce çöp kutusuna gider, yani hâlâ geri yükleyebilirsin.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds sn';
  }

  @override
  String get libraryRecordVideo => 'Video kaydet';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Video klibi, $duration saniye';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Arşivlendi. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Henüz galerinde değil. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Galerinde içerik kimlik bilgileri olmadan. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Stop motion klibi, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Seçildi, numara $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Seçilmedi';

  @override
  String get videoClipSemanticHintDisabled => 'Devre dışı';

  @override
  String get videoClipSemanticHintSelect => 'Seçmek için dokun';

  @override
  String get videoClipSemanticHintDeselect => 'Seçimi kaldırmak için dokun';

  @override
  String get videoClipSemanticHintPreview => 'Önizlemek için dokun';

  @override
  String get routerInvalidCreator => 'Geçersiz içerik üretici';

  @override
  String get routerInvalidHashtagRoute => 'Geçersiz hashtag rotası';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Videolar yüklenemedi';

  @override
  String get categoryGalleryNoVideosInCategory => 'Bu kategoride video yok';

  @override
  String get categoryGallerySortOptionsLabel => 'Kategori sıralama seçenekleri';

  @override
  String get categoryGallerySortHot => 'Popüler';

  @override
  String get categoryGallerySortNew => 'Yeni';

  @override
  String get categoryGallerySortClassic => 'Klasik';

  @override
  String get categoryGallerySortForYou => 'Sana Özel';

  @override
  String get categoriesCouldNotLoadCategories => 'Kategoriler yüklenemedi';

  @override
  String get categoriesNoCategoriesAvailable => 'Kategori yok';

  @override
  String get notificationsEmptyTitle => 'Henüz hareket yok';

  @override
  String get notificationsEmptySubtitle =>
      'İnsanlar içeriğinle etkileşime geçtiğinde burada göreceksin';

  @override
  String get appsPermissionsTitle => 'Entegrasyon İzinleri';

  @override
  String get appsPermissionsRevoke => 'İptal Et';

  @override
  String get appsPermissionsEmptyTitle => 'Kayıtlı entegrasyon izni yok';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Onaylanmış entegrasyonlar bir erişim onayını hatırladıktan sonra burada görünecek.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName onayını istiyor';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Bu uygulama Divine\'in onaylı sandbox\'ı üzerinden erişim talep ediyor.';

  @override
  String get nostrAppPermissionOrigin => 'Kaynak';

  @override
  String get nostrAppPermissionMethod => 'Yöntem';

  @override
  String get nostrAppPermissionCapability => 'Yetenek';

  @override
  String get nostrAppPermissionEventKind => 'Olay türü';

  @override
  String get nostrAppPermissionAllow => 'İzin Ver';

  @override
  String get appsDetailDefaultTitle => 'Entegre Uygulama';

  @override
  String get appsDetailNotFoundTitle => 'Entegrasyon bulunamadı';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Bu onaylı entegrasyon artık Divine\'de kullanılamıyor.';

  @override
  String get appsDetailHowItWorksTitle => 'Nasıl çalışır';

  @override
  String get appsDetailHowItWorksBody =>
      'Bu, Divine içinde çalışan onaylı bir üçüncü taraf uygulamasıdır. Divine bu entegrasyona yalnızca incelenmiş yetenekler tanır ve onaylı kaynaklarının dışına gitmeyi engeller.';

  @override
  String get appsDetailAboutTitle => 'Hakkında';

  @override
  String get appsDetailPrimaryOriginTitle => 'Birincil kaynak';

  @override
  String get appsDetailApprovedOriginsTitle => 'Onaylı kaynaklar';

  @override
  String get appsDetailCapabilitiesTitle => 'Kullanılabilir yetenekler';

  @override
  String get appsDetailAskBeforeTitle => 'Önce sor';

  @override
  String get appsDetailOpenButton => 'Entegrasyonu Aç';

  @override
  String get appsDetailNoneDeclared => 'Henüz hiçbiri belirtilmedi';

  @override
  String get appsDirectoryTitle => 'Entegre Uygulamalar';

  @override
  String get appsDirectoryIntroTitle => 'Onaylı üçüncü taraf uygulamalar';

  @override
  String get appsDirectoryIntroBody =>
      'Divine içinde çalışan onaylı üçüncü taraf uygulamalar';

  @override
  String get appsDirectoryErrorTitle => 'Entegre uygulamalar yüklenemedi';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Onaylı entegrasyonları tekrar denemek için çek.';

  @override
  String get appsDirectoryEmptyTitle => 'Henüz onaylı entegrasyon yok';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Onaylı üçüncü taraf uygulamalar, Divine ekledikçe burada görünecek.';

  @override
  String get appsDirectoryRefresh => 'Yenile';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Entegre Uygulamalar Divine mobilde çalışır';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Onaylı entegrasyonlar şimdilik yalnızca mobilde kullanılabilir.';

  @override
  String get appsSandboxUnavailableTitle => 'Entegrasyon kullanılamıyor';

  @override
  String get appsSandboxUnavailableBody =>
      'Onaylı entegrasyonları Entegre Uygulamalar sekmesinden aç ki Divine doğru erişim politikasını uygulayabilsin.';

  @override
  String get appsSandboxLoadingTitle => 'Entegrasyon yükleniyor';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Başlatmadan önce onaylı entegrasyon kontrol ediliyor.';

  @override
  String get appsSandboxBlockedTitle => 'Güvenlik için engellendi';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Bu entegrasyon onaylı kaynağının dışına çıkmayı denedi.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Gönderi bağlantısı panoya kopyalandı';

  @override
  String get shareCopiedEventJson => 'Nostr olay JSON\'u panoya kopyalandı';

  @override
  String get shareCopiedEventId => 'Nostr olay kimliği panoya kopyalandı';

  @override
  String get authHeroTaglineAuthentic => 'Gerçek anlar.';

  @override
  String get authHeroTaglineHuman => 'İnsan yaratıcılığı.';

  @override
  String get keyImportFailedToImport =>
      'Anahtar içe aktarılamadı veya bunker\'a bağlanılamadı';

  @override
  String get keyImportInvalidBunkerUrl => 'Geçersiz bunker URL\'si';

  @override
  String get keyImportInvalidFormat =>
      'Geçersiz biçim. nsec..., hex, ncryptsec1... veya bunker://... kullan';

  @override
  String get keyImportInvalidNsecFormat =>
      'Geçersiz nsec biçimi. 63 karakter olmalı';

  @override
  String get keyImportKeyFieldLabel => 'Özel anahtar veya bunker URL\'si';

  @override
  String get keyImportKeyRequired =>
      'Lütfen özel anahtarını veya bunker URL\'ni gir';

  @override
  String get keyImportPasswordRequired =>
      'Lütfen bu şifreli anahtarın parolasını gir';

  @override
  String get keyImportSecurityWarningBody =>
      'Özel anahtarını asla kimseyle paylaşma. Bu anahtar, Nostr kimliğine tam erişim sağlar.';

  @override
  String get keyImportSecurityWarningTitle => 'Özel anahtarını güvende tut!';

  @override
  String get keyImportSubtitle =>
      'Mevcut Nostr kimliğini özel anahtarını veya bir bunker URL\'sini kullanarak içe aktar.';

  @override
  String get keyImportTitle => 'Nostr kimliğini\niçe aktar';

  @override
  String get commentAuthorYouIndicator => 'Sen';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return '$name kullanıcısının profilini görüntüle';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Yorumu sil';

  @override
  String get commentOptionsEditSemanticLabel => 'Yorumu düzenle';

  @override
  String get commentOptionsFlagContentLabel => 'İçeriği İşaretle';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Bu içeriği işaretle';

  @override
  String get commentOptionsTitle => 'Seçenekler';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Arşivden eski yorumları içe aktarmaya hâlâ çalışıyoruz. Henüz hazır değiller.';

  @override
  String get commentsEmptyClassicVineTitle => 'Klasik Vine';

  @override
  String get commentsInputEditingLabel => 'Düzenleniyor';

  @override
  String get commentsInputSemanticHint => 'Yorum ekle';

  @override
  String get commentsInputSemanticHintEdit => 'Yorumu düzenle';

  @override
  String get commentsInputSemanticHintReply => 'Yanıt ekle';

  @override
  String get commentsInputSemanticLabel => 'Yorum girişi';

  @override
  String get commentsInputSemanticLabelEdit => 'Düzenleme girişi';

  @override
  String get commentsInputSemanticLabelReply => 'Yanıt girişi';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return '$displayName profilini görüntüle';
  }

  @override
  String get classicsEmptyDescription => 'Klasikler arşivi yükleniyor';

  @override
  String get classicsEmptyTitle => 'Klasik Bulunamadı';

  @override
  String get classicsErrorTitle => 'Klasikler yüklenemedi';

  @override
  String get classicsUnavailableDescription =>
      'Klasikler yalnızca Funnelcake rölelerine bağlıyken kullanılabilir.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Klasikler arşivine erişmek için Ayarlar\'dan Funnelcake destekli bir röleye geç.';

  @override
  String get classicsUnavailableTitle => 'Klasikler Kullanılamıyor';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Bu hashtag\'le ilk videoyu sen paylaş!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return '#$hashtag için video bulunamadı';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Bu birkaç dakika sürebilir';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return '#$hashtag hakkındaki videolar yükleniyor...';
  }

  @override
  String get hashtagInputHint => 'Hashtag ekle... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Yeni içerik için daha sonra tekrar bak';

  @override
  String get newDivinersTabEmptyTitle => 'Yeni Diviners\'te video yok';

  @override
  String get latestVideosTabEmptyTitle => 'Son Eklenenler\'de video yok';

  @override
  String get popularVideosContextTitle => 'Popüler Videolar';

  @override
  String get popularVideosEmptySubtitle =>
      'Yeni içerik için daha sonra tekrar bak';

  @override
  String get popularVideosEmptyTitle => 'Popüler Videolar\'da video yok';

  @override
  String get popularVideosErrorTitle => 'Trend videolar yüklenemedi';

  @override
  String get popularVideosFeedSourceLabel => 'Popüler akış kaynağı';

  @override
  String get trendingHashtagsLoading => 'Hashtag\'ler yükleniyor...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return '$hashtag etiketli videoları görüntüle';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Video sahibi: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Video açıklaması: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine\'ın vizyonu sana gerçek algoritmik seçim sunmak. Tek bir kara kutu algoritmasına hapsolmak yerine, birden fazla öneri yaklaşımı arasından seçim yapabileceksin:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Takip ettiğin içerik üreticilerden kronolojik zaman çizelgesi';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Bu, dikkatinin kontrolünü platforma bırakmak yerine sana verir. Akışının nasıl düzenlendiğini bilmeli ve istediğin zaman değiştirebilme gücüne sahip olmalısın.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Müzik, komedi veya sanat gibi konular için toplulukça oluşturulmuş özel akışlar';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Kişiselleştirilmiş \"Senin İçin\" akışı';

  @override
  String get forYouAlgorithmChoiceTitle => 'Senin Algoritman, Senin Seçimin';

  @override
  String get forYouAlgorithmChoiceTrending => 'Trend ve popüler içerik';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Güçlü sinyal — yanıt verecek kadar ilgilendin';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine, neyden hoşlandığını anlamak için içerikle nasıl etkileşim kurduğuna dikkat eder. Bir videoyu her izlediğinde, ona tepki verdiğinde, yorum yaptığında veya yeniden paylaştığında sistem bunu not eder.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Nasıl Çalışır';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Farklı eylemler farklı ilgi düzeylerini işaret eder:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Henüz bir izleme geçmişin yoksa, şu anda popüler ve trend olanların yanında son yüklemelerden oluşan bir karışım gösteririz. Bu, keşfetmeye başlaman için harika bir başlangıç noktası verir.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'İzledikçe, beğendikçe ve içerikle etkileştikçe öneriler yavaş yavaş daha kişiselleşir. Zamanla, Senin İçin akışın kendi başına asla keşfedemeyeceğin içerik üreticilerden videolar çıkarır.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Divine\'da yeni misin?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Geliştiricilerin kendi algoritmalarını uygulayabileceği açık bir sistem inşa ediyoruz; sen de hangilerini kullanacağını seçebilir ya da tamamen vazgeçebilirsin.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Açık Kaynak ve Şeffaf';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Orta sinyal — takdirini göstermenin hızlı bir yolu';

  @override
  String get forYouAlgorithmReactionsTitle => 'Tepkiler';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'En güçlü sinyal — takipçilerinle paylaşmak güçlü bir onaydır';

  @override
  String get forYouAlgorithmSubtitle =>
      'Açık kaynaklı bir öneri motoru olan Gorse tarafından desteklenir';

  @override
  String get forYouAlgorithmTitle => 'Divine Algoritması';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Hafif sinyal — temel ilgiyi gösterir';

  @override
  String get forYouEmptyDescription =>
      'Kişiselleştirilmiş öneriler almak için birkaç video izle ve beğen.';

  @override
  String get forYouEmptyTitle => 'Henüz Öneri Yok';

  @override
  String get forYouErrorTitle => 'Öneriler yüklenemedi';

  @override
  String get forYouUnavailableDescription =>
      'Kişiselleştirilmiş öneriler Funnelcake bağlantısı gerektirir.';

  @override
  String get forYouUnavailableTitle => 'Senin İçin Kullanılamıyor';

  @override
  String get inboxConversationOptionsLabel => 'Seçenekler';

  @override
  String get inboxConversationViewProfileButton => 'Profili görüntüle';

  @override
  String get inboxMessageRequestsEmpty => 'Mesaj isteği yok';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mesaj istekleri, $count okunmamış',
      one: 'Mesaj istekleri, $count okunmamış',
      zero: 'Mesaj istekleri',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Mesaj istekleri';

  @override
  String get inboxMessagesTab => 'Mesajlar';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayName mesaj isteği';
  }

  @override
  String get inboxRequestTileSubtitle => 'Bir mesaj isteği gönderdi';

  @override
  String get inboxRequestsMarkAllRead => 'Tüm istekleri okundu olarak işaretle';

  @override
  String get inboxRequestsRemoveAll => 'Tüm istekleri kaldır';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Reddet ve kaldır';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return '$displayName kişisinin isteği reddedildi';
  }

  @override
  String get messageRequestLoadFailed => 'Bu istek yüklenemedi.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count Takipçi';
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
      other: '$count mesaj',
      one: '1 mesaj',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Mesajları görüntüle';

  @override
  String get messageRequestViewProfileButton => 'Profili görüntüle';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName sana mesaj göndermek istiyor, $messageText gönderdi.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Bu grup sana mesaj göndermek istiyor, $messageText gönderdiler.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Bu grupta';

  @override
  String get deleteAccountAccountChanged =>
      'Hesap değiştirdin, bu yüzden hiçbir şey silinmedi. Kaldırmak istediğin hesap için silme ekranını yeniden aç.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Onaylamak için yaz:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Onaylamak için kullanıcı adını yaz:';

  @override
  String get deleteAccountConfirmationHint => 'DELETE yaz';

  @override
  String get deleteAccountConfirmationHintUsername => 'Kullanıcı adını yaz';

  @override
  String get deleteAccountDeleteAllContentButton => 'Tüm İçeriği Sil';

  @override
  String get accountDeletionRecoveryTitle => 'Hesabın siliniyor';

  @override
  String get accountDeletionRecoveryBody =>
      'Hesabını silme işlemini tamamlayamadık. Kullanıcı adın senin için ayrılmış durumda ve hâlâ geri alınabilir.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Kullanıcı adımı geri al';

  @override
  String get accountDeletionProcessingBody =>
      'Hesabının silinmesi bir güne kadar sürebilir. Biz işlemi tamamlarken uygulamayı kapatabilir veya başka bir hesap kullanabilirsin.';

  @override
  String get accountDeletionOverdueBody =>
      'Hesabının silinmesi olması gerekenden uzun sürüyor. Destekle iletişime geç, işlemi biz tamamlayalım.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Bu cihazda başka bir hesabın silme işlemi hâlâ devam ediyor. Bu hesabı silmeden önce işlemin tamamlanmasını bekle.';

  @override
  String get accountDeletionCancellingBody =>
      'Silme işlemini iptal ediyoruz. Bu ekrandan çıkmadan önce tekrar kontrol et.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Kullanıcı adını henüz geri alamadık. Bağlantını kontrol edip tekrar dene.';

  @override
  String get accountDeletionUsernameRestored =>
      'Kullanıcı adın geri alındı. Hesabın silinmedi.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Silme durumunu kontrol edemedik. Bağlantını kontrol edip tekrar dene.';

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
      'Hesap silme şu anda kullanılamıyor. Hiçbir şey silinmedi.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Hesabını silme işlemini tamamlayamadık. Tekrar dene.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Son Onay';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Silme istekleri gönderildi ama anahtarların bu cihazdan tamamen kaldırılmamış olabilir. Tekrar denemek için Ayarlar → Nostr Anahtarları → Anahtarları Kaldır\'a git.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Silme istekleri gönderildi ve oturumun kapatıldı ama bazı yerel veriler bu cihazdan kaldırılamadı.';

  @override
  String get deleteAccountPreparingDeletion => 'Silme hazırlanıyor...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total olay';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Bu, bu hesabın yerel girişini bu cihazdan kaldırır. Divine hesabını veya Nostr kimliğini silmez.\n\nTaslakların ve kliplerin bu hesap için bu cihazda kayıtlı kalır. Bu son yerel hesabınsa, giriş ekranına döneceksin.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Cihazdan kaldır';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Bu hesap bu cihazdan kaldırılsın mı?';

  @override
  String get deleteAccountReauthRequired =>
      'Hesabını silmek için tekrar giriş yap. Henüz hiçbir şey silinmedi.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Gönderilerin için silme istekleri gönderildi ama hesabını silme işlemini tamamlayamadık. Birazdan tekrar dene.';

  @override
  String get deleteAccountSuccess =>
      'Divine hesabın silindi. Nostr gönderilerin için silme istekleri gönderildi ancak bazı röleler, istemciler veya önbellekler kopyaları saklayabilir.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Hesap silme isteği gönderildi. Mevcut bazı gönderilerin silinmesi tek tek doğrulanamadı.';

  @override
  String get deleteAccountWarningBody =>
      'Bu, hesabın ve içeriğin için silme istekleri gönderir, mümkün olduğunda Divine hesabını siler ve bu cihazda oturumunu kapatır. Bazı röleler, istemciler ve arama dizinleri kopyaları saklayabilir. Oturum açmış diğer cihazlar, oradaki anahtarları kaldırana kadar aktif kalır. Bu hesap için bu cihazda kayıtlı taslaklar ve klipler silinir.';

  @override
  String get findPeopleNoContacts =>
      'Kişi bulunamadı.\nBurada görmek için insanları takip etmeye başla.';

  @override
  String get geoBlockedCityLabel => 'Şehir';

  @override
  String get geoBlockedCountryLabel => 'Ülke';

  @override
  String get geoBlockedDefaultReason =>
      'Bu hizmet, yerel düzenlemeler nedeniyle bulunduğun bölgede kullanılamıyor.';

  @override
  String get geoBlockedLegalNotice =>
      'Yerel yasalarına ve düzenlemelerine saygı duyuyoruz. Bu kısıtlama, IP adresi konumuna göre uygulanır.';

  @override
  String get geoBlockedRegionLabel => 'Bölge';

  @override
  String get geoBlockedTitle => 'Hizmet Kullanılamıyor';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Yükleme tekrar deneniyor…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Taslaklara Kaydet';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Taslaklara kaydedildi';

  @override
  String get uploadFailureSheetTitle => 'Yükleme Başarısız';

  @override
  String get uploadFailureSheetTryAgainButton => 'Tekrar Dene';

  @override
  String get videoEditorAudioImportAudio => 'Ses içe aktar';

  @override
  String get videoEditorAudioImportFailed => 'Ses içe aktarma başarısız.';

  @override
  String get publishErrorNotSignedIn =>
      'Video yayınlamak için lütfen giriş yap.';

  @override
  String get publishErrorNoRetry => 'Yeniden denenecek bir yükleme yok.';

  @override
  String get publishErrorNoInternet =>
      'İnternet bağlantısı yok. Wi-Fi\'ını veya mobil verini kontrol edip tekrar dene.';

  @override
  String get publishErrorServerUnreachable =>
      'Sunucuya ulaşılamadı. Lütfen birazdan tekrar dene.';

  @override
  String get publishErrorTimeout =>
      'Yükleme zaman aşımına uğradı. Daha güçlü bir bağlantı ya da daha küçük bir video dene.';

  @override
  String get publishErrorTls =>
      'Güvenli bağlantı kurulamadı. Ağını kontrol et — herkese açık Wi-Fi yüklemeleri engelleyebilir.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Medya sunucusu ($serverName) kullanılamıyor. Ayarlarından başka birini seçebilirsin.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Video dosyası sunucu için fazla büyük. Kırpmayı ya da kaliteyi düşürmeyi dene.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Medya sunucusunda ($serverName) dahili bir hata oluştu. Ayarlarından başka birini seçebilirsin.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Medya sunucusu ($serverName) geçici olarak çalışmıyor. Birazdan tekrar dene ya da ayarlarından başka birini seç.';
  }

  @override
  String get publishErrorForbidden => 'Bu sunucuya yükleme yapma iznin yok.';

  @override
  String get publishErrorFileNotFound =>
      'Video dosyası bulunamadı. Silinmiş olabilir. Yeniden kaydedip tekrar dene.';

  @override
  String get publishErrorLowStorage =>
      'Cihazında yeterli depolama alanı yok. Biraz yer açıp tekrar dene.';

  @override
  String get publishErrorThumbnailFailed =>
      'Video yüklendi ama küçük resim hazırlanamadı. Lütfen tekrar dene.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Video yüklendi ama gönderi yayınlanamadı. Röle ayarlarını kontrol edip tekrar dene.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Video yüklendi ama bu ses yeniden kullanıma açık değil. Paylaşmak için başka bir ses seç.';

  @override
  String get publishErrorInterrupted =>
      'Bu yükleme yarıda kaldı. Tekrar denemek ister misin?';

  @override
  String get publishErrorAccountChanged =>
      'Bu video başka bir hesaba ait. Paylaşmak için o hesaba geri dön.';

  @override
  String get publishErrorScheduleRejected =>
      'Relay bu paylaşımı sonrası için tutamadı. Başka bir saat seç ya da şimdi paylaş.';

  @override
  String get publishErrorGeneric =>
      'Bir şeyler ters gitti. Lütfen tekrar dene.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Bu bölüm paylaşıldı ama henüz serinde değil. Eklemek için tekrar dene.';

  @override
  String get publishErrorRateLimited =>
      'Şu anda çok fazla yükleme var. Biraz bekleyip tekrar dene.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Yükleme oturumun sona erdi. Lütfen tekrar dene.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine\'in yükleme izni yok. Ayarlarından uygulama izinlerini kontrol edip tekrar dene.';

  @override
  String get publishErrorOutOfMemory =>
      'Cihazının belleği azaldı. Bazı uygulamaları kapatıp tekrar dene.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Bu taslaktaki yazı ve çıkartmalar hazırlanamadı. Düzenleyicide aç ve tekrar paylaş.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Hesabın soru çıkartması paylaşamaz, çünkü yanıtlar özel mesaj olarak gelir. Çıkartmayı kaldır, sonra yeniden paylaş.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Hesabın etkinlik çıkartması paylaşamaz. Çıkartmayı kaldır, sonra yeniden paylaş.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Cihazın bu kadar çok ayrılmış klibi aynı anda dışa aktaramıyor. Birkaçını zaman çizelgesine geri koyup tekrar dene.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Cihazın bu kadar çok ayrılmış klibi aynı anda dışa aktaramıyor. Taslağı düzenleyicide aç, birkaçını zaman çizelgesine geri koy ve tekrar paylaş.';

  @override
  String get publishErrorUnknownServer => 'Bilinmeyen sunucu';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtre: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return '\"$query\" için sonuç bulunamadı';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return '$tag etiketli videoları görüntüle';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Ses: $creatorName tarafından $soundName. Ses ayrıntılarını görmek için dokun.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return '$creatorName tarafından orijinal ses. Bu sesi kullanmak için dokun.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Ses: $creatorName tarafından $soundName. Ayrıntıları görmek için dokun.';
  }

  @override
  String get soundDetailLoadError => 'Ses yüklenemedi. Lütfen tekrar dene.';

  @override
  String get soundDetailNotFoundMessage => 'Bu ses bulunamadı';

  @override
  String get soundDetailNotFoundTitle => 'Ses Bulunamadı';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count döngü';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Bu videonun sesi ayrı olarak kullanılamıyor.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Orijinal ses - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Bu kişi, Divine\'ın arşivde bulduğu orijinal bir Vine paylaşmış. Bu bir hesap doğrulama rozeti değil.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Profil onay işareti';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine bu onay işaretini ekip hesaplarına veriyor. NIP-05\'ten, doğrulanmış hesap bağlantılarından ve OG Viner durumundan ayrıdır.';

  @override
  String get unfollowConfirmButton => 'Takipten çık';

  @override
  String get videoClipSaveFailed => 'Klip kaydedilemedi';

  @override
  String videoClipSaveTo(String destination) {
    return '$destination konumuna kaydet';
  }

  @override
  String get videoClipDelete => 'Klibi sil';

  @override
  String get bugReportSendReport => 'Raporu Gönder';

  @override
  String get supportSubjectRequiredLabel => 'Konu *';

  @override
  String get supportPublicSubmissionTitle => 'Herkese açık GitHub gönderisi';

  @override
  String get supportPublicSubmissionMessage =>
      'Buraya yazdıkların, telefon modelin ve uygulama sürümü gibi temel cihaz bilgileriyle birlikte GitHub\'da yayınlanacak; böylece ekip herkese açık depolarımızdaki sorunlar üzerinde çalışabilecek. Hesabın da uygulamanın tanılama günlükleri de destek ekibimizde gizli kalır. Herkese açık olmasını istemediğin hiçbir şeyi ekleme.';

  @override
  String get supportRequiredHelper => 'Zorunlu';

  @override
  String get supportFieldLimitReached =>
      'Bu, izin verilen en fazla uzunluk. Bundan sonrası eklenmedi.';

  @override
  String get bugReportSubjectHint => 'Sorunun kısa özeti';

  @override
  String get bugReportDescriptionRequiredLabel => 'Ne oldu? *';

  @override
  String get bugReportDescriptionHint => 'Karşılaştığın sorunu anlat';

  @override
  String get bugReportStepsLabel => 'Yeniden Üretme Adımları';

  @override
  String get bugReportStepsHint =>
      '1. Şuraya git...\n2. Şuna dokun...\n3. Hatayı gör';

  @override
  String get bugReportExpectedBehaviorLabel => 'Beklenen Davranış';

  @override
  String get bugReportExpectedBehaviorHint => 'Bunun yerine ne olmalıydı?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Cihaz bilgileri ve günlükler otomatik olarak eklenecek.';

  @override
  String get bugReportProfileHoldTip =>
      'Kısayol: alt çubuk görünürken, herhangi bir ekrandan hata bildirmek için profil fotoğrafına basılı tut.';

  @override
  String get bugReportSuccessMessage =>
      'Teşekkürler! Raporunu aldık ve Divine\'i daha iyi yapmak için kullanacağız.';

  @override
  String get bugReportAttachImages => 'Görsel ekle';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$max görselden $count tanesi seçildi';
  }

  @override
  String get bugReportRemoveImage => 'Görseli kaldır';

  @override
  String get bugReportUploadFailed =>
      'Seçilen görseli yükleyemedik. Tekrar dene ya da raporu görselsiz gönder.';

  @override
  String get bugReportSendFailed =>
      'Hata raporu gönderilemedi. Lütfen daha sonra tekrar dene.';

  @override
  String get featureRequestSendRequest => 'İsteği Gönder';

  @override
  String get featureRequestSubjectHint => 'Fikrinin kısa özeti';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Ne istersin? *';

  @override
  String get featureRequestDescriptionHint => 'İstediğin özelliği anlat';

  @override
  String get featureRequestUsefulnessLabel => 'Bu nasıl faydalı olur?';

  @override
  String get featureRequestUsefulnessHint =>
      'Bu özelliğin sağlayacağı faydayı açıkla';

  @override
  String get featureRequestWhenLabel => 'Bunu ne zaman kullanırsın?';

  @override
  String get featureRequestWhenHint => 'Bunun işe yarayacağı durumları anlat';

  @override
  String get featureRequestSuccessMessage =>
      'Teşekkürler! Özellik isteğini aldık ve gözden geçireceğiz.';

  @override
  String get featureRequestSendFailed =>
      'Özellik isteği gönderilemedi. Lütfen daha sonra tekrar dene.';

  @override
  String get notificationFollowBack => 'Geri takip et';

  @override
  String get followingTitle => 'Takip Edilen';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName kullanıcısının takipleri';
  }

  @override
  String get followingFailedToLoadList => 'Takip edilen listesi yüklenemedi';

  @override
  String get followingEmptyTitle => 'Henüz kimseyi takip etmiyorsun';

  @override
  String get followersTitle => 'Takipçiler';

  @override
  String followersTitleForName(String displayName) {
    return '$displayName kullanıcısının takipçileri';
  }

  @override
  String get followersFailedToLoadList => 'Takipçi listesi yüklenemedi';

  @override
  String get followersEmptyTitle => 'Henüz takipçi yok';

  @override
  String get followersUpdateFollowFailed =>
      'Takip durumu güncellenemedi. Lütfen tekrar dene.';

  @override
  String get followersSortSemanticLabel => 'Takipçileri sırala';

  @override
  String get followingSortSemanticLabel => 'Takip edilenleri sırala';

  @override
  String get followSortTitle => 'Sıralama ölçütü';

  @override
  String get followSortSmart => 'Akıllı';

  @override
  String get followSortNewest => 'Önce en yeniler';

  @override
  String get followSortOldest => 'Önce en eskiler';

  @override
  String get newMessageTitle => 'Yeni mesaj';

  @override
  String get newMessageFindPeople => 'İnsan bul';

  @override
  String get newMessageNoContacts =>
      'Kişi bulunamadı.\nBurada görmek için insanları takip et.';

  @override
  String get newMessageNoUsersFound => 'Kullanıcı bulunamadı';

  @override
  String get newMessageNewGroup => 'Yeni grup';

  @override
  String get newMessageStartChat => 'Sohbeti başlat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sınır bu: sen dahil $count kişi.',
      one: 'Sınır bu: sen dahil $count kişi.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Hesap kullanılamıyor';

  @override
  String get userNotAvailableBody => 'Bu hesap şu anda kullanılamıyor.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Ayarlar kaydedilemedi. Lütfen tekrar dene.';

  @override
  String get blossomValidServerUrl =>
      'Lütfen geçerli bir sunucu URL\'si gir (örn. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom ayarları kaydedildi';

  @override
  String get blossomSaveTooltip => 'Kaydet';

  @override
  String get blossomAboutTitle => 'Blossom Hakkında';

  @override
  String get blossomAboutDescription =>
      'Blossom, videoları herhangi bir uyumlu sunucuya yüklemene olanak tanıyan merkeziyetsiz bir medya depolama protokolüdür. Varsayılan olarak videolar Divine\'in Blossom sunucusuna yüklenir. Onun yerine özel bir sunucu kullanmak için aşağıdaki seçeneği etkinleştir.';

  @override
  String get blossomUseCustomServer => 'Özel Blossom Sunucusu Kullan';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Videoların özel Blossom sunucuna yüklenecek';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Videoların şu anda Divine\'in Blossom sunucusuna yükleniyor';

  @override
  String get blossomCustomServerUrl => 'Özel Blossom Sunucu URL\'si';

  @override
  String get blossomCustomServerHelper =>
      'Özel Blossom sunucunun URL\'sini gir';

  @override
  String get blossomPopularServers => 'Popüler Blossom Sunucuları';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom sunucu URL\'si https:// kullanmalı';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Çapraz gönderi ayarı güncellenemedi';

  @override
  String get blueskySignInRequired =>
      'Bluesky ayarlarını yönetmek için giriş yap';

  @override
  String get blueskyPublishVideos => 'Videoları Bluesky\'a yayınla';

  @override
  String get blueskyEnabledSubtitle => 'Videoların Bluesky\'a yayınlanacak';

  @override
  String get blueskyDisabledSubtitle => 'Videoların Bluesky\'a yayınlanmayacak';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Geçmiş videoların da paylaşılacak';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Bunu açtığında Divine eski videolarını Bluesky’ye göndermeye başlar; en eskilerden başlar ve günlük sınırı aceleye getirmez.';

  @override
  String get blueskyHandle => 'Bluesky Kullanıcı Adı';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'Durum';

  @override
  String get blueskyStatusReady => 'Hesap hazırlandı ve kullanıma hazır';

  @override
  String get blueskyStatusPending => 'Hesap hazırlanıyor...';

  @override
  String get blueskyStatusFailed => 'Hesap hazırlama başarısız';

  @override
  String get blueskyStatusDisabled => 'Hesap devre dışı';

  @override
  String get blueskyStatusNotLinked => 'Bağlı Bluesky hesabı yok';

  @override
  String get blueskyUsernameRequired =>
      'Bluesky\'da paylaşmadan önce bir divine.video kullanıcı adı ayarla';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Bluesky\'da paylaşım için alınmış bir kullaniciadi.divine.video adresi gerekir.';

  @override
  String get blueskyUsernameSyncPending =>
      'Divine kullanıcı adın alındı. Bluesky ile bağlıyoruz — birazdan tekrar dene.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Divine kullanıcı adını kontrol edemedik. Tekrar dene.';

  @override
  String get blueskySetUpHandle => 'Ayarla';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Bluesky\'da paylaşım geçici olarak kullanılamıyor. Lütfen tekrar dene.';

  @override
  String get searchSomethingWentWrong => 'Bir şeyler ters gitti';

  @override
  String get searchTryAgain => 'Tekrar dene';

  @override
  String get searchForLists => 'Liste ara';

  @override
  String get searchFindCuratedVideoLists => 'Küratörlü video listelerini bul';

  @override
  String get searchEnterQuery => 'Bir arama terimi girin';

  @override
  String get searchDiscoverSomethingInteresting => 'İlginç bir şey keşfet';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Kişiler';

  @override
  String get searchPeopleLoadingLabel => 'Kişi sonuçları yükleniyor';

  @override
  String get searchTagsSectionHeader => 'Etiketler';

  @override
  String get searchTagsLoadingLabel => 'Etiket sonuçları yükleniyor';

  @override
  String get searchVideosSectionHeader => 'Videolar';

  @override
  String get searchVideosLoadingLabel => 'Video sonuçları yükleniyor';

  @override
  String get searchVideosSortOptionsLabel => 'Video sonuçlarını sırala';

  @override
  String get searchVideosSortTrending => 'Popüler';

  @override
  String get searchVideosSortLoops => 'En çok döngü';

  @override
  String get searchVideosSortEngagement => 'En çok etkileşim';

  @override
  String get searchVideosSortRecent => 'En yeni';

  @override
  String get searchListsSectionHeader => 'Listeler';

  @override
  String get searchListsLoadingLabel => 'Liste sonuçları yükleniyor';

  @override
  String get cameraAgeRestriction =>
      'İçerik oluşturmak için 16 yaşında veya daha büyük olmalısın';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker rölesi wss:// kullanmalı (ws:// sadece localhost için izinli)';

  @override
  String get timeNow => 'şimdi';

  @override
  String timeShortMinutes(int count) {
    return '${count}dk';
  }

  @override
  String timeShortHours(int count) {
    return '${count}sa';
  }

  @override
  String timeShortDays(int count) {
    return '${count}g';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}hf';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}ay';
  }

  @override
  String timeShortYears(int count) {
    return '${count}yıl';
  }

  @override
  String get timeVerboseNow => 'Şimdi';

  @override
  String timeAgo(String time) {
    return '$time önce';
  }

  @override
  String get timeToday => 'Bugün';

  @override
  String get timeYesterday => 'Dün';

  @override
  String get timeJustNow => 'az önce';

  @override
  String timeMinutesAgo(int count) {
    return '${count}dk önce';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}sa önce';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}g önce';
  }

  @override
  String get draftTimeJustNow => 'Az önce';

  @override
  String get contentLabelNudity => 'Çıplaklık';

  @override
  String get contentLabelSexualContent => 'Cinsel İçerik';

  @override
  String get contentLabelPornography => 'Pornografi';

  @override
  String get contentLabelGraphicMedia => 'Rahatsız Edici İçerik';

  @override
  String get contentLabelViolence => 'Şiddet';

  @override
  String get contentLabelSelfHarm => 'Kendine Zarar Verme/İntihar';

  @override
  String get contentLabelDrugUse => 'Uyuşturucu Kullanımı';

  @override
  String get contentLabelAlcohol => 'Alkol';

  @override
  String get contentLabelTobacco => 'Tütün/Sigara';

  @override
  String get contentLabelGambling => 'Kumar';

  @override
  String get contentLabelProfanity => 'Küfür';

  @override
  String get contentLabelHateSpeech => 'Nefret Söylemi';

  @override
  String get contentLabelHarassment => 'Taciz';

  @override
  String get contentLabelFlashingLights => 'Yanıp Sönen Işıklar';

  @override
  String get contentLabelAiGenerated => 'Yapay Zekâ Üretimi';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Dolandırıcılık';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Yanıltıcı';

  @override
  String get contentLabelSensitiveContent => 'Hassas İçerik';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName videonu beğendi';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName etiketlendiğin bir videoyu beğendi';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName yorumunu beğendi';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName yorumunu beğendi';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName videona yorum yaptı';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName seni takip etmeye başladı';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName senden bahsetti';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName videonu paylaştı';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName yeni bir vine paylaştı';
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
      other: '$count vine\'ını',
      one: 'vine\'ını',
    );
    return '$actorName, $_temp0 $listName listesine ekledi';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName yorumuna yanıt verdi';
  }

  @override
  String get notificationAndConnector => 've';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişi daha',
      one: '1 kişi daha',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Yeni bir güncellemen var';

  @override
  String get commentReplyToPrefix => 'Yan:';

  @override
  String get commentsErrorLoadFailed => 'Yorumlar yüklenemedi';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Yorum yapmak için giriş yap';

  @override
  String get commentsErrorPostCommentFailed => 'Yorum paylaşılamadı';

  @override
  String get commentsErrorPostReplyFailed => 'Yanıt paylaşılamadı';

  @override
  String get commentsErrorEditFailed => 'Yorum düzenlenemedi';

  @override
  String get commentsErrorNotAuthenticatedInteract => 'Katılmak için giriş yap';

  @override
  String get commentsErrorVoteFailed => 'Yoruma oy verilemedi';

  @override
  String get commentsErrorBlockFailed => 'Kullanıcı engellenemedi';

  @override
  String get commentsErrorDeleteFailed => 'Yorum silinemedi';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Yorum',
      one: '$count Yorum',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count yeni';
  }

  @override
  String get commentsVideoReplyPending => 'Gönderiliyor…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Video yanıtınız gönderiliyor';

  @override
  String get commentsSortRecent => 'En yeni';

  @override
  String get commentsSortTop => 'En iyi';

  @override
  String get commentsSortSemanticLabel => 'Yorum sıralaması';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Gizli yorumları göster';

  @override
  String get commentsHiddenNotice =>
      'İçerik üreticisi bu yorumları bilerek gizledi.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Bu yorumları Divine\'da sen gizledin. Diğer uygulamalar ve siteler onları hâlâ gösterebilir, bu yüzden zararlı olan her şeyi bildir.';

  @override
  String get commentHiddenReportPrompt => 'Bu yorumu bildirmek de ister misin?';

  @override
  String get commentHiddenReportAction => 'Bildir';

  @override
  String get commentHiddenByCreator => 'İçerik üreticisi gizledi';

  @override
  String get commentHiddenByYou => 'Sen gizledin';

  @override
  String get commentOptionsHideLabel => 'Yorumu gizle';

  @override
  String get commentOptionsHideSemanticLabel => 'Bu yorumu videonda gizle';

  @override
  String get commentOptionsShowLabel => 'Yorumu göster';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Bu yorumu videonda yeniden göster';

  @override
  String get commentsErrorModerationFailed =>
      'Gizli yorumlar güncellenemedi. Tekrar dene.';

  @override
  String get commentReply => 'Yanıtla';

  @override
  String get commentReplySemanticLabel => 'Yorumu yanıtla';

  @override
  String get commentUpvoteLabel => 'Yorumu beğen';

  @override
  String get commentRemoveUpvoteLabel => 'Beğeniyi kaldır';

  @override
  String get commentDownvoteLabel => 'Yorumu beğenme';

  @override
  String get commentRemoveDownvoteLabel => 'Beğenmemeyi kaldır';

  @override
  String get commentsInputHint => 'Yorum ekle...';

  @override
  String get commentsInputHintEdit => 'Yorumu düzenle...';

  @override
  String get commentsEmptyTitle => 'Henüz yorum yok';

  @override
  String get commentsEmptySubtitle => 'Partiyi sen başlat!';

  @override
  String get draftUntitled => 'Başlıksız';

  @override
  String get contentWarningNone => 'Yok';

  @override
  String get textBackgroundNone => 'Yok';

  @override
  String get textBackgroundSolid => 'Opak';

  @override
  String get textBackgroundHighlight => 'Vurgulama';

  @override
  String get textBackgroundTransparent => 'Saydam';

  @override
  String get textAlignLeft => 'Sol';

  @override
  String get textAlignRight => 'Sağ';

  @override
  String get textAlignCenter => 'Ortala';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Kamera henüz web\'de desteklenmiyor';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Kamera ile çekim ve kayıt henüz web sürümünde kullanılamıyor.';

  @override
  String get cameraPermissionBackToFeed => 'Akışa geri dön';

  @override
  String get cameraCouldNotStart => 'Kamera başlatılamadı';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine yalnızca Mac\'inin kamerasıyla veya iPhone\'unla kayıt yapar.\nMacBook\'un varsa kapağını aç. Yoksa iPhone\'unu yaklaştır ve tekrar dene.';

  @override
  String get cameraUnsupportedPlatform =>
      'Kamera bu platformda henüz kullanılamıyor.\nYine de videolara göz atıp izleyebilirsin.';

  @override
  String get cameraPermissionErrorTitle => 'İzin hatası';

  @override
  String get cameraPermissionErrorDescription =>
      'İzinler kontrol edilirken bir sorun oluştu.';

  @override
  String get cameraPermissionRetry => 'Tekrar dene';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Kamera ve mikrofona erişime izin ver';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Bu, videoları doğrudan uygulama içinde çekip düzenlemeni sağlar, daha fazlasını değil.';

  @override
  String get cameraPermissionGoToSettings => 'Ayarlara git';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Neden altı saniye?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Kısa klipler kendiliğindenlik için alan yaratır. 6 saniyelik format, anların gerçekleştiği anda otantik anları yakalamanıza yardımcı olur.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Anladım!';

  @override
  String get videoRecorderUploadTitle => 'Neden yükleme yok?';

  @override
  String get videoRecorderUploadBody =>
      'Divine\'da gördüğün şey insan yapımı: ham ve o an yakalanmış. Çok yapımcı veya yapay zekâ tarafından üretilmiş yüklemelere izin veren platformların aksine, doğrudan kamera deneyiminin özgünlüğüne öncelik veriyoruz.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Yaratımı uygulama içinde tutarak, içeriğin gerçek ve düzenlenmemiş olduğunu daha iyi garanti edebiliyoruz. Şu anda harici galeriden yüklemelere açmıyoruz; bu özgünlüğü korumak ve topluluğumuzu sentetik içerikten mümkün olduğunca uzak tutmak için.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Gerçek bir şey çekmek için Capture veya Classic\'e geç.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Doğrulamanın nasıl çalıştığını öğren';

  @override
  String get videoRecorderAutosaveFoundTitle => 'Devam eden bir çalışma bulduk';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Kaldığınız yerden devam etmek ister misiniz?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Evet, devam et';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Hayır, yeni video başlat';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Taslağınız geri yüklenemedi';

  @override
  String get videoRecorderStopRecordingTooltip => 'Kaydı durdur';

  @override
  String get videoRecorderStartRecordingTooltip => 'Kaydı başlat';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Kaydediliyor. Durdurmak için herhangi bir yere dokunun';

  @override
  String get videoRecorderTapToStartLabel =>
      'Kaydı başlatmak için herhangi bir yere dokunun';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Son klibi sil';

  @override
  String get videoRecorderSwitchCameraLabel => 'Kamerayı değiştir';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'İki kamerayla birden kaydet';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Kameraların yerini değiştir';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Dikey ve kare arasında geçiş yap';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return '$zoom× yakınlaştır';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Izgarayı değiştir';

  @override
  String get videoRecorderSoundLockedHint =>
      'Kliplerin bu sesle senkronize. Başka bir ses seçmek için onları sil.';

  @override
  String get videoRecorderClipDeletedMessage => 'Klip çöp kutusuna taşındı';

  @override
  String get videoRecorderClipUndoLabel => 'Geri al';

  @override
  String get libraryTrashEmptyTitle => 'Çöp kutusu boş';

  @override
  String get libraryTrashEmptySubtitle =>
      'Silinen klipler kalıcı olarak kaldırılmadan önce 30 gün burada tutulur.';

  @override
  String get libraryTrashRestoreLabel => 'Geri yükle';

  @override
  String get libraryTrashDeleteNowLabel => 'Şimdi sil';

  @override
  String get libraryTrashEmptyAllLabel => 'Çöp kutusunu boşalt';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Klip şimdi silinsin mi?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Bu işlem klibi hemen çöp kutusundan kaldırır.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Çöp kutusu boşaltılsın mı?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klibi',
      one: '1 klibi',
    );
    return 'Bu işlem $_temp0 hemen çöp kutusundan kalıcı olarak siler.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip geri yüklendi',
      one: 'Klip geri yüklendi',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip kalıcı olarak silindi',
      one: 'Klip kalıcı olarak silindi',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Video kaydediciyi kapat';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Video düzenleyiciye devam et';

  @override
  String get videoRecorderCameraPreviewLabel => 'Kamera önizlemesi';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Kamerayı odakla';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return '$mode moduna geç';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Video oluşturulamadı. Tekrar deneyin.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count çekim kaldı',
      zero: 'Kalan çekim yok',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Flaşı değiştir';

  @override
  String get videoRecorderCycleTimerLabel => 'Zamanlayıcıyı değiştir';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'En-boy oranını değiştir';

  @override
  String get videoRecorderRailFlashLabel => 'Flaş';

  @override
  String get videoRecorderRailFlipLabel => 'Çevir';

  @override
  String get videoRecorderRailAspectRatioLabel => 'En-boy oranı';

  @override
  String get videoRecorderRailTimerLabel => 'Zamanlayıcı';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Hayalet kare';

  @override
  String get videoRecorderGhostFrameOff => 'Kapalı';

  @override
  String get videoRecorderGhostFrameLastTake => 'Son çekim';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Son çekimin nerede bittiğini gör ve tam oradan devam et.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Döngü başı';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Videonun ilk karesini gör, kesintisiz bir döngü için onunla bitir.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Çift kamera';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Kamera seçeneklerini göster';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Kamera seçeneklerini gizle';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'Kamera ayarlarını aç';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Ayarlar';

  @override
  String get videoRecorderCameraSettingsTitle => 'Kamera ayarları';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Vizör';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Izgara';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Görüntüyü üçe bölen çizgiler gösterir';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Üçe böl';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'İkiye böl';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Bölünmüş ekranlar için ortadan geçen çizgiler gösterir';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Dörde böl';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Görüntüyü dörde bölen çizgiler gösterir';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Kareler';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Küçük karelerden oluşan sık bir ızgara gösterir';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Su terazisi';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Kamera düz olduğunda yeşile dönen bir çizgi gösterir';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Pozlama';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Parlaklık';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Pozlamayı kilitle';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Parlaklığı klipten klibe aynı tutar';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Düşük ışık güçlendirme';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Karanlık sahneleri aydınlatır ama video orada takılabilir';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Ağır çekim';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Normal hız';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Yarım hız';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Çeyrek hız';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => 'Sekizde bir hız';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$fps fps\'de $speed, sessiz';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Ses eklenmişken kullanılamaz';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Otomatik';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manuel';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel => 'Manuel pozlama';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ISO ve deklanşör hızını kendin ayarla. Parlaklık, düşük ışık güçlendirme ve otomatik flaş kapanır.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Deklanşör hızı';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator saniye';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Odak';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Odağı kilitle';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Odağı mevcut mesafede tutar';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Manuel odak';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Odağı kendin ayarla. Sürüklerken keskin kenarlar kırmızı yanar.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Mesafe';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Yakın';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Uzak';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Beyaz dengesi';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Işık';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Otomatik';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Ampul';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Floresan';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Gün ışığı';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Bulutlu';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Beyaz dengesini kilitle';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Renkleri klipten klibe aynı tutar';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Yalnızca Otomatik ile';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Manuel beyaz dengesi';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Renk sıcaklığını ve tonu kendin ayarla.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Görünüm';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Vizörde değil, düzenleyicide görünür';

  @override
  String get videoRecorderFilterOriginal => 'Orijinal';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Filtreleri göster';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Kayıt düğmesinin yanından bir filtre seç ya da vizörde kaydır';

  @override
  String get videoRecorderNextFilterAction => 'Sonraki filtre';

  @override
  String get videoRecorderPreviousFilterAction => 'Önceki filtre';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtre: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikrofon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Otomatik';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Mikrofonu kamera seçer';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Telefon mikrofonu';

  @override
  String get videoRecorderMicrophoneWired => 'Kablolu';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, daha düşük kalitede kaydeder';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Tümünü sıfırla';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Kamerayı çevirdiğinde ya da kapattığında pozlama, odak ve beyaz dengesi otomatiğe döner.';

  @override
  String get videoRecorderStabilizationLabel => 'Sabitleme';

  @override
  String get videoRecorderStabilizationModeOff => 'Kapalı';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standart';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Sinematik';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Sinematik Genişletilmiş';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Önizleme için optimize';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Düşük gecikme';

  @override
  String get videoRecorderStabilizationModeAuto => 'Otomatik';

  @override
  String get videoRecorderFlashValueOff => 'Kapalı';

  @override
  String get videoRecorderFlashValueOn => 'Açık';

  @override
  String get videoRecorderFlashValueAuto => 'Otomatik';

  @override
  String get videoRecorderTimerValueOff => 'Kapalı';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 saniye';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 saniye';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 saniye';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Kare';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Dikey';

  @override
  String get videoRecorderCameraValueFront => 'Ön kamera';

  @override
  String get videoRecorderCameraValueBack => 'Arka kamera';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Klip kütüphanesi, klip yok';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Klip kütüphanesini aç, $clipCount klip',
      one: 'Klip kütüphanesini aç, 1 klip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Stop motion kütüphanesini aç, $frameCount kare',
      one: 'Stop motion kütüphanesini aç, 1 kare',
      zero: 'Stop motion kütüphanesini aç',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Kamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Kamerayı aç';

  @override
  String get videoEditorLibraryLabel => 'Kütüphane';

  @override
  String get videoEditorTextLabel => 'Metin';

  @override
  String get videoEditorDrawLabel => 'Çiz';

  @override
  String get videoEditorCensorLabel => 'Sansürle';

  @override
  String get videoEditorBlurLabel => 'Bulanıklaştır';

  @override
  String get videoEditorFilterLabel => 'Filtre';

  @override
  String get videoEditorTuneLabel => 'Ayarla';

  @override
  String get videoEditorEffectsLabel => 'Efektler';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Efekt düzenleyiciyi aç';

  @override
  String get videoEditorEffectNone => 'Yok';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pikselleştir';

  @override
  String get videoEditorEffectRgbSplit => 'RGB Ayrışma';

  @override
  String get videoEditorEffectTvStatic => 'Parazit';

  @override
  String get videoEditorEffectPixelPulse => 'Piksel Nabzı';

  @override
  String get videoEditorEffectOldFilm => 'Eski Film';

  @override
  String get videoEditorEffectStrobe => 'Stroboskop';

  @override
  String get videoEditorEffectNegativeFlash => 'Negatif Flaş';

  @override
  String get videoEditorEffectVignette => 'Vinyet';

  @override
  String get videoEditorEffectBlockGlitch => 'Blok Glitch';

  @override
  String get videoEditorEffectFilmGrain => 'Film Greni';

  @override
  String get videoEditorEffectSignalInterference => 'Sinyal Bozulması';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Sarsıntı';

  @override
  String get videoEditorEffectZoomPulse => 'Zoom Nabzı';

  @override
  String get videoEditorEffectMirror => 'Ayna';

  @override
  String get videoEditorEffectKaleidoscope => 'Kaleydoskop';

  @override
  String get videoEditorEffectSplitScreen => 'Bölünmüş Ekran';

  @override
  String get videoEditorEffectWave => 'Dalga';

  @override
  String get videoEditorEffectGlow => 'Parıltı';

  @override
  String get videoEditorEffectEcho => 'Yankı';

  @override
  String get videoEditorEffectTimeSplit => 'Zaman Bölme';

  @override
  String get videoEditorEffectTimeMirror => 'Zaman Aynası';

  @override
  String get videoEditorEffectLenticular => 'Lentiküler Kart';

  @override
  String get videoEditorEffectLongExposure => 'Uzun Pozlama';

  @override
  String get videoEditorEffectMotionOnly => 'Sadece Hareket';

  @override
  String get videoEditorEffectStutter => 'Takılma';

  @override
  String get videoEditorEffectTimeWarp => 'Zaman Bükme';

  @override
  String get videoEditorEffectCloneTrail => 'Klon İzi';

  @override
  String get videoEditorEffectTapeRewind => 'Kaset Geri Sarma';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Piksel Sıralama';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Piksel Germe';

  @override
  String get videoEditorEffectFisheye => 'Balık Gözü';

  @override
  String get videoEditorEffectPinch => 'Sıkıştırma';

  @override
  String get videoEditorEffectDrops => 'Damlalar';

  @override
  String get videoEditorEffectLightLeak => 'Işık Sızıntısı';

  @override
  String get videoEditorEffectLightRays => 'Işık Huzmeleri';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorfik';

  @override
  String get videoEditorEffectPrism => 'Prizma';

  @override
  String get videoEditorEffectWindowLight => 'Pencere Işığı';

  @override
  String get videoEditorEffectSpotlight => 'Spot Işık';

  @override
  String get videoEditorEffectDisco => 'Disko';

  @override
  String get videoEditorEffectLaser => 'Lazer';

  @override
  String get videoEditorEffectLightning => 'Şimşek';

  @override
  String get videoEditorEffectLensFlare => 'Lens parlaması';

  @override
  String get videoEditorEffectPoliceLights => 'Polis ışıkları';

  @override
  String get videoEditorEffectAurora => 'Kutup ışıkları';

  @override
  String get videoEditorEffectFirelight => 'Ateş ışığı';

  @override
  String get videoEditorEffectBlackLight => 'Kara ışık';

  @override
  String get videoEditorEffectInstantPhoto => 'Şipşak fotoğraf';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Kırık ekran';

  @override
  String get videoEditorEffectDigitalRain => 'Dijital yağmur';

  @override
  String get videoEditorEffectChalkboard => 'Kara tahta';

  @override
  String get videoEditorEffectUnderwater => 'Su altı';

  @override
  String get videoEditorEffectBlackHole => 'Kara delik';

  @override
  String get videoEditorEffectInsectEye => 'Böcek gözü';

  @override
  String get videoEditorEffectStarGlint => 'Yıldız parıltısı';

  @override
  String get videoEditorEffectTilt3d => '3D eğim';

  @override
  String get videoEditorEffectFrozenWindow => 'Donan Pencere';

  @override
  String get videoEditorEffectPixelDust => 'Piksel Tozu';

  @override
  String get videoEditorEffectRobotVision => 'Robot Görüşü';

  @override
  String get videoEditorEffectKnitted => 'Örgü';

  @override
  String get videoEditorEffectLineRelief => 'Çizgi Kabartma';

  @override
  String get videoEditorEffectFunhouseMirror => 'Lunapark Aynası';

  @override
  String get videoEditorEffectMirrorLake => 'Ayna Göl';

  @override
  String get videoEditorEffectFrost => 'Buz Çiçekleri';

  @override
  String get videoEditorEffectNeonFrame => 'Neon Çerçeve';

  @override
  String get videoEditorEffectPassingCar => 'Geçen Araba';

  @override
  String get videoEditorEffectPhotoRain => 'Fotoğraf Yağmuru';

  @override
  String get videoEditorEffectScratchArt => 'Kazıma Resim';

  @override
  String get videoEditorEffectVinyl => 'Plak';

  @override
  String get videoEditorEffectSandstorm => 'Kum Fırtınası';

  @override
  String get videoEditorEffectSnow => 'Kar';

  @override
  String get videoEditorEffectConfetti => 'Konfeti';

  @override
  String get videoEditorEffectHearts => 'Kalpler';

  @override
  String get videoEditorEffectSparkles => 'Pırıltılar';

  @override
  String get videoEditorEffectRain => 'Yağmur';

  @override
  String get videoEditorEffectLeaves => 'Yapraklar';

  @override
  String get videoEditorEffectBlossoms => 'Kiraz çiçeği';

  @override
  String get videoEditorEffectBubbles => 'Baloncuklar';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Notalar';

  @override
  String get videoEditorEffectStars => 'Yıldızlar';

  @override
  String get videoEditorEffectFireflies => 'Ateş böcekleri';

  @override
  String get videoEditorEffectEmbers => 'Kor';

  @override
  String get videoEditorEffectMoney => 'Para';

  @override
  String get videoEditorEffectBalloons => 'Balonlar';

  @override
  String get videoEditorEffectEmojiRain => 'Emoji yağmuru';

  @override
  String get videoEditorEffectFireworks => 'Havai fişek';

  @override
  String get videoEditorEffectFog => 'Sis';

  @override
  String get videoEditorEffectButterflies => 'Kelebekler';

  @override
  String get videoEditorEffectFlames => 'Alevler';

  @override
  String get videoEditorEffectShootingStars => 'Kayan yıldızlar';

  @override
  String get videoEditorEffectPaperPlanes => 'Kâğıt uçaklar';

  @override
  String get videoEditorEffectStreamers => 'Serpantinler';

  @override
  String get videoEditorEffectDandelions => 'Karahindibalar';

  @override
  String get videoEditorEffectBats => 'Yarasalar';

  @override
  String get videoEditorEffectStarFlight => 'Yıldız Uçuşu';

  @override
  String get videoEditorEffectColorPowder => 'Renkli Toz';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-Shift';

  @override
  String get videoEditorEffectZoomBlur => 'Zoom Bulanıklığı';

  @override
  String get videoEditorEffectSpinBlur => 'Dönme Bulanıklığı';

  @override
  String get videoEditorEffectHandheldSway => 'El Kamerası';

  @override
  String get videoEditorEffectSpeedLines => 'Hız Çizgileri';

  @override
  String get videoEditorEffectShockwave => 'Şok Dalgası';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Kalp Atışı';

  @override
  String get videoEditorEffectSlowZoom => 'Yavaş Zoom';

  @override
  String get videoEditorEffectPlasma => 'Plazma';

  @override
  String get videoEditorEffectEnergyWave => 'Enerji Dalgası';

  @override
  String get videoEditorEffectSmokeBurst => 'Duman Patlaması';

  @override
  String get videoEditorEffectComic => 'Çizgi Roman';

  @override
  String get videoEditorEffectSwirl => 'Girdap';

  @override
  String get videoEditorEffectRipple => 'Dalgacık';

  @override
  String get videoEditorEffectFlutedGlass => 'Yivli Cam';

  @override
  String get videoEditorEffectFrostedGlass => 'Buzlu Cam';

  @override
  String get videoEditorEffectTunnel => 'Tünel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Spiral Tünel';

  @override
  String get videoEditorEffectHeatHaze => 'Isı Dalgalanması';

  @override
  String get videoEditorEffectShatteredGlass => 'Kırık Cam';

  @override
  String get videoEditorEffectTinyPlanet => 'Minik Gezegen';

  @override
  String get videoEditorEffectEightBit => '8-Bit';

  @override
  String get videoEditorEffectAnaglyph => '3D Gözlük';

  @override
  String get videoEditorEffectCamcorder => 'Video Kamera';

  @override
  String get videoEditorEffectHandheld => 'El Konsolu Ekranı';

  @override
  String get videoEditorEffectFilmBurn => 'Film Yanığı';

  @override
  String get videoEditorEffectLedWall => 'LED Ekran';

  @override
  String get videoEditorEffectCctv => 'Güvenlik Kamerası';

  @override
  String get videoEditorEffectRiso => 'Riso Baskı';

  @override
  String get videoEditorEffectPopArt => 'Pop Art';

  @override
  String get videoEditorEffectPaperCut => 'Kâğıt Kesme';

  @override
  String get videoEditorEffectCrossStitch => 'Kanaviçe';

  @override
  String get videoEditorEffectBricks => 'Yapı Blokları';

  @override
  String get videoEditorEffectWatercolor => 'Suluboya';

  @override
  String get videoEditorEffectOilPaint => 'Yağlı Boya';

  @override
  String get videoEditorEffectPencilSketch => 'Karakalem';

  @override
  String get videoEditorEffectNeonEdges => 'Neon Kenarlar';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Vitray';

  @override
  String get videoEditorEffectThermal => 'Termal';

  @override
  String get videoEditorEffectNightVision => 'Gece Görüşü';

  @override
  String get videoEditorEffectXRay => 'Röntgen';

  @override
  String get videoEditorEffectHologram => 'Hologram';

  @override
  String get videoEditorEffectEmboss => 'Kabartma';

  @override
  String get videoEditorEffectBlueprint => 'Teknik Çizim';

  @override
  String get videoEditorEffectTealOrange => 'Turkuaz ve Turuncu';

  @override
  String get videoEditorEffectWarmFilm => 'Sıcak Film';

  @override
  String get videoEditorEffectSlideFilm => 'Slayt Filmi';

  @override
  String get videoEditorEffectCoolFilm => 'Soğuk Film';

  @override
  String get videoEditorEffectMatte => 'Mat';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach Bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Çapraz İşlem';

  @override
  String get videoEditorEffectGoldenHour => 'Altın Saat';

  @override
  String get videoEditorEffectMoonlight => 'Ay Işığı';

  @override
  String get videoEditorEffectSilver => 'Gümüş';

  @override
  String get videoEditorEffectInfrared => 'Kızılötesi';

  @override
  String get videoEditorEffectHorror => 'Korku';

  @override
  String get videoEditorEffectColorSplash => 'Renk Vurgusu';

  @override
  String get videoEditorEffectCyberpunk => 'Siberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Gökkuşağı döngüsü';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Sanat';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Bozulma';

  @override
  String get videoEditorEffectCategoryLight => 'Işık';

  @override
  String get videoEditorEffectCategoryMotion => 'Hareket';

  @override
  String get videoEditorEffectCategoryTime => 'Zaman';

  @override
  String get videoEditorEffectCategoryParticles => 'Parçacıklar';

  @override
  String get videoEditorEffectCategoryLooks => 'Görünümler';

  @override
  String get videoEditorEffectCategoryIntro => 'Giriş';

  @override
  String get videoEditorEffectCategoryOutro => 'Çıkış';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favoriler';

  @override
  String get videoEditorEffectCategoryOnVideo => 'Bu videoda';

  @override
  String get videoEditorEffectCategoryRecent => 'Son kullanılanlar';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Favorilere ekle: $effect';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Favorilerden çıkar: $effect';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return 'Favorilere eklendi: $effect';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return 'Favorilerden çıkarıldı: $effect';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Favorilerin güncellenemedi. Tekrar dene.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Geçiş Rengi, Siyahtan Beyaza';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Kenar Yumuşaklığı';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Bant Sayısı';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Kıvrım Sayısı';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Bulanıklık Gücü';

  @override
  String get videoEditorEffectShapeTvGlow => 'Parıltı Boyutu';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Film Yıpranması';

  @override
  String get videoEditorEffectShapeGlitchBlocks => 'Blok Şekli, Kareden Şeride';

  @override
  String get videoEditorEffectShapePixelateSize => 'Piksel boyutu';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Kanat Sayısı';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Lamel Sayısı';

  @override
  String get videoEditorEffectShapeInkDrops => 'Mürekkep Damlası Sayısı';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Diş Boyutu';

  @override
  String get videoEditorEffectShapeFogDensity => 'Buğu Yoğunluğu';

  @override
  String get videoEditorEffectShapeWipes => 'Silme Sayısı';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Kar Tanesi Boyutu';

  @override
  String get videoEditorEffectShapeCoinSize => 'Bozuk Para Boyutu';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Balon Boyutu';

  @override
  String get videoEditorEffectShapeCloudSize => 'Bulut Boyutu';

  @override
  String get videoEditorEffectShapePetalSize => 'Yaprak Boyutu';

  @override
  String get videoEditorEffectFadeIn => 'Belirme';

  @override
  String get videoEditorEffectFadeOut => 'Kararma';

  @override
  String get videoEditorEffectCircleOpen => 'Daire Açılış';

  @override
  String get videoEditorEffectCircleClose => 'Daire Kapanış';

  @override
  String get videoEditorEffectCinemaOpen => 'Sinema Açılış';

  @override
  String get videoEditorEffectCinemaClose => 'Sinema Kapanış';

  @override
  String get videoEditorEffectCurtainOpen => 'Perde Açılış';

  @override
  String get videoEditorEffectCurtainClose => 'Perde Kapanış';

  @override
  String get videoEditorEffectFocusIn => 'Netleşme';

  @override
  String get videoEditorEffectFocusOut => 'Bulanıklaşma';

  @override
  String get videoEditorEffectTvOn => 'TV Açılış';

  @override
  String get videoEditorEffectTvOff => 'TV Kapanış';

  @override
  String get videoEditorEffectCountdown => 'Geri Sayım';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch Açılış';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch Kapanış';

  @override
  String get videoEditorEffectPixelateIn => 'Piksel Açılış';

  @override
  String get videoEditorEffectPixelateOut => 'Piksel Kapanış';

  @override
  String get videoEditorEffectShutterOpen => 'Deklanşör Açılış';

  @override
  String get videoEditorEffectShutterClose => 'Deklanşör Kapanış';

  @override
  String get videoEditorEffectBlindsOpen => 'Jaluzi Açılış';

  @override
  String get videoEditorEffectBlindsClose => 'Jaluzi Kapanış';

  @override
  String get videoEditorEffectEyesOpen => 'Göz Açılışı';

  @override
  String get videoEditorEffectEyesClose => 'Göz Kapanışı';

  @override
  String get videoEditorEffectInkIn => 'Mürekkep Açılış';

  @override
  String get videoEditorEffectInkOut => 'Mürekkep Kapanış';

  @override
  String get videoEditorEffectZipperOpen => 'Fermuar Açılış';

  @override
  String get videoEditorEffectZipperClose => 'Fermuar Kapanış';

  @override
  String get videoEditorEffectBurnIn => 'Yanma Açılış';

  @override
  String get videoEditorEffectBurnOut => 'Yanma Kapanış';

  @override
  String get videoEditorEffectFoggyGlass => 'Buğulu Cam';

  @override
  String get videoEditorEffectFoggedUp => 'Buğulanan Cam';

  @override
  String get videoEditorEffectSnowWiper => 'Kar Sileceği';

  @override
  String get videoEditorEffectSnowedIn => 'Karla Kaplı';

  @override
  String get videoEditorEffectDayNight => 'Gece ve Gündüz';

  @override
  String get videoEditorEffectFourSeasons => 'Dört Mevsim';

  @override
  String get videoEditorEffectCube => 'Küp';

  @override
  String get videoEditorEffectBurningMotion => 'Alevli Hareket';

  @override
  String get videoEditorEffectEmojiMosaic => 'Emoji Mozaiği';

  @override
  String get videoEditorEffectSandDrawing => 'Kum Çizimi';

  @override
  String get videoEditorEffectSnowCover => 'Kar Örtüsü';

  @override
  String get videoEditorEffectSparkler => 'Maytap';

  @override
  String get videoEditorEffectGhosts => 'Hayaletler';

  @override
  String get videoEditorEffectEndlessZoom => 'Sonsuz Zoom';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Karalama Defteri';

  @override
  String get videoEditorEffectHeartBokeh => 'Kalpli Bokeh';

  @override
  String get videoEditorEffectConfettiCannon => 'Konfeti Topu';

  @override
  String get videoEditorEffectScratchOff => 'Kazıyarak Aç';

  @override
  String get videoEditorEffectScratchCard => 'Kazı Kazan';

  @override
  String get videoEditorEffectBalloonsAway => 'Uçup Giden Balonlar';

  @override
  String get videoEditorEffectBalloonWall => 'Balon Duvarı';

  @override
  String get videoEditorEffectCloudsPart => 'Bulutlar Açılıyor';

  @override
  String get videoEditorEffectCloudsClose => 'Bulutlar Kapanıyor';

  @override
  String get videoEditorEffectPetalsAway => 'Uçuşan Yapraklar';

  @override
  String get videoEditorEffectRosePetals => 'Gül Yaprakları';

  @override
  String get videoEditorFilterCategoryNatural => 'Doğal';

  @override
  String get videoEditorFilterCategoryVibrant => 'Canlı';

  @override
  String get videoEditorFilterCategoryWarm => 'Sıcak';

  @override
  String get videoEditorFilterCategoryCool => 'Soğuk';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Siyah beyaz';

  @override
  String get videoEditorFilterCategoryTints => 'Tonlar';

  @override
  String get videoEditorEffectSearchHint => 'Efekt ara';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Efekt bulunamadı. Başka bir kelime dene.';

  @override
  String get videoEditorFilterSearchHint => 'Filtre ara';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Filtre bulunamadı. Başka bir kelime dene.';

  @override
  String get videoEditorPickerSearchClose => 'Aramayı kapat';

  @override
  String get videoEditorFilterSettingsOpen => 'Filtre ayarları';

  @override
  String get videoEditorFilterLightTitle => 'Işık';

  @override
  String get videoEditorFilterLightReset => 'Işığı sıfırla';

  @override
  String get videoEditorFilterColorReset => 'Rengi sıfırla';

  @override
  String get videoEditorFilterOverlayTitle => 'Kaplama';

  @override
  String get videoEditorFilterOverlayReset => 'Kaplamayı sıfırla';

  @override
  String get videoEditorFilterCastTitle => 'Renk kayması';

  @override
  String get videoEditorFilterCastReset => 'Renk kaymasını sıfırla';

  @override
  String get videoEditorFilterBalanceTitle => 'Renk dengesi';

  @override
  String get videoEditorFilterBalanceReset => 'Renk dengesini sıfırla';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Sayı';

  @override
  String get videoEditorDropsSizeLabel => 'Boyut';

  @override
  String get videoEditorDropsSpeedLabel => 'Hız';

  @override
  String get videoEditorDropsFrostLabel => 'Buzlu cam';

  @override
  String get videoEditorDropsFringesLabel => 'Renk saçakları';

  @override
  String get videoEditorDropsShuffle => 'Karıştır';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Aynı anda tek bir Zaman efekti veya Datamosh. İkisi birlikte dışa aktarıldıktan sonra farklı görünür, bu yüzden buradaki diğerini değiştirdik.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Aynı anda tek bir Zaman efekti veya Datamosh. İkisi birlikte dışa aktarıldıktan sonra farklı görünür.';

  @override
  String get videoEditorEffectsOnBeat => 'Ritme göre';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Ritim aranıyor…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'Bu seste düzenli bir ritim yok';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Müzik ekle ya da bir klibin sesini aç';

  @override
  String get videoEditorEffectsFollowSound => 'Sesi takip et';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Kapalı';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Tümü';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bas';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Orta';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Tiz';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Ses dinleniyor…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Ses okunamadı, bu yüzden efekt sabit kalıyor';

  @override
  String get videoEditorEffectSettingsOpen => 'Efekt ayarları';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Ayarlar: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds sn';
  }

  @override
  String get videoEditorEffectHitDuration => 'Süre';

  @override
  String get videoEditorEffectHitRepeat => 'Tekrarla';

  @override
  String get videoEditorEffectHitOnce =>
      'Bir kez, efektin zaman çizelgesinde başladığı yerde';

  @override
  String get videoEditorEffectHitInterval => 'Aralık';

  @override
  String get videoEditorEffectLookTitle => 'Görünüm';

  @override
  String get videoEditorEffectHitHorizontal => 'Yatay konum';

  @override
  String get videoEditorEffectHitVertical => 'Dikey konum';

  @override
  String get videoEditorEffectHitReach => 'Menzil';

  @override
  String get videoEditorEffectHitShake => 'Sarsıntı';

  @override
  String get videoEditorEffectHitPunch => 'Zoom darbesi';

  @override
  String get videoEditorEffectLookReset => 'Görünümü sıfırla';

  @override
  String get videoEditorEffectTimingTitle => 'Zamanlama';

  @override
  String get videoEditorEffectTimingReset => 'Zamanlamayı sıfırla';

  @override
  String get videoEditorEffectMotionTitle => 'Hareket';

  @override
  String get videoEditorEffectMotionReset => 'Hareketi sıfırla';

  @override
  String get videoEditorEffectSettingFocus => 'Odak';

  @override
  String get videoEditorEffectSettingWidth => 'Genişlik';

  @override
  String get videoEditorEffectSettingDirection => 'Yön';

  @override
  String get videoEditorEffectSettingHorizontal => 'Yatay';

  @override
  String get videoEditorEffectSettingVertical => 'Dikey';

  @override
  String get videoEditorEffectSettingClockwise => 'Saat yönünde';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Saat yönünün tersine';

  @override
  String get videoEditorEffectSettingZoomIn => 'Yakınlaştır';

  @override
  String get videoEditorEffectSettingZoomOut => 'Uzaklaştır';

  @override
  String get videoEditorEffectSettingSpacing => 'Aralık';

  @override
  String get videoEditorEffectSettingAngle => 'Açı';

  @override
  String get videoEditorEffectSettingHue => 'Ton';

  @override
  String get videoEditorEffectSettingLength => 'Uzunluk';

  @override
  String get videoEditorEffectSettingSensitivity => 'Hassasiyet';

  @override
  String get videoEditorEffectSettingPosition => 'Konum';

  @override
  String get videoEditorEffectSettingWind => 'Rüzgâr';

  @override
  String get videoEditorEffectSettingDotSize => 'Nokta boyutu';

  @override
  String get videoEditorEffectSettingOutline => 'Kontur';

  @override
  String get videoEditorEffectSettingDepth => 'Derinlik';

  @override
  String get videoEditorEffectSettingLevels => 'Seviyeler';

  @override
  String get videoEditorEffectSettingPixelSize => 'Piksel boyutu';

  @override
  String get videoEditorEffectSettingOffset => 'Kayma';

  @override
  String get videoEditorEffectSettingBrushSize => 'Fırça boyutu';

  @override
  String get videoEditorEffectSettingDensity => 'Yoğunluk';

  @override
  String get videoEditorEffectSettingGrain => 'Gren';

  @override
  String get videoEditorEffectSettingGrid => 'Izgara';

  @override
  String get videoEditorEffectSettingLayers => 'Katmanlar';

  @override
  String get videoEditorEffectSettingShadow => 'Gölge';

  @override
  String get videoEditorEffectSettingFirstInk => 'Birinci mürekkep';

  @override
  String get videoEditorEffectSettingSecondInk => 'İkinci mürekkep';

  @override
  String get videoEditorEffectSettingLeftLight => 'Sol ışık';

  @override
  String get videoEditorEffectSettingRightLight => 'Sağ ışık';

  @override
  String get videoEditorEffectSettingColors => 'Renkler';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Orijinal';

  @override
  String get videoEditorEffectSettingSingleColor => 'Tek renk';

  @override
  String get videoEditorEffectSettingDelay => 'Gecikme';

  @override
  String get videoEditorEffectSettingDown => 'Aşağı';

  @override
  String get videoEditorEffectSettingUp => 'Yukarı';

  @override
  String get videoEditorEffectSettingRight => 'Sağa';

  @override
  String get videoEditorEffectSettingLeft => 'Sola';

  @override
  String get videoEditorEffectSettingFrequency => 'Sıklık';

  @override
  String get videoEditorEffectSettingDistance => 'Mesafe';

  @override
  String get videoEditorEffectSettingScanlines => 'Tarama çizgileri';

  @override
  String get videoEditorEffectSettingGrainSize => 'Gren boyutu';

  @override
  String get videoEditorEffectSettingSepia => 'Sepya';

  @override
  String get videoEditorEffectSettingFlicker => 'Titreme';

  @override
  String get videoEditorEffectSettingGlow => 'Parıltı';

  @override
  String get videoEditorEffectSettingVignette => 'Vinyet';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Dalga boyu';

  @override
  String get videoEditorEffectSettingRecLight => 'Yanıp sönen REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Tarih damgası';

  @override
  String get videoEditorEffectSettingDate => 'Tarih';

  @override
  String get videoEditorEffectSettingDateFormat => 'Biçim';

  @override
  String get videoEditorEffectSettingTime => 'Saat';

  @override
  String get videoEditorEffectSettingLightShade => 'Açık ton';

  @override
  String get videoEditorEffectSettingDarkShade => 'Koyu ton';

  @override
  String get videoEditorEffectSettingRange => 'Aralık';

  @override
  String get videoEditorEffectSettingSoftness => 'Yumuşaklık';

  @override
  String get videoEditorEffectSettingShape => 'Şekil';

  @override
  String get videoEditorEffectSettingLoop => 'Sonsuzluk';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Daha fazla emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Eğim';

  @override
  String get videoEditorEffectSettingStrength => 'Yoğunluk';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect ritme göre';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Ayarlar düzenleyicisini aç';

  @override
  String get videoEditorTuneBrightness => 'Parlaklık';

  @override
  String get videoEditorTuneContrast => 'Kontrast';

  @override
  String get videoEditorTuneSaturation => 'Doygunluk';

  @override
  String get videoEditorTuneExposure => 'Pozlama';

  @override
  String get videoEditorTuneHue => 'Renk tonu';

  @override
  String get videoEditorTuneTemperature => 'Sıcaklık';

  @override
  String get videoEditorTuneTint => 'Ton';

  @override
  String get videoEditorTuneFade => 'Solma';

  @override
  String get videoEditorTuneHighlights => 'Vurgular';

  @override
  String get videoEditorTuneShadows => 'Gölgeler';

  @override
  String get videoEditorTuneVibrance => 'Canlılık';

  @override
  String get videoEditorTuneSharpen => 'Keskinlik';

  @override
  String get videoEditorTuneColor => 'Renk';

  @override
  String get videoEditorTuneCurve => 'Eğri';

  @override
  String get videoEditorTuneLightness => 'Açıklık';

  @override
  String get videoEditorTuneColorRed => 'Kırmızı';

  @override
  String get videoEditorTuneColorOrange => 'Turuncu';

  @override
  String get videoEditorTuneColorYellow => 'Sarı';

  @override
  String get videoEditorTuneColorGreen => 'Yeşil';

  @override
  String get videoEditorTuneColorAqua => 'Su mavisi';

  @override
  String get videoEditorTuneColorBlue => 'Mavi';

  @override
  String get videoEditorTuneColorPurple => 'Mor';

  @override
  String get videoEditorTuneColorMagenta => 'Macenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Siyahlar';

  @override
  String get videoEditorTuneCurveMidtones => 'Orta tonlar';

  @override
  String get videoEditorTuneCurveWhites => 'Beyazlar';

  @override
  String get videoEditorTuneChanged => 'Değiştirildi';

  @override
  String get videoEditorAudioLabel => 'Ses';

  @override
  String get videoEditorAddTitle => 'Ekle';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Kütüphaneyi aç';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Ses düzenleyiciyi aç';

  @override
  String get videoEditorCaptionsLabel => 'Altyazılar';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Altyazı düzenleyicisini aç';

  @override
  String get videoEditorCaptionsStyleTab => 'Stil';

  @override
  String get videoEditorCaptionsCcOnly => 'Yalnızca CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'İzleyiciler altyazıları açıp kapatabilir.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Altyazılar videonun bir parçasıdır ve her zaman görünür.';

  @override
  String get videoEditorCaptionsCueStart => 'Başlangıç';

  @override
  String get videoEditorCaptionsCueEnd => 'Bitiş';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Videodaki konum';

  @override
  String get videoEditorCaptionsPresetCustom => 'Özel';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Özel stil';

  @override
  String get videoEditorCaptionsCustomApply => 'Uygula';

  @override
  String get videoEditorCaptionsCustomFont => 'Yazı tipi';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Metin rengi';

  @override
  String get videoEditorCaptionsCustomBackground => 'Arka plan';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Arka plan rengi';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Vurgu rengi';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animasyon';

  @override
  String get videoEditorCaptionsAnimationNone => 'Yok';

  @override
  String get videoEditorCaptionsAnimationFade => 'Solma';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Yay';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Altyazılar';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Dinliyoruz…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Sesini altyazı önerilerine dönüştürüyoruz.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Altyazılar hazır';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Hiç konuşma duyamadık';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Altyazıları yine de kendin yazabilirsin.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Konuşma tanıma bu cihazda kullanılamıyor';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Altyazıları kendin yazabilirsin.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Konuşma tanımaya izin verilmiyor';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Ayarlar\'dan aç ya da altyazıları kendin yaz.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Yazıya dökme bu sefer işe yaramadı';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Altyazıları kendin yazabilirsin.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Altyazıları kendim yazacağım';

  @override
  String get videoEditorCaptionsAddCue => 'Altyazı ekle';

  @override
  String get videoEditorCaptionsCueTextHint => 'Altyazı metni';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Tüm altyazıları kaldır';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Altyazılar kaldırılsın mı?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Tüm metin ve zamanlamalar silinecek.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Altyazı düzenleyicisini kapat';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Altyazıları onayla';

  @override
  String get videoEditorCaptionsPresetTitle => 'Altyazı stili';

  @override
  String get videoEditorCaptionsPresetSaved => 'Kayıtlı';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Kayıtlı stiller';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Geçerli stili kaydet';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Henüz kaydedilmiş bir şey yok. Kendi stilini oluştur, buraya kaydet ve aynı görünümü sonraki videonda kullan.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Kayıtlı stillerin yüklenemedi.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Stil adı';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Stili kaydet';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Kaydet';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle =>
      'Stili yeniden adlandır';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Yeniden adlandır';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '“$name” silinsin mi?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Bu stili zaten kullanan altyazılar görünümünü korur.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name stilini uygula';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return '$name için daha fazla seçenek';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Sıralamak için $name stilini sürükle';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return '“$name” olarak kaydedildi';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => 'Stil kaydedilemedi.';

  @override
  String get videoEditorTitleStylesLabel => 'Stiller';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Bu metin için kaydedilmiş stiller';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Henüz kaydedilmiş bir şey yok. Metnini istediğin gibi biçimlendir, stili buraya kaydet ve aynı görünümü sonraki videonda kullan.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Bu stili zaten kullanan metinler görünümünü korur.';

  @override
  String get videoEditorEffectStylesTitle => 'Efekt stilleri';

  @override
  String get videoEditorEffectStylesReadyMade => 'Hazır';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Ev Videosu';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Sessiz Film';

  @override
  String get videoEditorEffectStyleDaydream => 'Hayal';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Yaz Akşamı';

  @override
  String get videoEditorEffectStyleClubNight => 'Kulüp Gecesi';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neon Yağmur';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Perili Gece';

  @override
  String get videoEditorEffectStyleComicAction => 'Çizgi Roman Aksiyonu';

  @override
  String get videoEditorEffectStylesSaveCurrent =>
      'Bu videonun efektlerini kaydet';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Bir stil uygulamak bu videonun efektlerinin yerini alır. Geri al ile onları geri getirebilirsin.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Önce bu videoya bir efekt ekle, sonra görünümü buraya kaydet.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Henüz kaydedilmiş bir şey yok. Efekt karışımını buraya kaydet ve sonraki videona tek dokunuşla aynı görünümü ver.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Bu stili zaten kullanan videolar efektlerini korur.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klasik';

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
  String get videoEditorCaptionsPresetHeadline => 'Manşet';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Daktilo';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Kaligrafi';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Zarif';

  @override
  String get videoEditorCaptionsPresetBubble => 'Baloncuk';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Kalın';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Rüya gibi';

  @override
  String get videoEditorCaptionsPresetOcean => 'Okyanus';

  @override
  String get videoEditorCaptionsPresetSunny => 'Güneşli';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'El yazısı';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Damga';

  @override
  String get videoEditorCaptionsPresetOutline => 'Kontur';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Spot ışığı';

  @override
  String get videoEditorCaptionsPresetHype => 'Coşku';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Fosforlu kalem';

  @override
  String get videoEditorCaptionsPresetGlow => 'Parıltı';

  @override
  String get videoEditorCaptionsPresetComic => 'Çizgi roman';

  @override
  String get videoEditorCaptionsPresetCandy => 'Şeker';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Sinema';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Kelime kutusu';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Büyüyen kelime';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Birlikte söyle';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Prompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Tek kelime';

  @override
  String get videoEditorCaptionsPresetTyping => 'Yazılıyor';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Sinema sarısı';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Metin düzenleyiciyi aç';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Çizim düzenleyiciyi aç';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Videonun bir kısmını bulanıklaştır veya pikselleştir';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Filtre düzenleyiciyi aç';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Stiker düzenleyiciyi aç';

  @override
  String get videoEditorAudioVisualizerLabel => 'Görselleştirici';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Sesle birlikte hareket eden bir görselleştirici ekle';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Görselleştirici rengi';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Çubuklar';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Ayna';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Dalga';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Daire';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Ses';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Bloklar';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Baloncuk';

  @override
  String get videoEditorAudioVisualizerAdd => 'Görselleştirici ekle';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Yoğunluk';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Daha az';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Daha fazla';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Tepki';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Sakin';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Canlı';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Çubuk genişliği';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'İnce';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Geniş';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Örnek ritim';

  @override
  String get videoEditorSaveDraftTitle => 'Taslağınızı kaydedin?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Düzenlemelerinizi sonraya kaydedin veya atıp düzenleyiciden çıkın.';

  @override
  String get videoEditorSaveDraftButton => 'Taslağı kaydet';

  @override
  String get videoEditorDiscardChangesButton => 'Değişiklikleri sil';

  @override
  String get videoEditorKeepEditingButton => 'Düzenlemeye devam et';

  @override
  String get videoEditorDeleteLayerDropZone => 'Katman silme bırakma alanı';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Katmanı silmek için bırak';

  @override
  String get videoEditorDoneLabel => 'Bitti';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Videoyu oynat veya duraklat';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Bölme konumu geçersiz. Her iki klip de en az ${minDurationMs}ms uzunluğunda olmalıdır.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Seçili klibi kaydet';

  @override
  String get videoEditorSaveClip => 'Klibi kaydet';

  @override
  String get videoEditorClipSavedSuccess => 'Klip kütüphaneye kaydedildi';

  @override
  String get videoEditorClipSaveFailed => 'Klip kaydedilemedi';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Renk seçici';

  @override
  String get videoEditorUndoSemanticLabel => 'Geri al';

  @override
  String get videoEditorRedoSemanticLabel => 'Yinele';

  @override
  String get videoEditorTextColorSemanticLabel => 'Metin rengi';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Metin hizalama';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Metin arka planı';

  @override
  String get videoEditorTextDontWrap => 'Metni kaydırma';

  @override
  String get videoEditorTextWrapAtEdges => 'Kenarlarda kaydır';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Metin stili';

  @override
  String get videoEditorTextOutline => 'Kontur';

  @override
  String get videoEditorTextOutlineThickness => 'Kontur kalınlığı';

  @override
  String get videoEditorTextOutlineColor => 'Kontur rengi';

  @override
  String get videoEditorTextShadow => 'Gölge';

  @override
  String get videoEditorTextShadowStrength => 'Gölge yoğunluğu';

  @override
  String get videoEditorTextShadowColor => 'Gölge rengi';

  @override
  String get videoEditorTextLook => 'Efekt';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Parlama';

  @override
  String get videoEditorTextLookHollow => 'İçi boş';

  @override
  String get videoEditorTextLookChrome => 'Krom';

  @override
  String get videoEditorTextLookBreathe => 'Nefes';

  @override
  String get videoEditorTextLookEclipse => 'Tutulma';

  @override
  String get videoEditorTextLookOnFire => 'Alevler';

  @override
  String get videoEditorTextLookGold => 'Altın';

  @override
  String get videoEditorTextLookFillUp => 'Dolum';

  @override
  String get videoEditorTextLookDrip => 'Damlama';

  @override
  String get videoEditorTextLookPixel => 'Piksel';

  @override
  String get videoEditorTextLookJelly => 'Jöle';

  @override
  String get videoEditorTextLookZoomTrail => 'Zum izi';

  @override
  String get videoEditorTextLookSnowedIn => 'Karlı';

  @override
  String get videoEditorTextLookDancing => 'Dans';

  @override
  String get videoEditorTextLookScramble => 'Karışık';

  @override
  String get videoEditorTextLookLava => 'Lav';

  @override
  String get videoEditorTextLookCodeRain => 'Kod';

  @override
  String get videoEditorTextLookSplitFlap => 'Pano';

  @override
  String get videoEditorTextLookEarthquake => 'Deprem';

  @override
  String get videoEditorTextLookShatter => 'Paramparça';

  @override
  String get videoEditorTextLookCoinFlip => 'Yazı tura';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'İplerde';

  @override
  String get videoEditorTextLookRansomNote => 'Fidye notu';

  @override
  String get videoEditorTextLookMagnifier => 'Büyüteç';

  @override
  String get videoEditorTextLookLeopard => 'Leopar';

  @override
  String get videoEditorTextLookDiscoBall => 'Disko topu';

  @override
  String get videoEditorTextLookSprayPaint => 'Sprey boya';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Düşüş';

  @override
  String get videoEditorTextLookBlownAway => 'Rüzgârda';

  @override
  String get videoEditorTextLookGooglyEyes => 'Oynar gözler';

  @override
  String get videoEditorTextLookLittleLegs => 'Minik bacaklar';

  @override
  String get videoEditorTextLookRedacted => 'Sansürlü';

  @override
  String get videoEditorTextLookClouds => 'Bulutlar';

  @override
  String get videoEditorTextLookWordTiles => 'Harf taşları';

  @override
  String get videoEditorTextLookSparkler => 'Maytap';

  @override
  String get videoEditorTextLookContourLines => 'Eş yükselti';

  @override
  String get videoEditorTextLookSlotMachine => 'Slot makinesi';

  @override
  String get videoEditorTextLookPopcorn => 'Patlamış mısır';

  @override
  String get videoEditorTextLookWhirlwind => 'Hortum';

  @override
  String get videoEditorTextLookParachutes => 'Paraşütler';

  @override
  String get videoEditorTextLookStrength => 'Efekt yoğunluğu';

  @override
  String get videoEditorTextLineHeight => 'Satır yüksekliği';

  @override
  String get videoEditorTextLetterSpacing => 'Harf aralığı';

  @override
  String get videoEditorTextBold => 'Kalın';

  @override
  String get videoEditorTextItalic => 'İtalik';

  @override
  String get videoEditorTextUnderline => 'Altı çizili';

  @override
  String get videoEditorTextStrikethrough => 'Üstü çizili';

  @override
  String get videoEditorTextUppercase => 'Tümü büyük harf';

  @override
  String get videoEditorTextCurve => 'Kavis';

  @override
  String get videoEditorTextStyleFormat => 'Biçim';

  @override
  String get videoEditorTextThickness => 'Kalınlık';

  @override
  String get videoEditorTextStrength => 'Yoğunluk';

  @override
  String get videoEditorTextStyleInUse => 'Kullanımda';

  @override
  String get videoEditorTextFillSolid => 'Düz';

  @override
  String get videoEditorTextFillGradient => 'Gradyan';

  @override
  String get videoEditorTextGradientPresets => 'Hazır ayarlar';

  @override
  String get videoEditorTextGradientColors => 'Renkler';

  @override
  String get videoEditorTextGradientAddColor => 'Renk ekle';

  @override
  String get videoEditorTextGradientRemoveColor => 'Son rengi kaldır';

  @override
  String get videoEditorTextGradientSunset => 'Gün batımı';

  @override
  String get videoEditorTextGradientOcean => 'Okyanus';

  @override
  String get videoEditorTextGradientRainbow => 'Gökkuşağı';

  @override
  String get videoEditorTextGradientMint => 'Nane';

  @override
  String get videoEditorTextGradientCandy => 'Şeker';

  @override
  String get videoEditorTextGradientAurora => 'Kutup ışıkları';

  @override
  String get videoEditorTextGradientLeftToRight => 'Soldan sağa';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Sol üstten sağ alta';

  @override
  String get videoEditorTextGradientTopToBottom => 'Yukarıdan aşağıya';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Sağ üstten sol alta';

  @override
  String get videoEditorTextGradientRightToLeft => 'Sağdan sola';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Sağ alttan sol üste';

  @override
  String get videoEditorTextGradientBottomToTop => 'Aşağıdan yukarıya';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Sol alttan sağ üste';

  @override
  String get videoEditorFontSemanticLabel => 'Yazı tipi';

  @override
  String get videoEditorFontCategorySans => 'Tırnaksız';

  @override
  String get videoEditorFontCategoryHeadline => 'Başlık';

  @override
  String get videoEditorFontCategoryScript => 'Kaligrafi ve el yazısı';

  @override
  String get videoEditorFontCategorySerif => 'Tırnaklı';

  @override
  String get videoEditorFontCategoryEffect => 'Kontur ve efekt';

  @override
  String get videoEditorFontCategoryMono => 'Mono ve tekno';

  @override
  String get videoEditorFontCategoryThemed => 'Temalı';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Diğer alfabeler';

  @override
  String get videoEditorStickerCategoryParty => 'Parti ve Müzik';

  @override
  String get videoEditorStickerCategoryHands => 'Eller ve Yüzler';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro ve Teknoloji';

  @override
  String get videoEditorStickerCategoryTravel => 'Spor ve Seyahat';

  @override
  String get videoEditorStickerCategorySigns => 'Levhalar';

  @override
  String get videoEditorStickerCategoryEveryday => 'Günlük ve Güzellik';

  @override
  String get videoEditorNoStickersFound => 'Çıkartma bulunamadı';

  @override
  String get videoEditorNoStickersAvailable => 'Kullanılabilir çıkartma yok';

  @override
  String get videoEditorFailedLoadStickers => 'Çıkartmalar yüklenemedi';

  @override
  String get videoEditorVoiceOverLabel => 'Dış ses';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Kayıt $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Dış ses kaydet';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Kaydı başlat';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Kaydı durdur';

  @override
  String get videoEditorVoiceOverHint =>
      'Kaydetmek için dokun. İstediğin kadar çekim ekle.';

  @override
  String get videoEditorCensorHint =>
      'Gizlemek istediğin yerin üzerine sürükle.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kayıt',
      one: '1 kayıt',
      zero: 'Henüz kayıt yok',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Son kaydı sil';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Mikrofon erişimi gerekli';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Dış ses kaydetmek için mikrofon erişimine izin ver.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Ayarları aç';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Kayıt başladı';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Kayıt kaydedildi';

  @override
  String get videoEditorVoiceOverTooLong => 'Kayıt videonuzdan daha uzun';

  @override
  String get videoEditorPlaySemanticLabel => 'Oynat';

  @override
  String get videoEditorPauseSemanticLabel => 'Duraklat';

  @override
  String get videoEditorVolumeSemanticLabel => 'Sesi ayarla';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Ses seviyesi $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Ayarlamak için kaydır';

  @override
  String get videoEditorDetachLabel => 'Ayır';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Seçili klibi zaman çizelgesinden ayır';

  @override
  String get videoEditorDetachTitle => 'Klibi ayır';

  @override
  String get videoEditorDetachDescription =>
      'Klip tuvale geçer, orada istediğin yere koyabilirsin. Zaman çizelgesinde yerini ne alacak?';

  @override
  String get videoEditorDetachReplaceRemove => 'Hiçbir şey';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Boşluğu kapat – sonrasındaki her şey daha erken başlar.';

  @override
  String get videoEditorDetachReplaceColor => 'Renk';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Klip ne kadar sürdüyse o kadar düz renk tutar.';

  @override
  String get videoEditorDetachReplaceImage => 'Fotoğraf';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Yerini tutacak bir fotoğraf çek.';

  @override
  String get videoEditorDetachedClipLabel => 'Ayrılmış klip';

  @override
  String get videoEditorDetachProgressLabel => 'Klibin ayrılıyor…';

  @override
  String get videoEditorDetachFailed =>
      'Bu klip ayrılamadı. Zaman çizelgen değişmedi.';

  @override
  String get videoEditorFreezeFrameLabel => 'Dondur';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Oynatma kafasının altındaki kareyi dondur';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Kare donduruluyor…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Bu kare dondurulamadı. Zaman çizelgen değişmedi.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Kare dondurmak için oynatma kafasını seçili klibe taşı.';

  @override
  String get videoEditorDetachImagePickFailed => 'Bu fotoğraf yüklenemedi.';

  @override
  String get videoEditorReattachLabel => 'Geri koy';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Seçili klibi zaman çizelgesine geri koy';

  @override
  String get videoEditorBackdropLabel => 'Arka plan';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Bu yeri tutan arka planı değiştir';

  @override
  String get videoEditorBackdropTitle => 'Arka planı değiştir';

  @override
  String get videoEditorBackdropDescription =>
      'Bu yer, ayırdığın klip ne kadar sürdüyse o kadar sabit bir görüntü tutar. Ne göstersin?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Düz bir renk seç ya da şu ankini değiştir.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Yeri tutacak yeni bir fotoğraf çek.';

  @override
  String get videoEditorBackdropProgressLabel => 'Arka plan değiştiriliyor…';

  @override
  String get videoEditorBackdropFailed =>
      'Bu arka plan değiştirilemedi. Yer, öncekini tutmaya devam ediyor.';

  @override
  String get videoEditorChromaKeyLabel => 'Renk maskesi';

  @override
  String get videoEditorChromaKeyTitle => 'Renk maskesi';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Bu klip için renk maskesini ayarla';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Renk maskesi değişikliklerini iptal et';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Renk maskesini uygula';

  @override
  String get videoEditorOpacityLabel => 'Opaklık';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Seçili katmanın ne kadar saydam olacağını ayarla';

  @override
  String get videoEditorBlendLabel => 'Karışım';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Seçili katmanı alttaki videoyla karıştır';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Çarp';

  @override
  String get videoEditorBlendModeScreen => 'Ekran';

  @override
  String get videoEditorBlendModeOverlay => 'Bindirme';

  @override
  String get videoEditorBlendModeSoftLight => 'Yumuşak ışık';

  @override
  String get videoEditorBlendModeDarken => 'Koyulaştır';

  @override
  String get videoEditorBlendModeLighten => 'Açıklaştır';

  @override
  String get videoEditorBlendModeAdd => 'Ekle';

  @override
  String get videoEditorBlendModeDifference => 'Fark';

  @override
  String get videoEditorShapeMaskLabel => 'Şekil maskesi';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Seçili öğeyi bir şeklin içinde göster';

  @override
  String get videoEditorShapeMaskHint =>
      'Şekli taşımak için sürükle. Boyutunu değiştirmek ya da döndürmek için iki parmağınla sıkıştır, uzatmak için bir tutamacı sürükle.';

  @override
  String get videoEditorShapeMaskNone => 'Yok';

  @override
  String get videoEditorShapeMaskCustom => 'Özel';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Alanın çevresine nokta koymak için dokun.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Şekli kapatmak için ilk noktaya dokun.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Taşımak için bir noktayı sürükle. Nokta eklemek için küçük bir daireyi sürükle.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Noktayı sil';

  @override
  String get videoEditorShapeMaskCircle => 'Daire';

  @override
  String get videoEditorShapeMaskRectangle => 'Dikdörtgen';

  @override
  String get videoEditorShapeMaskHeart => 'Kalp';

  @override
  String get videoEditorShapeMaskStar => 'Yıldız';

  @override
  String get videoEditorShapeMaskTriangle => 'Üçgen';

  @override
  String get videoEditorShapeMaskDiamond => 'Elmas';

  @override
  String get videoEditorShapeMaskHexagon => 'Altıgen';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Balon';

  @override
  String get videoEditorShapeMaskLinear => 'Doğrusal';

  @override
  String get videoEditorShapeMaskInvert => 'Tersine çevir';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Yumuşaklık';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Keskin';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Yumuşak';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Köşeler';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Köşeli';

  @override
  String get videoEditorShapeMaskCornersRound => 'Yuvarlak';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Bir ana kare ekle, oynatma kafasını kaydır, sonra şekli taşımak, boyutlandırmak, döndürmek ya da yumuşatmak için maskeyi yeniden aç. Şekil ana kareden ana kareye kayar.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Şekil maskesinin ana karelerini düzenle';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Arka plan';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Otomatik algıla';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Yeşil';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Mavi';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Maskelenecek renk';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Miktar';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Maskelenen rengin ne kadarı kaybolacak';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Yumuşak kenar';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Kesiti yumuşatır, saçlar tırtıklı çıkmaz';

  @override
  String get videoEditorChromaKeySpillLabel => 'Tonu kaldır';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Maskelenen rengin tonunu öznenin üzerinden çeker';

  @override
  String get videoEditorChromaKeyFineTune => 'İnce ayar';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Şununla değiştir';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Hiçbir şey';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Siyah';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Renk';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Fotoğraf';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Klip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Klibin arkasında ne varsa görünür.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Arka planı mı değiştireceksin? Canlı bir renk ya da eşit aydınlatılmış beyaz bir duvar işe yarar; yeter ki kareyi tamamen doldursun ve o rengi üzerinde taşıma.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Karenin kenarlarında tek düze bir renk bulunamadı. Onun yerine rengi elle seç.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Klibi okumak çok uzun sürdü. Otomatik algıla\'yı yeniden dene ya da rengi elle seç.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Kaldırmak istediğin renge dokun';

  @override
  String get videoEditorChromaKeyDetecting => 'Kaldırılacak renk aranıyor…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Bir klip seç';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Kitaplığın boş. Önce bir klip kaydet, sonra onu arka plan olarak kullan.';

  @override
  String get videoEditorChromaKeyImagePickFailed => 'Bu görsel yüklenemedi.';

  @override
  String get videoEditorChromaKeyRemove => 'Renk maskesini kaldır';

  @override
  String get videoEditorChromaKeyFailed =>
      'Renk maskesi uygulanamadı. Klibin değişmedi.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Renk maskesi kaldırılamadı. Klibin değişmedi.';

  @override
  String get videoEditorChromaKeyApplying => 'Renk maskesi uygulanıyor…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Bu cihaz canlı önizlemeyi gösteremiyor. Ayarların dışa aktarımda yine de geçerli.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Klip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Sil';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => 'Seçili öğeyi sil';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Görüntü başına kare';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kare',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Kare';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return 'Görüntü başına $count kare';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Stop motion karesi $position/$total';
  }

  @override
  String get videoEditorEditLabel => 'Düzenle';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'Seçili öğeyi düzenle';

  @override
  String get videoEditorDuplicateLabel => 'Çoğalt';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Seçili öğeyi çoğalt';

  @override
  String get videoEditorCombineLabel => 'Birleştir';

  @override
  String get videoEditorSeparateLabel => 'Parçala';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Çizimi tek tek çizgilere parçala';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Seçili çizimleri tek katmanda birleştir';

  @override
  String get videoEditorSplitLabel => 'Böl';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => 'Seçili klibi böl';

  @override
  String get videoEditorExtractAudioLabel => 'Sesi çıkar';

  @override
  String get videoEditorClipAudioTitle => 'Klip sesi';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Klipten sesi çıkar ve orijinali sessize al';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Ses çıkarılamıyor: klip yerel olarak kullanılamıyor.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Ses çıkarılamadı. Lütfen tekrar deneyin.';

  @override
  String get videoEditorSpeedLabel => 'Hız';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Seçili klip için oynatma hızını ayarla';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Seçili ses için oynatma hızını ayarla';

  @override
  String get videoEditorReverseLabel => 'Tersine Çevir';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Seçili klip için ters oynatmayı aç veya kapat';

  @override
  String get videoEditorReverseProgressLabel =>
      'Bir saniye, klibini tersine çeviriyoruz';

  @override
  String get videoEditorTransformLabel => 'Dönüştür';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Seçili klibi kırp, döndür veya çevir';

  @override
  String get videoEditorTransformProgressLabel =>
      'Bir saniye, klibini dönüştürüyoruz';

  @override
  String get videoEditorTransformFailed =>
      'Klip dönüştürülemedi. Lütfen tekrar deneyin.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Dönüştürülemiyor: klip yerel olarak mevcut değil.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Seçili kareyi kırp, döndür veya çevir';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Bir saniye, kareni dönüştürüyoruz';

  @override
  String get videoEditorTransformFrameFailed =>
      'Kare dönüştürülemedi. Lütfen tekrar dene.';

  @override
  String get videoEditorTransformRotateLabel => 'Döndür';

  @override
  String get videoEditorTransformFlipLabel => 'Çevir';

  @override
  String get videoEditorTransformResetLabel => 'Sıfırla';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Dönüşümü uygula';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'Dönüşümü iptal et';

  @override
  String get videoEditorTransformPlayLabel => 'Oynat';

  @override
  String get videoEditorTransformPauseLabel => 'Duraklat';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Tersine çevrilemiyor: klip yerel olarak kullanılamıyor.';

  @override
  String get videoEditorReverseFailed =>
      'Klip tersine çevrilemedi. Lütfen tekrar deneyin.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Seçili klip için bumerangı aç veya kapat';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Seçili klipleri tek bir bumeranga dönüştür';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Bir saniye, bumerangını hazırlıyoruz';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Bumerang görüntüyü iki kez oynatır. Önce $seconds sn veya daha kısa olacak şekilde kırp.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Bumerang yapılamıyor: klip yerel olarak kullanılamıyor.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Orijinal görüntü artık yok, bu yüzden bu klip bumerang olarak kalacak.';

  @override
  String get videoEditorBoomerangFailed => 'Bumerang yapılamadı. Tekrar dene.';

  @override
  String get videoEditorStabilizeLabel => 'Sabitle';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Seçili klip için sabitlemeyi aç veya kapat';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Bir saniye, klibini sabitliyoruz';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Görüntüyü sabitlemek için hafifçe yakınlaştırır.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Bir saniye, orijinali geri getiriyoruz';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Sabitlenemiyor: klip yerel olarak kullanılamıyor.';

  @override
  String get videoEditorStabilizeFailed => 'Klip sabitlenemedi. Tekrar dene.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Orijinal görüntü artık yok, bu yüzden bu klip sabitlenmiş olarak kalacak.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Sabitleme kapatılamadı. Tekrar dene.';

  @override
  String get videoEditorSpeedSheetTitle => 'Klip Hızı';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Ses Hızı';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Hız $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Sabit';

  @override
  String get videoEditorSpeedModeCurve => 'Eğri';

  @override
  String get videoEditorSpeedSmoothTitle => 'Akıcı ağır çekim';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Ağır çekim aksın diye kareleri karıştırır. Hızlı hareketler hayalet bırakabilir.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Yumuşatmak için klibi 1×\'in altına yavaşlat.';

  @override
  String get videoEditorSpeedCurveCustom => 'Özel';

  @override
  String get videoEditorSpeedCurveMontage => 'Montaj';

  @override
  String get videoEditorSpeedCurveHero => 'Kahraman';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Hızlı giriş';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Hızlı çıkış';

  @override
  String get videoEditorSpeedCurveHint =>
      'Hızlandırmak için bir noktayı yukarı, yavaşlatmak için aşağı sürükle';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Hız noktası $index/$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return '$seconds sn sürer';
  }

  @override
  String get videoEditorFadeLabel => 'Solma';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Seçili ses için yavaş giriş ve çıkışı ayarla';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Seçili efekt için yavaş giriş ve çıkışı ayarla';

  @override
  String get videoEditorFadeSheetTitle => 'Yavaş giriş ve çıkış';

  @override
  String get videoEditorFadeInLabel => 'Yavaş giriş';

  @override
  String get videoEditorFadeOutLabel => 'Yavaş çıkış';

  @override
  String get videoEditorDuckingLabel => 'Ses kısma';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Biri konuşurken seçili sesi kıs';

  @override
  String get videoEditorFitClipsLabel => 'Klipleri sığdır';

  @override
  String get videoEditorFitClipsSemanticLabel => 'Klipleri bu sese sığdır';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Kliplerin bu sesle bağını kaldır';

  @override
  String get videoEditorClipsFitToSound =>
      'Klipler sese uyuyor. Birini kırparsan diğerleri kendini ayarlar.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Kliplerin sesle bağı kaldırıldı.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Bu ses için çok fazla klip var.';

  @override
  String get videoEditorSoundLockedSemanticLabel => 'Klipler bu sese kilitli';

  @override
  String get videoEditorDuckingSheetTitle => 'Seslere yer aç';

  @override
  String get videoEditorDuckingSwitchLabel => 'Biri konuşurken kıs';

  @override
  String get videoEditorDuckingDescription =>
      'Dış ses her konuştuğunda kısılır, sonra geri gelir.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Dış ses kaydet, sen konuştukça bu ses kısılsın.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Ne kadar kısılsın';

  @override
  String get videoEditorVoiceEffectLabel => 'Ses';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Seçili sese ses efekti ekle';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Ses efektleri';

  @override
  String get videoEditorVoiceEffectOriginal => 'Orijinal';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Sincap';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Kalın';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Yankı';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Su altı';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Perde';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Tam kaydedildiği gibi';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'İnce ve cırtlak';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Kalın ve güçlü';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Tekdüze ve metalik';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Tekrar tekrar geri döner';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Büyük bir salondaki gibi çınlar';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Cılız, eski bir telefondaki gibi';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Gür ve cızırtılı';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'Boğuk ve dalgalı';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Yavaş, kalın ve rüya gibi';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Daha az gürültü';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Cızırtıyı, fanları ve oda gürültüsünü giderir';

  @override
  String get videoEditorVoiceEffectApplying => 'Ses efekti uygulanıyor';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Ses değiştirilemedi. Tekrar dene.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Seçili klibin bas, orta ve tizini değiştir';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Seçili sesin bas, orta ve tizini değiştir';

  @override
  String get videoEditorEqualizerSheetTitle => 'Ekolayzer';

  @override
  String get videoEditorEqualizerVoice => 'Net ses';

  @override
  String get videoEditorEqualizerBassy => 'Daha çok bas';

  @override
  String get videoEditorEqualizerBright => 'Daha parlak';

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
      'Bir noktayı yukarı veya aşağı sürükle';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency düşür';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency yükselt';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Geçiş';

  @override
  String get videoEditorTransitionNone => 'Yok';

  @override
  String get videoEditorTransitionDissolve => 'Erime';

  @override
  String get videoEditorTransitionFadeToBlack => 'Siyaha solma';

  @override
  String get videoEditorTransitionFadeToWhite => 'Beyaza solma';

  @override
  String get videoEditorTransitionSlide => 'Kaydırma';

  @override
  String get videoEditorTransitionPush => 'İtme';

  @override
  String get videoEditorTransitionWipe => 'Silme';

  @override
  String get videoEditorTransitionZoomIn => 'Yakınlaşma';

  @override
  String get videoEditorTransitionZoomOut => 'Uzaklaşma';

  @override
  String get videoEditorTransitionSpin => 'Dönme';

  @override
  String get videoEditorTransitionWhipPan => 'Hızlı kaydırma';

  @override
  String get videoEditorTransitionBlur => 'Bulanıklık';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Flaş';

  @override
  String get videoEditorTransitionIris => 'İris';

  @override
  String get videoEditorTransitionStretch => 'Esneme';

  @override
  String get videoEditorTransitionLightLeak => 'Işık Sızıntısı';

  @override
  String get videoEditorTransitionClockWipe => 'Saat yönünde silme';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Çapraz silme';

  @override
  String get videoEditorTransitionFlip => 'Çevirme';

  @override
  String get videoEditorTransitionCube => 'Küp';

  @override
  String get videoEditorTransitionInk => 'Mürekkep';

  @override
  String get videoEditorTransitionGlass => 'Kırık Cam';

  @override
  String get videoEditorTransitionWave => 'Su Dalgası';

  @override
  String get videoEditorTransitionSmoke => 'Duman';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Geçişi düzenle';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Döngü geçişi';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Döngü geçişini düzenle';

  @override
  String get videoEditorTransitionDuration => 'Süre';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Komşu geçişle çakışmaması için kısaltıldı.';

  @override
  String get videoEditorTransitionCurve => 'Eğri';

  @override
  String get videoEditorTransitionDirection => 'Yön';

  @override
  String get videoEditorTransitionDirectionLeft => 'Sol';

  @override
  String get videoEditorTransitionDirectionRight => 'Sağ';

  @override
  String get videoEditorTransitionDirectionUp => 'Yukarı';

  @override
  String get videoEditorTransitionDirectionDown => 'Aşağı';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Sol yukarı';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Sağ yukarı';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Sol aşağı';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Sağ aşağı';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Animasyon eğrisi $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animasyon';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Katman animasyonunu düzenle';

  @override
  String get videoEditorKeyframeAdd => 'Ana kare ekle';

  @override
  String get videoEditorKeyframeRemove => 'Ana kareyi kaldır';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return '$time konumundaki ana kareye git';
  }

  @override
  String get videoEditorKeyframesLabel => 'Ana kareler';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Katmanın ana karelerini düzenle';

  @override
  String get videoEditorKeyframesHint =>
      'Bir ana kare ekle, oynatma kafasını kaydır, sonra katmanı taşı, boyutlandır ya da döndür. Katman ana kareden ana kareye kayar.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Bir ana kare ekle, oynatma kafasını kaydır, sonra videoyu sürükle, yakınlaştır ya da döndür. Video ana kareden ana kareye kayar.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Klibi kaydır, yakınlaştır ve döndür';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Klipteki oynatma kafası';

  @override
  String get videoEditorTrackLabel => 'Takip';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Katmanın hareket eden bir şeyi takip etmesini sağla';

  @override
  String get videoEditorTrackRegionHint => 'Bunun takip edeceği şeyi çerçevele';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Çerçeveyi yeniden boyutlandır';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Takibi başlat';

  @override
  String get videoEditorTrackProgressLabel => 'Klip boyunca takip ediliyor…';

  @override
  String get videoEditorTrackUnavailable => 'Bu klipte takip çalışmıyor.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Bu takip edilemedi. Daha fazla ayrıntısı olan bir şeyi çerçevele.';

  @override
  String get videoEditorTrackFailed => 'Takip işe yaramadı. Tekrar dene.';

  @override
  String get videoEditorTrackLostPartway =>
      'Yarı yolda gözden kayboldu. Katman oradan itibaren sabit kalır.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Efektin hareket eden bir şeyi takip etmesini sağla';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Yarı yolda gözden kayboldu. Efekt oradan itibaren sabit kalır.';

  @override
  String get videoEditorEffectFollowsFramed =>
      'Çerçevelediğin şeyi takip ediyor';

  @override
  String get videoEditorEffectStopFollowing => 'Takibi durdur';

  @override
  String get videoEditorLoopLabel => 'Döngüyü hizala';

  @override
  String get videoEditorLoopSemanticLabel => 'Döngüyü hizala';

  @override
  String get videoEditorLoopAlreadySmooth =>
      'Bu zaten akıcı bir şekilde dönüyor.';

  @override
  String get videoEditorLoopFailed => 'Döngü kontrol edilemedi. Tekrar dene.';

  @override
  String get videoEditorLoopUnavailableTitle => 'Bu döngü hizalanamıyor';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Döngüyü hizala, videonun sonunu başıyla eşleştirir; böylece video gözle görülür bir sıçrama olmadan tekrarlanır.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Burada son görüntü ilkinden çok farklı. Video başladığı gibi bittiğinde en iyi sonucu verir.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Geçiş, hız eğrisi, maske, ana kare, fotoğraf ya da stop motion içermeyen sade video klipleri gerekir.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Yalnızca en fazla $seconds saniyelik videolarda çalışır.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Son düzenlemen hâlâ işleniyor. Birazdan tekrar dene.';

  @override
  String get videoEditorKeyframeEffect => 'Efekt';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return '$from. ana kareden $to. ana kareye hareket';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Giriş';

  @override
  String get videoEditorLayerAnimationLeave => 'Çıkış';

  @override
  String get videoEditorLayerAnimationFade => 'Solma';

  @override
  String get videoEditorLayerAnimationScale => 'Ölçek';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Ölçek başlangıcı';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Döngü';

  @override
  String get videoEditorLayerAnimationWiggle => 'Sallanma';

  @override
  String get videoEditorLayerAnimationBounce => 'Zıplama';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Daktilo';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Kelime kelime';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Çizgi çizgi';

  @override
  String get videoEditorLayerAnimationPulse => 'Nabız';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Küçülme boyutu';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Eğim';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Yükseklik';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Yana doğru';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Yukarıdan aşağı';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Özel nokta';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Videoda nereden kayarak gireceğine dokun';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Videoda nereye kayarak çıkacağına dokun';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Zaman çizelgesi düzenlemeyi bitir';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Önizlemeyi oynat';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Önizlemeyi duraklat';

  @override
  String get videoEditorAudioUntitledSound => 'Başlıksız ses';

  @override
  String get videoEditorAudioUseSound => 'Kullan';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Ses ayrıntılarını aç';

  @override
  String get videoEditorAudioFileMissing => 'Ses dosyası artık cihazda yok';

  @override
  String get videoEditorAudioUntitled => 'Başlıksız';

  @override
  String get videoEditorAudioAddAudio => 'Ses ekle';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Kullanılabilir ses yok';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'İçerik üreticileri ses paylaştığında burada görünür';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Sesler yüklenemedi';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Videon için ses bölümünü seç';

  @override
  String get videoEditorAudioSnapToBeat => 'Ritme yapıştır';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vuruş',
      one: '$count vuruş',
    );
    return '$seconds sn · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Döngü uzunluğu';

  @override
  String get videoEditorAudioCategoryCommunity => 'Topluluk';

  @override
  String get videoEditorAudioCategoryMySounds => 'Seslerim';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Efektler';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Silgi aracı';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'İşaretleyici aracı';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Kalem aracı';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Neon aracı';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Gökkuşağı aracı';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'Kaligrafi aracı';

  @override
  String get videoEditorTimelineLabel => 'Zaman çizelgesi';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Bu alanların arkasına içerik yerleştirmekten kaçının.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Orijinaller';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Şunun animasyonunu indiremedik: $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Bu videodaki bir efekti indiremedik. Önizleme onsuz oynatılıyor.';

  @override
  String get videoEditorLookBlocked =>
      'Bu videodaki bir efekt artık kullanılamıyor ve gösterilmeyecek.';

  @override
  String get videoEditorEffectUnsupported =>
      'Bu videodaki bir efekt bu cihazda çalışmıyor ve gösterilmeyecek.';

  @override
  String get videoEditorStickersStill => 'Sabit';

  @override
  String get videoEditorStickersAnimated => 'Hareketli';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Sabit veya hareketli çıkartmalar';

  @override
  String get videoEditorStickerSearchHint => 'Çıkartma ara...';

  @override
  String get videoEditorInfoStickersTitle => 'Bilgi';

  @override
  String get videoEditorSocialStickersTitle => 'Sosyal';

  @override
  String get videoEditorSocialStickerMention => 'Bahsetme';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Ses';

  @override
  String get videoEditorSocialStickerMentionSample => 'adın';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Birini seç';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Gönderinde bu kişiden bahsedilir ve bildirim alır.';

  @override
  String get videoEditorSocialStickerCrew => 'Ekip';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first ve $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count kişi daha',
      one: '+$count kişi daha',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Elif';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Can';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Birini ekle';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$name adlı kişiyi çıkar';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Sırayı değiştirmek için $name adlı kişiyi sürükle';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'En az iki kişi ekle.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Bir çıkartmaya daha fazla kişi sığmaz.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Üzerindeki herkesten gönderinde bahsedilir ve herkes bildirim alır.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Hashtag yaz';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Gönderinin hashtag\'lerine de eklenir.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Şarkı sözünden bir satır (isteğe bağlı)';

  @override
  String get videoEditorSocialStickerLink => 'Bağlantı';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Web adresi';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Başlık (isteğe bağlı)';

  @override
  String get videoEditorSocialStickerLinkNote => 'Adres gönderine eklenir.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Bu henüz bir web adresi değil.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Oynatma listesi';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Tüm tariflerim';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Başlık';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Herkese açık listelerinden birini seç. İzleyenler çıkartmaya dokunup listeyi açar.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Henüz herkese açık liste yok. Profilinde herkese açık yaptığın listeler burada görünür.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'İzleyenler özel listeleri göremez. Burada seçmek için profilinde birini herkese açık yap.';

  @override
  String get videoEditorSocialStickerChallenge => 'Meydan okuma';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'İzleyenler dokunup meydan okumayı açar ve katılabilir.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Etkileşimli';

  @override
  String get videoEditorSocialStickerCountdown => 'Geri sayım';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Yaz';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Neye geri sayıyorsun?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'İzleyenler kalan süreyi görür ve hatırlatıcı kurabilir.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'O an geçti. Yenisini seç.';

  @override
  String get videoEditorSocialStickerRsvp => 'Katılıyorum';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Kaykay buluşması';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Etkinlik adı';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'İzleyenler katılacaklarını söyleyebilir ve başladığında hatırlatma alır.';

  @override
  String get videoEditorSocialStickerReply => 'Yanıt';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'İzleyenler dokunup neye yanıt verdiğini görür.';

  @override
  String get videoEditorSocialStickerPoll => 'Anket';

  @override
  String get videoEditorSocialStickerQuiz => 'Test';

  @override
  String get videoEditorSocialStickerSlider => 'Kaydırıcı';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Hangisi?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Evet';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Hayır';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine hangi yıl çıktı?';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'Ne kadar açsın?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Bir soru sor';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return '$number. yanıt';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return '$number. yanıtı kaldır';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return '$number. yanıtı doğru olarak işaretle';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Yanıt ekle';

  @override
  String get videoEditorSocialStickerPollNote =>
      'İzleyenler oy verince sonuçları görür. Oylar herkese açıktır.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Doğru yanıtı işaretle. İzleyenler bir yanıt seçince onu görür.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'İzleyenler yanıt vermek için emojiyi sürükler ve ortalamada nereye düştüğünü görür.';

  @override
  String get videoEditorSocialStickerQuestion => 'Soru';

  @override
  String get videoEditorSocialStickerAddYours => 'Sıra sende';

  @override
  String get videoEditorSocialStickerReplies => 'Yanıtlar';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Bana her şeyi sor';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'Masa düzenini göster';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Videoyla yanıt ver';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Sorduğun soru';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'İnsanlar ne göstersin?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Başlık';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Yanıtlar sana özel mesaj olarak gelir.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'İzleyenler kendi videolarıyla yanıt verir. Her yanıt bu hashtag\'i alır ve senin videona bağlanır.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Bu videoya videoyla yanıt verenleri gösterir. İzleyenler dokunup yanıtları izler.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Kimler yanıt verebilir';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Herkes';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Arkadaşlar';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Yalnızca ben';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Yalnızca takip ettiğin kişiler katılabilir. Diğer herkes, biri katıldığında çıkartmayı görür.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Çıkartma yalnızca takip ettiğin kişilerin video yanıtlarını gösterir. Diğer herkes, onlardan biri yanıt verdiğinde çıkartmayı görür.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Yalnızca sen katılabilirsin. Sen katılana kadar çıkartmayı başka kimse görmez.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Çıkartma yalnızca senin video yanıtlarını gösterir. Sen yanıt verene kadar çıkartmayı başka kimse görmez.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Bu çıkartma, izleyenler dokunabilsin diye bu kutuda kalır';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nota';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Plak';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Kaset';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Ekolayzer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Oynatıcı';

  @override
  String get videoEditorInfoStickerTime => 'Saat';

  @override
  String get videoEditorInfoStickerDate => 'Tarih';

  @override
  String get videoEditorInfoStickerLocation => 'Konum';

  @override
  String get videoEditorInfoStickerWeather => 'Hava durumu';

  @override
  String get videoEditorInfoStickerAltitude => 'Rakım';

  @override
  String get videoEditorInfoStickerBattery => 'Pil';

  @override
  String get videoEditorInfoStickerStyleLight => 'Açık';

  @override
  String get videoEditorInfoStickerStyleDark => 'Koyu';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Yeşil';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Kontur';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Dijital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analog';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Cam';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Sarı';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Sade';

  @override
  String get videoEditorInfoStickerChangePlace => 'Yeri değiştir';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Bu cihazda yer arama kullanılamıyor.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Kayıt · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Şimdi · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Bugün · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Gün sayacı';

  @override
  String get videoEditorInfoStickerSun => 'Güneş';

  @override
  String get videoEditorInfoStickerMoon => 'Ay';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC sayacı';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Kamera';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return '$day. gün';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return '$day. gün / $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Gün';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Toplam gün (isteğe bağlı)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'İğne';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bayrak';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Küre';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Harita';

  @override
  String get videoEditorInfoStickerMoonNew => 'Yeni ay';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Büyüyen hilal';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'İlk dördün';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Büyüyen şişkin ay';

  @override
  String get videoEditorInfoStickerMoonFull => 'Dolunay';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Küçülen şişkin ay';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Son dördün';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Küçülen hilal';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'Şehir veya yer ara';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Yer bulunamadı';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Yer aranamadı. Tekrar dene.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Videona yalnızca yerin adı girer, asla tam konumun değil.';

  @override
  String get videoEditorInfoStickerLoading => 'Yükleniyor…';

  @override
  String get videoEditorInfoStickerLoadFailed => 'Yüklenemedi. Tekrar dene.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Veriler: MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Eski videolar için hava durumu yok, bu yüzden şu anki hava durumu gösteriliyor.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Güneşli';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Açık gece';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Parçalı bulutlu';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Bulutlu';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Sis';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Yağmur';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Sağanak';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Kar';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm =>
      'Gök gürültülü fırtına';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Saatler telefonunun saat diliminde.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Sıcaklık';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Birim';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Pil seviyesi';

  @override
  String get videoEditorInfoStickerAdd => 'Çıkartma ekle';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Yazı tipi seç';

  @override
  String get videoEditorFontUnknown => 'Bilinmiyor';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Bölmek için oynatma kafası seçili klip içinde olmalıdır.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Başlangıcı kırp';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Sonu kırp';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Klip süresini ayarlamak için tutamaçları sürükleyin';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return '$index. klip sürükleniyor';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return '$total klipten $index. klip, $duration saniye';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Yeniden sıralamak için uzun basın';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Sola taşı';

  @override
  String get videoEditorTimelineClipMoveRight => 'Sağa taşı';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Klip $index/$total, seçili';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Klip $index/$total, seçili değil';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Seç';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Birden çok klip seç';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Seçimi tamamla';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip seçildi',
      one: '1 klip seçildi',
      zero: 'Hiç klip seçilmedi',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Çizim seçimini bitir';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Seçili çizimleri sil';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count çizim seçildi',
      one: '1 çizim seçildi',
      zero: 'Hiç çizim seçilmedi',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Çıkartma seçimini bitir';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Seçili çıkartmaları sil';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count çıkartma seçildi',
      one: '1 çıkartma seçildi',
      zero: 'Hiç çıkartma seçilmedi',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Seçili çıkartmaları tek katmanda birleştir';

  @override
  String get videoEditorCopyStyleLabel => 'Stili kopyala';

  @override
  String get videoEditorPasteStyleLabel => 'Stili yapıştır';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Bu klibin stilini kopyala';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Bu katmanın stilini kopyala';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Kopyalanan stili bu klibe yapıştır';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Kopyalanan stili bu katmana yapıştır';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Kopyalanan stili seçili kliplere yapıştır';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Kopyalanan stili seçili katmanlara yapıştır';

  @override
  String get videoEditorStyleCopied => 'Stil kopyalandı';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Renk maskesi $count klibe yapıştırılamadı. Stilin geri kalanı uygulandı.',
      one:
          'Renk maskesi 1 klibe yapıştırılamadı. Stilin geri kalanı uygulandı.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count katman seçildi',
      one: '1 katman seçildi',
      zero: 'Hiç katman seçilmedi',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Seçili katmanları sil';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Katman seçimini bitir';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Birden çok katman seç';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count çıkartma',
      one: '1 çıkartma',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Birleştir';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Seçili klipleri birleştir';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Seçili klipleri sil';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Seçili kareleri sil';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Seçili kareleri ters çevir';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Seçili kareleri çoğalt';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Videon en az ${seconds}sn olmalı — birkaç kare daha çek.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Bir saniye, kliplerini birleştiriyoruz';

  @override
  String get videoEditorMergeFailed =>
      'Klipler birleştirilemedi. Lütfen tekrar dene.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Bir saniye, karelerini klibe dönüştürüyoruz';

  @override
  String get videoEditorLibraryImportFailed =>
      'Bu kareler klibe dönüştürülemedi. Zaman çizelgen değişmedi.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Bir saniye, klibini karelere dönüştürüyoruz';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Bu klip karelere dönüştürülemedi. Zaman çizelgen değişmedi.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Bu kareler bulunamadı. Zaman çizelgen değişmedi.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Sürüklemek için uzun basın';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Video zaman çizelgesi';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}d ${seconds}s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, seçildi';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Renk seçiciyi kapat';

  @override
  String get videoEditorPickColorTitle => 'Renk seç';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Rengi onayla';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Videodan renk seç';

  @override
  String get videoEditorEyedropperHint => 'Renk seçmek için dokun ve sürükle';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'Renk seçmeyi bırak';

  @override
  String get videoEditorHueSemanticLabel => 'Ton';

  @override
  String get videoEditorLevelSemanticLabel => 'Seviye';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Fırça boyutu';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Animasyon ayarları';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animasyon';

  @override
  String get videoEditorDrawFrameModeLabel => 'Kare kare çiz';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Her çizim bir anlığına görünür, sonra yerini sıradaki alır; tıpkı bir çevirmeli defter gibi.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Kare süresi';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Sonuna kadar';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Önceki kareleri göster';

  @override
  String get videoEditorDrawOnionSkinOff => 'Kapalı';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Kare $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Kare $current, toplam $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Önceki kare';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Sonraki kare';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Gönderi ayrıntılarını kapat';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Yardım iletişim kutusunu kapat';

  @override
  String get videoMetadataGotItButton => 'Anladım!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB sınırına ulaşıldı. Devam etmek için bazı içerikleri kaldırın.';

  @override
  String get videoMetadataExpirationLabel => 'Son kullanma tarihi';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Son kullanma zamanını seç';

  @override
  String get videoMetadataScheduleLabel => 'Paylaşım saati';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Paylaşım saatini seç';

  @override
  String get videoMetadataScheduleNow => 'Şimdi';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Bu akşam $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Yarın $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Tarih ve saat seç';

  @override
  String get videoMetadataSchedulePickerTitle => 'Ne zaman çıksın?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'En az $minutes dakika bırak.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Bu $days günden uzak. Daha yakın bir şey seç.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Zamanla';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Bu videoyu $time için zamanlar';
  }

  @override
  String get videoAudienceLabel => 'Hedef kitle';

  @override
  String get videoAudienceEveryone => 'Herkes';

  @override
  String get videoAudienceOnlyMe => 'Yalnızca ben';

  @override
  String get videoAudienceLocalHelp =>
      'Yalnızca bu cihazdaki Taslaklar bölümüne kaydedilir. Paylaşmak için Herkes seçeneğini belirle.';

  @override
  String get videoAudiencePrivateHelp =>
      'Videoyu yükler, ama Divine\'da onu yalnızca sen görebilirsin. Daha sonra herkese açık yapabilirsin.';

  @override
  String get privateVideoUploaded =>
      'Videon yüklendi ve onu yalnızca sen görebilirsin. Profilinde kilit simgesiyle görünür.';

  @override
  String get privateVideoHideTitle => 'Bu video gizlensin mi?';

  @override
  String get privateVideoHideMessage =>
      'Divine\'da akışlardan, aramadan ve herkese açık profilinden kaybolur. Beğeniler, yorumlar ve döngüler saklanır; videoyu tekrar herkese açık yaparsan geri gelir. Divine dışındaki ya da başkalarının kaydettiği kopyalar çevrimiçi kalabilir.';

  @override
  String get privateVideoHideConfirm => 'Gizle';

  @override
  String get privateVideoHidden =>
      'Artık bu videoyu Divine\'da yalnızca sen görebilirsin. Profilinde kilit simgesiyle görünür.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Video artık Divine\'da gizli, ama dosyası doğrudan bağlantıyla hâlâ açılıyor.';

  @override
  String get privateVideoFileOpenTitle => 'Video dosyası hâlâ açık';

  @override
  String get privateVideoFileOpenMessage =>
      'Gönderi gizli, ama dosya doğrudan bağlantıyla hâlâ oynatılabiliyor.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Bu video tamamen gizlenmemiş olabilir';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Başkaları onu hâlâ görebilir veya dosyasını doğrudan bağlantıyla açabilir. Tekrar denemek işe yaramazsa birkaç dakika bekle.';

  @override
  String get privateVideoChangeFailed =>
      'Bu videoyu kimin görebileceği değiştirilemedi. Tekrar dene.';

  @override
  String get privateVideoLimitReached =>
      'Gizli video sınırına ulaştın. Önce birini herkese açık yap.';

  @override
  String get privateVideoNotOnDivine =>
      'Bu video Divine\'da yok, o yüzden gizlenemiyor. Az önce paylaştıysan birkaç dakika sonra tekrar dene.';

  @override
  String get privateVideoShowTitle => 'Bu video herkese açılsın mı?';

  @override
  String get privateVideoShowMessage =>
      'Beğenileri, yorumları ve döngüleriyle birlikte herkes tekrar görebilir. Her yerde görünmesi 10 dakikayı bulabilir.';

  @override
  String get privateVideoPostMessage =>
      'Şimdi paylaşılacak ve herkes görebilecek.';

  @override
  String get privateVideoShowConfirm => 'Herkese aç';

  @override
  String get privateVideoPublicAgain =>
      'Videon tekrar herkese açık. Her yerde görünmesi 10 dakikayı bulabilir.';

  @override
  String get privateVideoNotice =>
      'Bu videoyu Divine\'da yalnızca sen görebilirsin.';

  @override
  String get privateVideoNotFound => 'Bu, gizli videolarından biri değil.';

  @override
  String get profilePrivateLabel => 'Gizli';

  @override
  String get profilePrivateLoadFailed => 'Gizli videoların yüklenemedi';

  @override
  String get videoMetadataTitleLabel => 'Başlık';

  @override
  String get videoMetadataDescriptionLabel => 'Açıklama';

  @override
  String get videoMetadataTagsLabel => 'Etiketler';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return '$tag etiketini sil';
  }

  @override
  String get videoMetadataContentWarningLabel => 'İçerik Uyarısı';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'İçerik uyarılarını seç';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'İçeriğinize uyanların hepsini seçin';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Açık kalır: videonda yanıp sönen bir efekt var';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Açık kalır: videon hızlı yanıp sönüyor';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Videonda yanıp sönme kontrol ediliyor…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Açık kalır: videonda yanıp sönme kontrol edilemedi';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Yanıp sönen ışık uyarısı ekledik';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Videon, yanıp sönen ışığa duyarlı kişileri etkileyebilecek kadar hızlı yanıp sönüyor.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Başkalarının bu videonun sesini kaydedip yeniden kullanmasına izin ver.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Başkalarının bu videoyu kullanmasına izin ver';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Kendi kliplerine ekleyip paylaşabilirler; seni de kaynak olarak gösterirler.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Bu sesin lisansı yeniden kullanıma izin vermiyor.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Videon yayında ama ses yayınlanmadı. Sesi paylaşmak için videoyu düzenle.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Ortak çalışanlar';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Ortak çalışan ekle';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Karşılıklı takipçiler';

  @override
  String get videoMetadataInspiredByLabel => 'İlham kaynağı';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'İlham kaynağını ayarla';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Bu içerik üreticisi referans alınamaz.';

  @override
  String get videoMetadataPostDetailsTitle => 'Gönderi ayrıntıları';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Kütüphaneye kaydedildi';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Kaydedilemedi';

  @override
  String get videoMetadataGoToLibraryButton => 'Kütüphaneye git';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => 'Sonra kaydet düğmesi';

  @override
  String get videoMetadataSavingVideoHint => 'Video kaydediliyor...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Videoyu taslağa ve $destination\'a kaydet';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Videoyu taslaklara kaydet. Henüz işlenmiş video yok, bu yüzden $destination içine kopya eklenmez.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Sonra Kaydet';

  @override
  String get videoMetadataPostSemanticLabel => 'Paylaş düğmesi';

  @override
  String get videoMetadataPublishVideoHint => 'Videoyu akışa yayınla';

  @override
  String get videoMetadataPostingVideoHint => 'Videon hazırlanıyor';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Akışımda da paylaş';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Kapalı olduğunda bu video yalnızca yorum dizisinde kalır.';

  @override
  String get videoMetadataFormNotReadyHint =>
      'Etkinleştirmek için formu doldurun';

  @override
  String get videoMetadataPostButton => 'Paylaş';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Gönderi önizleme ekranını aç';

  @override
  String get videoMetadataShareTitle => 'Paylaş';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Video ayrıntıları';

  @override
  String get videoMetadataClassicDoneButton => 'Bitti';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Önizlemeyi oynat';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Önizlemeyi duraklat';

  @override
  String get videoMetadataClosePreviewSemanticLabel =>
      'Video önizlemesini kapat';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Kaldır';

  @override
  String get fullscreenFeedRemovedMessage => 'Video kaldırıldı';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Burada oynatılacak başka bir şey yok';

  @override
  String get settingsBadgesTitle => 'Rozetler';

  @override
  String get settingsBadgesSubtitle =>
      'Ödülleri kabul et ve verilen rozet durumunu kontrol et.';

  @override
  String get badgesTitle => 'Rozetler';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Topluluğu takip et';

  @override
  String get badgeSubscribedAction => 'Topluluk takip ediliyor';

  @override
  String get badgeAcceptedHoldersTitle => 'Bu topluluktaki insanlar';

  @override
  String get badgeSubscriptionLoadError =>
      'Rozet aboneliklerin yüklenemedi. Tekrar dene.';

  @override
  String get badgesLoadError => 'Rozetler yüklenemedi';

  @override
  String get badgesUpdateError => 'Rozet güncellenemedi';

  @override
  String get badgesAwardedEmptyTitle => 'Henüz rozet ödülü yok';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Biri sana bir Nostr rozeti verdiğinde burada görünecek.';

  @override
  String get badgesStatusAccepted => 'Kabul edildi';

  @override
  String get badgesStatusNotAccepted => 'Kabul edilmedi';

  @override
  String get badgesActionRemove => 'Kaldır';

  @override
  String get badgesActionAccept => 'Kabul Et';

  @override
  String get badgesActionReject => 'Reddet';

  @override
  String get badgesIssuedEmptyTitle => 'Henüz verilmiş rozet yok';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Verdiğin rozetlerin kabul durumu burada görünecek.';

  @override
  String get badgesIssuedNoRecipients => 'Bu ödül için alıcı bulunamadı.';

  @override
  String get badgesRecipientAcceptedStatus => 'Alıcı tarafından kabul edildi';

  @override
  String get badgesRecipientWaitingStatus => 'Alıcı bekleniyor';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gizli ($count)',
      one: 'Gizli (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Geri getir';

  @override
  String get badgesHiddenSnackbar => 'Rozet gizlendi';

  @override
  String get badgesHiddenSnackbarUndo => 'Geri al';

  @override
  String get badgesTabAwarded => 'Alınan';

  @override
  String get badgesTabCreated => 'Oluşturulan';

  @override
  String get badgesTabIssued => 'Verilen';

  @override
  String get badgesCreateAction => 'Yeni rozet';

  @override
  String get badgesCreatedEmptyTitle => 'Henüz rozet yapmadın';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Bir tane yap ve hak eden birine ver.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişiye verildi',
      one: '1 kişiye verildi',
      zero: 'Henüz verilmedi',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Yeni rozet';

  @override
  String get badgeEditorEditTitle => 'Rozeti düzenle';

  @override
  String get badgeEditorNameLabel => 'Ad';

  @override
  String get badgeEditorNameHint => 'Sahne Hırsızı';

  @override
  String get badgeEditorIdentifierLabel => 'Tanımlayıcı';

  @override
  String get badgeEditorIdentifierHelp =>
      'Rozetin adresinin bir parçası, o yüzden rozet oluştuktan sonra değişmez.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Bu tanımlayıcıyla zaten bir rozetin var. Onu düzenle — burada yayınlamak onun yerine geçer.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Her rozetin bir tanımlayıcısı olmalı — ad doldurmadıysa kendin yaz.';

  @override
  String get badgeEditorDescriptionLabel => 'Açıklama';

  @override
  String get badgeEditorDescriptionHint =>
      'Tek bir loop\'la sahneyi çalan kişi için.';

  @override
  String get badgeEditorArtworkLabel => 'Görsel';

  @override
  String get badgeEditorArtworkAdd => 'Görsel ekle';

  @override
  String get badgeEditorArtworkReplace => 'Değiştir';

  @override
  String get badgeEditorArtworkError => 'Bu görsel yüklenemedi';

  @override
  String get badgeEditorArtworkRequired => 'Her rozetin bir görseli olmalı.';

  @override
  String get badgeEditorArtworkRemove => 'Görseli kaldır';

  @override
  String get badgeEditorArtworkSheetTitle => 'Rozet görseli';

  @override
  String get badgeDetailDeleteAction => 'Rozeti sil';

  @override
  String get badgeDetailDeleteTitle => 'Bu rozet silinsin mi?';

  @override
  String get badgeDetailDeleteBody =>
      'Bu, relaylerden rozeti ve senin verdiğin tüm ödülleri kaldırmalarını ister. Relayler reddedebilir, rozeti profiline sabitleyenler ise kendileri kaldırana kadar tutmaya devam eder.';

  @override
  String get badgeDetailDeleteConfirm => 'Sil';

  @override
  String get badgeEditorSaveAction => 'Rozeti yayınla';

  @override
  String get badgeEditorSaveError => 'Rozet yayınlanamadı';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays yanıt vermedi, bu yüzden şimdi yayınlarsan göremediğimiz bir rozetin üzerine yazılabilir. Hiçbir şey yayınlanmadı. Tekrar dene ya da o röleleri kaldır.',
      one:
          '$relays yanıt vermedi, bu yüzden şimdi yayınlarsan göremediğimiz bir rozetin üzerine yazılabilir. Hiçbir şey yayınlanmadı. Tekrar dene ya da o röleyi kaldır.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine\'ın rölesi yanıt vermedi, bu yüzden şimdi yayınlarsan göremediğimiz bir rozetin üzerine yazılabilir. Hiçbir şey yayınlanmadı. Birazdan tekrar dene.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Rölelerinin hiçbirine ulaşılamadı, bu yüzden hiçbir şey yayınlanmadı. Bağlantını kontrol edip tekrar dene.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Bu rozet artık rölelerinde yok, bu yüzden güncellenecek bir şey de yok. Başka bir uygulamada silinmiş olabilir.';

  @override
  String get relaysManageAction => 'Röleleri yönet';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays yanıt vermedi, bu yüzden hiçbir şey değişmedi. Tekrar dene ya da o röleleri kaldır.',
      one:
          '$relays yanıt vermedi, bu yüzden hiçbir şey değişmedi. Tekrar dene ya da o röleyi kaldır.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine\'ın rölesi yanıt vermedi, bu yüzden hiçbir şey değişmedi. Birazdan tekrar dene.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Rölelerinin hiçbirine ulaşılamadı, bu yüzden hiçbir şey değişmedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get badgeEditorLoadError => 'Bu rozet yüklenemedi';

  @override
  String get badgeDetailTitle => 'Rozet';

  @override
  String get badgeDetailMadeBy => 'Yapan';

  @override
  String get badgeDetailWatchSeriesAction => 'Öne çıkan anlar serisini izle';

  @override
  String get badgeDetailRecipientsTitle => 'Verildiği kişiler';

  @override
  String get badgeDetailNoRecipients => 'Bu rozet henüz kimsede yok.';

  @override
  String get badgeDetailAwardAction => 'Bu rozeti ver';

  @override
  String get badgeDetailEditAction => 'Rozeti düzenle';

  @override
  String get badgeDetailShareAction => 'Paylaş';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Divine\'da bu rozete bak: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Rozeti geri al';

  @override
  String get badgeDetailRevokeTitle => 'Bu rozet geri alınsın mı?';

  @override
  String get badgeDetailRevokeBody =>
      'Bu, relaylerden bu kişiye verdiğin ödülü kaldırmalarını ister. Relayler reddedebilir, rozeti profiline sabitlediyse kendisi kaldırana kadar orada kalır. Her hâlükârda kendisine bildirim gitmez.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Bu, relaylerden kendine verdiğin ödülü kaldırmalarını ister ve rozeti profilinden alır. Relayler silmeyi reddederse hiçbir şey değişmez.';

  @override
  String get badgeDetailRevokeConfirm => 'Geri al';

  @override
  String get badgeDetailRevokeSuccess => 'Rozet geri alındı';

  @override
  String get badgeDetailBlockClaimantsAction => 'Rozeti taşıyanları engelle';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Rozeti taşıyanları engelle';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Bu rozeti taşıyanlar yüklenemedi';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Şu anda bu rozeti taşıyan yok';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Şu anda engellenecek kimse bulamadık.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hesap engellensin mi?',
      one: '1 hesap engellensin mi?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bu, şu anda bu rozeti taşıyan $count hesabı engeller. Gönderileri akışında görünmez ve bu değişiklik hakkında bilgilendirilmezler.',
      one: 'Bu, şu anda bu rozeti taşıyan hesabı engeller. Gönderileri akışında görünmez ve bu değişiklik hakkında bilgilendirilmez.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hesabı engelle',
      one: '1 hesabı engelle',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Gelecekte rozeti kabul edenleri engelle';

  @override
  String get badgeAutoBlockHelp =>
      'Geri döndüğünde bu cihaz rozeti yeni kabul edenleri kontrol eder. Engeller cihazlar arasında eşitlenir. Güvenlik bölümünde bu seçeneği kapattığında mevcut engeller korunur.';

  @override
  String get badgeAutoBlockEnabled => 'Bu rozet için otomatik engelleme açık.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Rozeti taşıyanlar engellendi';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Rozeti taşıyanlar engellenemedi';

  @override
  String get badgeDetailLoadError => 'Bu rozet yüklenemedi';

  @override
  String get badgeDetailMissing => 'Bu rozeti hiçbir relayde bulamadık.';

  @override
  String get badgeDetailActionError => 'Bu işlem gerçekleşmedi';

  @override
  String get badgeAwardTitle => 'Rozet ver';

  @override
  String get badgeAwardPickAction => 'Kişi seç';

  @override
  String get badgeAwardManualLabel => 'Ya da anahtar yapıştır';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'En az bir kişi seç.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişiye ver',
      one: '1 kişiye ver',
      zero: 'Rozeti ver',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Ver';

  @override
  String get badgeAwardToProfileAwarded => 'Verildi';

  @override
  String get badgeAwardToProfileSuccess => 'Rozet verildi';

  @override
  String get profileBadgeAwardedBy => 'Veren';

  @override
  String get profileBadgeRecipients => 'Alanlar';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count kişi daha';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name rozeti';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Rozet';

  @override
  String get profileBadgeFooterBody =>
      'Rozetler, Nostr\'da herkesin oluşturabileceği küçük ödüllerdir. Bir arkadaşına, bir içerik üreticisine ya da gününü güzelleştiren birine ver.';

  @override
  String get profileBadgeFooterLink => 'Kendi rozetini yap';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Aile rehberi';

  @override
  String get minorAccountReviewWelcomeTitle =>
      'Henüz 16 değil misin? Sorun değil.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'Bir adım daha gerekiyor';

  @override
  String get minorAccountReviewModerationBody =>
      'Bu hesabın 16 yaşından küçük birine ait olabileceği için daha yakından bakmamız istendi. Bu akış sonraki adımları özel tutar ve yaşına uygun yolu gösterir.';

  @override
  String get minorAccountReviewRulesTitle => 'Kurallar her yerde aynı değil';

  @override
  String get minorAccountReviewRulesBody =>
      'Farklı ülkeler ve bölgeler gençlerin sosyal medya kullanımına farklı yaklaşıyor. Bu yüzden ailelerden biraz yavaşlamalarını, bilgileri kontrol etmelerini ve sonraki adımı birlikte seçmelerini istiyoruz.';

  @override
  String get minorAccountReviewApproachTitle => 'Divine bu konuda ne düşünüyor';

  @override
  String get minorAccountReviewApproachBody =>
      'Sağlıklı teknoloji alışkanlıklarının; durup düşünmekten ve dikkati daha iyi şeylere yöneltmekten geldiğine inanıyoruz, çocukları gözetlemekten ya da ebeveynleri bekçiye dönüştürmekten değil. Araştırmalar da bunu destekliyor.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Aileler için daha fazlası';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Divine\'ın çocuk politikasını oku';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Gençlerin sosyal medyayı daha güvenli kullanmasına yardımcı olacak pratik ipuçları, konuşma araçları ve kaynaklar için Divine aile rehberine göz at.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Aile rehberlerini ve ipuçlarını al';

  @override
  String get minorAccountReviewFooter =>
      '16 yaşında veya daha büyüksen ve buraya yanlışlıkla geldiysen, gerçek bir kişinin incelemesi için Divine desteğiyle iletişime geç.';

  @override
  String get minorAccountReviewTitle => 'Hesap incelemesi';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Hesap durumu kontrol ediliyor...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Bu hesabın mevcut inceleme durumunu doğrularken lütfen bekle.';

  @override
  String get minorAccountReviewDefaultTitle => 'Hesap incelemesi gerekli';

  @override
  String get minorAccountReviewDefaultBody =>
      'Bu hesabın Divine\'ı normal şekilde kullanabilmesi için önce incelememiz gerekiyor.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Vaka kimliği: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Vaka kimliği';

  @override
  String get minorAccountReviewRestrictionsTitle => 'Şu anda neler kısıtlı';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Paylaşım ve yayınlama duraklatıldı';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Yorumlar, beğeniler, repostlar ve takipler duraklatıldı';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Normal mesaj başlatma ve yanıtlama duraklatıldı';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Destek ve moderasyon mesajın kullanılabilir durumda';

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
      'Moderasyon mesajını aç';

  @override
  String get minorAccountReviewOpenReviewPage => 'İnceleme sayfasını aç';

  @override
  String get minorAccountReviewCheckAgain => 'Tekrar kontrol et';

  @override
  String get minorAccountReviewLogOut => 'Çıkış yap';

  @override
  String get minorAccountReviewNextStepTitle => 'Sonraki adım';

  @override
  String get minorAccountReviewNextStepBody =>
      'Bu incelemeyle ilgili yardıma ihtiyacın olursa destek merkezini ya da moderasyon mesajını aç.';

  @override
  String get minorAccountReviewInProgressTitle => 'İnceleme sürüyor';

  @override
  String get minorAccountReviewInProgressBody =>
      'Şimdilik ihtiyacımız olan bilgi elimizde. Ekibimiz, hesabın normal erişimini geri vermeden önce bu vakayı inceliyor.';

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
  String get minorAccountReviewUnder13Title => '13 yaş altı hesaplar';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Bu hesap 13 yaşından küçük birine aitse, bir ebeveyn veya vasi $supportEmail adresine e-posta göndermeli ve vaka kimliğini eklemeli.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Sana henüz hesap veremiyoruz';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine 13 yaşından küçük çocuklar için tasarlanmadı ve dünyadaki sosyal medya kuralları da elimizi bağlıyor.\n\nİnternette birçok şey istediğini elde etmek için yalan söylemeye itiyor; bundan hiç hoşlanmıyoruz. Bu, hayat için yanlış bir ders ve burada sana onu öğretmeyeceğiz.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Ailen bunun yerine ne yapabilir';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Bir ebeveyn veya vasi hesabı tutabilir ve paylaşımları yapabilir; sen de kesinlikle onlarla birlikte videolarda olabilirsin. Ailelerin Divine\'ı kendilerine uyan şekilde kullanmasını istiyoruz.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => '13 yaşına geldiğinde';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Yaşadığın yerdeki kurallara bağlı olarak geri gelip kendi hesabın için başvurabilirsin. O durumda 13-15 yaş arasındaysan bir ebeveyn veya vasinin onayı gerekir.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Neden sana \"geri git\" demeyeceğiz';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'İnternetin büyük bir kısmı, insanları kapıdan geçmek için ne söylemeleri gerekiyorsa onu söylediklerinde ödüllendirmek üzere kurulmuş. Bunun iyi olduğunu düşünmüyoruz. Evet, geri dönüp olduğundan büyük olduğunu söyleyebilirsin ama bu dürüst olmazdı ve istediğini elde etmek için sana yalan söylemeyi öğretmeyeceğiz.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Genç insanların Divine\'ı kendileri ve çevrelerindekiler için sağlıklı ve olumlu şekillerde kullanmalarına yardımcı olmaya çalışıyoruz. Ayrıca farklı yerlerde farklı olan yasalara uymak zorundayız. Yani 13 yaşından küçüksen, cevap bugün kendi hesabına sahip olamayacağın.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Ebeveyn destek talimatları';

  @override
  String get minorAccountReviewErrorTitle =>
      'Hesap inceleme durumunu yükleyemedik.';

  @override
  String get minorAccountReviewErrorBody => 'Lütfen birazdan tekrar dene.';

  @override
  String get minorAccountReviewTryAgain => 'Tekrar dene';

  @override
  String get minorAccountReviewBackToReview => 'Hesap incelemesine dön';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Ebeveyn desteği';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Bir ebeveyn veya vasi Divine ile iletişime geçmeli';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      '13 yaşından küçük olma ihtimali olan hesaplarda sonraki adım, ebeveyn veya vasinin e-posta ile iletişime geçmesidir.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Destek e-postası';

  @override
  String get minorAccountReviewCopySupportEmail => 'Destek e-postasını kopyala';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'Destek e-postası kopyalandı';

  @override
  String get minorAccountReviewCopyCaseId => 'Vaka kimliğini kopyala';

  @override
  String get minorAccountReviewCaseIdCopied => 'Vaka kimliği kopyalandı';

  @override
  String get minorAccountReviewUnavailable => 'Kullanılamıyor';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Ebeveyn veya vasiden vaka kimliğini eklemesini ve bu hesap incelemesi hakkında Divine ile iletişime geçtiğini belirtmesini iste.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return '$caseId vakası için 13 yaş altı hesap incelemesi';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Merhaba Divine destek ekibi,\n\n13 yaşından küçük bir çocuğun ebeveyni veya vasisiyim ve $caseId numaralı hesap inceleme vakası hakkında yazıyorum.\n\nTeşekkürler.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Reşit olmayan hesap incelemesi simülasyonu';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Mevcut durum';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Kısıtlı ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktif';

  @override
  String get devOptionsMinorReviewStateLoading => 'Yükleniyor...';

  @override
  String get devOptionsMinorReviewStateError => 'Durum yüklenirken hata';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Simülasyon geçersiz kılmasını temizle';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Yine sunucuyu ya da varsayılan aktif durumu kullan';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      '13-15 inceleme vakasını simüle et';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Ebeveyn iletişim yolu olan kısıtlı hesap';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      '13 yaş altı destek vakasını simüle et';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Yalnızca ebeveyn e-postası talimatı olan kısıtlı hesap';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Reşit olmayan hesap incelemesi simülasyonu temizlendi';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Simüle edilmiş 13 yaş altı destek vakası açıldı';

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
      'Korunan reşit olmayan simülasyonu';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Mevcut durum';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Korunan reşit olmayan (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Korunmuyor';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Yükleniyor…';

  @override
  String get devOptionsProtectedMinorStateError => 'Durum okunurken hata';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Geçersiz kılma yok (gerçek hesap durumu)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Geçersiz kılma: korunuyor olarak zorla';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Geçersiz kılma: korunmuyor olarak zorla';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Korunan reşit olmayanı simüle et (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      '#175/#176 korumalarını test etmek için korunan-reşit olmayan durumunu zorla';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Yetişkini simüle et';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Korunmuyor olarak zorla (açık bir hayır; geçersiz kılma yokluğundan farklı)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Geçersiz kılmayı temizle';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Keycast\'in belirlediği gerçek hesap durumuna dön';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Korunan-reşit olmayan durumu zorlandı';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Korunan-reşit olmayan durumu kapatıldı';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Korunan-reşit olmayan geçersiz kılması temizlendi';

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
  String get commentsRecordVideoButtonLabel => 'Video yorum kaydet';

  @override
  String get commentsOpenVideoLabel => 'Video yorumu aç';

  @override
  String get commentsMuteVideoReplyLabel => 'Video yanıtını sessize al';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Video yanıtının sesini aç';

  @override
  String get commentsOpenReplyParentLabel => 'Bunun yanıt verdiği videoyu aç';

  @override
  String get commentsReplyParentSectionTitle => 'Yanıt olarak';

  @override
  String commentsReplyParentLabel(String target) {
    return '$target için yanıt';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Videoya yanıt';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Doğrulanmış $platform hesabı: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Doğrulanmış hesaplar';

  @override
  String get profileEditGetVerifiedCta => 'Hesabını doğrula';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Sosyal medya hesaplarını bağla ki insanlar gerçekten sen olduğunu bilsin.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Web sitesini ziyaret et: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Web sitesi açılamadı';

  @override
  String get videoMetadataEditCoverTitle => 'Kapağı düzenle';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Kapak değişikliklerini iptal et';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Seçili kareyi video kapağı olarak kullan';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Kapak karesi seçmek için videoda gezin';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Bölüm $number/$count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Buradan kes';

  @override
  String get videoEditorSeriesRemoveCut => 'Kesimi kaldır';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return '$first. ve $second. bölüm arasındaki kesim';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60s Seri';

  @override
  String get videoRecorderSixtySecondsTitle => 'Bir dakika, bölümler halinde';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine videoları en fazla 6,3 saniye sürer, bu yüzden dakikan sırayla bir seri olarak paylaşılan bölümlere kesilir. Farklı kesimler mi istiyorsun? Düzenleyicide kesimleri taşı veya yenilerini ekle.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Etiket ara veya ekle';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'İnsanların videonu keşfetmesi için etiket ekle';

  @override
  String get videoMetadataTagsPickerNoResults => 'Eşleşen etiket yok';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtag\'ler en fazla $max karakter olabilir.',
      one: 'Hashtag\'ler en fazla $max karakter olabilir.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'En fazla $max hashtag ekleyebilirsin.',
      one: 'En fazla $max hashtag ekleyebilirsin.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'En fazla $max hashtag ekleyebilirsin.',
      one: 'En fazla $max hashtag ekleyebilirsin.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Yer açmak için $count tanesini kaldır.',
      one: 'Yer açmak için birini kaldır.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$max karakterden $count',
      one: '$max karakterden $count',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '\"#$tag\" ekle';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, videondaki bir çıkartmadan';
  }

  @override
  String get authUnder16Prefix => 'Henüz 16 değil misin? Sorun değil. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Nedeni şu';

  @override
  String get generalSettingsHoldToRecord => 'Kayıt için basılı tut';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Basılı tuttuğunuzda kayıt başlar, bıraktığınızda durur';

  @override
  String get settingsBackUpRecordings => 'Kayıtları galeriye yedekle';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Her yeni kaydın bir kopyasını galerine kaydeder. Diğer uygulamalar ve buluttaki fotoğraf yedekleri onu orada görebilir.';

  @override
  String get settingsMirrorFrontCamera => 'Ön kamerayı aynala';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Ön kamera kliplerini önizlemede göründüğü gibi kaydeder. Çekimdeki yazılar ters görünür.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video profiline yayınlandı',
      one: 'Video profiline yayınlandı',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Mesaj gönder';

  @override
  String get emojiPickerSearchHint => 'Ara';

  @override
  String get emojiCategoryRecent => 'Son Kullanılanlar';

  @override
  String get emojiCategorySmileys => 'İfadeler ve İnsanlar';

  @override
  String get emojiCategoryAnimals => 'Hayvanlar ve Doğa';

  @override
  String get emojiCategoryFood => 'Yiyecek ve İçecek';

  @override
  String get emojiCategoryActivities => 'Etkinlikler';

  @override
  String get emojiCategoryTravel => 'Seyahat ve Yerler';

  @override
  String get emojiCategoryObjects => 'Nesneler';

  @override
  String get emojiCategorySymbols => 'Semboller';

  @override
  String get emojiCategoryFlags => 'Bayraklar';

  @override
  String get videoEditorMarkerLabel => 'İşaretçi';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Zaman çizelgesi işaretçisi ekle';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Zaman çizelgesi işaretçisini kaldır';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Oynatma başlığındaki işaretçiyi kaldır';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'İşaretçi silinsin mi?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Bu, işaretçiyi zaman çizelgesinden kaldırır. Düzenlemeniz olduğu gibi kalır.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Tüm parçaları sessize al veya aç';

  @override
  String get videoEditorSplitFailed =>
      'Bölme başarısız oldu. Lütfen tekrar deneyin.';

  @override
  String get videoEditEditSubtitles => 'Altyazıları düzenle';

  @override
  String get subtitleEditorTitle => 'Altyazıları düzenle';

  @override
  String get subtitleEditorSave => 'Kaydet';

  @override
  String get subtitleEditorProcessing =>
      'Altyazılar hâlâ oluşturuluyor. Birazdan tekrar bak.';

  @override
  String get subtitleEditorNoSpeech =>
      'Bu videoda konuşma algılanmadı, yani altyazı yapılacak bir şey yok.';

  @override
  String get subtitleEditorWriteOwn => 'Kendin yaz';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Bu videonun zaten altyazıları var. Yenilerini yazarsan, kaydettiğinde eskilerin yerini alır.';

  @override
  String get subtitleEditorAddCue => 'Satır ekle';

  @override
  String get subtitleEditorRemoveCue => 'Bu satırı kaldır';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Video şu an oynatılamıyor ama altyazıları yine de düzeltebilirsin.';

  @override
  String get subtitleEditorPlayPreview => 'Videoyu oynat';

  @override
  String get subtitleEditorPausePreview => 'Videoyu duraklat';

  @override
  String get subtitleEditorInvalidHint =>
      'Her satırda metin ve başlangıçtan sonra gelen bir bitiş olmalı.';

  @override
  String get subtitleEditorLoadError => 'Altyazılar yüklenemedi. Tekrar dene.';

  @override
  String get subtitleEditorSaveSuccess => 'Altyazılar güncellendi';

  @override
  String get subtitleEditorSaveError =>
      'Altyazılar kaydedilemedi. Tekrar dene.';

  @override
  String get subtitleEditorRetry => 'Tekrar dene';

  @override
  String get subtitleEditorCueHint => 'Altyazı metni';

  @override
  String get imageCropEditorRotateLabel => 'Döndür';

  @override
  String get imageCropEditorFlipLabel => 'Çevir';

  @override
  String get imageCropEditorResetLabel => 'Sıfırla';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Kırpmayı iptal et';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Kırpmayı uygula';

  @override
  String get imageCropEditorProcessing => 'Kırpma uygulanıyor…';

  @override
  String get backgroundUploadNotificationTitle => 'Video yükleniyor';

  @override
  String get monetizationSettingsTitle => 'Üretici desteği';

  @override
  String get monetizationSettingsSubtitle =>
      'Bahşiş ve abonelik bağlantıları ekle';

  @override
  String get monetizationSettingsIntroTitle => 'Yalnızca dış bağlantılar';

  @override
  String get monetizationSettingsIntroBody =>
      'Kendi kontrol ettiğin adresleri ekle. Divine ödemeyi hiçbir zaman işlemez ve bu bağlantılarla uygulama içi içerik açılmaz.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Profilinde $count aktif bağlantı',
      one: 'Profilinde 1 aktif bağlantı',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Bahşiş gönder';

  @override
  String get monetizationSettingsSubscriptionSection => 'Abone ol / destekle';

  @override
  String get monetizationSettingsSave => 'Destek bağlantılarını kaydet';

  @override
  String get monetizationSettingsSaving => 'Kaydediliyor...';

  @override
  String get monetizationSettingsSaved => 'Destek bağlantıları güncellendi';

  @override
  String get monetizationSettingsSaveFailed =>
      'Destek bağlantıları kaydedilemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Bir kullanıcı adı veya URL ekle.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Bu bağlantı doğru görünmüyor.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Bu sağlayıcıya ait bir bağlantı kullan.';

  @override
  String get monetizationSettingsHintCashApp =>
      '\$cashtag veya cash.app bağlantısı';

  @override
  String get monetizationSettingsHintPayPal =>
      'PayPal.me kullanıcı adı veya bağlantısı';

  @override
  String get monetizationSettingsHintVenmo =>
      'Venmo kullanıcı adı veya bağlantısı';

  @override
  String get monetizationSettingsHintPatreon =>
      'Patreon kullanıcı adı veya bağlantısı';

  @override
  String get monetizationSettingsHintSubstack =>
      'Substack alan adı veya bağlantısı';

  @override
  String get monetizationSettingsHintMedium =>
      'Medium kullanıcı adı veya bağlantısı';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective kısa adı veya bağlantısı';

  @override
  String get profileSupportSheetTitle => 'Bu üreticiyi destekle';

  @override
  String get profileSupportSheetBody =>
      'Bu bağlantılar Divine dışında açılır. Buradaki hiçbir şey uygulamada içerik açmaz.';

  @override
  String get profileSupportTipSection => 'Bahşiş gönder';

  @override
  String get profileSupportSubscriptionSection => 'Abone ol / destekle';

  @override
  String get profileSupportButtonLabel => 'Destekle';

  @override
  String get monetizationTipsSettingsTitle => 'Bahşişler';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'İsteğe bağlı bahşiş bağlantıları ekle';

  @override
  String get monetizationTipsSettingsIntroTitle =>
      'Yalnızca isteğe bağlı bahşiş';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Bahşişler kullanıcıdan kullanıcıya isteğe bağlı hediyelerdir. Divine\'da içerik, abonelik, özellik, sıralama, görünürlük veya erişim açmazlar.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Profilinde $count aktif bahşiş bağlantısı',
      one: 'Profilinde 1 aktif bahşiş bağlantısı',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Bahşiş bağlantılarını kaydet';

  @override
  String get monetizationTipsSettingsSaved => 'Bahşiş bağlantıları güncellendi';

  @override
  String get profileTipButtonLabel => 'Bahşiş';

  @override
  String get profileTipSheetTitle => 'Bu üreticiye bahşiş ver';

  @override
  String get profileTipSheetBody =>
      'Bahşiş bağlantıları Divine dışında açılır. İsteğe bağlıdır ve Divine\'da içerik, abonelik, özellik veya erişim açmaz.';

  @override
  String get settingsStorageTitle => 'Depolama';

  @override
  String get settingsStorageUsedByDivine => 'Divine\'ın kullandığı';

  @override
  String get settingsStorageCacheLegend => 'Önbellek';

  @override
  String get settingsStorageOtherLegend => 'Diğer uygulamalar ve sistem';

  @override
  String get settingsStorageFreeLegend => 'Boş alan';

  @override
  String get settingsStorageFreeUpSpace => 'Yer aç';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size boşalt';
  }

  @override
  String get settingsStorageFreeUpHint => 'Kliplerin ve taslakların kalır.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size boşaltılsın mı?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Bu işlem önbellekteki videoları, küçük resimleri ve artık hiçbir klibin ya da taslağın kullanmadığı dosyaları siler. Kliplerin ve taslakların kalır.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Boşalt';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size boşaltıldı';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Video önbelleği';

  @override
  String get settingsStorageVideoCacheDescription =>
      'İzlediğin videolar bir süre saklanır, böylece bir dahaki sefere hemen başlar.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Otomatik, en fazla $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'En fazla $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Sorunları gider';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Kliplerini kontrol et veya uygulama verilerini sıfırla';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '$count klip oynatılamıyor';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Video dosyası eksik. Kaldırmak için dokun.';

  @override
  String settingsStorageTrashTitle(int count) {
    return '$count silinen klip';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Hâlâ $size yer kaplıyor. Çöp kutusunu boşaltmak için dokun.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Buna bu cihazdaki diğer hesaplarının klipleri de dahil.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return '$count kayıt kütüphanende yok';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size kullanımda. Silmek için dokun.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return '$count kayıt silinsin mi?';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hiçbir klip ya da taslak bu kayıtları kullanmıyor ama hâlâ senin videoların. Silmek $size yer açar. Bu geri alınamaz.',
      one:
          'Hiçbir klip ya da taslak bu kaydı kullanmıyor ama hâlâ senin videon. Silmek $size yer açar. Bu geri alınamaz.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Kayıtlar silindi';

  @override
  String get settingsStorageChecking => 'Kontrol ediliyor…';

  @override
  String get settingsStorageMeasuring => 'Hesaplanıyor…';

  @override
  String get settingsStorageContentSectionTitle => 'Kliplerin ve taslakların';

  @override
  String get settingsStorageLibraryDescription =>
      'Video dosyası eksik olan bozuk klipleri denetle.';

  @override
  String get settingsStorageScanButton => 'Kitaplığı denetle';

  @override
  String get settingsStorageLibraryHealthy => 'Bozuk klip bulunamadı';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Bozuk klipler kaldırıldı';

  @override
  String get settingsStorageError => 'Bir şeyler ters gitti';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Maksimum video önbelleği';

  @override
  String get settingsStorageAutoCacheTitle => 'Boyutu otomatik ayarla';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Telefonun doldukça küçülerek depolama alanını boş tutmaya yardımcı olur.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Videolar için en fazla $size kullanılıyor';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Telefonunda yer azaldığı için normalden küçük';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Bozuk klipler kaldırılsın mı?';

  @override
  String get settingsStorageRepairDescription =>
      'Uygulama sürekli çöküyor ya da tuhaf davranıyorsa yerel verileri sıfırlamak genelde çözer. Kliplerin ve taslakların kalır.';

  @override
  String get settingsStorageRepairButton => 'Uygulama verilerini sıfırla';

  @override
  String get settingsStorageRepairConfirmTitle =>
      'Uygulama verileri sıfırlansın mı?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Bu; önbellekteki akış verilerini ve geçici dosyaları siler. Kliplerin, taslakların, ayarların ve oturumun kalır ama sonrasında uygulamayı yeniden başlatman gerekir.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size silinecek';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Sıfırla';

  @override
  String get settingsStorageRepairInProgress => 'Sıfırlanıyor…';

  @override
  String get settingsStorageRepairSuccess =>
      'Bitti — tamamlamak için uygulamayı yeniden başlat.';

  @override
  String get settingsStorageRepairFailure =>
      'Her şey sıfırlanamadı. Yeniden başlattıktan sonra tekrar dene.';

  @override
  String get nostrSettingsSignatureVerification => 'İmza doğrulaması';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Divine\'ın relay etkinlik imzalarını ne zaman kontrol edeceğini seç. Etkinlik ID\'leri her zaman önce doğrulanır.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Tüm relay\'ler';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'En güvenlisi. Her relay etkinlik imzasını doğrula.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Güvenilmeyen relay\'ler';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Yapılandırılmış havuzunda zaten bulunan relay\'ler için kontrolleri atla.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Divine dışı relay\'ler';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Divine relay\'lerine güven, geri kalanını doğrula.';

  @override
  String get settingsCrosspostingTitle => 'Çapraz paylaşım';

  @override
  String get settingsCrosspostingSubtitle =>
      'Videolarını başka platformlarda paylaş';

  @override
  String get crosspostingSignInRequired =>
      'Çapraz paylaşımı yönetmek için Divine ile giriş yap';

  @override
  String get crosspostingLoadFailed => 'Çapraz paylaşım ayarların yüklenemedi';

  @override
  String get crosspostingNoPlatforms =>
      'Şu anda kullanılabilir çapraz paylaşım platformu yok';

  @override
  String get crosspostingRetry => 'Tekrar dene';

  @override
  String get crosspostingNotConnected => 'Bağlı değil';

  @override
  String get crosspostingConnected => 'Bağlı';

  @override
  String get crosspostingNeedsReconnect => 'Yeniden bağlanması gerekiyor';

  @override
  String get crosspostingConnect => 'Bağlan';

  @override
  String get crosspostingReconnect => 'Yeniden Bağla';

  @override
  String get crosspostingDisconnect => 'Bağlantıyı kes';

  @override
  String get crosspostingModeOff => 'Kapalı';

  @override
  String get crosspostingModeManual => 'Manuel';

  @override
  String get crosspostingModeManualSubtitle => 'Her videoda sen seçersin';

  @override
  String get crosspostingModeAutomatic => 'Otomatik';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Sonraki videolar otomatik paylaşılır — sadece bunu açtıktan sonra yayınladıkların';

  @override
  String get crosspostingNotConnectedError =>
      'Nasıl paylaştığını değiştirmek için önce bu platformu bağla.';

  @override
  String get crosspostingGenericError => 'Bir şeyler ters gitti. Tekrar dene.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Giriş sayfasından hiç yanıt gelmedi. Orada bağlanmayı bitirdiysen yenile — hesabın çoktan bağlanmış olabilir.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform bağlandı';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform bağlanamadı';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Bağlantı $platform üzerinde iptal edildi';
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
      'Destekçiler videolarda ve sohbetlerde ek çıkartma paketleri kullanabilir.';

  @override
  String get supporterJoinLabel => 'Destekçi ol';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name bir $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine Destekçisi';

  @override
  String get supporterLightboxBody =>
      'Daha açık ve yaratıcı bir internet için bağımsız uygulamayı destekliyor.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Divine\'ın bağımsız kalmasına yardım eder';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Heyecan verici yeni özellikleri destekler';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Daha yaratıcı bir topluluğa güç verir';

  @override
  String get supporterLightboxMaybeLater => 'Belki sonra';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine Destekçileri';

  @override
  String get supporterTileSubtitle =>
      'İsteğe bağlı abonelikle Divine\'ı destekle.';

  @override
  String get supporterHeroTitle => 'Divine\'ı ayakta tut';

  @override
  String get supporterActiveBadge =>
      'Divine Destekçisisin. Bunu sürdürdüğün için teşekkürler.';

  @override
  String get supporterPreparingCheckout => 'Ödeme hazırlanıyor…';

  @override
  String get supporterPurchasePending => 'Satın alımın onay bekliyor.';

  @override
  String get supporterPurchaseConfirming => 'Desteğin onaylanıyor…';

  @override
  String get supporterStoreChecking => 'Mağaza kontrol ediliyor…';

  @override
  String get supporterUnavailable =>
      'Destekçi abonelikleri şu anda burada kullanılamıyor.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Divine\'ın bu sürümünde üyelikler Google Play veya App Store üzerinden alınır. Divine\'ı desteklemenin başka yolları da yolda.';

  @override
  String get supporterPricePerMonth => 'aylık';

  @override
  String get supporterPricePerYear => 'yıllık';

  @override
  String supporterSavePercent(String percent) {
    return '$percent tasarruf et';
  }

  @override
  String get supporterRestorePurchases => 'Satın alımları geri yükle';

  @override
  String get supporterTermsOfUse => 'Kullanım Koşulları';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Planlar, iptal edene kadar gösterilen fiyattan otomatik olarak yenilenir. İstediğin zaman App Store abonelik ayarlarından, bir sonraki yenilemeden en az 24 saat önce iptal edebilirsin.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Planlar, iptal edene kadar gösterilen fiyattan otomatik olarak yenilenir. İstediğin zaman Google Play abonelik ayarlarından, bir sonraki yenilemeden en az 24 saat önce iptal edebilirsin.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Destekçi aboneliğine Divine Confirmation dahildir. Destekçi olduktan sonra iki abonelik için de ücret ödememek için ayrı Divine Confirmation aboneliğini App Store ayarlarından iptal et.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Destekçi aboneliğine Divine Confirmation dahildir. Destekçi olduktan sonra iki abonelik için de ücret ödememek için ayrı Divine Confirmation aboneliğini Google Play ayarlarından iptal et.';

  @override
  String get supporterDismissError => 'Hatayı kapat';

  @override
  String get supporterErrorStoreUnavailable =>
      'Mağaza bu cihazda kullanılamıyor.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Satın alma tamamlanamadı. Senden ücret alınmadı.';

  @override
  String get supporterErrorOfferChanged =>
      'Sen ödemeden önce fiyat veya teklif değişti. Senden ücret alınmadı. Planlara göz at ve tekrar dene.';

  @override
  String get supporterErrorPurchasePending => 'Satın alımın onay bekliyor.';

  @override
  String get supporterErrorRestoreFailed =>
      'Geri yüklenecek bir destekçi aboneliği bulunamadı.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Bu satın alım başka bir Divine hesabına ait.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine destekçi durumunu şu anda onaylayamadı.';

  @override
  String get supporterErrorUnknown =>
      'Bir şeyler ters gitti. Lütfen tekrar dene.';

  @override
  String get profileNotifyBellOff => 'Yeni vine\'lardan haberdar et';

  @override
  String get profileNotifyBellOn => 'Yeni vine bildirimlerini kapat';

  @override
  String get profileNotifyUpdateFailed => 'Kaydedilemedi. Tekrar denensin mi?';

  @override
  String get savedSoundYourLabel => 'Senin etiketin';

  @override
  String get savedSoundAddHashtags => 'Hashtag ekle';

  @override
  String get savedSoundDeviceOnly => 'Bu cihazda kaydedildi';

  @override
  String get savedSoundDetailsRetry =>
      'Bu bilgiler kaydedilemedi. Tekrar denemek için dokun.';

  @override
  String get savedSoundFallbackTitle => 'Kaydedilen ses';

  @override
  String get savedSoundPreviewAction => 'Sesi dinle';

  @override
  String get savedSoundEditAction => 'Ses bilgilerini düzenle';

  @override
  String get savedSoundRemoveAction => 'Kaydedilen sesi kaldır';

  @override
  String get savedSoundOpenAction => 'Sesi aç';

  @override
  String get savedSoundReuseUnavailable => 'Artık yeni videolarda kullanılamaz';

  @override
  String get savedSoundClearHashtagFilter => 'Hashtag filtresini temizle';

  @override
  String get soundAllowRemix => 'Başkalarının bu sesi remikslemesine izin ver';

  @override
  String get soundReuseUnavailable => 'Bu ses şu anda remikslenemiyor.';

  @override
  String get soundPublicCredit => 'Herkese açık ses künyesi';

  @override
  String get soundCreditRequired =>
      'Paylaşmadan önce herkese açık ses künyesi ekle.';

  @override
  String get soundSharedAs => 'Şu adla paylaşıldı';

  @override
  String get soundOwnWork => 'Bu sesi ben yaptım';

  @override
  String soundCreatorBy(String creator) {
    return '$creator tarafından';
  }

  @override
  String soundSharedBy(String publisher) {
    return '$publisher tarafından paylaşıldı';
  }

  @override
  String get soundRemixingAllowed => 'Remikslemeye izin veriliyor';

  @override
  String get soundCreditOnly => 'Yalnızca künye';

  @override
  String get soundCreditTitleLabel => 'Ses başlığı';

  @override
  String get soundCreditCreatorLabel => 'Üretici';

  @override
  String get soundCreditSourceUrlLabel => 'Kaynak URL';

  @override
  String get soundCreditPublicHashtagsLabel => 'Herkese açık hashtagler';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Etiket seçimini iptal et';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Seçili etiketleri uygula';

  @override
  String get userPickerCancelSemanticLabel => 'Kullanıcı seçimini iptal et';

  @override
  String get userPickerConfirmSemanticLabel => 'Seçili kullanıcıları onayla';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Kullanıcı seçimini temizle';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'İçerik uyarısı seçimini iptal et';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Seçili içerik uyarılarını uygula';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Video düzenleyiciyi kapat';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Gönderi ayrıntılarına devam et';

  @override
  String get videoEditorWatermarkLabel => 'Filigran';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return '$tool içindeki değişiklikleri iptal et';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return '$tool içindeki değişiklikleri uygula';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Sesi kaldır';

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
  String get verifyTitle => 'Doğrulanmış hesaplar';

  @override
  String get verifySignedOutMessage => 'Hesaplarını bağlamak için giriş yap.';

  @override
  String get verifyIntro =>
      'Zaten sahip olduğun hesapları bağla ki gerçekten sen olduğun anlaşılsın.';

  @override
  String get verifyLoadFailed => 'Bağlantıların yüklenemedi.';

  @override
  String get verifyRetry => 'Tekrar dene';

  @override
  String get verifyLinkedSectionTitle => 'Bağlı';

  @override
  String get verifyVerifierUnreachable =>
      'Doğrulayıcıya ulaşılamadı, bu yüzden hepsi kontrol edilmemiş görünüyor.';

  @override
  String get verifyAddSectionTitle => 'Hesap ekle';

  @override
  String get verifyAllPlatformsLinked => 'Desteklediğimiz her şeyi bağladın.';

  @override
  String get verifyStatusVerified => 'Doğrulandı';

  @override
  String get verifyStatusUnverified => 'Doğrulanmadı';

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
      'Profilinde bağlı hesaplarını gösteren bir onay işareti al. Hesaplarına giriş yaparak onları bağla.';

  @override
  String get verifyConfirmationIncludedTitle => 'Neler dahil?';

  @override
  String get verifyConfirmationIncludedCheckmark => 'Profilinde onay işareti';

  @override
  String get verifyConfirmationIncludedSignIn => 'Giriş yaparak hesap bağlama';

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
  String get verifyGetConfirmation => 'Divine Confirmation al';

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
    return '$platform hesabı $identity bağlantısını kaldır';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '$platform bağlantısı kaldırılsın mı?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity artık profilinde görünmeyecek. Daha sonra tekrar bağlayabilirsin ama yeniden giriş yapman ya da yeni bir kanıt paylaşman gerekecek.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Bağlantıyı kaldır';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return '$platform hesabını bağla';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Tek dokunuş';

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
    return '$platform hesabına giriş yap, gerisini biz hallederiz. Hiçbir şey paylaşılmaz.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return '$platform ile devam et';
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
  String get verifyConnectProofTitle => 'Ya da bir kanıt paylaş';

  @override
  String get verifyConnectProofExplainer =>
      'npub\'ını hesabında paylaş, sonra o gönderinin bağlantısını yapıştır.';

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
  String get verifyNpubLabel => 'npub\'ın';

  @override
  String get verifyCopyNpubSemanticLabel => 'npub\'ını kopyala';

  @override
  String get verifyNpubCopied => 'npub kopyalandı';

  @override
  String get verifyIdentityLabel => 'Hesap adı';

  @override
  String get verifyProofLabel => 'Gönderinin bağlantısı';

  @override
  String get verifyConnectProofCta => 'Kontrol et ve bağla';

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
      'Doğrulayıcıya ulaşılamadı. Birazdan tekrar dene.';

  @override
  String get verifyErrorOauthFailed => 'Olmadı. Bir daha dene.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Önce kullanıcı adını gir.';

  @override
  String get verifyErrorPublishFailed =>
      'Doğrulandı ama hiçbir röle güncellemeyi kabul etmedi. Tekrar dene.';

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
      'Tek dokunuşla giriş bunun için henüz ayarlı değil. Aşağıdaki kanıtı kullan.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'npub\'ın ilk dosyada olacak şekilde herkese açık bir gist oluştur ve gist bağlantısını yapıştır.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'npub\'ını botumuzun okuyabildiği bir Discord kanalında paylaş ve mesaj bağlantısını yapıştır. Sunucu daveti hiçbir şeyi kanıtlamaz.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'npub\'ını o hesaptan tweetle ve tweetin bağlantısını yapıştır.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'npub\'ını o hesaptan paylaş ve bağlantıyı yapıştır. Hesap adı sunucuyu da içermeli — mastodon.social/@example, sadece example değil.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Bağlanan kanal, Telegram hesabın değil. Önce herkese açık bir bağlantısı olmalı (Telegram yenileri özel oluşturur). npub\'ını orada paylaş ve mesaj bağlantısını yapıştır.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Yukarıdan giriş yaptın mı? Başka bir şey gerekmiyor. Yoksa npub\'ını paylaş ve gönderinin bağlantısını yapıştır.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'npub\'ını bir video açıklamasına yaz ve o videonun bağlantısını yapıştır.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'npub\'ını bir video açıklamasına yaz ve o videonun bağlantısını yapıştır.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform bağlandı.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'O özel bir kanal ya da davet. Kanala herkese açık bir bağlantı ver, sonra mesaj bağlantısını yapıştır.';

  @override
  String get verifyErrorRemoveFailed => 'Bağlantı kaldırılamadı. Tekrar dene.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Mevcut bağlantılarını okuyamadık, bu yüzden hiçbir şey değişmedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get verifyChannelLabel => 'Kanal adı';

  @override
  String get verifyHowItWorksTitle => 'Bu nasıl çalışıyor?';

  @override
  String get verifyHowItWorksIntro =>
      'Bunu iki hesap arasındaki bir el sıkışma gibi düşün:';

  @override
  String get verifyHowItWorksYourSide =>
      'Divine profilin diyor ki: “Twitter\'da @example benim.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Twitter hesabın onaylıyor: “Evet, o Divine profili bana ait.”';

  @override
  String get verifyHowItWorksBothSides =>
      'İki tarafı da kontrol ediyoruz. Uyuşuyorsa doğrulanmış olursun. Taklit edilemez — adını ve fotoğrafını kopyalayabilirler, gerçek hesabından paylaşamazlar.';

  @override
  String get verifyHowItWorksOwnership =>
      'Bağlantılar kendi Nostr kimliğinde duruyor, yani buradan istediğin zaman kaldırabilirsin.';

  @override
  String get generalSettingsSectionIdentity => 'Kimlik';

  @override
  String get libraryFilterAll => 'Tümü';

  @override
  String get libraryFilterArchive => 'Arşiv';

  @override
  String get libraryFilterDeleted => 'Silinenler';

  @override
  String get libraryCategoryNewChipLabel => 'Yeni';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Kategori oluştur';

  @override
  String get libraryCategoryCreateTitle => 'Yeni kategori';

  @override
  String get libraryCategoryCreateAction => 'Oluştur';

  @override
  String get libraryCategoryRenameTitle => 'Kategoriyi yeniden adlandır';

  @override
  String get libraryCategoryRenameAction => 'Yeniden adlandır';

  @override
  String get libraryCategoryDeleteAction => 'Kategoriyi sil';

  @override
  String get libraryCategoryNameLabel => 'Kategori adı';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '“$name” silinsin mi?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Klipler yerinde kalır, sadece Tümü\'ne geri döner.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Bu kategoriyi yeniden adlandır veya sil';

  @override
  String get libraryCategoryMoveTitle => 'Şuraya taşı';

  @override
  String get libraryCategoryMoveNone => 'Kategorisiz';

  @override
  String get libraryCategoryMoveNewCategory => 'Yeni kategori';

  @override
  String get libraryArchiveAction => 'Arşivle';

  @override
  String get libraryUnarchiveAction => 'Arşivden çıkar';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu kategorilerde kalsın mı?',
      one: 'Bu kategoride kalsın mı?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return '$name içinde kalsın';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'Kategorilerinde kalsın';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return '$name içinden çıkar';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Kategorilerinden çıkar';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Seçili klipleri taşı';

  @override
  String get libraryCategoryEmptyTitle => 'Burada henüz bir şey yok';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Birkaç klip seç ve bu kategoriye taşı.';

  @override
  String get libraryArchiveEmptyTitle => 'Arşivde bir şey yok';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Arşivlenen klipler ana kitaplığının dışında burada bekler.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip $name kategorisine taşındı',
      one: '1 klip $name kategorisine taşındı',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip kategorisinden çıkarıldı',
      one: '1 klip kategorisinden çıkarıldı',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip arşivlendi',
      one: '1 klip arşivlendi',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip kitaplığına geri döndü',
      one: '1 klip kitaplığına geri döndü',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'E-postayı değiştir';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Hesabını başka bir adrese taşı';

  @override
  String get accountSettingsChangePassword => 'Şifreyi değiştir';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Giriş için yeni bir şifre seç';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Oturumun doldu. Bu değişikliği yapmak için tekrar giriş yap.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Google veya Apple ile giriş yaptın, bu yüzden henüz bir parolan yok. Bir tane belirlemen için e-postana bir bağlantı gönderebiliriz.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'Bana e-postayla bağlantı gönder';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Parolanı belirlemek için e-postandaki bağlantıya bak.';

  @override
  String get accountCredentialsRateLimited =>
      'Çok fazla deneme. Birkaç dakika bekle.';

  @override
  String get accountCredentialsNetwork =>
      'Divine\'a ulaşamadık. Bağlantını kontrol edip tekrar dene.';

  @override
  String get accountCredentialsUnknown => 'Olmadı. Lütfen tekrar dene.';

  @override
  String get changePasswordSubtitle =>
      'Mevcut şifreni yaz, sonra yeni bir tane seç.';

  @override
  String get changePasswordCurrentLabel => 'Mevcut şifre';

  @override
  String get changePasswordWrongCurrent => 'Bu senin mevcut şifren değil.';

  @override
  String get changePasswordSuccess => 'Şifre değişti.';

  @override
  String get changeEmailSubtitle =>
      'Yeni e-posta adresine bir bağlantı göndereceğiz. Hesabında zaten bir e-posta adresi varsa oraya da bağlantı göndereceğiz.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Hesabında: $email';
  }

  @override
  String get changeEmailNewLabel => 'Yeni e-posta';

  @override
  String get changeEmailPasswordLabel => 'Şifren';

  @override
  String get changeEmailSameAsCurrent => 'Bu zaten senin e-posta adresin.';

  @override
  String get changeEmailWrongPassword => 'Bu senin şifren değil.';

  @override
  String get changeEmailSubmit => 'Onay iste';

  @override
  String get changeEmailSentTitle => 'E-postanı kontrol et';

  @override
  String changeEmailSentMessage(String email) {
    return '$email adresine gelen bağlantıyı aç. Hesabında zaten bir e-posta adresi varsa oraya gelen bağlantıyı da aç.';
  }

  @override
  String get changeEmailSentExpiry =>
      'Her bağlantının süresi 24 saat sonra dolar.';

  @override
  String get changeEmailSentDone => 'Anladım';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount video',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Karşılıklı';

  @override
  String get socialProofFollowsYou => 'Seni takip ediyor';

  @override
  String get socialProofYouFollow => 'Takip ediyorsun';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount takipçi',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Videolar şu anda yüklenmiyor.\nSorun bizde, sende değil — üzerinde çalışıyoruz.';

  @override
  String get feedOfflineMessage =>
      'Çevrimdışısın.\nBağlantını kontrol edip tekrar dene.';

  @override
  String get dbFailureTitle => 'yerel veritabanınız açılamadı';

  @override
  String get dbFailureAdviceResettable =>
      'Yeniden başlatmak bunu düzeltmez. Aşağıdaki yerel veritabanını sıfırlamak Divine’a temiz bir başlangıç verir — hesabınız kalır.';

  @override
  String get dbFailureAdviceRestart =>
      'Cihazınızın kilidini açtıktan sonra Divine’ı yeniden başlatın. Bu sürerse uygulamayı güncelleyin veya destekle iletişime geçin.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Divine’ı bir kez yeniden başlatmayı deneyin. Bu durum devam ederse uygulamayı güncelleyin veya destek ekibiyle iletişime geçin. Yerel verileriniz hâlâ burada.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Tanılama: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divine’ı kapat';

  @override
  String get dbFailureResetAction => 'yerel veritabanını sıfırla';

  @override
  String get dbFailureConfirmTitle => 'yerel veritabanınız sıfırlansın mı?';

  @override
  String get dbFailureConfirmBody =>
      'Hesabınız kalır. Bu cihazda kayıtlı taslaklar ve klipler silinir — mesajlar ve akışlar ağdan geri gelir.';

  @override
  String get dbFailureResetConfirm => 'yerel veritabanını şimdi sıfırla';

  @override
  String get dbFailureCancel => 'iptal';

  @override
  String get dbFailureResetFailed =>
      'Bu işe yaramadı. Divine’ı kapatıp tekrar deneyin.';

  @override
  String get dbFailureResetDoneTitle => 'yerel veritabanı sıfırlandı';

  @override
  String get dbFailureResetDoneBody =>
      'Divine’ı kapatıp yeniden açın — sonraki başlatmada yeni bir yerel veritabanı oluşturulur.';

  @override
  String get authSignInOptionsInfo => 'Oturum açma seçenekleri hakkında';

  @override
  String get authShowPassword => 'Şifreyi göster';

  @override
  String get authHidePassword => 'Şifreyi gizle';

  @override
  String get followUserSemanticLabel => 'Kullanıcıyı takip et';

  @override
  String get unfollowUserSemanticLabel => 'Kullanıcıyı takipten çık';

  @override
  String get commentsLoadingSemanticLabel => 'Yorumlar yükleniyor';

  @override
  String get analyticsWindowAll => 'Tümü';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Kullanıcıyı takip et $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Kullanıcıyı takipten çık $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / ay';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / yıl';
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
  String get updateGentleTitle => 'Yeni bir güncelleme';

  @override
  String updateGentleBody(String version) {
    return '$version sürümü çıktı';
  }

  @override
  String get updateModerateTitle =>
      'Son kontrolünden bu yana bir güncelleme var';

  @override
  String get updateUrgentTitle => 'Önemli düzeltmeleri kaçırıyorsun';

  @override
  String get requiredUpdateTitle => 'Divine\'ı güncelleme zamanı';

  @override
  String get requiredUpdateBody =>
      'Bu sürümde öylece bırakamayacağımız bir sorun var. Devam etmek için güncelle. Taslakların ve kliplerin bu cihazda kalır.';

  @override
  String get requiredUpdateUnavailableTitle => 'Bu sürüm artık kullanılamıyor';

  @override
  String get requiredUpdateUnavailableBody =>
      'Öylece bırakamayacağımız bir sorunu var ve bu cihaz için henüz bir güncelleme bulamıyoruz. Daha sonra tekrar dene veya destekle iletişime geç. Uygulamayı silme, yoksa taslaklarını ve kliplerini kaybedersin.';

  @override
  String get updateNotNow => 'Şimdi değil';

  @override
  String get updateAction => 'Güncelle';

  @override
  String get announcementViewContest => 'Yarışmayı görüntüle';

  @override
  String get featuredFeedUnavailable =>
      'Bu öne çıkan akış artık kullanılamıyor.';

  @override
  String updateNewIn(String version) {
    return '$version sürümündeki yenilikler:';
  }

  @override
  String get settingsUpdateAvailable => 'Güncelleme mevcut';

  @override
  String get soundUploadChooseFile => 'Bir ses dosyası seç';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV veya FLAC';

  @override
  String get soundUploadChangeFile => 'Değiştir';

  @override
  String get soundUploadReuseNotice =>
      'Divine\'daki herkes bu sesi videolarında kullanabilir. Her seferinde senin adın geçer.';

  @override
  String get soundUploadShareAction => 'Sesi paylaş';

  @override
  String get soundUploadShared => 'Sesin yayında ve Seslere kaydedildi.';

  @override
  String get soundUploadFailed => 'O ses paylaşılamadı. Tekrar dene.';

  @override
  String get soundUploadSignInFirst => 'Ses paylaşmak için giriş yap.';

  @override
  String get soundUploadAccountRestricted =>
      'Hesabın kısıtlı olduğu için bu ses paylaşılamadı.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Bu ses silinsin mi?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Senin sesin, o yüzden herkes için Divine\'daki ses listelerinden ve kaynak bilgilerinden kalkar. Ses dosyasının kendisi şimdilik bağlantısında kalır ve onu zaten kullanan videoların sesi olduğu gibi kalır.';

  @override
  String get savedSoundDeleteForEveryone => 'Herkes için sil';

  @override
  String get savedSoundRemoveLocallyOnly => 'Sadece Seslerden kaldır';

  @override
  String get savedSoundDeleted => 'Ses silindi';

  @override
  String get savedSoundDeleteFailed => 'O ses silinemedi. Tekrar dene.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Sadece kendi paylaştığın sesleri silebilirsin.';

  @override
  String get audioPickerTypeGroup => 'Ses';

  @override
  String get soundUploadRetrySaveAction => 'Seslere kaydetmeyi tekrar dene';

  @override
  String get crosspostingBenefitTitle => 'Loop\'larını her yere taşı';

  @override
  String get crosspostingBenefitBody =>
      'Divine\'da bir kez paylaş, doğrudan Instagram\'a gönder. İnsanların zaten orada — git onlarla tanış. Gönderdiğin her loop eve küçük bir bağlantı taşır, böylece sıradaki yaratıcı da bizi bulur.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return '$platform bağla';
  }

  @override
  String get crosspostingAutoTitle => 'Bir kez ayarla';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Paylaştığın her yeni loop senin için $platform\'a gider — ekstra dokunuş yok. Yalnızca bunu açtıktan sonra yayımladığın loop\'lar için geçerli.';
  }

  @override
  String get crosspostingAutoEnable => 'Otomatiği aç';

  @override
  String get settingsAccountTitle => 'Hesap';

  @override
  String get settingsWhatYouSeeTitle => 'Gördüklerin';

  @override
  String get settingsCreateShareTitle => 'Oluştur ve paylaş';

  @override
  String get settingsPrivacySafetyTitle => 'Gizlilik ve güvenlik';

  @override
  String get settingsAppPreferencesTitle => 'Uygulama tercihleri';

  @override
  String get settingsConnectionsTitle => 'Bağlantılar';

  @override
  String get settingsHelpAboutTitle => 'Yardım ve Divine hakkında';

  @override
  String get settingsCreatorToolsSection => 'İçerik üretici araçları';

  @override
  String get settingsNostrNetworkSection => 'Nostr ağı';

  @override
  String get settingsAboutDivineSection => 'Divine hakkında';

  @override
  String get settingsAdvancedSection => 'Gelişmiş';

  @override
  String get settingsAccountSubtitle =>
      'Giriş, kimlik, anahtarlar ve hesap verileri';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Dil, altyazılar, video düzeni ve filtreler';

  @override
  String get settingsCreateShareSubtitle =>
      'Kayıt, yayınlama ve içerik üretici araçları';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Kullanım verileri, moderasyon ve engellenen hesaplar';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Görünüm, dil, depolama ve gelişmiş seçenekler';

  @override
  String get settingsConnectionsSubtitle =>
      'Uygulamalar, aktarıcılar, medya sunucuları ve izinler';

  @override
  String get settingsHelpAboutSubtitle =>
      'Destek, yasal bilgiler ve uygulama ayrıntıları';

  @override
  String get settingsDiscordTitle => 'Discord sunucumuza katıl';

  @override
  String get settingsDiscordSubtitle =>
      'Divine ekibi ve topluluğuyla sohbet et';

  @override
  String get settingsDiscordOpenError => 'Discord açılamadı';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted döngü',
      one: '$formatted döngü',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişi',
      one: '$count kişi',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count üye',
      one: '$count üye',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Tümünü gör';

  @override
  String get peopleListsLoadFailed => 'Bu liste yüklenemedi.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Kişileri bir listeye ekle, en yeni videoları herkesin izleyebileceği tek bir akışta toplansın.';

  @override
  String get peopleListsPublicNotice =>
      'Bu liste herkese açık. Adını, açıklamasını ve içindeki kişileri herkes görebilir.';

  @override
  String get peopleListsPeopleLabel => 'Kişiler';

  @override
  String get peopleListsPeopleNone => 'Henüz kimse eklenmedi';

  @override
  String get peopleListsSessionChanged =>
      'Hesabın veya listeye erişimin değişti. Devam etmek için bu sayfayı yeniden aç.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Özel, $count',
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
          'Paylaşmaya devam etmek için çapraz paylaşım ayarlarından şu hesapları yeniden bağla: $platforms.',
      one:
          'Paylaşmaya devam etmek için çapraz paylaşım ayarlarından $platforms hesabını yeniden bağla.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Makine çevirisi';

  @override
  String get ideasNeedIdeas => 'Fikir mi lazım?';

  @override
  String get ideasHide => 'Fikirleri gizle';

  @override
  String get ideasFromVideo => 'Videomdan';

  @override
  String get ideasSurprise => 'Beni şaşırt';

  @override
  String get ideasPrepare => 'Cihazdaki önerileri hazırla';

  @override
  String get ideasUnavailable =>
      'Video fikirleri şu an kullanılamıyor. Beni şaşırt seçeneğini dene.';

  @override
  String get ideasSourceVideo => 'Videona dayanıyor';

  @override
  String get ideasSourceTranscript => 'Konuşma dökümüne dayanıyor';

  @override
  String get ideasSourcePremade => 'Biraz ilham';

  @override
  String get ideasUseBoth => 'İkisini de kullan';

  @override
  String get ideasMore => 'Daha fazla fikir';

  @override
  String get ideasGenerateTranscript => 'Döküm oluştur';

  @override
  String get ideasEditTranscript => 'Dökümü düzenle';

  @override
  String get ideasTranscript => 'Fikirler için döküm';

  @override
  String get ideasTranscriptionNotice =>
      'Döküm için Divine hizmeti, yedek olarak da cihaz kullanılır. Metin önerileri telefonunda kalır. Bu işlem gönderine altyazı eklemez.';

  @override
  String get ideasApplied => 'Fikir eklendi. Kendi dokunuşunu kat.';

  @override
  String get ideasUndo => 'Geri al';

  @override
  String get ideasTitleOne => 'Küçük bir an';

  @override
  String get ideasDescriptionOne => 'Bunu paylaşmak istedim.';

  @override
  String get ideasTitleTwo => 'İşte geliyor';

  @override
  String get ideasDescriptionTwo => 'Günümden küçük bir parça.';

  @override
  String get ideasTitleThree => 'Döngüye değer';

  @override
  String get ideasDescriptionThree => 'Saklamaya değer bir an.';

  @override
  String get ideasTitleFour => 'Bunu ben yaptım';

  @override
  String get ideasDescriptionFour => 'Benden küçük bir şey.';

  @override
  String get ideasTitleFive => 'Uzun açıklama yok';

  @override
  String get ideasDescriptionFive => 'Sadece paylaşmak istedim.';

  @override
  String get ideasTitleSix => 'Bugünden bir parça';

  @override
  String get ideasDescriptionSix => 'Bunu buraya bırakıyorum.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odalar, $displayCount okunmamış mesaj',
      one: 'Odalar, $displayCount okunmamış mesaj',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount yeni',
      one: '$displayCount yeni',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount okunmamış mesaj',
      one: '$displayCount okunmamış mesaj',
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
      other: '$displayCount kişi',
      one: '$displayCount kişi',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mesaj',
      one: '$displayCount mesaj',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Son 24 saat';

  @override
  String get messagesRoomLoading => 'Hareketlilik kontrol ediliyor…';

  @override
  String get messagesRoomLoadFailed => 'Hareketlilik yüklenemedi.';

  @override
  String get messagesRoomEmpty => 'Son zamanlarda mesaj yok. Bir merhaba de.';

  @override
  String get messagesDirect => 'Doğrudan';

  @override
  String get messagesRooms => 'Odalar';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Odalar ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Herkese açık test odaları';

  @override
  String get messagesPublicTestDisclosure =>
      'Bu test odaları herkese açıktır. Erişimi olan herkes mesajlarını okuyabilir.';

  @override
  String get messagesNoRooms => 'Henüz oda yok';

  @override
  String get messagesRoomConnectionError =>
      'Bu odaya ulaşılamadı. Bağlantını kontrol et ve tekrar dene.';

  @override
  String get followedHashtagsTitle => 'Takip edilen etiketler';

  @override
  String get manageHashtags => 'Etiketleri yönet';

  @override
  String get followedHashtagsEmpty =>
      'Bir etiketi burada bulmak için kendi sayfasından takip et.';

  @override
  String get soundRequestAction => 'Bu sesi iste';

  @override
  String get soundRequestTitle => 'Birisi sesini kullanmak istiyor';

  @override
  String get soundRequestDescription =>
      'Herkesin remiks yapabilmesi için bu videonun sesinin yeniden kullanılmasına izin ver.';

  @override
  String get soundRequestEnable => 'Sesin yeniden kullanımına izin ver';

  @override
  String get soundRequestSent => 'Ses istendi';

  @override
  String get soundReadyTitle => 'İstediğin ses hazır';

  @override
  String get soundReadyDescription =>
      'Bir sonraki videonda kullan veya ses kitaplığına kaydet.';

  @override
  String get soundReadyUse => 'Bu sesi kullan';

  @override
  String get soundReadySave => 'Seslerim’e kaydet';

  @override
  String get soundRequestSaved => 'Kaydedildi';

  @override
  String get inboxRequestsMarkAllReadShort => 'Tümünü okundu olarak işaretle';

  @override
  String get inboxRequestsDismissed => 'Kenara ayrılanlar';

  @override
  String get inboxRequestsDismissedEmpty => 'Kenara ayrılan sohbet yok';

  @override
  String get inboxRequestDismiss => 'Kenara ayır';

  @override
  String get inboxRequestRestore => 'Geri getir';

  @override
  String get inboxThreadMarkRead => 'Okundu olarak işaretle';

  @override
  String get inboxThreadMarkedRead => 'Okundu olarak işaretlendi';

  @override
  String get videoEditorLayoutLabel => 'Düzen';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Klipleri bölünmüş ekranda düzenle';

  @override
  String get videoEditorMakeSquareLabel => 'Kare';

  @override
  String get videoEditorMakeVerticalLabel => 'Dikey';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Videoyu kare yap';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Videoyu dikey yap';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Video artık kare';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Video artık dikey';

  @override
  String get videoEditorLayoutTitle => 'Düzen';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Düzeni kapat';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Düzeni yerleştir';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Yan yana';

  @override
  String get videoEditorLayoutPresetStacked => 'Üst üste';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Üç satır';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Üstte bir, altta iki';

  @override
  String get videoEditorLayoutPresetGrid => 'Dörtlü ızgara';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Yan yana üç';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Üstte iki, altta bir';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Solda bir, sağda iki';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Solda iki, sağda bir';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Üstte bir, altta üç';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Resim içinde resim, sol üst';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Resim içinde resim, sağ üst';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Resim içinde resim, sol alt';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Resim içinde resim, sağ alt';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Çapraz yan yana';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Çapraz üst üste';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Çapraz üç satır';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Yan yana dört';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Dört satır';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Üstte üç, altta bir';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Solda bir, sağda üç';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Solda üç, sağda bir';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Yuvarlak pencere, sol üst';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Yuvarlak pencere, sağ üst';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Yuvarlak pencere, sol alt';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Yuvarlak pencere, sağ alt';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'İki yuvarlak pencere';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Üç yuvarlak pencere';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Hücre $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Hücre $number, boş';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Hücredeki klibi değiştir';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Klibi hücreden çıkar';

  @override
  String get videoEditorLayoutGapLabel => 'Boşluk';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Kenarlık rengi';

  @override
  String get videoEditorLayoutApplying => 'Düzenin hazırlanıyor…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Adım $step/$count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Düzen yerleştirilemedi. Bir daha dene.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Bazı klipler sığmadı: tüm hücreler dolu.';

  @override
  String userRowPosted(String time) {
    return '$time paylaşıldı';
  }

  @override
  String get inboxActionLeaveGroup => 'Gruptan çık';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Grup üyeleri';

  @override
  String get inboxRenameGroup => 'Grubu yeniden adlandır';

  @override
  String get inboxGroupNameLabel => 'Grup adı';

  @override
  String get inboxRenameGroupSave => 'Kaydet';

  @override
  String get inboxRenameGroupFailed =>
      'Grup yeniden adlandırılamadı. Tekrar dene.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Grubun adını “$name” olarak değiştirdin';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender, grubun adını “$name” olarak değiştirdi';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Grubun adı artık “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Gruptan çıkılsın mı?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Gelen kutundan kalkar ve yeni mesajlar onu geri getirmez. Yeniden katılmak için gruba tekrar yaz. Diğerlerine haber verilmez.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Çık';

  @override
  String get inboxLeftGroup => 'Gruptan çıktın';

  @override
  String get listPrivateConversionTooLarge =>
      'Bu liste özel yapılmak için çok büyük. Önce birkaç videoyu kaldır. Düzenlemelerin burada duruyor ve henüz kaydedilmedi.';

  @override
  String get listsDiscoveryLoadingLabel => 'Listeler yükleniyor';

  @override
  String get listsDiscoveryEmpty =>
      'Bu sefer hiç liste çıkmadı. Yenilemek için aşağı çek.';

  @override
  String get listSearchPeopleUnavailable =>
      'Kişi listeleri şu anda kullanılamıyor.';

  @override
  String get listSearchVideosUnavailable =>
      'Video listeleri şu anda kullanılamıyor.';

  @override
  String get authAccountCleanupFailed =>
      'Önceki hesabın verileri temizlenemedi. Tekrar dene.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Kişi ara';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$name kişisini listeden kaldır';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Liste güncellenemedi. Lütfen tekrar dene.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$name kişisini listeye ekle';
  }

  @override
  String get listMakePublicLabel => 'Herkese açık yap';

  @override
  String get listMakePublicSubtitle => 'Başkaları bu listeyi görebilsin';

  @override
  String get listVideoNotAdded =>
      'Listen oluşturuldu, ancak bu video eklenmedi.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Bu listeyi özel yapmak, ortak çalışanlarını da kaldırır.';

  @override
  String get listVideoPendingSync =>
      'Listen ve videon burada kaydedildi. Video eşitlenmeyi bekliyor.';

  @override
  String get listRetrySync => 'Şimdi eşitle';

  @override
  String get listRelayBlocked =>
      'Röle bu değişikliği reddetti. Düzenlemelerin bu cihazda kayıtlı.';

  @override
  String get listConflictNotice =>
      'Bu liste başka bir yerde değişti. Yerel düzenlemelerin hâlâ burada kayıtlı.';

  @override
  String get listUseLatestVersion => 'Son eşitlenen listeyi kullan';

  @override
  String get listDiscardDraftConfirmation =>
      'Bu işlem yerel düzenlemelerini siler ve en son eşitlenen listeyle değiştirir.';

  @override
  String get listDiscardLocalEdits => 'Yerel düzenlemeleri sil';

  @override
  String get listPermissionsUnconfirmed =>
      'Bu değişiklik doğrulanamadı. Tekrar dene.';

  @override
  String get listRecoveryPending =>
      'Bu listede eşitlenmeyi bekleyen değişiklikler var.';

  @override
  String get listPermissionsRecoveryPending =>
      'Değişikliğin kabul edildi. Kaydetmeyi tamamlamak için Şimdi eşitle seçeneğine dokun. O zamana kadar düzenleme duraklatılır.';

  @override
  String get listRecoveryReadOnly =>
      'Video listelerindeki bazı kayıtlı değişikliklerin kurtarılması gerekiyor. Video listelerini görüntüleyebilirsin, ancak düzenleme duraklatıldı.';

  @override
  String get listAddToLists => 'Listelere ekle';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Hesabının silinmesi işleniyor, ancak çıkışını tamamlayamadık. Tekrar dene.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Divine hesabın silindi ancak bu cihazda oturumun hâlâ açık. Tekrar dene.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Döngü yumuşatıldı';

  @override
  String get videoEditorLoopRepairProgress => 'Döngün hizalanıyor…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Döngü yumuşatıldı. $seconds sn kaldırıldı.';
  }

  @override
  String get notificationFromDivine => 'Divine’dan';

  @override
  String get announcementUnavailable => 'Bu duyuru artık kullanılamıyor.';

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
  String get creatorHighlightLabel => 'Günün öne çıkan anı';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Bugün oluşturduğun videolar: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Bu hafta ürettiğin gün sayısı: $count. Devam et.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bu hafta paylaştığın videoların şu ana kadarki toplam izlenme sayısı: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Bu hafta paylaştığın videolar arasında en çok izlenen';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Şu ana kadarki izlenme: $countString ve devam ediyor.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bu hafta paylaştığın videoların şu ana kadarki toplam beğeni sayısı: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bu hafta paylaştığın videoların şu ana kadarki toplam yorum sayısı: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'İstatistiklerine bak';

  @override
  String get creatorHighlightInvite => 'Arkadaşlarını getir';

  @override
  String get inviteFriendsTitle => 'Arkadaşlarını getir';

  @override
  String get inviteFriendsMessageLabel => 'Mesajın';

  @override
  String get inviteFriendsDefaultMessage =>
      'Vine’ı hatırlıyor musun? Geri döndü, üstelik yapay zekâyı da yasakladılar!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Bağlantın sona eklenir: $url';
  }

  @override
  String get inviteFriendsShare => 'Paylaş';

  @override
  String get inviteFriendsShareFailed => 'Paylaşım açılamadı. Tekrar dene.';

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
      'Hadi birlikte video yapalım! Divine\'ı aç, odama katıl ve kendi bölümünü çek.';

  @override
  String get collabRoomJoinDmBody =>
      'Ben de varım! Bölümümü çekmek için sabırsızlanıyorum.';

  @override
  String get collabRoomDeclineDmBody => 'Bu sefer olmuyor. İyi eğlenceler!';

  @override
  String get collabRoomLeaveDmBody => 'Video odamızdan ayrıldım.';

  @override
  String get collabRoomStartedDmBody =>
      'Çekime başladık! Divine\'ı aç ve kendi bölümünü çek.';

  @override
  String get collabRoomPostedDmBody =>
      'Videomuz yayında! Parçası olduğun için teşekkürler.';

  @override
  String get collabRoomCancelledDmBody => 'Video odamızı iptal ettim.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Video odamızda bir şey değişti. Yenilikleri görmek için Divine\'ı aç.';

  @override
  String get collabRoomCameraMode => 'Birlikte';

  @override
  String get collabRoomTitle => 'Birlikte yapın';

  @override
  String get collabRoomMissing => 'Bu oda artık yok.';

  @override
  String get collabRoomYou => 'Sen';

  @override
  String get collabRoomHost => 'Ev sahibi';

  @override
  String get collabRoomStatusInvited => 'Davet edildi';

  @override
  String get collabRoomStatusJoined => 'Katıldı';

  @override
  String get collabRoomStatusPartIn => 'Bölüm geldi';

  @override
  String get collabRoomStatusDeclined => 'Katılamıyor';

  @override
  String get collabRoomStatusLeft => 'Ayrıldı';

  @override
  String get collabRoomStatusRemoved => 'Bu seferlik yok';

  @override
  String get collabRoomPickLayout => 'Bir düzen seç';

  @override
  String get collabRoomStartButton => 'Çekime başla';

  @override
  String get collabRoomStartHint =>
      'Biri katılır katılmaz başla. O zamana kadar katılmayanlar bu seferlik dışarıda kalır.';

  @override
  String get collabRoomWaitingForHost =>
      'Ev sahibinin çekime başlaması bekleniyor.';

  @override
  String get collabRoomJoinButton => 'Katıl';

  @override
  String get collabRoomLeaveButton => 'Odadan ayrıl';

  @override
  String get collabRoomFilmPartButton => 'Bölümümü çek';

  @override
  String get collabRoomRefilmPartButton => 'Tekrar çek';

  @override
  String get collabRoomFilmHint =>
      'Herkes kendi bölümünü çeker. Bölümün, hücrenin şekline göre kırpılır.';

  @override
  String get collabRoomComposeButton => 'Birleştir';

  @override
  String get collabRoomComposeWaiting => 'Herkesin bölümü bekleniyor.';

  @override
  String get collabRoomSoundHint => 'Sesini kullanmak için bir bölüme dokun.';

  @override
  String get collabRoomSoundSemanticLabel => 'Bu bölümün sesini kullan';

  @override
  String get collabRoomRemoveMember => 'Çıkar';

  @override
  String get collabRoomCancelButton => 'İptal et';

  @override
  String get collabRoomCancelConfirmTitle => 'Bu video iptal edilsin mi?';

  @override
  String get collabRoomCancelConfirmBody => 'Oda herkes için kapanır.';

  @override
  String get collabRoomPickNewLayout =>
      'Biri ayrıldı. Kalanlar için bir düzen seç.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Biri katıldı. Herkes için bir düzen seç.';

  @override
  String get collabRoomComposing => 'Birleştiriliyor…';

  @override
  String get collabRoomComposeFailed => 'Video birleştirilemedi. Tekrar dene.';

  @override
  String get collabRoomPosted => 'Bu video yayında. Herkes harikaydı!';

  @override
  String get collabRoomCancelled => 'Bu oda iptal edildi.';

  @override
  String get collabRoomActionFailed =>
      'Gönderilemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get collabRoomRemovedYou => 'Bu seferlik yoksun.';

  @override
  String get collabRoomDeclinedYou => 'Bunu reddettin.';

  @override
  String get collabRoomPartSent =>
      'Bölümün geldi. Ev sahibi her şeyi birleştirecek.';

  @override
  String get collabRoomPartTitle => 'Senin bölümün';

  @override
  String get collabRoomPartRendering => 'Bölümün hazırlanıyor…';

  @override
  String get collabRoomPartRenderFailed => 'Bölümün hazırlanamadı.';

  @override
  String get collabRoomPartSendButton => 'Bölümümü gönder';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Bölümün yükleniyor… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Yüklendi. Göndermeye hazır.';

  @override
  String get collabRoomInviteAgain => 'Yeniden davet et';

  @override
  String get collabRoomLeaveConfirmTitle => 'Bu odadan ayrılmak istiyor musun?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Seni yalnızca ev sahibi yeniden davet edebilir.';

  @override
  String get collabRoomPartSendFailed => 'Bölümün gönderilemedi. Tekrar dene.';

  @override
  String get collabRoomLobbyTitle => 'Birlikte video yapın';

  @override
  String get collabRoomLobbyBody =>
      '3 arkadaşına kadar davet et. Herkes kendi bölümünü çeker ve hepsi tek bir bölünmüş ekran videoda birleşir.';

  @override
  String get collabRoomLobbyBodyShort =>
      'En fazla 3 arkadaş. Tek bir bölünmüş ekran video.';

  @override
  String get collabRoomLobbyInvite => 'Arkadaşlarını davet et';

  @override
  String get collabRoomInvitePickerTitle => 'Kimler var?';

  @override
  String get collabRoomTileHosting => 'Senin odan';

  @override
  String get collabRoomTileGuest => 'Bir arkadaşın odası';

  @override
  String collabRoomTileOwner(String name) {
    return 'Oda: $name';
  }

  @override
  String get collabRoomTileInvited => 'Davet edildin';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Bölümler çekiliyor · $done / $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Katılımcılar bekleniyor';

  @override
  String get collabRoomPhaseReady => 'Çekime hazır';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Ev sahibinin çekime başlaması bekleniyor';

  @override
  String get collabRoomCreateFailed => 'Davetler gönderilemedi. Tekrar dene.';

  @override
  String get collabRoomInviteCardTitle => 'Hadi birlikte video yapalım';

  @override
  String get collabRoomInviteCardBody =>
      'Odaya katıl, herkes kendi bölümünü çeksin.';

  @override
  String get collabRoomOpenButton => 'Odayı aç';

  @override
  String get collabRoomCallMute => 'Sesi kapat';

  @override
  String get collabRoomCallUnmute => 'Sesi aç';

  @override
  String get collabRoomCallCameraOn => 'Kamerayı aç';

  @override
  String get collabRoomCallCameraOff => 'Kamerayı kapat';

  @override
  String get collabRoomCallConnecting => 'Görüşmen bağlanıyor…';

  @override
  String get collabRoomCallFailed =>
      'Görüşme başlatılamadı. Divine\'ın mikrofonunu kullanabildiğinden emin ol.';

  @override
  String get collabRoomCallUnreachable =>
      'Diğerlerine ulaşılamadı. Bağlantını kontrol edip tekrar dene.';

  @override
  String get collabRoomCallJoin => 'Görüşmeye katıl';

  @override
  String get collabRoomCallCameraFailed => 'Kameran açılamadı.';

  @override
  String get collabRoomCallMuted => 'Sessizde';

  @override
  String get collabRoomSwapSeatHint =>
      'Yerlerini değiştirmek için düzende iki yere dokun.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Bu yeri değiştir';

  @override
  String get collabRoomArrangementSideBySide => 'Yan yana';

  @override
  String get collabRoomArrangementSeries => 'Art arda';

  @override
  String get collabRoomPartLengthLabel => 'Her bölüm';

  @override
  String get collabRoomSwapOrderHint =>
      'Sıralarını değiştirmek için iki bölüme dokun.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Herkes kendi bölümünü en fazla $seconds sn çeker. Bölümler art arda oynar.';
  }

  @override
  String get collabRoomSeriesReadyHint => 'Tüm bölümler geldi. Birleştir!';

  @override
  String get badgeDiscoveryTitle => 'Rozetler insanları bir araya getirir';

  @override
  String get badgeDiscoveryBody =>
      'Herkes rozet oluşturup verebilir. Profilinde hangilerinin görüneceğini sen seçersin. Bir rozeti keşfederek topluluğunu tanı ve içindeki insanları takip et.';

  @override
  String get badgeDiscoveryMyBadges => 'Rozetlerim';

  @override
  String get badgeDiscoveryEmpty =>
      'Henüz topluluk bulunamadı. Tekrar denemek için aşağı çek.';

  @override
  String get badgeCommunityFollowHint =>
      'Topluluk videolarını Takip Edilenler akışına ekler. İnsanları ayrı ayrı takip et.';

  @override
  String get badgeOfficialLabel => 'Resmî';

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
    return '$website adresinde daha fazla bilgi edinin';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return '$badgeName videoları';
  }

  @override
  String get menuBarEdit => 'Düzen';

  @override
  String get menuBarUndo => 'Geri al';

  @override
  String get menuBarRedo => 'Yinele';

  @override
  String get menuBarCut => 'Kes';

  @override
  String get menuBarCopy => 'Kopyala';

  @override
  String get menuBarPaste => 'Yapıştır';

  @override
  String get menuBarSelectAll => 'Tümünü seç';

  @override
  String get menuBarView => 'Görüntü';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Önceki video';

  @override
  String get menuBarNextVideo => 'Sonraki video';

  @override
  String get menuBarPlayPause => 'Oynat/duraklat';

  @override
  String get menuBarMute => 'Sessize al';

  @override
  String get menuBarUnmute => 'Sesi aç';

  @override
  String get menuBarWindow => 'Pencere';

  @override
  String get menuBarHelp => 'Yardım';

  @override
  String get emailConfirmationTitle => 'E-postanı doğrula';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return '$email adresine bir bağlantı gönderdik. Mesajların kilidini açmak ve hesabına her zaman geri dönebilmek için bağlantıya dokun.';
  }

  @override
  String get emailConfirmationResendButton => 'E-postayı Tekrar Gönder';

  @override
  String emailConfirmationNotice(String email) {
    return 'İçeridesin! Hesabını doğrulamak için $email adresini kontrol et.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Onay istendi. Gelen kutunu kontrol et.';

  @override
  String get emailConfirmationResendFailed =>
      'Gönderemedik. Biraz sonra tekrar dene.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Mesajlaşmaya başlamak için e-postanı doğrula';

  @override
  String emailConfirmationMessagesBody(String email) {
    return '$email adresine gönderdiğimiz bağlantıya dokun. Sonra mesajlar tamamen senin.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Onay bağlantısı için gelen kutuna bak.';

  @override
  String get emailConfirmationDone =>
      'E-posta doğrulandı. Mesajların kilidi açıldı.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-posta doğrulandı.';

  @override
  String get emailConfirmationAddEmailTitle => 'E-posta ekle';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Hesabında şu anda e-posta yok. Her zaman geri dönebilmek için bir tane ekle.';

  @override
  String get emailConfirmationAddEmailButton => 'E-posta ekle';

  @override
  String get emailConfirmationSendBlocked =>
      'Mesaj göndermek için e-postanı doğrula.';

  @override
  String get emailConfirmationCapReached =>
      'Yeni hesaplar için saatlik sınır bu kadar. Sınırı kaldırmak için e-postanı doğrula.';

  @override
  String get findPeopleTitle => 'Kişileri bul';

  @override
  String get findPeopleDescription =>
      'Aktif içerik üreticilerini ve geri yüklenen Vine arşivlerini takip et.';

  @override
  String get findPeopleSuggested => 'Senin için önerildi';

  @override
  String get findPeopleArchive => 'Geri yüklenen Vine arşivi';

  @override
  String get findPeopleEmpty =>
      'Şimdilik başka öneri yok. Birini aramayı dene.';

  @override
  String get findPeopleDismiss => 'Öneriyi gizle';

  @override
  String get findPeopleLoadMore => 'Daha fazla yükle';

  @override
  String get findPeopleContinueWatching => 'İzlemeye devam et';

  @override
  String get settingsSearchHint => 'Ayarlarda ara';

  @override
  String get settingsSearchNoResults =>
      'Ayar bulunamadı. Başka bir kelime dene.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'yazı tipi boyutu yazı büyüklüğü yakınlaştırma büyütme küçültme daha büyük harfler erişilebilirlik';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema karanlık mod aydınlık mod renkler';

  @override
  String get libraryBackupTitle => 'Kitaplık yedeği';

  @override
  String get settingsStorageBackupDescription =>
      'Kliplerini ve taslaklarını başka bir cihaza taşı. İçerik kimlik bilgileri de onlarla gelir.';

  @override
  String get settingsStorageBackupButton => 'Yedekle veya geri yükle';

  @override
  String get libraryBackupIntro =>
      'Kliplerini ve taslaklarını tek bir dosyaya kaydet, sonra başka bir cihazda geri yükle. İçerik kimlik bilgileri kliplerinde kalır.';

  @override
  String get libraryBackupEncryptionNote =>
      'Dosya şifrelidir. Onu yalnızca senin hesabın açabilir.';

  @override
  String get libraryBackupBackUpButton => 'Kitaplığı yedekle';

  @override
  String get libraryBackupRestoreButton => 'Yedekten geri yükle';

  @override
  String get libraryBackupPreparing => 'Kitaplığın hazırlanıyor…';

  @override
  String get libraryBackupWriting => 'Yedek kaydediliyor…';

  @override
  String get libraryBackupReading => 'Yedek açılıyor…';

  @override
  String get libraryBackupRestoring => 'Kitaplık geri yükleniyor…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Bitene kadar Divine\'ı açık tut.';

  @override
  String get libraryBackupSavedTitle => 'Yedek kaydedildi';

  @override
  String get libraryBackupRestoredTitle => 'Kitaplık geri yüklendi';

  @override
  String get libraryBackupSizeLabel => 'Boyut';

  @override
  String get libraryBackupLeftOutTitle => 'Bazı klipler dışarıda kalıyor';

  @override
  String get libraryBackupLeftOutIntro =>
      'Bir yedek yalnızca içerik kimlik bilgileri olan klipleri ve tüm kliplerinde bu bilgiler olan taslakları içerir; böylece geri yüklenen her şey Divine ile çekildiğini kanıtlamaya devam eder. Bunlar yedeğe giremez:';

  @override
  String get libraryBackupLeftOutLabel => 'Dışarıda kalan klipler';

  @override
  String get libraryBackupBackUpRestButton => 'Kalanını yedekle';

  @override
  String get libraryBackupNothingLeft => 'Henüz hiçbir şey yedeğe giremiyor.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Video dosyası artık bu cihazda değil.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'İçerik kimlik bilgileri şu an eklenemedi, belki çevrimdışı olduğun için. Eklemek için daha sonra tekrar yedekle.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Divine\'ın bu sürümü içerik kimlik bilgisi ekleyemez.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Stop motion klipler fotoğraflardan oluşur ve fotoğraflar içerik kimlik bilgisi taşıyamaz.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'İçerik kimlik bilgileri yok ve Divine bunları sonradan ekleyemez.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'İçerik kimlik bilgileri, Divine ile çekildiğini doğrulamıyor.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Dışarıda kalan taslaklar';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Kliplerinden biri artık bu cihazda değil.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Kliplerinden birine içerik kimlik bilgileri şu an eklenemedi, belki çevrimdışı olduğun için. Eklemek için daha sonra tekrar yedekle.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Kliplerinden birinin içerik kimlik bilgileri yok ve Divine bunları sonradan ekleyemez.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Kliplerinden birinin içerik kimlik bilgileri, Divine ile çekildiğini doğrulamıyor.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Bu cihazda zaten var';

  @override
  String get libraryBackupUnreadableLabel => 'Atlandı, okunamadı';

  @override
  String get libraryBackupUnprovenLabel =>
      'Atlandı, geçerli içerik kimlik bilgileri yok';

  @override
  String get libraryBackupDoneButton => 'Tamam';

  @override
  String get libraryBackupUnavailable =>
      'Hesabın henüz hazır değil. Birazdan tekrar dene.';

  @override
  String get libraryBackupNothingToBackUp => 'Henüz yedeklenecek bir şey yok.';

  @override
  String get libraryBackupSignerFailed =>
      'Hesabının anahtarına ulaşılamadı. Bağlantını kontrol et ve tekrar dene.';

  @override
  String get libraryBackupCheckUnavailable =>
      'İçerik kimlik bilgileri kontrol edilemedi. İnternete bağlan ve tekrar dene.';

  @override
  String get libraryBackupWrongAccount =>
      'Bu yedek başka bir hesaba ait. Geri yüklemek için o hesapla giriş yap.';

  @override
  String get libraryBackupNotABackup => 'Bu dosya bir Divine yedeği değil.';

  @override
  String get libraryBackupNewerVersion =>
      'Bu yedek, Divine\'ın daha yeni bir sürümünden. Uygulamayı güncelle ve tekrar dene.';

  @override
  String get libraryBackupDamaged =>
      'Bu yedek bozuk. Hiçbir şey geri yüklenmedi.';

  @override
  String get libraryBackupStorageFailed =>
      'Dosya okunamadı veya yazılamadı. Yeterli alan olup olmadığını kontrol et ve tekrar dene.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW içerik ayarları divine.video üzerinden yönetilir.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Bu video yaş kısıtlamalıdır. Yetişkin içeriği ayarlarını divine.video üzerinden yönetin.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine, sakıncalı içeriğe veya kötüye kullanan kullanıcılara kesinlikle tolerans göstermez.';

  @override
  String get cameraTipsOpenLabel => '6 saniyelik ipuçları';

  @override
  String get cameraTipsSheetTitle => '6 Saniyelik İpuçları';

  @override
  String get cameraTipsAttribution => '@howtodivine eğitimleri';

  @override
  String get cameraTipsRecommendedSection => 'Bu araç için';

  @override
  String get cameraTipsMoreSection => 'Daha fazla 6 saniyelik ipucu';

  @override
  String get cameraTipsAllSection => '6 saniyelik eğitimleri izle';

  @override
  String get cameraTipsLoadErrorTitle => 'Video eğitimler yüklenemedi';

  @override
  String get cameraTipsLoadErrorRetry => 'Tekrar dene';

  @override
  String get cameraTipsEmptyMessage =>
      '@howtodivine hesabından yeni 6 saniyelik eğitimler için yakında tekrar bak.';

  @override
  String get cameraTipsPlayVideoLabel => 'Eğitimi oynat';

  @override
  String get cameraTipsPauseVideoLabel => 'Eğitimi duraklat';

  @override
  String get cameraTipsClosePlayerLabel => 'Eğitim oynatıcısını kapat';

  @override
  String get cameraTipsFullscreenLabel => 'Eğitimi tam ekran izle';

  @override
  String get cameraTipsExitFullscreenLabel => 'Tam ekrandan çık';

  @override
  String get cameraTipsLoadingLabel => 'Eğitimler yükleniyor';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Müzik: $author - $work';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Eser sahibi';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$source üzerinde $author';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Lisans';

  @override
  String get cameraTipsCreditEdited => 'Bu eğitim için düzenlendi';

  @override
  String get cameraTipsVideoUnavailable => 'Önizleme şu anda kullanılamıyor';

  @override
  String get cameraTipsQuickTipCapture =>
      '6 saniyeye kadar klip çekmek için deklanşöre dokun veya basılı tut, ardından düzenleyicide son dokunuşu yap.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Kare kare çekim yapıp döngüsel animasyon oluşturmak için deklanşöre dokun.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Arkadaşlarını bölünmüş ekranda birlikte 6 saniyelik döngü çekmeye davet et.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Anında 6 saniyelik döngüler çekmek için kare önizlemenin herhangi bir yerine dokunup basılı tut.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Akışın insan yapımı kalması için her Divine videosu uygulama içinde çekilir.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Klipleri kırp, ses ekle, çizim yap veya çıkartma yerleştir — keşfederken taslağın güvende kalır.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Metin katmanlarını biçimlendir ve kadrajda istediğin yere sürükle.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Doğrudan videonun üzerine çiz, anları vurgula veya gizlemek istediğin alanları kapat.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Başkalarının döngüne katılabilmesi için bahsetme, istem veya yanıt çıkartmaları ekle.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Müzik, özel sesler veya seslendirme ekle ve kliplerine göre zamanla.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Klipleri bölünmüş ekran düzenine yerleştir veya yüzen katman olarak ayır.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Döngüne özgün bir görünüm kazandırmak için görsel efektleri, filtreleri veya renk ayarlarını birleştir.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Çekmek için dokun veya basılı tut';

  @override
  String get videoRecorderShutterHintStopMotion => 'Kare yakalamak için dokun';

  @override
  String get videoRecorderShutterHintClassic =>
      'Çekmek için herhangi bir yere dokun ve basılı tut';

  @override
  String get walletTitle => 'Cüzdan';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash ve Zap\'ler';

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
  String get walletDisabledMessage => 'Cüzdan bu hesap için kullanılamıyor.';

  @override
  String get walletApprovalNeededTitle => 'Cüzdan kurulumunu onayla';

  @override
  String get walletApprovalNeededBody =>
      'Cashu cüzdanını kurmak için imzalayıcının izni gerekiyor.';

  @override
  String get walletApprovalNeededAction => 'Tekrar dene';

  @override
  String get walletPendingRecoveryNotice =>
      'Önceki bir ödeme arka planda kontrol ediliyor. Bakiyen eksik görünüyorsa yenile.';

  @override
  String get walletRefreshTooltip => 'Cüzdanı yenile';

  @override
  String get walletDepositAction => 'Yatır';

  @override
  String get walletWithdrawAction => 'Çek';

  @override
  String get walletReceiveTokenAction => 'Token al';

  @override
  String get walletSendTokenAction => 'Token gönder';

  @override
  String get walletDepositTitle => 'Lightning ile yatır';

  @override
  String get walletAmountSatsLabel => 'Tutar (sats)';

  @override
  String get walletCreateInvoiceAction => 'Fatura oluştur';

  @override
  String get walletInvoiceReadyTitle => 'Lightning faturası';

  @override
  String get walletCopyInvoiceAction => 'Faturayı kopyala';

  @override
  String get walletInvoiceCopied => 'Fatura panoya kopyalandı';

  @override
  String get walletCheckPaymentAction => 'Ödemeyi kontrol et';

  @override
  String get walletDismissAction => 'Kapat';

  @override
  String get walletWithdrawTitle => 'Lightning faturası öde';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 faturası';

  @override
  String get walletPayInvoiceAction => 'Faturayı öde';

  @override
  String get walletReceiveTokenTitle => 'Cashu token kullan';

  @override
  String get walletTokenInputLabel => 'Cashu token (cashuB...)';

  @override
  String get walletRedeemAction => 'Kullan';

  @override
  String get walletSendTokenTitle => 'Cashu token oluştur';

  @override
  String get walletExportTokenAction => 'Token oluştur';

  @override
  String get walletExportedTokenTitle => 'Cashu token hazır';

  @override
  String get walletCopyTokenAction => 'Tokeni kopyala';

  @override
  String get walletTokenCopied => 'Token panoya kopyalandı';

  @override
  String get walletLightningAddressCopied => 'Lightning adresi kopyalandı';

  @override
  String get walletMintsSectionTitle => 'Mintler';

  @override
  String get walletNoMintsConfigured => 'Henüz yapılandırılmış mint yok.';

  @override
  String get walletAddMintAction => 'Mint ekle';

  @override
  String get walletAddMintTitle => 'Cashu mint ekle';

  @override
  String get walletMintUrlLabel => 'Mint URL';

  @override
  String get walletHistorySectionTitle => 'Son etkinlikler';

  @override
  String get walletHistoryEmpty => 'Henüz cüzdan etkinliği yok.';

  @override
  String get walletHistoryReceived => 'Alındı';

  @override
  String get walletHistorySent => 'Gönderildi';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cüzdanına $count sats eklendi',
      one: 'Cüzdanına $count sat eklendi',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Fatura henüz ödenmedi. Faturayı ödeyip tekrar kontrol et.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats kullanıldı',
      one: '$count sat kullanıldı',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats tutarında token oluşturuldu',
      one: '$count sat tutarında token oluşturuldu',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats ödendi',
      one: '$count sat ödendi',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Ödeme onay bekliyor.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Ödeme durumu belirsiz — fonlar hâlâ yolda olabilir. Tekrar denemeden önce cüzdanını yenile.';

  @override
  String get walletFeedbackMintAdded => 'Mint eklendi';

  @override
  String get walletPaymentInsufficientBalance =>
      'Tutarı ve ücretleri karşılayacak kadar sat yok.';

  @override
  String get zapRecipientWalletUnavailable => 'Bu kişi Zap alamıyor.';

  @override
  String get walletGenericError => 'Cüzdan işlemi başarısız oldu';

  @override
  String get walletNotReadyError =>
      'Cüzdan henüz hazır değil. Kurulumu tamamlamak için Ayarlar\'dan Cüzdan\'ı aç.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '$recipient kişisine Zap gönder';
  }

  @override
  String get zapSheetTitleFallback => 'Zap gönder';

  @override
  String get zapCustomAmountLabel => 'Özel tutar (sats)';

  @override
  String get zapCommentLabel => 'Not (herkese açık olabilir)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats Zap gönder',
      one: '$count sat Zap gönder',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Yetersiz bakiye. Devam etmek için Lightning ile sats yatır.';

  @override
  String get zapAddSatsAction => 'Lightning ile sats ekle';

  @override
  String get zapSendingLabel => 'Zap gönderiliyor...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats Zap gönderildi',
      one: '$count sat Zap gönderildi',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap onay bekliyor';

  @override
  String get zapUncertainTitle => 'Zap durumu belirsiz';

  @override
  String get zapUncertainBody =>
      'Bu ödeme hâlâ yolda olabilir. Körlemesine tekrar deneme — tekrar göndermeden önce cüzdanını yenile.';

  @override
  String get zapFailedTitle => 'Zap başarısız oldu';

  @override
  String get zapDoneAction => 'Bitti';

  @override
  String get zapRetryAction => 'Tekrar dene';

  @override
  String get zapCancelAction => 'İptal';

  @override
  String get walletPaymentSendingDisabled =>
      'Bu hesap için Zap gönderme devre dışı bırakıldı.';

  @override
  String get walletPaymentInvalidInput =>
      'Lütfen faturayı veya jetonu kontrol edip tekrar deneyin.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Önce cüzdan bakiyenizi taşıyın';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Cüzdanınızda hâlâ ecash sat bulunuyor. Bu hesabı silmeden önce bakiyenizi çekin veya dışa aktarın — silinen imzalama anahtarları geri alınamaz.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Bir cüzdan ödemesi arka planda hâlâ sonuçlanıyor. Bu hesabı silmeden önce cüzdanınızı açıp işlem bitene kadar yenileyin.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Henüz alınmamış, dışa aktarılmış bir Cashu jetonunuz var. Bu hesabı silmeden önce durumunu kontrol edin veya geri alın.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Bu cihazda yerel bir cüzdan dosyası var ancak şifreleme anahtarı okunamadı. Bu hesabı silmeden önce cüzdanınızı kontrol edin.';

  @override
  String get walletOpenWalletAction => 'Cüzdanı Aç';

  @override
  String get walletCustodyDisclosure =>
      'Ecash bakiyeleri Divine tarafından değil Cashu darphaneniz tarafından tutulur. Bir darphane kapanırsa veya jetonları kabul etmeyi bırakırsa Divine fonları kurtaramaz.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Bu hesap için Zap gönderme ve yeni yatırma işlemleri devre dışı. Kalan bakiyenizi yine de çekebilir veya dışa aktarabilirsiniz.';

  @override
  String get walletTakeBackTokenAction => 'Geri al';

  @override
  String get walletReviewPaymentAction => 'Ödemeyi incele';

  @override
  String get walletReviewTokenAction => 'Jetonu incele';

  @override
  String get walletPreviewAmountLabel => 'Tutar';

  @override
  String get walletWithdrawFeeReserveLabel => 'Maks. ücret rezervi';

  @override
  String get walletPreviewMintLabel => 'Darphane';

  @override
  String get walletEditInputAction => 'Düzenle';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Bu jeton tanınmayan bir darphaneden ($mintHost) geliyor. Yalnızca güvendiğiniz darphanelerin jetonlarını kullanın.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Henüz süresi dolmamış etkin bir Lightning yatırma faturanız var. Bu hesabı silmeden önce cüzdanınızı açıp ödemeyi kontrol edin.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Cüzdanınızda hâlâ $count sats bulunuyor. Bu hesabı silmeden önce bakiyenizi çekin veya dışa aktarın — silinen imzalama anahtarları geri alınamaz.',
      one:
          'Cüzdanınızda hâlâ $count sat bulunuyor. Bu hesabı silmeden önce bakiyenizi çekin veya dışa aktarın — silinen imzalama anahtarları geri alınamaz.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Yine de sil';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Cüzdan fonları kalıcı olarak kaybedilsin mi?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Bu hesabı silmek, imzalama anahtarlarını kalıcı olarak siler. Kalan ecash bakiyesi veya bekleyen ödeme sonsuza dek kaybolur ve Divine tarafından kurtarılamaz.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bu hesabı silmek, imzalama anahtarlarını kalıcı olarak siler. Kalan $count sats sonsuza dek kaybolur ve Divine tarafından kurtarılamaz.',
      one:
          'Bu hesabı silmek, imzalama anahtarlarını kalıcı olarak siler. Kalan $count sat sonsuza dek kaybolur ve Divine tarafından kurtarılamaz.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => 'Sil ve fonları kaybet';

  @override
  String get yearInReviewTitle => 'Döngülerle 2026';

  @override
  String get yearInReviewUnavailable => 'Yıl özetin şu anda kullanılamıyor.';

  @override
  String yearInReviewThrough(String date) {
    return '$date tarihine kadar';
  }

  @override
  String get yearInReviewIncludeStats => 'İstatistiklerimi göster';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'En çok beğenilen $countString videom';
  }

  @override
  String get yearInReviewTagline => 'Bir sonraki döngüde görüşürüz.';

  @override
  String get yearInReviewPreview => 'Özetimi oluştur';

  @override
  String get yearInReviewSharePost => 'Gönderiyi paylaş';

  @override
  String get yearInReviewPublicPost =>
      'Bu gönderiyi herkes izleyebilir ve paylaşabilir.';

  @override
  String get yearInReviewPost => 'Divine’da yayınla';

  @override
  String get yearInReviewCommunity => 'Döngülerle Divine’ın yılı';

  @override
  String get yearInReviewPosts => 'Paylaştığım videolar';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return '$date tarihinden beri izleyenler';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Bazı videolara ulaşılamadığı için özete eklenmedi.';

  @override
  String get watchHistoryTitle => 'İzleme geçmişi';

  @override
  String get watchHistorySettingsSubtitle => 'Bu cihazda izlediğin videolar';

  @override
  String get watchHistoryEmptyTitle => 'Henüz bir şey izlenmedi';

  @override
  String get watchHistoryEmptyMessage =>
      'İzlediğin videolar burada görünür, böylece onları tekrar bulabilirsin.';

  @override
  String get watchHistoryClearLabel => 'İzleme geçmişini temizle';

  @override
  String get watchHistoryClearConfirmTitle => 'İzleme geçmişin temizlensin mi?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Geçmiş bu cihazdan silinir ve bu işlem geri alınamaz. Daha önce izlediğin videolar akışında tekrar görünebilir.';

  @override
  String get watchHistoryClearConfirmButton => 'Temizle';

  @override
  String get watchHistoryClearFailed =>
      'İzleme geçmişin temizlenemedi. Tekrar dene.';

  @override
  String get desktopRailActivity => 'Hareketler';

  @override
  String get desktopRailLibrary => 'Kütüphane';

  @override
  String get desktopRailCreate => 'Oluştur';

  @override
  String get desktopToggleAutoAdvance => 'Otomatik ilerleme';

  @override
  String get desktopToggleReactions => 'Tepkiler';

  @override
  String get desktopAboutMadeWith => 'Birlikte yapanlar';

  @override
  String get desktopProvenanceVerified => 'Doğrulandı';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Divine kamerasıyla çekildi ve cihazda imzalandı.';

  @override
  String get desktopProvenanceHowWeVerify => 'Nasıl doğruluyoruz';

  @override
  String get desktopMenuComment => 'Yorum yap';

  @override
  String get desktopCopyLink => 'Bağlantıyı kopyala';

  @override
  String get desktopShareTitle => 'Loop\'u paylaş';

  @override
  String get desktopShareSendTo => 'Şuna gönder';

  @override
  String get desktopShareSaveToLibrary => 'Kitaplığa kaydet';

  @override
  String get desktopShareEscToClose => 'Kapatmak için Esc';

  @override
  String get desktopCreatorLatestLoops => 'En yeni loop\'lar';

  @override
  String get desktopCreatorOpenProfile => 'Profili aç';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name takip ediyor';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first ve $second takip ediyor';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first, $second ve $count kişi daha takip ediyor';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Onaylanmış profil';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Bu profilin nasıl onaylandığını gör';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Bu profil aşağıdaki hesapların kontrolünü onayladı.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation, yasal kimliği değil bağlı hesapların kontrolünü onaylar.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '$identity için $platform profilini aç';
  }

  @override
  String get profileLinkedAccountsHeading => 'Bağlı hesaplar';
}
