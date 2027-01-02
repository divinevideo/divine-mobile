// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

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
  String get homeNewCreator => 'Kreator baru';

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
    return 'Beralih ke $account untuk membuka pesan ini?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Pesan langsung';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Tampilkan notifikasi tanpa nama pengirim atau isi pesan.';

  @override
  String get dmNotificationMessageUnavailable => 'Pesan ini tidak tersedia.';

  @override
  String get devOptionsClipRecovery => 'Pemulihan klip';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Menemukan rekaman yang tersimpan di akun lain dan file video yang tidak lagi dirujuk entri mana pun.';

  @override
  String get devOptionsClipRecoveryScan => 'Pindai';

  @override
  String get devOptionsClipRecoveryFailure => 'Pemulihan klip gagal';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return 'Terlihat sekarang: $clips klip, $drafts draf';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Tersembunyi di akun lain';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '$clips klip, $drafts draf';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Pindahkan ke akun ini';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'File tanpa rujukan: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Bangun ulang di pustaka';

  @override
  String get devOptionsClipRecoveryEmpty => 'Tidak ada yang bisa dipulihkan';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return '$count klip dipulihkan';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Laporan pemulihan disalin';

  @override
  String get devOptionsStorageFootprint => 'Penggunaan penyimpanan';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Setiap folder tempat aplikasi menulis. Menghapus cache hanya membebaskan sebagiannya.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Ukur';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Total: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Laporan penyimpanan disalin';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Tidak dapat mengukur penyimpanan';

  @override
  String get feedTuningMoreLabel => 'Lebih banyak seperti ini';

  @override
  String get feedTuningLessLabel => 'Lebih sedikit seperti ini';

  @override
  String get feedTuningUndo => 'Urungkan';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Buka video yang dirujuk';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsSecureAccount => 'Amankan Akunmu';

  @override
  String get settingsSessionExpired => 'Sesi Kedaluwarsa';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Masuk lagi untuk memulihkan akses penuh';

  @override
  String get settingsAccountRestoreFailed => 'Pemulihan akun gagal';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Kami tidak bisa membuka kunci akun itu di perangkat ini. Masuk lagi ke sana berarti keluar dari akun yang kamu pakai sekarang.';

  @override
  String get settingsCreatorAnalytics => 'Analitik Kreator';

  @override
  String get settingsSupportCenter => 'Pusat Bantuan';

  @override
  String get settingsNotifications => 'Notifikasi';

  @override
  String get settingsBlueskyPublishing => 'Publikasi Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Atur crossposting ke Bluesky';

  @override
  String get settingsNostrSettings => 'Pengaturan Nostr';

  @override
  String get settingsIntegratedApps => 'Aplikasi Terintegrasi';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Aplikasi pihak ketiga yang disetujui dan berjalan di dalam Divine';

  @override
  String get settingsExperimentalFeatures => 'Fitur Eksperimental';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Penyesuaian yang bisa bermasalah—coba kalau penasaran.';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get settingsIntegrationPermissions => 'Izin Integrasi';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Tinjau dan cabut izin integrasi yang disimpan';

  @override
  String settingsVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get settingsVersionEmpty => 'Versi';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Mode pengembang sudah aktif';

  @override
  String get settingsDeveloperModeEnabled => 'Mode pengembang aktif!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '$count ketukan lagi untuk mengaktifkan mode pengembang';
  }

  @override
  String get settingsShareDivine => 'Bagikan Divine dengan teman-temanmu';

  @override
  String get settingsSwitchAccount => 'Ganti akun';

  @override
  String get settingsAddAnotherAccount => 'Tambah akun lain';

  @override
  String get settingsAccountSwitchFailed =>
      'Tidak dapat beralih akun. Coba lagi.';

  @override
  String get settingsUnsavedDraftsTitle => 'Draf Belum Tersimpan';

  @override
  String get settingsUploadInProgressTitle => 'Sedang mengunggah';

  @override
  String settingsUploadInProgressMessage(int count) {
    return 'Masih ada $count video yang sedang diunggah. Mengganti akun akan menghentikan unggahan — videomu tetap tersimpan sebagai draf di akun ini.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    return 'Kamu punya $count draf yang belum disimpan. Mengganti akun akan tetap menyimpan drafmu, tapi mungkin kamu ingin mempublikasikan atau meninjaunya dulu.';
  }

  @override
  String get settingsCancel => 'Batal';

  @override
  String get settingsSwitchAnyway => 'Tetap Ganti';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Sesi akun itu sudah habis. Masuk lagi ke sana berarti keluar dari akun yang kamu pakai sekarang.';

  @override
  String get settingsAppVersionLabel => 'Versi aplikasi';

  @override
  String get settingsAppLanguage => 'Bahasa Aplikasi';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (bawaan perangkat)';
  }

  @override
  String get settingsAppLanguageTitle => 'Bahasa Aplikasi';

  @override
  String get settingsAppLanguageDescription =>
      'Pilih bahasa untuk antarmuka aplikasi';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Pakai bahasa perangkat';

  @override
  String get settingsGeneralTitle => 'Pengaturan Umum';

  @override
  String get settingsContentSafetyTitle => 'Konten & Keamanan';

  @override
  String get settingsPrivacySubtitle =>
      'Pilih data penggunaan yang kamu bagikan';

  @override
  String get privacySettingsAnalyticsSection => 'Analitik';

  @override
  String get privacySettingsShareUsage => 'Bagikan data penggunaan';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Membantu kami melihat apa yang benar-benar dipakai orang. Kalau kamu matikan, data yang masih antre di perangkat ini dihapus. Laporan crash tetap dikirim supaya kami bisa memperbaiki bug.';

  @override
  String get privacySettingsSaveFailed =>
      'Kami tidak bisa menyimpannya. Data penggunaan tetap nonaktif untuk saat ini.';

  @override
  String get privacySettingsMessagesSection => 'Pesan';

  @override
  String get privacySettingsTypingIndicators => 'Indikator mengetik';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Lihat saat seseorang sedang mengetik untukmu. Setelah pembaruan memungkinkan Divine membagikannya, mereka juga akan melihat saat kamu mengetik.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Kami tidak bisa menyimpannya. Indikator mengetik tetap seperti semula.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrasi';

  @override
  String get generalSettingsSectionViewing => 'Menonton';

  @override
  String get generalSettingsSectionCreating => 'Membuat';

  @override
  String get generalSettingsSectionApp => 'Aplikasi';

  @override
  String get appearanceSettingsTitle => 'Tampilan';

  @override
  String get appearanceSettingsSubtitle =>
      'Pilih tampilan Divine di perangkat ini';

  @override
  String get appearanceSettingsSystem => 'Default sistem';

  @override
  String get appearanceSettingsLight => 'Terang';

  @override
  String get appearanceSettingsDark => 'Gelap';

  @override
  String get appearanceSettingsTextSize => 'Ukuran teks';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Mengikuti ukuran teks di perangkat kamu';

  @override
  String get appearanceSettingsTextSizeSmall => 'Kecil';

  @override
  String get appearanceSettingsTextSizeMedium => 'Sedang';

  @override
  String get appearanceSettingsTextSizeLarge => 'Besar';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Sangat besar';

  @override
  String get generalSettingsClosedCaptions => 'Teks Tertutup';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Tampilkan teks saat video menyertakannya';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Video persegi saja';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Pertahankan feed dalam format persegi klasik';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loop',
    );
    return '$compactCount $_temp0 sepanjang waktu';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount sepanjang waktu';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Tampilkan total loop';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Jumlah loop kreator di semua videonya';

  @override
  String get generalSettingsShowVideoLoops => 'Tampilkan loop video';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Berapa kali video yang kamu tonton telah berulang';

  @override
  String get generalSettingsShowPublishedDate => 'Tampilkan tanggal publikasi';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Kapan video yang kamu tonton dipublikasikan';

  @override
  String get contentPreferencesTitle => 'Preferensi Konten';

  @override
  String get contentPreferencesContentFilters => 'Filter Konten';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Atur filter peringatan konten';

  @override
  String get contentPreferencesContentLanguage => 'Bahasa Konten';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (bawaan perangkat)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tandai videomu dengan bahasa supaya penonton bisa memfilter konten.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Pakai bahasa perangkat (bawaan)';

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
      'Jadikan audioku bisa dipakai ulang';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Saat aktif, orang lain bisa memakai audio dari videomu';

  @override
  String get contentPreferencesMusicMode => 'Mode musik';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Melewati pembersihan derau yang meredam alat musik. Lebih bagus untuk musik, lebih kasar untuk suara.';

  @override
  String get contentPreferencesAccountLabels => 'Label Akun';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Beri label sendiri pada kontenmu';

  @override
  String get contentPreferencesAccountContentLabels => 'Label Konten Akun';

  @override
  String get contentPreferencesClearAll => 'Hapus Semua';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Pilih semua yang sesuai dengan akunmu';

  @override
  String get contentPreferencesDoneNoLabels => 'Selesai (Tanpa Label)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Selesai ($count dipilih)';
  }

  @override
  String get contentFiltersAdultContent => 'Konten dewasa';

  @override
  String get contentFiltersViolenceGore => 'KEKERASAN & SADIS';

  @override
  String get contentFiltersSubstances => 'Zat terlarang';

  @override
  String get contentFiltersOther => 'Lainnya';

  @override
  String get contentFiltersShow => 'Tampilkan';

  @override
  String get contentFiltersWarn => 'Peringatkan';

  @override
  String get contentFiltersFilterOut => 'Saring';

  @override
  String get contentFiltersShowDescription => 'Diputar seperti biasa';

  @override
  String get contentFiltersWarnDescription => 'Bertanya dulu';

  @override
  String get contentFiltersFilterOutDescription => 'Tidak pernah muncul';

  @override
  String get contentFiltersAgeGateTitle =>
      'Konfirmasi bahwa kamu berusia 18 tahun ke atas';

  @override
  String get contentFiltersAgeGateBody =>
      'Ini membuka filter yang bertanda gembok.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Buka $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'Akun ini tidak tersedia';

  @override
  String get profileInvalidId => 'ID profil tidak valid';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName di Divine';
  }

  @override
  String get profileShareFailed =>
      'Gagal membagikan profil. Silakan coba lagi.';

  @override
  String get profileShowLessForYou =>
      'Tampilkan lebih sedikit video akun ini di Untukmu';

  @override
  String get profileRestoreForYou =>
      'Tampilkan lagi akun ini seperti biasa di Untukmu';

  @override
  String get profileCopyPublicKey => 'Salin kunci publik (npub)';

  @override
  String get profileGetEmbedCode => 'Dapatkan kode sematan';

  @override
  String get profilePublicKeyCopied => 'Kunci publik disalin ke clipboard';

  @override
  String get profileEmbedCodeCopied => 'Kode sematan disalin ke clipboard';

  @override
  String get profileMoreTooltip => 'Lainnya';

  @override
  String get profileMoreSemanticLabel => 'Opsi lainnya';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Tutup avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Tutup pratinjau avatar';

  @override
  String get profileFollowingLabel => 'Mengikuti';

  @override
  String get profileFollowLabel => 'Ikuti';

  @override
  String get profileBlockedLabel => 'Diblokir';

  @override
  String get profileFollowersLabel => 'Pengikut';

  @override
  String get profileFollowingStatLabel => 'Mengikuti';

  @override
  String get profileVideosLabel => 'Video';

  @override
  String get profileCollabsLabel => 'Kolaborasi';

  @override
  String get profileLikedLabel => 'Disukai';

  @override
  String get profileRepostsLabel => 'Repost';

  @override
  String get profileListsLabel => 'Daftar';

  @override
  String get profileCommentsLabel => 'Komentar';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count undangan kolaborator masih perlu dikirim',
      one: '1 undangan kolaborator masih perlu dikirim',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Kami menyimpan undangannya dalam antrean. Coba kirim ulang di sini.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Untuk \"$title\". Coba kirim ulang di sini.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Coba lagi';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Mencoba lagi';

  @override
  String get profileSaveFailedTitle => 'Perubahan profilmu belum terkirim';

  @override
  String get profileSaveFailedDetail =>
      'Kami menyimpannya. Coba lagi untuk mengirimnya sekarang.';

  @override
  String get profileSaveRetryAction => 'Coba lagi';

  @override
  String get profileSaveRetryingAction => 'Mencoba lagi';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays tidak merespons, jadi kami tidak bisa mengecek apakah ada perubahan yang lebih baru di profilmu. Coba lagi, atau hapus relay itu.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Relay Divine tidak merespons, jadi kami tidak bisa mengecek apakah ada perubahan yang lebih baru di profilmu. Coba lagi sebentar lagi.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Kirim ulang undangan kolaborator sedang tidak tersedia saat ini.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count undangan kolaborator masih perlu dikirim.',
      one: '1 undangan kolaborator masih perlu dikirim.',
      zero: 'Undangan kolaborator terkirim.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolaborator tidak bisa menerima undangan.',
      one: '1 kolaborator tidak bisa menerima undangan.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count pengguna';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Blokir $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Saat kamu memblokir pengguna:';

  @override
  String get profileBlockBulletHidePosts =>
      'Postingan mereka tidak akan muncul di feed-mu.';

  @override
  String get profileBlockBulletCantView =>
      'Mereka tidak bisa melihat profilmu, mengikutimu, atau melihat postinganmu.';

  @override
  String get profileBlockBulletNoNotify =>
      'Mereka tidak akan diberi tahu tentang perubahan ini.';

  @override
  String get profileBlockBulletYouCanView =>
      'Kamu tetap bisa melihat profil mereka.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Blokir $displayName';
  }

  @override
  String get profileCancelButton => 'Batal';

  @override
  String get profileLearnMore => 'Pelajari Lebih Lanjut';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Buka blokir $displayName?';
  }

  @override
  String get profileUnblockExplanation =>
      'Saat kamu membuka blokir pengguna ini:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Postingan mereka akan muncul di feed-mu.';

  @override
  String get profileUnblockBulletCanView =>
      'Mereka bisa melihat profilmu, mengikutimu, dan melihat postinganmu.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Mereka tidak akan diberi tahu tentang perubahan ini.';

  @override
  String get profileLearnMoreAt => 'Pelajari lebih lanjut di ';

  @override
  String get profileUnblockButton => 'Buka Blokir';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Berhenti mengikuti $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Blokir $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Buka blokir $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Laporkan $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Berikan lencana';

  @override
  String get profileCardUnwatched => 'Video yang belum kamu tonton';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Berikan lencana ke $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Tambahkan $displayName ke daftar';
  }

  @override
  String get profileNoCollabsTitle => 'Belum Ada Kolaborasi';

  @override
  String get profileCollabsOwnEmpty =>
      'Video yang kamu kolaborasikan akan muncul di sini';

  @override
  String get profileCollabsOtherEmpty =>
      'Video yang mereka kolaborasikan akan muncul di sini';

  @override
  String get profileErrorLoadingCollabs => 'Gagal memuat video kolaborasi';

  @override
  String get profileNoSavedVideosTitle => 'Belum ada yang disimpan';

  @override
  String get profileSavedOwnEmpty =>
      'Bookmark video dari menu bagikan dan akan muncul di sini.';

  @override
  String get profileErrorLoadingSaved => 'Gagal memuat video tersimpan';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Tidak bisa membuka bookmark pribadimu, jadi mungkin ada yang hilang. Tarik ke bawah untuk mencoba lagi.';

  @override
  String get profileNoCommentsOwnTitle => 'Belum Ada Komentar';

  @override
  String get profileNoCommentsOtherTitle => 'Tidak Ada Komentar';

  @override
  String get profileCommentsOwnEmpty =>
      'Komentar dan balasanmu akan muncul di sini';

  @override
  String get profileCommentsOtherEmpty =>
      'Komentar dan balasan mereka akan muncul di sini';

  @override
  String get profileErrorLoadingComments => 'Gagal memuat komentar';

  @override
  String get profileVideoRepliesSection => 'Balasan Video';

  @override
  String get profileCommentsSection => 'Komentar';

  @override
  String get profileEditLabel => 'Ubah';

  @override
  String get profileLibraryLabel => 'Pustaka';

  @override
  String get profileNoLikedVideosTitle => 'Belum Ada Video yang Disukai';

  @override
  String get profileLikedOwnEmpty =>
      'Video yang kamu sukai akan muncul di sini';

  @override
  String get profileLikedOtherEmpty =>
      'Video yang mereka sukai akan muncul di sini';

  @override
  String get profileErrorLoadingLiked => 'Gagal memuat video yang disukai';

  @override
  String get profileNoRepostsTitle => 'Belum Ada Repost';

  @override
  String get profileRepostsOwnEmpty =>
      'Video yang kamu repost akan muncul di sini';

  @override
  String get profileRepostsOtherEmpty =>
      'Video yang mereka repost akan muncul di sini';

  @override
  String get profileErrorLoadingReposts => 'Gagal memuat video yang di-repost';

  @override
  String get profileNoVideosTitle => 'Belum Ada Video';

  @override
  String get profileVideoSearchLabel => 'Cari video';

  @override
  String get profileVideoSearchOwnTitle => 'Cari di videomu';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Cari di video $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Temukan video apa pun lewat judul, deskripsi, atau tagarnya.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Bagikan video pertamamu untuk melihatnya di sini';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Pengguna ini belum membagikan video apa pun';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Thumbnail video $number';
  }

  @override
  String get profileVideoPinnedValue => 'Disematkan';

  @override
  String get profilePinSuccess => 'Disematkan di bagian atas profilmu.';

  @override
  String get profileUnpinSuccess =>
      'Sematan dilepas. Kembali ke tempat biasanya.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Kamu bisa menyematkan hingga $count video. Lepas satu sematan untuk memberi ruang.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Tidak dapat menjangkau jaringan. Periksa koneksimu dan coba lagi.';

  @override
  String get profilePinFailed => 'Video itu gagal disematkan. Coba lagi.';

  @override
  String get profileUnpinFailed =>
      'Sematan video itu gagal dilepas. Coba lagi.';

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
  String get profileShowMore => 'Tampilkan lebih banyak';

  @override
  String get profileShowLess => 'Tampilkan lebih sedikit';

  @override
  String get dmMessageDisplayLimitReached =>
      'Sisa pesan ini tidak ditampilkan.';

  @override
  String get profileCompleteYourProfile => 'Lengkapi Profilmu';

  @override
  String get profileCompleteSubtitle =>
      'Tambahkan nama, bio, dan foto untuk memulai';

  @override
  String get profilePleaseTryAgain => 'Silakan coba lagi';

  @override
  String get profileSecureYourAccount => 'Amankan Akunmu';

  @override
  String get profileSecureSubtitle =>
      'Tambahkan email & kata sandi untuk memulihkan akunmu di perangkat mana pun';

  @override
  String get profileRetryButton => 'Coba Lagi';

  @override
  String get profileSessionExpired => 'Sesi Kedaluwarsa';

  @override
  String get profileSignInToRestore =>
      'Masuk lagi untuk memulihkan akses penuh';

  @override
  String get profileSignInButton => 'Masuk';

  @override
  String get profileMaybeLaterLabel => 'Nanti Saja';

  @override
  String get profileSecurePrimaryButton => 'Tambah Email & Kata Sandi';

  @override
  String get profileCompletePrimaryButton => 'Perbarui Profilmu';

  @override
  String get profileLoopsLabel => 'Loop';

  @override
  String get profileLikesLabel => 'Suka';

  @override
  String get profileMyLibraryLabel => 'Pustakaku';

  @override
  String get profileMessageLabel => 'Pesan';

  @override
  String get profileShareLabel => 'Bagikan profil';

  @override
  String get profileDeletedAccountName => 'Akun dihapus';

  @override
  String get inboxActionReportVanishedAccount => 'Laporkan akun ini';

  @override
  String get inboxActionBlockVanishedAccount => 'Blokir akun ini';

  @override
  String get inboxActionUnblockVanishedAccount => 'Buka blokir akun ini';

  @override
  String get inboxBlockedVanishedAccount => 'Akun ini diblokir';

  @override
  String get inboxUnblockedVanishedAccount => 'Blokir akun ini dibuka';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Ini menghapus percakapan dari kotak masukmu. Jika dia mengirim pesan lagi, percakapan baru dimulai.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Akun ini telah dihapus';

  @override
  String get profileUserFallback => 'pengguna';

  @override
  String get profileLinkCopied => 'Tautan profil disalin';

  @override
  String get profileSetupEditProfileTitle => 'Ubah Profil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Siapkan profilmu sebelum menambahkan alamat NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Buat profil';

  @override
  String get profileSetupBackLabel => 'Kembali';

  @override
  String get profileSetupAboutNostr => 'Tentang Nostr';

  @override
  String get profileSetupProfilePublished => 'Profil berhasil dipublikasikan!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Simpan perubahan?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Simpan hasil editanmu sebelum keluar, atau buang saja dan lanjut.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Simpan perubahan';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Buang perubahan';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Lanjut mengedit';

  @override
  String get profileSetupCreateNewProfile => 'Buat profil baru?';

  @override
  String get profileSetupNoExistingProfile =>
      'Kami tidak menemukan profil yang ada di relay-mu. Mempublikasikan akan membuat profil baru. Lanjutkan?';

  @override
  String get profileSetupPublishButton => 'Publikasikan';

  @override
  String get profileSetupUsernameTaken =>
      'Username baru saja diambil. Pilih yang lain.';

  @override
  String get profileSetupClaimFailed =>
      'Gagal mengklaim username. Silakan coba lagi.';

  @override
  String get profileSetupPublishFailed =>
      'Gagal mempublikasikan profil. Silakan coba lagi.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Tidak dapat menjangkau jaringan. Periksa koneksimu dan coba lagi.';

  @override
  String get profileSetupDisplayNameLabel => 'Nama Tampilan';

  @override
  String get profileSetupDisplayNameRequired =>
      'Silakan masukkan nama tampilan';

  @override
  String get profileSetupBioLabel => 'Bio (Opsional)';

  @override
  String get profileSetupWebsiteLabel => 'Situs web (opsional)';

  @override
  String get profileSetupPublicKeyLabel => 'Kunci publik (npub)';

  @override
  String get profileSetupUsernameLabel => 'Username (Opsional)';

  @override
  String get profileSetupUsernameHelper =>
      'Pakai huruf (a-z), angka, dan tanda hubung saja: ini akan jadi alamat webmu, namamu.divine.video. Spasi dan simbol boleh dipakai di Nama Tampilan.';

  @override
  String get profileSetupSaveButton => 'Simpan';

  @override
  String get profileSetupSavingButton => 'Menyimpan...';

  @override
  String get profileSetupImageUrlTitle => 'Tambah URL gambar';

  @override
  String get profileSetupImageSelectionFailed =>
      'Pemilihan gambar gagal. Silakan tempel URL gambar di bawah.';

  @override
  String get profileSetupImagesTypeGroup => 'gambar';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Akses kamera mati. Nyalakan di Pengaturan untuk mengambil foto.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Akses kamera tidak diizinkan di perangkat ini.';

  @override
  String get cameraPickErrorBusy =>
      'Pemilih sudah terbuka. Tutup lalu coba lagi.';

  @override
  String get cameraPickErrorGeneric => 'Gagal membuka kamera. Coba lagi.';

  @override
  String get profileSetupGotItButton => 'Mengerti';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Gagal mengunggah gambar. Coba lagi nanti.';

  @override
  String get profileSetupUploadNetworkError =>
      'Kesalahan jaringan: Silakan cek koneksi internetmu dan coba lagi.';

  @override
  String get profileSetupUploadAuthError =>
      'Kesalahan autentikasi: Silakan keluar dan masuk kembali.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'File terlalu besar: Pilih gambar yang lebih kecil (maks 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Gagal mengunggah gambar. Server kami sedang tidak tersedia untuk sementara. Coba lagi sebentar lagi.';

  @override
  String get profileSetupBannerClearButton => 'Hapus banner';

  @override
  String get profileSetupBannerChangeColor => 'Warna banner';

  @override
  String get profileSetupChangeBannerTitle => 'Ubah banner';

  @override
  String get profileSetupBannerColorPickerTitle => 'Ubah warna banner';

  @override
  String get profileSetupBannerColorCustom => 'Kustom';

  @override
  String get profileSetupBannerColorNone => 'Tanpa warna';

  @override
  String get profileSetupBannerColorLime => 'Hijau limau';

  @override
  String get profileSetupBannerColorYellow => 'Kuning';

  @override
  String get profileSetupBannerColorViolet => 'Violet';

  @override
  String get profileSetupBannerColorPink => 'Merah muda';

  @override
  String get profileSetupBannerColorOrange => 'Oranye';

  @override
  String get profileSetupBannerColorPurple => 'Ungu';

  @override
  String get profileSetupAvatarClearButton => 'Hapus foto';

  @override
  String get profileSetupImageTakePhoto => 'Ambil foto';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Unggah dari galeri';

  @override
  String get profileSetupImagePasteLink => 'Tempel tautan gambar';

  @override
  String get profileSetupEditAvatarLabel => 'Edit foto profil';

  @override
  String get profileSetupEditBannerLabel => 'Edit banner';

  @override
  String get profileSetupUsernameChecking => 'Mengecek ketersediaan...';

  @override
  String get profileSetupUsernameAvailable => 'Username tersedia!';

  @override
  String get profileSetupUsernameTakenIndicator => 'Username sudah diambil';

  @override
  String get profileSetupUsernameReserved => 'Username sudah dipesan';

  @override
  String get profileSetupContactSupport => 'Hubungi dukungan';

  @override
  String get profileSetupCheckAgain => 'Cek ulang';

  @override
  String get profileSetupUsernameBurned => 'Username ini tidak tersedia lagi';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Hanya huruf (a-z), angka, dan tanda hubung yang diperbolehkan';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Nama pengguna tidak boleh diawali atau diakhiri tanda hubung';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Username harus 3-63 karakter';

  @override
  String get profileSetupUsernameNetworkError =>
      'Tidak bisa mengecek ketersediaan. Silakan coba lagi.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Format username tidak valid';

  @override
  String get profileSetupUsernameCheckFailed => 'Gagal mengecek ketersediaan';

  @override
  String get profileSetupUsernameReservedTitle => 'Username dipesan';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Nama $username sudah dipesan. Beri tahu kami kenapa itu seharusnya jadi milikmu.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'contoh: Ini nama merekku, nama panggungku, dll.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Sudah menghubungi dukungan? Ketuk \"Cek ulang\" untuk melihat apakah sudah dirilis untukmu.';

  @override
  String get profileSetupSupportRequestSent =>
      'Permintaan dukungan terkirim! Kami akan segera menghubungi.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Tidak bisa membuka email. Kirim ke: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Kirim permintaan';

  @override
  String get profileSetupUseOwnNip05 => 'Pakai alamat NIP-05 milikmu sendiri';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Nama seperti kamu@domainmu.com yang mengarah ke akun Nostr-mu. Tidak punya domain sendiri? Lewati saja: username divine.video-mu sudah cukup.';

  @override
  String get profileSetupNip05AddressLabel => 'Alamat NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Format NIP-05 tidak valid (contoh: nama@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Pakai kolom username di atas untuk divine.video';

  @override
  String get nostrSettingsNip05Address => 'Alamat NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Pakai nama pengguna divine.video kamu, atau arahkan handle kamu ke alamat NIP-05 di domain yang kamu kelola.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Simpan NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 tersimpan';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'NIP-05 gagal disimpan. Coba lagi.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Pakai NIP-05 milikmu sendiri?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 menghubungkan nama seperti kamu@domainmu.com dengan identitas Nostr kamu. Kamu harus mengelola domainnya dan menaruh berkas verifikasi di jalur yang benar. Kalau salah, orang tidak bisa menemukanmu dan handle terverifikasimu hilang. Lanjutkan hanya kalau kamu sudah menyiapkannya.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Lanjut';

  @override
  String get profileSetupNip05ConfirmCancel => 'Batal';

  @override
  String get profileSetupProfilePicturePreview => 'Pratinjau foto profil';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine dibangun di atas Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' protokol terbuka yang tahan sensor, yang memungkinkan orang berkomunikasi online tanpa bergantung pada satu perusahaan atau platform. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Saat kamu mendaftar di Divine, kamu mendapat identitas Nostr baru.';

  @override
  String get nostrInfoOwnership =>
      'Nostr memungkinkan kamu memiliki konten, identitas, dan grafik sosialmu, yang bisa kamu pakai di banyak aplikasi. Hasilnya adalah lebih banyak pilihan, lebih sedikit kunci platform, dan internet sosial yang lebih sehat dan tangguh.';

  @override
  String get nostrInfoLingo => 'Istilah Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Alamat publik Nostr-mu. Aman untuk dibagikan dan memungkinkan orang lain menemukan, mengikuti, atau mengirim pesan kepadamu di berbagai aplikasi Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Kunci pribadi dan bukti kepemilikanmu. Ini memberi kendali penuh atas identitas Nostr-mu, jadi ';

  @override
  String get nostrInfoNsecWarning => 'selalu jaga kerahasiaannya!';

  @override
  String get nostrInfoUsernameLabel => 'Username Nostr (alamat NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Nama yang mudah dibaca (seperti @name.divine.video) yang terhubung ke npub-mu. Ini memudahkan identitas Nostr-mu dikenali dan diverifikasi, mirip alamat email.';

  @override
  String get nostrInfoLearnMoreAt => 'Pelajari lebih lanjut di ';

  @override
  String get nostrInfoGotIt => 'Mengerti!';

  @override
  String get videoGridRefreshLabel => 'Mencari video lainnya';

  @override
  String get videoGridOptionsTitle => 'Opsi Video';

  @override
  String get videoGridEditVideo => 'Ubah Video';

  @override
  String get videoGridPinVideo => 'Sematkan Video';

  @override
  String get videoGridUnpinVideo => 'Lepas Sematan';

  @override
  String get videoGridDeleteVideo => 'Hapus Video';

  @override
  String get videoGridDeletingContent => 'Menghapus konten...';

  @override
  String get exploreTabFeatured => 'Unggulan';

  @override
  String get exploreTabClassics => 'Klasik';

  @override
  String get exploreTabLatest => 'Terbaru';

  @override
  String get exploreTabNew => 'Baru';

  @override
  String get exploreTabNewDiviners => 'Diviners Baru';

  @override
  String get exploreTabPopular => 'Populer';

  @override
  String get exploreTabCategories => 'Kategori';

  @override
  String get exploreTabForYou => 'Untukmu';

  @override
  String get exploreTabLists => 'Daftar';

  @override
  String get exploreTabIntegratedApps => 'Aplikasi Terintegrasi';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Disponsori oleh $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, disponsori';
  }

  @override
  String get featuredTabEmpty => 'Belum ada apa-apa di sini. Cek lagi nanti.';

  @override
  String get featuredTabLoadFailed => 'Koleksi ini gagal dimuat.';

  @override
  String get featuredTabRetry => 'Coba lagi';

  @override
  String get exploreNoVideosAvailable => 'Tidak ada video tersedia';

  @override
  String get exploreErrorLoadingLists =>
      'Gagal memuat daftar. Silakan coba lagi.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video baru',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Putar video';

  @override
  String get videoPlayerMute => 'Bisukan video';

  @override
  String get videoPlayerUnmute => 'Aktifkan suara video';

  @override
  String get videoPlayerTapHint =>
      'Ketuk untuk memutar atau menjeda. Ketuk dua kali untuk menyukai.';

  @override
  String get videoSettingsMenuOpen => 'Buka pengaturan pemutaran';

  @override
  String get videoSettingsMenuClose => 'Tutup pengaturan pemutaran';

  @override
  String get videoSettingsCaptionsEnable => 'Aktifkan teks';

  @override
  String get videoSettingsCaptionsDisable => 'Nonaktifkan teks';

  @override
  String get videoSettingsAutoAdvanceOn => 'Lanjut otomatis aktif';

  @override
  String get videoSettingsAutoAdvanceOff => 'Lanjut otomatis nonaktif';

  @override
  String get videoSettingsCaptionsOn => 'Teks aktif';

  @override
  String get videoSettingsCaptionsOff => 'Teks nonaktif';

  @override
  String get videoSettingsReactionsOn => 'Reaksi aktif';

  @override
  String get videoSettingsReactionsOff => 'Reaksi nonaktif';

  @override
  String get videoSettingsReactionsEnable => 'Tampilkan reaksi';

  @override
  String get videoSettingsReactionsDisable => 'Sembunyikan reaksi';

  @override
  String get feedReactionDismiss => 'Sembunyikan reaksi ini';

  @override
  String get feedReactionOpenComment => 'Buka di komentar';

  @override
  String get contentWarningLabel => 'Peringatan Konten';

  @override
  String get contentWarningNudity => 'Ketelanjangan';

  @override
  String get contentWarningSexualContent => 'Konten Seksual';

  @override
  String get contentWarningPornography => 'Pornografi';

  @override
  String get contentWarningGraphicMedia => 'Media Grafis';

  @override
  String get contentWarningViolence => 'Kekerasan';

  @override
  String get contentWarningSelfHarm => 'Menyakiti Diri';

  @override
  String get contentWarningDrugUse => 'Penggunaan Narkoba';

  @override
  String get contentWarningAlcohol => 'Alkohol';

  @override
  String get contentWarningTobacco => 'Tembakau';

  @override
  String get contentWarningGambling => 'Judi';

  @override
  String get contentWarningProfanity => 'Kata Kasar';

  @override
  String get contentWarningFlashingLights => 'Lampu Berkedip';

  @override
  String get contentWarningAiGenerated => 'Dihasilkan AI';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Konten Sensitif';

  @override
  String get contentWarningDescNudity =>
      'Mengandung ketelanjangan atau ketelanjangan sebagian';

  @override
  String get contentWarningDescSexual => 'Mengandung konten seksual';

  @override
  String get contentWarningDescPorn => 'Mengandung konten pornografi eksplisit';

  @override
  String get contentWarningDescGraphicMedia =>
      'Mengandung gambar grafis atau mengganggu';

  @override
  String get contentWarningDescViolence => 'Mengandung konten kekerasan';

  @override
  String get contentWarningDescSelfHarm =>
      'Mengandung referensi tentang menyakiti diri';

  @override
  String get contentWarningDescDrugs => 'Mengandung konten terkait narkoba';

  @override
  String get contentWarningDescAlcohol => 'Mengandung konten terkait alkohol';

  @override
  String get contentWarningDescTobacco => 'Mengandung konten terkait tembakau';

  @override
  String get contentWarningDescGambling => 'Mengandung konten terkait judi';

  @override
  String get contentWarningDescProfanity => 'Mengandung bahasa kasar';

  @override
  String get contentWarningDescFlashingLights =>
      'Mengandung lampu berkedip (peringatan fotosensitivitas)';

  @override
  String get contentWarningDescAiGenerated => 'Konten ini dihasilkan oleh AI';

  @override
  String get contentWarningDescSpoiler => 'Mengandung spoiler';

  @override
  String get contentWarningDescContentWarning =>
      'Kreator menandai ini sebagai sensitif';

  @override
  String get contentWarningDescDefault => 'Kreator menandai konten ini';

  @override
  String get contentWarningDetailsTitle => 'Peringatan Konten';

  @override
  String get contentWarningDetailsSubtitle => 'Kreator menerapkan label ini:';

  @override
  String get contentWarningManageFilters => 'Atur filter konten';

  @override
  String get contentWarningViewAnyway => 'Tetap Lihat';

  @override
  String get contentWarningReportContentTooltip => 'Laporkan Konten';

  @override
  String get contentWarningBlockUserTooltip => 'Blokir Pengguna';

  @override
  String get contentWarningBlockedTitle => 'Konten Diblokir';

  @override
  String get contentWarningBlockedPolicy =>
      'Konten ini diblokir karena melanggar kebijakan.';

  @override
  String get contentWarningNoticeTitle => 'Pemberitahuan Konten';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Konten Berpotensi Berbahaya';

  @override
  String get contentWarningView => 'Lihat';

  @override
  String get contentWarningReportAction => 'Laporkan';

  @override
  String get contentWarningHideAllLikeThis =>
      'Sembunyikan semua konten seperti ini';

  @override
  String get contentWarningNoFilterYet =>
      'Belum ada filter tersimpan untuk peringatan ini.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Kami akan menyembunyikan postingan seperti ini mulai sekarang.';

  @override
  String get communitySuggestTitle => 'Bantu klasifikasikan ini';

  @override
  String get communitySuggestSubtitle =>
      'Ada peringatan konten yang kurang? Saranmu bersifat publik, bertanda tangan, dan tidak bisa ditarik kembali.';

  @override
  String get communitySuggestSubmit => 'Sarankan';

  @override
  String get communitySuggestSuccess => 'Terima kasih. Saranmu terkirim.';

  @override
  String get communitySuggestFailure =>
      'Tidak bisa mengirim saranmu. Coba lagi.';

  @override
  String get communitySuggestAlready => 'Kamu sudah menyarankan ini';

  @override
  String get videoErrorNotFound => 'Video tidak ditemukan';

  @override
  String get videoErrorPlayback => 'Kesalahan pemutaran video';

  @override
  String get videoErrorAgeRestricted => 'Konten dengan pembatasan usia';

  @override
  String get videoErrorUnavailable => 'Video tidak tersedia';

  @override
  String get videoErrorUnavailableBody => 'Video ini belum tersedia saat ini.';

  @override
  String get videoErrorRetry => 'Coba Lagi';

  @override
  String get videoErrorContentRestricted => 'Konten dibatasi';

  @override
  String get videoErrorContentRestrictedBody =>
      'Video ini dihapus karena melanggar aturan konten kami.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Verifikasi usiamu untuk melihat video ini.';

  @override
  String get videoErrorSkip => 'Lewati';

  @override
  String get videoErrorVerifyAgeButton => 'Verifikasi usia';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Tidak dapat memverifikasi usia kamu. Silakan coba lagi.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Kami tidak dapat memulai video ini. Silakan coba lagi.';

  @override
  String get videoErrorAdultContentLocked =>
      'Video ini hanya tersedia untuk orang dewasa.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Waktu verifikasi habis. Periksa koneksi kamu atau coba lagi sebentar lagi.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Konten dewasa sedang dimatikan';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Aktifkan di Filter Konten kamu untuk menonton video ini.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Buka Filter Konten';

  @override
  String get videoDetailLoadError => 'Gagal memuat video';

  @override
  String get videoDetailLoadErrorBody =>
      'Ada yang meleset di jalan. Coba lagi, ya.';

  @override
  String get videoDetailNotFoundBody =>
      'Mungkin sudah dihapus, di luar jangkauan, atau disembunyikan sama pengaturanmu.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Data lokalmu rusak';

  @override
  String get databaseCorruptionBody =>
      'Tutup Divine lalu buka lagi — kami perbaiki otomatis. Kami simpan draf dan klipmu semampu kami, sisanya dimuat ulang.';

  @override
  String get databaseCorruptionCloseButton => 'Tutup Divine';

  @override
  String get videoDetailContextTitle => 'Video yang dibagikan';

  @override
  String get videoDetailCloseSemanticLabel => 'Tutup pemutar video';

  @override
  String get videoFollowButtonFollow => 'Ikuti';

  @override
  String get audioAttributionOriginalSound => 'Suara asli';

  @override
  String get audioAttributionUnavailableSound => 'Suara tidak tersedia';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'dengan @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'dengan @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolaborator',
    );
    return '$_temp0. Ketuk untuk melihat profil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Menunggu';

  @override
  String get videoCollaboratorPendingSemanticLabel =>
      'Kolaborator yang menunggu';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending menunggu)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Ketuk untuk melihat profil.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Ketuk untuk melihat video dengan hashtag ini.';
  }

  @override
  String get listAttributionFallback => 'Daftar';

  @override
  String get shareVideoLabel => 'Bagikan video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Tidak dapat mengirim ke $recipientName';
  }

  @override
  String get shareFailedToSend => 'Gagal mengirim video';

  @override
  String get shareAddedToBookmarks => 'Ditambahkan ke bookmark';

  @override
  String get shareRemovedFromBookmarks => 'Dihapus dari bookmark';

  @override
  String get shareFailedToAddBookmark => 'Gagal menambahkan bookmark';

  @override
  String get shareFailedToRemoveBookmark => 'Gagal menghapus bookmark';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Tidak bisa membuka bookmark pribadimu, jadi tidak ada yang berubah. Coba lagi sebentar lagi.';

  @override
  String get shareActionFailed => 'Aksi gagal';

  @override
  String get shareWithTitle => 'Bagikan dengan';

  @override
  String get shareFindPeople => 'Cari orang';

  @override
  String get shareFindPeopleMultiline => 'Cari\norang';

  @override
  String get shareDeliveryFailed => 'Belum bisa dikirim';

  @override
  String shareDeliveryHeld(String name) {
    return 'Akan dikirim saat $name dapat dihubungi';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Terkirim';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name dipilih';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Kirim ke $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Ketuk untuk mengirim. Tekan lama untuk menambahkan pesan.';

  @override
  String get shareMessageHint => 'Tambahkan pesan opsional...';

  @override
  String get videoActionUnlike => 'Batalkan suka video';

  @override
  String get videoActionLike => 'Suka video';

  @override
  String get videoActionAutoLabel => 'Otomatis';

  @override
  String get videoActionLikeLabel => 'Suka';

  @override
  String get videoActionRepostLabel => 'Repost';

  @override
  String get videoActionShareLabel => 'Bagikan';

  @override
  String get videoActionReportLabel => 'Laporkan';

  @override
  String get videoActionReport => 'Laporkan video';

  @override
  String get videoActionSave => 'Simpan video';

  @override
  String get videoActionEdit => 'Edit video';

  @override
  String get videoActionAboutLabel => 'Tentang';

  @override
  String get videoActionEnableAutoAdvance => 'Aktifkan lanjut otomatis';

  @override
  String get videoActionDisableAutoAdvance => 'Nonaktifkan lanjut otomatis';

  @override
  String get videoActionRemoveRepost => 'Hapus repost';

  @override
  String get videoActionRepost => 'Repost video';

  @override
  String get videoActionViewComments => 'Lihat komentar';

  @override
  String get videoActionMoreOptions => 'Opsi lainnya';

  @override
  String get videoEngagementLikersTitle => 'Disukai oleh';

  @override
  String get videoEngagementRepostersTitle => 'Direpost oleh';

  @override
  String get videoEngagementLikersEmpty => 'Belum ada suka';

  @override
  String get videoEngagementRepostersEmpty => 'Belum ada repost';

  @override
  String get videoEngagementLoadFailed => 'Tidak dapat memuat daftar';

  @override
  String get videoEngagementListIncomplete => 'Tidak dapat memuat semuanya';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Buka detail video';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Buka detail video';

  @override
  String get videoOverlayCommentBarHint => 'Tambahkan komentar...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Tambahkan komentar';

  @override
  String get videoOverlayCommentBarSendLabel => 'Kirim komentar';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Komentar terkirim';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Tidak bisa mengirim komentar';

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
  String get metadataBadgeNotDivine => 'Bukan Divine';

  @override
  String get metadataBadgeHumanMade => 'Buatan Manusia';

  @override
  String get metadataSoundsLabel => 'Suara';

  @override
  String get metadataLinksLabel => 'Tautan';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Stiker tautan, membuka $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Stiker playlist, membuka $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Stiker tantangan, membuka $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Stiker sebutan, membuka profil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Stiker tagar, membuka #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Stiker suara, membuka suaranya';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Stiker lokasi, membuka $place di peta';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Stiker hitung mundur, memasang pengingat';

  @override
  String get videoStickerReplySemanticLabel =>
      'Stiker balasan, membuka apa yang dibalas video ini';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Stiker kru, menampilkan siapa saja yang ada di video ini';

  @override
  String get videoStickerCrewSheetTitle => 'Di video ini';

  @override
  String get videoStickerCrewSheetEmpty =>
      'Tidak ada yang bisa ditampilkan di sini.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hari',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Pengingat dipasang. Kami kabari saat waktunya tiba.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Pengingat dihapus.';

  @override
  String get videoStickerCountdownOver => 'Hitung mundur ini sudah selesai.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Nyalakan notifikasi untuk Divine agar dapat pengingatnya.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Sudah waktunya! Hitung mundur yang kamu simpan baru saja selesai.';

  @override
  String get videoStickerRsvpButton => 'Aku ikut';

  @override
  String get videoStickerRsvpGoingButton => 'Kamu ikut';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orang ikut',
      one: '$count orang ikut',
      zero: 'Belum ada yang ikut',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count orang ikut';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Aku ikut: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Masuk dulu untuk bilang kamu ikut.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Ikut acara tidak tersedia untuk akunmu.';

  @override
  String get videoStickerRsvpFailed => 'Tidak terkirim. Coba lagi.';

  @override
  String get videoStickerRsvpJoined =>
      'Kamu ikut! Kami ingatkan saat acaranya mulai.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Sudah mulai. Kamu bilang mau ikut.';

  @override
  String get videoStickerQuizRightAnswer => 'Jawaban benar';

  @override
  String get videoStickerQuizWrongAnswer => 'Jawaban salah';

  @override
  String get videoStickerPollSignInToVote => 'Masuk untuk memilih.';

  @override
  String get videoStickerPollNotReady =>
      'Masih menyambungkan. Coba lagi sebentar lagi.';

  @override
  String get videoStickerPollVoteFailed => 'Suaramu tidak terkirim. Coba lagi.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Suara bersifat publik. Siapa pun bisa melihat pilihanmu.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suara',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Ketuk untuk menjawab';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Jawab: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Giliranmu';

  @override
  String get videoStickerAddYoursWatchSeries => 'Tonton serinya';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Tonton serinya: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep $episode dari $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Seri $seriesName, episode $episode dari $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ep $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Episode $episode';
  }

  @override
  String get seriesStripLabel => 'Episode';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episode $episode, sudah ditonton';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episode $episode, sedang diputar';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episode $episode, belum ditonton';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episode $episode, baru';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episode $episode, tidak tersedia';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episode',
      one: '$formatted episode',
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
  String get seriesSheetSeriesPage => 'Halaman seri';

  @override
  String get seriesSheetPlaying => 'Sedang diputar';

  @override
  String get seriesSheetNew => 'Baru';

  @override
  String get seriesStripShowAllEpisodes => 'Tampilkan semua episode';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Langsung mulai di Ep $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Mulai dari Ep $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Dapatkan notifikasi saat episode $episode rilis';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Kami akan kabari kamu saat episode baru rilis.';

  @override
  String get seriesShelfTitle => 'Seri';

  @override
  String get seriesShelfSeeAll => 'Lihat semua';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Sampai Ep $episode dari $total';
  }

  @override
  String get seriesShelfEmpty => 'Belum ada seri';

  @override
  String get exploreTabSeries => 'Seri';

  @override
  String get seriesDiscoveryEmptyTitle => 'Belum ada seri';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Saat kreator mulai mengunggah episode, serinya muncul di sini.';

  @override
  String get seriesDiscoveryErrorTitle => 'Seri gagal dimuat';

  @override
  String get seriesDiscoveryErrorBody => 'Periksa koneksimu dan coba lagi.';

  @override
  String get seriesDiscoveryRetry => 'Coba lagi';

  @override
  String get seriesDiscoveryLoadingLabel => 'Memuat seri';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episode $episode, berikutnya';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Seri kamu gagal dibuat. Periksa koneksimu dan coba lagi.';

  @override
  String get videoSeriesPartTooShort =>
      'Sebelum memposting, pastikan setiap episode berdurasi minimal setengah detik.';

  @override
  String get videoSeriesScheduled =>
      'Seri 60s langsung tayang, jadi tidak bisa punya waktu posting. Ubah waktu posting ke “Sekarang”.';

  @override
  String get videoMetadataSeriesLabel => 'Seri';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Pilih seri';

  @override
  String get videoMetadataSeriesNone => 'Tidak ada';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · diposting sebagai Ep $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Seri tanpa judul';

  @override
  String get videoSeriesPickerTitle => 'Tambahkan ke seri';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episode',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'video ini jadi Ep $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'akan jadi Ep $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Tanpa seri';

  @override
  String get seriesAddEpisodesAction => 'Tambah episode';

  @override
  String get seriesAddEpisodesHint =>
      'Ketuk video sesuai urutan putar yang kamu mau.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tambah $count episode',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episode ditambahkan',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video gagal ditambahkan. Coba lagi.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Tidak ada video lain untuk ditambahkan';

  @override
  String get seriesCreateNext => 'Berikutnya';

  @override
  String get seriesCreateSkip => 'Lewati';

  @override
  String get seriesCreateEmptyTitle => 'Tambah episode nanti?';

  @override
  String get seriesCreateEmptyBody =>
      'Seri kosong tidak muncul di Jelajahi atau profil publikmu. Siapa pun yang memiliki tautannya bisa membukanya.';

  @override
  String get seriesManageEpisodesTitle => 'Kelola episode';

  @override
  String get seriesManageEpisodesEmpty => 'Tidak ada episode tersisa';

  @override
  String get seriesManageEpisodesSuccess => 'Episode diperbarui';

  @override
  String get seriesManageEpisodesFailure =>
      'Tidak bisa menyimpan perubahanmu. Coba lagi.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Diposting pada $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Keluarkan episode $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Keluarkan episode $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Episode ini keluar dari seri saat kamu menyimpan. Videonya tidak akan dihapus.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Keluarkan';

  @override
  String get seriesMoveEpisodesTitle => 'Pindahkan ke seri ini?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count video adalah episode di seri lain. Video akan dikeluarkan dari seri itu.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Pindahkan';

  @override
  String get videoSeriesNewSeries => 'Seri baru';

  @override
  String get videoSeriesNameLabel => 'Nama seri';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Tag episode';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Episode baru dimulai dengan tag ini. Kamu tetap bisa mengubahnya di setiap postingan.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orang ikut',
      one: '$count orang ikut',
      zero: 'Jadilah yang pertama',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count orang ikut';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel =>
      'Lihat siapa saja yang ikut';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Giliranmu: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count balasan',
      one: '$count balasan',
      zero: 'Belum ada balasan',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count balasan';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tonton $count balasan video',
      one: 'Tonton $count balasan video',
      zero: 'Balasan video, belum ada',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Tonton $count balasan video';
  }

  @override
  String get videoStickerQuestionSignIn => 'Masuk untuk menjawab.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Menjawab pertanyaan tidak tersedia untuk akunmu.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Jawab';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Jawabanmu';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Hanya $name yang melihat jawabanmu. Mereka mungkin membagikannya di video, tanpa namamu.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Kirim';

  @override
  String get videoStickerQuestionAnswerSent => 'Jawaban terkirim.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Jawaban itu terlalu panjang untuk dikirim.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Jawabanmu tidak terkirim. Coba lagi.';

  @override
  String get videoStickerAddYoursSignIn => 'Masuk untuk ikutan.';

  @override
  String get videoStickerRepliesManageTitle => 'Balasan video';

  @override
  String get videoStickerRepliesEmpty => 'Belum ada balasan video.';

  @override
  String get videoStickerRepliesLoadFailed => 'Balasan gagal dimuat.';

  @override
  String get videoStickerRepliesRetry => 'Coba lagi';

  @override
  String get videoStickerRepliesPin => 'Sematkan';

  @override
  String get videoStickerRepliesUnpin => 'Lepas sematan';

  @override
  String get videoStickerRepliesHide => 'Sembunyikan';

  @override
  String get videoStickerRepliesShow => 'Tampilkan';

  @override
  String get videoStickerRepliesPinned => 'Disematkan';

  @override
  String get videoStickerRepliesHidden => 'Disembunyikan';

  @override
  String get videoStickerRepliesSaveFailed => 'Gagal menyimpan. Coba lagi.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Tonton balasan dari $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Tautan ini terbuka di luar Divine. Periksa alamatnya sebelum kamu lanjut.';

  @override
  String get metadataOriginalSound => 'Suara asli';

  @override
  String get metadataVerificationLabel => 'Verifikasi';

  @override
  String get metadataDeviceAttestation => 'Atestasi perangkat';

  @override
  String get metadataPgpSignature => 'Tanda tangan PGP';

  @override
  String get metadataC2paCredentials => 'Kredensial Konten C2PA';

  @override
  String get metadataProofManifest => 'Manifes bukti';

  @override
  String get metadataVerificationInfoTooltip => 'Apa arti pemeriksaan ini?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Apa arti pemeriksaan ini';

  @override
  String get metadataVerificationInfoIntro =>
      'Tanda centang berarti bagian bukti itu lolos pemeriksaan.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Atestasi perangkat yang valid dapat menunjukkan bahwa berkas ini ditangani oleh aplikasi Divine yang asli. Itu tidak menunjukkan bagaimana rekamannya diambil.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Tanda tangan PGP yang valid membantu memastikan video yang sudah jadi tidak berubah sejak ditandatangani.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Catatan asal-usul berstandar industri yang ikut di dalam berkas — sehingga aplikasi selain Divine juga bisa memeriksanya.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Catatan ProofMode yang dipublikasikan bersama video: sidik jari berkas dan bukti-bukti yang menyertainya.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Jika tanda centang tidak ada, kami belum bisa mengonfirmasi bagian itu. Bukan berarti videonya palsu.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Pelajari selengkapnya di $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: lolos';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: belum terkonfirmasi';
  }

  @override
  String get metadataCreatorLabel => 'Kreator';

  @override
  String get metadataCollaboratorsLabel => 'Kolaborator';

  @override
  String get metadataInspiredByLabel => 'Terinspirasi oleh';

  @override
  String get metadataRepostedByLabel => 'Di-repost oleh';

  @override
  String get metadataInListsLabel => 'Dalam daftar';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count lainnya',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Lihat semua';

  @override
  String get videoListsTitle => 'Daftar berisi video ini';

  @override
  String get videoListsEmpty => 'Tidak ada daftar publik';

  @override
  String get videoListsIncomplete =>
      'Menampilkan daftar yang terakhir diperbarui.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count lainnya';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Loop';
  }

  @override
  String get metadataLikesLabel => 'Suka';

  @override
  String get metadataCommentsLabel => 'Komentar';

  @override
  String get metadataRepostsLabel => 'Repost';

  @override
  String get metadataVineStatsLabel => 'Di Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loop · $likes suka · $comments komentar · $reposts repost';
  }

  @override
  String get metadataDivineStatsLabel => 'Di Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views tayangan · $likes suka · $comments komentar · $reposts repost';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes suka · $comments komentar · $reposts repost';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Diposting pada $date';
  }

  @override
  String get devOptionsTitle => 'Opsi Pengembang';

  @override
  String get devOptionsDisableDeveloperMode => 'Nonaktifkan Mode Pengembang';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Sembunyikan opsi pengembang dari pengaturan';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Mode pengembang dinonaktifkan';

  @override
  String get devOptionsShorebirdTitle => 'Patch Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Patch aktif';

  @override
  String get devOptionsShorebirdNoPatch => 'Tidak ada patch terpasang';

  @override
  String get devOptionsShorebirdUnavailable => 'Tidak tersedia di build ini';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Patch hanya berfungsi di build yang dibuat dengan shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Membaca status patch…';

  @override
  String get devOptionsShorebirdNotChecked => 'Track staging belum diperiksa.';

  @override
  String get devOptionsShorebirdCheck => 'Periksa track staging';

  @override
  String get devOptionsShorebirdApply => 'Terapkan patch staging';

  @override
  String get devOptionsShorebirdUseStable => 'Kembali ke pembaruan stabil';

  @override
  String get devOptionsShorebirdChecking => 'Memeriksa track staging…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Patch staging siap diterapkan.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Tidak ada patch staging untuk rilis ini.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Sudah diunduh. Mulai ulang aplikasi untuk memuatnya.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Rollback siap. Mulai ulang untuk kembali ke rilis dasar.';

  @override
  String get devOptionsShorebirdApplying => 'Mengunduh dan memasang…';

  @override
  String get devOptionsShorebirdApplied =>
      'Terpasang. Mulai ulang aplikasi untuk memuatnya.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Tidak ada yang terpasang. Periksa track staging dan coba lagi.';

  @override
  String get devOptionsShorebirdSelectingStableTrack => 'Memilih jalur stabil…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Jalur stabil dipilih. Mulai ulang aplikasi untuk memeriksa patch stabil.';

  @override
  String get devOptionsShorebirdFailure =>
      'Tidak berhasil. Periksa log untuk detailnya.';

  @override
  String get devOptionsPageLoadTimes => 'Waktu Muat Halaman';

  @override
  String get devOptionsNoPageLoads =>
      'Belum ada pemuatan halaman yang tercatat.\nNavigasi ke seluruh aplikasi untuk melihat data waktu.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Terlihat: ${visibleMs}ms  |  Data: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Layar Paling Lambat';

  @override
  String get devOptionsVideoPlaybackFormat => 'Format Pemutaran Video';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Ganti Lingkungan?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Ganti ke $envName?\n\nIni akan menghapus data video yang tersimpan di cache dan menghubungkan ulang ke relay baru.';
  }

  @override
  String get devOptionsCancel => 'Batal';

  @override
  String get devOptionsSwitch => 'Ganti';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Diganti ke $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Diganti ke $formatName — cache dibersihkan';
  }

  @override
  String get featureFlagTitle => 'Feature Flags';

  @override
  String get featureFlagResetAllTooltip => 'Reset semua flag ke bawaan';

  @override
  String get featureFlagError => 'Kesalahan';

  @override
  String get relaySettingsTitle => 'Relay';

  @override
  String get relaySettingsInfoTitle =>
      'Divine adalah sistem terbuka - kamu mengontrol koneksimu';

  @override
  String get relaySettingsInfoDescription =>
      'Relay ini mendistribusikan kontenmu ke seluruh jaringan Nostr yang terdesentralisasi. Kamu bisa menambah atau menghapus relay sesukamu.';

  @override
  String get relaySettingsLearnMoreNostr =>
      'Pelajari lebih lanjut tentang Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Temukan relay publik di nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Aplikasi Tidak Berfungsi';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine butuh minimal satu relay untuk memuat video, posting konten, dan sinkronisasi data.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Pulihkan Relay Bawaan';

  @override
  String get relaySettingsAddCustomRelay => 'Tambah Relay Kustom';

  @override
  String get relaySettingsAddRelay => 'Tambah Relay';

  @override
  String get relaySettingsRetry => 'Coba Lagi';

  @override
  String get relaySettingsNoStats => 'Belum ada statistik tersedia';

  @override
  String get relaySettingsConnection => 'Koneksi';

  @override
  String get relaySettingsConnected => 'Terhubung';

  @override
  String get relaySettingsDisconnected => 'Terputus';

  @override
  String get relaySettingsSessionDuration => 'Durasi Sesi';

  @override
  String get relaySettingsLastConnected => 'Terakhir Terhubung';

  @override
  String get relaySettingsDisconnectedLabel => 'Terputus';

  @override
  String get relaySettingsReason => 'Alasan';

  @override
  String get relaySettingsActiveSubscriptions => 'Langganan Aktif';

  @override
  String get relaySettingsTotalSubscriptions => 'Total Langganan';

  @override
  String get relaySettingsEventsReceived => 'Event Diterima';

  @override
  String get relaySettingsEventsSent => 'Event Dikirim';

  @override
  String get relaySettingsRequestsThisSession => 'Permintaan Sesi Ini';

  @override
  String get relaySettingsFailedRequests => 'Permintaan Gagal';

  @override
  String get relaySettingsLoadingRelayInfo => 'Memuat info relay...';

  @override
  String get relaySettingsAboutRelay => 'Tentang Relay';

  @override
  String get relaySettingsSupportedNips => 'NIP yang Didukung';

  @override
  String get relaySettingsSoftware => 'Perangkat Lunak';

  @override
  String get relaySettingsViewWebsite => 'Lihat Website';

  @override
  String get relaySettingsRemoveRelayTitle => 'Hapus Relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Yakin mau menghapus relay ini?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Hapus relay Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Menghapus relay Divine bakal menurunkan pengalaman di app. Video, posting, dan sinkronisasi bisa jadi kurang andal. Ini sebaiknya cuma dilakukan pengguna Nostr yang berpengalaman.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Hapus relay';

  @override
  String get relaySettingsCancel => 'Batal';

  @override
  String get relaySettingsRemove => 'Hapus';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay dihapus: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Gagal menghapus relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Memaksa koneksi ulang relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Terhubung ke $count relay!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Gagal terhubung ke relay. Silakan cek koneksi jaringanmu.';

  @override
  String get relaySettingsStillConnecting =>
      'Masih menghubungkan ke relay. Tunggu sebentar.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Tersimpan di perangkat ini. Kami akan menyinkronkannya ke akunmu saat penerbitan berfungsi lagi.';

  @override
  String get relaySettingsAddRelayTitle => 'Tambah Relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Masukkan URL WebSocket relay yang ingin kamu tambahkan:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Jelajahi relay publik di nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Tambah';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay ditambahkan: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Gagal menambah relay. Silakan cek URL dan coba lagi.';

  @override
  String get relaySettingsInvalidUrl =>
      'URL relay harus dimulai dengan wss:// atau ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'URL relay harus pakai wss:// (ws:// hanya boleh untuk localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay bawaan dipulihkan: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Gagal memulihkan relay bawaan. Silakan cek koneksi jaringanmu.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Tidak bisa membuka browser';

  @override
  String get relaySettingsFailedToOpenLink => 'Gagal membuka tautan';

  @override
  String get relaySettingsExternalRelay => 'Relay eksternal';

  @override
  String get relaySettingsNotConnected => 'Tidak terhubung';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Terputus $duration lalu';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count sub';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count event';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration lalu';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine memakai protokol Nostr untuk publikasi terdesentralisasi. Kontenmu hidup di relay yang kamu pilih, dan kuncimu adalah identitasmu.';

  @override
  String get nostrSettingsSectionNetwork => 'Jaringan';

  @override
  String get nostrSettingsSectionAccount => 'Akun';

  @override
  String get nostrSettingsSectionDangerZone => 'Zona Berbahaya';

  @override
  String get nostrSettingsRelays => 'Relay';

  @override
  String get nostrSettingsRelaysSubtitle => 'Atur koneksi relay Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnostik Relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Debug konektivitas relay dan masalah jaringan';

  @override
  String get nostrSettingsMediaServers => 'Server Media';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Konfigurasi server upload Blossom';

  @override
  String get settingsDeveloperOptions => 'Opsi Pengembang';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Pengubah environment dan pengaturan debug';

  @override
  String get nostrSettingsKeyManagement => 'Manajemen Kunci';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Ekspor, backup, dan pulihkan kunci Nostr-mu';

  @override
  String get nostrSettingsClientAttribution => 'Atribusi klien';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Tambahkan tag klien Divine ke event yang kamu publikasikan agar aplikasi Nostr lain bisa mengatribusikannya dengan benar. Tanpa itu, laporan yang kamu kirim punya bobot lebih kecil saat ditinjau moderator kami. Daftar yang kamu simpan tanpa itu tidak muncul di Jelajahi.';

  @override
  String get nostrSettingsMoveAccount => 'Pindahkan akunmu';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Unduh arsipmu dan pindahkan postingan serta videomu ke relay atau server media lain.';

  @override
  String get nostrSettingsRemoveKeys => 'Hapus Kunci dari Perangkat';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Hapus kunci privatmu hanya dari perangkat ini. Kontenmu tetap di relay, tapi kamu butuh backup nsec untuk masuk lagi.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Gagal menghapus akun ini dari perangkat ini. Coba lagi.';

  @override
  String get nostrSettingsDeleteAccount => 'Hapus Akun dan Data';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Mengirim permintaan penghapusan untuk kontenmu dan mengeluarkanmu dari akun di perangkat ini. Relay, klien, indeks pencarian, dan perangkat lain yang masih masuk mungkin menyimpan salinan.';

  @override
  String get relayDiagnosticTitle => 'Diagnostik Relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Segarkan diagnostik';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Segar terakhir: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Status Relay';

  @override
  String get relayDiagnosticInitialized => 'Diinisialisasi';

  @override
  String get relayDiagnosticReady => 'Siap';

  @override
  String get relayDiagnosticNotInitialized => 'Belum diinisialisasi';

  @override
  String get relayDiagnosticDatabaseEvents => 'Event Database';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Langganan Aktif';

  @override
  String get relayDiagnosticExternalRelays => 'Relay Eksternal';

  @override
  String get relayDiagnosticConfigured => 'Dikonfigurasi';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Terhubung';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Event Video';

  @override
  String get relayDiagnosticHomeFeed => 'Feed Beranda';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video';
  }

  @override
  String get relayDiagnosticDiscovery => 'Penemuan';

  @override
  String get relayDiagnosticLoading => 'Memuat';

  @override
  String get relayDiagnosticYes => 'Ya';

  @override
  String get relayDiagnosticNo => 'Tidak';

  @override
  String get relayDiagnosticTestDirectQuery => 'Tes Query Langsung';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Konektivitas Jaringan';

  @override
  String get relayDiagnosticRunNetworkTest => 'Jalankan Tes Jaringan';

  @override
  String get relayDiagnosticBlossomServer => 'Server Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Tes Semua Endpoint';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Kesalahan';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'URL Dasar';

  @override
  String get relayDiagnosticSummary => 'Ringkasan';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (rata-rata ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Tes Ulang Semua';

  @override
  String get relayDiagnosticRetrying => 'Mencoba lagi...';

  @override
  String get relayDiagnosticRetryConnection => 'Coba Sambung Ulang';

  @override
  String get relayDiagnosticTroubleshooting => 'Pemecahan Masalah';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Status hijau = Terhubung dan bekerja\n• Status merah = Koneksi gagal\n• Kalau tes jaringan gagal, cek koneksi internet\n• Kalau relay dikonfigurasi tapi tidak terhubung, ketuk \"Coba Sambung Ulang\"\n• Screenshot layar ini untuk debugging';

  @override
  String get relayDiagnosticAllEndpointsHealthy => 'Semua endpoint REST sehat!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Beberapa endpoint REST gagal - lihat detail di atas';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Ditemukan $count event video di database';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Query gagal. Silakan coba lagi.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Terhubung ke $count relay!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Gagal terhubung ke relay mana pun';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Percobaan koneksi ulang gagal. Silakan coba lagi.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Terhubung & Terautentikasi';

  @override
  String get relayDiagnosticConnectedOnly => 'Terhubung';

  @override
  String get relayDiagnosticNotConnected => 'Tidak terhubung';

  @override
  String get relayDiagnosticNoRelaysConfigured =>
      'Tidak ada relay yang dikonfigurasi';

  @override
  String get relayDiagnosticFailed => 'Gagal';

  @override
  String get notificationSettingsTitle => 'Notifikasi';

  @override
  String get notificationSettingsResetTooltip => 'Reset ke bawaan';

  @override
  String get notificationSettingsDelivery => 'Pengiriman';

  @override
  String get notificationSettingsDeliveryInstant => 'Langsung';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Setiap notifikasi, saat itu juga';

  @override
  String get notificationSettingsDeliverySummarized => 'Ringkas';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Lebih sedikit ping: kami gabungkan suka dan repost, dan diam di malam hari';

  @override
  String get notificationSettingsTypes => 'Jenis Notifikasi';

  @override
  String get notificationSettingsLikes => 'Suka';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Saat ada yang menyukai videomu';

  @override
  String get notificationSettingsComments => 'Komentar';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Saat ada yang mengomentari videomu';

  @override
  String get notificationSettingsFollows => 'Pengikut';

  @override
  String get notificationSettingsFollowsSubtitle => 'Saat ada yang mengikutimu';

  @override
  String get notificationSettingsMentions => 'Sebutan';

  @override
  String get notificationSettingsMentionsSubtitle => 'Saat kamu disebut';

  @override
  String get notificationSettingsReposts => 'Repost';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Saat ada yang me-repost videomu';

  @override
  String get notificationSettingsNewPosts => 'Vine Baru';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Saat orang yang kamu pantau memposting';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Tampilkan aktivitas postingan baru di Layar Kunci';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Tayangan, suka, dan komentar untuk jam pertama postinganmu';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities dimatikan untuk Divine di Pengaturan iPhone';

  @override
  String get notificationSettingsActions => 'Aksi';

  @override
  String get notificationSettingsMarkAllAsRead => 'Tandai Semua Sudah Dibaca';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Tandai semua notifikasi sudah dibaca';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Semua notifikasi ditandai sudah dibaca';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Gagal menandai semua sudah dibaca';

  @override
  String get notificationSettingsResetToDefaults =>
      'Pengaturan direset ke bawaan';

  @override
  String get notificationSettingsAbout => 'Tentang Notifikasi';

  @override
  String get notificationSettingsAboutDescription =>
      'Notifikasi ditenagai oleh protokol Nostr. Pembaruan real-time bergantung pada koneksimu ke relay Nostr. Beberapa notifikasi mungkin tertunda.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Hanya tampilkan video yang di-host Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Sembunyikan video yang disajikan dari host media lain';

  @override
  String get safetySettingsModeration => 'Moderasi';

  @override
  String get safetySettingsBlockedUsers => 'Pengguna diblokir';

  @override
  String get safetySettingsAgeVerification => 'Verifikasi usia';

  @override
  String get safetySettingsAgeConfirmation =>
      'Saya konfirmasi saya berusia 18 tahun atau lebih';

  @override
  String get safetySettingsAgeRequired =>
      'Diperlukan untuk melihat konten dewasa';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Membuka filter alkohol, tembakau, narkoba, kata-kata kasar, dan judi. Pengaturan konten NSFW dikelola di divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Terkunci untuk akunmu';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Akunmu belum dikonfirmasi, jadi pengaturan ini ditunda dulu.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Coba lagi';

  @override
  String get safetySettingsAgeCheckInProgress => 'Memeriksa...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Akunmu tidak bisa dicek sekarang. Coba lagi sebentar lagi.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Layanan moderasi resmi (aktif secara bawaan)';

  @override
  String get safetySettingsPeopleIFollow => 'Orang yang saya ikuti';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Berlangganan label dari orang yang kamu ikuti';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Tambah Labeler Kustom';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Masukkan npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'Tambah labeler kustom';

  @override
  String get safetySettingsRemoveLabeler => 'Hapus labeler';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Masukkan alamat npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Tidak ada pengguna yang diblokir';

  @override
  String get safetySettingsUnblock => 'Buka Blokir';

  @override
  String get safetySettingsUserUnblocked => 'Pengguna dibuka blokirnya';

  @override
  String get safetySettingsCancel => 'Batal';

  @override
  String get safetySettingsAdd => 'Tambah';

  @override
  String get analyticsTitle => 'Analitik Kreator';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostik';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Toggle diagnostik';

  @override
  String get analyticsRetry => 'Coba Lagi';

  @override
  String get analyticsUnableToLoad => 'Tidak bisa memuat analitik.';

  @override
  String get analyticsServerUnavailable =>
      'Analitik Kreator sedang mengalami masalah server. Coba lagi sebentar lagi.';

  @override
  String get analyticsConnectionIssue =>
      'Analitik Kreator tidak bisa terhubung. Periksa koneksimu dan coba lagi.';

  @override
  String get analyticsSignInRequired => 'Masuk untuk melihat analitik kreator.';

  @override
  String get analyticsViewDataUnavailable =>
      'Data tontonan saat ini tidak tersedia dari relay untuk postingan ini. Metrik suka/komentar/repost masih akurat.';

  @override
  String get analyticsViewDataTitle => 'Data Tontonan';

  @override
  String get analyticsOlderVideosMissing =>
      'Hanya video terbarumu yang dihitung di sini. Video yang lebih lama tidak termuat.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Diperbarui $time • Skor menggunakan suka, komentar, repost, dan tontonan/loop dari Funnelcake jika tersedia.';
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
  String get analyticsViews => 'Tontonan';

  @override
  String get analyticsUniqueViewers => 'Penonton unik';

  @override
  String get analyticsInteractions => 'Interaksi';

  @override
  String get analyticsEngagement => 'Keterlibatan';

  @override
  String get analyticsFollowers => 'Pengikut';

  @override
  String get analyticsAvgPerPost => 'Rata-rata/Postingan';

  @override
  String get analyticsInteractionMix => 'Komposisi Interaksi';

  @override
  String get analyticsLikes => 'Suka';

  @override
  String get analyticsComments => 'Komentar';

  @override
  String get analyticsReposts => 'Repost';

  @override
  String get analyticsPerformanceHighlights => 'Sorotan Performa';

  @override
  String get analyticsMostViewed => 'Paling banyak ditonton';

  @override
  String get analyticsMostDiscussed => 'Paling banyak dibahas';

  @override
  String get analyticsMostReposted => 'Paling banyak di-repost';

  @override
  String get analyticsNoVideosYet => 'Belum ada video';

  @override
  String get analyticsViewDataUnavailableShort =>
      'Data tontonan tidak tersedia';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count tontonan';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count komentar';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count repost';
  }

  @override
  String get analyticsTopContent => 'Konten Teratas';

  @override
  String get analyticsPublishPrompt =>
      'Publikasikan beberapa video untuk melihat peringkat.';

  @override
  String get analyticsYourSounds => 'Suara Kamu';

  @override
  String get analyticsYourSoundsExplainer =>
      'Video yang memakai setiap suaramu, sepanjang waktu. Yang paling sering dipakai tampil lebih dulu.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Belum ada suara. Unggah satu atau jadikan audiomu bisa dipakai ulang, lalu lihat seberapa jauh ia menyebar.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Sisi kanan % = Tingkat Keterlibatan (interaksi dibagi tontonan).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Tingkat Keterlibatan butuh data tontonan; nilai tampil sebagai N/A sampai tontonan tersedia.';

  @override
  String get analyticsEngagementLabel => 'Keterlibatan';

  @override
  String get analyticsViewsUnavailable => 'tontonan tidak tersedia';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interaksi';
  }

  @override
  String get analyticsPostAnalytics => 'Analitik Postingan';

  @override
  String get analyticsOpenPost => 'Buka Postingan';

  @override
  String get analyticsStatsOnTheirWay => 'Statistik segera muncul';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Belum ada tayangan · tayang selama $minutes mnt',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Kami tidak menemukan statistik untuk postingan ini';

  @override
  String get analyticsViewPost => 'Lihat postingan';

  @override
  String get analyticsStopLiveActivity => 'Hentikan aktivitas di Layar Kunci';

  @override
  String get analyticsRecentDailyInteractions => 'Interaksi Harian Terbaru';

  @override
  String get analyticsNoActivityYet => 'Belum ada aktivitas di rentang ini.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interaksi = suka + komentar + repost berdasarkan tanggal postingan.';

  @override
  String get analyticsDailyBarExplainer =>
      'Panjang batang relatif terhadap hari tertinggimu di jendela ini.';

  @override
  String get analyticsAudienceSnapshot => 'Snapshot Audiens';

  @override
  String analyticsFollowersCount(String count) {
    return 'Pengikut: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Mengikuti: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Rincian sumber/geo/waktu audiens akan terisi saat Funnelcake menambah endpoint analitik audiens.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Tentang jumlah pengikutmu';

  @override
  String get analyticsSocialCountsInfoTitle => 'Tentang jumlah pengikutmu';

  @override
  String get analyticsFollowerCountsBody =>
      'Jumlah pengikutmu menunjukkan orang yang mengikutimu di Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Pelajari selengkapnya';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Pelajari selengkapnya di $url';
  }

  @override
  String get analyticsRetention => 'Retensi';

  @override
  String get analyticsRetentionWithViews =>
      'Kurva retensi dan rincian waktu tonton akan muncul setelah retensi per detik/per bucket tiba dari Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Data retensi tidak tersedia sampai analitik tontonan+waktu tonton dikembalikan oleh Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostik';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Total video: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Dengan tontonan: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Tontonan hilang: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Dihidrasi (massal): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Dihidrasi (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Sumber: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Sumber yang gagal: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Pakai data fixture';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => 'Buat akun Divine baru';

  @override
  String get authCreateNewAccountShort => 'Buat akun baru';

  @override
  String get authSignInDifferentAccount => 'Masuk dengan akun yang berbeda';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Kunci ini sudah terhubung ke akun Divine. Masuk dengan email kamu untuk memulihkannya.';

  @override
  String get authUseAnotherAccount => 'Pakai akun lain';

  @override
  String authContinueAs(String displayName) {
    return 'Lanjut sebagai $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Draf dan klip kamu tersimpan untuk akun ini';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Masuk di sini akan menyembunyikan draf dan klip tersebut';

  @override
  String get authWatchClassicsAsGuest => 'Tonton video klasik sebagai tamu';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Ketentuan Layanan';

  @override
  String get authPrivacyPolicy => 'Kebijakan Privasi';

  @override
  String get authTermsAnd => ', dan ';

  @override
  String get authSafetyStandards => 'Standar Keamanan';

  @override
  String get authAmberNotInstalled => 'Aplikasi Amber tidak terpasang';

  @override
  String get authAmberConnectionFailed => 'Gagal terhubung dengan Amber';

  @override
  String get authPasswordResetSent =>
      'Jika akun dengan email itu ada, tautan reset kata sandi telah dikirim.';

  @override
  String get authSignInTitle => 'Masuk';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Kata Sandi';

  @override
  String get authConfirmPasswordLabel => 'Konfirmasi kata sandi';

  @override
  String get authEmailRequired => 'Email wajib diisi';

  @override
  String get authEmailInvalid => 'Masukkan email yang valid';

  @override
  String get authPasswordRequired => 'Kata sandi wajib diisi';

  @override
  String get authConfirmPasswordRequired => 'Konfirmasikan kata sandi Anda';

  @override
  String get authPasswordsDoNotMatch => 'Kata sandi tidak cocok';

  @override
  String get authForgotPassword => 'Lupa kata sandi?';

  @override
  String get authImportNostrKey => 'Impor kunci Nostr';

  @override
  String get authConnectSignerApp => 'Hubungkan dengan aplikasi signer';

  @override
  String get authSignInWithAmber => 'Masuk dengan Amber';

  @override
  String get authSignInWithBrowserExtension => 'Masuk dengan ekstensi peramban';

  @override
  String get authNip07ConnectionFailed =>
      'Tidak dapat terhubung ke ekstensi peramban Anda.';

  @override
  String get authNip07ExtensionNotFound =>
      'Tidak ditemukan ekstensi peramban. Pasang Alby, nos2x, atau ekstensi lain yang kompatibel dengan NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Opsi masuk';

  @override
  String get authInfoEmailPasswordTitle => 'Email & Kata Sandi';

  @override
  String get authInfoEmailPasswordDescription =>
      'Masuk dengan akun Divine-mu. Kalau kamu mendaftar dengan email dan kata sandi, gunakan di sini.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Sudah punya identitas Nostr? Impor kunci pribadi nsec-mu dari klien lain.';

  @override
  String get authInfoSignerAppTitle => 'Aplikasi Signer';

  @override
  String get authInfoSignerAppDescription =>
      'Hubungkan menggunakan signer jarak jauh yang kompatibel dengan NIP-46 seperti nsecBunker untuk keamanan kunci yang lebih baik.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Gunakan aplikasi signer Amber di Android untuk mengelola kunci Nostr-mu dengan aman.';

  @override
  String get authInfoBrowserExtensionTitle => 'Ekstensi Peramban';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Masuk dengan ekstensi peramban NIP-07 seperti Alby atau nos2x. Kunci Anda tetap di ekstensi — Divine tidak pernah melihatnya.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Email atau kata sandi salah. Coba lagi.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Verifikasi emailmu sebelum masuk — cek kotak masuk untuk tautannya.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Itu sepertinya bukan alamat email yang valid.';

  @override
  String get authSignInErrorNetwork =>
      'Tidak dapat menjangkau server. Periksa koneksimu dan coba lagi.';

  @override
  String get authSignInErrorGeneric => 'Ada yang salah. Coba lagi.';

  @override
  String get authContinueWithApple => 'Lanjutkan dengan Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'Lanjutkan dengan Google atau Apple';

  @override
  String get authContinueWithGoogle => 'Lanjutkan dengan Google';

  @override
  String get authContinueWithNostr => 'Lanjutkan dengan Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Opsi masuk ini tidak tersedia di perangkat ini.';

  @override
  String get authSocialMailboxCodeTitle => 'Cek email kamu';

  @override
  String get authSocialMailboxCodeBody =>
      'Kami baru saja mengirim kode ke email kamu untuk memastikan alamat ini milikmu. Masukkan kodenya untuk menyelesaikan proses masuk. Kode berlaku 5 menit.';

  @override
  String get authSocialMailboxCodeLabel => 'Kode';

  @override
  String get authSocialMailboxCodeSubmit => 'Lanjutkan';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Kode itu tidak cocok atau sudah kedaluwarsa. Periksa lagi, atau kembali dan mulai dari awal.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Email ini sudah punya akun Divine. Masuk dengan email dan kata sandimu.';

  @override
  String get authSocialSignInEmailMissing =>
      'Kami butuh emailmu untuk menyiapkan akunmu. Bagikan saat masuk, atau pakai email dan kata sandi.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Email ini belum terverifikasi. Verifikasi dulu di Google atau Apple, lalu coba lagi.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Tidak yakin bagaimana kamu masuk terakhir kali? ';

  @override
  String get authSignInOptionsHintCta => 'Lihat semua opsi masuk';

  @override
  String get authCreateAccountTitle => 'Buat akun';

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
  String get authContinueWithEmail => 'Lanjutkan dengan email';

  @override
  String get authSkipConfirmTitle => 'Akun tanpa cadangan';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Jika perangkat ini hilang atau kamu menghapus data aplikasi atau browser, kamu bisa kehilangan akses ke akunmu selamanya.';

  @override
  String get authRecoveryReminder =>
      'Selagi masih punya akses ke perangkat ini, kamu bisa menambahkan email dan kata sandi di Pengaturan.';

  @override
  String get authAddEmailPassword => 'Tambah email & kata sandi';

  @override
  String get authUseThisDeviceOnly => 'Pakai perangkat ini saja';

  @override
  String get authCompleteRegistration => 'Lengkapi pendaftaranmu';

  @override
  String get authVerifying => 'Memverifikasi...';

  @override
  String get authVerificationLinkSent => 'Kami mengirim tautan verifikasi ke:';

  @override
  String get authClickVerificationLink =>
      'Silakan klik tautan di emailmu untuk\nmenyelesaikan pendaftaran.';

  @override
  String get authPleaseWaitVerifying =>
      'Mohon tunggu sementara kami memverifikasi emailmu...';

  @override
  String get authWaitingForVerification => 'Menunggu verifikasi';

  @override
  String get authOpenEmailApp => 'Buka aplikasi email';

  @override
  String get authVerificationPinPrompt =>
      'Atau masukkan kode 6 digit dari emailmu';

  @override
  String get authVerificationPinFieldLabel => 'Kode 6 digit';

  @override
  String get authVerificationPinSubmit => 'Verifikasi kode';

  @override
  String get authVerificationResendPrompt => 'Belum menerimanya?';

  @override
  String get authVerificationResend => 'Kirim ulang';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Kirim ulang dalam $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Kami tidak bisa mengirim ulang emailnya. Coba lagi.';

  @override
  String get authVerificationResendExpired =>
      'Pendaftaran itu sudah kedaluwarsa. Mulai lagi untuk mendapat kode baru.';

  @override
  String get authVerificationResendUnavailable =>
      'Pengiriman ulang belum tersedia sekarang. Pakai kode 6 digit dari email yang sudah kami kirim.';

  @override
  String get authVerificationPollingStopped =>
      'Kami berhenti mengecek untukmu. Masukkan kode 6 digit dari emailmu untuk menyelesaikan proses masuk.';

  @override
  String get authWelcomeToDivine => 'Selamat datang di Divine!';

  @override
  String get authEmailVerified => 'Emailmu telah diverifikasi.';

  @override
  String get authSigningYouIn => 'Memasukkanmu';

  @override
  String get authErrorTitle => 'Waduh.';

  @override
  String get authVerificationFailed =>
      'Kami gagal memverifikasi emailmu.\nSilakan coba lagi.';

  @override
  String get authStartOver => 'Mulai ulang';

  @override
  String get authEmailVerifiedLogin =>
      'Email diverifikasi! Silakan login untuk melanjutkan.';

  @override
  String get authVerificationLinkExpired =>
      'Tautan verifikasi ini sudah tidak berlaku.';

  @override
  String get authVerificationConnectionError =>
      'Tidak bisa memverifikasi email. Silakan cek koneksimu dan coba lagi.';

  @override
  String get authTryAgain => 'Coba lagi';

  @override
  String get authContactSupport => 'Hubungi dukungan';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Tidak bisa membuka $email';
  }

  @override
  String get authGeneratingConnection => 'Membuat koneksi...';

  @override
  String get authConnectedAuthenticating => 'Terhubung! Mengautentikasi...';

  @override
  String get authConnectionTimedOut => 'Koneksi kedaluwarsa';

  @override
  String get authApproveConnection =>
      'Pastikan kamu menyetujui koneksi di aplikasi signer-mu.';

  @override
  String get authConnectionCancelled => 'Koneksi dibatalkan';

  @override
  String get authConnectionCancelledMessage => 'Koneksi dibatalkan.';

  @override
  String get authConnectionFailed => 'Koneksi gagal';

  @override
  String get authUnknownError => 'Terjadi kesalahan yang tidak diketahui.';

  @override
  String get authNostrConnectStartFailed =>
      'Tidak bisa menghubungi signer. Periksa koneksi kamu dan coba lagi.';

  @override
  String get authNostrConnectInvalidSession =>
      'Tautan koneksi ini sudah tidak valid lagi. Buat yang baru.';

  @override
  String get authNostrConnectSetupFailed =>
      'Hampir selesai — kami belum berhasil menyelesaikan proses masukmu. Coba lagi.';

  @override
  String get authUrlCopied => 'URL disalin ke clipboard';

  @override
  String get authConnectToDivine => 'Hubungkan ke Divine';

  @override
  String get authPasteBunkerUrl => 'Tempel URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker tidak valid. Harus dimulai dengan bunker://';

  @override
  String get authScanSignerApp =>
      'Scan dengan aplikasi\nsigner-mu untuk terhubung.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Menunggu koneksi... ${seconds}d';
  }

  @override
  String get authCopyUrl => 'Salin URL';

  @override
  String get authShare => 'Bagikan';

  @override
  String get authAddBunker => 'Tambah bunker';

  @override
  String get authCompatibleSignerApps => 'Aplikasi Signer yang kompatibel';

  @override
  String get authFailedToConnect => 'Gagal terhubung';

  @override
  String get authResetPasswordTitle => 'Reset Kata Sandi';

  @override
  String get authResetPasswordSubtitle =>
      'Masukkan kata sandi barumu. Harus minimal 8 karakter.';

  @override
  String get authNewPasswordLabel => 'Kata Sandi Baru';

  @override
  String get authConfirmNewPasswordLabel => 'Konfirmasi kata sandi baru';

  @override
  String get authPasswordTooShort => 'Kata sandi harus minimal 8 karakter';

  @override
  String get authPasswordTooWeak =>
      'Kata sandi itu terlalu mudah ditebak. Gunakan minimal 8 karakter dan hindari kata sandi yang umum.';

  @override
  String get authPasswordResetSuccess =>
      'Reset kata sandi berhasil. Silakan login.';

  @override
  String get authPasswordResetFailed => 'Reset kata sandi gagal';

  @override
  String get authUnexpectedError =>
      'Terjadi kesalahan tak terduga. Silakan coba lagi.';

  @override
  String get authUpdatePassword => 'Perbarui kata sandi';

  @override
  String get authSecureAccountTitle => 'Amankan akun';

  @override
  String get authUnableToAccessKeys =>
      'Tidak bisa mengakses kuncimu. Silakan coba lagi.';

  @override
  String get authRegistrationFailed => 'Pendaftaran gagal';

  @override
  String get authRegistrationComplete =>
      'Pendaftaran selesai. Silakan cek emailmu.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'Gagal mengirim email reset.';

  @override
  String get authSending => 'Mengirim...';

  @override
  String get authSignInButton => 'Masuk';

  @override
  String get authVerificationErrorTimeout =>
      'Verifikasi kedaluwarsa. Silakan coba daftar lagi.';

  @override
  String get authVerificationErrorMissingCode =>
      'Verifikasi gagal — kode otorisasi hilang.';

  @override
  String get authVerificationErrorPollFailed =>
      'Verifikasi gagal. Silakan coba lagi.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Kesalahan jaringan saat masuk. Silakan coba lagi.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Verifikasi gagal. Silakan coba daftar lagi.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Masuk gagal. Silakan coba login manual.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Email ini sudah terdaftar. Masuk saja.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Kode itu tidak cocok. Periksa lagi dan coba lagi.';

  @override
  String get authVerificationErrorPinExpired =>
      'Kode itu sudah kedaluwarsa. Ketuk kirim ulang untuk mendapatkan yang baru.';

  @override
  String get authVerificationErrorPinLocked =>
      'Terlalu banyak percobaan. Ketuk kirim ulang untuk mendapatkan kode baru.';

  @override
  String get authVerificationErrorPinFailed =>
      'Kami tidak bisa memverifikasi kode itu. Silakan coba lagi.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Input kode sedang tidak tersedia. Ketuk tautan di emailmu, atau kirim ulang untuk mendapatkan kode baru.';

  @override
  String get shareSheetSave => 'Simpan';

  @override
  String get shareSheetRemoveFromSaved => 'Hapus dari tersimpan';

  @override
  String get shareSheetSaveToGallery => 'Simpan ke Galeri';

  @override
  String get shareSheetSaveWithWatermark => 'Simpan dengan Watermark';

  @override
  String get dmVideoUnavailable => 'Tidak dapat membuka video ini';

  @override
  String get dmVideoSent => 'Video terkirim';

  @override
  String get dmVideoSendFailed => 'Tidak dapat mengirim video';

  @override
  String get dmVideoSendConnectionLost =>
      'Koneksimu terputus saat mengirim. Coba lagi.';

  @override
  String get dmDraftSendConnectionLost =>
      'Koneksimu terputus saat mengirim draf. Coba lagi.';

  @override
  String get dmVideoSendServerError =>
      'Server kami sedang bermasalah. Coba lagi sebentar lagi.';

  @override
  String get dmDraftSendServerError =>
      'Server kami bermasalah saat mengirim draf. Coba lagi sebentar lagi.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Video ini terlalu besar untuk dikirim. Pilih yang di bawah $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Klip dari perpustakaanmu';

  @override
  String get dmAttachVideoFromGallery => 'Video dari galerimu';

  @override
  String get dmAttachDraftFromLibrary => 'Draf dari perpustakaanmu';

  @override
  String get dmDraftPickerTitle => 'Tambahkan draf';

  @override
  String get dmComposerShowEmoji => 'Tampilkan emoji';

  @override
  String get dmComposerShowKeyboard => 'Tampilkan keyboard';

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
  String get dmAttachRecordVideo => 'Rekam video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Draf';

  @override
  String get dmAttachSticker => 'Tambahkan stiker';

  @override
  String get dmSticker => 'Stiker';

  @override
  String dmStickerLabel(String name) {
    return 'Stiker: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Mereka bisa memakai yang kamu kirim';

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
  String get dmClipChecking => 'Memastikan klip ini direkam dengan Divine…';

  @override
  String get dmClipNotVerified =>
      'Kami tidak dapat memastikan ini direkam dengan kamera Divine, jadi tidak ditambahkan ke klipmu.';

  @override
  String get dmClipCheckUnavailable =>
      'Klip ini tidak bisa dicek sekarang. Coba lagi sebentar lagi.';

  @override
  String get dmPendingVideoWaiting => 'Menunggu…';

  @override
  String get dmPendingVideoPreparing => 'Menyiapkan…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Mengunggah $percent';
  }

  @override
  String get dmPendingVideoSending => 'Mengirim…';

  @override
  String get dmPendingVideoRemove => 'Hapus';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Mengirim video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Video gagal dikirim';

  @override
  String get dmClipNotVerifiedWarning =>
      'Kami tidak dapat memastikan klip ini direkam dengan kamera Divine, jadi mereka tidak bisa menambahkannya ke klip mereka.';

  @override
  String get dmClipSendAnyway => 'Tetap kirim';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Satu klip tidak dapat diverifikasi. Buka chat untuk tetap mengirimnya.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Klip belum dikirim';

  @override
  String get dmAttachReuseNotice =>
      'Mereka bisa menambahkan yang kamu kirim ke klip mereka dan mempostingnya, dengan kredit untukmu.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Terkirim $sent dari $total klip. Sisanya gagal terkirim.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Simpan Video';

  @override
  String get shareSheetAddToClips => 'Tambahkan ke klip';

  @override
  String get shareSheetNameClipTitle => 'Beri nama klip ini';

  @override
  String get shareSheetNameClipSubtitle =>
      'Pilih nama yang mudah kamu kenali di pustakamu.';

  @override
  String get shareSheetClipTitleLabel => 'Judul klip';

  @override
  String get shareSheetSaveClip => 'Simpan klip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" disimpan ke klip';
  }

  @override
  String get shareSheetUntitledClip => 'Klip tanpa judul';

  @override
  String get shareSheetAddToClipsFailed => 'Tidak dapat menambahkan ke klip';

  @override
  String get remixBlockedByCreator => 'Kreator ini tidak mengizinkan remix.';

  @override
  String get remixConsentCheckFailed =>
      'Tidak bisa memeriksa apakah video ini boleh di-remix. Coba lagi.';

  @override
  String get remixStartFailed => 'Tidak bisa memulai remix. Coba lagi.';

  @override
  String get remixNoCameraProofTitle => 'Bukti kamera tidak ada';

  @override
  String get remixNoCameraProofBody =>
      'Kami tidak menemukan bukti C2PA bahwa video ini direkam dengan kamera Divine. Tanpa bukti itu, kamu tidak bisa me-remix atau menambahkannya ke klipmu.';

  @override
  String get libraryClipNoCameraProof =>
      'Kami tidak menemukan bukti C2PA bahwa klip ini direkam dengan kamera Divine. Tanpa bukti itu, kamu tidak bisa memakainya. Klip ini tetap ada di pustakamu.';

  @override
  String get libraryClipsNoCameraProof =>
      'Kami tidak menemukan bukti C2PA bahwa beberapa klip ini direkam dengan kamera Divine. Kami mengeluarkannya dari pilihanmu. Klip-klip itu tetap ada di pustakamu.';

  @override
  String get remixSettingSaveFailed =>
      'Pengaturan remix kamu gagal diperbarui. Coba lagi.';

  @override
  String get remixSettingAllowTitle => 'Izinkan orang lain me-remix videoku';

  @override
  String get remixSettingAllowSubtitle =>
      'Orang lain bisa memakai videomu sebagai klip di postingan mereka sendiri.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Menggunakan klip dari $name';
  }

  @override
  String get metadataRemixAction => 'Remix';

  @override
  String get remixWebAppNudge => 'Remix dilakukan di aplikasi Divine.';

  @override
  String get remixWebGetTheApp => 'Dapatkan aplikasinya';

  @override
  String get metadataRemixesLabel => 'Remix';

  @override
  String get metadataReportRemix => 'Laporkan remix ini';

  @override
  String get shareSheetAddToList => 'Tambah ke Daftar';

  @override
  String get shareSheetCopy => 'Salin';

  @override
  String get shareSheetShareVia => 'Bagikan via';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'Event JSON';

  @override
  String get shareSheetEventId => 'ID Event';

  @override
  String get shareSheetMoreActions => 'Aksi lainnya';

  @override
  String get shareSheetCrosspost => 'Crosspost';

  @override
  String get crosspostSheetTitle => 'Crosspost video ini';

  @override
  String get crosspostSheetSubtitle =>
      'Kirim ke platform yang terhubung ke akunmu. Posting bisa butuh beberapa menit.';

  @override
  String get crosspostStarted =>
      'Memposting ke platform lain di latar belakang.';

  @override
  String get crosspostSubmit => 'Crosspost';

  @override
  String get crosspostStatusQueued => 'Dalam antrean';

  @override
  String get crosspostStatusUploading => 'Mengunggah';

  @override
  String get crosspostStatusProcessing => 'Memproses';

  @override
  String get crosspostStatusPosted => 'Diposting';

  @override
  String get crosspostStatusFailed => 'Gagal';

  @override
  String get crosspostStatusSkipped => 'Dilewati';

  @override
  String get crosspostStatusNeedsReauth => 'Perlu koneksi ulang';

  @override
  String get crosspostViewPost => 'Lihat postingan';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Hubungkan ulang $platform di pengaturan crossposting untuk tetap bisa memposting.';
  }

  @override
  String get crosspostReconnect => 'Hubungkan ulang';

  @override
  String get crosspostErrorNotOwner =>
      'Hanya video milikmu yang bisa di-crosspost.';

  @override
  String get crosspostErrorNotEligible =>
      'Video ini tidak memenuhi syarat untuk crossposting.';

  @override
  String get crosspostErrorNotConnected => 'Platform itu belum terhubung.';

  @override
  String get crosspostErrorUnauthorized =>
      'Hubungkan ulang akunmu, lalu coba lagi.';

  @override
  String get crosspostErrorNetwork =>
      'Tidak dapat menjangkau crossposter. Coba lagi sebentar lagi.';

  @override
  String get crosspostFailedGeneric => 'Crosspost gagal.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Masih diproses. Kamu bisa menutup ini — posting berlanjut di latar belakang.';

  @override
  String get crosspostDone => 'Selesai';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Disimpan ke Camera Roll';

  @override
  String get watermarkDownloadShare => 'Bagikan';

  @override
  String get watermarkDownloadDone => 'Selesai';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Butuh Akses Foto';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Untuk menyimpan video, izinkan akses Foto di Pengaturan.';

  @override
  String get watermarkDownloadOpenSettings => 'Buka Pengaturan';

  @override
  String get watermarkDownloadNotNow => 'Nanti Saja';

  @override
  String get watermarkDownloadFailed => 'Unduhan Gagal';

  @override
  String get watermarkDownloadDismiss => 'Tutup';

  @override
  String get watermarkDownloadStageDownloading => 'Mengunduh Video';

  @override
  String get watermarkDownloadStageWatermarking => 'Menambahkan Watermark';

  @override
  String get watermarkDownloadStageSaving => 'Menyimpan ke Camera Roll';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Mengambil video dari jaringan...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Menerapkan watermark Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Menyimpan video ber-watermark ke camera roll-mu...';

  @override
  String get instagramStoryShareOpening => 'Membuka Instagram';

  @override
  String get instagramStoryShareFailed => 'Gagal membagikan ke Instagram';

  @override
  String get shareMenuBookmarks => 'Bookmark';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count set ikuti tersedia';
  }

  @override
  String get peopleListsAddToList => 'Tambahkan ke daftar';

  @override
  String get peopleListsEmptyTitle => 'Belum ada daftar';

  @override
  String get peopleListsEmptySubtitle =>
      'Buat daftar untuk mulai mengelompokkan orang.';

  @override
  String get peopleListsNewListTitle => 'Daftar baru';

  @override
  String get peopleListsRouteTitle => 'Daftar orang';

  @override
  String get peopleListsListNameLabel => 'Nama daftar';

  @override
  String get peopleListsListNameHint => 'Teman dekat';

  @override
  String get peopleListsCreateButton => 'Buat';

  @override
  String get peopleListsAddPeopleTitle => 'Tambahkan orang';

  @override
  String get peopleListsAddPeopleTooltip => 'Tambahkan orang';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Tambahkan orang ke daftar';

  @override
  String get peopleListsListNotFoundTitle => 'Daftar tidak ditemukan';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Daftar tidak ditemukan. Mungkin sudah dihapus.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Daftar ini mungkin sudah dihapus.';

  @override
  String get peopleListsNoPeopleTitle => 'Tidak ada orang dalam daftar ini';

  @override
  String get peopleListsNoPeopleSubtitle => 'Tambahkan orang untuk memulai';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Belum ada video';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Video dari anggota daftar akan muncul di sini';

  @override
  String get peopleListsFailedToLoadVideos => 'Gagal memuat video';

  @override
  String get peopleListsVideoNotAvailable => 'Video tidak tersedia';

  @override
  String get peopleListsErrorLoadingVideos => 'Kesalahan saat memuat video';

  @override
  String get peopleListsNoPeopleToAdd =>
      'Tidak ada orang yang tersedia untuk ditambahkan.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Tambahkan ke $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Tidak dapat memuat orang. Silakan coba lagi.';

  @override
  String get peopleListsAddPeopleRetry => 'Coba lagi';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Di $count daftar',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Mereka akan dihapus dari daftar ini.';

  @override
  String get peopleListsRemove => 'Hapus';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name dihapus dari daftar';
  }

  @override
  String get peopleListsUndo => 'Batalkan';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profil untuk $name. Tekan lama untuk menghapus.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Lihat profil untuk $name';
  }

  @override
  String get shareMenuEditVideo => 'Ubah Video';

  @override
  String get shareMenuDeleteVideo => 'Hapus Video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count video';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Ini akan menghapus video ini secara permanen dari Divine. Video ini mungkin masih muncul di klien Nostr pihak ketiga yang menggunakan relay lain.';

  @override
  String get shareMenuCancel => 'Batal';

  @override
  String get shareMenuDelete => 'Hapus';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Penghapusan belum siap. Coba lagi sebentar lagi.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Kamu cuma bisa menghapus video milikmu sendiri.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Masuk lagi, lalu coba hapus.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Tidak bisa menandatangani permintaan hapus. Coba lagi.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Relay tidak menerima permintaan hapus ini. Coba lagi sebentar lagi.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Relay tidak bisa dihubungi. Periksa koneksimu dan coba lagi.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Terhapus. Tidak semua relay mengonfirmasi, jadi ini mungkin masih muncul di aplikasi lain.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Tidak bisa menghapus video ini. Coba lagi.';

  @override
  String get shareMenuUpdate => 'Perbarui';

  @override
  String get shareMenuChangeCover => 'Ubah Sampul';

  @override
  String get shareMenuVideoUpdated => 'Video berhasil diperbarui';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count undangan kolaborator tidak terkirim.',
      one: '1 undangan kolaborator tidak terkirim.',
    );
    return 'Video diperbarui, tetapi $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Masuk lagi, lalu coba perbarui.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Video ini tidak punya sumber yang bisa diputar, jadi tidak bisa diedit.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Gagal menandatangani pembaruan. Coba lagi.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Relay tidak menerima pembaruan. Coba lagi sebentar lagi.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Video ini diubah di perangkat lain dan sekarang punya terlalu banyak tag atau kolaborator. Buka lagi dan hapus beberapa.';

  @override
  String get videoUpdateErrorGeneric =>
      'Gagal memperbarui video ini. Coba lagi.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Hapus Video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Menghapus video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video dihapus.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video dihapus. Mungkin perlu waktu hingga video menghilang dari semua tempat.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video dihapus. Beberapa salinan mungkin masih tersedia.';

  @override
  String get authSessionExpired =>
      'Sesimu sudah kedaluwarsa. Silakan masuk lagi.';

  @override
  String get authAccountRestoreFailed =>
      'Kami tidak bisa membuka kunci akun itu di perangkat ini. Masuk lagi.';

  @override
  String get authSignInFailed => 'Gagal masuk. Silakan coba lagi.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Autentikasi web tidak didukung dalam mode aman. Silakan pakai aplikasi seluler untuk manajemen kunci yang aman.';

  @override
  String get webAuthEnterBunkerUri => 'Silakan masukkan URI bunker';

  @override
  String get webAuthConnectTitle => 'Hubungkan ke Divine';

  @override
  String get webAuthChooseMethod => 'Pilih metode autentikasi Nostr pilihanmu';

  @override
  String get webAuthBrowserExtension => 'Ekstensi Browser';

  @override
  String get webAuthRecommended => 'DIREKOMENDASIKAN';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Hubungkan ke signer jarak jauh';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Tempel dari clipboard';

  @override
  String get webAuthConnectToBunker => 'Hubungkan ke Bunker';

  @override
  String get webAuthNewToNostr => 'Baru di Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Pasang ekstensi browser seperti Alby atau nos2x untuk pengalaman termudah, atau pakai nsec bunker untuk penandatanganan jarak jauh yang aman.';

  @override
  String get soundsTitle => 'Suara';

  @override
  String get soundsSearchHint => 'Cari suara...';

  @override
  String get soundsSearchResults => 'Hasil Pencarian';

  @override
  String get soundsNoSoundsFound => 'Tidak ada suara ditemukan';

  @override
  String get soundsNoSoundsFoundDescription => 'Coba istilah pencarian lain';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suara ditemukan',
      zero: 'Tidak ada suara ditemukan',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Disimpan ke Suara';

  @override
  String get soundsAlreadySavedToLibrary => 'Sudah ada di Suara';

  @override
  String get soundsSavedEmptyTitle => 'Belum ada suara yang tersimpan';

  @override
  String get soundsSavedEmptyDescription =>
      'Buka suara di sebuah video, lalu ketuk Simpan untuk menyimpannya di sini.';

  @override
  String get soundsAddSound => 'Tambah suara';

  @override
  String get soundsAddSoundHint => 'Impor file atau rekam sendiri';

  @override
  String get soundsAddSharePublicly => 'Bagikan ke publik';

  @override
  String get soundsAddPromptDescription =>
      'Pilih file audio atau rekam suara. Simpan secara pribadi di Suara Saya, atau bagikan agar siapa pun di Divine bisa memakainya.';

  @override
  String get soundsRecordAction => 'Rekam suara';

  @override
  String get soundsRecordAgainAction => 'Rekam ulang';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Rekaman $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Izinkan akses mikrofon untuk merekam suara.';

  @override
  String get soundsRecordFailed => 'Gagal merekam. Coba lagi.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Beri judul pada suaramu untuk membagikannya.';

  @override
  String get soundsShareCoverLabel => 'Sampul';

  @override
  String get soundsShareCoverDescription =>
      'Opsional. Orang melihatnya di samping suaramu saat memilih suara.';

  @override
  String get soundsShareCoverAdd => 'Tambah sampul';

  @override
  String get soundsShareCoverReplace => 'Ganti';

  @override
  String get soundsShareCoverRemove => 'Hapus sampul';

  @override
  String get soundsShareCoverSheetTitle => 'Sampul suara';

  @override
  String get soundsImportUnsupportedFormat =>
      'Jenis file itu tidak didukung. Coba MP3, M4A, AAC, WAV, atau FLAC.';

  @override
  String get soundsImportUnreadable => 'File audio itu tidak bisa dibaca.';

  @override
  String get soundsAddSilent =>
      'Tidak ada yang terdengar di suara ini, jadi suara ini tidak bisa ditambahkan.';

  @override
  String get soundsImportAccountChanged =>
      'Kamu berganti akun, jadi suara ini tidak ditambahkan.';

  @override
  String get soundsRemoveSavedSound => 'Hapus suara';

  @override
  String get savedSoundSaveAction => 'Simpan';

  @override
  String get savedSoundPausePreviewAction => 'Jeda pratinjau';

  @override
  String get savedSoundResumePreviewAction => 'Lanjutkan pratinjau';

  @override
  String get savedSoundDetailsSheetTitle => 'Detail suara';

  @override
  String get savedSoundRemoveConfirmTitle => 'Hapus suara ini?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Suara ini hilang dari pustakamu, tapi kamu bisa menyimpannya lagi dari video mana pun yang memakainya.';

  @override
  String get soundsRemovedFromLibrary => 'Dihapus dari Suara';

  @override
  String get soundsSaveFailed => 'Suara itu gagal disimpan. Coba lagi.';

  @override
  String get soundsRemoveFailed => 'Suara itu gagal dihapus. Coba lagi.';

  @override
  String get soundSyncStatusFailed =>
      'Tidak bisa menyinkronkan suaramu. Kami akan coba lagi.';

  @override
  String get soundSyncStatusLocked =>
      'Tidak bisa membuka pustaka tersinkronmu di perangkat ini.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Opsi lainnya';

  @override
  String profileBlockedUser(String name) {
    return 'Memblokir $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Membuka blokir $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Berhenti mengikuti $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Videomu gagal dimuat';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Video gagal dimuat';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Periksa koneksimu dan coba lagi.';

  @override
  String get profileVideosLoadFailedRetry => 'Coba lagi';

  @override
  String get profileFeedLoadMoreError =>
      'Video lainnya gagal dimuat. Tarik untuk menyegarkan.';

  @override
  String get notificationsTabAll => 'Semua';

  @override
  String get notificationsTabLikes => 'Suka';

  @override
  String get notificationsTabComments => 'Komentar';

  @override
  String get notificationsTabFollows => 'Pengikut';

  @override
  String get notificationsTabReposts => 'Repost';

  @override
  String get notificationsFailedToLoad => 'Gagal memuat notifikasi';

  @override
  String get notificationsRetry => 'Coba Lagi';

  @override
  String get notificationsRefreshError =>
      'Gagal menyegarkan — menampilkan yang tersedia';

  @override
  String get notificationsUnreadPrefix => 'Notifikasi belum dibaca';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notifikasi belum dibaca',
      one: '1 notifikasi belum dibaca',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Lihat profil $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Lihat profil';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Thumbnail video untuk $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Thumbnail video';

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
  String get notificationsVideoUnavailable => 'Video tidak tersedia';

  @override
  String get feedFailedToLoadVideos => 'Gagal memuat video';

  @override
  String get feedRetry => 'Coba Lagi';

  @override
  String get feedNoFollowedUsers =>
      'Tidak ada pengguna yang diikuti.\nIkuti seseorang untuk melihat video mereka di sini.';

  @override
  String get feedModeForYou => 'Untukmu';

  @override
  String get feedModeNew => 'Baru';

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
  String get feedModeFollowing => 'Mengikuti';

  @override
  String get feedModeClassics => 'Klasik';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Mode feed: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Pembuat video: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar pembuat';

  @override
  String get userAvatarLabel => 'Avatar pengguna';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar $name';
  }

  @override
  String get feedFilteredTitle => 'Tidak ada lagi video untuk ditampilkan';

  @override
  String get feedHiddenCamera =>
      'Kamu hanya melihat video yang sudah kami pastikan direkam dengan kamera. Untuk video ini, kami belum bisa memastikannya.';

  @override
  String get feedHiddenHost =>
      'Kamu hanya melihat video yang di-host Divine. Video ini di-host di tempat lain.';

  @override
  String get feedHiddenShape =>
      'Kamu hanya melihat video persegi. Video ini bentuknya berbeda.';

  @override
  String get feedHiddenLabels =>
      'Filter konten dan keamanan menyembunyikan video di feed ini.';

  @override
  String get feedHiddenBlocked =>
      'Pengaturan blokir atau bisukan menyembunyikan video di sini.';

  @override
  String get feedHiddenUnavailable =>
      'Video ini sudah tidak tersedia atau tidak bisa diputar di perangkat ini. Coba feed lain.';

  @override
  String get feedReviewSettings => 'Periksa pengaturan';

  @override
  String get feedForYouEmpty =>
      'Feed Untuk Anda kamu kosong.\nJelajahi video dan ikuti kreator untuk membentuknya.';

  @override
  String get feedFollowingNothingNew =>
      'Tidak ada yang baru dari orang yang kamu ikuti.\nTemukan lebih banyak kreator yang kamu suka dan ikuti mereka.';

  @override
  String get feedFollowingAllSeen =>
      'Kamu sudah melihat semuanya.\nSemua video dari orang yang kamu ikuti sudah kamu tonton.';

  @override
  String get feedFollowingShowSeen => 'Tonton lagi';

  @override
  String get feedLatestEmpty =>
      'Belum ada video baru.\nCek lagi sebentar lagi.';

  @override
  String get feedClassicEmpty => 'Belum ada klasik.\nCek lagi sebentar lagi.';

  @override
  String get feedExploreVideos => 'Jelajahi Video';

  @override
  String get feedLoadingMore => 'Memuat lebih banyak video…';

  @override
  String get feedRefreshed => 'Feed disegarkan';

  @override
  String get uploadUploadingVideo => 'Mengunggah video';

  @override
  String get postPublishConfirmationTitle => 'Dipublikasikan ke profilmu';

  @override
  String get postPublishConfirmationView => 'Lihat';

  @override
  String get postPublishConfirmationShare => 'Bagikan';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Thumbnail video yang baru saja kamu publikasikan';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Kirim loop ini ke $platforms juga?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Posting sekali, muncul juga di $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Otomatis menuju $platforms.';
  }

  @override
  String get userSearchNoResults => 'Tidak ada pengguna ditemukan';

  @override
  String get userPickerFilterByNameHint => 'Filter berdasarkan nama...';

  @override
  String get userPickerSearchByNameHint => 'Cari berdasarkan nama...';

  @override
  String get userPickerClearSearchSemantics => 'Hapus pencarian';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name sudah ditambahkan';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Pilih $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Hapus $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Kru kamu ada di luar sana';

  @override
  String get userPickerEmptyFollowListBody =>
      'Ikuti orang yang cocok dengan vibe kamu. Saat mereka follow balik, kalian bisa kolaborasi.';

  @override
  String get userPickerGoBack => 'Kembali';

  @override
  String get userPickerTypeNameToSearch => 'Ketik nama untuk mencari';

  @override
  String get userPickerUnavailable =>
      'Pencarian pengguna tidak tersedia. Coba lagi nanti.';

  @override
  String get userPickerSearchFailedTryAgain => 'Pencarian gagal. Coba lagi.';

  @override
  String get forgotPasswordTitle => 'Reset Kata Sandi';

  @override
  String get forgotPasswordDescription =>
      'Masukkan alamat emailmu dan kami akan mengirim tautan untuk mereset kata sandimu.';

  @override
  String get forgotPasswordEmailLabel => 'Alamat Email';

  @override
  String get forgotPasswordCancel => 'Batal';

  @override
  String get forgotPasswordSendLink => 'Email Tautan Reset';

  @override
  String get ageVerificationContentWarning => 'Peringatan Konten';

  @override
  String get ageVerificationTitle => 'Verifikasi Usia';

  @override
  String get ageVerificationAdultDescription =>
      'Konten ini ditandai kemungkinan mengandung materi dewasa. Kamu harus berusia 18 tahun atau lebih untuk melihatnya.';

  @override
  String get ageVerificationCreationDescription =>
      'Untuk menggunakan kamera dan membuat konten, kamu harus berusia minimal 16 tahun.';

  @override
  String get ageVerificationAdultQuestion =>
      'Apakah kamu berusia 18 tahun atau lebih?';

  @override
  String get ageVerificationCreationQuestion =>
      'Apakah kamu berusia 16 tahun atau lebih?';

  @override
  String get ageVerificationNo => 'Tidak';

  @override
  String get ageVerificationYes => 'Ya';

  @override
  String get navHome => 'Beranda';

  @override
  String get navExplore => 'Jelajahi';

  @override
  String get navInbox => 'Kotak Masuk';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'melaporkan bug';

  @override
  String get navMyProfile => 'Profilku';

  @override
  String get navNotifications => 'Notifikasi';

  @override
  String get navOpenCamera => 'Buka kamera';

  @override
  String get navExploreClassics => 'Klasik';

  @override
  String get navExploreTrending => 'Trending';

  @override
  String get navExploreForYou => 'Untukmu';

  @override
  String get navExploreLists => 'Daftar';

  @override
  String get routeErrorTitle => 'Kesalahan';

  @override
  String get routeInvalidHashtag => 'Hashtag tidak valid';

  @override
  String get routeInvalidConversationId => 'ID percakapan tidak valid';

  @override
  String get routeInvalidRequestId => 'ID permintaan tidak valid';

  @override
  String get routeInvalidListId => 'ID daftar tidak valid';

  @override
  String get routeInvalidUserId => 'ID pengguna tidak valid';

  @override
  String get routeInvalidVideoId => 'ID video tidak valid';

  @override
  String get routeInvalidSoundId => 'ID suara tidak valid';

  @override
  String get routeInvalidQuestion => 'Tautan pertanyaan tidak valid';

  @override
  String get routeInvalidCategory => 'Kategori tidak valid';

  @override
  String get routeNoVideosToDisplay => 'Tidak ada video untuk ditampilkan';

  @override
  String get routeGoHome => 'Ke beranda';

  @override
  String get routeInvalidProfileId => 'ID profil tidak valid';

  @override
  String get routeUnknownPath => 'Halaman itu tidak ada di aplikasi.';

  @override
  String get routeDefaultListName => 'Daftar';

  @override
  String get supportTitle => 'Pusat Bantuan';

  @override
  String get supportContactSupport => 'Hubungi Dukungan';

  @override
  String get supportAppealEmailSubject => 'Banding akun';

  @override
  String get supportAppealEmailBody =>
      'Mohon tinjau kembali keputusan terkait akun saya.\n\nUsername saya (opsional)\n\nApa yang terjadi';

  @override
  String get supportContactSupportSubtitle =>
      'Mulai percakapan atau lihat pesan sebelumnya';

  @override
  String get supportReportBug => 'Laporkan Bug';

  @override
  String get supportReportBugSubtitle => 'Masalah teknis dengan aplikasi';

  @override
  String get supportRequestFeature => 'Minta Fitur';

  @override
  String get supportRequestFeatureSubtitle =>
      'Sarankan perbaikan atau fitur baru';

  @override
  String get supportSaveLogs => 'Simpan Log';

  @override
  String get supportSaveLogsSubtitle =>
      'Ekspor log ke file untuk pengiriman manual';

  @override
  String get supportClearLogs => 'Hapus log';

  @override
  String get supportClearLogsSubtitle =>
      'Hapus log yang direkam dan mulai dari awal';

  @override
  String get supportClearLogsConfirmTitle => 'Hapus log yang direkam?';

  @override
  String get supportClearLogsConfirmButton => 'Hapus';

  @override
  String get supportLogsCleared => 'Log dihapus';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Pertanyaan & jawaban umum';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Membantu orang tua dan remaja membangun kebiasaan sehat online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => 'Cara kami menangani akun berdasarkan usia';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Pelajari tentang verifikasi dan keaslian';

  @override
  String get supportLoginRequired => 'Login untuk menghubungi dukungan';

  @override
  String get supportExportingLogs => 'Mengekspor log...';

  @override
  String get supportExportLogsFailed => 'Gagal mengekspor log';

  @override
  String get supportNoLogsToExport =>
      'Belum ada log — log dimulai dari awal setiap kali aplikasi dibuka. Ulangi langkah yang memicu masalah, lalu kembali tanpa memulai ulang aplikasi.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Log sudah diteruskan. Periksa aplikasi tempat kamu membagikannya.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Log disimpan ke $path';
  }

  @override
  String get supportRevealLogsAction => 'Tampilkan di folder';

  @override
  String get supportCouldNotOpenMessages => 'Tidak bisa membuka pesan dukungan';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Tidak bisa membuka $pageName';
  }

  @override
  String get reportWhyReporting => 'Kenapa kamu melaporkan konten ini?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine akan menindak laporan konten dalam 24 jam dengan menghapus konten dan mengeluarkan pengguna yang memberikan konten yang melanggar.';

  @override
  String get reportPrivateNotice =>
      'Laporan ini dikirim secara privat ke tim moderasi Divine. Laporannya tidak diposting ke publik.';

  @override
  String get reportIncludeMessageTitle => 'Sertakan pesan ini';

  @override
  String get reportIncludeMessageDescription =>
      'Tim moderasi Divine akan melihatnya. Pesannya tetap privat dan tidak diposting ke publik.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Pesan ini terlalu panjang untuk disertakan. Hapus centang “$optionTitle” lalu coba lagi.';
  }

  @override
  String get reportDetailsTooLong =>
      'Detail kamu terlalu panjang untuk dikirim. Persingkat lalu coba lagi.';

  @override
  String get reportBlockUser => 'Blokir pengguna ini';

  @override
  String get reportCancel => 'Batal';

  @override
  String get reportSubmit => 'Laporkan';

  @override
  String get reportSelectReason =>
      'Silakan pilih alasan untuk melaporkan konten ini';

  @override
  String get reportOtherRequiresDetails =>
      'Jelaskan masalahnya kalau memilih Lainnya';

  @override
  String get reportDetailsRequired => 'Jelaskan masalahnya';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Hanya teks — foto dan GIF tidak dapat dilampirkan di sini.';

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
  String get reportReasonSpam => 'Spam atau Konten Tidak Diinginkan';

  @override
  String get reportReasonSpamSubtitle =>
      'Konten yang tidak diinginkan atau berulang';

  @override
  String get reportReasonImpersonation => 'Penyamaran identitas';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Berpura-pura menjadi orang lain';

  @override
  String get reportReasonHarassment => 'Pelecehan, Perundungan, atau Ancaman';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Balasan atau sebutan berbahaya dan tidak diinginkan';

  @override
  String get reportReasonViolence => 'Konten Kekerasan atau Ekstremis';

  @override
  String get reportReasonViolenceSubtitle =>
      'Konten kekerasan, ekstremis, atau berbahaya';

  @override
  String get reportReasonSexualContent => 'Konten Seksual atau Dewasa';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Ketelanjangan, porno, atau konten eksplisit';

  @override
  String get reportReasonCopyright => 'Pelanggaran Hak Cipta';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Penggunaan kekayaan intelektual tanpa izin';

  @override
  String get reportReasonFalseInfo => 'Informasi Salah';

  @override
  String get reportReasonFalseInfoSubtitle => 'Klaim menyesatkan atau palsu';

  @override
  String get reportReasonChildSafety => 'Pelanggaran Keselamatan Anak';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Kekhawatiran umum tentang keselamatan anak di bawah umur';

  @override
  String get reportReasonCsam => 'Pelecehan seksual terhadap anak';

  @override
  String get reportReasonCsamSubtitle =>
      'Konten yang menggambarkan pelecehan seksual terhadap anak di bawah umur';

  @override
  String get reportReasonUnderageUser => 'Pengguna Tampak di Bawah 16 Tahun';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Pemilik akun tampak masih di bawah umur';

  @override
  String get reportReasonAiGenerated => 'Konten Dihasilkan AI';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Konten yang diduga dibuat oleh AI';

  @override
  String get reportReasonOther => 'Pelanggaran Kebijakan Lainnya';

  @override
  String get reportReasonOtherSubtitle =>
      'Pelanggaran yang tidak tercantum di atas';

  @override
  String get reportFailed => 'Gagal melaporkan konten. Silakan coba lagi.';

  @override
  String get reportReceivedTitle => 'Laporan disimpan';

  @override
  String get reportReceivedThankYou =>
      'Terima kasih sudah membantu menjaga Divine tetap aman.';

  @override
  String get reportReceivedReviewNotice =>
      'Kami akan mengirimkannya otomatis saat kamu terhubung ke internet. Tim kami akan meninjau laporanmu dan mengambil tindakan yang sesuai. Kamu mungkin menerima pembaruan via pesan langsung.';

  @override
  String get reportContactModeration => 'Kirim pesan ke tim moderasi';

  @override
  String get reportLearnMoreAt => 'Pelajari lebih lanjut di';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Tutup';

  @override
  String listVideoCount(int count) {
    return '$count video';
  }

  @override
  String listByAuthor(String name) {
    return 'oleh $name';
  }

  @override
  String get listDone => 'Selesai';

  @override
  String get listErrorLoading => 'Kesalahan memuat daftar';

  @override
  String get listCreateNewList => 'Buat Daftar Baru';

  @override
  String get listTypeSheetTitle => 'Daftar baru';

  @override
  String get listTypeVideoList => 'Daftar video';

  @override
  String get listTypePeopleList => 'Daftar orang';

  @override
  String get listNewPeopleList => 'Daftar orang baru';

  @override
  String get listNameLabel => 'Nama Daftar';

  @override
  String get listDescriptionLabel => 'Deskripsi (opsional)';

  @override
  String get listPrivateListSubtitle =>
      'Videonya tetap privat. Nama, deskripsi, tag, dan sampul tetap terlihat.';

  @override
  String get listVisibilityPublic => 'Publik';

  @override
  String get listVisibilityPrivate => 'Privat';

  @override
  String get profileListsEmpty =>
      'Belum ada daftar. Bikin satu untuk loop yang mau kamu simpan bareng.';

  @override
  String get seriesCoverLabel => 'Sampul';

  @override
  String get seriesCoverPickerTitle => 'Pilih sampul';

  @override
  String get seriesEditInfoAction => 'Edit info seri';

  @override
  String get seriesNameLabel => 'Nama Seri';

  @override
  String get seriesMakePublicSubtitle => 'Biar orang lain bisa lihat seri ini';

  @override
  String get seriesSaveVideoAction => 'Simpan jadi satu video';

  @override
  String get seriesSaveVideoBody =>
      'Semua episodemu berurutan, dalam satu video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Saat ini hanya $available dari $total episode yang tersedia. Yang lain tidak akan ada di video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Mengunduh episode: $done dari $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Menggabungkan episodemu';

  @override
  String get seriesSaveVideoKeepOpen =>
      'Biarkan Divine tetap terbuka sampai selesai.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Tidak bisa mengunduh semua episode. Periksa koneksimu dan coba lagi.';

  @override
  String get seriesSaveVideoFailed =>
      'Tidak bisa menyimpan serimu jadi satu video. Coba lagi.';

  @override
  String get seriesEditVideoAction => 'Edit sebelum menyimpan';

  @override
  String get seriesEditVideoPreparing => 'Menyiapkan episodemu';

  @override
  String get seriesEditVideoFailed =>
      'Tidak bisa membuka serimu di editor. Coba lagi.';

  @override
  String get seriesDeleteAction => 'Hapus seri';

  @override
  String get seriesDeleteConfirmTitle => 'Hapus seri?';

  @override
  String get seriesDeleteConfirmBody =>
      'Ini menghapus seri dari relay. Video di dalam seri tidak akan dihapus.';

  @override
  String get seriesDeleteFailed => 'Tidak bisa menghapus seri';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Saat kamu menyimpan, sampul pilihanmu akan dihapus. Cuma kamu yang bisa lihat daftar episode. Nama, deskripsi, dan tag tetap terlihat.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Saat kamu menyimpan, sampul pilihanmu akan dihapus. Daftar episode dienkripsi jadi cuma kamu yang bisa melihatnya. Nama, deskripsi, dan tag tetap terlihat, dan salinan yang sudah dibagikan bisa tetap ada.';

  @override
  String get seriesEditTitle => 'Edit seri';

  @override
  String get listEditTitle => 'Edit daftar';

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
  String get listShareButton => 'Bagikan';

  @override
  String get listManageButton => 'Kelola';

  @override
  String get peopleListsManagePeopleButton => 'Kelola orang';

  @override
  String get listShareFailed => 'Daftar ini gagal dibagikan. Coba lagi.';

  @override
  String get listSave => 'Simpan';

  @override
  String get listContinue => 'Lanjut';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'Daftar ini gagal diperbarui. Coba lagi.';

  @override
  String get listMakePrivateTitle => 'Jadikan daftar ini privat?';

  @override
  String get listMakePrivateWarning =>
      'Videonya dienkripsi jadi cuma kamu yang bisa lihat. Nama, deskripsi, tag, dan sampul tetap terlihat, dan salinan yang sudah dibagikan bisa tetap ada.';

  @override
  String get listMakePublicTitle => 'Jadikan daftar ini publik?';

  @override
  String get listMakePublicWarning =>
      'Siapa pun yang punya tautannya bisa melihat daftar ini dan videonya.';

  @override
  String listShareSubject(String name) {
    return '$name di Divine';
  }

  @override
  String get listCreate => 'Buat';

  @override
  String get listCreateFailed => 'Gagal membuat daftar';

  @override
  String get keyManagementTitle => 'Kunci Nostr';

  @override
  String get keyManagementWhatAreKeys => 'Apa itu kunci Nostr?';

  @override
  String get keyManagementExplanation =>
      'Identitas Nostr-mu adalah pasangan kunci kriptografis:\n\n• Kunci publikmu (npub) seperti username-mu - bagikan dengan bebas\n• Kunci privatmu (nsec) seperti kata sandimu - jaga kerahasiaannya!\n\nnsec-mu memungkinkanmu mengakses akunmu di aplikasi Nostr mana pun.';

  @override
  String get keyManagementImportTitle => 'Impor Kunci yang Ada';

  @override
  String get keyManagementImportSubtitle =>
      'Sudah punya akun Nostr? Tempel kunci privatmu (nsec) untuk mengaksesnya di sini.';

  @override
  String get keyManagementImportButton => 'Impor Kunci';

  @override
  String get keyManagementImportWarning =>
      'Ini akan mengganti kuncimu saat ini!';

  @override
  String get keyManagementBackupTitle => 'Backup Kuncimu';

  @override
  String get keyManagementBackupSubtitle =>
      'Simpan kunci privatmu (nsec) untuk menggunakan akunmu di aplikasi Nostr lain.';

  @override
  String get keyManagementCopyNsec => 'Salin Kunci Privatku (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Jangan pernah bagikan nsec-mu ke siapa pun!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Kuncimu tersimpan di layanan login Divine, bukan di perangkat ini. Konfirmasi kata sandimu dan kami akan mengambilnya.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Kuncimu disimpan oleh layanan login Divine. Masukkan kata sandi akunmu dan kami akan mengambilnya.';

  @override
  String get keyManagementKeycastCopyKey => 'Salin kunci';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Perangkatmu memblokir penyalinan, jadi kuncimu tidak sampai ke papan klip.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Kata sandi tidak cocok. Coba lagi.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Terlalu banyak percobaan. Tutup ini dan mulai lagi.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Terlalu banyak permintaan kunci. Tunggu beberapa menit lalu coba lagi.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Sesimu telah berakhir. Masuk lagi untuk menyalin kuncimu.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Verifikasi alamat emailmu sebelum menyalin kunci.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine mengelola kunci akun ini, jadi kunci tidak bisa disalin di sini.';

  @override
  String get keyManagementKeycastNoKey =>
      'Tidak ada kunci yang tercatat untuk akun ini.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Layanan login tidak dapat dihubungi. Silakan coba lagi.';

  @override
  String get keyManagementRestrictedTitle => 'Kuncimu dikelola oleh Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Demi keamanan akunmu, pencadangan kunci dan impor kunci lain tidak tersedia di sini.';

  @override
  String get keyManagementPasteKey => 'Silakan tempel kunci privatmu';

  @override
  String get keyManagementInvalidFormat =>
      'Format kunci tidak valid. Harus dimulai dengan \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Impor Kunci Ini?';

  @override
  String get keyManagementConfirmImportBody =>
      'Ini akan mengganti identitasmu saat ini dengan yang diimpor.\n\nKunci saat ini akan hilang kecuali kamu sudah mem-backup-nya.';

  @override
  String get keyManagementImportConfirm => 'Impor';

  @override
  String get keyManagementImportSuccess => 'Kunci berhasil diimpor!';

  @override
  String get keyManagementImportFailed =>
      'Gagal mengimpor kunci. Silakan coba lagi.';

  @override
  String get keyManagementExportSuccess =>
      'Kunci privat disalin ke clipboard!\n\nSimpan di tempat yang aman.';

  @override
  String get keyManagementExportFailed =>
      'Gagal mengekspor kunci. Silakan coba lagi.';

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
  String get keyManagementYourPublicKeyLabel => 'Kunci publikmu (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Salin kunci publik';

  @override
  String get keyManagementPublicKeyCopied => 'Kunci publik tersalin';

  @override
  String get saveOriginalSavedToCameraRoll => 'Disimpan ke Camera Roll';

  @override
  String get saveOriginalShare => 'Bagikan';

  @override
  String get saveOriginalDone => 'Selesai';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Butuh Akses Foto';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Untuk menyimpan video, izinkan akses Foto di Pengaturan.';

  @override
  String get saveOriginalOpenSettings => 'Buka Pengaturan';

  @override
  String get saveOriginalNotNow => 'Nanti Saja';

  @override
  String get saveOriginalDownloadFailed => 'Unduhan Gagal';

  @override
  String get saveOriginalDismiss => 'Tutup';

  @override
  String get saveOriginalDownloadingVideo => 'Mengunduh Video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Menyimpan ke Camera Roll';

  @override
  String get saveOriginalFetchingVideo => 'Mengambil video dari jaringan...';

  @override
  String get saveOriginalSavingVideo =>
      'Menyimpan video asli ke camera roll-mu...';

  @override
  String get soundTitle => 'Suara';

  @override
  String get soundOriginalSound => 'Suara asli';

  @override
  String get soundSourceVideo => 'Video sumber';

  @override
  String get soundNoVideosYet => 'Belum ada video';

  @override
  String get soundBeFirstToUse => 'Jadilah yang pertama memakai suara ini!';

  @override
  String get soundFailedToLoadVideos => 'Gagal memuat video';

  @override
  String get soundRetry => 'Coba Lagi';

  @override
  String get soundVideosUnavailable => 'Video tidak tersedia';

  @override
  String get soundCouldNotLoadDetails => 'Tidak bisa memuat detail video';

  @override
  String get soundPreview => 'Pratinjau';

  @override
  String get soundStop => 'Berhenti';

  @override
  String get soundUseSound => 'Pakai Suara';

  @override
  String get soundNoVideoCount => 'Belum ada video';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count video';
  }

  @override
  String get soundUnableToPreview =>
      'Tidak bisa pratinjau suara - tidak ada audio tersedia';

  @override
  String get soundPreviewFailed =>
      'Gagal memutar pratinjau. Silakan coba lagi.';

  @override
  String get soundViewSource => 'Lihat sumber';

  @override
  String get soundCreditEdited => 'diedit';

  @override
  String get soundCloseTooltip => 'Tutup';

  @override
  String get legalTitle => 'Legal';

  @override
  String get legalTermsOfService => 'Ketentuan Layanan';

  @override
  String get legalTermsOfServiceSubtitle => 'Syarat dan ketentuan penggunaan';

  @override
  String get legalPrivacyPolicy => 'Kebijakan Privasi';

  @override
  String get legalPrivacyPolicySubtitle => 'Bagaimana kami menangani datamu';

  @override
  String get legalSafetyStandards => 'Standar Keamanan';

  @override
  String get legalSafetyStandardsSubtitle => 'Pedoman komunitas dan keamanan';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Kebijakan hak cipta dan takedown';

  @override
  String get legalOpenSourceLicenses => 'Lisensi Open Source';

  @override
  String get legalOpenSourceLicensesSubtitle => 'Atribusi paket pihak ketiga';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Tidak bisa membuka $pageName';
  }

  @override
  String get categoryAction => 'Aksi';

  @override
  String get categoryAdventure => 'Petualangan';

  @override
  String get categoryAnimals => 'Hewan';

  @override
  String get categoryAnimation => 'Animasi';

  @override
  String get categoryArchitecture => 'Arsitektur';

  @override
  String get categoryArt => 'Seni';

  @override
  String get categoryAutomotive => 'Otomotif';

  @override
  String get categoryAwardShow => 'Ajang Penghargaan';

  @override
  String get categoryAwards => 'Penghargaan';

  @override
  String get categoryBaseball => 'Bisbol';

  @override
  String get categoryBasketball => 'Basket';

  @override
  String get categoryBeauty => 'Kecantikan';

  @override
  String get categoryBeverage => 'Minuman';

  @override
  String get categoryCars => 'Mobil';

  @override
  String get categoryCelebration => 'Perayaan';

  @override
  String get categoryCelebrities => 'Selebriti';

  @override
  String get categoryCelebrity => 'Selebriti';

  @override
  String get categoryCityscape => 'Pemandangan Kota';

  @override
  String get categoryComedy => 'Komedi';

  @override
  String get categoryConcert => 'Konser';

  @override
  String get categoryCooking => 'Memasak';

  @override
  String get categoryCostume => 'Kostum';

  @override
  String get categoryCrafts => 'Kerajinan';

  @override
  String get categoryCrime => 'Kriminal';

  @override
  String get categoryCulture => 'Budaya';

  @override
  String get categoryDance => 'Tari';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Pendidikan';

  @override
  String get categoryEmotional => 'Emosional';

  @override
  String get categoryEmotions => 'Emosi';

  @override
  String get categoryEntertainment => 'Hiburan';

  @override
  String get categoryEvent => 'Acara';

  @override
  String get categoryFamily => 'Keluarga';

  @override
  String get categoryFans => 'Penggemar';

  @override
  String get categoryFantasy => 'Fantasi';

  @override
  String get categoryFashion => 'Mode';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Kebugaran';

  @override
  String get categoryFood => 'Makanan';

  @override
  String get categoryFootball => 'Football';

  @override
  String get categoryFurniture => 'Furnitur';

  @override
  String get categoryGaming => 'Game';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Perawatan Diri';

  @override
  String get categoryGuitar => 'Gitar';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Kesehatan';

  @override
  String get categoryHockey => 'Hoki';

  @override
  String get categoryHoliday => 'Liburan';

  @override
  String get categoryHome => 'Rumah';

  @override
  String get categoryHomeImprovement => 'Renovasi Rumah';

  @override
  String get categoryHorror => 'Horor';

  @override
  String get categoryHospital => 'Rumah Sakit';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Desain Interior';

  @override
  String get categoryInterview => 'Wawancara';

  @override
  String get categoryKids => 'Anak-anak';

  @override
  String get categoryLifestyle => 'Gaya Hidup';

  @override
  String get categoryMagic => 'Sulap';

  @override
  String get categoryMakeup => 'Makeup';

  @override
  String get categoryMedical => 'Medis';

  @override
  String get categoryMusic => 'Musik';

  @override
  String get categoryMystery => 'Misteri';

  @override
  String get categoryNature => 'Alam';

  @override
  String get categoryNews => 'Berita';

  @override
  String get categoryOutdoor => 'Luar Ruang';

  @override
  String get categoryParty => 'Pesta';

  @override
  String get categoryPeople => 'Orang';

  @override
  String get categoryPerformance => 'Pertunjukan';

  @override
  String get categoryPets => 'Hewan Peliharaan';

  @override
  String get categoryPolitics => 'Politik';

  @override
  String get categoryPrank => 'Prank';

  @override
  String get categoryPranks => 'Prank';

  @override
  String get categoryRealityShow => 'Reality Show';

  @override
  String get categoryRelationship => 'Hubungan';

  @override
  String get categoryRelationships => 'Hubungan';

  @override
  String get categoryRomance => 'Romansa';

  @override
  String get categorySchool => 'Sekolah';

  @override
  String get categoryScienceFiction => 'Fiksi Ilmiah';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Belanja';

  @override
  String get categorySkateboarding => 'Skateboard';

  @override
  String get categorySkincare => 'Perawatan Kulit';

  @override
  String get categorySoccer => 'Sepak Bola';

  @override
  String get categorySocialGathering => 'Pertemuan Sosial';

  @override
  String get categorySocialMedia => 'Media Sosial';

  @override
  String get categorySports => 'Olahraga';

  @override
  String get categoryTalkShow => 'Talk Show';

  @override
  String get categoryTech => 'Tek';

  @override
  String get categoryTechnology => 'Teknologi';

  @override
  String get categoryTelevision => 'Televisi';

  @override
  String get categoryToys => 'Mainan';

  @override
  String get categoryTransportation => 'Transportasi';

  @override
  String get categoryTravel => 'Jalan-jalan';

  @override
  String get categoryUrban => 'Urban';

  @override
  String get categoryViolence => 'Kekerasan';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Gulat';

  @override
  String get profileSetupUploadStaged =>
      'Diunggah — ketuk Simpan untuk menerapkan';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName diblokir';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName tidak diblokir lagi';
  }

  @override
  String get inboxRemovedConversation => 'Percakapan dihapus';

  @override
  String get inboxRestorePausedTitle =>
      'Sebagian chat belum selesai dipulihkan';

  @override
  String get conversationRestorePausedTitle =>
      'Chat ini belum selesai dipulihkan';

  @override
  String get inboxRestoreRetryAction => 'Coba lagi';

  @override
  String get inboxRestoringMessages => 'Memulihkan pesan Anda…';

  @override
  String get inboxEmptyTitle => 'Belum ada pesan';

  @override
  String get inboxEmptySubtitle => 'Tombol + tidak menggigit kok.';

  @override
  String get inboxLoadErrorTitle => 'Pesan gagal dimuat';

  @override
  String get inboxLoadErrorSubtitle => 'Periksa koneksimu dan coba lagi.';

  @override
  String get inboxFilterAll => 'Semua';

  @override
  String get inboxFilterUnread => 'Belum dibaca';

  @override
  String get dmBlockedThreadTitle => 'Kamu memblokir akun ini';

  @override
  String get dmBlockedThreadBody =>
      'Pesan tetap ada di sini agar kamu bisa membacanya atau membuat tangkapan layar. Buka blokir untuk membalas.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Kamu memblokir $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kamu memblokir $count orang di sini',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Pesan tetap ada di sini agar kamu bisa membacanya atau membuat tangkapan layar. Buka blokir dari profil mereka untuk membalas.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pesan mereka disembunyikan di sini. Mereka tetap bisa melihat apa yang kamu kirim.',
      one: 'Pesan orang ini disembunyikan di sini. Dia tetap bisa melihat apa yang kamu kirim.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mulai chat baru tanpa mereka',
      one: 'Mulai chat baru tanpa orang ini',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Pesan tersembunyi';

  @override
  String get dmHiddenMessageShowAction => 'Tampilkan';

  @override
  String get dmUnresolvedThreadTitle => 'Percakapan ini tidak dapat dimuat';

  @override
  String get dmUnresolvedThreadBody =>
      'Kembali, lalu buka lagi. Kamu bisa membalas setelah dimuat.';

  @override
  String get inboxFilterBlocked => 'Diblokir';

  @override
  String get inboxBlockedEmptyTitle => 'Tidak ada obrolan yang diblokir';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Akun yang kamu blokir muncul di sini.';

  @override
  String get inboxBlockedNoMessages => 'Tidak ada pesan';

  @override
  String get inboxUnreadEmptyTitle => 'Semua sudah kamu baca';

  @override
  String get inboxUnreadEmptySubtitle => 'Tidak ada pesan yang belum dibaca.';

  @override
  String get inboxSearchHint => 'Cari pesan';

  @override
  String get inboxSupportRowTitle => 'Moderasi Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Bug, moderasi, urusan akun — kami mendengarkan.';

  @override
  String get inboxSearchEmptyTitle => 'Tidak ada hasil';

  @override
  String get inboxSearchEmptySubtitle => 'Coba nama atau kata lain.';

  @override
  String inboxActionReport(String displayName) {
    return 'Laporkan $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Blokir $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Buka blokir $displayName';
  }

  @override
  String get inboxActionRemove => 'Hapus percakapan';

  @override
  String get inboxRemoveConfirmTitle => 'Hapus percakapan?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Ini menghapus percakapanmu dengan $displayName dari kotak masukmu. Jika dia mengirim pesan lagi, percakapan baru dimulai.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Hapus';

  @override
  String get inboxCollabInviteCardTitle => 'Undangan kolaborasi';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video tanpa judul';

  @override
  String get clickableTextViewVideoLink => 'Lihat video';

  @override
  String get messageExternalLinkDialogTitle => 'Buka tautan eksternal?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Tautan ini menuju situs eksternal dan mungkin tidak aman:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Buka';

  @override
  String get inboxCollabInviteCoPostButton => 'Posting bersama';

  @override
  String get inboxCollabInviteNotMineButton => 'Bukan milik saya';

  @override
  String get inboxCollabInvitePreviewTitle => 'Undangan posting bersama';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Undangan posting bersama dari $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Posting bersama menambahkan video ini ke timeline Anda sebagai kolaborasi.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Diterima';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Diabaikan';

  @override
  String get inboxCollabInviteAcceptError => 'Tidak bisa menerima. Coba lagi.';

  @override
  String get inboxCollabInviteSentStatus => 'Undangan terkirim';

  @override
  String get inboxSharedVideoPreview => 'Membagikan video';

  @override
  String get inboxFileMessageFile => 'File';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable => 'Divine belum bisa membuka ini.';

  @override
  String get inboxFilePreviewFile => 'Mengirim file';

  @override
  String get inboxFilePreviewPhoto => 'Mengirim foto';

  @override
  String get inboxFilePreviewVideo => 'Mengirim video';

  @override
  String get inboxFilePreviewAudio => 'Mengirim pesan audio';

  @override
  String get inboxVoiceMessageLabel => 'Pesan suara';

  @override
  String get inboxVoiceMessagePlay => 'Putar pesan suara';

  @override
  String get inboxVoiceMessagePause => 'Jeda pesan suara';

  @override
  String get inboxVoiceMessageLoading => 'Memuat pesan suara';

  @override
  String get inboxVoiceMessagePosition => 'Posisi dalam pesan suara';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position dari $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Pesan suara ini gagal dimuat. Ketuk putar untuk mencoba lagi.';

  @override
  String get inboxVoiceMessageGone => 'Pesan suara ini sudah tidak tersedia.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Pesan suara ini tidak bisa diputar di sini.';

  @override
  String get inboxConversationCollabInvitePreview => 'Undangan kolaborasi';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Kamu diundang untuk berkolaborasi di $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Kamu diundang untuk berkolaborasi pada sebuah video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count undangan kolaborator tidak terkirim.',
      one: '1 undangan kolaborator tidak terkirim.',
    );
    return 'Video terposting, tapi $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Kami tidak tahu percakapan ini dengan siapa. Buka lagi dari kotak masuk.';

  @override
  String get dmSendBlockedMessage =>
      'Kamu hanya bisa mengirim pesan ke akun resmi Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Tidak ada yang membaca percakapan ini. Kirim pesan ke Divine Moderation saja.';

  @override
  String get dmDeleteRefusedMessage => 'Gagal menghapus untuk semua orang.';

  @override
  String get dmDeleteRefusedDetails =>
      'Beberapa orang mungkin masih dapat melihat pesan ini.';

  @override
  String get dmRetiredThreadClosedTitle => 'Percakapan ini sudah ditutup.';

  @override
  String get dmFormerModerationAccountName => 'Akun moderasi sebelumnya';

  @override
  String get dmNoteToSelfName => 'Saya';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Pemberitahuan Divine Moderation ini tidak dapat dihapus.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Kami memindahkan Divine Moderation ke akun baru. Akun ini tidak dibaca lagi.';

  @override
  String get dmRetiredThreadOpenSupport => 'Kirim pesan ke Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Pesan gagal dikirim';

  @override
  String get dmResendFailedMessage => 'Masih gagal dikirim';

  @override
  String get dmSendFailedSubtitle =>
      'Kirim ulang sekarang, atau berhenti mencoba.';

  @override
  String get dmSendFailedRetry => 'Coba Lagi';

  @override
  String get dmSendPartialMessage =>
      'Terkirim, tapi tidak tersinkron ke perangkat lainmu';

  @override
  String get dmConversationLoadError => 'Pesan tidak dapat dimuat';

  @override
  String get dmConversationTyping => 'Sedang mengetik…';

  @override
  String get dmMessageInputHint => 'Tulis sesuatu…';

  @override
  String get dmMessageBubbleSentHint => 'Pesan terkirim';

  @override
  String get dmMessageBubbleReceivedHint => 'Pesan diterima';

  @override
  String get dmMessageBubbleLongPressHint => 'Tindakan pesan';

  @override
  String get dmMessageBubbleFailedTapHint => 'Kirim ulang atau hapus pesan ini';

  @override
  String get dmMessageActionCopyText => 'Salin teks';

  @override
  String get dmMessageActionCopyVideoUrl => 'Salin URL video';

  @override
  String get dmMessageActionDeleteForEveryone => 'Hapus untuk semua orang';

  @override
  String get dmMessageActionReport => 'Laporkan';

  @override
  String get dmMessageActionRetrySend => 'Kirim ulang';

  @override
  String get dmMessageActionCancelSend => 'Berhenti mencoba';

  @override
  String get dmReactionAddCustomA11yLabel => 'Tambahkan reaksi emoji kustom';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Kirim pesan ke $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Balas diri sendiri…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Balas reel ini';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Menjawab pertanyaanmu: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Kamu menjawab: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Jawab dengan video';

  @override
  String get dmReelReplyViewChat => 'Lihat obrolan';

  @override
  String get dmReelReplySentAnnouncement => 'Balasan terkirim';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Bereaksi $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Tidak dapat mengirim';

  @override
  String get dmReelReplyUnverified => 'Tidak dapat memastikan terkirim';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Reaksimu: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name bereaksi dengan $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Mengirim reaksi: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Reaksi $emoji kamu tidak dapat dikirim. Ketuk dua kali untuk mencoba lagi';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Mencoba reaksi lagi';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Selesaikan penghapusan reaksi sebelumnya sebelum menambahkan reaksi lain.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reaksi';

  @override
  String get dmReactionsViewA11yLabel => 'Lihat siapa yang bereaksi';

  @override
  String get dmReactionRemoveAction => 'Hapus';

  @override
  String get dmReactionRetryAction => 'Coba lagi';

  @override
  String get dmFormatBold => 'Tebal';

  @override
  String get dmFormatItalic => 'Miring';

  @override
  String get dmFormatStrikethrough => 'Coret';

  @override
  String get dmFormatCode => 'Kode';

  @override
  String get dmStatusFailed => 'Gagal mengirim';

  @override
  String get dmStatusNotSentToEveryone => 'Tidak terkirim ke semua orang';

  @override
  String get dmStatusNotSent => 'Tidak terkirim';

  @override
  String get inboxConversationActionsSheetLabel => 'Tindakan percakapan';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Percakapan dengan $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Belum dibaca, Percakapan dengan $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Tampilkan tindakan percakapan';

  @override
  String get exploreSearchHint => 'Cari...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count video';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Gagal memperbarui langganan. Silakan coba lagi.';

  @override
  String get curatedListEmptyTitle => 'Belum ada video di daftar ini';

  @override
  String get curatedListEmptySubtitle =>
      'Tambahkan beberapa video untuk memulai';

  @override
  String get curatedListLoadingVideos => 'Memuat video...';

  @override
  String get curatedListFailedToLoad => 'Gagal memuat daftar';

  @override
  String get curatedListVideoNotAvailable => 'Video tidak tersedia';

  @override
  String get curatedListActionsTooltip => 'Tindakan daftar';

  @override
  String get curatedListDeleteConfirmTitle => 'Hapus daftar?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Ini menghapus daftar dari relay. Video di dalam daftar tidak akan dihapus.';

  @override
  String get curatedListDeletedSnack => 'Daftar dihapus';

  @override
  String get curatedListDeleteFailed => 'Tidak bisa menghapus daftar';

  @override
  String get peopleListsActionsTooltip => 'Tindakan daftar';

  @override
  String get listDeleteAction => 'Hapus daftar';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Hapus daftar?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Ini menghapus daftar untuk semua orang. Orang-orang di dalamnya tidak akan berhenti kamu ikuti.';

  @override
  String get peopleListsDeleteFailed => 'Tidak bisa menghapus daftar';

  @override
  String get commonRetry => 'Coba lagi';

  @override
  String get commonSomethingWentWrong => 'Terjadi kesalahan';

  @override
  String get commonDelete => 'Hapus';

  @override
  String get commonCancel => 'Batal';

  @override
  String get commonBack => 'Kembali';

  @override
  String get commonReload => 'Muat ulang';

  @override
  String get commonClose => 'Tutup';

  @override
  String get commonNotNow => 'Nanti Saja';

  @override
  String get commonLoading => 'Memuat';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Tidak dapat memperbarui sampul. Coba lagi.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Sampul diperbarui';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Posting tanpa kredensial konten?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Kami tidak dapat menambahkan kredensial konten ke video ini. Buat ulang untuk mencoba lagi, atau posting apa adanya.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Kredensial konten memerlukan koneksi internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Layanan kredensial konten tidak merespons. Ini bukan masalah koneksimu.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Buat ulang';

  @override
  String get videoMetadataC2paMissingSkip => 'Lewati';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Tidak ada kredensial konten di versi ini';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Versi Divine ini tidak dapat menyematkan kredensial konten di video kamu. Kamu tetap bisa mempostingnya seperti biasa.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Instal Divine dari Zapstore atau Google Play untuk menambahkan kredensial konten.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Instal Divine dari App Store untuk menambahkan kredensial konten.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animasi tidak terunduh';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Kami tidak bisa mengunduh animasi untuk $names. Coba lagi, atau lanjutkan dengan versi diam.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill => 'Pakai versi diam';

  @override
  String get videoMetadataLooksMissingTitle => 'Efek tidak terunduh';

  @override
  String get videoMetadataLooksMissingBody =>
      'Kami tidak bisa mengunduh salah satu efek di video ini. Coba lagi, atau lanjutkan tanpanya.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Lanjutkan tanpa efek';

  @override
  String get videoMetadataGenerationFailed => 'Pembuatan gagal';

  @override
  String get videoMetadataTags => 'Tag';

  @override
  String get videoMetadataExpiration => 'Kedaluwarsa';

  @override
  String get videoMetadataExpirationNotExpire => 'Tidak kedaluwarsa';

  @override
  String get videoMetadataExpirationOneDay => '1 hari';

  @override
  String get videoMetadataExpirationOneWeek => '1 minggu';

  @override
  String get videoMetadataExpirationOneMonth => '1 bulan';

  @override
  String get videoMetadataExpirationOneYear => '1 tahun';

  @override
  String get videoMetadataExpirationOneDecade => '1 dekade';

  @override
  String get videoMetadataContentWarnings => 'Peringatan Konten';

  @override
  String get videoEditorStickers => 'Stiker';

  @override
  String get trendingTitle => 'Trending';

  @override
  String get libraryDeleteConfirm => 'Hapus';

  @override
  String get libraryWebUnavailableHeadline =>
      'Perpustakaan ada di aplikasi seluler';

  @override
  String get libraryWebUnavailableDescription =>
      'Draf dan klip disimpan di perangkatmu — buka Divine di ponsel untuk mengelolanya.';

  @override
  String get librarySeriesGuideTitle => 'Cara kerja seri';

  @override
  String get librarySeriesIntro =>
      'Seri adalah kumpulan videomu yang bisa ditonton orang lain secara berurutan.';

  @override
  String get librarySeriesVisibility =>
      'Nama dan deskripsi serimu bisa dilihat siapa saja, bahkan sebelum kamu menambahkan episode pertama.';

  @override
  String get librarySeriesAddHelp =>
      'Pilih video yang sudah kamu posting sesuai urutan putar yang kamu mau. Kalau kamu memindahkan video ke seri lain, video itu akan keluar dari seri pertama.';

  @override
  String get librarySeriesPostHelp =>
      'Pilih seri di “Detail postingan”. Draf baru menjadi episode saat kamu mempostingnya.';

  @override
  String get librarySeriesManageHelp =>
      'Ketuk seri untuk mengedit detailnya. Kalau kamu mengeluarkan episode dari seri, videonya tetap ada di profilmu.';

  @override
  String get librarySeriesOrderHelp =>
      'Seret enam titik di samping episode untuk memindahkannya, lalu ketuk tanda centang untuk menyimpan perubahan. Video pertama adalah episode 1.';

  @override
  String get librarySeriesSignIn => 'Masuk untuk membuat dan mengelola seri.';

  @override
  String get librarySeriesEdit => 'Edit seri';

  @override
  String get libraryNoDraftsForSeries => 'Tidak ada draf yang bisa ditambahkan';

  @override
  String get librarySeriesAddDrafts => 'Tambah draf';

  @override
  String get libraryTabDrafts => 'Draf';

  @override
  String get libraryTabClips => 'Klip';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Dari orang lain';

  @override
  String get libraryScheduledSectionTitle => 'Terjadwal';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Tayang $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Menunggu server';

  @override
  String get libraryScheduledBadgeFailed => 'Nggak tayang';

  @override
  String get libraryScheduledBadgeUploading => 'Mengunggah';

  @override
  String get libraryScheduledRemoteTitle => 'Dijadwalkan di perangkat lain';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Aksi lain untuk $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Ubah waktu';

  @override
  String get libraryScheduledActionPublishNow => 'Posting sekarang';

  @override
  String get libraryScheduledActionRetry => 'Coba lagi';

  @override
  String get libraryScheduledActionCancel => 'Batalkan posting';

  @override
  String get libraryScheduledCancelTitle => 'Batalkan posting ini?';

  @override
  String get libraryScheduledCancelMessage =>
      'Balik lagi ke draf kamu. Nggak ada yang dipublikasikan.';

  @override
  String get libraryScheduledCancelConfirm => 'Ya, batalkan';

  @override
  String get libraryScheduledCancelKeep => 'Biarkan';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Dibatalkan. Sudah balik ke draf kamu.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Dipindah ke waktu baru.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Diposting.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Mencoba lagi.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Telat — yang itu sudah tayang.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Nggak bisa menghubungi relay. Coba lagi sebentar.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Nggak berhasil. Coba lagi.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Hapus klip terpilih';

  @override
  String get libraryCloseSemanticLabel => 'Tutup pustaka';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Berhenti memilih klip';

  @override
  String get librarySelectClipsSemanticLabel => 'Pilih klip';

  @override
  String get libraryGridSizeLabel => 'Ukuran kisi';

  @override
  String get libraryDisplayOptionsLabel => 'Urutan & ukuran kisi';

  @override
  String get libraryMoreActionsSemanticLabel => 'Tindakan pustaka lainnya';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolom',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Pilih';

  @override
  String get librarySortNewestCreation => 'Paling baru dibuat';

  @override
  String get librarySortOldestCreation => 'Paling lama dibuat';

  @override
  String get librarySortLongestClip => 'Klip terpanjang';

  @override
  String get librarySortShortestClip => 'Klip terpendek';

  @override
  String get librarySortSquareFirst => 'Persegi terlebih dahulu';

  @override
  String get librarySortVerticalFirst => 'Vertikal terlebih dahulu';

  @override
  String get libraryDeleteClipsWarning => 'Tindakan ini tidak bisa dibatalkan.';

  @override
  String get libraryPreparingVideo => 'Menyiapkan video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Buat video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip',
      one: '1 klip',
    );
    return '$_temp0 disimpan ke $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount tersimpan, $failureCount gagal';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Tidak bisa menyimpan ke $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Izin ditolak untuk $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Tambahkan klip dari galerimu';

  @override
  String get libraryGalleryImportExplainerTitle => 'Kembalikan klipmu';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Kamu hanya bisa mengembalikan klip yang kamu rekam dengan kamera Divine. Kami memverifikasi setiap klip dengan C2PA dulu, supaya tidak ada yang lain masuk ke klipmu.';

  @override
  String get libraryGalleryImportExplainerButton => 'Pilih klip';

  @override
  String get libraryGalleryImportTitle => 'Tambahkan dari galeri';

  @override
  String get libraryGalleryImportItemWaiting => 'Menunggu…';

  @override
  String get libraryGalleryImportItemChecking => 'Memeriksa…';

  @override
  String get libraryGalleryImportItemAdded => 'Ditambahkan ke klipmu';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'Sudah ada di klipmu';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Tidak dapat memastikan klip ini direkam dengan Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Tidak bisa dicek sekarang. Coba lagi nanti.';

  @override
  String get libraryGalleryImportDone => 'Selesai';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Simpan klip terpilih ke galerimu';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count klip disimpan tanpa buktinya, jadi tidak bisa kembali ke klipmu.',
      one: '1 klip disimpan tanpa buktinya, jadi tidak bisa kembali ke klipmu.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Detail';

  @override
  String get libraryGallerySaveWarningTitle => 'Disimpan tanpa bukti';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Hanya klip dengan bukti bahwa klip itu direkam dengan Divine yang bisa kembali dari galerimu. Salinan klip-klip ini disimpan tanpa bukti itu.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Buktinya tidak bisa ditambahkan sekarang, mungkin karena kamu sedang offline. Coba lagi untuk menyimpan salinan yang ada buktinya.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Klip stop-motion dibuat dari foto, dan foto tidak bisa membawa bukti.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Versi Divine ini tidak bisa menambahkan bukti ke klip.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Klip ini tidak punya bukti, dan Divine tidak bisa menambahkannya belakangan.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Disimpan dengan buktinya';

  @override
  String get libraryGallerySaveSigning => 'Menambahkan bukti ke klipmu…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Menyimpan klip $current dari $total…',
      one: 'Menyimpan klipmu…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dihapus',
      one: '1 klip dihapus',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Urungkan';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Akan dihapus otomatis dalam $daysLeft hari',
      one: 'Akan dihapus otomatis besok',
      zero: 'Akan dihapus otomatis hari ini',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Tidak bisa memuat draf';

  @override
  String get libraryCouldNotLoadClips => 'Tidak bisa memuat klip';

  @override
  String get libraryOpenErrorDescription =>
      'Ada masalah saat membuka perpustakaan. Coba lagi.';

  @override
  String get libraryNoDraftsYetTitle => 'Belum ada draf';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Video yang kamu simpan sebagai draf akan muncul di sini';

  @override
  String get libraryNoSavedClipsTitle => 'Belum ada klip tersimpan';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Klip orang lain yang kamu simpan akan muncul di sini.';

  @override
  String get libraryNoClipsYetTitle => 'Belum ada klip';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Klip video yang kamu rekam akan muncul di sini';

  @override
  String get libraryDraftDeletedSnackbar => 'Draf dihapus';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Gagal menghapus draf';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Draf diduplikat';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'Gagal menduplikat draf';

  @override
  String get libraryDraftInProgressBadge => 'Sedang berjalan';

  @override
  String get libraryDraftActionPost => 'Posting';

  @override
  String get libraryDraftActionEdit => 'Edit';

  @override
  String get libraryDraftActionDuplicate => 'Duplikat';

  @override
  String get libraryDraftActionConvertToClip => 'Ubah jadi klip';

  @override
  String get libraryDraftConvertingToClip => 'Mengubah jadi klip...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Draf diubah jadi klip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => 'Gagal mengubah draf';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Teks dan stiker di draf ini tidak bisa disiapkan. Buka di editor, lalu coba lagi.';

  @override
  String get libraryDraftActionShare => 'Bagikan draf';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Kirim draf yang bisa diedit ke $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Kamu membagikan klip asli dan riwayat edit. Penerima bisa melihat bagian yang kamu potong, mengedit salinannya, mempostingnya, atau mengirimkannya kembali.';

  @override
  String get libraryDraftShareFailed => 'Draf tidak dapat dikirim.';

  @override
  String get libraryDraftShareTooLarge => 'Draf terlalu besar untuk dikirim.';

  @override
  String get dmSharedDraft => 'Draf yang dibagikan';

  @override
  String get dmOpenDraft => 'Impor dan edit';

  @override
  String get dmDraftImportFailed => 'Draf tidak dapat diimpor.';

  @override
  String get libraryDraftSent => 'Draf terkirim';

  @override
  String get libraryDraftActionDelete => 'Hapus draf';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (salinan $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Hapus draf';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Yakin ingin menghapus \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Hapus klip';

  @override
  String get libraryDeleteClipMessage => 'Yakin ingin menghapus klip ini?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Klip masuk ke sampah dulu, jadi kamu masih bisa memulihkannya.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds dtk';
  }

  @override
  String get libraryRecordVideo => 'Rekam video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Klip video, $duration detik';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Diarsipkan. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Belum ada di galerimu. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Ada di galerimu tanpa kredensial konten. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Klip stop-motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Dipilih, nomor $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Tidak dipilih';

  @override
  String get videoClipSemanticHintDisabled => 'Dinonaktifkan';

  @override
  String get videoClipSemanticHintSelect => 'Ketuk untuk memilih';

  @override
  String get videoClipSemanticHintDeselect => 'Ketuk untuk membatalkan pilihan';

  @override
  String get videoClipSemanticHintPreview => 'Ketuk untuk pratinjau';

  @override
  String get routerInvalidCreator => 'Kreator tidak valid';

  @override
  String get routerInvalidHashtagRoute => 'Rute hashtag tidak valid';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Tidak dapat memuat video';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Tidak ada video di kategori ini';

  @override
  String get categoryGallerySortOptionsLabel => 'Opsi urutan kategori';

  @override
  String get categoryGallerySortHot => 'Populer';

  @override
  String get categoryGallerySortNew => 'Baru';

  @override
  String get categoryGallerySortClassic => 'Klasik';

  @override
  String get categoryGallerySortForYou => 'Untukmu';

  @override
  String get categoriesCouldNotLoadCategories => 'Tidak dapat memuat kategori';

  @override
  String get categoriesNoCategoriesAvailable => 'Tidak ada kategori tersedia';

  @override
  String get notificationsEmptyTitle => 'Belum ada aktivitas';

  @override
  String get notificationsEmptySubtitle =>
      'Saat orang berinteraksi dengan kontenmu, kamu akan melihatnya di sini';

  @override
  String get appsPermissionsTitle => 'Izin Integrasi';

  @override
  String get appsPermissionsRevoke => 'Cabut';

  @override
  String get appsPermissionsEmptyTitle => 'Tidak ada izin integrasi tersimpan';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Integrasi yang disetujui akan muncul di sini setelah kamu mengingat persetujuan akses.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName meminta persetujuanmu';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Aplikasi ini meminta akses lewat sandbox tervalidasi Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Asal';

  @override
  String get nostrAppPermissionMethod => 'Metode';

  @override
  String get nostrAppPermissionCapability => 'Kapabilitas';

  @override
  String get nostrAppPermissionEventKind => 'Jenis event';

  @override
  String get nostrAppPermissionAllow => 'Izinkan';

  @override
  String get appsDetailDefaultTitle => 'Aplikasi Terintegrasi';

  @override
  String get appsDetailNotFoundTitle => 'Integrasi tidak ditemukan';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Integrasi yang disetujui ini tidak lagi tersedia di Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Cara kerjanya';

  @override
  String get appsDetailHowItWorksBody =>
      'Ini adalah aplikasi pihak ketiga yang disetujui dan berjalan di dalam Divine. Divine hanya memberikan kemampuan yang sudah ditinjau untuk integrasi ini, dan memblokir navigasi keluar dari origin yang disetujui.';

  @override
  String get appsDetailAboutTitle => 'Tentang';

  @override
  String get appsDetailPrimaryOriginTitle => 'Origin utama';

  @override
  String get appsDetailApprovedOriginsTitle => 'Origin yang disetujui';

  @override
  String get appsDetailCapabilitiesTitle => 'Kemampuan yang tersedia';

  @override
  String get appsDetailAskBeforeTitle => 'Tanya sebelum';

  @override
  String get appsDetailOpenButton => 'Buka Integrasi';

  @override
  String get appsDetailNoneDeclared => 'Belum ada yang dideklarasikan';

  @override
  String get appsDirectoryTitle => 'Aplikasi Terintegrasi';

  @override
  String get appsDirectoryIntroTitle => 'Aplikasi pihak ketiga yang disetujui';

  @override
  String get appsDirectoryIntroBody =>
      'Aplikasi pihak ketiga yang disetujui dan berjalan di dalam Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'Tidak bisa memuat aplikasi terintegrasi';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Tarik untuk mencoba lagi integrasi yang disetujui.';

  @override
  String get appsDirectoryEmptyTitle => 'Belum ada integrasi yang disetujui';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Aplikasi pihak ketiga yang disetujui akan muncul di sini seiring Divine menambahkannya.';

  @override
  String get appsDirectoryRefresh => 'Segarkan';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Aplikasi Terintegrasi berjalan di Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Integrasi yang disetujui baru tersedia di perangkat seluler untuk saat ini.';

  @override
  String get appsSandboxUnavailableTitle => 'Integrasi tidak tersedia';

  @override
  String get appsSandboxUnavailableBody =>
      'Buka integrasi yang disetujui dari tab Aplikasi Terintegrasi supaya Divine bisa menerapkan kebijakan akses yang tepat.';

  @override
  String get appsSandboxLoadingTitle => 'Memuat integrasi';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Memeriksa integrasi yang disetujui sebelum diluncurkan.';

  @override
  String get appsSandboxBlockedTitle => 'Diblokir demi keamanan';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Integrasi ini mencoba keluar dari origin yang disetujui.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Tautan ke postingan disalin ke clipboard';

  @override
  String get shareCopiedEventJson => 'JSON event Nostr disalin ke clipboard';

  @override
  String get shareCopiedEventId => 'ID event Nostr disalin ke clipboard';

  @override
  String get authHeroTaglineAuthentic => 'Momen autentik.';

  @override
  String get authHeroTaglineHuman => 'Kreativitas manusia.';

  @override
  String get keyImportFailedToImport =>
      'Gagal mengimpor kunci atau menyambungkan bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL bunker tidak valid';

  @override
  String get keyImportInvalidFormat =>
      'Format tidak valid. Gunakan nsec..., hex, ncryptsec1..., atau bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Format nsec tidak valid. Seharusnya 63 karakter';

  @override
  String get keyImportKeyFieldLabel => 'Kunci privat atau URL bunker';

  @override
  String get keyImportKeyRequired =>
      'Silakan masukkan kunci privat atau URL bunker-mu';

  @override
  String get keyImportPasswordRequired =>
      'Silakan masukkan kata sandi untuk kunci terenkripsi ini';

  @override
  String get keyImportSecurityWarningBody =>
      'Jangan pernah membagikan kunci privatmu ke siapa pun. Kunci ini memberi akses penuh ke identitas Nostr-mu.';

  @override
  String get keyImportSecurityWarningTitle => 'Jaga kunci privatmu tetap aman!';

  @override
  String get keyImportSubtitle =>
      'Impor identitas Nostr yang sudah kamu punya dengan kunci privat atau URL bunker.';

  @override
  String get keyImportTitle => 'Impor identitas\nNostr-mu';

  @override
  String get commentAuthorYouIndicator => 'Kamu';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Lihat profil $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Hapus komentar';

  @override
  String get commentOptionsEditSemanticLabel => 'Edit komentar';

  @override
  String get commentOptionsFlagContentLabel => 'Tandai Konten';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Tandai konten ini';

  @override
  String get commentOptionsTitle => 'Opsi';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Kami masih mengerjakan impor komentar lama dari arsip. Belum siap sekarang.';

  @override
  String get commentsEmptyClassicVineTitle => 'Vine Klasik';

  @override
  String get commentsInputEditingLabel => 'Mengedit';

  @override
  String get commentsInputSemanticHint => 'Tambahkan komentar';

  @override
  String get commentsInputSemanticHintEdit => 'Edit komentar';

  @override
  String get commentsInputSemanticHintReply => 'Tambahkan balasan';

  @override
  String get commentsInputSemanticLabel => 'Input komentar';

  @override
  String get commentsInputSemanticLabelEdit => 'Input edit';

  @override
  String get commentsInputSemanticLabelReply => 'Input balasan';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Lihat profil $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Arsip Klasik sedang dimuat';

  @override
  String get classicsEmptyTitle => 'Tidak Ada Klasik yang Ditemukan';

  @override
  String get classicsErrorTitle => 'Gagal memuat Klasik';

  @override
  String get classicsUnavailableDescription =>
      'Klasik hanya tersedia saat terhubung ke relay Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Beralih ke relay yang mendukung Funnelcake di Pengaturan untuk mengakses arsip Klasik.';

  @override
  String get classicsUnavailableTitle => 'Klasik Tidak Tersedia';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Jadilah yang pertama memposting video dengan hashtag ini!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Tidak ada video untuk #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Ini mungkin butuh beberapa saat';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Memuat video tentang #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Tambahkan hashtag... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'Cek lagi nanti untuk konten baru';

  @override
  String get newDivinersTabEmptyTitle => 'Tidak ada video di Diviners Baru';

  @override
  String get latestVideosTabEmptyTitle => 'Tidak ada video di Terbaru';

  @override
  String get popularVideosContextTitle => 'Video Populer';

  @override
  String get popularVideosEmptySubtitle => 'Cek lagi nanti untuk konten baru';

  @override
  String get popularVideosEmptyTitle => 'Tidak ada video di Video Populer';

  @override
  String get popularVideosErrorTitle => 'Gagal memuat video yang sedang tren';

  @override
  String get popularVideosFeedSourceLabel => 'Sumber feed populer';

  @override
  String get trendingHashtagsLoading => 'Memuat hashtag...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Lihat video bertanda $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Pembuat video: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Deskripsi video: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Visi Divine adalah memberimu pilihan algoritma yang sesungguhnya. Alih-alih terkunci pada satu algoritma kotak hitam, kamu akan bisa memilih dari beberapa pendekatan rekomendasi:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Linimasa kronologis dari kreator yang kamu ikuti';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Ini menempatkanmu sebagai pengendali perhatianmu sendiri, bukan menyerahkannya ke platform. Kamu berhak tahu bagaimana feed-mu dikurasi dan punya kuasa untuk mengubahnya kapan pun kamu mau.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Feed kustom buatan komunitas untuk topik seperti musik, komedi, atau seni';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Feed \"Untukmu\" yang dipersonalisasi';

  @override
  String get forYouAlgorithmChoiceTitle => 'Algoritmamu, Pilihanmu';

  @override
  String get forYouAlgorithmChoiceTrending =>
      'Konten yang sedang tren dan populer';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Sinyal kuat — kamu cukup terlibat untuk menanggapi';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine memperhatikan cara kamu berinteraksi dengan konten untuk memahami apa yang kamu sukai. Setiap kali kamu menonton video, memberi reaksi, meninggalkan komentar, atau me-repost-nya, sistem mencatatnya.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Cara Kerjanya';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Tindakan berbeda menandakan tingkat minat yang berbeda:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Kalau kamu belum punya riwayat menonton, kami menampilkan campuran konten yang sedang populer dan tren bersama unggahan terbaru. Ini memberimu titik awal yang bagus untuk menjelajah.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Seiring kamu menonton, menyukai, dan terlibat dengan konten, rekomendasi perlahan jadi lebih personal. Seiring waktu, feed Untukmu memunculkan video dari kreator yang mungkin tak pernah kamu temukan sendiri.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Baru di Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Kami membangun sistem terbuka tempat pengembang bisa menerapkan algoritma mereka sendiri, dan kamu bisa memilih mana yang mau dipakai — atau memilih untuk tidak memakainya sama sekali.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Open Source & Transparan';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Sinyal sedang — cara cepat menunjukkan apresiasi';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reaksi';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Sinyal terkuat — berbagi dengan pengikutmu adalah dukungan yang kuat';

  @override
  String get forYouAlgorithmSubtitle =>
      'Ditenagai oleh Gorse, mesin rekomendasi open-source';

  @override
  String get forYouAlgorithmTitle => 'Algoritma Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Sinyal ringan — menandakan minat dasar';

  @override
  String get forYouEmptyDescription =>
      'Tonton dan sukai beberapa video untuk mendapat rekomendasi yang dipersonalisasi.';

  @override
  String get forYouEmptyTitle => 'Belum Ada Rekomendasi';

  @override
  String get forYouErrorTitle => 'Gagal memuat rekomendasi';

  @override
  String get forYouUnavailableDescription =>
      'Rekomendasi yang dipersonalisasi memerlukan koneksi ke Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Untukmu Tidak Tersedia';

  @override
  String get inboxConversationOptionsLabel => 'Opsi';

  @override
  String get inboxConversationViewProfileButton => 'Lihat profil';

  @override
  String get inboxMessageRequestsEmpty => 'Tidak ada permintaan pesan';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permintaan pesan, $count belum dibaca',
      zero: 'Permintaan pesan',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Permintaan pesan';

  @override
  String get inboxMessagesTab => 'Pesan';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Permintaan pesan dari $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Mengirim permintaan pesan';

  @override
  String get inboxRequestsMarkAllRead => 'Tandai semua permintaan sudah dibaca';

  @override
  String get inboxRequestsRemoveAll => 'Hapus semua permintaan';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Tolak dan hapus';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Permintaan $displayName ditolak';
  }

  @override
  String get messageRequestLoadFailed => 'Permintaan ini gagal dimuat.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count Pengikut';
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
      other: '$count pesan',
      one: '1 pesan',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Lihat pesan';

  @override
  String get messageRequestViewProfileButton => 'Lihat profil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName ingin mengirim pesan kepadamu, mereka mengirim $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Grup ini ingin mengirim pesan kepadamu, mereka mengirim $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Di grup ini';

  @override
  String get deleteAccountAccountChanged =>
      'Kamu beralih akun, jadi tidak ada yang dihapus. Buka lagi penghapusan untuk akun yang ingin kamu hapus.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Untuk konfirmasi, ketik:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Untuk konfirmasi, ketik username-mu:';

  @override
  String get deleteAccountConfirmationHint => 'Ketik DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => 'Ketik username-mu';

  @override
  String get deleteAccountDeleteAllContentButton => 'Hapus Semua Konten';

  @override
  String get accountDeletionRecoveryTitle => 'Akunmu sedang dihapus';

  @override
  String get accountDeletionRecoveryBody =>
      'Kami tidak bisa menyelesaikan penghapusan akunmu. Username-mu masih dipesan untukmu dan masih bisa dikembalikan.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Kembalikan username saya';

  @override
  String get accountDeletionProcessingBody =>
      'Penghapusan akunmu bisa memakan waktu hingga satu hari. Kamu bisa menutup aplikasi atau menggunakan akun lain sementara kami menyelesaikannya.';

  @override
  String get accountDeletionOverdueBody =>
      'Penghapusan akunmu memakan waktu lebih lama dari seharusnya. Hubungi dukungan dan kami akan menyelesaikannya.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Penghapusan akun lain masih diproses di perangkat ini. Tunggu hingga selesai sebelum menghapus akun ini.';

  @override
  String get accountDeletionCancellingBody =>
      'Kami sedang membatalkan penghapusanmu. Cek lagi sebelum kamu meninggalkan layar ini.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Kami belum bisa mengembalikan username-mu. Periksa koneksimu dan coba lagi.';

  @override
  String get accountDeletionUsernameRestored =>
      'Username-mu sudah dikembalikan. Akunmu tidak jadi dihapus.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Kami tidak bisa memeriksa status penghapusanmu. Periksa koneksimu dan coba lagi.';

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
      'Penghapusan akun sedang tidak tersedia. Tidak ada yang dihapus.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Kami tidak bisa menyelesaikan penghapusan akunmu. Coba lagi.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Konfirmasi Terakhir';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Permintaan penghapusan terkirim, tapi kuncimu mungkin belum sepenuhnya terhapus dari perangkat ini. Buka Pengaturan → Kunci Nostr → Hapus Kunci untuk mencoba lagi.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Permintaan penghapusan terkirim dan kamu keluar dari akun, tapi sebagian data lokal tidak bisa dihapus dari perangkat ini.';

  @override
  String get deleteAccountPreparingDeletion => 'Menyiapkan penghapusan...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total event';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Ini menghapus login lokal untuk akun ini dari perangkat ini. Ini tidak akan menghapus akun Divine atau identitas Nostr-mu.\n\nDraf dan klipmu tetap tersimpan di perangkat ini untuk akun ini. Kalau ini akun lokal terakhirmu, kamu akan kembali ke layar login.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Hapus dari perangkat';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Hapus akun ini dari perangkat ini?';

  @override
  String get deleteAccountReauthRequired =>
      'Masuk lagi untuk menghapus akunmu. Belum ada yang dihapus.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Permintaan penghapusan untuk postinganmu sudah dikirim, tapi kami belum bisa menyelesaikan penghapusan akunmu. Coba lagi sebentar lagi.';

  @override
  String get deleteAccountSuccess =>
      'Akun Divine-mu telah dihapus. Permintaan penghapusan telah dikirim untuk postingan Nostr-mu, tetapi beberapa relay, klien, atau cache mungkin masih menyimpan salinannya.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Penghapusan akun sudah diminta. Penghapusan beberapa postingan yang ada tidak bisa dikonfirmasi satu per satu.';

  @override
  String get deleteAccountWarningBody =>
      'Ini mengirim permintaan penghapusan untuk akun dan kontenmu, menghapus akun Divine-mu jika memungkinkan, dan mengeluarkanmu dari akun di perangkat ini. Beberapa relay, klien, dan indeks pencarian mungkin menyimpan salinan. Perangkat lain yang masih masuk tetap aktif sampai kamu menghapus kuncinya di sana. Draf dan klip yang tersimpan di perangkat ini untuk akun ini akan dihapus.';

  @override
  String get findPeopleNoContacts =>
      'Tidak ada kontak ditemukan.\nMulai ikuti orang untuk melihat mereka di sini.';

  @override
  String get geoBlockedCityLabel => 'Kota';

  @override
  String get geoBlockedCountryLabel => 'Negara';

  @override
  String get geoBlockedDefaultReason =>
      'Layanan ini tidak tersedia di wilayahmu karena regulasi setempat.';

  @override
  String get geoBlockedLegalNotice =>
      'Kami menghormati hukum dan regulasi setempatmu. Pembatasan ini berdasarkan lokasi alamat IP-mu.';

  @override
  String get geoBlockedRegionLabel => 'Wilayah';

  @override
  String get geoBlockedTitle => 'Layanan Tidak Tersedia';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Mencoba mengunggah lagi…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Simpan ke Draf';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Disimpan ke draf';

  @override
  String get uploadFailureSheetTitle => 'Unggahan Gagal';

  @override
  String get uploadFailureSheetTryAgainButton => 'Coba Lagi';

  @override
  String get videoEditorAudioImportAudio => 'Impor audio';

  @override
  String get videoEditorAudioImportFailed => 'Impor audio gagal.';

  @override
  String get publishErrorNotSignedIn =>
      'Silakan masuk untuk mempublikasikan video.';

  @override
  String get publishErrorNoRetry => 'Tidak ada unggahan untuk dicoba ulang.';

  @override
  String get publishErrorNoInternet =>
      'Tidak ada koneksi internet. Periksa Wi-Fi atau data selulermu dan coba lagi.';

  @override
  String get publishErrorServerUnreachable =>
      'Tidak dapat menjangkau server. Silakan coba lagi sebentar lagi.';

  @override
  String get publishErrorTimeout =>
      'Waktu unggah habis. Coba pakai koneksi yang lebih kuat atau video yang lebih kecil.';

  @override
  String get publishErrorTls =>
      'Koneksi aman gagal. Periksa jaringanmu—Wi-Fi publik bisa memblokir unggahan.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Server media ($serverName) tidak tersedia. Kamu bisa memilih yang lain di pengaturan.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'File video terlalu besar untuk server. Coba pangkas videonya atau turunkan kualitasnya.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Server media ($serverName) mengalami kesalahan internal. Kamu bisa memilih yang lain di pengaturan.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Server media ($serverName) sedang tidak aktif sementara. Coba lagi sebentar lagi atau pilih yang lain di pengaturan.';
  }

  @override
  String get publishErrorForbidden =>
      'Kamu tidak punya izin untuk mengunggah ke server ini.';

  @override
  String get publishErrorFileNotFound =>
      'File video tidak ditemukan. Mungkin sudah terhapus. Rekam ulang lalu coba lagi.';

  @override
  String get publishErrorLowStorage =>
      'Penyimpanan di perangkatmu tidak cukup. Kosongkan sedikit ruang lalu coba lagi.';

  @override
  String get publishErrorThumbnailFailed =>
      'Video berhasil diunggah, tapi thumbnail tidak bisa disiapkan. Silakan coba lagi.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Video berhasil diunggah, tapi posting tidak bisa dipublikasikan. Periksa pengaturan relay-mu dan coba lagi.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Video berhasil diunggah, tapi suaranya tidak diizinkan untuk dipakai ulang. Pilih suara lain untuk memposting.';

  @override
  String get publishErrorInterrupted =>
      'Unggahan ini terganggu. Mau coba lagi?';

  @override
  String get publishErrorAccountChanged =>
      'Video ini milik akun lain. Balik ke akun itu untuk mempostingnya.';

  @override
  String get publishErrorScheduleRejected =>
      'Relay nggak bisa menyimpan posting ini untuk nanti. Pilih waktu lain atau posting sekarang.';

  @override
  String get publishErrorGeneric => 'Terjadi kesalahan. Silakan coba lagi.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Episode ini sudah diposting, tapi belum masuk ke serimu. Coba lagi untuk menambahkannya.';

  @override
  String get publishErrorRateLimited =>
      'Terlalu banyak unggahan saat ini. Tunggu sebentar lalu coba lagi.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Sesi unggahanmu sudah berakhir. Silakan coba lagi.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine tidak punya izin untuk mengunggah. Periksa izin aplikasi di pengaturanmu dan coba lagi.';

  @override
  String get publishErrorOutOfMemory =>
      'Memori perangkatmu menipis. Tutup beberapa aplikasi lalu coba lagi.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Teks dan stiker di draf ini tidak bisa disiapkan. Buka di editor, lalu posting lagi.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Akunmu tidak bisa memposting stiker pertanyaan, karena jawabannya datang sebagai pesan pribadi. Hapus stikernya, lalu posting lagi.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Akunmu tidak bisa memposting stiker acara. Hapus stikernya, lalu posting lagi.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Perangkatmu tidak bisa mengekspor klip terlepas sebanyak ini sekaligus. Kembalikan beberapa ke timeline lalu coba lagi.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Perangkatmu tidak bisa mengekspor klip terlepas sebanyak ini sekaligus. Buka draf di editor, kembalikan beberapa ke timeline, lalu posting lagi.';

  @override
  String get publishErrorUnknownServer => 'Server tidak dikenal';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filter: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Tidak ada hasil untuk \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Lihat video bertanda $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Suara: $soundName oleh $creatorName. Ketuk untuk melihat detail suara.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Suara asli oleh $creatorName. Ketuk untuk memakai suara ini.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Suara: $soundName oleh $creatorName. Ketuk untuk melihat detail.';
  }

  @override
  String get soundDetailLoadError => 'Gagal memuat suara. Silakan coba lagi.';

  @override
  String get soundDetailNotFoundMessage => 'Suara ini tidak dapat ditemukan';

  @override
  String get soundDetailNotFoundTitle => 'Suara Tidak Ditemukan';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loop';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Audio dari video ini tidak tersedia secara terpisah.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Suara asli - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Orang ini pernah memposting Vine asli yang ditemukan Divine di arsip. Ini bukan lencana verifikasi akun.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Centang profil';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine memberikan centang ini kepada akun tim. Ini terpisah dari NIP-05, tautan akun terverifikasi, dan status OG Viner.';

  @override
  String get unfollowConfirmButton => 'Berhenti mengikuti';

  @override
  String get videoClipSaveFailed => 'Gagal menyimpan klip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Simpan ke $destination';
  }

  @override
  String get videoClipDelete => 'Hapus klip';

  @override
  String get bugReportSendReport => 'Kirim Laporan';

  @override
  String get supportSubjectRequiredLabel => 'Subjek *';

  @override
  String get supportPublicSubmissionTitle => 'Kiriman GitHub publik';

  @override
  String get supportPublicSubmissionMessage =>
      'Apa yang kamu tulis di sini, bersama info dasar perangkat seperti model ponsel dan versi aplikasimu, akan diposting di GitHub agar tim bisa menangani masalah di repositori publik kami. Akunmu dan log diagnostik aplikasi tetap privat di tim dukungan kami. Jangan sertakan apa pun yang tidak ingin kamu jadikan publik.';

  @override
  String get supportRequiredHelper => 'Wajib';

  @override
  String get supportFieldLimitReached =>
      'Itu panjang maksimalnya. Sisanya tidak ikut ditambahkan.';

  @override
  String get bugReportSubjectHint => 'Ringkasan singkat masalahnya';

  @override
  String get bugReportDescriptionRequiredLabel => 'Apa yang terjadi? *';

  @override
  String get bugReportDescriptionHint => 'Jelaskan masalah yang kamu temui';

  @override
  String get bugReportStepsLabel => 'Langkah Reproduksi';

  @override
  String get bugReportStepsHint => '1. Buka...\n2. Tap...\n3. Lihat error';

  @override
  String get bugReportExpectedBehaviorLabel => 'Perilaku yang Diharapkan';

  @override
  String get bugReportExpectedBehaviorHint => 'Apa yang seharusnya terjadi?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Info perangkat dan log akan disertakan otomatis.';

  @override
  String get bugReportProfileHoldTip =>
      'Pintasan: saat bilah bawah terlihat, tekan lama foto profilmu untuk melaporkan bug dari layar mana pun.';

  @override
  String get bugReportSuccessMessage =>
      'Terima kasih! Laporanmu sudah kami terima dan akan kami pakai untuk membuat Divine lebih baik.';

  @override
  String get bugReportAttachImages => 'Lampirkan gambar';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count dari $max gambar dipilih';
  }

  @override
  String get bugReportRemoveImage => 'Hapus gambar';

  @override
  String get bugReportUploadFailed =>
      'Kami gagal mengunggah gambar yang dipilih. Coba lagi atau kirim laporannya tanpa gambar.';

  @override
  String get bugReportSendFailed =>
      'Gagal mengirim laporan bug. Coba lagi nanti.';

  @override
  String get featureRequestSendRequest => 'Kirim Permintaan';

  @override
  String get featureRequestSubjectHint => 'Ringkasan singkat idemu';

  @override
  String get featureRequestDescriptionRequiredLabel =>
      'Apa yang kamu inginkan? *';

  @override
  String get featureRequestDescriptionHint => 'Jelaskan fitur yang kamu mau';

  @override
  String get featureRequestUsefulnessLabel => 'Bagaimana ini berguna?';

  @override
  String get featureRequestUsefulnessHint => 'Jelaskan manfaat dari fitur ini';

  @override
  String get featureRequestWhenLabel => 'Kapan kamu akan memakainya?';

  @override
  String get featureRequestWhenHint =>
      'Jelaskan situasi di mana ini akan membantu';

  @override
  String get featureRequestSuccessMessage =>
      'Terima kasih! Permintaan fiturmu sudah kami terima dan akan kami tinjau.';

  @override
  String get featureRequestSendFailed =>
      'Gagal mengirim permintaan fitur. Coba lagi nanti.';

  @override
  String get notificationFollowBack => 'Ikuti balik';

  @override
  String get followingTitle => 'Mengikuti';

  @override
  String followingTitleForName(String displayName) {
    return 'Yang Diikuti $displayName';
  }

  @override
  String get followingFailedToLoadList => 'Gagal memuat daftar mengikuti';

  @override
  String get followingEmptyTitle => 'Belum mengikuti siapa pun';

  @override
  String get followersTitle => 'Pengikut';

  @override
  String followersTitleForName(String displayName) {
    return 'Pengikut $displayName';
  }

  @override
  String get followersFailedToLoadList => 'Gagal memuat daftar pengikut';

  @override
  String get followersEmptyTitle => 'Belum ada pengikut';

  @override
  String get followersUpdateFollowFailed =>
      'Gagal memperbarui status follow. Coba lagi.';

  @override
  String get followersSortSemanticLabel => 'Urutkan pengikut';

  @override
  String get followingSortSemanticLabel => 'Urutkan yang diikuti';

  @override
  String get followSortTitle => 'Urutkan menurut';

  @override
  String get followSortSmart => 'Cerdas';

  @override
  String get followSortNewest => 'Terbaru dulu';

  @override
  String get followSortOldest => 'Terlama dulu';

  @override
  String get newMessageTitle => 'Pesan baru';

  @override
  String get newMessageFindPeople => 'Cari orang';

  @override
  String get newMessageNoContacts =>
      'Tidak ada kontak ditemukan.\nIkuti orang untuk melihat mereka di sini.';

  @override
  String get newMessageNoUsersFound => 'Pengguna tidak ditemukan';

  @override
  String get newMessageNewGroup => 'Grup baru';

  @override
  String get newMessageStartChat => 'Mulai chat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Itu batasnya: $count orang, termasuk kamu.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Akun tidak tersedia';

  @override
  String get userNotAvailableBody => 'Akun ini tidak tersedia saat ini.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Gagal menyimpan pengaturan. Silakan coba lagi.';

  @override
  String get blossomValidServerUrl =>
      'Masukkan URL server yang valid (contoh: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Pengaturan Blossom tersimpan';

  @override
  String get blossomSaveTooltip => 'Simpan';

  @override
  String get blossomAboutTitle => 'Tentang Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom adalah protokol penyimpanan media terdesentralisasi yang memungkinkanmu mengunggah video ke server kompatibel mana pun. Secara default, video diunggah ke server Blossom Divine. Aktifkan opsi di bawah untuk memakai server kustom.';

  @override
  String get blossomUseCustomServer => 'Pakai Server Blossom Kustom';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Video akan diunggah ke server Blossom kustommu';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Video kamu saat ini diunggah ke server Blossom Divine';

  @override
  String get blossomCustomServerUrl => 'URL Server Blossom Kustom';

  @override
  String get blossomCustomServerHelper =>
      'Masukkan URL server Blossom kustommu';

  @override
  String get blossomPopularServers => 'Server Blossom Populer';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL server Blossom harus pakai https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Gagal memperbarui pengaturan crosspost';

  @override
  String get blueskySignInRequired => 'Masuk untuk mengatur pengaturan Bluesky';

  @override
  String get blueskyPublishVideos => 'Publikasikan video ke Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Video kamu akan dipublikasikan ke Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Video kamu tidak akan dipublikasikan ke Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Video lamamu juga akan diposting';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Saat ini dinyalakan, Divine akan mulai mengirim video lamamu ke Bluesky, dari yang paling lama dulu, tanpa terburu-buru mengejar batas harian.';

  @override
  String get blueskyHandle => 'Handle Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Akun sudah disiapkan dan siap';

  @override
  String get blueskyStatusPending => 'Penyiapan akun sedang berjalan...';

  @override
  String get blueskyStatusFailed => 'Penyiapan akun gagal';

  @override
  String get blueskyStatusDisabled => 'Akun dinonaktifkan';

  @override
  String get blueskyStatusNotLinked => 'Belum ada akun Bluesky terhubung';

  @override
  String get blueskyUsernameRequired =>
      'Siapkan handle divine.video sebelum memposting ke Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Memposting ke Bluesky butuh handle namapengguna.divine.video yang sudah diklaim.';

  @override
  String get blueskyUsernameSyncPending =>
      'Handle Divine kamu sudah diklaim. Kami sedang menghubungkannya ke Bluesky — coba lagi sebentar lagi.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Kami tidak bisa memeriksa handle Divine kamu. Coba lagi.';

  @override
  String get blueskySetUpHandle => 'Siapkan';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Memposting ke Bluesky sementara tidak tersedia. Coba lagi.';

  @override
  String get searchSomethingWentWrong => 'Terjadi kesalahan';

  @override
  String get searchTryAgain => 'Coba lagi';

  @override
  String get searchForLists => 'Cari daftar';

  @override
  String get searchFindCuratedVideoLists => 'Temukan daftar video pilihan';

  @override
  String get searchEnterQuery => 'Masukkan kata pencarian';

  @override
  String get searchDiscoverSomethingInteresting =>
      'Temukan sesuatu yang menarik';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Orang';

  @override
  String get searchPeopleLoadingLabel => 'Memuat hasil orang';

  @override
  String get searchTagsSectionHeader => 'Tag';

  @override
  String get searchTagsLoadingLabel => 'Memuat hasil tag';

  @override
  String get searchVideosSectionHeader => 'Video';

  @override
  String get searchVideosLoadingLabel => 'Memuat hasil video';

  @override
  String get searchVideosSortOptionsLabel => 'Urutkan hasil video';

  @override
  String get searchVideosSortTrending => 'Hot';

  @override
  String get searchVideosSortLoops => 'Loop terbanyak';

  @override
  String get searchVideosSortEngagement => 'Paling banyak interaksi';

  @override
  String get searchVideosSortRecent => 'Terbaru';

  @override
  String get searchListsSectionHeader => 'Daftar';

  @override
  String get searchListsLoadingLabel => 'Memuat hasil daftar';

  @override
  String get cameraAgeRestriction =>
      'Kamu harus berusia 16 tahun atau lebih untuk membuat konten';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Relay bunker harus pakai wss:// (ws:// hanya boleh untuk localhost)';

  @override
  String get timeNow => 'sekarang';

  @override
  String timeShortMinutes(int count) {
    return '${count}m';
  }

  @override
  String timeShortHours(int count) {
    return '${count}j';
  }

  @override
  String timeShortDays(int count) {
    return '${count}h';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}mg';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}bl';
  }

  @override
  String timeShortYears(int count) {
    return '${count}th';
  }

  @override
  String get timeVerboseNow => 'Sekarang';

  @override
  String timeAgo(String time) {
    return '$time yang lalu';
  }

  @override
  String get timeToday => 'Hari ini';

  @override
  String get timeYesterday => 'Kemarin';

  @override
  String get timeJustNow => 'baru saja';

  @override
  String timeMinutesAgo(int count) {
    return '${count}m yang lalu';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}j yang lalu';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}h yang lalu';
  }

  @override
  String get draftTimeJustNow => 'Baru saja';

  @override
  String get contentLabelNudity => 'Ketelanjangan';

  @override
  String get contentLabelSexualContent => 'Konten Seksual';

  @override
  String get contentLabelPornography => 'Pornografi';

  @override
  String get contentLabelGraphicMedia => 'Media Grafis';

  @override
  String get contentLabelViolence => 'Kekerasan';

  @override
  String get contentLabelSelfHarm => 'Menyakiti Diri Sendiri/Bunuh Diri';

  @override
  String get contentLabelDrugUse => 'Penggunaan Narkoba';

  @override
  String get contentLabelAlcohol => 'Alkohol';

  @override
  String get contentLabelTobacco => 'Tembakau/Merokok';

  @override
  String get contentLabelGambling => 'Judi';

  @override
  String get contentLabelProfanity => 'Kata-kata Kasar';

  @override
  String get contentLabelHateSpeech => 'Ujaran Kebencian';

  @override
  String get contentLabelHarassment => 'Pelecehan';

  @override
  String get contentLabelFlashingLights => 'Cahaya Berkedip';

  @override
  String get contentLabelAiGenerated => 'Dibuat oleh AI';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Penipuan';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Menyesatkan';

  @override
  String get contentLabelSensitiveContent => 'Konten Sensitif';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName menyukai videomu';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName menyukai video yang menandaimu';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName menyukai komentarmu';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName menyukai komentarmu';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName mengomentari videomu';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName mulai mengikutimu';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName menyebutmu';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName membagikan ulang videomu';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName memposting vine baru';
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
      other: '$count vine kamu',
    );
    return '$actorName menambahkan $_temp0 ke $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName membalas komentar Anda';
  }

  @override
  String get notificationAndConnector => 'dan';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lainnya',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Kamu punya pembaruan baru';

  @override
  String get commentReplyToPrefix => 'Bls:';

  @override
  String get commentsErrorLoadFailed => 'Komentar gagal dimuat';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Masuk dulu untuk berkomentar';

  @override
  String get commentsErrorPostCommentFailed => 'Komentar gagal diposting';

  @override
  String get commentsErrorPostReplyFailed => 'Balasan gagal diposting';

  @override
  String get commentsErrorEditFailed => 'Komentar gagal diedit';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Masuk dulu untuk berinteraksi';

  @override
  String get commentsErrorVoteFailed => 'Gagal memberi suara pada komentar';

  @override
  String get commentsErrorBlockFailed => 'Pengguna gagal diblokir';

  @override
  String get commentsErrorDeleteFailed => 'Komentar gagal dihapus';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Komentar',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count baru';
  }

  @override
  String get commentsVideoReplyPending => 'Memposting…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Balasan video Anda sedang diposting';

  @override
  String get commentsSortRecent => 'Terbaru';

  @override
  String get commentsSortTop => 'Teratas';

  @override
  String get commentsSortSemanticLabel => 'Urutan komentar';

  @override
  String get commentsHiddenToggleSemanticLabel =>
      'Tampilkan komentar yang disembunyikan';

  @override
  String get commentsHiddenNotice =>
      'Kreator sengaja menyembunyikan komentar ini.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Kamu menyembunyikan komentar ini di Divine. Aplikasi dan situs lain mungkin masih menampilkannya, jadi laporkan apa pun yang berbahaya.';

  @override
  String get commentHiddenReportPrompt => 'Mau melaporkan komentar ini juga?';

  @override
  String get commentHiddenReportAction => 'Laporkan';

  @override
  String get commentHiddenByCreator => 'Disembunyikan oleh kreator';

  @override
  String get commentHiddenByYou => 'Disembunyikan olehmu';

  @override
  String get commentOptionsHideLabel => 'Sembunyikan komentar';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Sembunyikan komentar ini di videomu';

  @override
  String get commentOptionsShowLabel => 'Tampilkan komentar';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Tampilkan lagi komentar ini di videomu';

  @override
  String get commentsErrorModerationFailed =>
      'Gagal memperbarui komentar yang disembunyikan. Coba lagi.';

  @override
  String get commentReply => 'Balas';

  @override
  String get commentReplySemanticLabel => 'Balas komentar';

  @override
  String get commentUpvoteLabel => 'Beri suara positif untuk komentar';

  @override
  String get commentRemoveUpvoteLabel => 'Hapus suara positif';

  @override
  String get commentDownvoteLabel => 'Beri suara negatif untuk komentar';

  @override
  String get commentRemoveDownvoteLabel => 'Hapus suara negatif';

  @override
  String get commentsInputHint => 'Tambahkan komentar...';

  @override
  String get commentsInputHintEdit => 'Edit komentar...';

  @override
  String get commentsEmptyTitle => 'Belum ada komentar';

  @override
  String get commentsEmptySubtitle => 'Ayo mulai keramaiannya!';

  @override
  String get draftUntitled => 'Tanpa judul';

  @override
  String get contentWarningNone => 'Tidak ada';

  @override
  String get textBackgroundNone => 'Tidak ada';

  @override
  String get textBackgroundSolid => 'Solid';

  @override
  String get textBackgroundHighlight => 'Sorotan';

  @override
  String get textBackgroundTransparent => 'Transparan';

  @override
  String get textAlignLeft => 'Kiri';

  @override
  String get textAlignRight => 'Kanan';

  @override
  String get textAlignCenter => 'Tengah';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Kamera belum didukung di web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Pengambilan gambar dan perekaman kamera belum tersedia di versi web.';

  @override
  String get cameraPermissionBackToFeed => 'Kembali ke feed';

  @override
  String get cameraCouldNotStart => 'Tidak bisa memulai kamera';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine hanya merekam dengan kamera Mac atau iPhone kamu.\nKalau kamu punya MacBook, buka layarnya. Kalau tidak, dekatkan iPhone kamu, lalu coba lagi.';

  @override
  String get cameraUnsupportedPlatform =>
      'Kamera belum tersedia di platform ini.\nKamu tetap bisa menjelajah dan menonton video.';

  @override
  String get cameraPermissionErrorTitle => 'Kesalahan izin';

  @override
  String get cameraPermissionErrorDescription =>
      'Terjadi kesalahan saat memeriksa izin.';

  @override
  String get cameraPermissionRetry => 'Coba lagi';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Izinkan akses kamera & mikrofon';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Ini memungkinkan Anda merekam dan mengedit video langsung di aplikasi, tidak lebih.';

  @override
  String get cameraPermissionGoToSettings => 'Buka pengaturan';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Mengapa enam detik?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Klip pendek memberi ruang untuk spontanitas. Format 6 detik membantu kamu menangkap momen autentik saat terjadi.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Mengerti!';

  @override
  String get videoRecorderUploadTitle => 'Kenapa tidak ada unggahan?';

  @override
  String get videoRecorderUploadBody =>
      'Yang kamu lihat di Divine dibuat oleh manusia: mentah dan ditangkap pada momennya. Tidak seperti platform yang mengizinkan unggahan yang sangat diproduksi atau dihasilkan AI, kami memprioritaskan keaslian pengalaman kamera langsung.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Dengan menjaga kreasi tetap di dalam aplikasi, kami bisa lebih baik menjamin bahwa konten itu nyata dan tidak diedit. Kami tidak membuka unggahan dari galeri eksternal saat ini untuk melindungi keaslian itu dan menjaga komunitas kami bebas dari konten sintetis sebisa mungkin.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Beralih ke Capture atau Classic untuk merekam sesuatu yang nyata.';

  @override
  String get videoRecorderUploadLearnMore => 'Pelajari cara kerja verifikasi';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Kami menemukan pekerjaan yang belum selesai';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Apakah kamu ingin melanjutkan dari tempat kamu berhenti?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Ya, lanjutkan';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Tidak, mulai video baru';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Tidak dapat memulihkan draf kamu';

  @override
  String get videoRecorderStopRecordingTooltip => 'Hentikan perekaman';

  @override
  String get videoRecorderStartRecordingTooltip => 'Mulai merekam';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Merekam. Ketuk di mana saja untuk berhenti';

  @override
  String get videoRecorderTapToStartLabel =>
      'Ketuk di mana saja untuk mulai merekam';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Hapus klip terakhir';

  @override
  String get videoRecorderSwitchCameraLabel => 'Ganti kamera';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Rekam dengan kedua kamera';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Tukar kamera';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Beralih antara potret dan persegi';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zoom ke $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Ganti grid';

  @override
  String get videoRecorderSoundLockedHint =>
      'Klip kamu sudah disinkronkan dengan suara ini. Hapus klipnya untuk memilih suara lain.';

  @override
  String get videoRecorderClipDeletedMessage => 'Klip dipindahkan ke sampah';

  @override
  String get videoRecorderClipUndoLabel => 'Urungkan';

  @override
  String get libraryTrashEmptyTitle => 'Sampah kosong';

  @override
  String get libraryTrashEmptySubtitle =>
      'Klip yang dihapus tetap di sini selama 30 hari sebelum dihapus secara permanen.';

  @override
  String get libraryTrashRestoreLabel => 'Pulihkan';

  @override
  String get libraryTrashDeleteNowLabel => 'Hapus sekarang';

  @override
  String get libraryTrashEmptyAllLabel => 'Kosongkan sampah';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Hapus klip sekarang?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Ini langsung menghapus klip dari sampah.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Kosongkan sampah?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip',
      one: '1 klip',
    );
    return 'Ini langsung menghapus permanen $_temp0 dari sampah.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dipulihkan',
      one: 'Klip dipulihkan',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dihapus permanen',
      one: 'Klip dihapus permanen',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Tutup perekam video';

  @override
  String get videoRecorderContinueToEditorLabel => 'Lanjutkan ke editor video';

  @override
  String get videoRecorderCameraPreviewLabel => 'Pratinjau kamera';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Fokuskan kamera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Beralih ke mode $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Tidak dapat membuat video. Coba lagi.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sisa $count jepretan',
      zero: 'Tidak ada jepretan tersisa',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Ganti flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Timer siklus';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Ganti rasio aspek';

  @override
  String get videoRecorderRailFlashLabel => 'Flash';

  @override
  String get videoRecorderRailFlipLabel => 'Balik';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Rasio aspek';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Frame hantu';

  @override
  String get videoRecorderGhostFrameOff => 'Nonaktif';

  @override
  String get videoRecorderGhostFrameLastTake => 'Rekaman terakhir';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Lihat di mana rekaman terakhirmu berakhir, lalu lanjutkan tepat dari sana.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Awal loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Lihat frame pertama videomu dan akhiri di sana agar loop-nya mulus.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Kamera ganda';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Tampilkan opsi kamera';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Sembunyikan opsi kamera';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'Buka pengaturan kamera';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Pengaturan';

  @override
  String get videoRecorderCameraSettingsTitle => 'Pengaturan kamera';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Jendela bidik';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Grid';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Menampilkan garis yang membagi gambar menjadi tiga bagian';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Bagi tiga';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Bagi dua';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Menampilkan garis di tengah untuk layar terbagi';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Bagi empat';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Menampilkan garis yang membagi gambar menjadi empat bagian';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Kotak';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Menampilkan grid rapat dari kotak kecil';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Waterpas';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Menampilkan garis yang berubah hijau saat kamera lurus';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Eksposur';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Kecerahan';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'Kunci eksposur';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Menjaga kecerahan tetap sama di setiap klip';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Peningkat cahaya rendah';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Mencerahkan adegan gelap, tapi video bisa tampak patah-patah';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Gerak lambat';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Kecepatan normal';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Setengah kecepatan';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Seperempat kecepatan';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Seperdelapan kecepatan';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed pada $fps fps, tanpa suara';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Tidak tersedia selama ada audio yang ditambahkan';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Otomatis';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Eksposur manual';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Atur sendiri ISO dan kecepatan rana. Kecerahan, peningkat cahaya rendah, dan flash otomatis akan mati.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Kecepatan rana';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator detik';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Kunci fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Menjaga fokus di jarak saat ini';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Fokus manual';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Atur sendiri fokusnya. Tepi yang tajam menyala merah saat kamu menggeser.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Jarak';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Dekat';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Jauh';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'White balance';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Cahaya';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Otomatis';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Bohlam';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Neon';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Siang hari';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Berawan';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Kunci white balance';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Menjaga warna tetap sama di setiap klip';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Hanya dengan Otomatis';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'White balance manual';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Atur sendiri suhu warna dan semburat.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Tampilan';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Terlihat di editor, bukan di jendela bidik';

  @override
  String get videoRecorderFilterOriginal => 'Asli';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Tampilkan filter';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Pilih filter di samping tombol rekam, atau geser di jendela bidik';

  @override
  String get videoRecorderNextFilterAction => 'Filter berikutnya';

  @override
  String get videoRecorderPreviousFilterAction => 'Filter sebelumnya';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filter: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikrofon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Otomatis';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Kamera memilih mikrofonnya';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Mikrofon ponsel';

  @override
  String get videoRecorderMicrophoneWired => 'Kabel';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, merekam dengan kualitas lebih rendah';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Atur ulang semua';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Eksposur, fokus, dan white balance kembali ke otomatis saat kamu membalik kamera atau menutupnya.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilisasi';

  @override
  String get videoRecorderStabilizationModeOff => 'Nonaktif';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standar';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Sinematik';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Sinematik Diperluas';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Dioptimalkan untuk pratinjau';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Latensi rendah';

  @override
  String get videoRecorderStabilizationModeAuto => 'Otomatis';

  @override
  String get videoRecorderFlashValueOff => 'Nonaktif';

  @override
  String get videoRecorderFlashValueOn => 'Aktif';

  @override
  String get videoRecorderFlashValueAuto => 'Otomatis';

  @override
  String get videoRecorderTimerValueOff => 'Nonaktif';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 detik';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 detik';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 detik';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Persegi';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Vertikal';

  @override
  String get videoRecorderCameraValueFront => 'Kamera depan';

  @override
  String get videoRecorderCameraValueBack => 'Kamera belakang';

  @override
  String get videoRecorderLibraryEmptyLabel =>
      'Perpustakaan klip, tidak ada klip';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Buka perpustakaan klip, $clipCount klip',
      one: 'Buka perpustakaan klip, 1 klip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Buka perpustakaan stop-motion, $frameCount bingkai',
      zero: 'Buka perpustakaan stop-motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Kamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Buka kamera';

  @override
  String get videoEditorLibraryLabel => 'Perpustakaan';

  @override
  String get videoEditorTextLabel => 'Teks';

  @override
  String get videoEditorDrawLabel => 'Gambar';

  @override
  String get videoEditorCensorLabel => 'Sensor';

  @override
  String get videoEditorBlurLabel => 'Buramkan';

  @override
  String get videoEditorFilterLabel => 'Filter';

  @override
  String get videoEditorTuneLabel => 'Sesuaikan';

  @override
  String get videoEditorEffectsLabel => 'Efek';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Buka editor efek';

  @override
  String get videoEditorEffectNone => 'Tidak ada';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pikselasi';

  @override
  String get videoEditorEffectRgbSplit => 'Pisah RGB';

  @override
  String get videoEditorEffectTvStatic => 'Statis';

  @override
  String get videoEditorEffectPixelPulse => 'Denyut Piksel';

  @override
  String get videoEditorEffectOldFilm => 'Film Lawas';

  @override
  String get videoEditorEffectStrobe => 'Strobo';

  @override
  String get videoEditorEffectNegativeFlash => 'Kilat Negatif';

  @override
  String get videoEditorEffectVignette => 'Vignet';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch Blok';

  @override
  String get videoEditorEffectFilmGrain => 'Butiran Film';

  @override
  String get videoEditorEffectSignalInterference => 'Interferensi';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Guncang';

  @override
  String get videoEditorEffectZoomPulse => 'Denyut Zoom';

  @override
  String get videoEditorEffectMirror => 'Cermin';

  @override
  String get videoEditorEffectKaleidoscope => 'Kaleidoskop';

  @override
  String get videoEditorEffectSplitScreen => 'Layar Terbagi';

  @override
  String get videoEditorEffectWave => 'Gelombang';

  @override
  String get videoEditorEffectGlow => 'Pendar';

  @override
  String get videoEditorEffectEcho => 'Gema';

  @override
  String get videoEditorEffectTimeSplit => 'Waktu Terbelah';

  @override
  String get videoEditorEffectTimeMirror => 'Cermin Waktu';

  @override
  String get videoEditorEffectLenticular => 'Kartu Lentikular';

  @override
  String get videoEditorEffectLongExposure => 'Eksposur Panjang';

  @override
  String get videoEditorEffectMotionOnly => 'Hanya Gerakan';

  @override
  String get videoEditorEffectStutter => 'Patah-patah';

  @override
  String get videoEditorEffectTimeWarp => 'Distorsi Waktu';

  @override
  String get videoEditorEffectCloneTrail => 'Jejak Klon';

  @override
  String get videoEditorEffectTapeRewind => 'Putar Balik Kaset';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Sortir Piksel';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Peregangan Piksel';

  @override
  String get videoEditorEffectFisheye => 'Mata Ikan';

  @override
  String get videoEditorEffectPinch => 'Cubit';

  @override
  String get videoEditorEffectDrops => 'Tetesan';

  @override
  String get videoEditorEffectLightLeak => 'Kebocoran Cahaya';

  @override
  String get videoEditorEffectLightRays => 'Sinar Cahaya';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorfik';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Cahaya Jendela';

  @override
  String get videoEditorEffectSpotlight => 'Lampu Sorot';

  @override
  String get videoEditorEffectDisco => 'Disko';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Petir';

  @override
  String get videoEditorEffectLensFlare => 'Kilau lensa';

  @override
  String get videoEditorEffectPoliceLights => 'Lampu polisi';

  @override
  String get videoEditorEffectAurora => 'Aurora';

  @override
  String get videoEditorEffectFirelight => 'Cahaya api';

  @override
  String get videoEditorEffectBlackLight => 'Lampu UV';

  @override
  String get videoEditorEffectInstantPhoto => 'Foto instan';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Layar pecah';

  @override
  String get videoEditorEffectDigitalRain => 'Hujan digital';

  @override
  String get videoEditorEffectChalkboard => 'Papan kapur';

  @override
  String get videoEditorEffectUnderwater => 'Bawah air';

  @override
  String get videoEditorEffectBlackHole => 'Lubang hitam';

  @override
  String get videoEditorEffectInsectEye => 'Mata serangga';

  @override
  String get videoEditorEffectStarGlint => 'Kilau bintang';

  @override
  String get videoEditorEffectTilt3d => 'Kemiringan 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Jendela Macet';

  @override
  String get videoEditorEffectPixelDust => 'Debu Piksel';

  @override
  String get videoEditorEffectRobotVision => 'Penglihatan Robot';

  @override
  String get videoEditorEffectKnitted => 'Rajutan';

  @override
  String get videoEditorEffectLineRelief => 'Relief Garis';

  @override
  String get videoEditorEffectFunhouseMirror => 'Cermin Lucu';

  @override
  String get videoEditorEffectMirrorLake => 'Danau Cermin';

  @override
  String get videoEditorEffectFrost => 'Bunga Es';

  @override
  String get videoEditorEffectNeonFrame => 'Bingkai Neon';

  @override
  String get videoEditorEffectPassingCar => 'Mobil Lewat';

  @override
  String get videoEditorEffectPhotoRain => 'Hujan Foto';

  @override
  String get videoEditorEffectScratchArt => 'Seni Gores';

  @override
  String get videoEditorEffectVinyl => 'Piringan Hitam';

  @override
  String get videoEditorEffectSandstorm => 'Badai Pasir';

  @override
  String get videoEditorEffectSnow => 'Salju';

  @override
  String get videoEditorEffectConfetti => 'Konfeti';

  @override
  String get videoEditorEffectHearts => 'Hati';

  @override
  String get videoEditorEffectSparkles => 'Kilauan';

  @override
  String get videoEditorEffectRain => 'Hujan';

  @override
  String get videoEditorEffectLeaves => 'Daun';

  @override
  String get videoEditorEffectBlossoms => 'Kelopak';

  @override
  String get videoEditorEffectBubbles => 'Gelembung';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Not musik';

  @override
  String get videoEditorEffectStars => 'Bintang';

  @override
  String get videoEditorEffectFireflies => 'Kunang-kunang';

  @override
  String get videoEditorEffectEmbers => 'Bara';

  @override
  String get videoEditorEffectMoney => 'Uang';

  @override
  String get videoEditorEffectBalloons => 'Balon';

  @override
  String get videoEditorEffectEmojiRain => 'Hujan emoji';

  @override
  String get videoEditorEffectFireworks => 'Kembang api';

  @override
  String get videoEditorEffectFog => 'Kabut';

  @override
  String get videoEditorEffectButterflies => 'Kupu-kupu';

  @override
  String get videoEditorEffectFlames => 'Nyala api';

  @override
  String get videoEditorEffectShootingStars => 'Bintang jatuh';

  @override
  String get videoEditorEffectPaperPlanes => 'Pesawat kertas';

  @override
  String get videoEditorEffectStreamers => 'Pita kertas';

  @override
  String get videoEditorEffectDandelions => 'Dandelion';

  @override
  String get videoEditorEffectBats => 'Kelelawar';

  @override
  String get videoEditorEffectStarFlight => 'Terbang ke Bintang';

  @override
  String get videoEditorEffectColorPowder => 'Bubuk Warna';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-Shift';

  @override
  String get videoEditorEffectZoomBlur => 'Blur Zoom';

  @override
  String get videoEditorEffectSpinBlur => 'Blur Putar';

  @override
  String get videoEditorEffectHandheldSway => 'Goyang Kamera Genggam';

  @override
  String get videoEditorEffectSpeedLines => 'Garis Kecepatan';

  @override
  String get videoEditorEffectShockwave => 'Gelombang Kejut';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Detak Jantung';

  @override
  String get videoEditorEffectSlowZoom => 'Zoom Lambat';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Gelombang Energi';

  @override
  String get videoEditorEffectSmokeBurst => 'Ledakan Asap';

  @override
  String get videoEditorEffectComic => 'Komik';

  @override
  String get videoEditorEffectSwirl => 'Pusaran';

  @override
  String get videoEditorEffectRipple => 'Riak';

  @override
  String get videoEditorEffectFlutedGlass => 'Kaca Rusuk';

  @override
  String get videoEditorEffectFrostedGlass => 'Kaca Buram';

  @override
  String get videoEditorEffectTunnel => 'Terowongan';

  @override
  String get videoEditorEffectSpiralTunnel => 'Terowongan Spiral';

  @override
  String get videoEditorEffectHeatHaze => 'Fatamorgana';

  @override
  String get videoEditorEffectShatteredGlass => 'Kaca Pecah';

  @override
  String get videoEditorEffectTinyPlanet => 'Planet Mini';

  @override
  String get videoEditorEffectEightBit => '8-Bit';

  @override
  String get videoEditorEffectAnaglyph => 'Kacamata 3D';

  @override
  String get videoEditorEffectCamcorder => 'Camcorder';

  @override
  String get videoEditorEffectHandheld => 'Layar Konsol Genggam';

  @override
  String get videoEditorEffectFilmBurn => 'Film Terbakar';

  @override
  String get videoEditorEffectLedWall => 'Layar LED';

  @override
  String get videoEditorEffectCctv => 'Kamera CCTV';

  @override
  String get videoEditorEffectRiso => 'Cetak Riso';

  @override
  String get videoEditorEffectPopArt => 'Pop Art';

  @override
  String get videoEditorEffectPaperCut => 'Potongan Kertas';

  @override
  String get videoEditorEffectCrossStitch => 'Sulam Silang';

  @override
  String get videoEditorEffectBricks => 'Balok Susun';

  @override
  String get videoEditorEffectWatercolor => 'Cat Air';

  @override
  String get videoEditorEffectOilPaint => 'Cat Minyak';

  @override
  String get videoEditorEffectPencilSketch => 'Sketsa Pensil';

  @override
  String get videoEditorEffectNeonEdges => 'Tepi Neon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Kaca Patri';

  @override
  String get videoEditorEffectThermal => 'Termal';

  @override
  String get videoEditorEffectNightVision => 'Penglihatan Malam';

  @override
  String get videoEditorEffectXRay => 'Sinar-X';

  @override
  String get videoEditorEffectHologram => 'Hologram';

  @override
  String get videoEditorEffectEmboss => 'Cetak Timbul';

  @override
  String get videoEditorEffectBlueprint => 'Cetak Biru';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Oranye';

  @override
  String get videoEditorEffectWarmFilm => 'Film Hangat';

  @override
  String get videoEditorEffectSlideFilm => 'Film Slide';

  @override
  String get videoEditorEffectCoolFilm => 'Film Sejuk';

  @override
  String get videoEditorEffectMatte => 'Doff';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach Bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Cross Process';

  @override
  String get videoEditorEffectGoldenHour => 'Jam Emas';

  @override
  String get videoEditorEffectMoonlight => 'Cahaya Bulan';

  @override
  String get videoEditorEffectSilver => 'Perak';

  @override
  String get videoEditorEffectInfrared => 'Inframerah';

  @override
  String get videoEditorEffectHorror => 'Horor';

  @override
  String get videoEditorEffectColorSplash => 'Aksen Warna';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Siklus pelangi';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Seni';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Distorsi';

  @override
  String get videoEditorEffectCategoryLight => 'Cahaya';

  @override
  String get videoEditorEffectCategoryMotion => 'Gerakan';

  @override
  String get videoEditorEffectCategoryTime => 'Waktu';

  @override
  String get videoEditorEffectCategoryParticles => 'Partikel';

  @override
  String get videoEditorEffectCategoryLooks => 'Nuansa';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Favorit';

  @override
  String get videoEditorEffectCategoryOnVideo => 'Di video ini';

  @override
  String get videoEditorEffectCategoryRecent => 'Terbaru';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Tambahkan $effect ke favorit';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Hapus $effect dari favorit';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect ditambahkan ke favorit';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect dihapus dari favorit';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Favorit gagal diperbarui. Coba lagi.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Warna Fade, Hitam ke Putih';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Kelembutan Tepi';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Jumlah Bilah';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Jumlah Lipatan';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Kekuatan Blur';

  @override
  String get videoEditorEffectShapeTvGlow => 'Ukuran Pendar';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Keausan Film';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Bentuk Blok, Persegi ke Irisan';

  @override
  String get videoEditorEffectShapePixelateSize => 'Ukuran piksel';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Jumlah Bilah Rana';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Jumlah Bilah Kerai';

  @override
  String get videoEditorEffectShapeInkDrops => 'Jumlah Tetes Tinta';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Ukuran Gigi';

  @override
  String get videoEditorEffectShapeFogDensity => 'Ketebalan Embun';

  @override
  String get videoEditorEffectShapeWipes => 'Jumlah Sapuan';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Ukuran Kepingan Salju';

  @override
  String get videoEditorEffectShapeCoinSize => 'Ukuran koin';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Ukuran balon';

  @override
  String get videoEditorEffectShapeCloudSize => 'Ukuran awan';

  @override
  String get videoEditorEffectShapePetalSize => 'Ukuran kelopak';

  @override
  String get videoEditorEffectFadeIn => 'Muncul Perlahan';

  @override
  String get videoEditorEffectFadeOut => 'Hilang Perlahan';

  @override
  String get videoEditorEffectCircleOpen => 'Lingkaran Terbuka';

  @override
  String get videoEditorEffectCircleClose => 'Lingkaran Tertutup';

  @override
  String get videoEditorEffectCinemaOpen => 'Bioskop Terbuka';

  @override
  String get videoEditorEffectCinemaClose => 'Bioskop Tertutup';

  @override
  String get videoEditorEffectCurtainOpen => 'Tirai Terbuka';

  @override
  String get videoEditorEffectCurtainClose => 'Tirai Tertutup';

  @override
  String get videoEditorEffectFocusIn => 'Jadi Fokus';

  @override
  String get videoEditorEffectFocusOut => 'Jadi Buram';

  @override
  String get videoEditorEffectTvOn => 'TV Menyala';

  @override
  String get videoEditorEffectTvOff => 'TV Mati';

  @override
  String get videoEditorEffectCountdown => 'Hitung Mundur';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch Masuk';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch Keluar';

  @override
  String get videoEditorEffectPixelateIn => 'Pikselasi Masuk';

  @override
  String get videoEditorEffectPixelateOut => 'Pikselasi Keluar';

  @override
  String get videoEditorEffectShutterOpen => 'Rana Terbuka';

  @override
  String get videoEditorEffectShutterClose => 'Rana Tertutup';

  @override
  String get videoEditorEffectBlindsOpen => 'Kerai Terbuka';

  @override
  String get videoEditorEffectBlindsClose => 'Kerai Tertutup';

  @override
  String get videoEditorEffectEyesOpen => 'Mata Terbuka';

  @override
  String get videoEditorEffectEyesClose => 'Mata Tertutup';

  @override
  String get videoEditorEffectInkIn => 'Tinta Masuk';

  @override
  String get videoEditorEffectInkOut => 'Tinta Keluar';

  @override
  String get videoEditorEffectZipperOpen => 'Ritsleting Terbuka';

  @override
  String get videoEditorEffectZipperClose => 'Ritsleting Tertutup';

  @override
  String get videoEditorEffectBurnIn => 'Terbakar Masuk';

  @override
  String get videoEditorEffectBurnOut => 'Terbakar Keluar';

  @override
  String get videoEditorEffectFoggyGlass => 'Kaca Berembun';

  @override
  String get videoEditorEffectFoggedUp => 'Kaca Mulai Berembun';

  @override
  String get videoEditorEffectSnowWiper => 'Penyeka Salju';

  @override
  String get videoEditorEffectSnowedIn => 'Tertutup Salju';

  @override
  String get videoEditorEffectDayNight => 'Siang dan Malam';

  @override
  String get videoEditorEffectFourSeasons => 'Empat Musim';

  @override
  String get videoEditorEffectCube => 'Kubus';

  @override
  String get videoEditorEffectBurningMotion => 'Gerakan Membara';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mozaik Emoji';

  @override
  String get videoEditorEffectSandDrawing => 'Gambar di Pasir';

  @override
  String get videoEditorEffectSnowCover => 'Selimut Salju';

  @override
  String get videoEditorEffectSparkler => 'Kembang Api Tangan';

  @override
  String get videoEditorEffectGhosts => 'Hantu';

  @override
  String get videoEditorEffectEndlessZoom => 'Zoom Tanpa Akhir';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Buku Coretan';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh Hati';

  @override
  String get videoEditorEffectConfettiCannon => 'Meriam Konfeti';

  @override
  String get videoEditorEffectScratchOff => 'Gosok';

  @override
  String get videoEditorEffectScratchCard => 'Kartu Gosok';

  @override
  String get videoEditorEffectBalloonsAway => 'Balon Terbang';

  @override
  String get videoEditorEffectBalloonWall => 'Dinding Balon';

  @override
  String get videoEditorEffectCloudsPart => 'Awan Terbuka';

  @override
  String get videoEditorEffectCloudsClose => 'Awan Tertutup';

  @override
  String get videoEditorEffectPetalsAway => 'Kelopak Terbang';

  @override
  String get videoEditorEffectRosePetals => 'Kelopak Mawar';

  @override
  String get videoEditorFilterCategoryNatural => 'Alami';

  @override
  String get videoEditorFilterCategoryVibrant => 'Cerah';

  @override
  String get videoEditorFilterCategoryWarm => 'Hangat';

  @override
  String get videoEditorFilterCategoryCool => 'Dingin';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Hitam putih';

  @override
  String get videoEditorFilterCategoryTints => 'Rona';

  @override
  String get videoEditorEffectSearchHint => 'Cari efek';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Efek tidak ditemukan. Coba kata lain.';

  @override
  String get videoEditorFilterSearchHint => 'Cari filter';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Filter tidak ditemukan. Coba kata lain.';

  @override
  String get videoEditorPickerSearchClose => 'Tutup pencarian';

  @override
  String get videoEditorFilterSettingsOpen => 'Pengaturan filter';

  @override
  String get videoEditorFilterLightTitle => 'Cahaya';

  @override
  String get videoEditorFilterLightReset => 'Atur ulang cahaya';

  @override
  String get videoEditorFilterColorReset => 'Atur ulang warna';

  @override
  String get videoEditorFilterOverlayTitle => 'Lapisan';

  @override
  String get videoEditorFilterOverlayReset => 'Atur ulang lapisan';

  @override
  String get videoEditorFilterCastTitle => 'Rona warna';

  @override
  String get videoEditorFilterCastReset => 'Atur ulang rona warna';

  @override
  String get videoEditorFilterBalanceTitle => 'Keseimbangan warna';

  @override
  String get videoEditorFilterBalanceReset => 'Atur ulang keseimbangan warna';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Jumlah';

  @override
  String get videoEditorDropsSizeLabel => 'Ukuran';

  @override
  String get videoEditorDropsSpeedLabel => 'Kecepatan';

  @override
  String get videoEditorDropsFrostLabel => 'Buram';

  @override
  String get videoEditorDropsFringesLabel => 'Tepi warna';

  @override
  String get videoEditorDropsShuffle => 'Acak';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Satu efek Waktu atau Datamosh dalam satu waktu. Dua sekaligus akan terlihat berbeda setelah diekspor, jadi kami mengganti efek lainnya di sini.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Satu efek Waktu atau Datamosh dalam satu waktu. Dua sekaligus akan terlihat berbeda setelah diekspor.';

  @override
  String get videoEditorEffectsOnBeat => 'Sesuai ketukan';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Mencari ketukan…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Tidak ada ketukan yang stabil di suara ini';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Tambahkan musik atau nyalakan suara klip';

  @override
  String get videoEditorEffectsFollowSound => 'Ikuti suara';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Nonaktif';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Semua';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bass';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Tengah';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Tinggi';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Mendengarkan suara…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Suara tidak bisa dibaca, jadi efeknya tetap';

  @override
  String get videoEditorEffectSettingsOpen => 'Pengaturan efek';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Pengaturan: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds dtk';
  }

  @override
  String get videoEditorEffectHitDuration => 'Durasi';

  @override
  String get videoEditorEffectHitRepeat => 'Ulangi';

  @override
  String get videoEditorEffectHitOnce => 'Sekali, di awal efek pada linimasa';

  @override
  String get videoEditorEffectHitInterval => 'Jeda';

  @override
  String get videoEditorEffectLookTitle => 'Tampilan';

  @override
  String get videoEditorEffectHitHorizontal => 'Posisi horizontal';

  @override
  String get videoEditorEffectHitVertical => 'Posisi vertikal';

  @override
  String get videoEditorEffectHitReach => 'Jangkauan';

  @override
  String get videoEditorEffectHitShake => 'Guncangan';

  @override
  String get videoEditorEffectHitPunch => 'Hentakan zoom';

  @override
  String get videoEditorEffectLookReset => 'Atur ulang tampilan';

  @override
  String get videoEditorEffectTimingTitle => 'Waktu';

  @override
  String get videoEditorEffectTimingReset => 'Atur ulang waktu';

  @override
  String get videoEditorEffectMotionTitle => 'Gerakan';

  @override
  String get videoEditorEffectMotionReset => 'Atur ulang gerakan';

  @override
  String get videoEditorEffectSettingFocus => 'Fokus';

  @override
  String get videoEditorEffectSettingWidth => 'Lebar';

  @override
  String get videoEditorEffectSettingDirection => 'Arah';

  @override
  String get videoEditorEffectSettingHorizontal => 'Horizontal';

  @override
  String get videoEditorEffectSettingVertical => 'Vertikal';

  @override
  String get videoEditorEffectSettingClockwise => 'Searah jarum jam';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Berlawanan jarum jam';

  @override
  String get videoEditorEffectSettingZoomIn => 'Perbesar';

  @override
  String get videoEditorEffectSettingZoomOut => 'Perkecil';

  @override
  String get videoEditorEffectSettingSpacing => 'Jarak';

  @override
  String get videoEditorEffectSettingAngle => 'Sudut';

  @override
  String get videoEditorEffectSettingHue => 'Rona';

  @override
  String get videoEditorEffectSettingLength => 'Panjang';

  @override
  String get videoEditorEffectSettingSensitivity => 'Sensitivitas';

  @override
  String get videoEditorEffectSettingPosition => 'Posisi';

  @override
  String get videoEditorEffectSettingWind => 'Angin';

  @override
  String get videoEditorEffectSettingDotSize => 'Ukuran titik';

  @override
  String get videoEditorEffectSettingOutline => 'Garis tepi';

  @override
  String get videoEditorEffectSettingDepth => 'Kedalaman';

  @override
  String get videoEditorEffectSettingLevels => 'Tingkat';

  @override
  String get videoEditorEffectSettingPixelSize => 'Ukuran piksel';

  @override
  String get videoEditorEffectSettingOffset => 'Pergeseran';

  @override
  String get videoEditorEffectSettingBrushSize => 'Ukuran kuas';

  @override
  String get videoEditorEffectSettingDensity => 'Kepadatan';

  @override
  String get videoEditorEffectSettingGrain => 'Bintik';

  @override
  String get videoEditorEffectSettingGrid => 'Kisi';

  @override
  String get videoEditorEffectSettingLayers => 'Lapisan';

  @override
  String get videoEditorEffectSettingShadow => 'Bayangan';

  @override
  String get videoEditorEffectSettingFirstInk => 'Tinta pertama';

  @override
  String get videoEditorEffectSettingSecondInk => 'Tinta kedua';

  @override
  String get videoEditorEffectSettingLeftLight => 'Lampu kiri';

  @override
  String get videoEditorEffectSettingRightLight => 'Lampu kanan';

  @override
  String get videoEditorEffectSettingColors => 'Warna';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Asli';

  @override
  String get videoEditorEffectSettingSingleColor => 'Satu warna';

  @override
  String get videoEditorEffectSettingDelay => 'Jeda';

  @override
  String get videoEditorEffectSettingDown => 'Ke bawah';

  @override
  String get videoEditorEffectSettingUp => 'Ke atas';

  @override
  String get videoEditorEffectSettingRight => 'Ke kanan';

  @override
  String get videoEditorEffectSettingLeft => 'Ke kiri';

  @override
  String get videoEditorEffectSettingFrequency => 'Frekuensi';

  @override
  String get videoEditorEffectSettingDistance => 'Jarak';

  @override
  String get videoEditorEffectSettingScanlines => 'Garis pindai';

  @override
  String get videoEditorEffectSettingGrainSize => 'Ukuran bintik';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Kedip';

  @override
  String get videoEditorEffectSettingGlow => 'Pendar';

  @override
  String get videoEditorEffectSettingVignette => 'Vinyet';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Panjang gelombang';

  @override
  String get videoEditorEffectSettingRecLight => 'REC berkedip';

  @override
  String get videoEditorEffectSettingDateStamp => 'Cap tanggal';

  @override
  String get videoEditorEffectSettingDate => 'Tanggal';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Waktu';

  @override
  String get videoEditorEffectSettingLightShade => 'Warna terang';

  @override
  String get videoEditorEffectSettingDarkShade => 'Warna gelap';

  @override
  String get videoEditorEffectSettingRange => 'Rentang';

  @override
  String get videoEditorEffectSettingSoftness => 'Kelembutan';

  @override
  String get videoEditorEffectSettingShape => 'Bentuk';

  @override
  String get videoEditorEffectSettingLoop => 'Tak Terhingga';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Emoji lainnya';

  @override
  String get videoEditorEffectSettingRoll => 'Kemiringan';

  @override
  String get videoEditorEffectSettingStrength => 'Kekuatan';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect sesuai ketukan';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Buka editor penyesuaian';

  @override
  String get videoEditorTuneBrightness => 'Kecerahan';

  @override
  String get videoEditorTuneContrast => 'Kontras';

  @override
  String get videoEditorTuneSaturation => 'Saturasi';

  @override
  String get videoEditorTuneExposure => 'Eksposur';

  @override
  String get videoEditorTuneHue => 'Rona';

  @override
  String get videoEditorTuneTemperature => 'Suhu';

  @override
  String get videoEditorTuneTint => 'Semburat';

  @override
  String get videoEditorTuneFade => 'Pudar';

  @override
  String get videoEditorTuneHighlights => 'Sorotan';

  @override
  String get videoEditorTuneShadows => 'Bayangan';

  @override
  String get videoEditorTuneVibrance => 'Vibransi';

  @override
  String get videoEditorTuneSharpen => 'Ketajaman';

  @override
  String get videoEditorTuneColor => 'Warna';

  @override
  String get videoEditorTuneCurve => 'Kurva';

  @override
  String get videoEditorTuneLightness => 'Luminans';

  @override
  String get videoEditorTuneColorRed => 'Merah';

  @override
  String get videoEditorTuneColorOrange => 'Oranye';

  @override
  String get videoEditorTuneColorYellow => 'Kuning';

  @override
  String get videoEditorTuneColorGreen => 'Hijau';

  @override
  String get videoEditorTuneColorAqua => 'Akua';

  @override
  String get videoEditorTuneColorBlue => 'Biru';

  @override
  String get videoEditorTuneColorPurple => 'Ungu';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Hitam';

  @override
  String get videoEditorTuneCurveMidtones => 'Nada tengah';

  @override
  String get videoEditorTuneCurveWhites => 'Putih';

  @override
  String get videoEditorTuneChanged => 'Diubah';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Tambah';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Buka perpustakaan';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Buka editor audio';

  @override
  String get videoEditorCaptionsLabel => 'Subtitel';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'Buka editor subtitel';

  @override
  String get videoEditorCaptionsStyleTab => 'Gaya';

  @override
  String get videoEditorCaptionsCcOnly => 'Hanya CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Penonton bisa menyalakan dan mematikan subtitel.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Subtitel menyatu dengan video dan selalu terlihat.';

  @override
  String get videoEditorCaptionsCueStart => 'Mulai';

  @override
  String get videoEditorCaptionsCueEnd => 'Selesai';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Posisi di video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Kustom';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Gaya kustom';

  @override
  String get videoEditorCaptionsCustomApply => 'Terapkan';

  @override
  String get videoEditorCaptionsCustomFont => 'Font';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Warna teks';

  @override
  String get videoEditorCaptionsCustomBackground => 'Latar';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Warna latar';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Warna sorotan';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animasi';

  @override
  String get videoEditorCaptionsAnimationNone => 'Tidak ada';

  @override
  String get videoEditorCaptionsAnimationFade => 'Pudar';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Pegas';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Subtitel';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Mendengarkan…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Mengubah audiomu jadi saran subtitel.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Subtitel sudah siap';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'Kami tidak mendengar suara apa pun';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Kamu tetap bisa menulis subtitel sendiri.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Pengenalan suara tidak tersedia di perangkat ini';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Kamu bisa menulis subtitel sendiri.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Pengenalan suara tidak diizinkan';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Aktifkan di Pengaturan atau tulis subtitel sendiri.';

  @override
  String get videoEditorCaptionsFailedTitle => 'Transkripsi kali ini gagal';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Kamu bisa menulis subtitel sendiri.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Tulis subtitel sendiri';

  @override
  String get videoEditorCaptionsAddCue => 'Tambahkan subtitel';

  @override
  String get videoEditorCaptionsCueTextHint => 'Teks subtitel';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Hapus semua subtitel';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'Hapus subtitel?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Semua teks dan pengaturan waktu akan hilang.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => 'Tutup editor subtitel';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Konfirmasi subtitel';

  @override
  String get videoEditorCaptionsPresetTitle => 'Gaya subtitel';

  @override
  String get videoEditorCaptionsPresetSaved => 'Tersimpan';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Gaya tersimpan';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent =>
      'Simpan gaya saat ini';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Belum ada yang disimpan. Buat gaya kustom, simpan di sini, lalu pakai lagi tampilannya di video berikutnya.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Gaya tersimpan kamu tidak bisa dimuat.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nama gaya';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Simpan gaya';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Simpan';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Ganti nama gaya';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Ganti nama';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Hapus “$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Teks yang sudah memakai gaya ini tetap mempertahankan tampilannya.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Terapkan $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Opsi lainnya untuk $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Seret untuk mengubah urutan $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Disimpan sebagai “$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Gaya tidak bisa disimpan.';

  @override
  String get videoEditorTitleStylesLabel => 'Gaya';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Gaya tersimpan untuk teks ini';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Belum ada yang disimpan. Atur tampilan teksmu sesuka hati, simpan di sini, lalu pakai lagi di video berikutnya.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Teks yang sudah memakai gaya ini tetap mempertahankan tampilannya.';

  @override
  String get videoEditorEffectStylesTitle => 'Gaya efek';

  @override
  String get videoEditorEffectStylesReadyMade => 'Siap pakai';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Video Rumahan';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Film Bisu';

  @override
  String get videoEditorEffectStyleDaydream => 'Lamunan';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Senja Emas';

  @override
  String get videoEditorEffectStyleClubNight => 'Malam Klub';

  @override
  String get videoEditorEffectStyleNeonRain => 'Hujan Neon';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Malam Berhantu';

  @override
  String get videoEditorEffectStyleComicAction => 'Aksi Komik';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'Simpan efek video ini';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Menerapkan gaya akan mengganti efek video ini. Pakai Batalkan untuk mengembalikannya.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Tambahkan efek ke video ini dulu, lalu simpan tampilannya di sini.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Belum ada yang disimpan. Simpan racikan efekmu di sini dan beri video berikutnya tampilan yang sama dengan sekali ketuk.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Video yang sudah memakai gaya ini tetap mempertahankan efeknya.';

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
  String get videoEditorCaptionsPresetHeadline => 'Judul';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Mesin tik';

  @override
  String get videoEditorCaptionsPresetMarker => 'Spidol';

  @override
  String get videoEditorCaptionsPresetScript => 'Kaligrafi';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegan';

  @override
  String get videoEditorCaptionsPresetBubble => 'Gelembung';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Tebal';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Mimpi';

  @override
  String get videoEditorCaptionsPresetOcean => 'Samudra';

  @override
  String get videoEditorCaptionsPresetSunny => 'Cerah';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Tulisan tangan';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Stempel';

  @override
  String get videoEditorCaptionsPresetOutline => 'Garis tepi';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Lampu sorot';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimalis';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Penanda teks';

  @override
  String get videoEditorCaptionsPresetGlow => 'Pendar';

  @override
  String get videoEditorCaptionsPresetComic => 'Komik';

  @override
  String get videoEditorCaptionsPresetCandy => 'Permen';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arkade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Sinema';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Kotak kata';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Kata membesar';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Nyanyi bareng';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Satu kata';

  @override
  String get videoEditorCaptionsPresetTyping => 'Mengetik';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Sinema kuning';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Buka editor teks';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Buka editor gambar';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Buramkan atau pikselkan sebagian video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Buka editor filter';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Buka editor stiker';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizer';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Tambahkan visualizer yang bergerak mengikuti suara';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Warna visualizer';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Batang';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Cermin';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Gelombang';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Lingkaran';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Suara';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blok';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Gelembung';

  @override
  String get videoEditorAudioVisualizerAdd => 'Tambah visualizer';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Kerapatan';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Lebih sedikit';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Lebih banyak';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reaksi';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Tenang';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Lincah';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Lebar batang';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Tipis';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Lebar';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Contoh ketukan';

  @override
  String get videoEditorSaveDraftTitle => 'Simpan draf?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Simpan editan untuk nanti, atau buang dan keluar dari editor.';

  @override
  String get videoEditorSaveDraftButton => 'Simpan draf';

  @override
  String get videoEditorDiscardChangesButton => 'Buang perubahan';

  @override
  String get videoEditorKeepEditingButton => 'Lanjutkan mengedit';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Area lepas untuk menghapus lapisan';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Lepas untuk menghapus lapisan';

  @override
  String get videoEditorDoneLabel => 'Selesai';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Putar atau jeda video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Posisi pembagian tidak valid. Setiap klip harus minimal ${minDurationMs}ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Simpan klip yang dipilih';

  @override
  String get videoEditorSaveClip => 'Simpan klip';

  @override
  String get videoEditorClipSavedSuccess => 'Klip disimpan ke perpustakaan';

  @override
  String get videoEditorClipSaveFailed => 'Gagal menyimpan klip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Pemilih warna';

  @override
  String get videoEditorUndoSemanticLabel => 'Batalkan';

  @override
  String get videoEditorRedoSemanticLabel => 'Ulangi';

  @override
  String get videoEditorTextColorSemanticLabel => 'Warna teks';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Perataan teks';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Latar belakang teks';

  @override
  String get videoEditorTextDontWrap => 'Jangan pindah baris';

  @override
  String get videoEditorTextWrapAtEdges => 'Pindah baris di tepi';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Gaya teks';

  @override
  String get videoEditorTextOutline => 'Garis tepi';

  @override
  String get videoEditorTextOutlineThickness => 'Ketebalan garis tepi';

  @override
  String get videoEditorTextOutlineColor => 'Warna garis tepi';

  @override
  String get videoEditorTextShadow => 'Bayangan';

  @override
  String get videoEditorTextShadowStrength => 'Kekuatan bayangan';

  @override
  String get videoEditorTextShadowColor => 'Warna bayangan';

  @override
  String get videoEditorTextLook => 'Efek';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Kilau';

  @override
  String get videoEditorTextLookHollow => 'Berongga';

  @override
  String get videoEditorTextLookChrome => 'Krom';

  @override
  String get videoEditorTextLookBreathe => 'Napas';

  @override
  String get videoEditorTextLookEclipse => 'Gerhana';

  @override
  String get videoEditorTextLookOnFire => 'Terbakar';

  @override
  String get videoEditorTextLookGold => 'Emas';

  @override
  String get videoEditorTextLookFillUp => 'Terisi';

  @override
  String get videoEditorTextLookDrip => 'Menetes';

  @override
  String get videoEditorTextLookPixel => 'Piksel';

  @override
  String get videoEditorTextLookJelly => 'Jeli';

  @override
  String get videoEditorTextLookZoomTrail => 'Jejak zoom';

  @override
  String get videoEditorTextLookSnowedIn => 'Bersalju';

  @override
  String get videoEditorTextLookDancing => 'Menari';

  @override
  String get videoEditorTextLookScramble => 'Acak';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Hujan kode';

  @override
  String get videoEditorTextLookSplitFlap => 'Papan';

  @override
  String get videoEditorTextLookEarthquake => 'Gempa';

  @override
  String get videoEditorTextLookShatter => 'Pecahan';

  @override
  String get videoEditorTextLookCoinFlip => 'Koin';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Digantung';

  @override
  String get videoEditorTextLookRansomNote => 'Guntingan';

  @override
  String get videoEditorTextLookMagnifier => 'Lup';

  @override
  String get videoEditorTextLookLeopard => 'Macan';

  @override
  String get videoEditorTextLookDiscoBall => 'Bola disko';

  @override
  String get videoEditorTextLookSprayPaint => 'Cat semprot';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Berjatuhan';

  @override
  String get videoEditorTextLookBlownAway => 'Tertiup angin';

  @override
  String get videoEditorTextLookGooglyEyes => 'Mata goyang';

  @override
  String get videoEditorTextLookLittleLegs => 'Kaki kecil';

  @override
  String get videoEditorTextLookRedacted => 'Disensor';

  @override
  String get videoEditorTextLookClouds => 'Awan';

  @override
  String get videoEditorTextLookWordTiles => 'Ubin huruf';

  @override
  String get videoEditorTextLookSparkler => 'Kembang api';

  @override
  String get videoEditorTextLookContourLines => 'Garis kontur';

  @override
  String get videoEditorTextLookSlotMachine => 'Mesin slot';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Angin puyuh';

  @override
  String get videoEditorTextLookParachutes => 'Parasut';

  @override
  String get videoEditorTextLookStrength => 'Kekuatan efek';

  @override
  String get videoEditorTextLineHeight => 'Tinggi baris';

  @override
  String get videoEditorTextLetterSpacing => 'Jarak huruf';

  @override
  String get videoEditorTextBold => 'Tebal';

  @override
  String get videoEditorTextItalic => 'Miring';

  @override
  String get videoEditorTextUnderline => 'Garis bawah';

  @override
  String get videoEditorTextStrikethrough => 'Coret';

  @override
  String get videoEditorTextUppercase => 'Huruf kapital';

  @override
  String get videoEditorTextCurve => 'Lengkungan';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Ketebalan';

  @override
  String get videoEditorTextStrength => 'Kekuatan';

  @override
  String get videoEditorTextStyleInUse => 'Digunakan';

  @override
  String get videoEditorTextFillSolid => 'Solid';

  @override
  String get videoEditorTextFillGradient => 'Gradien';

  @override
  String get videoEditorTextGradientPresets => 'Preset';

  @override
  String get videoEditorTextGradientColors => 'Warna';

  @override
  String get videoEditorTextGradientAddColor => 'Tambah warna';

  @override
  String get videoEditorTextGradientRemoveColor => 'Hapus warna terakhir';

  @override
  String get videoEditorTextGradientSunset => 'Matahari terbenam';

  @override
  String get videoEditorTextGradientOcean => 'Samudra';

  @override
  String get videoEditorTextGradientRainbow => 'Pelangi';

  @override
  String get videoEditorTextGradientMint => 'Mint';

  @override
  String get videoEditorTextGradientCandy => 'Permen';

  @override
  String get videoEditorTextGradientAurora => 'Aurora';

  @override
  String get videoEditorTextGradientLeftToRight => 'Kiri ke kanan';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Kiri atas ke kanan bawah';

  @override
  String get videoEditorTextGradientTopToBottom => 'Atas ke bawah';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Kanan atas ke kiri bawah';

  @override
  String get videoEditorTextGradientRightToLeft => 'Kanan ke kiri';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Kanan bawah ke kiri atas';

  @override
  String get videoEditorTextGradientBottomToTop => 'Bawah ke atas';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Kiri bawah ke kanan atas';

  @override
  String get videoEditorFontSemanticLabel => 'Font';

  @override
  String get videoEditorFontCategorySans => 'Sans serif';

  @override
  String get videoEditorFontCategoryHeadline => 'Judul';

  @override
  String get videoEditorFontCategoryScript => 'Tulisan tangan & kaligrafi';

  @override
  String get videoEditorFontCategorySerif => 'Serif';

  @override
  String get videoEditorFontCategoryEffect => 'Garis tepi & efek';

  @override
  String get videoEditorFontCategoryMono => 'Mono & tech';

  @override
  String get videoEditorFontCategoryThemed => 'Bertema';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Aksara lain';

  @override
  String get videoEditorStickerCategoryParty => 'Pesta & Musik';

  @override
  String get videoEditorStickerCategoryHands => 'Tangan & Wajah';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro & Teknologi';

  @override
  String get videoEditorStickerCategoryTravel => 'Olahraga & Perjalanan';

  @override
  String get videoEditorStickerCategorySigns => 'Rambu';

  @override
  String get videoEditorStickerCategoryEveryday => 'Sehari-hari & Kecantikan';

  @override
  String get videoEditorNoStickersFound => 'Stiker tidak ditemukan';

  @override
  String get videoEditorNoStickersAvailable => 'Tidak ada stiker tersedia';

  @override
  String get videoEditorFailedLoadStickers => 'Gagal memuat stiker';

  @override
  String get videoEditorVoiceOverLabel => 'Sulih suara';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Rekaman $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Rekam sulih suara';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Mulai merekam';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Hentikan rekaman';

  @override
  String get videoEditorVoiceOverHint =>
      'Ketuk untuk merekam. Tambahkan sebanyak yang kamu mau.';

  @override
  String get videoEditorCensorHint =>
      'Seret di atas yang ingin kamu sembunyikan.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rekaman',
      one: '1 rekaman',
      zero: 'Belum ada rekaman',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Hapus rekaman terakhir';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Perlu akses mikrofon';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Izinkan akses mikrofon untuk merekam sulih suara.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Buka pengaturan';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Rekaman dimulai';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Rekaman disimpan';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Rekaman lebih panjang dari video Anda';

  @override
  String get videoEditorPlaySemanticLabel => 'Putar';

  @override
  String get videoEditorPauseSemanticLabel => 'Jeda';

  @override
  String get videoEditorVolumeSemanticLabel => 'Sesuaikan volume';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Geser untuk menyesuaikan';

  @override
  String get videoEditorDetachLabel => 'Lepas';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Lepas klip yang dipilih dari timeline';

  @override
  String get videoEditorDetachTitle => 'Lepas klip';

  @override
  String get videoEditorDetachDescription =>
      'Klip pindah ke kanvas, kamu bisa menaruhnya di mana saja. Apa yang menggantikan tempatnya di timeline?';

  @override
  String get videoEditorDetachReplaceRemove => 'Tidak ada';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Tutup celahnya – semua setelahnya mulai lebih awal.';

  @override
  String get videoEditorDetachReplaceColor => 'Warna';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Menahan satu warna selama klip tadi berjalan.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Ambil foto untuk menahan tempatnya.';

  @override
  String get videoEditorDetachedClipLabel => 'Klip terlepas';

  @override
  String get videoEditorDetachProgressLabel => 'Melepaskan klip kamu…';

  @override
  String get videoEditorDetachFailed =>
      'Klip itu tidak bisa dilepas. Timeline-mu tidak berubah.';

  @override
  String get videoEditorFreezeFrameLabel => 'Bekukan';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Bekukan frame di bawah playhead';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Membekukan frame…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Frame itu tidak bisa dibekukan. Timeline-mu tidak berubah.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Pindahkan playhead ke klip yang dipilih untuk membekukan frame.';

  @override
  String get videoEditorDetachImagePickFailed => 'Foto itu tidak bisa dimuat.';

  @override
  String get videoEditorReattachLabel => 'Kembalikan';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Kembalikan klip yang dipilih ke timeline';

  @override
  String get videoEditorBackdropLabel => 'Latar';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Ubah latar yang menahan tempat ini';

  @override
  String get videoEditorBackdropTitle => 'Ubah latar';

  @override
  String get videoEditorBackdropDescription =>
      'Tempat ini menahan satu gambar diam selama klip yang kamu lepas tadi berjalan. Mau menampilkan apa?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Pilih satu warna, atau ubah warna yang sekarang.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Ambil foto baru untuk menahan tempatnya.';

  @override
  String get videoEditorBackdropProgressLabel => 'Mengubah latar…';

  @override
  String get videoEditorBackdropFailed =>
      'Latar itu tidak bisa diubah. Tempatnya tetap dengan yang lama.';

  @override
  String get videoEditorChromaKeyLabel => 'Masking warna';

  @override
  String get videoEditorChromaKeyTitle => 'Masking warna';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Atur masking warna untuk klip ini';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Buang perubahan masking warna';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Terapkan masking warna';

  @override
  String get videoEditorOpacityLabel => 'Opasitas';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Atur seberapa transparan lapisan yang dipilih';

  @override
  String get videoEditorBlendLabel => 'Campuran';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Campurkan lapisan yang dipilih dengan video di bawahnya';

  @override
  String get videoEditorBlendModeNormal => 'Normal';

  @override
  String get videoEditorBlendModeMultiply => 'Kalikan';

  @override
  String get videoEditorBlendModeScreen => 'Layar';

  @override
  String get videoEditorBlendModeOverlay => 'Tumpang tindih';

  @override
  String get videoEditorBlendModeSoftLight => 'Cahaya lembut';

  @override
  String get videoEditorBlendModeDarken => 'Gelapkan';

  @override
  String get videoEditorBlendModeLighten => 'Terangkan';

  @override
  String get videoEditorBlendModeAdd => 'Tambah';

  @override
  String get videoEditorBlendModeDifference => 'Selisih';

  @override
  String get videoEditorShapeMaskLabel => 'Masking bentuk';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Tampilkan item yang dipilih di dalam bentuk';

  @override
  String get videoEditorShapeMaskHint =>
      'Seret untuk memindahkan bentuk. Cubit untuk mengubah ukuran atau memutarnya, atau seret pegangan untuk merentangkannya.';

  @override
  String get videoEditorShapeMaskNone => 'Tidak ada';

  @override
  String get videoEditorShapeMaskCustom => 'Kustom';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Ketuk untuk menaruh titik di sekeliling area.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Ketuk titik pertama untuk menutup bentuk.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Seret titik untuk memindahkannya. Seret lingkaran kecil untuk menambah titik.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Hapus titik';

  @override
  String get videoEditorShapeMaskCircle => 'Lingkaran';

  @override
  String get videoEditorShapeMaskRectangle => 'Persegi panjang';

  @override
  String get videoEditorShapeMaskHeart => 'Hati';

  @override
  String get videoEditorShapeMaskStar => 'Bintang';

  @override
  String get videoEditorShapeMaskTriangle => 'Segitiga';

  @override
  String get videoEditorShapeMaskDiamond => 'Wajik';

  @override
  String get videoEditorShapeMaskHexagon => 'Segi enam';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Balon';

  @override
  String get videoEditorShapeMaskLinear => 'Linear';

  @override
  String get videoEditorShapeMaskInvert => 'Balikkan';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Kelembutan';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Tajam';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Lembut';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Sudut';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Siku';

  @override
  String get videoEditorShapeMaskCornersRound => 'Bulat';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Tambahkan keyframe, geser playhead, lalu buka masking lagi untuk memindahkan, mengubah ukuran, memutar, atau melembutkan bentuk. Bentuk akan meluncur dari keyframe ke keyframe.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Edit keyframe masking bentuk';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Latar';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Deteksi otomatis';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Hijau';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Biru';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Warna yang disembunyikan';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Kekuatan';

  @override
  String get videoEditorChromaKeyAmountHint =>
      'Seberapa banyak warna itu yang hilang';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Tepi halus';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Melembutkan potongan agar rambut tidak bergerigi';

  @override
  String get videoEditorChromaKeySpillLabel => 'Hapus rona';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Menarik rona warna itu dari subjekmu';

  @override
  String get videoEditorChromaKeyFineTune => 'Penyesuaian halus';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Ganti dengan';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Tidak ada';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Hitam';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Warna';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Foto';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Klip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Apa pun yang ada di belakang klip akan terlihat tembus.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Mau ganti latar? Warna mencolok atau tembok putih dengan cahaya merata bisa dipakai, asal memenuhi bingkai dan warnanya tidak ada di bajumu.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Tidak ada satu warna rata di tepi bingkai. Pilih warnanya sendiri saja.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Membaca klip terlalu lama. Coba Deteksi otomatis lagi, atau pilih warnanya sendiri.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Ketuk warna yang mau kamu hapus';

  @override
  String get videoEditorChromaKeyDetecting => 'Mencari warna yang mau dihapus…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Pilih klip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Pustakamu kosong. Simpan klip dulu, lalu pakai sebagai latar.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Gambar itu tidak bisa dimuat.';

  @override
  String get videoEditorChromaKeyRemove => 'Hapus masking warna';

  @override
  String get videoEditorChromaKeyFailed =>
      'Masking warna tidak bisa diterapkan. Klipmu tidak berubah.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Masking warna tidak bisa dihapus. Klipmu tidak berubah.';

  @override
  String get videoEditorChromaKeyApplying => 'Menerapkan masking warna…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Perangkat ini tidak bisa menampilkan pratinjau langsung. Pengaturanmu tetap berlaku saat ekspor.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Klip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Hapus';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Hapus item yang dipilih';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Bingkai per gambar';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bingkai',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Bingkai';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count bingkai per gambar';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Bingkai stop-motion $position dari $total';
  }

  @override
  String get videoEditorEditLabel => 'Edit';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Edit item yang dipilih';

  @override
  String get videoEditorDuplicateLabel => 'Duplikat';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplikat item yang dipilih';

  @override
  String get videoEditorCombineLabel => 'Gabungkan';

  @override
  String get videoEditorSeparateLabel => 'Pisahkan';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Pisahkan gambar menjadi goresan-goresannya';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Gabungkan gambar terpilih menjadi satu lapisan';

  @override
  String get videoEditorSplitLabel => 'Bagi';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Bagi klip yang dipilih';

  @override
  String get videoEditorExtractAudioLabel => 'Ekstrak audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio klip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Ekstrak audio dari klip dan bisukan aslinya';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Tidak dapat mengekstrak audio: klip tidak tersedia secara lokal.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Tidak dapat mengekstrak audio. Silakan coba lagi.';

  @override
  String get videoEditorSpeedLabel => 'Kecepatan';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Atur kecepatan putar untuk klip yang dipilih';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Atur kecepatan putar untuk suara yang dipilih';

  @override
  String get videoEditorReverseLabel => 'Balik';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Aktifkan atau nonaktifkan pemutaran terbalik untuk klip yang dipilih';

  @override
  String get videoEditorReverseProgressLabel =>
      'Tunggu sebentar, kami sedang membalik klip Anda';

  @override
  String get videoEditorTransformLabel => 'Transformasi';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Pangkas, putar, atau balik klip yang dipilih';

  @override
  String get videoEditorTransformProgressLabel =>
      'Sebentar, kami sedang mentransformasi klip Anda';

  @override
  String get videoEditorTransformFailed =>
      'Tidak dapat mentransformasi klip. Silakan coba lagi.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Tidak dapat mentransformasi: klip tidak tersedia secara lokal.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Pangkas, putar, atau balik bingkai yang dipilih';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Sebentar, kami sedang mengubah bingkaimu';

  @override
  String get videoEditorTransformFrameFailed =>
      'Bingkai tidak dapat diubah. Coba lagi.';

  @override
  String get videoEditorTransformRotateLabel => 'Putar';

  @override
  String get videoEditorTransformFlipLabel => 'Balik';

  @override
  String get videoEditorTransformResetLabel => 'Atur ulang';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Terapkan transformasi';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'Batalkan transformasi';

  @override
  String get videoEditorTransformPlayLabel => 'Putar';

  @override
  String get videoEditorTransformPauseLabel => 'Jeda';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Tidak dapat membalik: klip tidak tersedia secara lokal.';

  @override
  String get videoEditorReverseFailed =>
      'Tidak dapat membalik klip. Silakan coba lagi.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Aktifkan atau nonaktifkan bumerang untuk klip yang dipilih';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Jadikan klip yang dipilih satu bumerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Tunggu sebentar, kami sedang membuat bumerangmu';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Bumerang memutar rekamanmu dua kali. Potong dulu menjadi $seconds dtk atau kurang.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Tidak dapat membuat bumerang: klip tidak tersedia secara lokal.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Rekaman aslinya sudah tidak ada, jadi klip ini tetap menjadi bumerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Tidak dapat membuat bumerang. Coba lagi.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilkan';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Aktifkan atau nonaktifkan stabilisasi untuk klip yang dipilih';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Tunggu sebentar, kami sedang menstabilkan klip kamu';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Sedikit memperbesar gambar agar bidikan tetap stabil.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Tunggu sebentar, kami sedang mengembalikan versi aslinya';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Tidak dapat menstabilkan: klip tidak tersedia secara lokal.';

  @override
  String get videoEditorStabilizeFailed =>
      'Tidak dapat menstabilkan klip. Coba lagi.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Rekaman aslinya sudah tidak ada, jadi klip ini tetap distabilkan.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Tidak dapat mematikan stabilisasi. Coba lagi.';

  @override
  String get videoEditorSpeedSheetTitle => 'Kecepatan Klip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Kecepatan Suara';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Kecepatan $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Konstan';

  @override
  String get videoEditorSpeedModeCurve => 'Kurva';

  @override
  String get videoEditorSpeedSmoothTitle => 'Slow-mo halus';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Memadukan frame agar gerak lambat mengalir. Gerakan cepat bisa meninggalkan bayangan.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Pelankan klip di bawah 1× untuk menghaluskannya.';

  @override
  String get videoEditorSpeedCurveCustom => 'Kustom';

  @override
  String get videoEditorSpeedCurveMontage => 'Montase';

  @override
  String get videoEditorSpeedCurveHero => 'Pahlawan';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Masuk cepat';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Keluar cepat';

  @override
  String get videoEditorSpeedCurveHint =>
      'Seret titik ke atas untuk mempercepat, ke bawah untuk memperlambat';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Titik kecepatan $index dari $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Diputar selama $seconds dtk';
  }

  @override
  String get videoEditorFadeLabel => 'Pudar';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Atur suara masuk dan keluar perlahan untuk suara yang dipilih';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Atur munculnya dan hilangnya efek yang dipilih secara perlahan';

  @override
  String get videoEditorFadeSheetTitle => 'Masuk & keluar perlahan';

  @override
  String get videoEditorFadeInLabel => 'Masuk perlahan';

  @override
  String get videoEditorFadeOutLabel => 'Keluar perlahan';

  @override
  String get videoEditorDuckingLabel => 'Ducking';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Kecilkan suara yang dipilih saat ada yang bicara';

  @override
  String get videoEditorFitClipsLabel => 'Sesuaikan klip';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Sesuaikan klip dengan suara ini';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Lepaskan klip dari suara ini';

  @override
  String get videoEditorClipsFitToSound =>
      'Klip sudah pas dengan suara. Kalau kamu memangkas satu, yang lain ikut menyesuaikan.';

  @override
  String get videoEditorClipsUnlockedFromSound => 'Klip dilepas dari suara.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Terlalu banyak klip untuk suara ini.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Klip terkunci ke suara ini';

  @override
  String get videoEditorDuckingSheetTitle => 'Beri ruang untuk suara';

  @override
  String get videoEditorDuckingSwitchLabel => 'Kecilkan saat ada yang bicara';

  @override
  String get videoEditorDuckingDescription =>
      'Mengecil setiap kali sulih suara berbicara, lalu kembali lagi.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Rekam sulih suara dan suara ini akan mengecil setiap kali kamu bicara.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Seberapa kecil';

  @override
  String get videoEditorVoiceEffectLabel => 'Suara';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Tambahkan efek vokal ke suara yang dipilih';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Efek vokal';

  @override
  String get videoEditorVoiceEffectOriginal => 'Asli';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Tupai';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Berat';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Gema';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telepon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Bawah air';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Nada';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Persis seperti rekamannya';

  @override
  String get videoEditorVoiceEffectHighPitchDescription =>
      'Tinggi dan melengking';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Rendah dan gagah';

  @override
  String get videoEditorVoiceEffectRobotDescription =>
      'Datar dan seperti logam';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'Memantul berulang-ulang';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Bergema seperti di aula besar';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Tipis, seperti di telepon lama';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Keras dan serak';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Teredam dan bergelombang';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Lambat, rendah, dan syahdu';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Kurangi bising';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Menghapus desis, suara kipas, dan bising ruangan';

  @override
  String get videoEditorVoiceEffectApplying => 'Menerapkan efek vokal';

  @override
  String get videoEditorVoiceEffectFailed => 'Gagal mengubah suara. Coba lagi.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Ubah bass, mid, dan treble klip yang dipilih';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Ubah bass, mid, dan treble suara yang dipilih';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Suara jernih';

  @override
  String get videoEditorEqualizerBassy => 'Bass lebih';

  @override
  String get videoEditorEqualizerBright => 'Lebih cerah';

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
      'Seret titik ke atas atau ke bawah';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Turunkan $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Naikkan $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Transisi';

  @override
  String get videoEditorTransitionNone => 'Tidak ada';

  @override
  String get videoEditorTransitionDissolve => 'Larut';

  @override
  String get videoEditorTransitionFadeToBlack => 'Pudar ke hitam';

  @override
  String get videoEditorTransitionFadeToWhite => 'Pudar ke putih';

  @override
  String get videoEditorTransitionSlide => 'Geser';

  @override
  String get videoEditorTransitionPush => 'Dorong';

  @override
  String get videoEditorTransitionWipe => 'Sapu';

  @override
  String get videoEditorTransitionZoomIn => 'Perbesar';

  @override
  String get videoEditorTransitionZoomOut => 'Perkecil';

  @override
  String get videoEditorTransitionSpin => 'Putar';

  @override
  String get videoEditorTransitionWhipPan => 'Geser cepat';

  @override
  String get videoEditorTransitionBlur => 'Buramkan';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Kilat';

  @override
  String get videoEditorTransitionIris => 'Lingkaran';

  @override
  String get videoEditorTransitionStretch => 'Regangkan';

  @override
  String get videoEditorTransitionLightLeak => 'Kebocoran Cahaya';

  @override
  String get videoEditorTransitionClockWipe => 'Sapu jam';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Sapu diagonal';

  @override
  String get videoEditorTransitionFlip => 'Balik';

  @override
  String get videoEditorTransitionCube => 'Kubus';

  @override
  String get videoEditorTransitionInk => 'Tinta';

  @override
  String get videoEditorTransitionGlass => 'Kaca Pecah';

  @override
  String get videoEditorTransitionWave => 'Gelombang Air';

  @override
  String get videoEditorTransitionSmoke => 'Asap';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Edit transisi';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Transisi loop';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Edit transisi loop';

  @override
  String get videoEditorTransitionDuration => 'Durasi';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Dipendekkan agar tidak tumpang tindih dengan transisi di sebelahnya.';

  @override
  String get videoEditorTransitionCurve => 'Kurva';

  @override
  String get videoEditorTransitionDirection => 'Arah';

  @override
  String get videoEditorTransitionDirectionLeft => 'Kiri';

  @override
  String get videoEditorTransitionDirectionRight => 'Kanan';

  @override
  String get videoEditorTransitionDirectionUp => 'Atas';

  @override
  String get videoEditorTransitionDirectionDown => 'Bawah';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Kiri atas';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Kanan atas';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Kiri bawah';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Kanan bawah';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Kurva animasi $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animasi';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Edit animasi lapisan';

  @override
  String get videoEditorKeyframeAdd => 'Tambah keyframe';

  @override
  String get videoEditorKeyframeRemove => 'Hapus keyframe';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Buka keyframe di $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Keyframe';

  @override
  String get videoEditorKeyframesButtonSemanticLabel => 'Edit keyframe lapisan';

  @override
  String get videoEditorKeyframesHint =>
      'Tambahkan keyframe, geser playhead, lalu pindahkan, ubah ukuran, atau putar lapisan. Lapisan akan meluncur dari keyframe ke keyframe.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Tambahkan keyframe, geser playhead, lalu seret, perbesar, atau putar video. Video akan meluncur dari keyframe ke keyframe.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Geser, perbesar, dan putar klip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Playhead di dalam klip';

  @override
  String get videoEditorTrackLabel => 'Lacak';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Buat lapisan mengikuti sesuatu yang bergerak';

  @override
  String get videoEditorTrackRegionHint => 'Bingkai apa yang harus diikuti';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'Ubah ukuran bingkai';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Mulai melacak';

  @override
  String get videoEditorTrackProgressLabel => 'Mengikutinya di sepanjang klip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Pelacakan tidak bisa dipakai di klip ini.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Tidak bisa mengikutinya. Bingkai sesuatu yang lebih detail.';

  @override
  String get videoEditorTrackFailed => 'Pelacakan gagal. Coba lagi.';

  @override
  String get videoEditorTrackLostPartway =>
      'Kehilangan jejak di tengah jalan. Lapisan diam dari situ.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Buat efek mengikuti sesuatu yang bergerak';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Kehilangan jejak di tengah jalan. Efek diam dari situ.';

  @override
  String get videoEditorEffectFollowsFramed => 'Mengikuti yang kamu bingkai';

  @override
  String get videoEditorEffectStopFollowing => 'Berhenti mengikuti';

  @override
  String get videoEditorLoopLabel => 'Selaraskan loop';

  @override
  String get videoEditorLoopSemanticLabel => 'Selaraskan loop';

  @override
  String get videoEditorLoopAlreadySmooth => 'Ini sudah loop dengan mulus.';

  @override
  String get videoEditorLoopFailed => 'Loop tidak bisa diperiksa. Coba lagi.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Loop ini tidak bisa diselaraskan';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Selaraskan loop mencocokkan akhir videomu dengan awalnya, supaya berulang tanpa lompatan yang terlihat.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Di sini, gambar terakhir terlalu berbeda dari yang pertama. Hasilnya paling bagus kalau akhir videonya mirip dengan awalnya.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Fitur ini butuh klip video biasa, tanpa transisi, kurva kecepatan, masking, keyframe, foto, atau stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Fitur ini hanya bisa untuk video hingga $seconds detik.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Editan terakhirmu masih diproses. Coba lagi sebentar lagi.';

  @override
  String get videoEditorKeyframeEffect => 'Efek';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Gerakan dari keyframe $from ke $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Masuk';

  @override
  String get videoEditorLayerAnimationLeave => 'Keluar';

  @override
  String get videoEditorLayerAnimationFade => 'Pudar';

  @override
  String get videoEditorLayerAnimationScale => 'Skala';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Skala dari';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Berulang';

  @override
  String get videoEditorLayerAnimationWiggle => 'Goyang';

  @override
  String get videoEditorLayerAnimationBounce => 'Pantul';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Mesin ketik';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Kata demi kata';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Garis demi garis';

  @override
  String get videoEditorLayerAnimationPulse => 'Denyut';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Mengecil ke';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Kemiringan';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Tinggi';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Ke samping';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Atas ke bawah';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Kustom';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Ketuk video di tempat geserannya dimulai';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Ketuk video di tempat geserannya berakhir';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Selesai mengedit timeline';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Putar pratinjau';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Jeda pratinjau';

  @override
  String get videoEditorAudioUntitledSound => 'Suara tanpa judul';

  @override
  String get videoEditorAudioUseSound => 'Gunakan';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Buka detail suara';

  @override
  String get videoEditorAudioFileMissing =>
      'File audio sudah tidak ada di perangkat';

  @override
  String get videoEditorAudioUntitled => 'Tanpa judul';

  @override
  String get videoEditorAudioAddAudio => 'Tambah audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'Tidak ada suara tersedia';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Suara akan muncul di sini saat kreator berbagi audio';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Gagal memuat suara';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Pilih segmen audio untuk videomu';

  @override
  String get videoEditorAudioSnapToBeat => 'Pas ke ketukan';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ketukan',
    );
    return '$seconds dtk · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Panjang loop';

  @override
  String get videoEditorAudioCategoryCommunity => 'Komunitas';

  @override
  String get videoEditorAudioCategoryMySounds => 'Suara Saya';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Efek suara';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Alat penghapus';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Alat marker';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Alat pensil';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Alat neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Alat pelangi';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'Alat kaligrafi';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Hindari menempatkan konten di belakang area ini.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Orisinal';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Kami tidak bisa mengunduh animasi untuk $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Kami tidak bisa mengunduh salah satu efek di video ini. Pratinjau diputar tanpanya.';

  @override
  String get videoEditorLookBlocked =>
      'Salah satu efek di video ini sudah tidak tersedia, jadi tidak ditampilkan.';

  @override
  String get videoEditorEffectUnsupported =>
      'Salah satu efek di video ini tidak berfungsi di perangkat ini, jadi tidak ditampilkan.';

  @override
  String get videoEditorStickersStill => 'Diam';

  @override
  String get videoEditorStickersAnimated => 'Animasi';

  @override
  String get videoEditorStickersModeSemanticLabel => 'Stiker diam atau animasi';

  @override
  String get videoEditorStickerSearchHint => 'Cari stiker...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Sosial';

  @override
  String get videoEditorSocialStickerMention => 'Sebutan';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Suara';

  @override
  String get videoEditorSocialStickerMentionSample => 'namamu';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Pilih seseorang';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Mereka disebut di postinganmu dan mendapat notifikasi.';

  @override
  String get videoEditorSocialStickerCrew => 'Kru';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first & $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count lainnya',
      one: '+$count lainnya',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Sari';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Budi';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Tambahkan seseorang';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Hapus $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Seret untuk mengubah urutan $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Tambahkan minimal dua orang.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Satu stiker tidak muat lebih banyak orang lagi.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Semuanya disebut di postinganmu dan mendapat notifikasi.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Ketik hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Juga ditambahkan ke hashtag postinganmu.';

  @override
  String get videoEditorSocialStickerLyricHint => 'Satu baris lirik (opsional)';

  @override
  String get videoEditorSocialStickerLink => 'Tautan';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Alamat web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Judul (opsional)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Alamat ditambahkan ke postinganmu.';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'Itu belum alamat web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlist';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Semua resepku';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Judul';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Pilih salah satu daftar publikmu. Penonton mengetuk stikernya untuk membukanya.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Belum ada daftar publik. Daftar yang kamu jadikan publik di profilmu muncul di sini.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Penonton tidak bisa melihat daftar privat. Jadikan salah satunya publik di profilmu supaya bisa dipilih di sini.';

  @override
  String get videoEditorSocialStickerChallenge => 'Tantangan';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Penonton mengetuknya untuk membuka tantangan dan ikut serta.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interaktif';

  @override
  String get videoEditorSocialStickerCountdown => 'Hitung mundur';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Musim panas';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Kamu menghitung mundur ke apa?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Penonton melihat sisa waktu dan bisa memasang pengingat.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Momen itu sudah lewat. Pilih yang baru.';

  @override
  String get videoEditorSocialStickerRsvp => 'Aku ikut';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sesi skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Ada acara apa?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Penonton bisa bilang mereka ikut dan dapat pengingat saat acaranya mulai.';

  @override
  String get videoEditorSocialStickerReply => 'Balasan';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Penonton mengetuknya untuk melihat apa yang kamu balas.';

  @override
  String get videoEditorSocialStickerPoll => 'Polling';

  @override
  String get videoEditorSocialStickerQuiz => 'Kuis';

  @override
  String get videoEditorSocialStickerSlider => 'Slider';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Yang mana?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Ya';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Tidak';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine diluncurkan tahun…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Seberapa lapar kamu?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Ajukan pertanyaan';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Jawaban $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Hapus jawaban $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Tandai jawaban $number sebagai yang benar';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Tambah jawaban';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Penonton melihat hasilnya setelah memilih. Suara bersifat publik.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Centang jawaban yang benar. Penonton melihatnya setelah memilih jawaban.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Penonton menggeser emoji untuk menjawab dan melihat posisi rata-ratanya.';

  @override
  String get videoEditorSocialStickerQuestion => 'Pertanyaan';

  @override
  String get videoEditorSocialStickerAddYours => 'Giliranmu';

  @override
  String get videoEditorSocialStickerReplies => 'Balasan';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Tanya apa saja';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'Pamerin setup mejamu';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Balas dengan video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Pertanyaanmu';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Apa yang harus ditunjukkan orang-orang?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Judul';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Jawaban masuk ke kamu sebagai pesan pribadi.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Penonton menjawab dengan video mereka sendiri. Setiap jawaban mendapat hashtag ini dan tertaut ke videomu.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Menampilkan siapa saja yang membalas video ini dengan video. Penonton mengetuknya untuk menonton balasannya.';

  @override
  String get videoEditorSocialStickerAudienceTitle =>
      'Siapa yang bisa menjawab';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Semua orang';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Teman';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Hanya aku';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Hanya orang yang kamu ikuti yang bisa ikut. Orang lain melihat stikernya setelah ada yang ikut.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Stiker hanya menampilkan balasan video dari orang yang kamu ikuti. Orang lain melihatnya setelah salah satu dari mereka membalas.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Hanya kamu yang bisa ikut. Orang lain tidak akan melihat stikernya sampai kamu ikut.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Stiker hanya menampilkan balasan video darimu sendiri. Orang lain tidak akan melihatnya sampai kamu membalas.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Stiker ini tetap di kotak ini agar penonton bisa mengetuknya';

  @override
  String get videoEditorSocialStickerSoundNote => 'Not';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Piringan hitam';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Kaset';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Equalizer';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Pemutar';

  @override
  String get videoEditorInfoStickerTime => 'Waktu';

  @override
  String get videoEditorInfoStickerDate => 'Tanggal';

  @override
  String get videoEditorInfoStickerLocation => 'Lokasi';

  @override
  String get videoEditorInfoStickerWeather => 'Cuaca';

  @override
  String get videoEditorInfoStickerAltitude => 'Ketinggian';

  @override
  String get videoEditorInfoStickerBattery => 'Baterai';

  @override
  String get videoEditorInfoStickerStyleLight => 'Terang';

  @override
  String get videoEditorInfoStickerStyleDark => 'Gelap';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Hijau';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Garis tepi';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Digital';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analog';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Kaca';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Kuning';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Polos';

  @override
  String get videoEditorInfoStickerChangePlace => 'Ganti tempat';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Pencarian tempat tidak tersedia di perangkat ini.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Rekaman · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Sekarang · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Hari ini · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Penghitung hari';

  @override
  String get videoEditorInfoStickerSun => 'Matahari';

  @override
  String get videoEditorInfoStickerMoon => 'Bulan';

  @override
  String get videoEditorInfoStickerRecTimer => 'Timer REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Film';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Kamera video';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Hari ke-$day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Hari ke-$day dari $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Hari';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Jumlah hari (opsional)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bendera';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globe';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Peta';

  @override
  String get videoEditorInfoStickerMoonNew => 'Bulan baru';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Sabit awal';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Kuartal pertama';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Cembung awal';

  @override
  String get videoEditorInfoStickerMoonFull => 'Bulan purnama';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Cembung akhir';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Kuartal terakhir';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Sabit akhir';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'Cari kota atau tempat';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Tempat tidak ditemukan';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Gagal mencari tempat. Coba lagi.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Hanya nama tempat yang masuk ke videomu, tidak pernah posisi tepatmu.';

  @override
  String get videoEditorInfoStickerLoading => 'Memuat…';

  @override
  String get videoEditorInfoStickerLoadFailed => 'Gagal memuat. Coba lagi.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Data dari MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Tidak ada data cuaca untuk video lama, jadi ini cuaca saat ini.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Cerah';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Malam cerah';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Berawan sebagian';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Berawan';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Kabut';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Hujan';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Hujan lokal';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Salju';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Badai petir';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Waktu ditampilkan dalam zona waktu ponselmu.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Suhu';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Satuan';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Level baterai';

  @override
  String get videoEditorInfoStickerAdd => 'Tambah stiker';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Pilih font';

  @override
  String get videoEditorFontUnknown => 'Tidak dikenal';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Playhead harus berada di dalam klip yang dipilih untuk membagi.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Pangkas awal';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Pangkas akhir';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Seret pegangan untuk mengatur durasi klip';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Menyeret klip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Klip $index dari $total, $duration detik';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Tekan lama untuk mengurutkan ulang';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Geser ke kiri';

  @override
  String get videoEditorTimelineClipMoveRight => 'Geser ke kanan';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Klip $index dari $total, dipilih';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Klip $index dari $total, tidak dipilih';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Pilih';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Pilih beberapa klip';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Selesai memilih';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dipilih',
      one: '1 klip dipilih',
      zero: 'Tidak ada klip dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Selesai memilih gambar';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Hapus gambar yang dipilih';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gambar dipilih',
      one: '1 gambar dipilih',
      zero: 'Tidak ada gambar dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Selesai memilih stiker';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Hapus stiker yang dipilih';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stiker dipilih',
      one: '1 stiker dipilih',
      zero: 'Tidak ada stiker dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Gabungkan stiker terpilih menjadi satu lapisan';

  @override
  String get videoEditorCopyStyleLabel => 'Salin gaya';

  @override
  String get videoEditorPasteStyleLabel => 'Tempel gaya';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'Salin gaya klip ini';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => 'Salin gaya lapisan ini';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Tempel gaya yang disalin ke klip ini';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Tempel gaya yang disalin ke lapisan ini';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Tempel gaya yang disalin ke klip yang dipilih';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Tempel gaya yang disalin ke lapisan yang dipilih';

  @override
  String get videoEditorStyleCopied => 'Gaya disalin';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Masking warna tidak bisa ditempel ke $count klip. Bagian gaya lainnya sudah diterapkan.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lapisan dipilih',
      zero: 'Tidak ada lapisan dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Hapus lapisan yang dipilih';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Selesai memilih lapisan';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Pilih beberapa lapisan';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stiker',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Gabungkan';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Gabungkan klip yang dipilih';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Hapus klip yang dipilih';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Hapus bingkai yang dipilih';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Balikkan bingkai yang dipilih';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplikat bingkai yang dipilih';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Videomu harus minimal $seconds detik — ambil beberapa bingkai lagi.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Sebentar, kami sedang menggabungkan klipmu';

  @override
  String get videoEditorMergeFailed =>
      'Tidak dapat menggabungkan klip. Silakan coba lagi.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Sebentar, kami sedang mengubah foto-fotomu menjadi klip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Foto-foto itu tidak bisa diubah menjadi klip. Timeline-mu tidak berubah.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Sebentar, kami sedang mengubah klipmu menjadi foto-foto';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Klip itu tidak bisa diubah menjadi foto-foto. Timeline-mu tidak berubah.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Foto-foto itu tidak ditemukan. Timeline-mu tidak berubah.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Tekan lama untuk menyeret';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Timeline video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}d';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, dipilih';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Tutup pemilih warna';

  @override
  String get videoEditorPickColorTitle => 'Pilih warna';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Konfirmasi warna';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Pilih warna dari video';

  @override
  String get videoEditorEyedropperHint =>
      'Sentuh dan geser untuk memilih warna';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Berhenti memilih warna';

  @override
  String get videoEditorHueSemanticLabel => 'Rona';

  @override
  String get videoEditorLevelSemanticLabel => 'Level';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Ukuran kuas';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Pengaturan animasi';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animasi';

  @override
  String get videoEditorDrawFrameModeLabel => 'Gambar bingkai demi bingkai';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Setiap gambar tampil sebentar, lalu digantikan gambar berikutnya, seperti buku flip.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Durasi bingkai';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Sampai akhir';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Tampilkan bingkai sebelumnya';

  @override
  String get videoEditorDrawOnionSkinOff => 'Mati';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Bingkai $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Bingkai $current dari $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Bingkai sebelumnya';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Bingkai berikutnya';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Tutup detail postingan';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Tutup dialog bantuan';

  @override
  String get videoMetadataGotItButton => 'Mengerti!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Batas 64KB tercapai. Hapus beberapa konten untuk melanjutkan.';

  @override
  String get videoMetadataExpirationLabel => 'Kedaluwarsa';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Pilih waktu kedaluwarsa';

  @override
  String get videoMetadataScheduleLabel => 'Waktu posting';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Pilih waktu posting';

  @override
  String get videoMetadataScheduleNow => 'Sekarang';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Malam ini pukul $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Besok pukul $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Pilih tanggal dan waktu';

  @override
  String get videoMetadataSchedulePickerTitle => 'Kapan mau tayang?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Kasih jarak minimal $minutes menit.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Itu lebih dari $days hari lagi. Pilih yang lebih dekat.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Jadwalkan';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Menjadwalkan video ini untuk $time';
  }

  @override
  String get videoAudienceLabel => 'Audiens';

  @override
  String get videoAudienceEveryone => 'Semua orang';

  @override
  String get videoAudienceOnlyMe => 'Hanya aku';

  @override
  String get videoAudienceLocalHelp =>
      'Disimpan di Draf hanya di perangkat ini. Pilih Semua orang untuk memposting.';

  @override
  String get videoAudiencePrivateHelp =>
      'Mengunggah video, tapi hanya kamu yang bisa melihatnya di Divine. Kamu bisa menjadikannya publik nanti.';

  @override
  String get privateVideoUploaded =>
      'Videomu sudah diunggah, dan hanya kamu yang bisa melihatnya. Di profilmu ada ikon gemboknya.';

  @override
  String get privateVideoHideTitle => 'Jadikan video ini privat?';

  @override
  String get privateVideoHideMessage =>
      'Video hilang dari feed, pencarian, dan profil publikmu di Divine. Suka, komentar, dan loop tetap tersimpan dan kembali kalau kamu menjadikannya publik lagi. Salinan di luar Divine, atau yang disimpan orang lain, bisa tetap online.';

  @override
  String get privateVideoHideConfirm => 'Jadikan privat';

  @override
  String get privateVideoHidden =>
      'Sekarang hanya kamu yang bisa melihat video ini di Divine. Di profilmu, video ini bertanda gembok.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Video sudah disembunyikan di Divine, tapi filenya masih bisa dibuka lewat tautan langsung.';

  @override
  String get privateVideoFileOpenTitle => 'File video masih terbuka';

  @override
  String get privateVideoFileOpenMessage =>
      'Postingan disembunyikan, tapi filenya masih bisa diputar lewat tautan langsung.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Video ini mungkin belum sepenuhnya tersembunyi';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Orang lain mungkin masih bisa melihatnya, atau membuka filenya lewat tautan langsung. Kalau mencoba lagi tidak berhasil, tunggu beberapa menit.';

  @override
  String get privateVideoChangeFailed =>
      'Gagal mengubah siapa yang bisa melihat video ini. Coba lagi.';

  @override
  String get privateVideoLimitReached =>
      'Kamu sudah mencapai batas video privat. Jadikan salah satunya publik dulu.';

  @override
  String get privateVideoNotOnDivine =>
      'Video ini tidak ada di Divine, jadi tidak bisa disembunyikan. Kalau baru saja kamu posting, coba lagi beberapa menit lagi.';

  @override
  String get privateVideoShowTitle => 'Jadikan video ini publik?';

  @override
  String get privateVideoShowMessage =>
      'Semua orang bisa melihatnya lagi, lengkap dengan suka, komentar, dan loop. Butuh waktu hingga 10 menit sampai muncul di mana-mana.';

  @override
  String get privateVideoPostMessage =>
      'Video akan diposting sekarang, dan semua orang bisa melihatnya.';

  @override
  String get privateVideoShowConfirm => 'Jadikan publik';

  @override
  String get privateVideoPublicAgain =>
      'Videomu sudah publik lagi. Butuh waktu hingga 10 menit sampai muncul di mana-mana.';

  @override
  String get privateVideoNotice =>
      'Hanya kamu yang bisa melihat video ini di Divine.';

  @override
  String get privateVideoNotFound => 'Ini bukan salah satu video privatmu.';

  @override
  String get profilePrivateLabel => 'Privat';

  @override
  String get profilePrivateLoadFailed => 'Gagal memuat video privatmu';

  @override
  String get videoMetadataTitleLabel => 'Judul';

  @override
  String get videoMetadataDescriptionLabel => 'Deskripsi';

  @override
  String get videoMetadataTagsLabel => 'Tag';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Hapus tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Peringatan Konten';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Pilih peringatan konten';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Pilih semua yang berlaku untuk kontenmu';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Tetap aktif: videomu punya efek berkedip';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Tetap aktif: videomu berkedip cepat';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Memeriksa kedipan pada videomu…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Tetap aktif: tidak dapat memeriksa kedipan pada videomu';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Kami menambahkan peringatan cahaya berkedip';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Videomu berkedip cukup cepat untuk memengaruhi orang yang sensitif terhadap cahaya berkedip.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Izinkan orang lain menyimpan dan menggunakan kembali audio video ini.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Izinkan orang lain memakai video ini';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Mereka bisa menambahkannya ke klip mereka dan mempostingnya, dengan kredit untukmu.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Lisensi suara ini tidak mengizinkan penggunaan ulang.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Videomu sudah tayang, tapi suaranya belum terbit. Edit videonya untuk membagikan suaranya.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Kolaborator';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Tambah kolaborator';

  @override
  String get videoMetadataMutualFollowersSearchText =>
      'Pengikut saling mengikuti';

  @override
  String get videoMetadataInspiredByLabel => 'Terinspirasi oleh';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Atur inspirasi';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Kreator ini tidak dapat direferensikan.';

  @override
  String get videoMetadataPostDetailsTitle => 'Detail postingan';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Disimpan ke perpustakaan';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Gagal menyimpan';

  @override
  String get videoMetadataGoToLibraryButton => 'Pergi ke Perpustakaan';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Tombol simpan untuk nanti';

  @override
  String get videoMetadataSavingVideoHint => 'Menyimpan video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Simpan video ke draf dan $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Simpan video ke draf. Belum ada video hasil render, jadi tidak ada salinan di $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Simpan untuk Nanti';

  @override
  String get videoMetadataPostSemanticLabel => 'Tombol posting';

  @override
  String get videoMetadataPublishVideoHint => 'Publikasikan video ke feed';

  @override
  String get videoMetadataPostingVideoHint => 'Menyiapkan videomu';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Bagikan juga ke feed saya';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Jika dimatikan, video ini hanya tetap di utas komentar.';

  @override
  String get videoMetadataFormNotReadyHint => 'Isi formulir untuk mengaktifkan';

  @override
  String get videoMetadataPostButton => 'Posting';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Buka layar pratinjau postingan';

  @override
  String get videoMetadataShareTitle => 'Bagikan';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Detail video';

  @override
  String get videoMetadataClassicDoneButton => 'Selesai';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Putar pratinjau';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Jeda pratinjau';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Tutup pratinjau video';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Hapus';

  @override
  String get fullscreenFeedRemovedMessage => 'Video dihapus';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Tidak ada lagi yang bisa diputar di sini';

  @override
  String get settingsBadgesTitle => 'Badge';

  @override
  String get settingsBadgesSubtitle =>
      'Terima penghargaan dan cek status badge yang diberikan.';

  @override
  String get badgesTitle => 'Badge';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Ikuti komunitas';

  @override
  String get badgeSubscribedAction => 'Mengikuti komunitas';

  @override
  String get badgeAcceptedHoldersTitle => 'Orang di komunitas ini';

  @override
  String get badgeSubscriptionLoadError =>
      'Langganan lencana kamu tidak dapat dimuat. Coba lagi.';

  @override
  String get badgesLoadError => 'Gagal memuat badge';

  @override
  String get badgesUpdateError => 'Gagal memperbarui badge';

  @override
  String get badgesAwardedEmptyTitle => 'Belum ada badge yang diberikan';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Saat seseorang memberimu badge Nostr, akan muncul di sini.';

  @override
  String get badgesStatusAccepted => 'Diterima';

  @override
  String get badgesStatusNotAccepted => 'Belum diterima';

  @override
  String get badgesActionRemove => 'Hapus';

  @override
  String get badgesActionAccept => 'Terima';

  @override
  String get badgesActionReject => 'Tolak';

  @override
  String get badgesIssuedEmptyTitle => 'Belum ada badge yang diberikan';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Badge yang kamu berikan akan menampilkan status penerimaan di sini.';

  @override
  String get badgesIssuedNoRecipients =>
      'Tidak ada penerima untuk penghargaan ini.';

  @override
  String get badgesRecipientAcceptedStatus => 'Diterima oleh penerima';

  @override
  String get badgesRecipientWaitingStatus => 'Menunggu penerima';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Disembunyikan ($count)',
      one: 'Disembunyikan (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Pulihkan';

  @override
  String get badgesHiddenSnackbar => 'Lencana disembunyikan';

  @override
  String get badgesHiddenSnackbarUndo => 'Urungkan';

  @override
  String get badgesTabAwarded => 'Diterima';

  @override
  String get badgesTabCreated => 'Dibuat';

  @override
  String get badgesTabIssued => 'Diberikan';

  @override
  String get badgesCreateAction => 'Lencana baru';

  @override
  String get badgesCreatedEmptyTitle => 'Belum ada lencana buatanmu';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Buat satu dan berikan ke orang yang pantas menerimanya.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diberikan ke $count orang',
      one: 'Diberikan ke 1 orang',
      zero: 'Belum diberikan',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Lencana baru';

  @override
  String get badgeEditorEditTitle => 'Ubah lencana';

  @override
  String get badgeEditorNameLabel => 'Nama';

  @override
  String get badgeEditorNameHint => 'Pencuri Panggung';

  @override
  String get badgeEditorIdentifierLabel => 'Pengenal';

  @override
  String get badgeEditorIdentifierHelp =>
      'Bagian dari alamat lencana, jadi tidak berubah setelah lencananya ada.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Kamu sudah punya lencana dengan pengenal ini. Ubah yang itu — menerbitkan di sini akan menggantikannya.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Setiap lencana butuh pengenal — ketik sendiri kalau nama tidak mengisinya.';

  @override
  String get badgeEditorDescriptionLabel => 'Deskripsi';

  @override
  String get badgeEditorDescriptionHint =>
      'Untuk yang mencuri perhatian lewat satu loop saja.';

  @override
  String get badgeEditorArtworkLabel => 'Gambar';

  @override
  String get badgeEditorArtworkAdd => 'Tambah gambar';

  @override
  String get badgeEditorArtworkReplace => 'Ganti';

  @override
  String get badgeEditorArtworkError => 'Gambar itu gagal diunggah';

  @override
  String get badgeEditorArtworkRequired => 'Setiap lencana butuh gambar.';

  @override
  String get badgeEditorArtworkRemove => 'Hapus gambar';

  @override
  String get badgeEditorArtworkSheetTitle => 'Gambar lencana';

  @override
  String get badgeDetailDeleteAction => 'Hapus lencana';

  @override
  String get badgeDetailDeleteTitle => 'Hapus lencana ini?';

  @override
  String get badgeDetailDeleteBody =>
      'Ini meminta relai menghapus lencana dan semua pemberian yang kamu lakukan. Relai boleh menolak, dan yang sudah menyematkannya tetap menyimpannya di profil sampai mereka melepasnya.';

  @override
  String get badgeDetailDeleteConfirm => 'Hapus';

  @override
  String get badgeEditorSaveAction => 'Terbitkan lencana';

  @override
  String get badgeEditorSaveError => 'Lencana gagal diterbitkan';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays tidak merespons, jadi kalau kamu menerbitkan lencana ini sekarang, lencana yang tidak bisa kami lihat mungkin tertimpa. Tidak ada yang diterbitkan. Coba lagi, atau hapus relay itu.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Relay Divine tidak merespons, jadi kalau kamu menerbitkan lencana ini sekarang, lencana yang tidak bisa kami lihat mungkin tertimpa. Tidak ada yang diterbitkan. Coba lagi sebentar lagi.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Tidak satu pun relay kamu bisa dihubungi, jadi tidak ada yang diterbitkan. Cek koneksimu dan coba lagi.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Lencana ini sudah tidak ada di relay kamu, jadi tidak ada yang bisa diperbarui. Mungkin sudah dihapus di aplikasi lain.';

  @override
  String get relaysManageAction => 'Kelola relay';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays tidak merespons, jadi tidak ada yang diubah. Coba lagi, atau hapus relay itu.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Relay Divine tidak merespons, jadi tidak ada yang diubah. Coba lagi sebentar lagi.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Tidak satu pun relay kamu bisa dihubungi, jadi tidak ada yang diubah. Cek koneksimu dan coba lagi.';

  @override
  String get badgeEditorLoadError => 'Lencana ini gagal dimuat';

  @override
  String get badgeDetailTitle => 'Lencana';

  @override
  String get badgeDetailMadeBy => 'Dibuat oleh';

  @override
  String get badgeDetailWatchSeriesAction => 'Tonton seri momen terbaik';

  @override
  String get badgeDetailRecipientsTitle => 'Diberikan ke';

  @override
  String get badgeDetailNoRecipients => 'Belum ada yang punya ini.';

  @override
  String get badgeDetailAwardAction => 'Berikan lencana ini';

  @override
  String get badgeDetailEditAction => 'Ubah lencana';

  @override
  String get badgeDetailShareAction => 'Bagikan';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Lihat lencana ini di Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Tarik lencana';

  @override
  String get badgeDetailRevokeTitle => 'Tarik lencana ini?';

  @override
  String get badgeDetailRevokeBody =>
      'Ini meminta relai menghapus pemberian yang kamu lakukan untuk orang ini. Relai boleh menolak, dan kalau lencananya sudah disematkan, lencana itu tetap di profilnya sampai dia melepasnya. Bagaimanapun, dia tidak diberi tahu.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Ini meminta relai menghapus pemberian yang kamu buat untuk dirimu sendiri, dan melepas lencana dari profilmu. Kalau relai menolak penghapusan, tidak ada yang berubah.';

  @override
  String get badgeDetailRevokeConfirm => 'Tarik';

  @override
  String get badgeDetailRevokeSuccess => 'Lencana ditarik';

  @override
  String get badgeDetailBlockClaimantsAction => 'Blokir pengklaim lencana';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Blokir pengklaim lencana';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Tidak bisa memuat pengklaim lencana ini';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Belum ada yang mengklaim lencana ini';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Kami tidak menemukan pengklaim saat ini untuk diblokir.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blokir $count pengklaim?',
      one: 'Blokir 1 pengklaim?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ini memblokir $count akun yang sedang mengklaim lencana ini. Postingan mereka akan keluar dari feed-mu, dan mereka tidak akan diberi tahu.',
      one: 'Ini memblokir akun yang sedang mengklaim lencana ini. Postingannya akan keluar dari feed-mu, dan mereka tidak akan diberi tahu.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blokir $count akun',
      one: 'Blokir 1 akun',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Blokir pengklaim lencana berikutnya';

  @override
  String get badgeAutoBlockHelp =>
      'Saat kamu kembali, perangkat ini memeriksa siapa yang baru mengklaim lencana. Blokir disinkronkan antarperangkat. Menonaktifkannya di Keamanan tidak menghapus blokir yang sudah ada.';

  @override
  String get badgeAutoBlockEnabled =>
      'Blokir otomatis aktif untuk lencana ini.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Pengklaim lencana diblokir';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Tidak bisa memblokir pengklaim lencana';

  @override
  String get badgeDetailLoadError => 'Lencana ini gagal dimuat';

  @override
  String get badgeDetailMissing =>
      'Kami tidak menemukan lencana ini di relai mana pun.';

  @override
  String get badgeDetailActionError => 'Itu tidak berhasil';

  @override
  String get badgeAwardTitle => 'Berikan lencana';

  @override
  String get badgeAwardPickAction => 'Pilih orang';

  @override
  String get badgeAwardManualLabel => 'Atau tempel kunci';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Pilih setidaknya satu orang.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berikan ke $count orang',
      one: 'Berikan ke 1 orang',
      zero: 'Berikan lencana',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Berikan';

  @override
  String get badgeAwardToProfileAwarded => 'Sudah diberikan';

  @override
  String get badgeAwardToProfileSuccess => 'Lencana diberikan';

  @override
  String get profileBadgeAwardedBy => 'Diberikan oleh';

  @override
  String get profileBadgeRecipients => 'Penerima';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count lagi';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Lencana $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Lencana';

  @override
  String get profileBadgeFooterBody =>
      'Badge adalah penghargaan kecil yang bisa dibuat siapa saja di Nostr. Beri satu untuk teman, kreator, atau siapa pun yang membuat harimu.';

  @override
  String get profileBadgeFooterLink => 'Buat lencanamu sendiri';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Panduan keluarga';

  @override
  String get minorAccountReviewWelcomeTitle => 'Belum 16 tahun? Nggak apa-apa.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'Kami butuh satu langkah lagi';

  @override
  String get minorAccountReviewModerationBody =>
      'Kami diminta memeriksa akun ini lebih teliti karena mungkin milik seseorang di bawah 16 tahun. Alur ini menjaga langkah berikutnya tetap privat dan menunjukkan jalur yang tepat untuk usiamu.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Aturannya tidak sama di mana-mana';

  @override
  String get minorAccountReviewRulesBody =>
      'Setiap negara dan wilayah punya cara berbeda soal remaja memakai media sosial. Karena itu kami meminta keluarga untuk pelan-pelan, memeriksa faktanya, dan memilih langkah berikutnya bersama.';

  @override
  String get minorAccountReviewApproachTitle => 'Bagaimana Divine memandangnya';

  @override
  String get minorAccountReviewApproachBody =>
      'Menurut kami, kebiasaan sehat dengan teknologi lahir dari berhenti sejenak, merenung, dan mengalihkan perhatian ke hal yang lebih baik — bukan dari memata-matai anak atau menjadikan orang tua sebagai pengawas. Penelitian pun mendukung itu.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Lebih banyak untuk keluarga';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Baca kebijakan Divine untuk anak';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Kunjungi panduan keluarga Divine untuk tips praktis, alat percakapan, dan materi yang membantu remaja memakai media sosial dengan lebih aman.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Dapatkan panduan dan tips keluarga';

  @override
  String get minorAccountReviewFooter =>
      'Kalau usiamu 16 tahun atau lebih dan kamu sampai ke sini karena keliru, hubungi dukungan Divine supaya orang sungguhan bisa memeriksanya.';

  @override
  String get minorAccountReviewTitle => 'Peninjauan akun';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Memeriksa status akun...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Tunggu sebentar sementara kami memastikan status peninjauan akun ini.';

  @override
  String get minorAccountReviewDefaultTitle => 'Peninjauan akun diperlukan';

  @override
  String get minorAccountReviewDefaultBody =>
      'Kami perlu meninjau akun ini sebelum bisa memakai Divine seperti biasa.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ID kasus: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ID kasus';

  @override
  String get minorAccountReviewRestrictionsTitle => 'Yang dibatasi saat ini';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Memposting dan menerbitkan dihentikan sementara';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Komentar, suka, repost, dan mengikuti dihentikan sementara';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Memulai atau membalas pesan biasa dihentikan sementara';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Dukungan dan pesan moderasimu tetap tersedia';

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
  String get minorAccountReviewOpenModerationMessage => 'Buka pesan moderasi';

  @override
  String get minorAccountReviewOpenReviewPage => 'Buka halaman peninjauan';

  @override
  String get minorAccountReviewCheckAgain => 'Periksa lagi';

  @override
  String get minorAccountReviewLogOut => 'Keluar';

  @override
  String get minorAccountReviewNextStepTitle => 'Langkah berikutnya';

  @override
  String get minorAccountReviewNextStepBody =>
      'Buka pusat dukungan atau pesan moderasimu kalau kamu butuh bantuan soal peninjauan ini.';

  @override
  String get minorAccountReviewInProgressTitle => 'Peninjauan sedang berjalan';

  @override
  String get minorAccountReviewInProgressBody =>
      'Untuk sekarang kami sudah punya yang dibutuhkan. Tim kami sedang meninjau kasus ini sebelum mengembalikan akses akun seperti biasa.';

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
  String get minorAccountReviewUnder13Title => 'Akun di bawah 13 tahun';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Kalau akun ini milik seseorang di bawah 13 tahun, orang tua atau wali harus mengirim email ke $supportEmail dan menyertakan ID kasus.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Kami belum bisa memberimu akun';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine tidak dibuat untuk anak di bawah 13 tahun, dan aturan media sosial di berbagai negara mengikat tangan kami.\n\nBanyak hal di internet mendorongmu berbohong demi mendapat yang kamu mau, dan kami benci itu. Itu pelajaran yang salah untuk hidup, dan kami tidak akan mengajarkannya di sini.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Yang bisa dilakukan keluargamu sebagai gantinya';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Orang tua atau wali bisa memegang akunnya dan yang memposting, dan kamu tentu boleh ikut tampil di videonya bersama mereka. Kami ingin keluarga menikmati Divine dengan cara yang pas buat mereka.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Saat kamu berusia 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Tergantung aturan di tempat tinggalmu, kamu mungkin bisa kembali dan mengajukan akun sendiri. Kalau saat itu usiamu 13 sampai 15, kamu butuh izin dari orang tua atau wali.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Kenapa kami tidak akan menyuruhmu sekadar klik kembali';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Banyak bagian internet dirancang untuk memberi imbalan kepada orang yang mengatakan apa pun asal bisa lolos gerbang. Kami rasa itu tidak bagus. Ya, kamu bisa kembali dan bilang usiamu lebih tua dari sebenarnya, tapi itu tidak jujur, dan kami tidak akan mengarahkanmu untuk berbohong demi mendapat apa yang kamu mau.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Kami berusaha membantu anak muda memakai Divine dengan cara yang sehat dan positif untuk mereka dan orang-orang di sekitar mereka. Kami juga harus mengikuti hukum yang berbeda-beda di tiap tempat. Jadi, kalau kamu di bawah 13 tahun, jawabannya adalah kamu belum bisa punya akun sendiri hari ini.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Petunjuk dukungan untuk orang tua';

  @override
  String get minorAccountReviewErrorTitle =>
      'Kami tidak bisa memuat status peninjauan akunmu.';

  @override
  String get minorAccountReviewErrorBody => 'Coba lagi sebentar lagi.';

  @override
  String get minorAccountReviewTryAgain => 'Coba lagi';

  @override
  String get minorAccountReviewBackToReview => 'Kembali ke peninjauan akun';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Dukungan orang tua';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Orang tua atau wali harus menghubungi Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Untuk akun yang kemungkinan di bawah 13 tahun, langkah berikutnya adalah orang tua atau wali menghubungi lewat email.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Email dukungan';

  @override
  String get minorAccountReviewCopySupportEmail => 'Salin email dukungan';

  @override
  String get minorAccountReviewSupportEmailCopied => 'Email dukungan disalin';

  @override
  String get minorAccountReviewCopyCaseId => 'Salin ID kasus';

  @override
  String get minorAccountReviewCaseIdCopied => 'ID kasus disalin';

  @override
  String get minorAccountReviewUnavailable => 'Tidak tersedia';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Minta orang tua atau wali menyertakan ID kasus dan menjelaskan bahwa mereka menghubungi Divine soal peninjauan akun ini.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Peninjauan akun di bawah 13 untuk kasus $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Halo tim dukungan Divine,\n\nsaya orang tua atau wali dari anak di bawah 13 tahun dan menghubungi Divine soal kasus peninjauan akun $caseId.\n\nTerima kasih.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulasi peninjauan akun anak di bawah umur';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Status saat ini';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Dibatasi ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktif';

  @override
  String get devOptionsMinorReviewStateLoading => 'Memuat...';

  @override
  String get devOptionsMinorReviewStateError => 'Gagal memuat status';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Bersihkan penggantian simulasi';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Pakai lagi backend atau status aktif bawaan';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Simulasikan kasus peninjauan 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Akun dibatasi dengan jalur kontak orang tua';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simulasikan kasus dukungan di bawah 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Akun dibatasi dengan petunjuk hanya lewat email orang tua';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulasi peninjauan akun anak di bawah umur dibersihkan';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Simulasi kasus dukungan di bawah 13 diaktifkan';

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
      'Simulasi anak di bawah umur yang dilindungi';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Status saat ini';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Anak di bawah umur yang dilindungi (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Tidak dilindungi';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Memuat…';

  @override
  String get devOptionsProtectedMinorStateError => 'Gagal membaca status';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Tanpa penggantian (status akun sebenarnya)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Penggantian: dipaksa dilindungi';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Penggantian: dipaksa tidak dilindungi';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simulasikan anak di bawah umur yang dilindungi (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Paksa status anak-dilindungi untuk menguji proteksi #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simulasikan orang dewasa';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Paksa tidak dilindungi (penolakan eksplisit, beda dengan tanpa penggantian)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Bersihkan penggantian';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Kembali ke status akun sebenarnya dari Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Status anak-dilindungi dipaksa aktif';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Status anak-dilindungi dipaksa nonaktif';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Penggantian anak-dilindungi dibersihkan';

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
  String get commentsRecordVideoButtonLabel => 'Rekam komentar video';

  @override
  String get commentsOpenVideoLabel => 'Buka komentar video';

  @override
  String get commentsMuteVideoReplyLabel => 'Bisukan balasan video';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Aktifkan suara balasan video';

  @override
  String get commentsOpenReplyParentLabel => 'Buka video yang dibalas ini';

  @override
  String get commentsReplyParentSectionTitle => 'Menanggapi';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Balas $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Balas video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Akun $platform terverifikasi: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Akun terverifikasi';

  @override
  String get profileEditGetVerifiedCta => 'Verifikasi diri';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Hubungkan akun media sosialmu biar orang tahu ini memang kamu.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Kunjungi situs web: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Situs web tidak bisa dibuka';

  @override
  String get videoMetadataEditCoverTitle => 'Edit sampul';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Buang perubahan sampul';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Gunakan bingkai yang dipilih sebagai sampul video';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Gulir video untuk memilih bingkai sampul';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episode $number dari $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Potong di sini';

  @override
  String get videoEditorSeriesRemoveCut => 'Hapus potongan';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Potongan antara episode $first dan episode $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Seri 60s';

  @override
  String get videoRecorderSixtySecondsTitle =>
      'Satu menit, dalam beberapa episode';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Video Divine berdurasi maksimal 6,3 detik, jadi menitmu dipotong menjadi beberapa episode yang diposting berurutan sebagai seri. Mau potongan lain? Geser atau tambahkan potongan di editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Cari atau tambahkan tag';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Tambahkan tag agar orang menemukan videomu';

  @override
  String get videoMetadataTagsPickerNoResults => 'Tidak ada tag yang cocok';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtag bisa sampai $max karakter.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Kamu bisa menambahkan hingga $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Kamu bisa menambahkan hingga $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hapus $count untuk memberi ruang.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count dari $max karakter',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Tambahkan \"#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, dari stiker di videomu';
  }

  @override
  String get authUnder16Prefix => 'Belum 16 tahun? Tidak apa-apa. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Ini alasannya';

  @override
  String get generalSettingsHoldToRecord => 'Tahan untuk merekam';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Rekaman dimulai saat menahan dan berhenti saat dilepas';

  @override
  String get settingsBackUpRecordings => 'Cadangkan rekaman ke galeri';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Menyimpan salinan setiap rekaman baru ke galerimu. Aplikasi lain dan cadangan foto di cloud bisa melihatnya di sana.';

  @override
  String get settingsMirrorFrontCamera => 'Cerminkan kamera depan';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Menyimpan klip kamera depan persis seperti di pratinjau. Teks di dalam bidikan akan terbaca terbalik.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video dipublikasikan ke profilmu',
      one: 'Video dipublikasikan ke profilmu',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Kirim pesan';

  @override
  String get emojiPickerSearchHint => 'Cari';

  @override
  String get emojiCategoryRecent => 'Terbaru';

  @override
  String get emojiCategorySmileys => 'Smiley & Orang';

  @override
  String get emojiCategoryAnimals => 'Hewan & Alam';

  @override
  String get emojiCategoryFood => 'Makanan & Minuman';

  @override
  String get emojiCategoryActivities => 'Aktivitas';

  @override
  String get emojiCategoryTravel => 'Perjalanan & Tempat';

  @override
  String get emojiCategoryObjects => 'Objek';

  @override
  String get emojiCategorySymbols => 'Simbol';

  @override
  String get emojiCategoryFlags => 'Bendera';

  @override
  String get videoEditorMarkerLabel => 'Penanda';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Tambahkan penanda timeline';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Hapus penanda timeline';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Hapus penanda di posisi pemutaran';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Hapus penanda?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Ini menghapus penanda dari timeline. Editan Anda tetap utuh.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Bisukan atau aktifkan semua trek';

  @override
  String get videoEditorSplitFailed => 'Pembagian gagal. Silakan coba lagi.';

  @override
  String get videoEditEditSubtitles => 'Edit subtitle';

  @override
  String get subtitleEditorTitle => 'Edit subtitle';

  @override
  String get subtitleEditorSave => 'Simpan';

  @override
  String get subtitleEditorProcessing =>
      'Subtitle masih dibuat. Cek lagi sebentar.';

  @override
  String get subtitleEditorNoSpeech =>
      'Tidak ada percakapan yang terdeteksi di video ini, jadi tidak ada yang perlu disubtitle.';

  @override
  String get subtitleEditorWriteOwn => 'Tulis sendiri';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Video ini sudah punya subtitle. Kalau kamu menulis yang baru, subtitle lama akan diganti saat disimpan.';

  @override
  String get subtitleEditorAddCue => 'Tambah baris';

  @override
  String get subtitleEditorRemoveCue => 'Hapus baris ini';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Video tidak bisa diputar sekarang, tapi kamu tetap bisa memperbaiki takarirnya.';

  @override
  String get subtitleEditorPlayPreview => 'Putar video';

  @override
  String get subtitleEditorPausePreview => 'Jeda video';

  @override
  String get subtitleEditorInvalidHint =>
      'Setiap baris butuh teks dan waktu selesai setelah waktu mulai.';

  @override
  String get subtitleEditorLoadError =>
      'Tidak bisa memuat subtitle. Coba lagi.';

  @override
  String get subtitleEditorSaveSuccess => 'Subtitle diperbarui';

  @override
  String get subtitleEditorSaveError =>
      'Tidak bisa menyimpan subtitle. Coba lagi.';

  @override
  String get subtitleEditorRetry => 'Coba lagi';

  @override
  String get subtitleEditorCueHint => 'Teks keterangan';

  @override
  String get imageCropEditorRotateLabel => 'Putar';

  @override
  String get imageCropEditorFlipLabel => 'Balik';

  @override
  String get imageCropEditorResetLabel => 'Atur ulang';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Batalkan pemangkasan';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Terapkan pemangkasan';

  @override
  String get imageCropEditorProcessing => 'Menerapkan pemangkasan…';

  @override
  String get backgroundUploadNotificationTitle => 'Mengunggah video';

  @override
  String get monetizationSettingsTitle => 'Dukungan kreator';

  @override
  String get monetizationSettingsSubtitle =>
      'Tambahkan tautan tip dan langganan';

  @override
  String get monetizationSettingsIntroTitle => 'Hanya tautan keluar';

  @override
  String get monetizationSettingsIntroBody =>
      'Tambahkan tujuan yang kamu kelola sendiri. Divine tidak pernah memproses pembayaran dan tidak membuka konten di aplikasi lewat tautan ini.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tautan aktif di profilmu',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Kirim tip';

  @override
  String get monetizationSettingsSubscriptionSection => 'Langganan / dukung';

  @override
  String get monetizationSettingsSave => 'Simpan tautan dukungan';

  @override
  String get monetizationSettingsSaving => 'Menyimpan...';

  @override
  String get monetizationSettingsSaved => 'Tautan dukungan diperbarui';

  @override
  String get monetizationSettingsSaveFailed =>
      'Tautan dukungan gagal disimpan. Periksa koneksimu dan coba lagi.';

  @override
  String get monetizationSettingsErrorEmpty => 'Tambahkan handle atau URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Tautan itu sepertinya tidak benar.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Pakai tautan untuk penyedia ini.';

  @override
  String get monetizationSettingsHintCashApp =>
      '\$cashtag atau tautan cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'Handle atau tautan PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Handle atau tautan Venmo';

  @override
  String get monetizationSettingsHintPatreon => 'Handle atau tautan Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Domain atau tautan Substack';

  @override
  String get monetizationSettingsHintMedium => 'Handle atau tautan Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Slug atau tautan Open Collective';

  @override
  String get profileSupportSheetTitle => 'Dukung kreator ini';

  @override
  String get profileSupportSheetBody =>
      'Tautan ini terbuka di luar Divine. Tidak ada di sini yang membuka konten di aplikasi.';

  @override
  String get profileSupportTipSection => 'Kirim tip';

  @override
  String get profileSupportSubscriptionSection => 'Langganan / dukung';

  @override
  String get profileSupportButtonLabel => 'Dukung';

  @override
  String get monetizationTipsSettingsTitle => 'Tip';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Tambahkan tautan tip yang bersifat opsional';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Hanya tip opsional';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Tip adalah hadiah opsional antarpengguna. Tip tidak membuka konten, langganan, fitur, peringkat, visibilitas, atau akses di Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tautan tip aktif di profilmu',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Simpan tautan tip';

  @override
  String get monetizationTipsSettingsSaved => 'Tautan tip diperbarui';

  @override
  String get profileTipButtonLabel => 'Tip';

  @override
  String get profileTipSheetTitle => 'Beri tip ke kreator ini';

  @override
  String get profileTipSheetBody =>
      'Tautan tip terbuka di luar Divine. Sifatnya opsional dan tidak membuka konten, langganan, fitur, atau akses di Divine.';

  @override
  String get settingsStorageTitle => 'Penyimpanan';

  @override
  String get settingsStorageUsedByDivine => 'Dipakai Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Aplikasi lain dan sistem';

  @override
  String get settingsStorageFreeLegend => 'Ruang kosong';

  @override
  String get settingsStorageFreeUpSpace => 'Kosongkan ruang';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Kosongkan $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Klip dan draf kamu tetap aman.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Kosongkan $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Ini menghapus video yang di-cache, thumbnail, dan file yang tidak lagi dipakai klip atau draf mana pun. Klip dan draf kamu tetap aman.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Kosongkan';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size dikosongkan';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Cache video';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Video yang kamu tonton disimpan sebentar supaya langsung diputar lain kali.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Otomatis, hingga $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Hingga $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Atasi masalah';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Periksa klip atau reset data aplikasi';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '$count klip tidak bisa diputar';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'File video hilang. Ketuk untuk menghapus.';

  @override
  String settingsStorageTrashTitle(int count) {
    return '$count klip dihapus';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Masih memakai $size. Ketuk untuk mengosongkan sampah.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Ini termasuk klip dari akunmu yang lain di perangkat ini.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return '$count rekaman tidak ada di pustakamu';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size terpakai. Ketuk untuk menghapus.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return 'Hapus $count rekaman?';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tidak ada klip atau draf yang memakai rekaman-rekaman ini, tapi semuanya tetap videomu. Menghapusnya membebaskan $size. Ini tidak bisa dibatalkan.',
      one:
          'Tidak ada klip atau draf yang memakai rekaman ini, tapi ini tetap videomu. Menghapusnya membebaskan $size. Ini tidak bisa dibatalkan.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Rekaman dihapus';

  @override
  String get settingsStorageChecking => 'Memeriksa…';

  @override
  String get settingsStorageMeasuring => 'Menghitung…';

  @override
  String get settingsStorageContentSectionTitle => 'Klip dan draf kamu';

  @override
  String get settingsStorageLibraryDescription =>
      'Periksa klip rusak yang berkas videonya hilang.';

  @override
  String get settingsStorageScanButton => 'Periksa pustaka';

  @override
  String get settingsStorageLibraryHealthy => 'Tidak ada klip rusak ditemukan';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Klip rusak dihapus';

  @override
  String get settingsStorageError => 'Terjadi kesalahan';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Cache video maksimum';

  @override
  String get settingsStorageAutoCacheTitle => 'Atur ukuran otomatis';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Mengecil saat ponselmu makin penuh untuk membantu menjaga ruang penyimpanan tetap tersedia.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Memakai hingga $size untuk video';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Lebih kecil dari biasanya karena ruang ponselmu hampir habis';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => 'Hapus klip rusak?';

  @override
  String get settingsStorageRepairDescription =>
      'Kalau aplikasi sering crash atau berperilaku aneh, reset data lokalnya biasanya menyelesaikan masalah. Klip dan draf kamu tetap aman.';

  @override
  String get settingsStorageRepairButton => 'Reset data aplikasi';

  @override
  String get settingsStorageRepairConfirmTitle => 'Reset data aplikasi?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Ini menghapus data feed di cache dan file sementara. Klip, draf, pengaturan, dan sesi login kamu tetap ada, tapi setelahnya kamu harus memulai ulang aplikasi.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size akan dihapus';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Reset';

  @override
  String get settingsStorageRepairInProgress => 'Mereset…';

  @override
  String get settingsStorageRepairSuccess =>
      'Selesai — mulai ulang aplikasi untuk menuntaskan.';

  @override
  String get settingsStorageRepairFailure =>
      'Tidak semuanya bisa direset. Coba lagi setelah memulai ulang.';

  @override
  String get nostrSettingsSignatureVerification => 'Verifikasi tanda tangan';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Pilih kapan Divine memeriksa tanda tangan event relay. ID event selalu divalidasi terlebih dahulu.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Semua relay';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Paling aman. Verifikasi tanda tangan setiap event relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relay tidak tepercaya';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Lewati pemeriksaan untuk relay yang sudah ada di pool yang kamu konfigurasi.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Relay non-Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Percayai relay Divine, verifikasi sisanya.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle => 'Bagikan videomu ke platform lain';

  @override
  String get crosspostingSignInRequired =>
      'Masuk dengan Divine untuk mengatur crossposting';

  @override
  String get crosspostingLoadFailed =>
      'Nggak bisa memuat pengaturan crosspostingmu';

  @override
  String get crosspostingNoPlatforms =>
      'Belum ada platform crossposting yang tersedia sekarang';

  @override
  String get crosspostingRetry => 'Coba lagi';

  @override
  String get crosspostingNotConnected => 'Tidak terhubung';

  @override
  String get crosspostingConnected => 'Terhubung';

  @override
  String get crosspostingNeedsReconnect => 'Perlu dihubungkan ulang';

  @override
  String get crosspostingConnect => 'Hubungkan';

  @override
  String get crosspostingReconnect => 'Hubungkan ulang';

  @override
  String get crosspostingDisconnect => 'Putuskan';

  @override
  String get crosspostingModeOff => 'Nonaktif';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle => 'Kamu pilih per video';

  @override
  String get crosspostingModeAutomatic => 'Otomatis';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Video berikutnya diposting otomatis — hanya video yang kamu publikasikan setelah ini diaktifkan';

  @override
  String get crosspostingNotConnectedError =>
      'Hubungkan platform ini dulu untuk mengubah cara postingnya.';

  @override
  String get crosspostingGenericError => 'Ada yang salah. Coba lagi.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Halaman masuk nggak pernah merespons. Kalau kamu sudah selesai menghubungkan di sana, muat ulang — akunmu mungkin sudah tertaut.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform terhubung';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Nggak bisa menghubungkan $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Koneksi dibatalkan di $platform';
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
      'Pendukung mendapat paket stiker tambahan untuk video dan obrolan.';

  @override
  String get supporterJoinLabel => 'Jadi pendukung';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name adalah $badge';
  }

  @override
  String get supporterLightboxBadge => 'Pendukung Divine';

  @override
  String get supporterLightboxBody =>
      'Mendukung aplikasi independen untuk internet yang lebih terbuka dan kreatif.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Membantu Divine tetap independen';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Mendukung fitur-fitur baru yang seru';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Menghidupkan komunitas yang lebih kreatif';

  @override
  String get supporterLightboxMaybeLater => 'Nanti saja';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Pendukung Divine';

  @override
  String get supporterTileSubtitle =>
      'Dukung Divine dengan langganan opsional.';

  @override
  String get supporterHeroTitle => 'Bantu Divine tetap berjalan';

  @override
  String get supporterActiveBadge =>
      'Kamu Pendukung Divine. Terima kasih sudah menjaga ini tetap berjalan.';

  @override
  String get supporterPreparingCheckout => 'Menyiapkan pembayaran…';

  @override
  String get supporterPurchasePending => 'Pembelianmu menunggu persetujuan.';

  @override
  String get supporterPurchaseConfirming => 'Mengonfirmasi dukunganmu…';

  @override
  String get supporterStoreChecking => 'Memeriksa toko…';

  @override
  String get supporterUnavailable =>
      'Langganan pendukung tidak tersedia di sini saat ini.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Di versi Divine ini, keanggotaan hanya lewat Google Play atau App Store. Cara lain untuk mendukung Divine segera hadir.';

  @override
  String get supporterPricePerMonth => 'per bulan';

  @override
  String get supporterPricePerYear => 'per tahun';

  @override
  String supporterSavePercent(String percent) {
    return 'Hemat $percent';
  }

  @override
  String get supporterRestorePurchases => 'Pulihkan pembelian';

  @override
  String get supporterTermsOfUse => 'Ketentuan Penggunaan';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Paket diperpanjang otomatis dengan harga yang ditampilkan sampai kamu membatalkannya. Batalkan kapan saja di pengaturan langganan App Store, paling lambat 24 jam sebelum perpanjangan berikutnya.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Paket diperpanjang otomatis dengan harga yang ditampilkan sampai kamu membatalkannya. Batalkan kapan saja di pengaturan langganan Google Play, paling lambat 24 jam sebelum perpanjangan berikutnya.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation termasuk dalam langganan Pendukung. Setelah jadi Pendukung, batalkan langganan terpisah Divine Confirmation di pengaturan App Store agar kamu tidak ditagih untuk keduanya.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation termasuk dalam langganan Pendukung. Setelah jadi Pendukung, batalkan langganan terpisah Divine Confirmation di pengaturan Google Play agar kamu tidak ditagih untuk keduanya.';

  @override
  String get supporterDismissError => 'Tutup kesalahan';

  @override
  String get supporterErrorStoreUnavailable =>
      'Toko tidak tersedia di perangkat ini.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Pembelian tidak selesai. Kamu tidak ditagih.';

  @override
  String get supporterErrorOfferChanged =>
      'Harga atau penawaran berubah sebelum kamu membayar. Kamu tidak ditagih. Periksa paketnya dan coba lagi.';

  @override
  String get supporterErrorPurchasePending =>
      'Pembelianmu menunggu persetujuan.';

  @override
  String get supporterErrorRestoreFailed =>
      'Tidak ada langganan pendukung yang ditemukan untuk dipulihkan.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Pembelian ini milik akun Divine lain.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine belum bisa mengonfirmasi status pendukungmu saat ini.';

  @override
  String get supporterErrorUnknown => 'Terjadi kesalahan. Silakan coba lagi.';

  @override
  String get profileNotifyBellOff => 'Beri tahu tentang vine baru';

  @override
  String get profileNotifyBellOn => 'Hentikan pemberitahuan vine baru';

  @override
  String get profileNotifyUpdateFailed => 'Gagal menyimpan. Coba lagi?';

  @override
  String get savedSoundYourLabel => 'Labelmu';

  @override
  String get savedSoundAddHashtags => 'Tambahkan tagar';

  @override
  String get savedSoundDeviceOnly => 'Tersimpan di perangkat ini';

  @override
  String get savedSoundDetailsRetry =>
      'Detail itu gagal disimpan. Ketuk untuk mencoba lagi.';

  @override
  String get savedSoundFallbackTitle => 'Suara tersimpan';

  @override
  String get savedSoundPreviewAction => 'Dengarkan suaranya';

  @override
  String get savedSoundEditAction => 'Edit detail suara';

  @override
  String get savedSoundRemoveAction => 'Hapus suara tersimpan';

  @override
  String get savedSoundOpenAction => 'Buka suara';

  @override
  String get savedSoundReuseUnavailable =>
      'Sudah tidak bisa dipakai di video baru';

  @override
  String get savedSoundClearHashtagFilter => 'Bersihkan filter tagar';

  @override
  String get soundAllowRemix => 'Izinkan orang lain me-remix suara ini';

  @override
  String get soundReuseUnavailable => 'Suara ini belum bisa di-remix sekarang.';

  @override
  String get soundPublicCredit => 'Kredit suara publik';

  @override
  String get soundCreditRequired =>
      'Tambahkan kredit suara publik sebelum memposting.';

  @override
  String get soundSharedAs => 'Dibagikan sebagai';

  @override
  String get soundOwnWork => 'Suara ini buatanku';

  @override
  String soundCreatorBy(String creator) {
    return 'Oleh $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Dibagikan oleh $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remix diizinkan';

  @override
  String get soundCreditOnly => 'Hanya kredit';

  @override
  String get soundCreditTitleLabel => 'Judul suara';

  @override
  String get soundCreditCreatorLabel => 'Kreator';

  @override
  String get soundCreditSourceUrlLabel => 'URL sumber';

  @override
  String get soundCreditPublicHashtagsLabel => 'Tagar publik';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Batalkan pemilihan tag';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Terapkan tag yang dipilih';

  @override
  String get userPickerCancelSemanticLabel => 'Batalkan pemilihan pengguna';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Konfirmasi pengguna yang dipilih';

  @override
  String get userPickerClearSelectionSemanticLabel => 'Hapus pilihan pengguna';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Batalkan pemilihan peringatan konten';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Terapkan peringatan konten yang dipilih';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Tutup editor video';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Lanjutkan ke detail postingan';

  @override
  String get videoEditorWatermarkLabel => 'Watermark';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Buang perubahan di $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Terapkan perubahan di $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Hapus audio';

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
  String get verifyTitle => 'Akun terverifikasi';

  @override
  String get verifySignedOutMessage => 'Masuk dulu untuk menautkan akunmu.';

  @override
  String get verifyIntro =>
      'Tautkan akun yang sudah kamu punya, biar orang tahu ini memang kamu.';

  @override
  String get verifyLoadFailed => 'Tautanmu gagal dimuat.';

  @override
  String get verifyRetry => 'Coba lagi';

  @override
  String get verifyLinkedSectionTitle => 'Tertaut';

  @override
  String get verifyVerifierUnreachable =>
      'Verifier tidak bisa dihubungi, jadi semuanya tampil belum dicek.';

  @override
  String get verifyAddSectionTitle => 'Tambah akun';

  @override
  String get verifyAllPlatformsLinked =>
      'Kamu sudah menautkan semua yang kami dukung.';

  @override
  String get verifyStatusVerified => 'Terverifikasi';

  @override
  String get verifyStatusUnverified => 'Belum terverifikasi';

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
      'Dapatkan tanda centang konfirmasi di profilmu yang menampilkan akun tertaut. Tautkan akun dengan masuk ke masing-masing akun.';

  @override
  String get verifyConfirmationIncludedTitle => 'Yang kamu dapatkan';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Tanda centang konfirmasi di profilmu';

  @override
  String get verifyConfirmationIncludedSignIn => 'Tautkan akun dengan masuk';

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
  String get verifyGetConfirmation => 'Dapatkan Divine Confirmation';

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
    return 'Lepas tautan akun $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Lepas tautan $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity tidak akan muncul lagi di profilmu. Kamu bisa menautkannya lagi nanti, tapi kamu harus masuk lagi atau memposting bukti baru.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Lepas tautan';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Tautkan akun $platform kamu';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Sekali ketuk';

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
    return 'Masuk ke $platform, sisanya kami yang urus. Tidak ada yang diposting.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Lanjut dengan $platform';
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
  String get verifyConnectProofTitle => 'Atau posting bukti';

  @override
  String get verifyConnectProofExplainer =>
      'Posting npub-mu di akunmu, lalu tempel tautan ke postingan itu.';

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
  String get verifyNpubLabel => 'npub kamu';

  @override
  String get verifyCopyNpubSemanticLabel => 'Salin npub kamu';

  @override
  String get verifyNpubCopied => 'npub disalin';

  @override
  String get verifyIdentityLabel => 'Nama akun';

  @override
  String get verifyProofLabel => 'Tautan ke postinganmu';

  @override
  String get verifyConnectProofCta => 'Cek dan tautkan';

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
      'Verifier tidak bisa dihubungi. Coba lagi sebentar lagi.';

  @override
  String get verifyErrorOauthFailed => 'Gagal. Coba sekali lagi.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Isi handle kamu dulu.';

  @override
  String get verifyErrorPublishFailed =>
      'Terverifikasi, tapi tidak ada relay yang menerima pembaruan. Coba lagi.';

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
      'Masuk sekali ketuk belum disiapkan untuk yang ini. Pakai bukti di bawah.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Buat gist publik dengan npub-mu di file pertama, lalu tempel tautan gist-nya.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Posting npub-mu di channel Discord yang bisa dibaca bot kami, lalu tempel tautan pesannya. Undangan server tidak membuktikan apa pun.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweet npub-mu dari akun itu, lalu tempel tautan tweet-nya.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Posting npub-mu dari akun itu, lalu tempel tautannya. Nama akun harus menyertakan instance — mastodon.social/@example, bukan cuma example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Yang ditautkan adalah channel-nya, bukan akun Telegram-mu. Channel perlu tautan publik dulu (Telegram membuat yang baru jadi privat). Posting npub-mu di sana dan tempel tautan pesannya.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Sudah masuk di atas? Tidak perlu apa-apa lagi. Kalau belum, posting npub-mu dan tempel tautan postingannya.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Taruh npub-mu di caption video, lalu tempel tautan video itu.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Taruh npub-mu di deskripsi video, lalu tempel tautan video itu.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform sudah tertaut.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Itu channel privat atau undangan. Beri channel itu tautan publik, lalu tempel tautan pesannya.';

  @override
  String get verifyErrorRemoveFailed => 'Gagal melepas tautan. Coba lagi.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Kami tidak bisa membaca tautanmu saat ini, jadi tidak ada yang diubah. Cek koneksimu dan coba lagi.';

  @override
  String get verifyChannelLabel => 'Nama channel';

  @override
  String get verifyHowItWorksTitle => 'Bagaimana cara kerjanya?';

  @override
  String get verifyHowItWorksIntro =>
      'Anggap saja ini jabat tangan antara dua akun:';

  @override
  String get verifyHowItWorksYourSide =>
      'Profil Divine-mu bilang: “Aku @example di Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Akun Twitter-mu membenarkan: “Ya, profil Divine itu punyaku.”';

  @override
  String get verifyHowItWorksBothSides =>
      'Kami cek kedua sisi. Kalau cocok, kamu terverifikasi. Tidak bisa dipalsukan — nama dan foto bisa disalin, memposting dari akun aslimu tidak.';

  @override
  String get verifyHowItWorksOwnership =>
      'Tautannya ada di identitas Nostr-mu sendiri, jadi kamu bisa menghapusnya dari sini kapan saja.';

  @override
  String get generalSettingsSectionIdentity => 'Identitas';

  @override
  String get libraryFilterAll => 'Semua';

  @override
  String get libraryFilterArchive => 'Arsip';

  @override
  String get libraryFilterDeleted => 'Dihapus';

  @override
  String get libraryCategoryNewChipLabel => 'Baru';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Buat kategori';

  @override
  String get libraryCategoryCreateTitle => 'Kategori baru';

  @override
  String get libraryCategoryCreateAction => 'Buat';

  @override
  String get libraryCategoryRenameTitle => 'Ganti nama kategori';

  @override
  String get libraryCategoryRenameAction => 'Ganti nama';

  @override
  String get libraryCategoryDeleteAction => 'Hapus kategori';

  @override
  String get libraryCategoryNameLabel => 'Nama kategori';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Hapus “$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Klipmu tetap ada. Semuanya hanya kembali ke Semua.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Ganti nama atau hapus kategori ini';

  @override
  String get libraryCategoryMoveTitle => 'Pindahkan ke';

  @override
  String get libraryCategoryMoveNone => 'Tanpa kategori';

  @override
  String get libraryCategoryMoveNewCategory => 'Kategori baru';

  @override
  String get libraryArchiveAction => 'Arsipkan';

  @override
  String get libraryUnarchiveAction => 'Batalkan arsip';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tetap di kategori ini?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Tetap di $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'Tetap di kategorinya';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Keluarkan dari $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Keluarkan dari kategorinya';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Pindahkan klip terpilih';

  @override
  String get libraryCategoryEmptyTitle => 'Belum ada apa-apa di sini';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Pilih beberapa klip dan pindahkan ke kategori ini.';

  @override
  String get libraryArchiveEmptyTitle => 'Belum ada arsip';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Klip yang diarsipkan menunggu di sini, terpisah dari pustaka utamamu.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dipindahkan ke $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dikeluarkan dari kategorinya',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip diarsipkan',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip kembali ke pustakamu',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Ubah email';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Pindahkan akunmu ke alamat lain';

  @override
  String get accountSettingsChangePassword => 'Ubah kata sandi';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Pilih kata sandi baru untuk masuk';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Sesimu habis. Masuk lagi untuk melakukan perubahan ini.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Kamu masuk dengan Google atau Apple, jadi belum ada kata sandi. Kami bisa mengirim tautan ke email kamu untuk membuatnya.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'Kirim tautan ke email saya';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Cek email kamu untuk tautan membuat kata sandi.';

  @override
  String get accountCredentialsRateLimited =>
      'Terlalu banyak percobaan. Tunggu beberapa menit.';

  @override
  String get accountCredentialsNetwork =>
      'Tidak bisa menghubungi Divine. Cek koneksimu dan coba lagi.';

  @override
  String get accountCredentialsUnknown => 'Tidak berhasil. Coba lagi.';

  @override
  String get changePasswordSubtitle =>
      'Ketik kata sandi saat ini, lalu pilih yang baru.';

  @override
  String get changePasswordCurrentLabel => 'Kata sandi saat ini';

  @override
  String get changePasswordWrongCurrent => 'Itu bukan kata sandimu saat ini.';

  @override
  String get changePasswordSuccess => 'Kata sandi diubah.';

  @override
  String get changeEmailSubtitle =>
      'Kami akan mengirim tautan ke alamat email barumu. Kalau sudah ada email di akunmu, kami juga akan mengirim tautan ke sana.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Di akunmu: $email';
  }

  @override
  String get changeEmailNewLabel => 'Email baru';

  @override
  String get changeEmailPasswordLabel => 'Kata sandimu';

  @override
  String get changeEmailSameAsCurrent => 'Itu sudah jadi alamat emailmu.';

  @override
  String get changeEmailWrongPassword => 'Itu bukan kata sandimu.';

  @override
  String get changeEmailSubmit => 'Minta konfirmasi';

  @override
  String get changeEmailSentTitle => 'Cek emailmu';

  @override
  String changeEmailSentMessage(String email) {
    return 'Buka tautan di $email. Kalau sudah ada email di akunmu, buka juga tautan di sana.';
  }

  @override
  String get changeEmailSentExpiry => 'Setiap tautan berlaku selama 24 jam.';

  @override
  String get changeEmailSentDone => 'Oke';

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
  String get socialProofMutual => 'Saling mengikuti';

  @override
  String get socialProofFollowsYou => 'Mengikuti kamu';

  @override
  String get socialProofYouFollow => 'Kamu ikuti';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount pengikut',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Video sedang tidak bisa dimuat.\nIni dari kami, bukan kamu — sedang kami perbaiki.';

  @override
  String get feedOfflineMessage =>
      'Kamu sedang offline.\nPeriksa koneksimu lalu coba lagi.';

  @override
  String get dbFailureTitle => 'tidak dapat membuka basis data lokalmu';

  @override
  String get dbFailureAdviceResettable =>
      'Memulai ulang tidak akan memperbaikinya. Mengatur ulang basis data lokal di bawah memberi Divine awal yang bersih — akunmu tetap ada.';

  @override
  String get dbFailureAdviceRestart =>
      'Mulai ulang Divine setelah membuka kunci perangkatmu. Jika ini terus terjadi, perbarui aplikasi atau hubungi dukungan.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Coba mulai ulang Divine satu kali. Jika ini terus terjadi, perbarui aplikasi atau hubungi dukungan. Data lokal Anda masih ada.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostik: $code';
  }

  @override
  String get dbFailureCloseApp => 'tutup Divine';

  @override
  String get dbFailureResetAction => 'atur ulang basis data lokal';

  @override
  String get dbFailureConfirmTitle => 'atur ulang basis data lokalmu?';

  @override
  String get dbFailureConfirmBody =>
      'Akunmu tetap ada. Draf dan klip yang tersimpan di perangkat ini akan dihapus — pesan dan feed kembali dari jaringan.';

  @override
  String get dbFailureResetConfirm => 'atur ulang basis data lokal sekarang';

  @override
  String get dbFailureCancel => 'batal';

  @override
  String get dbFailureResetFailed =>
      'Itu tidak berhasil. Tutup Divine dan coba lagi.';

  @override
  String get dbFailureResetDoneTitle => 'basis data lokal telah diatur ulang';

  @override
  String get dbFailureResetDoneBody =>
      'Tutup Divine lalu buka lagi — peluncuran berikutnya membangun basis data lokal yang baru.';

  @override
  String get authSignInOptionsInfo => 'Tentang opsi masuk';

  @override
  String get authShowPassword => 'Tampilkan sandi';

  @override
  String get authHidePassword => 'Sembunyikan sandi';

  @override
  String get followUserSemanticLabel => 'Ikuti pengguna';

  @override
  String get unfollowUserSemanticLabel => 'Berhenti mengikuti pengguna';

  @override
  String get commentsLoadingSemanticLabel => 'Memuat komentar';

  @override
  String get analyticsWindowAll => 'Semua';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Ikuti pengguna $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Berhenti mengikuti pengguna $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / bulan';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / tahun';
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
  String get updateGentleTitle => 'Pembaruan baru';

  @override
  String updateGentleBody(String version) {
    return 'Versi $version baru saja hadir';
  }

  @override
  String get updateModerateTitle =>
      'Ada pembaruan sejak terakhir kali kamu memeriksa';

  @override
  String get updateUrgentTitle => 'Kamu melewatkan perbaikan penting';

  @override
  String get requiredUpdateTitle => 'Saatnya memperbarui Divine';

  @override
  String get requiredUpdateBody =>
      'Versi ini punya masalah yang tidak bisa kami biarkan. Perbarui untuk lanjut. Draf dan klipmu tetap ada di perangkat ini.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Versi ini tidak bisa dipakai lagi';

  @override
  String get requiredUpdateUnavailableBody =>
      'Versi ini punya masalah yang tidak bisa kami biarkan, dan kami belum menemukan pembaruan untuk perangkat ini. Coba lagi nanti atau hubungi dukungan. Jangan hapus aplikasinya, nanti draf dan klipmu hilang.';

  @override
  String get updateNotNow => 'Nanti saja';

  @override
  String get updateAction => 'Perbarui';

  @override
  String get announcementViewContest => 'Lihat kontes';

  @override
  String get featuredFeedUnavailable =>
      'Feed unggulan ini sudah tidak tersedia.';

  @override
  String updateNewIn(String version) {
    return 'Yang baru di $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Pembaruan tersedia';

  @override
  String get soundUploadChooseFile => 'Pilih file audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV, atau FLAC';

  @override
  String get soundUploadChangeFile => 'Ganti';

  @override
  String get soundUploadReuseNotice =>
      'Siapa pun di Divine bisa memakai suara ini di video mereka. Namamu selalu ikut tercantum.';

  @override
  String get soundUploadShareAction => 'Bagikan suara';

  @override
  String get soundUploadShared =>
      'Suaramu sudah tayang dan tersimpan di Suara.';

  @override
  String get soundUploadFailed => 'Suara itu gagal dibagikan. Coba lagi.';

  @override
  String get soundUploadSignInFirst => 'Masuk dulu untuk membagikan suara.';

  @override
  String get soundUploadAccountRestricted =>
      'Akunmu dibatasi, jadi suara ini tidak bisa dibagikan.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Hapus suara ini?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Suara ini milikmu, jadi akan hilang dari daftar suara dan kredit di Divine untuk semua orang. File audionya sendiri untuk saat ini tetap ada di tautannya, dan video yang sudah memakainya tetap punya audionya.';

  @override
  String get savedSoundDeleteForEveryone => 'Hapus untuk semua orang';

  @override
  String get savedSoundRemoveLocallyOnly => 'Hapus dari Suara saja';

  @override
  String get savedSoundDeleted => 'Suara dihapus';

  @override
  String get savedSoundDeleteFailed => 'Suara itu gagal dihapus. Coba lagi.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Kamu hanya bisa menghapus suara yang kamu bagikan sendiri.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Coba simpan lagi ke Suara';

  @override
  String get crosspostingBenefitTitle => 'Bawa loop kamu ke mana saja';

  @override
  String get crosspostingBenefitBody =>
      'Posting sekali di Divine, bagikan langsung ke Instagram. Orang-orangmu sudah ada di sana — temui mereka. Setiap loop yang kamu kirim membawa tautan kecil pulang, agar kreator berikutnya juga menemukan kita.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Hubungkan $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Atur sekali saja';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Setiap loop baru yang kamu posting otomatis dikirim ke $platform untukmu — tanpa ketukan tambahan. Hanya berlaku untuk loop yang kamu publikasikan setelah mengaktifkannya.';
  }

  @override
  String get crosspostingAutoEnable => 'Aktifkan otomatis';

  @override
  String get settingsAccountTitle => 'Akun';

  @override
  String get settingsWhatYouSeeTitle => 'Yang Anda lihat';

  @override
  String get settingsCreateShareTitle => 'Buat dan bagikan';

  @override
  String get settingsPrivacySafetyTitle => 'Privasi dan keamanan';

  @override
  String get settingsAppPreferencesTitle => 'Preferensi aplikasi';

  @override
  String get settingsConnectionsTitle => 'Koneksi';

  @override
  String get settingsHelpAboutTitle => 'Bantuan dan tentang Divine';

  @override
  String get settingsCreatorToolsSection => 'Alat kreator';

  @override
  String get settingsNostrNetworkSection => 'Jaringan Nostr';

  @override
  String get settingsAboutDivineSection => 'Tentang Divine';

  @override
  String get settingsAdvancedSection => 'Lanjutan';

  @override
  String get settingsAccountSubtitle =>
      'Masuk, identitas, kunci, dan data akun';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Bahasa, teks, tampilan video, dan filter';

  @override
  String get settingsCreateShareSubtitle =>
      'Perekaman, penerbitan, dan alat kreator';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Data penggunaan, moderasi, dan akun yang diblokir';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Tampilan, bahasa, penyimpanan, dan opsi lanjutan';

  @override
  String get settingsConnectionsSubtitle =>
      'Aplikasi, relay, server media, dan izin';

  @override
  String get settingsHelpAboutSubtitle =>
      'Dukungan, informasi hukum, dan detail aplikasi';

  @override
  String get settingsDiscordTitle => 'Gabung ke server Discord kami';

  @override
  String get settingsDiscordSubtitle =>
      'Ngobrol dengan tim dan komunitas Divine';

  @override
  String get settingsDiscordOpenError => 'Discord tidak bisa dibuka';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted loop',
      one: '$formatted loop',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orang',
      one: '$count orang',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anggota',
      one: '$count anggota',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Lihat semua';

  @override
  String get peopleListsLoadFailed => 'Tidak bisa memuat daftar ini.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Masukkan orang ke daftar, dan video terbaru mereka terkumpul di satu feed yang bisa ditonton siapa saja.';

  @override
  String get peopleListsPublicNotice =>
      'Daftar ini bersifat publik. Siapa pun bisa melihat nama, deskripsi, dan orang di dalamnya.';

  @override
  String get peopleListsPeopleLabel => 'Orang';

  @override
  String get peopleListsPeopleNone => 'Belum ada orang yang ditambahkan';

  @override
  String get peopleListsSessionChanged =>
      'Akun atau aksesmu ke daftar berubah. Buka kembali halaman ini untuk melanjutkan.';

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
          'Hubungkan ulang akun-akun ini di pengaturan crossposting untuk tetap bisa memposting: $platforms.',
      one:
          'Hubungkan ulang $platforms di pengaturan crossposting untuk tetap bisa memposting.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Terjemahan mesin';

  @override
  String get ideasNeedIdeas => 'Butuh ide?';

  @override
  String get ideasHide => 'Sembunyikan ide';

  @override
  String get ideasFromVideo => 'Dari video saya';

  @override
  String get ideasSurprise => 'Kejutkan saya';

  @override
  String get ideasPrepare => 'Siapkan saran di perangkat';

  @override
  String get ideasUnavailable =>
      'Ide dari video belum tersedia. Coba Kejutkan saya.';

  @override
  String get ideasSourceVideo => 'Berdasarkan videomu';

  @override
  String get ideasSourceTranscript => 'Berdasarkan transkripmu';

  @override
  String get ideasSourcePremade => 'Sedikit inspirasi';

  @override
  String get ideasUseBoth => 'Gunakan keduanya';

  @override
  String get ideasMore => 'Ide lainnya';

  @override
  String get ideasGenerateTranscript => 'Buat transkrip';

  @override
  String get ideasEditTranscript => 'Edit transkrip';

  @override
  String get ideasTranscript => 'Transkrip untuk ide';

  @override
  String get ideasTranscriptionNotice =>
      'Transkripsi menggunakan layanan Divine, dengan perangkat sebagai cadangan. Saran tulisan tetap di ponselmu. Ini tidak menambahkan subtitel ke postingan.';

  @override
  String get ideasApplied => 'Ide ditambahkan. Beri sentuhanmu.';

  @override
  String get ideasUndo => 'Urungkan';

  @override
  String get ideasTitleOne => 'Momen kecil';

  @override
  String get ideasDescriptionOne => 'Ingin berbagi ini.';

  @override
  String get ideasTitleTwo => 'Ini dia';

  @override
  String get ideasDescriptionTwo => 'Sedikit bagian dari hariku.';

  @override
  String get ideasTitleThree => 'Untuk diputar berulang';

  @override
  String get ideasDescriptionThree => 'Momen yang layak disimpan.';

  @override
  String get ideasTitleFour => 'Buatan saya';

  @override
  String get ideasDescriptionFour => 'Sedikit sesuatu dariku.';

  @override
  String get ideasTitleFive => 'Tanpa banyak penjelasan';

  @override
  String get ideasDescriptionFive => 'Cuma ingin berbagi.';

  @override
  String get ideasTitleSix => 'Sedikit tentang hari ini';

  @override
  String get ideasDescriptionSix => 'Kutinggalkan ini di sini.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ruang, $displayCount pesan belum dibaca',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount baru',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount pesan belum dibaca',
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
      other: '$displayCount orang',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount pesan',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => '24 jam terakhir';

  @override
  String get messagesRoomLoading => 'Memeriksa aktivitas…';

  @override
  String get messagesRoomLoadFailed => 'Aktivitas tidak bisa dimuat.';

  @override
  String get messagesRoomEmpty =>
      'Belakangan ini belum ada pesan. Yuk, sapa yang lain.';

  @override
  String get messagesDirect => 'Langsung';

  @override
  String get messagesRooms => 'Ruang';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Ruang ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Ruang uji publik';

  @override
  String get messagesPublicTestDisclosure =>
      'Ruang uji ini bersifat publik. Siapa pun yang memiliki akses dapat membaca pesanmu.';

  @override
  String get messagesNoRooms => 'Belum ada ruang';

  @override
  String get messagesRoomConnectionError =>
      'Ruang ini tidak dapat dijangkau. Periksa koneksimu dan coba lagi.';

  @override
  String get followedHashtagsTitle => 'Tagar yang diikuti';

  @override
  String get manageHashtags => 'Kelola tagar';

  @override
  String get followedHashtagsEmpty =>
      'Ikuti tagar dari halamannya untuk menemukannya di sini.';

  @override
  String get soundRequestAction => 'Minta suara ini';

  @override
  String get soundRequestTitle => 'Seseorang ingin memakai suaramu';

  @override
  String get soundRequestDescription =>
      'Izinkan penggunaan ulang suara video ini agar siapa pun bisa membuat remix dengannya.';

  @override
  String get soundRequestEnable => 'Izinkan penggunaan ulang suara';

  @override
  String get soundRequestSent => 'Suara diminta';

  @override
  String get soundReadyTitle => 'Suara yang kamu minta sudah siap';

  @override
  String get soundReadyDescription =>
      'Pakai di video berikutnya atau simpan ke koleksi suaramu.';

  @override
  String get soundReadyUse => 'Pakai suara ini';

  @override
  String get soundReadySave => 'Simpan ke Suara Saya';

  @override
  String get soundRequestSaved => 'Tersimpan';

  @override
  String get inboxRequestsMarkAllReadShort => 'Tandai semua dibaca';

  @override
  String get inboxRequestsDismissed => 'Disisihkan';

  @override
  String get inboxRequestsDismissedEmpty => 'Belum ada yang disisihkan';

  @override
  String get inboxRequestDismiss => 'Sisihkan';

  @override
  String get inboxRequestRestore => 'Pulihkan';

  @override
  String get inboxThreadMarkRead => 'Tandai dibaca';

  @override
  String get inboxThreadMarkedRead => 'Ditandai dibaca';

  @override
  String get videoEditorLayoutLabel => 'Tata letak';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Atur klip dalam layar terbagi';

  @override
  String get videoEditorMakeSquareLabel => 'Persegi';

  @override
  String get videoEditorMakeVerticalLabel => 'Vertikal';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Jadikan video persegi';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Jadikan video vertikal';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Video sekarang persegi';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Video sekarang vertikal';

  @override
  String get videoEditorLayoutTitle => 'Tata letak';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Tutup tata letak';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Pasang tata letak';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Berdampingan';

  @override
  String get videoEditorLayoutPresetStacked => 'Bertumpuk';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Tiga baris';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Satu di atas dua';

  @override
  String get videoEditorLayoutPresetGrid => 'Kisi empat';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Tiga berdampingan';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Dua di atas satu';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Satu di samping dua';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Dua di samping satu';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Satu di atas tiga';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Gambar dalam gambar, kiri atas';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Gambar dalam gambar, kanan atas';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Gambar dalam gambar, kiri bawah';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Gambar dalam gambar, kanan bawah';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Berdampingan miring';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Bertumpuk miring';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Tiga baris miring';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Empat berdampingan';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Empat baris';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Tiga di atas satu';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Satu di samping tiga';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Tiga di samping satu';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => 'Jendela bulat, kiri atas';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Jendela bulat, kanan atas';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Jendela bulat, kiri bawah';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Jendela bulat, kanan bawah';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Dua jendela bulat';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Tiga jendela bulat';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Sel $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Sel $number, kosong';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Ganti klip di sel';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Hapus klip dari sel';

  @override
  String get videoEditorLayoutGapLabel => 'Jarak';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Warna bingkai';

  @override
  String get videoEditorLayoutApplying => 'Menata tata letakmu…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Langkah $step dari $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Tata letak tidak bisa dipasang. Coba lagi.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Beberapa klip tidak muat — semua sel sudah terisi.';

  @override
  String userRowPosted(String time) {
    return 'Diposting $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Keluar dari grup';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Anggota grup';

  @override
  String get inboxRenameGroup => 'Ganti nama grup';

  @override
  String get inboxGroupNameLabel => 'Nama grup';

  @override
  String get inboxRenameGroupSave => 'Simpan';

  @override
  String get inboxRenameGroupFailed => 'Nama grup gagal diganti. Coba lagi.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Kamu mengganti nama grup menjadi “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender mengganti nama grup menjadi “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Nama grup diganti menjadi “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Keluar dari grup?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Grup ini hilang dari kotak masukmu, dan pesan baru tidak akan memunculkannya lagi. Tulis lagi di grup untuk bergabung kembali. Anggota lain tidak diberi tahu.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Keluar';

  @override
  String get inboxLeftGroup => 'Kamu keluar dari grup';

  @override
  String get listPrivateConversionTooLarge =>
      'Daftar ini terlalu besar untuk dijadikan privat. Hapus beberapa video terlebih dahulu. Perubahanmu tetap ada di sini dan belum disimpan.';

  @override
  String get listsDiscoveryLoadingLabel => 'Memuat daftar';

  @override
  String get listsDiscoveryEmpty =>
      'Belum ada daftar yang muncul kali ini. Tarik untuk menyegarkan.';

  @override
  String get listSearchPeopleUnavailable =>
      'Daftar orang sedang tidak tersedia.';

  @override
  String get listSearchVideosUnavailable =>
      'Daftar video sedang tidak tersedia.';

  @override
  String get authAccountCleanupFailed =>
      'Data akun sebelumnya tidak dapat dihapus. Coba lagi.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Cari orang';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Hapus $name dari daftar';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Tidak bisa memperbarui daftar. Coba lagi.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Tambahkan $name ke daftar';
  }

  @override
  String get listMakePublicLabel => 'Jadikan publik';

  @override
  String get listMakePublicSubtitle => 'Biar orang lain bisa lihat daftar ini';

  @override
  String get listVideoNotAdded =>
      'Daftarmu sudah dibuat, tetapi video ini belum ditambahkan.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Menjadikan daftar ini privat juga menghapus kolaboratornya.';

  @override
  String get listVideoPendingSync =>
      'Daftar dan videomu tersimpan di sini. Video menunggu untuk disinkronkan.';

  @override
  String get listRetrySync => 'Sinkronkan sekarang';

  @override
  String get listRelayBlocked =>
      'Relay menolak perubahan ini. Editan kamu tersimpan di perangkat ini.';

  @override
  String get listConflictNotice =>
      'Daftar ini berubah di tempat lain. Perubahan lokalmu masih tersimpan di sini.';

  @override
  String get listUseLatestVersion => 'Gunakan daftar tersinkron terbaru';

  @override
  String get listDiscardDraftConfirmation =>
      'Ini akan membuang perubahan lokalmu dan menggantinya dengan daftar tersinkron terbaru.';

  @override
  String get listDiscardLocalEdits => 'Buang perubahan lokal';

  @override
  String get listPermissionsUnconfirmed =>
      'Perubahan ini belum bisa dikonfirmasi. Coba lagi.';

  @override
  String get listRecoveryPending =>
      'Daftar ini memiliki perubahan yang menunggu sinkronisasi.';

  @override
  String get listPermissionsRecoveryPending =>
      'Perubahanmu diterima. Ketuk Sinkronkan sekarang untuk menyelesaikan penyimpanan. Pengeditan dijeda sampai selesai.';

  @override
  String get listRecoveryReadOnly =>
      'Beberapa perubahan tersimpan pada daftar video perlu dipulihkan. Kamu bisa melihat daftar video, tetapi pengeditan dijeda.';

  @override
  String get listAddToLists => 'Tambahkan ke daftar';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Akunmu sedang dihapus, tapi kami belum bisa mengeluarkanmu. Coba lagi.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Akun Divine-mu telah dihapus, tapi kamu masih login di perangkat ini. Coba lagi.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Loop diperhalus';

  @override
  String get videoEditorLoopRepairProgress => 'Menyelaraskan loop…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Loop diperhalus. $seconds dtk dihapus.';
  }

  @override
  String get notificationFromDivine => 'Dari Divine';

  @override
  String get announcementUnavailable => 'Pengumuman ini sudah tidak tersedia.';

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
  String get creatorHighlightLabel => 'Sorotan harianmu';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Video yang kamu buat hari ini: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Hari berkarya minggu ini: $count. Terus berkarya.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total tayangan sejauh ini pada video yang kamu posting minggu ini: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Yang paling banyak ditonton dari video yang kamu posting minggu ini';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tayangan sejauh ini: $countString, dan terus bertambah.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total suka sejauh ini pada video yang kamu posting minggu ini: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total komentar sejauh ini pada video yang kamu posting minggu ini: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Lihat statistikmu';

  @override
  String get creatorHighlightInvite => 'Ajak teman-temanmu';

  @override
  String get inviteFriendsTitle => 'Ajak teman-temanmu';

  @override
  String get inviteFriendsMessageLabel => 'Pesanmu';

  @override
  String get inviteFriendsDefaultMessage =>
      'Masih ingat Vine? Sekarang udah balik, dan AI dilarang!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Tautanmu ditambahkan di akhir: $url';
  }

  @override
  String get inviteFriendsShare => 'Bagikan';

  @override
  String get inviteFriendsShareFailed =>
      'Gagal membuka menu bagikan. Coba lagi.';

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
      'Yuk bikin video bareng! Buka Divine, gabung ke ruanganku, dan rekam bagianmu.';

  @override
  String get collabRoomJoinDmBody => 'Aku ikut! Nggak sabar rekam bagianku.';

  @override
  String get collabRoomDeclineDmBody =>
      'Kali ini aku nggak bisa. Selamat bersenang-senang!';

  @override
  String get collabRoomLeaveDmBody => 'Aku keluar dari ruang video kita.';

  @override
  String get collabRoomStartedDmBody =>
      'Kita mulai syuting! Buka Divine dan rekam bagianmu.';

  @override
  String get collabRoomPostedDmBody =>
      'Video kita sudah tayang! Makasih sudah ikut.';

  @override
  String get collabRoomCancelledDmBody => 'Aku membatalkan ruang video kita.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Ada yang berubah di ruang video kita. Buka Divine untuk lihat.';

  @override
  String get collabRoomCameraMode => 'Bersama';

  @override
  String get collabRoomTitle => 'Bikin bareng';

  @override
  String get collabRoomMissing => 'Ruangan ini sudah tidak ada.';

  @override
  String get collabRoomYou => 'Kamu';

  @override
  String get collabRoomHost => 'Tuan rumah';

  @override
  String get collabRoomStatusInvited => 'Diundang';

  @override
  String get collabRoomStatusJoined => 'Ikut';

  @override
  String get collabRoomStatusPartIn => 'Bagian masuk';

  @override
  String get collabRoomStatusDeclined => 'Nggak bisa';

  @override
  String get collabRoomStatusLeft => 'Keluar';

  @override
  String get collabRoomStatusRemoved => 'Nggak ikut kali ini';

  @override
  String get collabRoomPickLayout => 'Pilih tata letak';

  @override
  String get collabRoomStartButton => 'Mulai syuting';

  @override
  String get collabRoomStartHint =>
      'Mulai setelah ada yang gabung. Yang belum gabung saat itu absen dulu kali ini.';

  @override
  String get collabRoomWaitingForHost => 'Menunggu host mulai syuting.';

  @override
  String get collabRoomJoinButton => 'Gabung';

  @override
  String get collabRoomLeaveButton => 'Keluar dari ruangan';

  @override
  String get collabRoomFilmPartButton => 'Rekam bagianku';

  @override
  String get collabRoomRefilmPartButton => 'Rekam ulang';

  @override
  String get collabRoomFilmHint =>
      'Semua merekam bagiannya sendiri. Bagianmu dipotong sesuai bentuk selmu.';

  @override
  String get collabRoomComposeButton => 'Satukan';

  @override
  String get collabRoomComposeWaiting => 'Menunggu bagian semua orang.';

  @override
  String get collabRoomSoundHint => 'Ketuk satu bagian untuk memakai suaranya.';

  @override
  String get collabRoomSoundSemanticLabel => 'Pakai suara bagian ini';

  @override
  String get collabRoomRemoveMember => 'Hapus';

  @override
  String get collabRoomCancelButton => 'Batalkan';

  @override
  String get collabRoomCancelConfirmTitle => 'Batalkan video ini?';

  @override
  String get collabRoomCancelConfirmBody =>
      'Ruangan ditutup untuk semua orang.';

  @override
  String get collabRoomPickNewLayout =>
      'Ada yang keluar. Pilih tata letak untuk yang masih ada.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Ada yang bergabung. Pilih tata letak untuk semua.';

  @override
  String get collabRoomComposing => 'Menyatukan…';

  @override
  String get collabRoomComposeFailed =>
      'Video tidak bisa disatukan. Coba lagi.';

  @override
  String get collabRoomPosted =>
      'Video ini sudah tayang. Kerja bagus, semuanya!';

  @override
  String get collabRoomCancelled => 'Ruangan ini dibatalkan.';

  @override
  String get collabRoomActionFailed =>
      'Gagal terkirim. Cek koneksimu dan coba lagi.';

  @override
  String get collabRoomRemovedYou => 'Kamu nggak ikut kali ini.';

  @override
  String get collabRoomDeclinedYou => 'Kamu menolak yang ini.';

  @override
  String get collabRoomPartSent =>
      'Bagianmu sudah masuk. Host akan menyatukan semuanya.';

  @override
  String get collabRoomPartTitle => 'Bagianmu';

  @override
  String get collabRoomPartRendering => 'Menyiapkan bagianmu…';

  @override
  String get collabRoomPartRenderFailed => 'Bagianmu tidak bisa disiapkan.';

  @override
  String get collabRoomPartSendButton => 'Kirim bagianku';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Mengunggah bagianmu… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Terunggah. Siap dikirim.';

  @override
  String get collabRoomInviteAgain => 'Undang lagi';

  @override
  String get collabRoomLeaveConfirmTitle => 'Keluar dari ruangan ini?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Hanya host yang bisa mengundangmu kembali.';

  @override
  String get collabRoomPartSendFailed =>
      'Bagianmu tidak bisa dikirim. Coba lagi.';

  @override
  String get collabRoomLobbyTitle => 'Bikin video bareng';

  @override
  String get collabRoomLobbyBody =>
      'Undang hingga 3 teman. Semua merekam bagiannya sendiri, lalu semuanya jadi satu video layar terbagi.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Hingga 3 teman. Satu video layar terbagi.';

  @override
  String get collabRoomLobbyInvite => 'Undang teman';

  @override
  String get collabRoomInvitePickerTitle => 'Siapa yang ikut?';

  @override
  String get collabRoomTileHosting => 'Ruanganmu sendiri';

  @override
  String get collabRoomTileGuest => 'Ruangan teman';

  @override
  String collabRoomTileOwner(String name) {
    return 'Ruangan $name';
  }

  @override
  String get collabRoomTileInvited => 'Kamu diundang';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Merekam bagian · $done dari $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Menunggu orang bergabung';

  @override
  String get collabRoomPhaseReady => 'Siap mulai syuting';

  @override
  String get collabRoomPhaseWaitingForHost => 'Menunggu host mulai syuting';

  @override
  String get collabRoomCreateFailed =>
      'Undangan tidak bisa dikirim. Coba lagi.';

  @override
  String get collabRoomInviteCardTitle => 'Yuk bikin video bareng';

  @override
  String get collabRoomInviteCardBody =>
      'Gabung ke ruangan, lalu semua merekam bagiannya sendiri.';

  @override
  String get collabRoomOpenButton => 'Buka ruangan';

  @override
  String get collabRoomCallMute => 'Bisukan';

  @override
  String get collabRoomCallUnmute => 'Bunyikan';

  @override
  String get collabRoomCallCameraOn => 'Nyalakan kamera';

  @override
  String get collabRoomCallCameraOff => 'Matikan kamera';

  @override
  String get collabRoomCallConnecting => 'Menghubungkan panggilanmu…';

  @override
  String get collabRoomCallFailed =>
      'Panggilan tidak bisa dimulai. Pastikan Divine boleh memakai mikrofonmu.';

  @override
  String get collabRoomCallUnreachable =>
      'Tidak bisa terhubung ke yang lain. Cek koneksimu dan coba lagi.';

  @override
  String get collabRoomCallJoin => 'Gabung panggilan';

  @override
  String get collabRoomCallCameraFailed => 'Kameramu tidak bisa dinyalakan.';

  @override
  String get collabRoomCallMuted => 'Dibisukan';

  @override
  String get collabRoomSwapSeatHint =>
      'Ketuk dua tempat di tata letak untuk menukarnya.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Tukar tempat ini';

  @override
  String get collabRoomArrangementSideBySide => 'Berdampingan';

  @override
  String get collabRoomArrangementSeries => 'Berurutan';

  @override
  String get collabRoomPartLengthLabel => 'Tiap bagian';

  @override
  String get collabRoomSwapOrderHint =>
      'Ketuk dua bagian untuk menukar urutannya.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Semua merekam bagiannya sendiri, maksimal $seconds dtk. Bagian-bagiannya diputar berurutan.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Semua bagian sudah masuk. Satukan sekarang!';

  @override
  String get badgeDiscoveryTitle => 'Lencana mempertemukan orang';

  @override
  String get badgeDiscoveryBody =>
      'Siapa pun bisa membuat dan memberikan lencana. Kamu memilih mana yang tampil di profilmu. Jelajahi lencana untuk mengenal komunitasnya dan mengikuti orang-orang di dalamnya.';

  @override
  String get badgeDiscoveryMyBadges => 'Lencanaku';

  @override
  String get badgeDiscoveryEmpty =>
      'Belum ada komunitas ditemukan. Tarik ke bawah untuk mencoba lagi.';

  @override
  String get badgeCommunityFollowHint =>
      'Menambahkan video komunitas ke feed Mengikuti. Ikuti orang satu per satu.';

  @override
  String get badgeOfficialLabel => 'Resmi';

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
    return 'Pelajari selengkapnya di $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Video dari $badgeName';
  }

  @override
  String get menuBarEdit => 'Edit';

  @override
  String get menuBarUndo => 'Urungkan';

  @override
  String get menuBarRedo => 'Ulangi';

  @override
  String get menuBarCut => 'Potong';

  @override
  String get menuBarCopy => 'Salin';

  @override
  String get menuBarPaste => 'Tempel';

  @override
  String get menuBarSelectAll => 'Pilih Semua';

  @override
  String get menuBarView => 'Tampilan';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Video Sebelumnya';

  @override
  String get menuBarNextVideo => 'Video Berikutnya';

  @override
  String get menuBarPlayPause => 'Putar/Jeda';

  @override
  String get menuBarMute => 'Bisukan';

  @override
  String get menuBarUnmute => 'Aktifkan Suara';

  @override
  String get menuBarWindow => 'Jendela';

  @override
  String get menuBarHelp => 'Bantuan';

  @override
  String get emailConfirmationTitle => 'Konfirmasi emailmu';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Kami sudah mengirim tautan ke $email. Ketuk tautannya untuk membuka pesan dan memastikan kamu selalu bisa masuk lagi ke akunmu.';
  }

  @override
  String get emailConfirmationResendButton => 'Kirim ulang email';

  @override
  String emailConfirmationNotice(String email) {
    return 'Kamu sudah masuk! Cek $email untuk mengonfirmasi akunmu.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Konfirmasi sudah diminta. Cek kotak masukmu.';

  @override
  String get emailConfirmationResendFailed =>
      'Gagal mengirim. Coba lagi sebentar lagi.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Konfirmasi emailmu untuk mulai kirim pesan';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Ketuk tautan yang kami kirim ke $email. Setelah itu, kamu bebas kirim pesan.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Cari tautan konfirmasi di kotak masukmu.';

  @override
  String get emailConfirmationDone =>
      'Email dikonfirmasi. Pesan sudah terbuka.';

  @override
  String get emailConfirmationLinkConfirmed => 'Email dikonfirmasi.';

  @override
  String get emailConfirmationAddEmailTitle => 'Tambahkan email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Saat ini akunmu tidak punya email. Tambahkan email supaya kamu selalu bisa masuk lagi.';

  @override
  String get emailConfirmationAddEmailButton => 'Tambah email';

  @override
  String get emailConfirmationSendBlocked =>
      'Konfirmasi emailmu untuk mengirim pesan.';

  @override
  String get emailConfirmationCapReached =>
      'Itu batas per jam untuk akun baru. Konfirmasi emailmu untuk menghapus batas ini.';

  @override
  String get findPeopleTitle => 'Temukan orang';

  @override
  String get findPeopleDescription =>
      'Ikuti kreator aktif dan arsip Vine yang dipulihkan.';

  @override
  String get findPeopleSuggested => 'Disarankan untukmu';

  @override
  String get findPeopleArchive => 'Arsip Vine yang dipulihkan';

  @override
  String get findPeopleEmpty => 'Belum ada saran lain. Coba cari seseorang.';

  @override
  String get findPeopleDismiss => 'Abaikan saran';

  @override
  String get findPeopleLoadMore => 'Muat lagi';

  @override
  String get findPeopleContinueWatching => 'Terus menonton';

  @override
  String get settingsSearchHint => 'Cari pengaturan';

  @override
  String get settingsSearchNoResults =>
      'Pengaturan tidak ditemukan. Coba kata lain.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'ukuran font huruf zoom perbesar perkecil lebih besar lebih kecil aksesibilitas';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema mode gelap mode terang warna';

  @override
  String get libraryBackupTitle => 'Cadangan pustaka';

  @override
  String get settingsStorageBackupDescription =>
      'Pindahkan klip dan drafmu ke perangkat lain. Kredensial kontennya ikut terbawa.';

  @override
  String get settingsStorageBackupButton => 'Cadangkan atau pulihkan';

  @override
  String get libraryBackupIntro =>
      'Simpan klip dan drafmu ke satu file, lalu pulihkan di perangkat lain. Kredensial konten tetap menempel pada klipmu.';

  @override
  String get libraryBackupEncryptionNote =>
      'File ini terenkripsi. Hanya akunmu yang bisa membukanya.';

  @override
  String get libraryBackupBackUpButton => 'Cadangkan pustaka';

  @override
  String get libraryBackupRestoreButton => 'Pulihkan dari cadangan';

  @override
  String get libraryBackupPreparing => 'Menyiapkan pustakamu…';

  @override
  String get libraryBackupWriting => 'Menyimpan cadangan…';

  @override
  String get libraryBackupReading => 'Membuka cadangan…';

  @override
  String get libraryBackupRestoring => 'Memulihkan pustaka…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done dari $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'Biarkan Divine tetap terbuka sampai selesai.';

  @override
  String get libraryBackupSavedTitle => 'Cadangan tersimpan';

  @override
  String get libraryBackupRestoredTitle => 'Pustaka dipulihkan';

  @override
  String get libraryBackupSizeLabel => 'Ukuran';

  @override
  String get libraryBackupLeftOutTitle => 'Beberapa klip tidak ikut';

  @override
  String get libraryBackupLeftOutIntro =>
      'Cadangan hanya berisi klip dengan kredensial konten dan draf yang semua klipnya punya kredensial itu, jadi semua yang dipulihkan tetap terbukti direkam dengan Divine. Ini tidak bisa ikut:';

  @override
  String get libraryBackupLeftOutLabel => 'Klip yang tidak disertakan';

  @override
  String get libraryBackupBackUpRestButton => 'Cadangkan sisanya';

  @override
  String get libraryBackupNothingLeft =>
      'Belum ada yang bisa masuk ke cadangan.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'File videonya sudah tidak ada di perangkat ini.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Kredensial kontennya belum bisa ditambahkan sekarang, mungkin karena kamu sedang offline. Cadangkan lagi nanti untuk menyertakannya.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Versi Divine ini tidak bisa menambahkan kredensial konten.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Klip stop-motion dibuat dari foto, dan foto tidak bisa membawa kredensial konten.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Klip ini tidak punya kredensial konten, dan Divine tidak bisa menambahkannya belakangan.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Kredensial kontennya tidak memastikan bahwa klip ini direkam dengan Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Draf yang tidak disertakan';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Salah satu klipnya sudah tidak ada di perangkat ini.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Kredensial konten untuk salah satu klipnya belum bisa ditambahkan sekarang, mungkin karena kamu sedang offline. Cadangkan lagi nanti untuk menyertakannya.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Salah satu klipnya tidak punya kredensial konten, dan Divine tidak bisa menambahkannya belakangan.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Kredensial konten salah satu klipnya tidak memastikan bahwa klip itu direkam dengan Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Sudah ada di perangkat ini';

  @override
  String get libraryBackupUnreadableLabel => 'Dilewati, tidak bisa dibaca';

  @override
  String get libraryBackupUnprovenLabel =>
      'Dilewati, tanpa kredensial konten yang valid';

  @override
  String get libraryBackupDoneButton => 'Selesai';

  @override
  String get libraryBackupUnavailable =>
      'Akunmu belum siap. Coba lagi sebentar lagi.';

  @override
  String get libraryBackupNothingToBackUp => 'Belum ada yang bisa dicadangkan.';

  @override
  String get libraryBackupSignerFailed =>
      'Kunci akunmu tidak bisa dijangkau. Periksa koneksimu dan coba lagi.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Kredensial konten tidak bisa diperiksa. Sambungkan ke internet dan coba lagi.';

  @override
  String get libraryBackupWrongAccount =>
      'Cadangan ini milik akun lain. Masuk dengan akun itu untuk memulihkannya.';

  @override
  String get libraryBackupNotABackup => 'File ini bukan cadangan Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Cadangan ini dari versi Divine yang lebih baru. Perbarui aplikasinya dan coba lagi.';

  @override
  String get libraryBackupDamaged =>
      'Cadangan ini rusak. Tidak ada yang dipulihkan.';

  @override
  String get libraryBackupStorageFailed =>
      'File tidak bisa dibaca atau ditulis. Pastikan ruang penyimpanan cukup dan coba lagi.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Pengaturan konten NSFW dikelola di divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Video ini dibatasi usia. Kelola pengaturan konten dewasa di divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine tidak menoleransi konten yang tidak pantas atau pengguna yang menyalahgunakan layanan.';

  @override
  String get cameraTipsOpenLabel => 'Tips 6 detik';

  @override
  String get cameraTipsSheetTitle => 'Tips 6 Detik';

  @override
  String get cameraTipsAttribution => 'Tutorial oleh @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Untuk alat ini';

  @override
  String get cameraTipsMoreSection => 'Tips 6 detik lainnya';

  @override
  String get cameraTipsAllSection => 'Tonton tutorial 6 detik';

  @override
  String get cameraTipsLoadErrorTitle => 'Tidak bisa memuat video tutorial';

  @override
  String get cameraTipsLoadErrorRetry => 'Coba lagi';

  @override
  String get cameraTipsEmptyMessage =>
      'Cek lagi nanti untuk tutorial 6 detik terbaru dari @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Putar tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'Jeda tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Tutup pemutar tutorial';

  @override
  String get cameraTipsFullscreenLabel => 'Tonton tutorial layar penuh';

  @override
  String get cameraTipsExitFullscreenLabel => 'Keluar dari layar penuh';

  @override
  String get cameraTipsLoadingLabel => 'Memuat tutorial';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Musik: $work oleh $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Kreator';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author di $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Lisensi';

  @override
  String get cameraTipsCreditEdited => 'Disunting untuk tutorial ini';

  @override
  String get cameraTipsVideoUnavailable => 'Pratinjau tidak tersedia saat ini';

  @override
  String get cameraTipsQuickTipCapture =>
      'Ketuk atau tahan tombol rekam untuk mengambil klip hingga 6 detik, lalu poles di editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Ketuk tombol rekam untuk memotret satu frame per ketukan dan membuat animasi berulang.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Ajak teman untuk merekam loop 6 detik layar terbagi bersama.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Ketuk dan tahan di mana saja pada pratinjau persegi untuk merekam loop 6 detik instan.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Setiap video Divine direkam di dalam aplikasi agar feed tetap buatan manusia.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Potong klip, tambah suara, gambar, atau tempel stiker — drafmu tetap aman saat bereksplorasi.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Atur gaya teks overlay lalu seret ke mana saja di bingkaimu.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Gambar langsung di atas video, sorot momen, atau tutupi bagian yang ingin disembunyikan.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Tambahkan sebutan, ajakan, atau stiker balasan agar orang lain bisa ikut ke loop-mu.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Lapisi musik, suara kustom, atau sulih suara lalu sesuaikan waktunya dengan klipmu.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Susun klip dalam tata letak layar terbagi atau lepaskan klip sebagai overlay melayang.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Gabungkan efek visual, filter, atau penyesuaian warna untuk tampilan loop yang unik.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Ketuk atau tahan untuk merekam';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Ketuk untuk mengambil frame';

  @override
  String get videoRecorderShutterHintClassic =>
      'Ketuk & tahan di mana saja untuk merekam';

  @override
  String get walletTitle => 'Dompet';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu dan Zap';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage => 'Dompet tidak tersedia untuk akun ini.';

  @override
  String get walletApprovalNeededTitle => 'Setujui pengaturan dompet';

  @override
  String get walletApprovalNeededBody =>
      'Penanda tangan Anda memerlukan izin untuk menyiapkan dompet Cashu Anda.';

  @override
  String get walletApprovalNeededAction => 'Coba lagi';

  @override
  String get walletPendingRecoveryNotice =>
      'Memeriksa pembayaran sebelumnya di latar belakang. Segarkan jika saldo terlihat belum lengkap.';

  @override
  String get walletRefreshTooltip => 'Segarkan dompet';

  @override
  String get walletDepositAction => 'Setor';

  @override
  String get walletWithdrawAction => 'Tarik';

  @override
  String get walletReceiveTokenAction => 'Terima token';

  @override
  String get walletSendTokenAction => 'Kirim token';

  @override
  String get walletDepositTitle => 'Setor via Lightning';

  @override
  String get walletAmountSatsLabel => 'Jumlah (sats)';

  @override
  String get walletCreateInvoiceAction => 'Buat faktur';

  @override
  String get walletInvoiceReadyTitle => 'Faktur Lightning';

  @override
  String get walletCopyInvoiceAction => 'Salin faktur';

  @override
  String get walletInvoiceCopied => 'Faktur disalin ke papan klip';

  @override
  String get walletCheckPaymentAction => 'Periksa pembayaran';

  @override
  String get walletDismissAction => 'Tutup';

  @override
  String get walletWithdrawTitle => 'Bayar faktur Lightning';

  @override
  String get walletInvoiceInputLabel => 'Faktur BOLT11';

  @override
  String get walletPayInvoiceAction => 'Bayar faktur';

  @override
  String get walletReceiveTokenTitle => 'Tukarkan token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Tukarkan';

  @override
  String get walletSendTokenTitle => 'Buat token Cashu';

  @override
  String get walletExportTokenAction => 'Buat token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu siap';

  @override
  String get walletCopyTokenAction => 'Salin token';

  @override
  String get walletTokenCopied => 'Token disalin ke papan klip';

  @override
  String get walletLightningAddressCopied => 'Alamat Lightning disalin';

  @override
  String get walletMintsSectionTitle => 'Mint';

  @override
  String get walletNoMintsConfigured => 'Belum ada mint yang dikonfigurasi.';

  @override
  String get walletAddMintAction => 'Tambah mint';

  @override
  String get walletAddMintTitle => 'Tambah mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL mint';

  @override
  String get walletHistorySectionTitle => 'Aktivitas terbaru';

  @override
  String get walletHistoryEmpty => 'Belum ada aktivitas dompet.';

  @override
  String get walletHistoryReceived => 'Diterima';

  @override
  String get walletHistorySent => 'Terkirim';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Menambahkan $count sats ke dompet Anda',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Faktur belum dibayar. Bayar faktur lalu periksa lagi.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berhasil menukarkan $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Token $count sats dibuat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Membayar $count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Pembayaran menunggu konfirmasi.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Status pembayaran tidak pasti — dana mungkin masih dalam proses. Segarkan dompet sebelum mencoba lagi.';

  @override
  String get walletFeedbackMintAdded => 'Mint ditambahkan';

  @override
  String get walletPaymentInsufficientBalance =>
      'Sats tidak cukup untuk membayar jumlah dan biaya.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Penerima ini tidak dapat menerima Zap.';

  @override
  String get walletGenericError => 'Operasi dompet gagal';

  @override
  String get walletNotReadyError =>
      'Dompet belum siap. Buka Dompet di Pengaturan untuk menyelesaikan penyiapan.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Zap $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Kirim Zap';

  @override
  String get zapCustomAmountLabel => 'Jumlah khusus (sats)';

  @override
  String get zapCommentLabel => 'Catatan (mungkin dapat dilihat publik)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zap $count sats',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Saldo tidak cukup. Setor sats via Lightning untuk melanjutkan.';

  @override
  String get zapAddSatsAction => 'Tambah sats via Lightning';

  @override
  String get zapSendingLabel => 'Mengirim Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berhasil Zap $count sats',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap menunggu konfirmasi';

  @override
  String get zapUncertainTitle => 'Status Zap tidak pasti';

  @override
  String get zapUncertainBody =>
      'Pembayaran ini mungkin masih dalam proses. Jangan langsung coba lagi — segarkan dompet Anda terlebih dahulu.';

  @override
  String get zapFailedTitle => 'Zap gagal';

  @override
  String get zapDoneAction => 'Selesai';

  @override
  String get zapRetryAction => 'Coba lagi';

  @override
  String get zapCancelAction => 'Batal';

  @override
  String get walletPaymentSendingDisabled =>
      'Pengiriman Zap dinonaktifkan untuk akun ini.';

  @override
  String get walletPaymentInvalidInput =>
      'Periksa faktur atau token lalu coba lagi.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Pindahkan dana dompet Anda terlebih dahulu';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Dompet Anda masih menyimpan saldo ecash. Tarik atau ekspor saldo Anda sebelum menghapus akun ini — kunci penandatanganan yang dihapus tidak dapat dipulihkan.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Pembayaran dompet masih diselesaikan di latar belakang. Buka dompet Anda dan segarkan hingga selesai sebelum menghapus akun ini.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Anda memiliki token Cashu yang diekspor dan belum diklaim. Periksa statusnya atau ambil kembali sebelum menghapus akun ini.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'File dompet lokal ada di perangkat ini, tetapi kunci enkripsinya tidak dapat dibaca. Periksa dompet Anda sebelum menghapus akun ini.';

  @override
  String get walletOpenWalletAction => 'Buka Dompet';

  @override
  String get walletCustodyDisclosure =>
      'Saldo ecash disimpan oleh mint Cashu Anda, bukan oleh Divine. Divine tidak dapat memulihkan dana jika mint tutup atau berhenti menerima token.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Pengiriman Zap dan setoran baru dinonaktifkan untuk akun ini. Anda masih dapat menarik atau mengekspor sisa saldo Anda.';

  @override
  String get walletTakeBackTokenAction => 'Ambil kembali';

  @override
  String get walletReviewPaymentAction => 'Tinjau pembayaran';

  @override
  String get walletReviewTokenAction => 'Tinjau token';

  @override
  String get walletPreviewAmountLabel => 'Jumlah';

  @override
  String get walletWithdrawFeeReserveLabel => 'Cadangan biaya maks';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Ubah';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Token ini berasal dari mint yang tidak dikenal ($mintHost). Hanya tukarkan token dari mint yang Anda percaya.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Anda memiliki faktur setoran Lightning aktif yang belum kedaluwarsa. Buka dompet Anda dan periksa pembayaran sebelum menghapus akun ini.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Dompet Anda masih menyimpan $count sats. Tarik atau ekspor saldo Anda sebelum menghapus akun ini — kunci penandatanganan yang dihapus tidak dapat dipulihkan.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Tetap hapus';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Kehilangan dana dompet secara permanen?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Menghapus akun ini akan menghapus kunci penandatanganannya secara permanen. Sisa saldo ecash atau pembayaran tertunda akan hilang selamanya dan tidak dapat dipulihkan oleh Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Menghapus akun ini akan menghapus kunci penandatanganannya secara permanen. Sisa $count sats Anda akan hilang selamanya dan tidak dapat dipulihkan oleh Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Hapus dan lepaskan dana';

  @override
  String get yearInReviewTitle => '2026 dalam Loop';

  @override
  String get yearInReviewUnavailable => 'Rekapmu tidak tersedia.';

  @override
  String yearInReviewThrough(String date) {
    return 'Hingga $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Tampilkan statistik saya';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString video saya yang paling disukai';
  }

  @override
  String get yearInReviewTagline => 'Sampai jumpa di loop berikutnya.';

  @override
  String get yearInReviewPreview => 'Buat rekapku';

  @override
  String get yearInReviewSharePost => 'Bagikan postingan';

  @override
  String get yearInReviewPublicPost =>
      'Siapa pun dapat menonton dan membagikan postingan ini.';

  @override
  String get yearInReviewPost => 'Posting di Divine';

  @override
  String get yearInReviewCommunity => 'Setahun Divine dalam loop';

  @override
  String get yearInReviewPosts => 'Video yang saya bagikan';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Orang yang menonton sejak $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Beberapa video tidak tersedia dan tidak disertakan dalam rekap ini.';

  @override
  String get watchHistoryTitle => 'Riwayat tontonan';

  @override
  String get watchHistorySettingsSubtitle =>
      'Video yang kamu tonton di perangkat ini';

  @override
  String get watchHistoryEmptyTitle => 'Belum ada yang ditonton';

  @override
  String get watchHistoryEmptyMessage =>
      'Video yang kamu tonton muncul di sini, jadi kamu bisa menemukannya lagi.';

  @override
  String get watchHistoryClearLabel => 'Hapus riwayat tontonan';

  @override
  String get watchHistoryClearConfirmTitle => 'Hapus riwayat tontonanmu?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Riwayat akan dihapus dari perangkat ini dan tidak bisa dibatalkan. Video yang sudah kamu tonton bisa muncul lagi di feed-mu.';

  @override
  String get watchHistoryClearConfirmButton => 'Hapus';

  @override
  String get watchHistoryClearFailed =>
      'Riwayat tontonanmu tidak dapat dihapus. Coba lagi.';

  @override
  String get desktopRailActivity => 'Aktivitas';

  @override
  String get desktopRailLibrary => 'Pustaka';

  @override
  String get desktopRailCreate => 'Buat';

  @override
  String get desktopToggleAutoAdvance => 'Lanjut otomatis';

  @override
  String get desktopToggleReactions => 'Reaksi';

  @override
  String get desktopAboutMadeWith => 'Dibuat bersama';

  @override
  String get desktopProvenanceVerified => 'Terverifikasi';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Direkam dengan kamera Divine dan ditandatangani di perangkat.';

  @override
  String get desktopProvenanceHowWeVerify => 'Cara kami memverifikasi';

  @override
  String get desktopMenuComment => 'Komentari';

  @override
  String get desktopCopyLink => 'Salin tautan';

  @override
  String get desktopShareTitle => 'Bagikan loop';

  @override
  String get desktopShareSendTo => 'Kirim ke';

  @override
  String get desktopShareSaveToLibrary => 'Simpan ke Pustaka';

  @override
  String get desktopShareEscToClose => 'Esc untuk menutup';

  @override
  String get desktopCreatorLatestLoops => 'Loop terbaru';

  @override
  String get desktopCreatorOpenProfile => 'Buka profil';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Diikuti oleh $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Diikuti oleh $first dan $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Diikuti oleh $first, $second, dan $count lainnya';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Profil terkonfirmasi';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Lihat cara profil ini dikonfirmasi';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Profil ini telah mengonfirmasi kendali atas akun di bawah.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation mengonfirmasi kendali atas akun tertaut, bukan identitas hukum.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Buka profil $platform untuk $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Akun tertaut';
}
