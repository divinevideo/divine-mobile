// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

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
  String get homeNewCreator => 'Pencipta baharu';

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
    return 'Tukar kepada $account untuk membuka mesej ini?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Mesej langsung';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Paparkan pemberitahuan tanpa nama pengirim atau kandungan mesej.';

  @override
  String get dmNotificationMessageUnavailable => 'Mesej ini tidak tersedia.';

  @override
  String get devOptionsClipRecovery => 'Pemulihan klip';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Mencari rakaman yang disimpan di bawah akaun lain dan fail video yang tidak lagi dirujuk oleh mana-mana entri.';

  @override
  String get devOptionsClipRecoveryScan => 'Imbas';

  @override
  String get devOptionsClipRecoveryFailure => 'Pemulihan klip gagal';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return 'Kelihatan sekarang: $clips klip, $drafts draf';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts =>
      'Tersembunyi di bawah akaun lain';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '$clips klip, $drafts draf';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Alih ke akaun ini';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Fail tanpa rujukan: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Bina semula dalam pustaka';

  @override
  String get devOptionsClipRecoveryEmpty => 'Tiada apa-apa untuk dipulihkan';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return '$count klip dipulihkan';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Laporan pemulihan disalin';

  @override
  String get devOptionsStorageFootprint => 'Penggunaan storan';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Setiap folder yang ditulis oleh apl. Mengosongkan cache hanya membebaskan sebahagian daripadanya.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Ukur';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Jumlah: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Laporan storan disalin';

  @override
  String get devOptionsStorageFootprintFailure => 'Storan tidak dapat diukur';

  @override
  String get feedTuningMoreLabel => 'Lebih banyak seperti ini';

  @override
  String get feedTuningLessLabel => 'Kurang seperti ini';

  @override
  String get feedTuningUndo => 'Buat Asal';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Buka video yang dirujuk';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Tetapan';

  @override
  String get settingsSecureAccount => 'Selamatkan Akaun Anda';

  @override
  String get settingsSessionExpired => 'Sesi Tamat Tempoh';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Log masuk semula untuk memulihkan akses penuh';

  @override
  String get settingsAccountRestoreFailed => 'Pemulihan akaun gagal';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Kami tidak dapat membuka kunci akaun itu pada peranti ini. Log masuk semula ke sana bermakna anda log keluar daripada akaun yang anda guna sekarang.';

  @override
  String get settingsCreatorAnalytics => 'Analitik Pencipta';

  @override
  String get settingsSupportCenter => 'Pusat Sokongan';

  @override
  String get settingsNotifications => 'Pemberitahuan';

  @override
  String get settingsBlueskyPublishing => 'Penerbitan Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Urus siaran silang ke Bluesky';

  @override
  String get settingsNostrSettings => 'Tetapan Nostr';

  @override
  String get settingsIntegratedApps => 'Apl Bersepadu';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Apl pihak ketiga yang diluluskan dan berjalan dalam Divine';

  @override
  String get settingsExperimentalFeatures => 'Ciri Eksperimen';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Ubahan yang mungkin tersandung—cubalah kalau anda ingin tahu.';

  @override
  String get settingsLegal => 'Undang-undang';

  @override
  String get settingsIntegrationPermissions => 'Kebenaran Integrasi';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Semak dan batalkan kelulusan integrasi yang diingati';

  @override
  String settingsVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get settingsVersionEmpty => 'Versi';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Mod pembangun sudah didayakan';

  @override
  String get settingsDeveloperModeEnabled => 'Mod pembangun didayakan!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '$count ketikan lagi untuk mendayakan mod pembangun';
  }

  @override
  String get settingsShareDivine => 'Kongsi Divine dengan rakan anda';

  @override
  String get settingsSwitchAccount => 'Tukar akaun';

  @override
  String get settingsAddAnotherAccount => 'Tambah akaun lain';

  @override
  String get settingsAccountSwitchFailed =>
      'Tidak dapat menukar akaun. Sila cuba lagi.';

  @override
  String get settingsUnsavedDraftsTitle => 'Draf Belum Disimpan';

  @override
  String get settingsUploadInProgressTitle => 'Muat naik sedang berjalan';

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
      other: 'video anda kekal sebagai draf',
      one: 'video anda kekal sebagai draf',
    );
    return 'Anda masih mempunyai $count $_temp0 sedang dimuat naik. Menukar akaun akan menghentikan muat naik — $_temp1 dalam akaun ini.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'draf',
      one: 'draf',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'draf',
      one: 'draf',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'draf itu',
      one: 'draf itu',
    );
    return 'Anda mempunyai $count $_temp0 belum disimpan. Menukar akaun akan menyimpan $_temp1 anda, tetapi anda mungkin mahu menerbitkan atau menyemak $_temp2 dahulu.';
  }

  @override
  String get settingsCancel => 'Batal';

  @override
  String get settingsSwitchAnyway => 'Tukar Juga';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Sesi akaun itu telah tamat. Log masuk semula ke sana bermakna anda log keluar daripada akaun yang anda guna sekarang.';

  @override
  String get settingsAppVersionLabel => 'Versi apl';

  @override
  String get settingsAppLanguage => 'Bahasa Aplikasi';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (lalai peranti)';
  }

  @override
  String get settingsAppLanguageTitle => 'Bahasa aplikasi';

  @override
  String get settingsAppLanguageDescription =>
      'Pilih bahasa untuk antara muka apl';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Guna bahasa peranti';

  @override
  String get settingsGeneralTitle => 'Tetapan Umum';

  @override
  String get settingsContentSafetyTitle => 'Kandungan & Keselamatan';

  @override
  String get settingsPrivacySubtitle =>
      'Pilih data penggunaan yang anda kongsi';

  @override
  String get privacySettingsAnalyticsSection => 'Analitik';

  @override
  String get privacySettingsShareUsage => 'Kongsi data penggunaan';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Membantu kami melihat apa yang benar-benar digunakan orang. Jika anda matikan, data yang menunggu pada peranti ini dipadam. Laporan ranap tetap dihantar supaya kami boleh membaiki pepijat.';

  @override
  String get privacySettingsSaveFailed =>
      'Kami tidak dapat menyimpannya. Data penggunaan kekal dimatikan buat masa ini.';

  @override
  String get privacySettingsMessagesSection => 'Mesej';

  @override
  String get privacySettingsTypingIndicators => 'Penunjuk menaip';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Lihat apabila seseorang sedang menaip kepada anda. Setelah kemas kini membolehkan Divine berkongsinya, mereka juga akan nampak apabila anda sedang menaip.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Kami tidak dapat menyimpannya. Penunjuk menaip kekal seperti sebelumnya.';

  @override
  String get generalSettingsSectionIntegrations => 'Integrasi';

  @override
  String get generalSettingsSectionViewing => 'Tontonan';

  @override
  String get generalSettingsSectionCreating => 'Penciptaan';

  @override
  String get generalSettingsSectionApp => 'Aplikasi';

  @override
  String get appearanceSettingsTitle => 'Rupa';

  @override
  String get appearanceSettingsSubtitle => 'Pilih rupa Divine pada peranti ini';

  @override
  String get appearanceSettingsSystem => 'Lalai sistem';

  @override
  String get appearanceSettingsLight => 'Cerah';

  @override
  String get appearanceSettingsDark => 'Gelap';

  @override
  String get appearanceSettingsTextSize => 'Saiz teks';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Mengikut saiz teks yang ditetapkan pada peranti anda';

  @override
  String get appearanceSettingsTextSizeSmall => 'Kecil';

  @override
  String get appearanceSettingsTextSizeMedium => 'Sederhana';

  @override
  String get appearanceSettingsTextSizeLarge => 'Besar';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Sangat besar';

  @override
  String get generalSettingsClosedCaptions => 'Sarikata Tertutup';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Papar sarikata apabila video menyertainya';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Video segi empat sahaja';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Kekalkan suapan dalam format segi empat klasik';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loop',
    );
    return '$compactCount $_temp0 sepanjang masa';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount sepanjang masa';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Tunjukkan jumlah loop';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Bilangan loop pencipta merentas semua videonya';

  @override
  String get generalSettingsShowVideoLoops => 'Tunjukkan loop video';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Berapa kali video yang anda tonton telah berulang';

  @override
  String get generalSettingsShowPublishedDate => 'Tunjukkan tarikh penerbitan';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Bila video yang anda tonton diterbitkan';

  @override
  String get contentPreferencesTitle => 'Keutamaan Kandungan';

  @override
  String get contentPreferencesContentFilters => 'Penapis Kandungan';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Urus penapis amaran kandungan';

  @override
  String get contentPreferencesContentLanguage => 'Bahasa Kandungan';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (lalai peranti)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Tag video anda dengan bahasa supaya penonton boleh menapis kandungan.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Guna bahasa peranti (lalai)';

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
      'Benarkan audio saya digunakan semula';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Apabila didayakan, orang lain boleh menggunakan audio daripada video anda';

  @override
  String get contentPreferencesMusicMode => 'Mod muzik';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Melangkau pembersihan hingar yang memampatkan bunyi alat muzik. Lebih baik untuk muzik, lebih kasar untuk suara.';

  @override
  String get contentPreferencesAccountLabels => 'Label Akaun';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Labelkan kandungan anda sendiri';

  @override
  String get contentPreferencesAccountContentLabels => 'Label Kandungan Akaun';

  @override
  String get contentPreferencesClearAll => 'Kosongkan Semua';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Pilih semua yang berkaitan dengan akaun anda';

  @override
  String get contentPreferencesDoneNoLabels => 'Siap (Tiada Label)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Siap ($count dipilih)';
  }

  @override
  String get contentFiltersAdultContent => 'Kandungan dewasa';

  @override
  String get contentFiltersViolenceGore => 'KEGANASAN & KEKEJAMAN';

  @override
  String get contentFiltersSubstances => 'Bahan terkawal';

  @override
  String get contentFiltersOther => 'Lain-lain';

  @override
  String get contentFiltersShow => 'Tunjuk';

  @override
  String get contentFiltersWarn => 'Amaran';

  @override
  String get contentFiltersFilterOut => 'Tapis Keluar';

  @override
  String get contentFiltersShowDescription => 'Dimainkan seperti biasa';

  @override
  String get contentFiltersWarnDescription => 'Tanya anda dahulu';

  @override
  String get contentFiltersFilterOutDescription => 'Tidak pernah muncul';

  @override
  String get contentFiltersAgeGateTitle =>
      'Sahkan anda berumur 18 tahun ke atas';

  @override
  String get contentFiltersAgeGateBody =>
      'Ini membuka kunci penapis yang bertanda kunci.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Buka $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'Akaun ini tidak tersedia';

  @override
  String get profileInvalidId => 'ID profil tidak sah';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName di Divine';
  }

  @override
  String get profileShareFailed => 'Gagal berkongsi profil. Sila cuba lagi.';

  @override
  String get profileShowLessForYou =>
      'Kurangkan video daripada akaun ini dalam Untuk Anda';

  @override
  String get profileRestoreForYou =>
      'Paparkan semula akaun ini seperti biasa dalam Untuk Anda';

  @override
  String get profileCopyPublicKey => 'Salin kunci awam (npub)';

  @override
  String get profileGetEmbedCode => 'Dapatkan kod terbenam';

  @override
  String get profilePublicKeyCopied => 'Kunci awam disalin ke papan klip';

  @override
  String get profileEmbedCodeCopied => 'Kod terbenam disalin ke papan klip';

  @override
  String get profileMoreTooltip => 'Lagi';

  @override
  String get profileMoreSemanticLabel => 'Lagi pilihan';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Tutup avatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Tutup pratonton avatar';

  @override
  String get profileFollowingLabel => 'Mengikuti';

  @override
  String get profileFollowLabel => 'Ikut';

  @override
  String get profileBlockedLabel => 'Disekat';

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
  String get profileRepostsLabel => 'Siaran Semula';

  @override
  String get profileListsLabel => 'Senarai';

  @override
  String get profileCommentsLabel => 'Komen';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jemputan kolaborator masih perlu dihantar',
      one: '1 jemputan kolaborator masih perlu dihantar',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Kami mengekalkan jemputan dalam baris gilir. Cuba semula di sini.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Untuk \"$title\". Cuba semula di sini.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Cuba Semula';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Sedang mencuba semula';

  @override
  String get profileSaveFailedTitle => 'Perubahan profil anda tidak dihantar';

  @override
  String get profileSaveFailedDetail =>
      'Kami menyimpannya. Cuba semula untuk menghantarnya sekarang.';

  @override
  String get profileSaveRetryAction => 'Cuba Semula';

  @override
  String get profileSaveRetryingAction => 'Sedang mencuba semula';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays tidak menjawab, jadi kami tidak dapat menyemak sama ada terdapat perubahan yang lebih baharu pada profil anda. Cuba lagi, atau buang relay itu.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Relay Divine tidak menjawab, jadi kami tidak dapat menyemak sama ada terdapat perubahan yang lebih baharu pada profil anda. Cuba lagi sebentar lagi.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Cubaan semula jemputan kolaborator tidak tersedia sekarang.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jemputan kolaborator masih perlu dihantar.',
      one: '1 jemputan kolaborator masih perlu dihantar.',
      zero: 'Jemputan kolaborator dihantar.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolaborator tidak dapat menerima jemputan.',
      one: '1 kolaborator tidak dapat menerima jemputan.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count pengguna';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Sekat $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Apabila anda menyekat pengguna:';

  @override
  String get profileBlockBulletHidePosts =>
      'Siaran mereka tidak akan muncul dalam suapan anda.';

  @override
  String get profileBlockBulletCantView =>
      'Mereka tidak akan dapat melihat profil anda, mengikuti anda, atau melihat siaran anda.';

  @override
  String get profileBlockBulletNoNotify =>
      'Mereka tidak akan diberitahu tentang perubahan ini.';

  @override
  String get profileBlockBulletYouCanView =>
      'Anda masih boleh melihat profil mereka.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Sekat $displayName';
  }

  @override
  String get profileCancelButton => 'Batal';

  @override
  String get profileLearnMore => 'Ketahui Lebih Lanjut';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Nyahsekat $displayName?';
  }

  @override
  String get profileUnblockExplanation =>
      'Apabila anda menyahsekat pengguna ini:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Siaran mereka akan muncul dalam suapan anda.';

  @override
  String get profileUnblockBulletCanView =>
      'Mereka akan dapat melihat profil anda, mengikuti anda, dan melihat siaran anda.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Mereka tidak akan diberitahu tentang perubahan ini.';

  @override
  String get profileLearnMoreAt => 'Ketahui lebih lanjut di ';

  @override
  String get profileUnblockButton => 'Nyahsekat';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Nyahikut $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Sekat $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Nyahsekat $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Laporkan $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Berikan lencana';

  @override
  String get profileCardUnwatched => 'Video yang belum anda tonton';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Berikan lencana kepada $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Tambah $displayName ke senarai';
  }

  @override
  String get profileNoCollabsTitle => 'Belum ada kolab';

  @override
  String get profileCollabsOwnEmpty =>
      'Video yang anda kolaborasi akan muncul di sini.';

  @override
  String get profileCollabsOtherEmpty =>
      'Video yang mereka kolaborasi akan muncul di sini.';

  @override
  String get profileErrorLoadingCollabs => 'Ralat memuatkan video kolab';

  @override
  String get profileNoSavedVideosTitle => 'Belum ada yang disimpan';

  @override
  String get profileSavedOwnEmpty =>
      'Tandakan video daripada helaian kongsi dan ia akan muncul di sini.';

  @override
  String get profileErrorLoadingSaved => 'Ralat memuatkan video disimpan';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Tidak dapat membuka penanda buku peribadi anda, jadi sesetengahnya mungkin tiada. Tarik ke bawah untuk cuba lagi.';

  @override
  String get profileNoCommentsOwnTitle => 'Belum ada komen';

  @override
  String get profileNoCommentsOtherTitle => 'Belum ada komen';

  @override
  String get profileCommentsOwnEmpty =>
      'Komen dan balasan anda akan muncul di sini.';

  @override
  String get profileCommentsOtherEmpty =>
      'Komen dan balasan mereka akan muncul di sini.';

  @override
  String get profileErrorLoadingComments => 'Ralat memuatkan komen';

  @override
  String get profileVideoRepliesSection => 'Balasan Video';

  @override
  String get profileCommentsSection => 'Komen';

  @override
  String get profileEditLabel => 'Sunting';

  @override
  String get profileLibraryLabel => 'Pustaka';

  @override
  String get profileNoLikedVideosTitle => 'Belum ada sukaan';

  @override
  String get profileLikedOwnEmpty =>
      'Apabila sesuatu menarik perhatian anda, ketik hati itu. Sukaan anda akan muncul di sini.';

  @override
  String get profileLikedOtherEmpty =>
      'Belum ada yang menarik perhatian mereka. Beri sedikit masa.';

  @override
  String get profileErrorLoadingLiked => 'Ralat memuatkan video disukai';

  @override
  String get profileNoRepostsTitle => 'Belum ada siaran semula';

  @override
  String get profileRepostsOwnEmpty =>
      'Nampak sesuatu yang berbaloi untuk dikongsi? Siarkan semula dan ia akan muncul di sini.';

  @override
  String get profileRepostsOtherEmpty =>
      'Mereka belum mengongsikan apa-apa lagi. Apabila mereka berbuat demikian, ia akan muncul di sini.';

  @override
  String get profileErrorLoadingReposts =>
      'Ralat memuatkan video siaran semula';

  @override
  String get profileNoVideosTitle => 'Belum ada video';

  @override
  String get profileVideoSearchLabel => 'Cari video';

  @override
  String get profileVideoSearchOwnTitle => 'Cari dalam video anda';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Cari dalam video $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Temui mana-mana video melalui tajuk, keterangan atau tanda pagarnya.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Pentas anda sudah sedia. Mula menyiarkan dan video anda akan berada di sini.';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Dunia sedang menanti. Ikuti mereka supaya anda tidak terlepas.';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Lakaran kecil video $number';
  }

  @override
  String get profileVideoPinnedValue => 'Disemat';

  @override
  String get profilePinSuccess => 'Disemat di bahagian atas profil anda.';

  @override
  String get profileUnpinSuccess =>
      'Sematan dibuang. Kembali ke tempat biasanya.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Anda boleh menyemat sehingga $count video. Buang satu sematan untuk memberi ruang.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Tidak dapat mencapai rangkaian. Semak sambungan anda dan cuba lagi.';

  @override
  String get profilePinFailed => 'Video itu tidak dapat disemat. Cuba lagi.';

  @override
  String get profileUnpinFailed =>
      'Sematan video itu tidak dapat dibuang. Cuba lagi.';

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
  String get profileShowMore => 'Tunjuk lagi';

  @override
  String get profileShowLess => 'Tunjuk kurang';

  @override
  String get dmMessageDisplayLimitReached => 'Baki mesej ini tidak dipaparkan.';

  @override
  String get profileCompleteYourProfile => 'Lengkapkan Profil Anda';

  @override
  String get profileCompleteSubtitle =>
      'Tambah nama, bio dan gambar anda untuk bermula';

  @override
  String get profilePleaseTryAgain => 'Sila cuba lagi';

  @override
  String get profileSecureYourAccount => 'Selamatkan Akaun Anda';

  @override
  String get profileSecureSubtitle =>
      'Tambah e-mel & kata laluan untuk memulihkan akaun anda pada mana-mana peranti';

  @override
  String get profileRetryButton => 'Cuba Semula';

  @override
  String get profileSessionExpired => 'Sesi Tamat Tempoh';

  @override
  String get profileSignInToRestore =>
      'Log masuk semula untuk memulihkan akses penuh';

  @override
  String get profileSignInButton => 'Log masuk';

  @override
  String get profileMaybeLaterLabel => 'Mungkin Nanti';

  @override
  String get profileSecurePrimaryButton => 'Tambah E-mel & Kata Laluan';

  @override
  String get profileCompletePrimaryButton => 'Kemas Kini Profil Anda';

  @override
  String get profileLoopsLabel => 'Loop';

  @override
  String get profileLikesLabel => 'Sukaan';

  @override
  String get profileMyLibraryLabel => 'Pustaka Saya';

  @override
  String get profileMessageLabel => 'Mesej';

  @override
  String get profileShareLabel => 'Kongsi profil';

  @override
  String get profileDeletedAccountName => 'Akaun dipadam';

  @override
  String get inboxActionReportVanishedAccount => 'Laporkan akaun ini';

  @override
  String get inboxActionBlockVanishedAccount => 'Sekat akaun ini';

  @override
  String get inboxActionUnblockVanishedAccount => 'Nyahsekat akaun ini';

  @override
  String get inboxBlockedVanishedAccount => 'Akaun ini disekat';

  @override
  String get inboxUnblockedVanishedAccount => 'Akaun ini dinyahsekat';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Ini mengalih keluar perbualan daripada peti masuk anda. Jika dia menghantar mesej lagi, perbualan baharu akan bermula.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Akaun ini telah dipadam';

  @override
  String get profileUserFallback => 'pengguna';

  @override
  String get profileLinkCopied => 'Pautan profil disalin';

  @override
  String get profileSetupEditProfileTitle => 'Sunting Profil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Sediakan profil anda sebelum menambah alamat NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Cipta profil';

  @override
  String get profileSetupBackLabel => 'Kembali';

  @override
  String get profileSetupAboutNostr => 'Perihal Nostr';

  @override
  String get profileSetupProfilePublished => 'Profil berjaya diterbitkan!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Simpan perubahan?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Simpan suntingan anda sebelum pergi, atau buang dan teruskan.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Simpan perubahan';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Buang perubahan';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Terus menyunting';

  @override
  String get profileSetupCreateNewProfile => 'Cipta profil baharu?';

  @override
  String get profileSetupNoExistingProfile =>
      'Kami tidak menemui profil sedia ada pada relay anda. Penerbitan akan mencipta profil baharu. Teruskan?';

  @override
  String get profileSetupPublishButton => 'Terbitkan';

  @override
  String get profileSetupUsernameTaken =>
      'Nama pengguna baru sahaja diambil. Sila pilih yang lain.';

  @override
  String get profileSetupClaimFailed =>
      'Gagal mengambil nama pengguna. Sila cuba lagi.';

  @override
  String get profileSetupPublishFailed =>
      'Gagal menerbitkan profil. Sila cuba lagi.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Tidak dapat mencapai rangkaian. Semak sambungan anda dan cuba lagi.';

  @override
  String get profileSetupDisplayNameLabel => 'Nama Paparan';

  @override
  String get profileSetupDisplayNameRequired => 'Sila masukkan nama paparan';

  @override
  String get profileSetupBioLabel => 'Bio (Pilihan)';

  @override
  String get profileSetupWebsiteLabel => 'Laman Web (Pilihan)';

  @override
  String get profileSetupPublicKeyLabel => 'Kunci awam (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nama Pengguna (Pilihan)';

  @override
  String get profileSetupUsernameHelper =>
      'Gunakan huruf (a-z), nombor dan tanda sempang sahaja: ini akan menjadi alamat web anda, namaanda.divine.video. Ruang dan simbol boleh digunakan dalam Nama Paparan.';

  @override
  String get profileSetupSaveButton => 'Simpan';

  @override
  String get profileSetupSavingButton => 'Menyimpan...';

  @override
  String get profileSetupImageUrlTitle => 'Tambah URL imej';

  @override
  String get profileSetupImageSelectionFailed =>
      'Pemilihan imej gagal. Sila tampal URL imej di bawah.';

  @override
  String get profileSetupImagesTypeGroup => 'imej';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Akses kamera dimatikan. Hidupkan dalam Tetapan untuk mengambil gambar.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Akses kamera tidak dibenarkan pada peranti ini.';

  @override
  String get cameraPickErrorBusy =>
      'Pemilih sudah dibuka. Tutup dan cuba lagi.';

  @override
  String get cameraPickErrorGeneric => 'Gagal membuka kamera. Cuba lagi.';

  @override
  String get profileSetupGotItButton => 'Faham';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Muat naik gagal. Sila cuba lagi nanti.';

  @override
  String get profileSetupUploadNetworkError =>
      'Ralat rangkaian: Sila semak sambungan internet anda dan cuba lagi.';

  @override
  String get profileSetupUploadAuthError =>
      'Ralat pengesahan: Sila cuba log keluar dan log masuk semula.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Fail terlalu besar: Sila pilih imej yang lebih kecil (maks 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Muat naik gagal. Pelayan kami tidak tersedia buat sementara. Sila cuba lagi sebentar nanti.';

  @override
  String get profileSetupBannerClearButton => 'Kosongkan sepanduk';

  @override
  String get profileSetupBannerChangeColor => 'Warna sepanduk';

  @override
  String get profileSetupChangeBannerTitle => 'Tukar sepanduk';

  @override
  String get profileSetupBannerColorPickerTitle => 'Tukar warna sepanduk';

  @override
  String get profileSetupBannerColorCustom => 'Tersuai';

  @override
  String get profileSetupBannerColorNone => 'Tiada warna';

  @override
  String get profileSetupBannerColorLime => 'Limau nipis';

  @override
  String get profileSetupBannerColorYellow => 'Kuning';

  @override
  String get profileSetupBannerColorViolet => 'Ungu';

  @override
  String get profileSetupBannerColorPink => 'Merah jambu';

  @override
  String get profileSetupBannerColorOrange => 'Jingga';

  @override
  String get profileSetupBannerColorPurple => 'Ungu';

  @override
  String get profileSetupAvatarClearButton => 'Buang foto';

  @override
  String get profileSetupImageTakePhoto => 'Ambil foto';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Muat naik dari galeri';

  @override
  String get profileSetupImagePasteLink => 'Tampal pautan imej';

  @override
  String get profileSetupEditAvatarLabel => 'Edit gambar profil';

  @override
  String get profileSetupEditBannerLabel => 'Edit sepanduk';

  @override
  String get profileSetupUsernameChecking => 'Menyemak ketersediaan...';

  @override
  String get profileSetupUsernameAvailable => 'Nama pengguna tersedia!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Nama pengguna sudah diambil';

  @override
  String get profileSetupUsernameReserved => 'Nama pengguna ditempah';

  @override
  String get profileSetupContactSupport => 'Hubungi sokongan';

  @override
  String get profileSetupCheckAgain => 'Semak semula';

  @override
  String get profileSetupUsernameBurned =>
      'Nama pengguna ini tidak lagi tersedia';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Hanya huruf (a-z), nombor dan tanda sempang dibenarkan';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Nama pengguna tidak boleh bermula atau berakhir dengan tanda sempang';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Nama pengguna mestilah 3-63 aksara';

  @override
  String get profileSetupUsernameNetworkError =>
      'Tidak dapat menyemak ketersediaan. Sila cuba lagi.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Format nama pengguna tidak sah';

  @override
  String get profileSetupUsernameCheckFailed => 'Gagal menyemak ketersediaan';

  @override
  String get profileSetupUsernameReservedTitle => 'Nama pengguna ditempah';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Nama $username ditempah. Beritahu kami mengapa ia patut menjadi milik anda.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'cth. Nama jenama saya, nama pentas, dsb.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Sudah menghubungi sokongan? Ketik \"Semak semula\" untuk melihat jika ia telah dilepaskan kepada anda.';

  @override
  String get profileSetupSupportRequestSent =>
      'Permintaan sokongan dihantar! Kami akan menghubungi anda tidak lama lagi.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Tidak dapat membuka e-mel. Hantar ke: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Hantar permintaan';

  @override
  String get profileSetupUseOwnNip05 => 'Guna alamat NIP-05 anda sendiri';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Nama seperti anda@domainanda.com yang merujuk kepada akaun Nostr anda. Tiada domain sendiri? Langkau sahaja: nama pengguna divine.video anda sudah memadai.';

  @override
  String get profileSetupNip05AddressLabel => 'Alamat NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Format NIP-05 tidak sah (cth. nama@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Guna medan nama pengguna di atas untuk divine.video';

  @override
  String get nostrSettingsNip05Address => 'Alamat NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Guna nama pengguna divine.video anda, atau halakan handle anda ke alamat NIP-05 pada domain yang anda kawal.';

  @override
  String get nostrSettingsNip05AddressHint => 'anda@contoh.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Simpan NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 disimpan';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Tidak dapat menyimpan NIP-05. Sila cuba lagi.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Guna NIP-05 anda sendiri?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 memetakan nama seperti anda@domainanda.com kepada identiti Nostr anda. Anda perlu mengawal domain itu dan menjadi hos fail pengesahan pada laluan yang betul. Jika salah, orang tidak dapat menemui anda dan handle anda yang disahkan akan hilang. Teruskan hanya jika anda telah menyediakannya.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Teruskan';

  @override
  String get profileSetupNip05ConfirmCancel => 'Batal';

  @override
  String get profileSetupProfilePicturePreview => 'Pratonton gambar profil';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine dibina di atas Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' protokol terbuka tahan penapisan yang membolehkan orang berkomunikasi dalam talian tanpa bergantung pada satu syarikat atau platform. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Apabila anda mendaftar dengan Divine, anda mendapat identiti Nostr baharu.';

  @override
  String get nostrInfoOwnership =>
      'Nostr membolehkan anda memiliki kandungan, identiti dan graf sosial anda, yang boleh anda gunakan merentasi banyak apl. Hasilnya ialah lebih banyak pilihan, kurang terikat, dan internet sosial yang lebih sihat dan berdaya tahan.';

  @override
  String get nostrInfoLingo => 'Istilah Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Alamat Nostr awam anda. Ia selamat untuk dikongsi dan membolehkan orang lain menemui, mengikuti atau menghantar mesej kepada anda merentasi apl Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Kunci peribadi anda dan bukti pemilikan. Ia memberi kawalan penuh ke atas identiti Nostr anda, jadi ';

  @override
  String get nostrInfoNsecWarning => 'sentiasa rahsiakannya!';

  @override
  String get nostrInfoUsernameLabel => 'Nama pengguna Nostr (alamat NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Nama mesra manusia (seperti @nama.divine.video) yang memaut kepada npub anda. Ia menjadikan identiti Nostr anda lebih mudah dikenali dan disahkan, seperti alamat e-mel.';

  @override
  String get nostrInfoLearnMoreAt => 'Ketahui lebih lanjut di ';

  @override
  String get nostrInfoGotIt => 'Faham!';

  @override
  String get videoGridRefreshLabel => 'Mencari lebih banyak video';

  @override
  String get videoGridOptionsTitle => 'Pilihan Video';

  @override
  String get videoGridEditVideo => 'Sunting Video';

  @override
  String get videoGridPinVideo => 'Semat Video';

  @override
  String get videoGridUnpinVideo => 'Buang Sematan';

  @override
  String get videoGridDeleteVideo => 'Padam Video';

  @override
  String get videoGridDeletingContent => 'Memadam kandungan...';

  @override
  String get exploreTabFeatured => 'Pilihan';

  @override
  String get exploreTabClassics => 'Klasik';

  @override
  String get exploreTabLatest => 'Terkini';

  @override
  String get exploreTabNew => 'Baharu';

  @override
  String get exploreTabNewDiviners => 'Diviners Baharu';

  @override
  String get exploreTabPopular => 'Popular';

  @override
  String get exploreTabCategories => 'Kategori';

  @override
  String get exploreTabForYou => 'Untuk Anda';

  @override
  String get exploreTabLists => 'Senarai';

  @override
  String get exploreTabIntegratedApps => 'Apl Bersepadu';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Ditaja oleh $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, ditaja';
  }

  @override
  String get featuredTabEmpty =>
      'Belum ada apa-apa di sini. Datang semula tidak lama lagi.';

  @override
  String get featuredTabLoadFailed => 'Koleksi ini tidak dapat dimuatkan.';

  @override
  String get featuredTabRetry => 'Cuba lagi';

  @override
  String get exploreNoVideosAvailable => 'Tiada video tersedia';

  @override
  String get exploreErrorLoadingLists =>
      'Ralat memuatkan senarai. Sila cuba lagi.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video baharu',
      one: '1 video baharu',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Mainkan video';

  @override
  String get videoPlayerMute => 'Senyapkan video';

  @override
  String get videoPlayerUnmute => 'Nyahsenyap video';

  @override
  String get videoPlayerTapHint =>
      'Ketik untuk main atau jeda. Ketik dua kali untuk suka.';

  @override
  String get videoSettingsMenuOpen => 'Buka tetapan main balik';

  @override
  String get videoSettingsMenuClose => 'Tutup tetapan main balik';

  @override
  String get videoSettingsCaptionsEnable => 'Dayakan sarikata';

  @override
  String get videoSettingsCaptionsDisable => 'Lumpuhkan sarikata';

  @override
  String get videoSettingsAutoAdvanceOn => 'Maju automatik dihidupkan';

  @override
  String get videoSettingsAutoAdvanceOff => 'Maju automatik dimatikan';

  @override
  String get videoSettingsCaptionsOn => 'Sarikata dihidupkan';

  @override
  String get videoSettingsCaptionsOff => 'Sarikata dimatikan';

  @override
  String get videoSettingsReactionsOn => 'Reaksi dihidupkan';

  @override
  String get videoSettingsReactionsOff => 'Reaksi dimatikan';

  @override
  String get videoSettingsReactionsEnable => 'Tunjukkan reaksi';

  @override
  String get videoSettingsReactionsDisable => 'Sembunyikan reaksi';

  @override
  String get feedReactionDismiss => 'Sembunyikan reaksi ini';

  @override
  String get feedReactionOpenComment => 'Buka dalam komen';

  @override
  String get contentWarningLabel => 'Amaran Kandungan';

  @override
  String get contentWarningNudity => 'Kebogelan';

  @override
  String get contentWarningSexualContent => 'Kandungan Seksual';

  @override
  String get contentWarningPornography => 'Pornografi';

  @override
  String get contentWarningGraphicMedia => 'Media Grafik';

  @override
  String get contentWarningViolence => 'Keganasan';

  @override
  String get contentWarningSelfHarm => 'Mencederakan Diri';

  @override
  String get contentWarningDrugUse => 'Penggunaan Dadah';

  @override
  String get contentWarningAlcohol => 'Alkohol';

  @override
  String get contentWarningTobacco => 'Tembakau';

  @override
  String get contentWarningGambling => 'Perjudian';

  @override
  String get contentWarningProfanity => 'Bahasa Kasar';

  @override
  String get contentWarningFlashingLights => 'Cahaya Berkelip';

  @override
  String get contentWarningAiGenerated => 'Dijana AI';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Kandungan Sensitif';

  @override
  String get contentWarningDescNudity =>
      'Mengandungi kebogelan atau separa bogel';

  @override
  String get contentWarningDescSexual => 'Mengandungi kandungan seksual';

  @override
  String get contentWarningDescPorn =>
      'Mengandungi kandungan pornografi eksplisit';

  @override
  String get contentWarningDescGraphicMedia =>
      'Mengandungi imej grafik atau menyakitkan hati';

  @override
  String get contentWarningDescViolence => 'Mengandungi kandungan ganas';

  @override
  String get contentWarningDescSelfHarm =>
      'Mengandungi rujukan kepada mencederakan diri';

  @override
  String get contentWarningDescDrugs => 'Mengandungi kandungan berkaitan dadah';

  @override
  String get contentWarningDescAlcohol =>
      'Mengandungi kandungan berkaitan alkohol';

  @override
  String get contentWarningDescTobacco =>
      'Mengandungi kandungan berkaitan tembakau';

  @override
  String get contentWarningDescGambling =>
      'Mengandungi kandungan berkaitan perjudian';

  @override
  String get contentWarningDescProfanity => 'Mengandungi bahasa kasar';

  @override
  String get contentWarningDescFlashingLights =>
      'Mengandungi cahaya berkelip (amaran fotosensitiviti)';

  @override
  String get contentWarningDescAiGenerated => 'Kandungan ini dijana oleh AI';

  @override
  String get contentWarningDescSpoiler => 'Mengandungi spoiler';

  @override
  String get contentWarningDescContentWarning =>
      'Pencipta menandakan ini sebagai sensitif';

  @override
  String get contentWarningDescDefault => 'Pencipta menandakan kandungan ini';

  @override
  String get contentWarningDetailsTitle => 'Amaran Kandungan';

  @override
  String get contentWarningDetailsSubtitle => 'Pencipta menggunakan label ini:';

  @override
  String get contentWarningManageFilters => 'Urus penapis kandungan';

  @override
  String get contentWarningViewAnyway => 'Lihat Juga';

  @override
  String get contentWarningReportContentTooltip => 'Laporkan Kandungan';

  @override
  String get contentWarningBlockUserTooltip => 'Sekat Pengguna';

  @override
  String get contentWarningBlockedTitle => 'Kandungan Disekat';

  @override
  String get contentWarningBlockedPolicy =>
      'Kandungan ini telah disekat kerana pelanggaran dasar.';

  @override
  String get contentWarningNoticeTitle => 'Notis Kandungan';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Kandungan Berpotensi Memudaratkan';

  @override
  String get contentWarningView => 'Lihat';

  @override
  String get contentWarningReportAction => 'Laporkan';

  @override
  String get contentWarningHideAllLikeThis =>
      'Sembunyikan semua kandungan seperti ini';

  @override
  String get contentWarningNoFilterYet =>
      'Belum ada penapis disimpan untuk amaran ini.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Kami akan menyembunyikan siaran seperti ini mulai sekarang.';

  @override
  String get communitySuggestTitle => 'Bantu mengelaskan ini';

  @override
  String get communitySuggestSubtitle =>
      'Tiada amaran kandungan? Cadangan anda adalah awam, ditandatangani, dan tidak boleh ditarik balik.';

  @override
  String get communitySuggestSubmit => 'Cadangkan';

  @override
  String get communitySuggestSuccess =>
      'Terima kasih. Cadangan anda telah dihantar.';

  @override
  String get communitySuggestFailure =>
      'Tidak dapat menghantar cadangan anda. Cuba lagi.';

  @override
  String get communitySuggestAlready => 'Anda mencadangkan ini';

  @override
  String get videoErrorNotFound => 'Video tidak ditemui';

  @override
  String get videoErrorPlayback => 'Ralat main balik video';

  @override
  String get videoErrorAgeRestricted => 'Kandungan terhad mengikut umur';

  @override
  String get videoErrorUnavailable => 'Video tidak tersedia';

  @override
  String get videoErrorUnavailableBody =>
      'Video ini tidak tersedia buat masa ini.';

  @override
  String get videoErrorRetry => 'Cuba Semula';

  @override
  String get videoErrorContentRestricted => 'Kandungan dihadkan';

  @override
  String get videoErrorContentRestrictedBody =>
      'Video ini dialih keluar kerana melanggar peraturan kandungan kami.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Sahkan umur anda untuk menonton video ini.';

  @override
  String get videoErrorSkip => 'Langkau';

  @override
  String get videoErrorVerifyAgeButton => 'Sahkan umur';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Tidak dapat mengesahkan umur anda. Sila cuba lagi.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Kami tidak dapat memulakan video ini. Sila cuba lagi.';

  @override
  String get videoErrorAdultContentLocked =>
      'Video ini hanya tersedia untuk orang dewasa.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Pengesahan tamat masa. Semak sambungan anda atau cuba lagi sebentar nanti.';

  @override
  String get videoErrorAdultContentHiddenTitle => 'Kandungan dewasa dimatikan';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Hidupkan dalam Penapis Kandungan anda untuk menonton video ini.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Buka Penapis Kandungan';

  @override
  String get videoDetailLoadError => 'Gagal memuatkan video';

  @override
  String get videoDetailLoadErrorBody =>
      'Ada yang tak kena dalam perjalanan. Cuba lagi.';

  @override
  String get videoDetailNotFoundBody =>
      'Mungkin ia dipadam, di luar capaian, atau disembunyikan oleh tetapan anda.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Data setempat anda bercelaru';

  @override
  String get databaseCorruptionBody =>
      'Tutup Divine dan buka semula — kami akan membaikinya secara automatik. Kami akan menyelamatkan draf dan klip yang dapat kami selamatkan, yang lain akan dimuatkan semula.';

  @override
  String get databaseCorruptionCloseButton => 'Tutup Divine';

  @override
  String get videoDetailContextTitle => 'Video Dikongsi';

  @override
  String get videoDetailCloseSemanticLabel => 'Tutup pemain video';

  @override
  String get videoFollowButtonFollow => 'Ikut';

  @override
  String get audioAttributionOriginalSound => 'Bunyi asal';

  @override
  String get audioAttributionUnavailableSound => 'Bunyi tidak tersedia';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'bersama @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'bersama @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolaborator',
      one: '1 kolaborator',
    );
    return '$_temp0. Ketik untuk melihat profil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Menunggu';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Kolaborator menunggu';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending menunggu)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Ketik untuk melihat profil.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Ketik untuk melihat video dengan hashtag ini.';
  }

  @override
  String get listAttributionFallback => 'Senarai';

  @override
  String get shareVideoLabel => 'Kongsi video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Tidak dapat menghantar kepada $recipientName';
  }

  @override
  String get shareFailedToSend => 'Gagal menghantar video';

  @override
  String get shareAddedToBookmarks => 'Ditambah ke penanda buku';

  @override
  String get shareRemovedFromBookmarks => 'Dialih keluar daripada penanda buku';

  @override
  String get shareFailedToAddBookmark => 'Gagal menambah penanda buku';

  @override
  String get shareFailedToRemoveBookmark =>
      'Gagal mengalih keluar penanda buku';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Tidak dapat membuka penanda buku peribadi anda, jadi tiada apa-apa yang berubah. Cuba lagi sebentar nanti.';

  @override
  String get shareActionFailed => 'Tindakan gagal';

  @override
  String get shareWithTitle => 'Kongsi dengan';

  @override
  String get shareFindPeople => 'Cari orang';

  @override
  String get shareFindPeopleMultiline => 'Cari\norang';

  @override
  String get shareDeliveryFailed => 'Belum dapat dihantar';

  @override
  String shareDeliveryHeld(String name) {
    return 'Akan dihantar apabila $name dapat dihubungi';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Dihantar';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name dipilih';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Hantar kepada $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Ketik untuk menghantar. Tekan lama untuk menambah mesej.';

  @override
  String get shareMessageHint => 'Tambah mesej pilihan...';

  @override
  String get videoActionUnlike => 'Nyahsuka video';

  @override
  String get videoActionLike => 'Suka video';

  @override
  String get videoActionAutoLabel => 'Kompilasi';

  @override
  String get videoActionLikeLabel => 'Suka';

  @override
  String get videoActionRepostLabel => 'Revine';

  @override
  String get videoActionShareLabel => 'Kongsi';

  @override
  String get videoActionReportLabel => 'Laporkan';

  @override
  String get videoActionReport => 'Laporkan video';

  @override
  String get videoActionSave => 'Simpan video';

  @override
  String get videoActionEdit => 'Sunting video';

  @override
  String get videoActionAboutLabel => 'Perihal';

  @override
  String get videoActionEnableAutoAdvance => 'Dayakan maju automatik';

  @override
  String get videoActionDisableAutoAdvance => 'Lumpuhkan maju automatik';

  @override
  String get videoActionRemoveRepost => 'Alih keluar siaran semula';

  @override
  String get videoActionRepost => 'Siarkan semula video';

  @override
  String get videoActionViewComments => 'Lihat komen';

  @override
  String get videoActionMoreOptions => 'Lagi pilihan';

  @override
  String get videoEngagementLikersTitle => 'Disukai oleh';

  @override
  String get videoEngagementRepostersTitle => 'Disiarkan semula oleh';

  @override
  String get videoEngagementLikersEmpty => 'Belum ada sukaan';

  @override
  String get videoEngagementRepostersEmpty => 'Belum ada siaran semula';

  @override
  String get videoEngagementLoadFailed => 'Tidak dapat memuatkan senarai itu';

  @override
  String get videoEngagementListIncomplete =>
      'Tidak dapat memuatkan semua orang';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Buka butiran video';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Buka butiran video';

  @override
  String get videoOverlayCommentBarHint => 'Tambah komen...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Tambah komen';

  @override
  String get videoOverlayCommentBarSendLabel => 'Hantar komen';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Komen disiarkan';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Tidak dapat menyiarkan komen';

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
  String get metadataSoundsLabel => 'Bunyi';

  @override
  String get metadataLinksLabel => 'Pautan';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Pelekat pautan, membuka $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Pelekat senarai main, membuka $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Pelekat cabaran, membuka $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Pelekat sebutan, membuka profil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Pelekat tanda pagar, membuka #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Pelekat bunyi, membuka bunyi';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Pelekat lokasi, membuka $place dalam peta';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Pelekat kira detik, menetapkan peringatan';

  @override
  String get videoStickerReplySemanticLabel =>
      'Pelekat balasan, membuka apa yang dibalas oleh video ini';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Pelekat kumpulan, menunjukkan siapa yang ada dalam video ini';

  @override
  String get videoStickerCrewSheetTitle => 'Dalam video ini';

  @override
  String get videoStickerCrewSheetEmpty =>
      'Tiada sesiapa untuk dipaparkan di sini.';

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
      'Peringatan ditetapkan. Kami akan beritahu anda apabila tiba masanya.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Peringatan dibuang.';

  @override
  String get videoStickerCountdownOver => 'Kira detik ini sudah tamat.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Hidupkan pemberitahuan untuk Divine untuk menerima peringatan.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Sudah tiba masanya! Kira detik yang anda simpan baru sahaja tamat.';

  @override
  String get videoStickerRsvpButton => 'Saya hadir';

  @override
  String get videoStickerRsvpGoingButton => 'Anda hadir';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orang hadir',
      one: '$count orang hadir',
      zero: 'Belum ada yang hadir',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count orang hadir';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Saya hadir: $title';
  }

  @override
  String get videoStickerRsvpSignIn =>
      'Log masuk untuk beritahu anda akan hadir.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Menyertai acara tidak tersedia untuk akaun anda.';

  @override
  String get videoStickerRsvpFailed => 'Tidak dihantar. Cuba lagi.';

  @override
  String get videoStickerRsvpJoined =>
      'Anda hadir! Kami akan ingatkan anda apabila ia bermula.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Ia bermula sekarang. Anda kata anda akan hadir.';

  @override
  String get videoStickerQuizRightAnswer => 'Jawapan betul';

  @override
  String get videoStickerQuizWrongAnswer => 'Jawapan salah';

  @override
  String get videoStickerPollSignInToVote => 'Log masuk untuk mengundi.';

  @override
  String get videoStickerPollNotReady =>
      'Masih menyambung. Cuba lagi sebentar nanti.';

  @override
  String get videoStickerPollVoteFailed =>
      'Undian anda tidak dihantar. Cuba lagi.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Undian adalah awam. Sesiapa pun boleh melihat pilihan anda.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count undian',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Ketik untuk menjawab';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Jawab: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Giliran anda';

  @override
  String get videoStickerAddYoursWatchSeries => 'Tonton siri ini';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Tonton siri ini: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Ep $episode daripada $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Siri $seriesName, episod $episode daripada $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Ep $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Episod $episode';
  }

  @override
  String get seriesStripLabel => 'Episod';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Episod $episode, sudah ditonton';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Episod $episode, sedang dimainkan';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Episod $episode, belum ditonton';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Episod $episode, baharu';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Episod $episode, tidak tersedia';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted episod',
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
  String get seriesSheetSeriesPage => 'Halaman siri';

  @override
  String get seriesSheetPlaying => 'Sedang dimainkan';

  @override
  String get seriesSheetNew => 'Baharu';

  @override
  String get seriesStripShowAllEpisodes => 'Tunjukkan semua episod';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Mula pada Ep $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Mula dari Ep $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Dapatkan pemberitahuan apabila episod $episode keluar';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Kami akan maklumkan anda apabila episod baharu keluar.';

  @override
  String get seriesShelfTitle => 'Siri';

  @override
  String get seriesShelfSeeAll => 'Lihat semua';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Sehingga Ep $episode daripada $total';
  }

  @override
  String get seriesShelfEmpty => 'Belum ada siri';

  @override
  String get exploreTabSeries => 'Siri';

  @override
  String get seriesDiscoveryEmptyTitle => 'Belum ada siri';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Apabila pencipta mula menyiarkan episod, siri mereka akan muncul di sini.';

  @override
  String get seriesDiscoveryErrorTitle => 'Siri tidak dapat dimuatkan';

  @override
  String get seriesDiscoveryErrorBody => 'Semak sambungan anda dan cuba lagi.';

  @override
  String get seriesDiscoveryRetry => 'Cuba lagi';

  @override
  String get seriesDiscoveryLoadingLabel => 'Memuatkan siri';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Episod $episode, seterusnya';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Siri anda tidak dapat dibuat. Semak sambungan anda dan cuba lagi.';

  @override
  String get videoSeriesPartTooShort =>
      'Sebelum menyiarkan, pastikan setiap episod berdurasi sekurang-kurangnya setengah saat.';

  @override
  String get videoSeriesScheduled =>
      'Siri 60s disiarkan serta-merta, jadi ia tidak boleh ada masa siaran. Tukar masa siaran kepada “Sekarang”.';

  @override
  String get videoMetadataSeriesLabel => 'Siri';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Pilih siri';

  @override
  String get videoMetadataSeriesNone => 'Tiada';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · disiarkan sebagai Ep $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Siri tanpa tajuk';

  @override
  String get videoSeriesPickerTitle => 'Tambah ke siri';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episod',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'video ini menjadi Ep $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'akan menjadi Ep $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Tiada siri';

  @override
  String get seriesAddEpisodesAction => 'Tambah episod';

  @override
  String get seriesAddEpisodesHint =>
      'Ketik video mengikut susunan yang anda mahu dimainkan.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tambah $count episod',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episod ditambah',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video tidak dapat ditambah. Cuba lagi.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Tiada video lain untuk ditambah';

  @override
  String get seriesCreateNext => 'Seterusnya';

  @override
  String get seriesCreateSkip => 'Langkau';

  @override
  String get seriesCreateEmptyTitle => 'Tambah episod kemudian?';

  @override
  String get seriesCreateEmptyBody =>
      'Siri kosong tidak muncul di Terokai atau profil awam anda. Sesiapa yang mempunyai pautan boleh membukanya.';

  @override
  String get seriesManageEpisodesTitle => 'Urus episod';

  @override
  String get seriesManageEpisodesEmpty => 'Tiada episod lagi';

  @override
  String get seriesManageEpisodesSuccess => 'Episod dikemas kini';

  @override
  String get seriesManageEpisodesFailure =>
      'Tidak dapat menyimpan perubahan anda. Cuba lagi.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Disiarkan pada $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Alih keluar episod $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Alih keluar episod $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Episod ini keluar daripada siri apabila anda menyimpan. Videonya tidak akan dipadam.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Alih keluar';

  @override
  String get seriesMoveEpisodesTitle => 'Alihkan ke siri ini?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count video ialah episod siri lain. Video akan dikeluarkan daripada siri itu.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Alihkan';

  @override
  String get videoSeriesNewSeries => 'Siri baharu';

  @override
  String get videoSeriesNameLabel => 'Nama siri';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Tag episod';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Episod baharu bermula dengan tag ini. Anda masih boleh menukarnya pada setiap siaran.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orang menyertai',
      one: '$count orang menyertai',
      zero: 'Jadilah yang pertama',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count orang menyertai';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel =>
      'Lihat siapa yang menyertai';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Giliran anda: $prompt';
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
  String get videoStickerQuestionSignIn => 'Log masuk untuk menjawab.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Menjawab soalan tidak tersedia untuk akaun anda.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Jawab';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Jawapan anda';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Hanya $name yang melihat jawapan anda. Mereka mungkin berkongsinya dalam video, tanpa nama anda.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Hantar';

  @override
  String get videoStickerQuestionAnswerSent => 'Jawapan dihantar.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Jawapan itu terlalu panjang untuk dihantar.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Jawapan anda tidak dihantar. Cuba lagi.';

  @override
  String get videoStickerAddYoursSignIn => 'Log masuk untuk menyertai.';

  @override
  String get videoStickerRepliesManageTitle => 'Balasan video';

  @override
  String get videoStickerRepliesEmpty => 'Belum ada balasan video.';

  @override
  String get videoStickerRepliesLoadFailed => 'Tidak dapat memuatkan balasan.';

  @override
  String get videoStickerRepliesRetry => 'Cuba lagi';

  @override
  String get videoStickerRepliesPin => 'Semat';

  @override
  String get videoStickerRepliesUnpin => 'Buang sematan';

  @override
  String get videoStickerRepliesHide => 'Sembunyikan';

  @override
  String get videoStickerRepliesShow => 'Tunjuk';

  @override
  String get videoStickerRepliesPinned => 'Disemat';

  @override
  String get videoStickerRepliesHidden => 'Disembunyikan';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Tidak dapat disimpan. Cuba lagi.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Tonton balasan daripada $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Pautan ini dibuka di luar Divine. Semak alamatnya sebelum anda teruskan.';

  @override
  String get metadataOriginalSound => 'Bunyi asal';

  @override
  String get metadataVerificationLabel => 'Pengesahan';

  @override
  String get metadataDeviceAttestation => 'Pengesahan peranti';

  @override
  String get metadataPgpSignature => 'Tandatangan PGP';

  @override
  String get metadataC2paCredentials => 'Kelayakan Kandungan C2PA';

  @override
  String get metadataProofManifest => 'Manifes bukti';

  @override
  String get metadataVerificationInfoTooltip =>
      'Apakah maksud pemeriksaan ini?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Apa maksud pemeriksaan ini';

  @override
  String get metadataVerificationInfoIntro =>
      'Tanda semak bermakna bahagian bukti itu lulus semakan.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Pengesahan peranti yang sah boleh menunjukkan bahawa apl Divine yang tulen mengendalikan fail ini. Ia tidak menunjukkan cara rakaman itu diambil.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Tandatangan PGP yang sah membantu memastikan video yang sudah siap tidak berubah sejak ditandatangani.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Rekod asal usul berstandard industri yang dibawa di dalam fail — jadi apl selain Divine pun boleh menyemaknya.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Rekod ProofMode yang diterbitkan bersama video: cap jari fail dan bukti yang disertakan dengannya.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Jika tiada tanda semak, kami tidak dapat mengesahkan bahagian itu. Ini tidak bermakna video itu palsu.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Ketahui lebih lanjut di $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: lulus';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: tidak disahkan';
  }

  @override
  String get metadataCreatorLabel => 'Pencipta';

  @override
  String get metadataCollaboratorsLabel => 'Kolaborator';

  @override
  String get metadataInspiredByLabel => 'Diilhamkan oleh';

  @override
  String get metadataRepostedByLabel => 'Disiarkan semula oleh';

  @override
  String get metadataInListsLabel => 'Dalam senarai';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count lagi',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Lihat semua';

  @override
  String get videoListsTitle => 'Senarai dengan video ini';

  @override
  String get videoListsEmpty => 'Tiada senarai awam ditemui';

  @override
  String get videoListsIncomplete =>
      'Memaparkan senarai yang dikemas kini terkini.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count lagi';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Loop',
      one: 'Loop',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => 'Sukaan';

  @override
  String get metadataCommentsLabel => 'Komen';

  @override
  String get metadataRepostsLabel => 'Siaran Semula';

  @override
  String get metadataVineStatsLabel => 'Di Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loop · $likes sukaan · $comments komen · $reposts siaran semula';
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
    return '$views tontonan · $likes sukaan · $comments komen · $reposts siaran semula';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes sukaan · $comments komen · $reposts siaran semula';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Disiarkan pada $date';
  }

  @override
  String get devOptionsTitle => 'Pilihan Pembangun';

  @override
  String get devOptionsDisableDeveloperMode => 'Lumpuhkan Mod Pembangun';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Sembunyikan pilihan pembangun daripada tetapan';

  @override
  String get devOptionsDisableDeveloperModeToast => 'Mod pembangun dilumpuhkan';

  @override
  String get devOptionsShorebirdTitle => 'Tampalan Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Tampalan aktif';

  @override
  String get devOptionsShorebirdNoPatch => 'Tiada tampalan dipasang';

  @override
  String get devOptionsShorebirdUnavailable =>
      'Tidak tersedia dalam binaan ini';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Tampalan hanya berfungsi dalam binaan yang dibuat dengan shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Membaca status tampalan…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Trek pementasan belum diperiksa.';

  @override
  String get devOptionsShorebirdCheck => 'Periksa trek pementasan';

  @override
  String get devOptionsShorebirdApply => 'Gunakan tampalan pementasan';

  @override
  String get devOptionsShorebirdUseStable => 'Kembali kepada kemas kini stabil';

  @override
  String get devOptionsShorebirdChecking => 'Memeriksa trek pementasan…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Tampalan pementasan sedia untuk digunakan.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Tiada tampalan pementasan untuk keluaran ini.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Dimuat turun. Mulakan semula aplikasi untuk memuatkannya.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Pengunduran sedia. Mulakan semula untuk kembali kepada keluaran asas.';

  @override
  String get devOptionsShorebirdApplying => 'Memuat turun dan memasang…';

  @override
  String get devOptionsShorebirdApplied =>
      'Dipasang. Mulakan semula aplikasi untuk memuatkannya.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Tiada apa-apa dipasang. Periksa trek pementasan dan cuba lagi.';

  @override
  String get devOptionsShorebirdSelectingStableTrack => 'Memilih trek stabil…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Trek stabil dipilih. Mulakan semula aplikasi untuk menyemak tampalan stabil.';

  @override
  String get devOptionsShorebirdFailure =>
      'Tidak berjaya. Periksa log untuk butiran.';

  @override
  String get devOptionsPageLoadTimes => 'Masa Muat Halaman';

  @override
  String get devOptionsNoPageLoads =>
      'Belum ada pemuatan halaman direkodkan.\nLayari apl untuk melihat data masa.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Kelihatan: ${visibleMs}ms  |  Data: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Skrin Paling Perlahan';

  @override
  String get devOptionsVideoPlaybackFormat => 'Format Main Balik Video';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Tukar Persekitaran?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Tukar ke $envName?\n\nIni akan mengosongkan data video cache dan menyambung semula ke relay baharu.';
  }

  @override
  String get devOptionsCancel => 'Batal';

  @override
  String get devOptionsSwitch => 'Tukar';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Bertukar ke $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Bertukar ke $formatName — cache dikosongkan';
  }

  @override
  String get featureFlagTitle => 'Bendera Ciri';

  @override
  String get featureFlagResetAllTooltip =>
      'Tetapkan semula semua bendera kepada lalai';

  @override
  String get featureFlagError => 'Ralat';

  @override
  String get relaySettingsTitle => 'Relay';

  @override
  String get relaySettingsInfoTitle =>
      'Divine ialah sistem terbuka - anda mengawal sambungan anda';

  @override
  String get relaySettingsInfoDescription =>
      'Relay ini mengedarkan kandungan anda merentasi rangkaian Nostr yang terdesentralisasi. Anda boleh menambah atau mengalih keluar relay mengikut kesukaan anda.';

  @override
  String get relaySettingsLearnMoreNostr =>
      'Ketahui lebih lanjut tentang Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Cari relay awam di nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Apl Tidak Berfungsi';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine memerlukan sekurang-kurangnya satu relay untuk memuatkan video, menyiarkan kandungan dan menyegerak data.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Pulihkan Relay Lalai';

  @override
  String get relaySettingsAddCustomRelay => 'Tambah Relay Tersuai';

  @override
  String get relaySettingsAddRelay => 'Tambah Relay';

  @override
  String get relaySettingsRetry => 'Cuba Semula';

  @override
  String get relaySettingsNoStats => 'Belum ada statistik tersedia';

  @override
  String get relaySettingsConnection => 'Sambungan';

  @override
  String get relaySettingsConnected => 'Bersambung';

  @override
  String get relaySettingsDisconnected => 'Terputus';

  @override
  String get relaySettingsSessionDuration => 'Tempoh Sesi';

  @override
  String get relaySettingsLastConnected => 'Kali Terakhir Bersambung';

  @override
  String get relaySettingsDisconnectedLabel => 'Terputus';

  @override
  String get relaySettingsReason => 'Sebab';

  @override
  String get relaySettingsActiveSubscriptions => 'Langganan Aktif';

  @override
  String get relaySettingsTotalSubscriptions => 'Jumlah Langganan';

  @override
  String get relaySettingsEventsReceived => 'Acara Diterima';

  @override
  String get relaySettingsEventsSent => 'Acara Dihantar';

  @override
  String get relaySettingsRequestsThisSession => 'Permintaan Sesi Ini';

  @override
  String get relaySettingsFailedRequests => 'Permintaan Gagal';

  @override
  String get relaySettingsLoadingRelayInfo => 'Memuatkan maklumat relay...';

  @override
  String get relaySettingsAboutRelay => 'Perihal Relay';

  @override
  String get relaySettingsSupportedNips => 'NIP Disokong';

  @override
  String get relaySettingsSoftware => 'Perisian';

  @override
  String get relaySettingsViewWebsite => 'Lihat Laman Web';

  @override
  String get relaySettingsRemoveRelayTitle => 'Alih Keluar Relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Adakah anda pasti mahu mengalih keluar relay ini?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Buang relay Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Membuang relay Divine akan menjejaskan pengalaman dalam apl. Video, siaran dan penyegerakan mungkin kurang boleh dipercayai. Ini hanya patut dilakukan oleh pengguna Nostr yang berpengalaman.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Buang relay';

  @override
  String get relaySettingsCancel => 'Batal';

  @override
  String get relaySettingsRemove => 'Alih Keluar';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Relay dialih keluar: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Gagal mengalih keluar relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Memaksa sambungan semula relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Bersambung ke $count relay!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Gagal bersambung ke relay. Sila semak sambungan rangkaian anda.';

  @override
  String get relaySettingsStillConnecting =>
      'Masih menyambung ke relay. Sila tunggu sebentar.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Disimpan pada peranti ini. Kami akan menyegerakkannya ke akaun anda apabila penerbitan berfungsi semula.';

  @override
  String get relaySettingsAddRelayTitle => 'Tambah Relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Masukkan URL WebSocket relay yang mahu anda tambah:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Semak imbas relay awam di nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Tambah';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Relay ditambah: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Gagal menambah relay. Sila semak URL dan cuba lagi.';

  @override
  String get relaySettingsInvalidUrl =>
      'URL relay mestilah bermula dengan wss:// atau ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'URL relay mestilah menggunakan wss:// (ws:// dibenarkan untuk localhost sahaja)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Relay lalai dipulihkan: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Gagal memulihkan relay lalai. Sila semak sambungan rangkaian anda.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Tidak dapat membuka pelayar';

  @override
  String get relaySettingsFailedToOpenLink => 'Gagal membuka pautan';

  @override
  String get relaySettingsExternalRelay => 'Relay luaran';

  @override
  String get relaySettingsNotConnected => 'Tidak bersambung';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Terputus $duration lalu';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count langganan';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count acara';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration lalu';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine menggunakan protokol Nostr untuk penerbitan terdesentralisasi. Kandungan anda berada pada relay yang anda pilih, dan kunci anda ialah identiti anda.';

  @override
  String get nostrSettingsSectionNetwork => 'Rangkaian';

  @override
  String get nostrSettingsSectionAccount => 'Akaun';

  @override
  String get nostrSettingsSectionDangerZone => 'Zon Bahaya';

  @override
  String get nostrSettingsRelays => 'Relay';

  @override
  String get nostrSettingsRelaysSubtitle => 'Urus sambungan relay Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnostik Relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Nyahpepijat kesambungan relay dan isu rangkaian';

  @override
  String get nostrSettingsMediaServers => 'Pelayan Media';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Konfigurasikan pelayan muat naik Blossom';

  @override
  String get settingsDeveloperOptions => 'Pilihan Pembangun';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Penukar persekitaran dan tetapan nyahpepijat';

  @override
  String get nostrSettingsKeyManagement => 'Pengurusan Kunci';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Eksport, sandar dan pulihkan kunci Nostr anda';

  @override
  String get nostrSettingsClientAttribution => 'Atribusi Klien';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Sertakan tag klien Divine pada acara yang anda terbitkan supaya apl Nostr lain dapat mengatribusikannya dengan betul. Tanpanya, laporan yang anda hantar kurang berat semasa moderator kami menyemaknya. Senarai yang anda simpan tanpanya tidak dipaparkan dalam Terokai.';

  @override
  String get nostrSettingsMoveAccount => 'Alihkan akaun anda';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Muat turun arkib anda dan alihkan siaran serta video anda ke relay atau pelayan media lain.';

  @override
  String get nostrSettingsRemoveKeys =>
      'Alih keluar akaun ini daripada peranti ini';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Alih keluar log masuk setempat akaun ini daripada peranti ini. Draf dan klip setempat anda kekal disimpan untuk akaun ini.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Tidak dapat mengalih keluar akaun ini daripada peranti ini. Sila cuba lagi.';

  @override
  String get nostrSettingsDeleteAccount => 'Padam Akaun dan Data';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Menghantar permintaan pemadaman untuk kandungan anda dan melog keluar anda pada peranti ini. Relay, klien, indeks carian dan peranti lain yang dilog masuk mungkin menyimpan salinan.';

  @override
  String get relayDiagnosticTitle => 'Diagnostik Relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Muat semula diagnostik';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Muat semula terakhir: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Status Relay';

  @override
  String get relayDiagnosticInitialized => 'Dimulakan';

  @override
  String get relayDiagnosticReady => 'Sedia';

  @override
  String get relayDiagnosticNotInitialized => 'Belum dimulakan';

  @override
  String get relayDiagnosticDatabaseEvents => 'Acara Pangkalan Data';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Langganan Aktif';

  @override
  String get relayDiagnosticExternalRelays => 'Relay Luaran';

  @override
  String get relayDiagnosticConfigured => 'Dikonfigurasikan';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Bersambung';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Acara Video';

  @override
  String get relayDiagnosticHomeFeed => 'Suapan Utama';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video';
  }

  @override
  String get relayDiagnosticDiscovery => 'Penemuan';

  @override
  String get relayDiagnosticLoading => 'Memuatkan';

  @override
  String get relayDiagnosticYes => 'Ya';

  @override
  String get relayDiagnosticNo => 'Tidak';

  @override
  String get relayDiagnosticTestDirectQuery => 'Uji Pertanyaan Langsung';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Kesambungan Rangkaian';

  @override
  String get relayDiagnosticRunNetworkTest => 'Jalankan Ujian Rangkaian';

  @override
  String get relayDiagnosticBlossomServer => 'Pelayan Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Uji Semua Titik Hujung';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Ralat';

  @override
  String get relayDiagnosticFunnelCakeApi => 'API FunnelCake';

  @override
  String get relayDiagnosticBaseUrl => 'URL Asas';

  @override
  String get relayDiagnosticSummary => 'Ringkasan';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (purata ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Uji Semula Semua';

  @override
  String get relayDiagnosticRetrying => 'Mencuba semula...';

  @override
  String get relayDiagnosticRetryConnection => 'Cuba Semula Sambungan';

  @override
  String get relayDiagnosticTroubleshooting => 'Penyelesaian Masalah';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Status hijau = Bersambung dan berfungsi\n• Status merah = Sambungan gagal\n• Jika ujian rangkaian gagal, semak sambungan internet\n• Jika relay dikonfigurasikan tetapi tidak bersambung, ketik \"Cuba Semula Sambungan\"\n• Ambil tangkapan skrin skrin ini untuk nyahpepijat';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Semua titik hujung REST sihat!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Sesetengah titik hujung REST gagal - lihat butiran di atas';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Menemui $count acara video dalam pangkalan data';
  }

  @override
  String get relayDiagnosticQueryFailed => 'Pertanyaan gagal. Sila cuba lagi.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Bersambung ke $count relay!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Gagal bersambung ke mana-mana relay';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Cubaan semula sambungan gagal. Sila cuba lagi.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Bersambung & Disahkan';

  @override
  String get relayDiagnosticConnectedOnly => 'Bersambung';

  @override
  String get relayDiagnosticNotConnected => 'Tidak bersambung';

  @override
  String get relayDiagnosticNoRelaysConfigured =>
      'Tiada relay dikonfigurasikan';

  @override
  String get relayDiagnosticFailed => 'Gagal';

  @override
  String get notificationSettingsTitle => 'Pemberitahuan';

  @override
  String get notificationSettingsResetTooltip => 'Tetapkan semula kepada lalai';

  @override
  String get notificationSettingsDelivery => 'Penghantaran';

  @override
  String get notificationSettingsDeliveryInstant => 'Serta-merta';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Setiap pemberitahuan, sebaik sahaja ia berlaku';

  @override
  String get notificationSettingsDeliverySummarized => 'Ringkasan';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Kurang ping: kami himpunkan sukaan dan siaran semula, dan senyap pada waktu malam';

  @override
  String get notificationSettingsTypes => 'Jenis Pemberitahuan';

  @override
  String get notificationSettingsLikes => 'Sukaan';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Apabila seseorang menyukai video anda';

  @override
  String get notificationSettingsComments => 'Komen';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Apabila seseorang mengomen video anda';

  @override
  String get notificationSettingsFollows => 'Ikutan';

  @override
  String get notificationSettingsFollowsSubtitle =>
      'Apabila seseorang mengikuti anda';

  @override
  String get notificationSettingsMentions => 'Sebutan';

  @override
  String get notificationSettingsMentionsSubtitle => 'Apabila anda disebut';

  @override
  String get notificationSettingsReposts => 'Siaran Semula';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Apabila seseorang menyiarkan semula video anda';

  @override
  String get notificationSettingsNewPosts => 'Vine baharu';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Apabila seseorang yang anda ikuti menyiarkan';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Tunjukkan aktiviti pos baharu pada Skrin Kunci';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Tontonan, suka dan komen untuk sejam pertama pos anda';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities dimatikan untuk Divine dalam Tetapan iPhone';

  @override
  String get notificationSettingsActions => 'Tindakan';

  @override
  String get notificationSettingsMarkAllAsRead =>
      'Tandakan Semua sebagai Dibaca';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Tandakan semua pemberitahuan sebagai dibaca';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Semua pemberitahuan ditandakan sebagai dibaca';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Gagal menandakan semua sebagai dibaca';

  @override
  String get notificationSettingsResetToDefaults =>
      'Tetapan ditetapkan semula kepada lalai';

  @override
  String get notificationSettingsAbout => 'Perihal Pemberitahuan';

  @override
  String get notificationSettingsAboutDescription =>
      'Pemberitahuan dikuasakan oleh protokol Nostr. Kemas kini masa nyata bergantung pada sambungan anda ke relay Nostr. Sesetengah pemberitahuan mungkin lewat.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Tunjuk video yang dihoskan Divine sahaja';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Sembunyikan video yang disampaikan daripada hos media lain';

  @override
  String get safetySettingsModeration => 'Kessederhanaan';

  @override
  String get safetySettingsBlockedUsers => 'Pengguna disekat';

  @override
  String get safetySettingsAgeVerification => 'Pengesahan umur';

  @override
  String get safetySettingsAgeConfirmation =>
      'Saya mengesahkan bahawa saya berumur 18 tahun ke atas';

  @override
  String get safetySettingsAgeRequired =>
      'Diperlukan untuk melihat kandungan dewasa';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Membuka kunci penapis alkohol, tembakau, dadah, bahasa kasar dan perjudian. Tetapan kandungan NSFW diuruskan di divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Dikunci untuk akaun anda';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Akaun anda belum disahkan, jadi tetapan ini ditangguhkan buat sementara.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Cuba lagi';

  @override
  String get safetySettingsAgeCheckInProgress => 'Menyemak...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Akaun anda tidak dapat disemak sekarang. Cuba lagi sebentar nanti.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Perkhidmatan kesederhanaan rasmi (hidup secara lalai)';

  @override
  String get safetySettingsPeopleIFollow => 'Orang yang saya ikuti';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Langgan label daripada orang yang anda ikuti';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Tambah Pelabel Tersuai';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Masukkan npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Tambah pelabel tersuai';

  @override
  String get safetySettingsRemoveLabeler => 'Buang pelabel';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Masukkan alamat npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Tiada pengguna disekat';

  @override
  String get safetySettingsUnblock => 'Nyahsekat';

  @override
  String get safetySettingsUserUnblocked => 'Pengguna dinyahsekat';

  @override
  String get safetySettingsCancel => 'Batal';

  @override
  String get safetySettingsAdd => 'Tambah';

  @override
  String get analyticsTitle => 'Analitik Pencipta';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostik';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Togol diagnostik';

  @override
  String get analyticsRetry => 'Cuba Semula';

  @override
  String get analyticsUnableToLoad => 'Tidak dapat memuatkan analitik.';

  @override
  String get analyticsServerUnavailable =>
      'Analitik Pencipta sedang mengalami masalah pelayan. Cuba lagi sebentar lagi.';

  @override
  String get analyticsConnectionIssue =>
      'Analitik Pencipta tidak dapat disambungkan. Semak sambungan anda dan cuba lagi.';

  @override
  String get analyticsSignInRequired =>
      'Log masuk untuk melihat analitik pencipta.';

  @override
  String get analyticsViewDataUnavailable =>
      'Tontonan tidak tersedia daripada relay untuk siaran ini buat masa ini. Metrik sukaan/komen/siaran semula masih tepat.';

  @override
  String get analyticsViewDataTitle => 'Data Tontonan';

  @override
  String get analyticsOlderVideosMissing =>
      'Hanya video terbaharu anda dikira di sini. Video yang lebih lama tidak dimuatkan.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Dikemas kini $time • Skor menggunakan sukaan, komen, siaran semula dan tontonan/loop daripada Funnelcake apabila tersedia.';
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
  String get analyticsEngagement => 'Penglibatan';

  @override
  String get analyticsFollowers => 'Pengikut';

  @override
  String get analyticsAvgPerPost => 'Purata/Siaran';

  @override
  String get analyticsInteractionMix => 'Gabungan Interaksi';

  @override
  String get analyticsLikes => 'Sukaan';

  @override
  String get analyticsComments => 'Komen';

  @override
  String get analyticsReposts => 'Siaran Semula';

  @override
  String get analyticsPerformanceHighlights => 'Sorotan Prestasi';

  @override
  String get analyticsMostViewed => 'Paling banyak ditonton';

  @override
  String get analyticsMostDiscussed => 'Paling banyak dibincangkan';

  @override
  String get analyticsMostReposted => 'Paling banyak disiarkan semula';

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
    return '$count komen';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count siaran semula';
  }

  @override
  String get analyticsTopContent => 'Kandungan Teratas';

  @override
  String get analyticsPublishPrompt =>
      'Terbitkan beberapa video untuk melihat kedudukan.';

  @override
  String get analyticsYourSounds => 'Bunyi Anda';

  @override
  String get analyticsYourSoundsExplainer =>
      'Video yang menggunakan setiap bunyi anda, sepanjang masa. Paling banyak digunakan dahulu.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Belum ada bunyi. Muat naik satu atau benarkan audio anda digunakan semula, kemudian lihat sejauh mana ia tersebar.';

  @override
  String get analyticsEngagementRateExplainer =>
      '% sebelah kanan = Kadar Penglibatan (interaksi dibahagi dengan tontonan).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Kadar Penglibatan memerlukan data tontonan; nilai ditunjukkan sebagai N/A sehingga tontonan tersedia.';

  @override
  String get analyticsEngagementLabel => 'Penglibatan';

  @override
  String get analyticsViewsUnavailable => 'tontonan tidak tersedia';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interaksi';
  }

  @override
  String get analyticsPostAnalytics => 'Analitik Siaran';

  @override
  String get analyticsOpenPost => 'Buka Siaran';

  @override
  String get analyticsStatsOnTheirWay => 'Statistik akan tiba sebentar lagi';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Belum ada tontonan · disiarkan $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Kami tidak dapat mencari statistik untuk siaran ini';

  @override
  String get analyticsViewPost => 'Lihat siaran';

  @override
  String get analyticsStopLiveActivity => 'Hentikan aktiviti Skrin Kunci';

  @override
  String get analyticsRecentDailyInteractions => 'Interaksi Harian Terkini';

  @override
  String get analyticsNoActivityYet => 'Belum ada aktiviti dalam julat ini.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interaksi = sukaan + komen + siaran semula mengikut tarikh siaran.';

  @override
  String get analyticsDailyBarExplainer =>
      'Panjang bar adalah relatif kepada hari tertinggi anda dalam tetingkap ini.';

  @override
  String get analyticsAudienceSnapshot => 'Ringkasan Audiens';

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
      'Pecahan sumber/geo/masa audiens akan diisi apabila Funnelcake menambah titik hujung analitik audiens.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Tentang bilangan pengikut anda';

  @override
  String get analyticsSocialCountsInfoTitle => 'Tentang bilangan pengikut anda';

  @override
  String get analyticsFollowerCountsBody =>
      'Bilangan pengikut anda menunjukkan orang yang mengikuti anda di Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Ketahui lebih lanjut';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Ketahui lebih lanjut di $url';
  }

  @override
  String get analyticsRetention => 'Pengekalan';

  @override
  String get analyticsRetentionWithViews =>
      'Lengkung pengekalan dan pecahan masa tontonan akan muncul sebaik sahaja pengekalan sesaat/per-baldi tiba daripada Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Data pengekalan tidak tersedia sehingga analitik tontonan+masa tontonan dikembalikan oleh Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostik';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Jumlah video: $count';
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
    return 'Dihidrasi (pukal): $count';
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
  String get analyticsDiagnosticsUseFixture => 'Guna data lekapan';

  @override
  String get analyticsNa => 'Tiada';

  @override
  String get authCreateNewAccount => 'Cipta akaun Divine baharu';

  @override
  String get authCreateNewAccountShort => 'Cipta akaun baharu';

  @override
  String get authSignInDifferentAccount => 'Log masuk dengan akaun sedia ada';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Kunci ini sudah dipautkan kepada akaun Divine. Log masuk dengan e-mel anda untuk memulihkannya.';

  @override
  String get authUseAnotherAccount => 'Guna akaun lain';

  @override
  String authContinueAs(String displayName) {
    return 'Teruskan sebagai $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Draf dan klip anda disimpan untuk akaun ini';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Log masuk di sini akan menyembunyikan draf dan klip itu';

  @override
  String get authWatchClassicsAsGuest => 'Tonton video klasik sebagai tetamu';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Terma Perkhidmatan';

  @override
  String get authPrivacyPolicy => 'Dasar Privasi';

  @override
  String get authTermsAnd => ', dan ';

  @override
  String get authSafetyStandards => 'Piawaian Keselamatan';

  @override
  String get authAmberNotInstalled => 'Apl Amber tidak dipasang';

  @override
  String get authAmberConnectionFailed => 'Gagal bersambung dengan Amber';

  @override
  String get authPasswordResetSent =>
      'Jika akaun wujud dengan e-mel itu, pautan tetapan semula kata laluan telah dihantar.';

  @override
  String get authSignInTitle => 'Log masuk';

  @override
  String get authEmailLabel => 'E-mel';

  @override
  String get authPasswordLabel => 'Kata laluan';

  @override
  String get authConfirmPasswordLabel => 'Sahkan kata laluan';

  @override
  String get authEmailRequired => 'E-mel diperlukan';

  @override
  String get authEmailInvalid => 'Sila masukkan e-mel yang sah';

  @override
  String get authPasswordRequired => 'Kata laluan diperlukan';

  @override
  String get authConfirmPasswordRequired => 'Sila sahkan kata laluan anda';

  @override
  String get authPasswordsDoNotMatch => 'Kata laluan tidak sepadan';

  @override
  String get authForgotPassword => 'Lupa kata laluan?';

  @override
  String get authImportNostrKey => 'Import kunci Nostr';

  @override
  String get authConnectSignerApp => 'Bersambung dengan apl penandatangan';

  @override
  String get authSignInWithAmber => 'Log masuk dengan Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Log masuk dengan sambungan pelayar';

  @override
  String get authNip07ConnectionFailed =>
      'Tidak dapat bersambung ke sambungan pelayar anda.';

  @override
  String get authNip07ExtensionNotFound =>
      'Tiada sambungan pelayar ditemui. Pasang Alby, nos2x atau sambungan serasi NIP-07 lain.';

  @override
  String get authSignInOptionsTitle => 'Pilihan log masuk';

  @override
  String get authInfoEmailPasswordTitle => 'E-mel & Kata Laluan';

  @override
  String get authInfoEmailPasswordDescription =>
      'Log masuk dengan akaun Divine anda. Jika anda mendaftar dengan e-mel dan kata laluan, gunakannya di sini.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Sudah mempunyai identiti Nostr? Import kunci peribadi nsec anda daripada klien lain.';

  @override
  String get authInfoSignerAppTitle => 'Apl Penandatangan';

  @override
  String get authInfoSignerAppDescription =>
      'Bersambung menggunakan penandatangan jauh serasi NIP-46 seperti nsecBunker untuk keselamatan kunci yang dipertingkatkan.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Guna apl penandatangan Amber pada Android untuk mengurus kunci Nostr anda dengan selamat.';

  @override
  String get authInfoBrowserExtensionTitle => 'Sambungan Pelayar';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Log masuk dengan sambungan pelayar NIP-07 seperti Alby atau nos2x. Kunci anda kekal dalam sambungan — Divine tidak pernah melihatnya.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'E-mel atau kata laluan salah. Cuba sekali lagi.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Sahkan e-mel anda sebelum log masuk — semak peti masuk anda untuk pautan itu.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Itu tidak kelihatan seperti alamat e-mel yang sah.';

  @override
  String get authSignInErrorNetwork =>
      'Tidak dapat mencapai pelayan. Semak sambungan anda dan cuba lagi.';

  @override
  String get authSignInErrorGeneric => 'Sesuatu telah berlaku. Sila cuba lagi.';

  @override
  String get authContinueWithApple => 'Teruskan dengan Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple =>
      'Teruskan dengan Google atau Apple';

  @override
  String get authContinueWithGoogle => 'Teruskan dengan Google';

  @override
  String get authContinueWithNostr => 'Teruskan dengan Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Pilihan log masuk ini tidak tersedia pada peranti ini.';

  @override
  String get authSocialMailboxCodeTitle => 'Semak e-mel anda';

  @override
  String get authSocialMailboxCodeBody =>
      'Kami baru sahaja menghantar kod ke e-mel anda untuk mengesahkan alamat ini milik anda. Masukkan kod itu untuk melengkapkan log masuk. Kod sah selama 5 minit.';

  @override
  String get authSocialMailboxCodeLabel => 'Kod';

  @override
  String get authSocialMailboxCodeSubmit => 'Teruskan';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Kod itu tidak berfungsi atau sudah tamat tempoh. Semak semula, atau kembali dan mula semula.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'E-mel ini sudah mempunyai akaun Divine. Log masuk dengan e-mel dan kata laluan anda.';

  @override
  String get authSocialSignInEmailMissing =>
      'Kami memerlukan e-mel anda untuk menyediakan akaun anda. Kongsikannya semasa log masuk, atau gunakan e-mel dan kata laluan.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'E-mel ini belum disahkan. Sahkan dahulu dengan Google atau Apple, kemudian cuba lagi.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Tidak pasti bagaimana anda masuk kali terakhir? ';

  @override
  String get authSignInOptionsHintCta => 'Lihat semua pilihan log masuk';

  @override
  String get authCreateAccountTitle => 'Cipta akaun';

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
  String get authContinueWithEmail => 'Teruskan dengan e-mel';

  @override
  String get authSkipConfirmTitle => 'Akaun tanpa sandaran';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Jika peranti ini hilang atau anda memadamkan data aplikasi atau pelayar, anda mungkin kehilangan akses kepada akaun anda selama-lamanya.';

  @override
  String get authRecoveryReminder =>
      'Selagi anda boleh mengakses peranti ini, anda boleh menambah e-mel dan kata laluan dalam Tetapan.';

  @override
  String get authAddEmailPassword => 'Tambah e-mel & kata laluan';

  @override
  String get authUseThisDeviceOnly => 'Guna peranti ini sahaja';

  @override
  String get authCompleteRegistration => 'Lengkapkan pendaftaran anda';

  @override
  String get authVerifying => 'Mengesahkan...';

  @override
  String get authVerificationLinkSent =>
      'Kami menghantar pautan pengesahan ke:';

  @override
  String get authClickVerificationLink =>
      'Sila klik pautan dalam e-mel anda untuk\nmelengkapkan pendaftaran anda.';

  @override
  String get authPleaseWaitVerifying =>
      'Sila tunggu sementara kami mengesahkan e-mel anda...';

  @override
  String get authWaitingForVerification => 'Menunggu pengesahan';

  @override
  String get authOpenEmailApp => 'Buka apl e-mel';

  @override
  String get authVerificationPinPrompt =>
      'Atau masukkan kod 6 digit daripada e-mel anda';

  @override
  String get authVerificationPinFieldLabel => 'Kod 6 digit';

  @override
  String get authVerificationPinSubmit => 'Sahkan kod';

  @override
  String get authVerificationResendPrompt => 'Tidak menerimanya?';

  @override
  String get authVerificationResend => 'Hantar semula';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Hantar semula dalam $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Kami tidak dapat menghantar semula e-mel itu. Cuba lagi.';

  @override
  String get authVerificationResendExpired =>
      'Pendaftaran itu telah tamat tempoh. Mulakan semula untuk dapatkan kod baharu.';

  @override
  String get authVerificationResendUnavailable =>
      'Penghantaran semula tidak tersedia sekarang. Gunakan kod 6 digit daripada e-mel yang telah kami hantar kepada anda.';

  @override
  String get authVerificationPollingStopped =>
      'Kami berhenti menyemak untuk anda. Masukkan kod 6 digit daripada e-mel anda untuk selesaikan log masuk.';

  @override
  String get authWelcomeToDivine => 'Selamat datang ke Divine!';

  @override
  String get authEmailVerified => 'E-mel anda telah disahkan.';

  @override
  String get authSigningYouIn => 'Melogg anda masuk';

  @override
  String get authErrorTitle => 'Alamak.';

  @override
  String get authVerificationFailed =>
      'Kami gagal mengesahkan e-mel anda.\nSila cuba lagi.';

  @override
  String get authStartOver => 'Mula semula';

  @override
  String get authEmailVerifiedLogin =>
      'E-mel disahkan! Sila log masuk untuk meneruskan.';

  @override
  String get authVerificationLinkExpired =>
      'Pautan pengesahan ini tidak lagi sah.';

  @override
  String get authVerificationConnectionError =>
      'Tidak dapat mengesahkan e-mel. Sila semak sambungan anda dan cuba lagi.';

  @override
  String get authTryAgain => 'Cuba lagi';

  @override
  String get authContactSupport => 'Hubungi sokongan';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Tidak dapat membuka $email';
  }

  @override
  String get authGeneratingConnection => 'Menjana sambungan...';

  @override
  String get authConnectedAuthenticating => 'Bersambung! Mengesahkan...';

  @override
  String get authConnectionTimedOut => 'Sambungan tamat masa';

  @override
  String get authApproveConnection =>
      'Pastikan anda meluluskan sambungan dalam apl penandatangan anda.';

  @override
  String get authConnectionCancelled => 'Sambungan dibatalkan';

  @override
  String get authConnectionCancelledMessage => 'Sambungan telah dibatalkan.';

  @override
  String get authConnectionFailed => 'Sambungan gagal';

  @override
  String get authUnknownError => 'Ralat tidak diketahui berlaku.';

  @override
  String get authNostrConnectStartFailed =>
      'Tidak dapat mencapai penandatangan. Semak sambungan anda dan cuba lagi.';

  @override
  String get authNostrConnectInvalidSession =>
      'Pautan sambungan ini tidak lagi sah. Mulakan yang baharu.';

  @override
  String get authNostrConnectSetupFailed =>
      'Hampir siap — kami tidak dapat melengkapkan log masuk anda. Cuba lagi.';

  @override
  String get authUrlCopied => 'URL disalin ke papan klip';

  @override
  String get authConnectToDivine => 'Bersambung ke Divine';

  @override
  String get authPasteBunkerUrl => 'Tampal URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker tidak sah. Ia sepatutnya bermula dengan bunker://';

  @override
  String get authScanSignerApp =>
      'Imbas dengan apl\npenandatangan anda untuk bersambung.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Menunggu sambungan... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Salin URL';

  @override
  String get authShare => 'Kongsi';

  @override
  String get authAddBunker => 'Tambah bunker';

  @override
  String get authCompatibleSignerApps => 'Apl Penandatangan serasi';

  @override
  String get authFailedToConnect => 'Gagal bersambung';

  @override
  String get authResetPasswordTitle => 'Tetapkan Semula Kata Laluan';

  @override
  String get authResetPasswordSubtitle =>
      'Sila masukkan kata laluan baharu anda. Ia mestilah sekurang-kurangnya 8 aksara.';

  @override
  String get authNewPasswordLabel => 'Kata Laluan Baharu';

  @override
  String get authConfirmNewPasswordLabel => 'Sahkan kata laluan baharu';

  @override
  String get authPasswordTooShort =>
      'Kata laluan mestilah sekurang-kurangnya 8 aksara';

  @override
  String get authPasswordTooWeak =>
      'Kata laluan itu terlalu mudah diteka. Gunakan sekurang-kurangnya 8 aksara dan elakkan kata laluan yang lazim.';

  @override
  String get authPasswordResetSuccess =>
      'Kata laluan berjaya ditetapkan semula. Sila log masuk.';

  @override
  String get authPasswordResetFailed => 'Tetapan semula kata laluan gagal';

  @override
  String get authUnexpectedError =>
      'Ralat tidak dijangka berlaku. Sila cuba lagi.';

  @override
  String get authUpdatePassword => 'Kemas kini kata laluan';

  @override
  String get authSecureAccountTitle => 'Selamatkan akaun';

  @override
  String get authUnableToAccessKeys =>
      'Tidak dapat mengakses kunci anda. Sila cuba lagi.';

  @override
  String get authRegistrationFailed => 'Pendaftaran gagal';

  @override
  String get authRegistrationComplete =>
      'Pendaftaran lengkap. Sila semak e-mel anda.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Gagal menghantar e-mel tetapan semula.';

  @override
  String get authSending => 'Menghantar...';

  @override
  String get authSignInButton => 'Log masuk';

  @override
  String get authVerificationErrorTimeout =>
      'Pengesahan tamat masa. Sila cuba mendaftar semula.';

  @override
  String get authVerificationErrorMissingCode =>
      'Pengesahan gagal — kod kebenaran hilang.';

  @override
  String get authVerificationErrorPollFailed =>
      'Pengesahan gagal. Sila cuba lagi.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Ralat rangkaian semasa log masuk. Sila cuba lagi.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Pengesahan gagal. Sila cuba mendaftar semula.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Log masuk gagal. Sila cuba log masuk secara manual.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'E-mel ini sudah didaftarkan. Log masuk sebaliknya.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Kod itu tidak sepadan. Semak semula dan cuba lagi.';

  @override
  String get authVerificationErrorPinExpired =>
      'Kod itu telah tamat tempoh. Ketik hantar semula untuk mendapatkan yang baharu.';

  @override
  String get authVerificationErrorPinLocked =>
      'Terlalu banyak percubaan. Ketik hantar semula untuk mendapatkan kod baharu.';

  @override
  String get authVerificationErrorPinFailed =>
      'Kami tidak dapat mengesahkan kod itu. Sila cuba lagi.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Kemasukan kod tidak tersedia sekarang. Ketik pautan dalam e-mel anda, atau hantar semula untuk mendapatkan yang baharu.';

  @override
  String get shareSheetSave => 'Simpan';

  @override
  String get shareSheetRemoveFromSaved => 'Alih keluar simpanan';

  @override
  String get shareSheetSaveToGallery => 'Simpan ke Galeri';

  @override
  String get shareSheetSaveWithWatermark => 'Simpan dengan Tera Air';

  @override
  String get dmVideoUnavailable => 'Tidak dapat membuka video ini';

  @override
  String get dmVideoSent => 'Video dihantar';

  @override
  String get dmVideoSendFailed => 'Tidak dapat menghantar video';

  @override
  String get dmVideoSendConnectionLost =>
      'Sambungan anda terputus semasa menghantar. Cuba lagi.';

  @override
  String get dmDraftSendConnectionLost =>
      'Sambungan anda terputus semasa menghantar draf. Cuba lagi.';

  @override
  String get dmVideoSendServerError =>
      'Pelayan kami menghadapi masalah. Cuba lagi sebentar lagi.';

  @override
  String get dmDraftSendServerError =>
      'Pelayan kami menghadapi masalah semasa menghantar draf. Cuba lagi sebentar lagi.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Video ini terlalu besar untuk dihantar. Pilih yang kurang daripada $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Klip daripada pustaka anda';

  @override
  String get dmAttachVideoFromGallery => 'Video daripada galeri anda';

  @override
  String get dmAttachDraftFromLibrary => 'Draf daripada pustaka anda';

  @override
  String get dmDraftPickerTitle => 'Tambah draf';

  @override
  String get dmComposerShowEmoji => 'Tunjukkan emoji';

  @override
  String get dmComposerShowKeyboard => 'Tunjukkan papan kekunci';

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
  String get dmAttachRecordVideo => 'Rakam video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Draf';

  @override
  String get dmAttachSticker => 'Tambah pelekat';

  @override
  String get dmSticker => 'Pelekat';

  @override
  String dmStickerLabel(String name) {
    return 'Pelekat: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Mereka boleh guna apa yang anda hantar';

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
  String get dmClipChecking => 'Memastikan klip ini dirakam dengan Divine…';

  @override
  String get dmClipNotVerified =>
      'Kami tidak dapat mengesahkan ini dirakam dengan kamera Divine, jadi ia tidak ditambah ke klip anda.';

  @override
  String get dmClipCheckUnavailable =>
      'Klip ini tidak dapat disemak sekarang. Cuba lagi sebentar nanti.';

  @override
  String get dmPendingVideoWaiting => 'Menunggu…';

  @override
  String get dmPendingVideoPreparing => 'Menyediakan…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Memuat naik $percent';
  }

  @override
  String get dmPendingVideoSending => 'Menghantar…';

  @override
  String get dmPendingVideoRemove => 'Alih keluar';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Menghantar video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Video gagal dihantar';

  @override
  String get dmClipNotVerifiedWarning =>
      'Kami tidak dapat mengesahkan klip ini dirakam dengan kamera Divine, jadi mereka tidak boleh menambahkannya ke klip mereka.';

  @override
  String get dmClipSendAnyway => 'Hantar juga';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Satu klip tidak dapat disahkan. Buka sembang untuk menghantarnya juga.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Klip belum dihantar';

  @override
  String get dmAttachReuseNotice =>
      'Mereka boleh tambah apa yang anda hantar ke klip mereka dan siarkannya, dengan kredit kepada anda.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other:
          '$sent daripada $total klip dihantar. Selebihnya tidak berjaya dihantar.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Simpan Video';

  @override
  String get shareSheetAddToClips => 'Tambah ke klip';

  @override
  String get shareSheetNameClipTitle => 'Namakan klip ini';

  @override
  String get shareSheetNameClipSubtitle =>
      'Pilih nama yang anda akan kenali dalam pustaka anda.';

  @override
  String get shareSheetClipTitleLabel => 'Tajuk klip';

  @override
  String get shareSheetSaveClip => 'Simpan klip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\" disimpan ke klip';
  }

  @override
  String get shareSheetUntitledClip => 'Klip tanpa tajuk';

  @override
  String get shareSheetAddToClipsFailed => 'Tidak dapat menambah ke klip';

  @override
  String get remixBlockedByCreator => 'Pencipta ini tidak membenarkan remix.';

  @override
  String get remixConsentCheckFailed =>
      'Tidak dapat menyemak sama ada video ini boleh di-remix. Cuba lagi.';

  @override
  String get remixStartFailed => 'Tidak dapat memulakan remix. Cuba lagi.';

  @override
  String get remixNoCameraProofTitle => 'Bukti kamera tiada';

  @override
  String get remixNoCameraProofBody =>
      'Kami tidak menemui bukti C2PA bahawa video ini dirakam dengan kamera Divine. Tanpa bukti itu, anda tidak boleh me-remix atau menambahnya ke klip anda.';

  @override
  String get libraryClipNoCameraProof =>
      'Kami tidak menemui bukti C2PA bahawa klip ini dirakam dengan kamera Divine. Tanpa bukti itu, anda tidak boleh menggunakannya. Klip ini kekal dalam pustaka anda.';

  @override
  String get libraryClipsNoCameraProof =>
      'Kami tidak menemui bukti C2PA bahawa sebahagian klip ini dirakam dengan kamera Divine. Kami mengeluarkannya daripada pilihan anda. Klip-klip itu kekal dalam pustaka anda.';

  @override
  String get remixSettingSaveFailed =>
      'Tetapan remix kamu tidak dapat dikemas kini. Cuba lagi.';

  @override
  String get remixSettingAllowTitle =>
      'Benarkan orang lain me-remix video saya';

  @override
  String get remixSettingAllowSubtitle =>
      'Orang lain boleh menggunakan video anda sebagai klip dalam siaran mereka sendiri.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Menggunakan klip daripada $name';
  }

  @override
  String get metadataRemixAction => 'Remix';

  @override
  String get remixWebAppNudge => 'Remix dibuat dalam aplikasi Divine.';

  @override
  String get remixWebGetTheApp => 'Dapatkan aplikasi';

  @override
  String get metadataRemixesLabel => 'Remix';

  @override
  String get metadataReportRemix => 'Laporkan remix ini';

  @override
  String get shareSheetAddToList => 'Tambah ke Senarai';

  @override
  String get shareSheetCopy => 'Salin';

  @override
  String get shareSheetShareVia => 'Kongsi melalui';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON Acara';

  @override
  String get shareSheetEventId => 'ID Acara';

  @override
  String get shareSheetMoreActions => 'Lagi tindakan';

  @override
  String get shareSheetCrosspost => 'Siaran silang';

  @override
  String get crosspostSheetTitle => 'Siarkan silang video ini';

  @override
  String get crosspostSheetSubtitle =>
      'Hantarnya ke platform anda yang bersambung. Penyiaran boleh mengambil masa beberapa minit.';

  @override
  String get crosspostStarted =>
      'Menyiarkan ke platform lain di latar belakang.';

  @override
  String get crosspostSubmit => 'Siarkan silang';

  @override
  String get crosspostStatusQueued => 'Dalam baris gilir';

  @override
  String get crosspostStatusUploading => 'Memuat naik';

  @override
  String get crosspostStatusProcessing => 'Memproses';

  @override
  String get crosspostStatusPosted => 'Disiarkan';

  @override
  String get crosspostStatusFailed => 'Gagal';

  @override
  String get crosspostStatusSkipped => 'Dilangkau';

  @override
  String get crosspostStatusNeedsReauth => 'Perlu sambungan semula';

  @override
  String get crosspostViewPost => 'Lihat siaran';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Sambung semula $platform dalam tetapan siaran silang untuk terus menyiarkan.';
  }

  @override
  String get crosspostReconnect => 'Sambung semula';

  @override
  String get crosspostErrorNotOwner =>
      'Hanya video anda sendiri boleh disiarkan silang.';

  @override
  String get crosspostErrorNotEligible =>
      'Video ini tidak layak untuk siaran silang.';

  @override
  String get crosspostErrorNotConnected => 'Platform itu tidak bersambung.';

  @override
  String get crosspostErrorUnauthorized =>
      'Sambung semula akaun anda, kemudian cuba lagi.';

  @override
  String get crosspostErrorNetwork =>
      'Tidak dapat mencapai penyiar silang. Cuba lagi sebentar nanti.';

  @override
  String get crosspostFailedGeneric => 'Siaran silang gagal.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Masih bekerja. Anda boleh menutup ini — penyiaran berterusan di latar belakang.';

  @override
  String get crosspostDone => 'Siap';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Disimpan ke Rol Kamera';

  @override
  String get watermarkDownloadShare => 'Kongsi';

  @override
  String get watermarkDownloadDone => 'Siap';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Akses Foto Diperlukan';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Untuk menyimpan video, benarkan akses Foto dalam Tetapan.';

  @override
  String get watermarkDownloadOpenSettings => 'Buka Tetapan';

  @override
  String get watermarkDownloadNotNow => 'Bukan Sekarang';

  @override
  String get watermarkDownloadFailed => 'Muat Turun Gagal';

  @override
  String get watermarkDownloadDismiss => 'Ketepikan';

  @override
  String get watermarkDownloadStageDownloading => 'Memuat Turun Video';

  @override
  String get watermarkDownloadStageWatermarking => 'Menambah Tera Air';

  @override
  String get watermarkDownloadStageSaving => 'Menyimpan ke Rol Kamera';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Mengambil video daripada rangkaian...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Mengenakan tera air Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Menyimpan video tera air ke rol kamera anda...';

  @override
  String get instagramStoryShareOpening => 'Membuka Instagram';

  @override
  String get instagramStoryShareFailed => 'Gagal berkongsi ke Instagram';

  @override
  String get shareMenuBookmarks => 'Penanda Buku';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '$count set ikutan tersedia';
  }

  @override
  String get peopleListsAddToList => 'Tambah ke senarai';

  @override
  String get peopleListsEmptyTitle => 'Belum ada senarai';

  @override
  String get peopleListsEmptySubtitle =>
      'Cipta senarai untuk mula mengumpulkan orang.';

  @override
  String get peopleListsNewListTitle => 'Senarai baharu';

  @override
  String get peopleListsRouteTitle => 'Senarai orang';

  @override
  String get peopleListsListNameLabel => 'Nama senarai';

  @override
  String get peopleListsListNameHint => 'Kawan rapat';

  @override
  String get peopleListsCreateButton => 'Cipta';

  @override
  String get peopleListsAddPeopleTitle => 'Tambah orang';

  @override
  String get peopleListsAddPeopleTooltip => 'Tambah orang';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Tambah orang ke senarai';

  @override
  String get peopleListsListNotFoundTitle => 'Senarai tidak ditemui';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Senarai tidak ditemui. Ia mungkin telah dipadam.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Senarai ini mungkin telah dipadam.';

  @override
  String get peopleListsNoPeopleTitle => 'Tiada orang dalam senarai ini';

  @override
  String get peopleListsNoPeopleSubtitle =>
      'Tambah beberapa orang untuk bermula';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Belum ada video';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Video daripada ahli senarai akan muncul di sini';

  @override
  String get peopleListsFailedToLoadVideos => 'Gagal memuatkan video';

  @override
  String get peopleListsVideoNotAvailable => 'Video tidak tersedia';

  @override
  String get peopleListsErrorLoadingVideos => 'Ralat memuatkan video';

  @override
  String get peopleListsNoPeopleToAdd => 'Tiada orang tersedia untuk ditambah.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Tambah ke $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Tidak dapat memuatkan orang. Sila cuba lagi.';

  @override
  String get peopleListsAddPeopleRetry => 'Cuba lagi';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dalam $count senarai',
      one: 'Dalam 1 senarai',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Alih keluar $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Mereka akan dialih keluar daripada senarai ini.';

  @override
  String get peopleListsRemove => 'Alih Keluar';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$name dialih keluar daripada senarai';
  }

  @override
  String get peopleListsUndo => 'Buat Asal';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profil untuk $name. Tekan lama untuk mengalih keluar.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Lihat profil untuk $name';
  }

  @override
  String get shareMenuEditVideo => 'Sunting Video';

  @override
  String get shareMenuDeleteVideo => 'Padam Video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count video';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Ini akan memadam video ini secara kekal daripada Divine. Ia mungkin masih muncul pada klien Nostr pihak ketiga yang menggunakan relay lain.';

  @override
  String get shareMenuCancel => 'Batal';

  @override
  String get shareMenuDelete => 'Padam';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Pemadaman belum sedia. Cuba lagi sebentar nanti.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Anda hanya boleh memadam video anda sendiri.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Log masuk semula, kemudian cuba memadam.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Tidak dapat menandatangani permintaan pemadaman. Cuba lagi.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Relay tidak menerima permintaan pemadaman ini. Cuba lagi sebentar nanti.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Tidak dapat mencapai relay. Semak sambungan anda dan cuba lagi.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Dipadam. Bukan semua relay mengesahkan, jadi ia mungkin masih muncul dalam apl lain.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Tidak dapat memadam video ini. Cuba lagi.';

  @override
  String get shareMenuUpdate => 'Kemas Kini';

  @override
  String get shareMenuChangeCover => 'Tukar Muka Depan';

  @override
  String get shareMenuVideoUpdated => 'Video berjaya dikemas kini';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jemputan kolaborator tidak dihantar.',
      one: '1 jemputan kolaborator tidak dihantar.',
    );
    return 'Video dikemas kini, tetapi $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Log masuk semula, kemudian cuba kemas kini.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Video ini tiada sumber yang boleh dimainkan, jadi ia tidak boleh diedit.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Gagal menandatangani kemas kini. Cuba lagi.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Relay tidak menerima kemas kini. Cuba lagi sebentar lagi.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Video ini telah diubah pada peranti lain dan kini mempunyai terlalu banyak tag atau kolaborator. Buka semula dan buang beberapa.';

  @override
  String get videoUpdateErrorGeneric =>
      'Gagal mengemas kini video ini. Cuba lagi.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Padam Video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Mengalih keluar video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Video dipadamkan.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Video dipadamkan. Ia mungkin mengambil sedikit masa untuk hilang dari semua tempat.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Video dipadamkan. Sesetengah salinan mungkin masih tersedia.';

  @override
  String get authSessionExpired =>
      'Sesi anda telah tamat tempoh. Sila log masuk semula.';

  @override
  String get authAccountRestoreFailed =>
      'Kami tidak dapat membuka kunci akaun itu pada peranti ini. Log masuk semula.';

  @override
  String get authSignInFailed => 'Gagal log masuk. Sila cuba lagi.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Pengesahan web tidak disokong dalam mod selamat. Sila guna apl mudah alih untuk pengurusan kunci selamat.';

  @override
  String get webAuthEnterBunkerUri => 'Sila masukkan URI bunker';

  @override
  String get webAuthConnectTitle => 'Bersambung ke Divine';

  @override
  String get webAuthChooseMethod =>
      'Pilih kaedah pengesahan Nostr pilihan anda';

  @override
  String get webAuthBrowserExtension => 'Sambungan Pelayar';

  @override
  String get webAuthRecommended => 'DISYORKAN';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Bersambung ke penandatangan jauh';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Tampal daripada papan klip';

  @override
  String get webAuthConnectToBunker => 'Bersambung ke Bunker';

  @override
  String get webAuthNewToNostr => 'Baharu dengan Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Pasang sambungan pelayar seperti Alby atau nos2x untuk pengalaman paling mudah, atau guna nsec bunker untuk tandatangan jauh yang selamat.';

  @override
  String get soundsTitle => 'Bunyi';

  @override
  String get soundsSearchHint => 'Cari bunyi...';

  @override
  String get soundsSearchResults => 'Hasil Carian';

  @override
  String get soundsNoSoundsFound => 'Tiada bunyi ditemui';

  @override
  String get soundsNoSoundsFoundDescription => 'Cuba istilah carian lain';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bunyi ditemui',
      zero: 'Tiada bunyi ditemui',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Disimpan ke Bunyi';

  @override
  String get soundsAlreadySavedToLibrary => 'Sudah ada dalam Bunyi';

  @override
  String get soundsSavedEmptyTitle => 'Belum ada bunyi disimpan';

  @override
  String get soundsSavedEmptyDescription =>
      'Buka bunyi pada video dan ketik Simpan untuk menyimpannya di sini.';

  @override
  String get soundsAddSound => 'Tambah bunyi';

  @override
  String get soundsAddSoundHint => 'Import fail atau rakam sendiri';

  @override
  String get soundsAddSharePublicly => 'Kongsi secara umum';

  @override
  String get soundsAddPromptDescription =>
      'Pilih fail audio atau rakam bunyi. Simpan secara peribadi dalam Bunyi Saya, atau kongsikan supaya sesiapa sahaja di Divine boleh menggunakannya.';

  @override
  String get soundsRecordAction => 'Rakam bunyi';

  @override
  String get soundsRecordAgainAction => 'Rakam semula';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Rakaman $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Benarkan akses mikrofon untuk merakam bunyi.';

  @override
  String get soundsRecordFailed => 'Tidak dapat merakam. Cuba lagi.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Beri tajuk kepada bunyi anda untuk berkongsinya.';

  @override
  String get soundsShareCoverLabel => 'Kulit';

  @override
  String get soundsShareCoverDescription =>
      'Pilihan. Orang melihatnya di sebelah bunyi anda apabila mereka memilih bunyi.';

  @override
  String get soundsShareCoverAdd => 'Tambah kulit';

  @override
  String get soundsShareCoverReplace => 'Ganti';

  @override
  String get soundsShareCoverRemove => 'Buang kulit';

  @override
  String get soundsShareCoverSheetTitle => 'Kulit bunyi';

  @override
  String get soundsImportUnsupportedFormat =>
      'Jenis fail itu tidak disokong. Cuba MP3, M4A, AAC, WAV atau FLAC.';

  @override
  String get soundsImportUnreadable => 'Fail audio itu tidak dapat dibaca.';

  @override
  String get soundsAddSilent =>
      'Tiada apa-apa yang kedengaran dalam bunyi ini, jadi ia tidak boleh ditambah.';

  @override
  String get soundsImportAccountChanged =>
      'Anda telah menukar akaun, jadi bunyi ini tidak ditambah.';

  @override
  String get soundsRemoveSavedSound => 'Alih keluar bunyi';

  @override
  String get savedSoundSaveAction => 'Simpan';

  @override
  String get savedSoundPausePreviewAction => 'Jeda pratonton';

  @override
  String get savedSoundResumePreviewAction => 'Sambung pratonton';

  @override
  String get savedSoundDetailsSheetTitle => 'Butiran bunyi';

  @override
  String get savedSoundRemoveConfirmTitle => 'Alih keluar bunyi ini?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Ia hilang daripada pustaka anda, tetapi anda boleh menyimpannya semula daripada mana-mana video yang menggunakannya.';

  @override
  String get soundsRemovedFromLibrary => 'Dialih keluar daripada Bunyi';

  @override
  String get soundsSaveFailed => 'Bunyi itu tidak dapat disimpan. Cuba lagi.';

  @override
  String get soundsRemoveFailed => 'Bunyi itu tidak dapat dibuang. Cuba lagi.';

  @override
  String get soundSyncStatusFailed =>
      'Tidak dapat menyegerakkan bunyi anda. Kami akan cuba lagi.';

  @override
  String get soundSyncStatusLocked =>
      'Tidak dapat membuka pustaka tersegerak anda pada peranti ini.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Lagi pilihan';

  @override
  String profileBlockedUser(String name) {
    return '$name disekat';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name dinyahsekat';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$name dinyahikut';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Tidak dapat memuatkan video anda';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Tidak dapat memuatkan video';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Semak sambungan anda dan cuba lagi.';

  @override
  String get profileVideosLoadFailedRetry => 'Cuba lagi';

  @override
  String get profileFeedLoadMoreError =>
      'Tidak dapat memuatkan lebih banyak video. Tarik untuk muat semula.';

  @override
  String get notificationsTabAll => 'Semua';

  @override
  String get notificationsTabLikes => 'Sukaan';

  @override
  String get notificationsTabComments => 'Komen';

  @override
  String get notificationsTabFollows => 'Ikutan';

  @override
  String get notificationsTabReposts => 'Siaran Semula';

  @override
  String get notificationsFailedToLoad => 'Gagal memuatkan pemberitahuan';

  @override
  String get notificationsRetry => 'Cuba Semula';

  @override
  String get notificationsRefreshError =>
      'Tidak dapat menyegarkan — menunjukkan apa yang anda ada';

  @override
  String get notificationsUnreadPrefix => 'Pemberitahuan belum dibaca';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pemberitahuan belum dibaca',
      one: '1 pemberitahuan belum dibaca',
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
    return 'Lakaran kecil video untuk $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Lakaran kecil video';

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
  String get feedFailedToLoadVideos => 'Gagal memuatkan video';

  @override
  String get feedRetry => 'Cuba Semula';

  @override
  String get feedNoFollowedUsers =>
      'Tiada pengguna yang diikuti.\nIkut seseorang untuk melihat video mereka di sini.';

  @override
  String get feedModeForYou => 'Untuk Anda';

  @override
  String get feedModeNew => 'Baharu';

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
    return 'Mod suapan: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Pengarang video: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Avatar pengarang';

  @override
  String get userAvatarLabel => 'Avatar pengguna';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Avatar $name';
  }

  @override
  String get feedFilteredTitle => 'Tiada lagi video untuk dipaparkan';

  @override
  String get feedHiddenCamera =>
      'Anda hanya melihat video yang kami sahkan dirakam dengan kamera. Kami tak dapat mengesahkannya untuk video ini.';

  @override
  String get feedHiddenHost =>
      'Anda hanya melihat video yang dihoskan oleh Divine. Video ini dihoskan di tempat lain.';

  @override
  String get feedHiddenShape =>
      'Anda hanya melihat video berbentuk segi empat sama. Bentuk video ini berbeza.';

  @override
  String get feedHiddenLabels =>
      'Penapis kandungan dan keselamatan menyembunyikan video di sini.';

  @override
  String get feedHiddenBlocked =>
      'Tetapan sekatan atau senyap menyembunyikan video di sini.';

  @override
  String get feedHiddenUnavailable =>
      'Video ini sudah tiada atau tidak dapat dimainkan pada peranti ini. Cuba suapan lain.';

  @override
  String get feedReviewSettings => 'Semak tetapan';

  @override
  String get feedForYouEmpty =>
      'Suapan Untuk Anda kosong.\nTerokai video dan ikut pencipta untuk membentuknya.';

  @override
  String get feedFollowingNothingNew =>
      'Tiada yang baharu daripada orang yang anda ikuti.\nCari lebih ramai pencipta yang anda suka dan ikuti mereka.';

  @override
  String get feedFollowingAllSeen =>
      'Anda sudah melihat semuanya.\nAnda telah menonton semua video daripada orang yang anda ikuti.';

  @override
  String get feedFollowingShowSeen => 'Tonton semula';

  @override
  String get feedLatestEmpty =>
      'Belum ada video baharu.\nSemak semula tidak lama lagi.';

  @override
  String get feedClassicEmpty =>
      'Belum ada Vine klasik.\nSemak semula tidak lama lagi.';

  @override
  String get feedExploreVideos => 'Terokai Video';

  @override
  String get feedLoadingMore => 'Memuatkan lebih banyak video…';

  @override
  String get feedRefreshed => 'Suapan disegarkan';

  @override
  String get uploadUploadingVideo => 'Memuat naik video';

  @override
  String get postPublishConfirmationTitle => 'Diterbitkan ke profil anda';

  @override
  String get postPublishConfirmationView => 'Lihat';

  @override
  String get postPublishConfirmationShare => 'Kongsi';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Lakaran kecil video yang baru anda terbitkan';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Hantar loop ini ke $platforms juga?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Siar sekali, muncul juga di $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Sedang ke $platforms secara automatik.';
  }

  @override
  String get userSearchNoResults => 'Tiada pengguna ditemui';

  @override
  String get userPickerFilterByNameHint => 'Tapis mengikut nama...';

  @override
  String get userPickerSearchByNameHint => 'Cari mengikut nama...';

  @override
  String get userPickerClearSearchSemantics => 'Kosongkan carian';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name sudah ditambah';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Pilih $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Alih keluar $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Kumpulan anda ada di luar sana';

  @override
  String get userPickerEmptyFollowListBody =>
      'Ikut orang yang sekepala dengan anda. Apabila mereka mengikuti anda semula, anda boleh kolab.';

  @override
  String get userPickerGoBack => 'Kembali';

  @override
  String get userPickerTypeNameToSearch => 'Taip nama untuk mencari';

  @override
  String get userPickerUnavailable =>
      'Carian pengguna tidak tersedia. Sila cuba lagi nanti.';

  @override
  String get userPickerSearchFailedTryAgain => 'Carian gagal. Sila cuba lagi.';

  @override
  String get forgotPasswordTitle => 'Tetapkan Semula Kata Laluan';

  @override
  String get forgotPasswordDescription =>
      'Masukkan alamat e-mel anda dan kami akan menghantar pautan untuk menetapkan semula kata laluan anda.';

  @override
  String get forgotPasswordEmailLabel => 'Alamat E-mel';

  @override
  String get forgotPasswordCancel => 'Batal';

  @override
  String get forgotPasswordSendLink => 'E-mel Pautan Tetapan Semula';

  @override
  String get ageVerificationContentWarning => 'Amaran Kandungan';

  @override
  String get ageVerificationTitle => 'Pengesahan Umur';

  @override
  String get ageVerificationAdultDescription =>
      'Kandungan ini telah ditandakan sebagai berpotensi mengandungi bahan dewasa. Anda mestilah berumur 18 tahun ke atas untuk melihatnya.';

  @override
  String get ageVerificationCreationDescription =>
      'Untuk menggunakan kamera dan mencipta kandungan, anda mestilah berumur sekurang-kurangnya 16 tahun.';

  @override
  String get ageVerificationAdultQuestion =>
      'Adakah anda berumur 18 tahun ke atas?';

  @override
  String get ageVerificationCreationQuestion =>
      'Adakah anda berumur 16 tahun ke atas?';

  @override
  String get ageVerificationNo => 'Tidak';

  @override
  String get ageVerificationYes => 'Ya';

  @override
  String get navHome => 'Utama';

  @override
  String get navExplore => 'Terokai';

  @override
  String get navInbox => 'Peti Masuk';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'melaporkan pepijat';

  @override
  String get navMyProfile => 'Profil Saya';

  @override
  String get navNotifications => 'Pemberitahuan';

  @override
  String get navOpenCamera => 'Buka kamera';

  @override
  String get navExploreClassics => 'Klasik';

  @override
  String get navExploreTrending => 'Sedang Hangat';

  @override
  String get navExploreForYou => 'Untuk Anda';

  @override
  String get navExploreLists => 'Senarai';

  @override
  String get routeErrorTitle => 'Ralat';

  @override
  String get routeInvalidHashtag => 'Hashtag tidak sah';

  @override
  String get routeInvalidConversationId => 'ID perbualan tidak sah';

  @override
  String get routeInvalidRequestId => 'ID permintaan tidak sah';

  @override
  String get routeInvalidListId => 'ID senarai tidak sah';

  @override
  String get routeInvalidUserId => 'ID pengguna tidak sah';

  @override
  String get routeInvalidVideoId => 'ID video tidak sah';

  @override
  String get routeInvalidSoundId => 'ID bunyi tidak sah';

  @override
  String get routeInvalidQuestion => 'Pautan soalan tidak sah';

  @override
  String get routeInvalidCategory => 'Kategori tidak sah';

  @override
  String get routeNoVideosToDisplay => 'Tiada video untuk dipaparkan';

  @override
  String get routeGoHome => 'Ke laman utama';

  @override
  String get routeInvalidProfileId => 'ID profil tidak sah';

  @override
  String get routeUnknownPath => 'Halaman itu tiada dalam apl.';

  @override
  String get routeDefaultListName => 'Senarai';

  @override
  String get supportTitle => 'Pusat Sokongan';

  @override
  String get supportContactSupport => 'Hubungi Sokongan';

  @override
  String get supportAppealEmailSubject => 'Rayuan akaun';

  @override
  String get supportAppealEmailBody =>
      'Sila semak semula keputusan tentang akaun saya.\n\nNama pengguna saya (pilihan)\n\nApa yang berlaku';

  @override
  String get supportContactSupportSubtitle =>
      'Mulakan perbualan atau lihat mesej lalu';

  @override
  String get supportReportBug => 'Laporkan Pepijat';

  @override
  String get supportReportBugSubtitle => 'Isu teknikal dengan apl';

  @override
  String get supportRequestFeature => 'Minta Ciri Baharu';

  @override
  String get supportRequestFeatureSubtitle =>
      'Cadangkan penambahbaikan atau ciri baharu';

  @override
  String get supportSaveLogs => 'Simpan Log';

  @override
  String get supportSaveLogsSubtitle =>
      'Eksport log ke fail untuk penghantaran manual';

  @override
  String get supportClearLogs => 'Kosongkan log';

  @override
  String get supportClearLogsSubtitle =>
      'Padam log yang dirakam dan mula semula';

  @override
  String get supportClearLogsConfirmTitle => 'Kosongkan log yang dirakam?';

  @override
  String get supportClearLogsConfirmButton => 'Kosongkan';

  @override
  String get supportLogsCleared => 'Log dikosongkan';

  @override
  String get supportFaq => 'Soalan Lazim';

  @override
  String get supportFaqSubtitle => 'Soalan & jawapan lazim';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Membantu ibu bapa dan remaja membina tabiat sihat dalam talian';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Cara kami mengendalikan akaun mengikut umur';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Ketahui tentang pengesahan dan kesahihan';

  @override
  String get supportLoginRequired => 'Log masuk untuk menghubungi sokongan';

  @override
  String get supportExportingLogs => 'Mengeksport log...';

  @override
  String get supportExportLogsFailed => 'Gagal mengeksport log';

  @override
  String get supportNoLogsToExport =>
      'Belum ada log — log bermula semula setiap kali aplikasi dibuka. Ulang langkah yang mencetuskan masalah, kemudian kembali tanpa memulakan semula aplikasi.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Log telah diserahkan. Semak aplikasi tempat anda berkongsinya.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Log disimpan ke $path';
  }

  @override
  String get supportRevealLogsAction => 'Tunjuk dalam folder';

  @override
  String get supportCouldNotOpenMessages =>
      'Tidak dapat membuka mesej sokongan';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Tidak dapat membuka $pageName';
  }

  @override
  String get reportWhyReporting => 'Mengapa anda melaporkan kandungan ini?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine akan mengambil tindakan terhadap laporan kandungan dalam masa 24 jam dengan mengalih keluar kandungan itu dan mengeluarkan pengguna yang menyediakan kandungan yang melanggar.';

  @override
  String get reportPrivateNotice =>
      'Laporan ini dihantar secara peribadi kepada pasukan pemantauan Divine. Laporan ini tidak disiarkan kepada umum.';

  @override
  String get reportIncludeMessageTitle => 'Sertakan mesej ini';

  @override
  String get reportIncludeMessageDescription =>
      'Pasukan pemantauan Divine akan melihatnya. Mesej ini kekal peribadi dan tidak disiarkan kepada umum.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Mesej ini terlalu panjang untuk disertakan. Nyahtanda “$optionTitle” dan cuba lagi.';
  }

  @override
  String get reportDetailsTooLong =>
      'Butiran anda terlalu panjang untuk dihantar. Pendekkan dan cuba lagi.';

  @override
  String get reportBlockUser => 'Sekat pengguna ini';

  @override
  String get reportCancel => 'Batal';

  @override
  String get reportSubmit => 'Laporkan';

  @override
  String get reportSelectReason =>
      'Sila pilih sebab untuk melaporkan kandungan ini';

  @override
  String get reportOtherRequiresDetails =>
      'Sila terangkan isu itu apabila memilih Lain-lain';

  @override
  String get reportDetailsRequired => 'Sila terangkan isu itu';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Teks sahaja — foto dan GIF tidak boleh dilampirkan di sini.';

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
  String get reportReasonSpam => 'Spam atau Kandungan Tidak Diingini';

  @override
  String get reportReasonSpamSubtitle =>
      'Kandungan tidak diingini atau berulang';

  @override
  String get reportReasonImpersonation => 'Penyamaran identiti';

  @override
  String get reportReasonImpersonationSubtitle =>
      'Berpura-pura menjadi orang lain';

  @override
  String get reportReasonHarassment => 'Gangguan, Buli atau Ancaman';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Balasan atau sebutan yang memudaratkan dan tidak diingini';

  @override
  String get reportReasonViolence => 'Kandungan Ganas atau Ekstremis';

  @override
  String get reportReasonViolenceSubtitle =>
      'Kandungan ganas, ekstremis atau memudaratkan';

  @override
  String get reportReasonSexualContent => 'Kandungan Seksual atau Dewasa';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Kebogelan, lucah atau kandungan eksplisit';

  @override
  String get reportReasonCopyright => 'Pelanggaran Hak Cipta';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Penggunaan harta intelek tanpa kebenaran';

  @override
  String get reportReasonFalseInfo => 'Maklumat Palsu';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Dakwaan yang mengelirukan atau palsu';

  @override
  String get reportReasonChildSafety => 'Pelanggaran Keselamatan Kanak-kanak';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Kebimbangan umum tentang keselamatan kanak-kanak';

  @override
  String get reportReasonCsam => 'Penderaan Seksual Kanak-kanak';

  @override
  String get reportReasonCsamSubtitle =>
      'Kandungan yang memaparkan penderaan seksual kanak-kanak';

  @override
  String get reportReasonUnderageUser => 'Pengguna Kelihatan Bawah 16 Tahun';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Pemegang akaun kelihatan bawah umur';

  @override
  String get reportReasonAiGenerated => 'Kandungan Dijana AI';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Kandungan yang disyaki dijana AI';

  @override
  String get reportReasonOther => 'Pelanggaran Dasar Lain';

  @override
  String get reportReasonOtherSubtitle =>
      'Pelanggaran yang tidak disenaraikan di atas';

  @override
  String get reportFailed => 'Gagal melaporkan kandungan. Sila cuba lagi.';

  @override
  String get reportReceivedTitle => 'Laporan disimpan';

  @override
  String get reportReceivedThankYou =>
      'Terima kasih kerana membantu memastikan Divine selamat.';

  @override
  String get reportReceivedReviewNotice =>
      'Kami akan menghantarnya secara automatik apabila kamu disambungkan ke internet. Pasukan kami akan menyemak laporan anda dan mengambil tindakan yang sewajarnya. Anda mungkin menerima kemas kini melalui mesej langsung.';

  @override
  String get reportContactModeration =>
      'Hantar mesej kepada pasukan kesederhanaan';

  @override
  String get reportLearnMoreAt => 'Ketahui lebih lanjut di';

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
  String get listDone => 'Siap';

  @override
  String get listErrorLoading => 'Ralat memuatkan senarai';

  @override
  String get listCreateNewList => 'Cipta Senarai Baharu';

  @override
  String get listTypeSheetTitle => 'Senarai baharu';

  @override
  String get listTypeVideoList => 'Senarai video';

  @override
  String get listTypePeopleList => 'Senarai orang';

  @override
  String get listNewPeopleList => 'Senarai orang baharu';

  @override
  String get listNameLabel => 'Nama Senarai';

  @override
  String get listDescriptionLabel => 'Keterangan (pilihan)';

  @override
  String get listPrivateListSubtitle =>
      'Video kekal peribadi. Nama, keterangan, tag dan kulit kekal kelihatan.';

  @override
  String get listVisibilityPublic => 'Awam';

  @override
  String get listVisibilityPrivate => 'Peribadi';

  @override
  String get profileListsEmpty =>
      'Belum ada senarai. Buat satu untuk loop yang anda mahu simpan bersama.';

  @override
  String get seriesCoverLabel => 'Kulit';

  @override
  String get seriesCoverPickerTitle => 'Pilih kulit';

  @override
  String get seriesEditInfoAction => 'Edit maklumat siri';

  @override
  String get seriesNameLabel => 'Nama Siri';

  @override
  String get seriesMakePublicSubtitle => 'Benarkan orang lain melihat siri ini';

  @override
  String get seriesSaveVideoAction => 'Simpan sebagai satu video';

  @override
  String get seriesSaveVideoBody =>
      'Semua episod anda berturut-turut, dalam satu video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Hanya $available daripada $total episod tersedia sekarang. Yang lain tidak akan ada dalam video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Memuat turun episod: $done daripada $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Menggabungkan episod anda';

  @override
  String get seriesSaveVideoKeepOpen =>
      'Biarkan Divine terbuka sehingga selesai.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Tidak dapat memuat turun semua episod. Semak sambungan anda dan cuba lagi.';

  @override
  String get seriesSaveVideoFailed =>
      'Tidak dapat menyimpan siri anda sebagai satu video. Cuba lagi.';

  @override
  String get seriesEditVideoAction => 'Edit sebelum menyimpan';

  @override
  String get seriesEditVideoPreparing => 'Menyediakan episod anda';

  @override
  String get seriesEditVideoFailed =>
      'Tidak dapat membuka siri anda dalam penyunting. Cuba lagi.';

  @override
  String get seriesDeleteAction => 'Padam siri';

  @override
  String get seriesDeleteConfirmTitle => 'Padam siri?';

  @override
  String get seriesDeleteConfirmBody =>
      'Ini mengalih keluar siri daripada relay. Video dalam siri tidak akan dipadam.';

  @override
  String get seriesDeleteFailed => 'Tidak dapat memadam siri';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Kulit yang anda pilih akan dialih keluar apabila anda menyimpan perubahan. Hanya anda boleh melihat senarai episod. Nama, keterangan dan tag kekal kelihatan.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Kulit yang anda pilih akan dialih keluar apabila anda menyimpan perubahan. Senarai episod akan disulitkan supaya hanya anda yang boleh melihatnya. Nama, keterangan dan tag kekal kelihatan, dan salinan yang sudah dikongsi mungkin masih ada.';

  @override
  String get seriesEditTitle => 'Edit siri';

  @override
  String get listEditTitle => 'Edit senarai';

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
  String get listShareButton => 'Kongsi';

  @override
  String get listManageButton => 'Urus';

  @override
  String get peopleListsManagePeopleButton => 'Urus orang';

  @override
  String get listShareFailed => 'Senarai ini tidak dapat dikongsi. Cuba lagi.';

  @override
  String get listSave => 'Simpan';

  @override
  String get listContinue => 'Teruskan';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Senarai ini tidak dapat dikemas kini. Cuba lagi.';

  @override
  String get listMakePrivateTitle => 'Jadikan senarai ini peribadi?';

  @override
  String get listMakePrivateWarning =>
      'Video akan disulitkan supaya hanya anda yang boleh melihatnya. Nama, keterangan, tag dan kulit kekal kelihatan, dan salinan yang sudah dikongsi mungkin masih ada.';

  @override
  String get listMakePublicTitle => 'Jadikan senarai ini awam?';

  @override
  String get listMakePublicWarning =>
      'Sesiapa yang ada pautan boleh melihat senarai ini dan videonya.';

  @override
  String listShareSubject(String name) {
    return '$name di Divine';
  }

  @override
  String get listCreate => 'Cipta';

  @override
  String get listCreateFailed => 'Gagal mencipta senarai';

  @override
  String get keyManagementTitle => 'Kunci Nostr';

  @override
  String get keyManagementWhatAreKeys => 'Apakah kunci Nostr?';

  @override
  String get keyManagementExplanation =>
      'Identiti Nostr anda ialah pasangan kunci kriptografi:\n\n• Kunci awam anda (npub) adalah seperti nama pengguna anda - kongsi dengan bebas\n• Kunci peribadi anda (nsec) adalah seperti kata laluan anda - rahsiakannya!\n\nnsec anda membolehkan anda mengakses akaun anda pada mana-mana apl Nostr.';

  @override
  String get keyManagementImportTitle => 'Import Kunci Sedia Ada';

  @override
  String get keyManagementImportSubtitle =>
      'Sudah mempunyai akaun Nostr? Tampal kunci peribadi anda (nsec) untuk mengaksesnya di sini.';

  @override
  String get keyManagementImportButton => 'Import Kunci';

  @override
  String get keyManagementImportWarning =>
      'Ini akan menggantikan kunci semasa anda!';

  @override
  String get keyManagementBackupTitle => 'Sandar Kunci Anda';

  @override
  String get keyManagementBackupSubtitle =>
      'Simpan kunci peribadi anda (nsec) untuk menggunakan akaun anda dalam apl Nostr lain.';

  @override
  String get keyManagementCopyNsec => 'Salin Kunci Peribadi Saya (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Jangan sesekali kongsi nsec anda dengan sesiapa!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Kunci anda berada pada perkhidmatan log masuk Divine, bukan pada peranti ini. Sahkan kata laluan anda dan kami akan mengambilnya untuk anda.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Kunci anda disimpan oleh perkhidmatan log masuk Divine. Masukkan kata laluan akaun anda dan kami akan mengambilnya.';

  @override
  String get keyManagementKeycastCopyKey => 'Salin kunci';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Peranti anda menyekat penyalinan, jadi kunci anda tidak sampai ke papan klip.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Kata laluan itu tidak sepadan. Cuba lagi.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Terlalu banyak percubaan. Tutup ini dan mula semula.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Terlalu banyak permintaan kunci. Tunggu beberapa minit dan cuba lagi.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Sesi anda telah tamat tempoh. Log masuk semula untuk menyalin kunci anda.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Sahkan alamat e-mel anda sebelum menyalin kunci anda.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine menguruskan kunci akaun ini, jadi ia tidak boleh disalin di sini.';

  @override
  String get keyManagementKeycastNoKey =>
      'Tiada kunci direkodkan untuk akaun ini.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Perkhidmatan log masuk tidak dapat dihubungi. Sila cuba lagi.';

  @override
  String get keyManagementRestrictedTitle => 'Kunci anda diuruskan oleh Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Untuk memastikan akaun anda selamat, sandaran kunci dan pengimportan kunci lain tidak tersedia di sini.';

  @override
  String get keyManagementPasteKey => 'Sila tampal kunci peribadi anda';

  @override
  String get keyManagementInvalidFormat =>
      'Format kunci tidak sah. Mestilah bermula dengan \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Import Kunci Ini?';

  @override
  String get keyManagementConfirmImportBody =>
      'Ini akan menggantikan identiti semasa anda dengan yang diimport.\n\nKunci semasa anda akan hilang kecuali anda telah menyandarnya dahulu.';

  @override
  String get keyManagementImportConfirm => 'Import';

  @override
  String get keyManagementImportSuccess => 'Kunci berjaya diimport!';

  @override
  String get keyManagementImportFailed =>
      'Gagal mengimport kunci. Sila cuba lagi.';

  @override
  String get keyManagementExportSuccess =>
      'Kunci peribadi disalin ke papan klip!\n\nSimpannya di tempat yang selamat.';

  @override
  String get keyManagementExportFailed =>
      'Gagal mengeksport kunci. Sila cuba lagi.';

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
  String get keyManagementYourPublicKeyLabel => 'Kunci awam anda (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Salin kunci awam';

  @override
  String get keyManagementPublicKeyCopied => 'Kunci awam disalin';

  @override
  String get saveOriginalSavedToCameraRoll => 'Disimpan ke Rol Kamera';

  @override
  String get saveOriginalShare => 'Kongsi';

  @override
  String get saveOriginalDone => 'Siap';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Akses Foto Diperlukan';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Untuk menyimpan video, benarkan akses Foto dalam Tetapan.';

  @override
  String get saveOriginalOpenSettings => 'Buka Tetapan';

  @override
  String get saveOriginalNotNow => 'Bukan Sekarang';

  @override
  String get saveOriginalDownloadFailed => 'Muat Turun Gagal';

  @override
  String get saveOriginalDismiss => 'Ketepikan';

  @override
  String get saveOriginalDownloadingVideo => 'Memuat Turun Video';

  @override
  String get saveOriginalSavingToCameraRoll => 'Menyimpan ke Rol Kamera';

  @override
  String get saveOriginalFetchingVideo =>
      'Mengambil video daripada rangkaian...';

  @override
  String get saveOriginalSavingVideo =>
      'Menyimpan video asal ke rol kamera anda...';

  @override
  String get soundTitle => 'Bunyi';

  @override
  String get soundOriginalSound => 'Bunyi asal';

  @override
  String get soundSourceVideo => 'Video sumber';

  @override
  String get soundNoVideosYet => 'Belum ada video';

  @override
  String get soundBeFirstToUse => 'Jadilah yang pertama menggunakan bunyi ini!';

  @override
  String get soundFailedToLoadVideos => 'Gagal memuatkan video';

  @override
  String get soundRetry => 'Cuba Semula';

  @override
  String get soundVideosUnavailable => 'Video tidak tersedia';

  @override
  String get soundCouldNotLoadDetails => 'Tidak dapat memuatkan butiran video';

  @override
  String get soundPreview => 'Pratonton';

  @override
  String get soundStop => 'Berhenti';

  @override
  String get soundUseSound => 'Guna Bunyi';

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
      'Tidak dapat pratonton bunyi - tiada audio tersedia';

  @override
  String get soundPreviewFailed => 'Gagal memainkan pratonton. Sila cuba lagi.';

  @override
  String get soundViewSource => 'Lihat sumber';

  @override
  String get soundCreditEdited => 'disunting';

  @override
  String get soundCloseTooltip => 'Tutup';

  @override
  String get legalTitle => 'Undang-undang';

  @override
  String get legalTermsOfService => 'Terma Perkhidmatan';

  @override
  String get legalTermsOfServiceSubtitle => 'Terma dan syarat penggunaan';

  @override
  String get legalPrivacyPolicy => 'Dasar Privasi';

  @override
  String get legalPrivacyPolicySubtitle =>
      'Bagaimana kami mengendalikan data anda';

  @override
  String get legalSafetyStandards => 'Piawaian Keselamatan';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Garis panduan komuniti dan keselamatan';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Dasar hak cipta dan pemadaman';

  @override
  String get legalOpenSourceLicenses => 'Lesen Sumber Terbuka';

  @override
  String get legalOpenSourceLicensesSubtitle => 'Atribusi pakej pihak ketiga';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Tidak dapat membuka $pageName';
  }

  @override
  String get categoryAction => 'Aksi';

  @override
  String get categoryAdventure => 'Pengembaraan';

  @override
  String get categoryAnimals => 'Haiwan';

  @override
  String get categoryAnimation => 'Animasi';

  @override
  String get categoryArchitecture => 'Seni Bina';

  @override
  String get categoryArt => 'Seni';

  @override
  String get categoryAutomotive => 'Automotif';

  @override
  String get categoryAwardShow => 'Majlis Anugerah';

  @override
  String get categoryAwards => 'Anugerah';

  @override
  String get categoryBaseball => 'Besbol';

  @override
  String get categoryBasketball => 'Bola Keranjang';

  @override
  String get categoryBeauty => 'Kecantikan';

  @override
  String get categoryBeverage => 'Minuman';

  @override
  String get categoryCars => 'Kereta';

  @override
  String get categoryCelebration => 'Sambutan';

  @override
  String get categoryCelebrities => 'Selebriti';

  @override
  String get categoryCelebrity => 'Selebriti';

  @override
  String get categoryCityscape => 'Pemandangan Bandar';

  @override
  String get categoryComedy => 'Komedi';

  @override
  String get categoryConcert => 'Konsert';

  @override
  String get categoryCooking => 'Masakan';

  @override
  String get categoryCostume => 'Kostum';

  @override
  String get categoryCrafts => 'Kraf';

  @override
  String get categoryCrime => 'Jenayah';

  @override
  String get categoryCulture => 'Budaya';

  @override
  String get categoryDance => 'Tarian';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Drama';

  @override
  String get categoryEducation => 'Pendidikan';

  @override
  String get categoryEmotional => 'Menyentuh';

  @override
  String get categoryEmotions => 'Emosi';

  @override
  String get categoryEntertainment => 'Hiburan';

  @override
  String get categoryEvent => 'Acara';

  @override
  String get categoryFamily => 'Keluarga';

  @override
  String get categoryFans => 'Peminat';

  @override
  String get categoryFantasy => 'Fantasi';

  @override
  String get categoryFashion => 'Gaya';

  @override
  String get categoryFestival => 'Festival';

  @override
  String get categoryFilm => 'Filem';

  @override
  String get categoryFitness => 'Kecergasan';

  @override
  String get categoryFood => 'Makanan';

  @override
  String get categoryFootball => 'Bola Sepak';

  @override
  String get categoryFurniture => 'Perabot';

  @override
  String get categoryGaming => 'Gaming';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Dandanan';

  @override
  String get categoryGuitar => 'Gitar';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Kesihatan';

  @override
  String get categoryHockey => 'Hoki';

  @override
  String get categoryHoliday => 'Percutian';

  @override
  String get categoryHome => 'Rumah';

  @override
  String get categoryHomeImprovement => 'Penambahbaikan Rumah';

  @override
  String get categoryHorror => 'Seram';

  @override
  String get categoryHospital => 'Hospital';

  @override
  String get categoryHumor => 'Jenaka';

  @override
  String get categoryInteriorDesign => 'Reka Bentuk Dalaman';

  @override
  String get categoryInterview => 'Temu Bual';

  @override
  String get categoryKids => 'Kanak-kanak';

  @override
  String get categoryLifestyle => 'Gaya Hidup';

  @override
  String get categoryMagic => 'Magis';

  @override
  String get categoryMakeup => 'Solekan';

  @override
  String get categoryMedical => 'Perubatan';

  @override
  String get categoryMusic => 'Muzik';

  @override
  String get categoryMystery => 'Misteri';

  @override
  String get categoryNature => 'Alam';

  @override
  String get categoryNews => 'Berita';

  @override
  String get categoryOutdoor => 'Aktiviti Luar';

  @override
  String get categoryParty => 'Parti';

  @override
  String get categoryPeople => 'Orang';

  @override
  String get categoryPerformance => 'Persembahan';

  @override
  String get categoryPets => 'Haiwan Peliharaan';

  @override
  String get categoryPolitics => 'Politik';

  @override
  String get categoryPrank => 'Prank';

  @override
  String get categoryPranks => 'Prank';

  @override
  String get categoryRealityShow => 'Rancangan Realiti';

  @override
  String get categoryRelationship => 'Hubungan';

  @override
  String get categoryRelationships => 'Hubungan';

  @override
  String get categoryRomance => 'Percintaan';

  @override
  String get categorySchool => 'Sekolah';

  @override
  String get categoryScienceFiction => 'Fiksyen Sains';

  @override
  String get categorySelfie => 'Swafoto';

  @override
  String get categoryShopping => 'Membeli-belah';

  @override
  String get categorySkateboarding => 'Papan Luncur';

  @override
  String get categorySkincare => 'Penjagaan Kulit';

  @override
  String get categorySoccer => 'Bola Sepak';

  @override
  String get categorySocialGathering => 'Perhimpunan Sosial';

  @override
  String get categorySocialMedia => 'Media Sosial';

  @override
  String get categorySports => 'Sukan';

  @override
  String get categoryTalkShow => 'Rancangan Bual Bicara';

  @override
  String get categoryTech => 'Teknologi';

  @override
  String get categoryTechnology => 'Teknologi';

  @override
  String get categoryTelevision => 'Televisyen';

  @override
  String get categoryToys => 'Mainan';

  @override
  String get categoryTransportation => 'Pengangkutan';

  @override
  String get categoryTravel => 'Pelancongan';

  @override
  String get categoryUrban => 'Bandar';

  @override
  String get categoryViolence => 'Keganasan';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Gusti';

  @override
  String get profileSetupUploadStaged =>
      'Dimuat naik — ketik Simpan untuk menggunakan';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName disekat';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName dinyahsekat';
  }

  @override
  String get inboxRemovedConversation => 'Perbualan dialih keluar';

  @override
  String get inboxRestorePausedTitle =>
      'Sesetengah sembang belum selesai dipulihkan';

  @override
  String get conversationRestorePausedTitle =>
      'Sembang ini belum selesai dipulihkan';

  @override
  String get inboxRestoreRetryAction => 'Cuba Semula';

  @override
  String get inboxRestoringMessages => 'Memulihkan mesej anda…';

  @override
  String get inboxEmptyTitle => 'Belum ada mesej';

  @override
  String get inboxEmptySubtitle => 'Butang + itu tidak menggigit.';

  @override
  String get inboxLoadErrorTitle => 'Mesej tidak dimuatkan';

  @override
  String get inboxLoadErrorSubtitle =>
      'Semak sambungan anda dan cuba sekali lagi.';

  @override
  String get inboxFilterAll => 'Semua';

  @override
  String get inboxFilterUnread => 'Belum dibaca';

  @override
  String get dmBlockedThreadTitle => 'Anda menyekat akaun ini';

  @override
  String get dmBlockedThreadBody =>
      'Mesej kekal di sini supaya anda boleh membacanya atau mengambil tangkap layar. Nyahsekat untuk membalas.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Anda menyekat $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anda menyekat $count orang di sini',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Mesej kekal di sini supaya anda boleh membacanya atau mengambil tangkapan skrin. Nyahsekat melalui profil mereka untuk membalas.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mesej mereka disembunyikan di sini. Mereka masih boleh melihat apa yang anda hantar.',
      one: 'Mesej orang ini disembunyikan di sini. Dia masih boleh melihat apa yang anda hantar.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sembang baharu tanpa mereka',
      one: 'Sembang baharu tanpa orang ini',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Mesej tersembunyi';

  @override
  String get dmHiddenMessageShowAction => 'Tunjuk';

  @override
  String get dmUnresolvedThreadTitle => 'Tidak dapat memuatkan perbualan ini';

  @override
  String get dmUnresolvedThreadBody =>
      'Kembali dan buka semula. Anda boleh membalas sebaik sahaja ia dimuatkan.';

  @override
  String get inboxFilterBlocked => 'Disekat';

  @override
  String get inboxBlockedEmptyTitle => 'Tiada sembang disekat';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Akaun yang anda sekat akan muncul di sini.';

  @override
  String get inboxBlockedNoMessages => 'Tiada mesej';

  @override
  String get inboxUnreadEmptyTitle => 'Anda sudah baca semuanya';

  @override
  String get inboxUnreadEmptySubtitle => 'Tiada mesej belum dibaca sekarang.';

  @override
  String get inboxSearchHint => 'Cari mesej';

  @override
  String get inboxSupportRowTitle => 'Pemantauan Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Pepijat, kesederhanaan, hal akaun — kami mendengar.';

  @override
  String get inboxSearchEmptyTitle => 'Tiada padanan';

  @override
  String get inboxSearchEmptySubtitle => 'Cuba nama atau perkataan lain.';

  @override
  String inboxActionReport(String displayName) {
    return 'Laporkan $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Sekat $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Nyahsekat $displayName';
  }

  @override
  String get inboxActionRemove => 'Alih keluar perbualan';

  @override
  String get inboxRemoveConfirmTitle => 'Alih keluar perbualan?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Ini mengalih keluar perbualan anda dengan $displayName daripada peti masuk anda. Jika dia menghantar mesej lagi, perbualan baharu akan bermula.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Alih Keluar';

  @override
  String get inboxCollabInviteCardTitle => 'Jemputan kolaborator';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video tanpa tajuk';

  @override
  String get clickableTextViewVideoLink => 'Lihat video';

  @override
  String get messageExternalLinkDialogTitle => 'Buka pautan luaran?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Pautan ini menuju ke tapak luaran dan mungkin tidak selamat:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Buka';

  @override
  String get inboxCollabInviteCoPostButton => 'Siar bersama';

  @override
  String get inboxCollabInviteNotMineButton => 'Bukan milik saya';

  @override
  String get inboxCollabInvitePreviewTitle => 'Jemputan siar bersama';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Jemputan siar bersama daripada $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Menyiar bersama menambah video ini ke garis masa anda sebagai kolaborasi.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Diterima';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Diabaikan';

  @override
  String get inboxCollabInviteAcceptError => 'Tidak dapat menerima. Cuba lagi.';

  @override
  String get inboxCollabInviteSentStatus => 'Jemputan dihantar';

  @override
  String get inboxSharedVideoPreview => 'Berkongsi video';

  @override
  String get inboxFileMessageFile => 'Fail';

  @override
  String get inboxFileMessagePhoto => 'Foto';

  @override
  String get inboxFileMessageUnopenable => 'Divine belum dapat membuka ini.';

  @override
  String get inboxFilePreviewFile => 'Menghantar fail';

  @override
  String get inboxFilePreviewPhoto => 'Menghantar foto';

  @override
  String get inboxFilePreviewVideo => 'Menghantar video';

  @override
  String get inboxFilePreviewAudio => 'Menghantar mesej audio';

  @override
  String get inboxVoiceMessageLabel => 'Mesej suara';

  @override
  String get inboxVoiceMessagePlay => 'Mainkan mesej suara';

  @override
  String get inboxVoiceMessagePause => 'Jeda mesej suara';

  @override
  String get inboxVoiceMessageLoading => 'Memuatkan mesej suara';

  @override
  String get inboxVoiceMessagePosition => 'Kedudukan dalam mesej suara';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position daripada $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Mesej suara ini tidak dapat dimuatkan. Ketik main untuk cuba semula.';

  @override
  String get inboxVoiceMessageGone => 'Mesej suara ini tidak lagi tersedia.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Mesej suara ini tidak boleh dimainkan di sini.';

  @override
  String get inboxConversationCollabInvitePreview => 'Jemputan kolaborator';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Anda dijemput untuk berkolaborasi pada $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Anda dijemput untuk berkolaborasi pada video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jemputan kolaborator tidak dihantar.',
      one: '1 jemputan kolaborator tidak dihantar.',
    );
    return 'Video disiarkan, tetapi $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Kami tidak dapat mengenal pasti dengan siapa perbualan ini. Buka semula dari peti masuk anda.';

  @override
  String get dmSendBlockedMessage =>
      'Anda hanya boleh menghantar mesej kepada akaun rasmi Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Tiada sesiapa membaca perbualan ini. Hantar mesej kepada Divine Moderation sebaliknya.';

  @override
  String get dmDeleteRefusedMessage => 'Tidak dapat memadam untuk semua orang.';

  @override
  String get dmDeleteRefusedDetails =>
      'Sesetengah orang mungkin masih dapat melihat mesej ini.';

  @override
  String get dmRetiredThreadClosedTitle => 'Perbualan ini telah ditutup.';

  @override
  String get dmFormerModerationAccountName => 'Akaun pemantauan terdahulu';

  @override
  String get dmNoteToSelfName => 'Saya';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Notis Divine Moderation ini tidak boleh dialih keluar.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Kami telah memindahkan Divine Moderation ke akaun baharu. Akaun ini tidak dibaca lagi.';

  @override
  String get dmRetiredThreadOpenSupport =>
      'Hantar mesej kepada Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Mesej tidak dapat dihantar';

  @override
  String get dmResendFailedMessage => 'Masih tidak dapat dihantar';

  @override
  String get dmSendFailedSubtitle =>
      'Hantar semula sekarang, atau berhenti mencuba.';

  @override
  String get dmSendFailedRetry => 'Cuba Semula';

  @override
  String get dmSendPartialMessage =>
      'Dihantar, tetapi tidak disegerakkan ke peranti anda yang lain';

  @override
  String get dmConversationLoadError => 'Tidak dapat memuatkan mesej';

  @override
  String get dmConversationTyping => 'Sedang menaip…';

  @override
  String get dmMessageInputHint => 'Katakan sesuatu…';

  @override
  String get dmMessageBubbleSentHint => 'Mesej dihantar';

  @override
  String get dmMessageBubbleReceivedHint => 'Mesej diterima';

  @override
  String get dmMessageBubbleLongPressHint => 'Tindakan mesej';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Hantar semula atau padam mesej ini';

  @override
  String get dmMessageActionCopyText => 'Salin teks';

  @override
  String get dmMessageActionCopyVideoUrl => 'Salin URL video';

  @override
  String get dmMessageActionDeleteForEveryone => 'Padam untuk semua orang';

  @override
  String get dmMessageActionReport => 'Laporkan';

  @override
  String get dmMessageActionRetrySend => 'Hantar semula';

  @override
  String get dmMessageActionCancelSend => 'Berhenti mencuba';

  @override
  String get dmReactionAddCustomA11yLabel =>
      'Tambah tindak balas emoji tersuai';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Mesej $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Balas kepada diri sendiri…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Balas kepada reel ini';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Menjawab soalan anda: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Anda menjawab: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Jawab dengan video';

  @override
  String get dmReelReplyViewChat => 'Lihat sembang';

  @override
  String get dmReelReplySentAnnouncement => 'Balasan dihantar';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Bertindak balas $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Tidak dapat menghantar';

  @override
  String get dmReelReplyUnverified => 'Tidak dapat mengesahkan penghantaran';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Tindak balas anda: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name bertindak balas dengan $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Menghantar tindak balas: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Tindak balas $emoji anda tidak dapat dihantar. Ketik dua kali untuk cuba semula';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Mencuba semula tindak balas';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Selesaikan pengalihan keluar reaksi terdahulu sebelum menambah reaksi lain.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Tindak balas';

  @override
  String get dmReactionsViewA11yLabel => 'Lihat siapa yang bertindak balas';

  @override
  String get dmReactionRemoveAction => 'Alih Keluar';

  @override
  String get dmReactionRetryAction => 'Cuba Semula';

  @override
  String get dmFormatBold => 'Tebal';

  @override
  String get dmFormatItalic => 'Condong';

  @override
  String get dmFormatStrikethrough => 'Garis lorek';

  @override
  String get dmFormatCode => 'Kod';

  @override
  String get dmStatusFailed => 'Gagal menghantar';

  @override
  String get dmStatusNotSentToEveryone => 'Tidak dihantar kepada semua orang';

  @override
  String get dmStatusNotSent => 'Tidak dihantar';

  @override
  String get inboxConversationActionsSheetLabel => 'Tindakan perbualan';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Perbualan $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Belum dibaca, perbualan $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Tunjuk tindakan perbualan';

  @override
  String get exploreSearchHint => 'Cari...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count video';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Gagal mengemas kini langganan. Sila cuba lagi.';

  @override
  String get curatedListEmptyTitle => 'Tiada video dalam senarai ini';

  @override
  String get curatedListEmptySubtitle => 'Tambah beberapa video untuk bermula';

  @override
  String get curatedListLoadingVideos => 'Memuatkan video...';

  @override
  String get curatedListFailedToLoad => 'Gagal memuatkan senarai';

  @override
  String get curatedListVideoNotAvailable => 'Video tidak tersedia';

  @override
  String get curatedListActionsTooltip => 'Tindakan senarai';

  @override
  String get curatedListDeleteConfirmTitle => 'Padam senarai?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Ini mengalih keluar senarai daripada relay. Video dalam senarai tidak akan dipadam.';

  @override
  String get curatedListDeletedSnack => 'Senarai dipadam';

  @override
  String get curatedListDeleteFailed => 'Tidak dapat memadam senarai';

  @override
  String get peopleListsActionsTooltip => 'Tindakan senarai';

  @override
  String get listDeleteAction => 'Padam senarai';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Padam senarai?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Ini mengalih keluar senarai untuk semua orang. Orang di dalamnya tidak akan dinyahikut.';

  @override
  String get peopleListsDeleteFailed => 'Tidak dapat memadam senarai';

  @override
  String get commonRetry => 'Cuba Semula';

  @override
  String get commonSomethingWentWrong => 'Sesuatu telah berlaku';

  @override
  String get commonDelete => 'Padam';

  @override
  String get commonCancel => 'Batal';

  @override
  String get commonBack => 'Kembali';

  @override
  String get commonReload => 'Muat semula';

  @override
  String get commonClose => 'Tutup';

  @override
  String get commonNotNow => 'Bukan Sekarang';

  @override
  String get commonLoading => 'Memuatkan';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Tidak dapat mengemas kini muka depan. Cuba lagi.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement =>
      'Muka depan dikemas kini';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Siarkan tanpa kelayakan kandungan?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Kami tidak dapat menambah kelayakan kandungan pada video ini. Jana semula untuk cuba lagi, atau siarkan seadanya.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Kelayakan kandungan memerlukan sambungan internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Perkhidmatan kelayakan kandungan tidak menjawab. Ini bukan masalah sambungan anda.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Jana semula';

  @override
  String get videoMetadataC2paMissingSkip => 'Langkau';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Tiada kelayakan kandungan dalam versi ini';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Versi Divine ini tidak dapat membenamkan kelayakan kandungan dalam video anda. Anda masih boleh menyiarkannya seperti biasa.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Pasang Divine dari Zapstore atau Google Play untuk menambah kelayakan kandungan.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Pasang Divine dari App Store untuk menambah kelayakan kandungan.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Animasi tidak dimuat turun';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Kami tidak dapat memuat turun animasi untuk $names. Cuba lagi, atau teruskan dengan versi statik.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Guna versi statik';

  @override
  String get videoMetadataLooksMissingTitle => 'Kesan tidak dimuat turun';

  @override
  String get videoMetadataLooksMissingBody =>
      'Kami tidak dapat memuat turun satu kesan dalam video ini. Cuba lagi, atau teruskan tanpanya.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Teruskan tanpa kesan';

  @override
  String get videoMetadataGenerationFailed => 'Penjanaan gagal';

  @override
  String get videoMetadataTags => 'Tag';

  @override
  String get videoMetadataExpiration => 'Tamat tempoh';

  @override
  String get videoMetadataExpirationNotExpire => 'Tidak tamat tempoh';

  @override
  String get videoMetadataExpirationOneDay => '1 hari';

  @override
  String get videoMetadataExpirationOneWeek => '1 minggu';

  @override
  String get videoMetadataExpirationOneMonth => '1 bulan';

  @override
  String get videoMetadataExpirationOneYear => '1 tahun';

  @override
  String get videoMetadataExpirationOneDecade => '1 dekad';

  @override
  String get videoMetadataContentWarnings => 'Amaran Kandungan';

  @override
  String get videoEditorStickers => 'Pelekat';

  @override
  String get trendingTitle => 'Sedang Hangat';

  @override
  String get libraryDeleteConfirm => 'Padam';

  @override
  String get libraryWebUnavailableHeadline =>
      'Pustaka tersedia dalam apl mudah alih';

  @override
  String get libraryWebUnavailableDescription =>
      'Draf dan klip disimpan pada peranti anda, jadi buka Divine pada telefon anda untuk mengurusnya.';

  @override
  String get librarySeriesGuideTitle => 'Cara siri berfungsi';

  @override
  String get librarySeriesIntro =>
      'Siri ialah koleksi video anda yang boleh ditonton oleh orang lain mengikut urutan.';

  @override
  String get librarySeriesVisibility =>
      'Nama dan penerangan siri anda boleh dilihat oleh semua orang walaupun sebelum anda menambah episod pertama.';

  @override
  String get librarySeriesAddHelp =>
      'Pilih video yang telah anda siarkan mengikut susunan yang anda mahu video itu dimainkan. Jika anda mengalihkan video ke siri lain, video itu akan dikeluarkan daripada siri asal.';

  @override
  String get librarySeriesPostHelp =>
      'Pilih siri dalam “Butiran siaran”. Draf hanya menjadi episod apabila anda menyiarkannya.';

  @override
  String get librarySeriesManageHelp =>
      'Ketik siri untuk mengedit butirannya. Jika anda mengeluarkan episod daripada siri, video itu kekal pada profil anda.';

  @override
  String get librarySeriesOrderHelp =>
      'Seret enam titik di sebelah episod untuk mengalihkannya, kemudian ketik tanda semak untuk menyimpan perubahan. Video pertama ialah episod 1.';

  @override
  String get librarySeriesSignIn =>
      'Log masuk untuk mencipta dan mengurus siri.';

  @override
  String get librarySeriesEdit => 'Edit siri';

  @override
  String get libraryNoDraftsForSeries => 'Tiada draf yang boleh ditambah';

  @override
  String get librarySeriesAddDrafts => 'Tambah draf';

  @override
  String get libraryTabDrafts => 'Draf';

  @override
  String get libraryTabClips => 'Klip';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Daripada orang lain';

  @override
  String get libraryScheduledSectionTitle => 'Dijadualkan';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Disiarkan $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Menunggu pelayan';

  @override
  String get libraryScheduledBadgeFailed => 'Tidak disiarkan';

  @override
  String get libraryScheduledBadgeUploading => 'Memuat naik';

  @override
  String get libraryScheduledRemoteTitle => 'Dijadualkan pada peranti lain';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Tindakan lain untuk $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Tukar masa';

  @override
  String get libraryScheduledActionPublishNow => 'Siarkan sekarang';

  @override
  String get libraryScheduledActionRetry => 'Cuba lagi';

  @override
  String get libraryScheduledActionCancel => 'Batalkan siaran';

  @override
  String get libraryScheduledCancelTitle => 'Batalkan siaran ini?';

  @override
  String get libraryScheduledCancelMessage =>
      'Ia kembali ke draf anda. Tiada apa-apa yang disiarkan.';

  @override
  String get libraryScheduledCancelConfirm => 'Ya, batalkan';

  @override
  String get libraryScheduledCancelKeep => 'Simpan dahulu';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Dibatalkan. Ia kembali dalam draf anda.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Dialihkan ke masa baharu.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Telah disiarkan.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Mencuba lagi.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Terlambat — yang itu sudah disiarkan.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Tidak dapat menghubungi relay. Cuba lagi sebentar.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Tidak menjadi. Cuba lagi.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Padam klip dipilih';

  @override
  String get libraryCloseSemanticLabel => 'Tutup pustaka';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Berhenti memilih klip';

  @override
  String get librarySelectClipsSemanticLabel => 'Pilih klip';

  @override
  String get libraryGridSizeLabel => 'Saiz grid';

  @override
  String get libraryDisplayOptionsLabel => 'Susunan & saiz grid';

  @override
  String get libraryMoreActionsSemanticLabel => 'Lagi tindakan pustaka';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lajur',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Pilih';

  @override
  String get librarySortNewestCreation => 'Ciptaan Terbaharu';

  @override
  String get librarySortOldestCreation => 'Ciptaan Terlama';

  @override
  String get librarySortLongestClip => 'Klip Terpanjang';

  @override
  String get librarySortShortestClip => 'Klip Terpendek';

  @override
  String get librarySortSquareFirst => 'Segi Empat Dahulu';

  @override
  String get librarySortVerticalFirst => 'Menegak Dahulu';

  @override
  String get libraryDeleteClipsWarning =>
      'Tindakan ini tidak boleh dibatalkan.';

  @override
  String get libraryPreparingVideo => 'Menyediakan video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Cipta Video ($count)';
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
    return '$successCount disimpan, $failureCount gagal';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Tidak dapat menyimpan ke $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Kebenaran $destination ditolak';
  }

  @override
  String get libraryGalleryImportLabel => 'Tambah klip daripada galeri anda';

  @override
  String get libraryGalleryImportExplainerTitle => 'Bawa balik klip anda';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Anda hanya boleh membawa balik klip yang anda rakam dengan kamera Divine. Kami sahkan setiap klip dengan C2PA dahulu, supaya tiada yang lain masuk ke klip anda.';

  @override
  String get libraryGalleryImportExplainerButton => 'Pilih klip';

  @override
  String get libraryGalleryImportTitle => 'Tambah daripada galeri';

  @override
  String get libraryGalleryImportItemWaiting => 'Menunggu…';

  @override
  String get libraryGalleryImportItemChecking => 'Menyemak…';

  @override
  String get libraryGalleryImportItemAdded => 'Ditambah ke klip anda';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Sudah ada dalam klip anda';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Tidak dapat mengesahkan klip ini dirakam dengan Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Tidak dapat disemak sekarang. Cuba lagi nanti.';

  @override
  String get libraryGalleryImportDone => 'Selesai';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Simpan klip yang dipilih ke galeri anda';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count klip disimpan tanpa buktinya, jadi ia tidak boleh kembali ke klip anda.',
      one: '1 klip disimpan tanpa buktinya, jadi ia tidak boleh kembali ke klip anda.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Butiran';

  @override
  String get libraryGallerySaveWarningTitle => 'Disimpan tanpa bukti';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Hanya klip yang ada bukti dirakam dengan Divine boleh kembali dari galeri anda. Salinan klip-klip ini disimpan tanpa bukti itu.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Buktinya tidak dapat ditambah sekarang, mungkin kerana anda di luar talian. Cuba lagi untuk menyimpan salinan yang ada buktinya.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Klip stop-motion dibuat daripada foto, dan foto tidak boleh membawa bukti.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Versi Divine ini tidak dapat menambah bukti pada klip.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Klip ini tiada bukti, dan Divine tidak dapat menambahnya kemudian.';

  @override
  String get libraryGallerySaveWarningSavedWithProof =>
      'Disimpan dengan buktinya';

  @override
  String get libraryGallerySaveSigning => 'Menambah bukti pada klip anda…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Menyimpan klip $current daripada $total…',
      one: 'Menyimpan klip anda…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dipadam',
      one: '1 klip dipadam',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Buat Asal';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Dipadam automatik dalam $daysLeft hari',
      one: 'Dipadam automatik esok',
      zero: 'Dipadam automatik hari ini',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Tidak dapat memuatkan draf';

  @override
  String get libraryCouldNotLoadClips => 'Tidak dapat memuatkan klip';

  @override
  String get libraryOpenErrorDescription =>
      'Sesuatu telah berlaku semasa membuka pustaka anda. Anda boleh cuba lagi.';

  @override
  String get libraryNoDraftsYetTitle => 'Belum Ada Draf';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Video yang anda simpan sebagai draf akan muncul di sini';

  @override
  String get libraryNoSavedClipsTitle => 'Belum ada klip yang disimpan';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Klip orang lain yang anda simpan akan muncul di sini.';

  @override
  String get libraryNoClipsYetTitle => 'Belum Ada Klip';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Klip video yang anda rakam akan muncul di sini';

  @override
  String get libraryDraftDeletedSnackbar => 'Draf dipadam';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Gagal memadam draf';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Draf diduplikasi';

  @override
  String get libraryDraftDuplicateFailedSnackbar => 'Gagal menduplikasi draf';

  @override
  String get libraryDraftInProgressBadge => 'Sedang berjalan';

  @override
  String get libraryDraftActionPost => 'Siarkan';

  @override
  String get libraryDraftActionEdit => 'Sunting';

  @override
  String get libraryDraftActionDuplicate => 'Duplikasi';

  @override
  String get libraryDraftActionConvertToClip => 'Tukar kepada klip';

  @override
  String get libraryDraftConvertingToClip => 'Menukar kepada klip...';

  @override
  String get libraryDraftConvertedToClipSnackbar => 'Draf ditukar kepada klip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => 'Gagal menukar draf';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Teks dan pelekat pada draf ini tidak dapat disediakan. Buka ia dalam penyunting, kemudian cuba lagi.';

  @override
  String get libraryDraftActionShare => 'Kongsi draf';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Hantar draf yang boleh diedit kepada $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Anda berkongsi klip asal dan sejarah suntingan. Penerima boleh melihat bahagian yang dipotong, menyunting salinannya, menyiarkannya atau menghantarnya semula.';

  @override
  String get libraryDraftShareFailed => 'Draf tidak dapat dihantar.';

  @override
  String get libraryDraftShareTooLarge => 'Draf terlalu besar untuk dihantar.';

  @override
  String get dmSharedDraft => 'Draf yang dikongsi';

  @override
  String get dmOpenDraft => 'Import dan edit';

  @override
  String get dmDraftImportFailed => 'Draf tidak dapat diimport.';

  @override
  String get libraryDraftSent => 'Draf dihantar';

  @override
  String get libraryDraftActionDelete => 'Padam draf';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (salinan $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Padam Draf';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Adakah anda pasti mahu memadam \"$title\"?';
  }

  @override
  String get libraryDeleteClipTitle => 'Padam Klip';

  @override
  String get libraryDeleteClipMessage =>
      'Adakah anda pasti mahu memadam klip ini?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Klip masuk ke tong sampah dahulu, jadi anda masih boleh memulihkannya.';

  @override
  String libraryClipDuration(String seconds) {
    return '${seconds}s';
  }

  @override
  String get libraryRecordVideo => 'Rakam Video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Klip video, $duration saat';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Diarkibkan. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Belum ada dalam galeri anda. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Dalam galeri anda tanpa kelayakan kandungan. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Klip stop-motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Dipilih, nombor $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Tidak dipilih';

  @override
  String get videoClipSemanticHintDisabled => 'Dilumpuhkan';

  @override
  String get videoClipSemanticHintSelect => 'Ketik untuk memilih';

  @override
  String get videoClipSemanticHintDeselect => 'Ketik untuk menyahpilih';

  @override
  String get videoClipSemanticHintPreview => 'Ketik untuk pratonton';

  @override
  String get routerInvalidCreator => 'Pencipta tidak sah';

  @override
  String get routerInvalidHashtagRoute => 'Laluan hashtag tidak sah';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Tidak dapat memuatkan video';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Tiada video dalam kategori ini';

  @override
  String get categoryGallerySortOptionsLabel => 'Pilihan isihan kategori';

  @override
  String get categoryGallerySortHot => 'Hangat';

  @override
  String get categoryGallerySortNew => 'Baharu';

  @override
  String get categoryGallerySortClassic => 'Klasik';

  @override
  String get categoryGallerySortForYou => 'Untuk Anda';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Tidak dapat memuatkan kategori';

  @override
  String get categoriesNoCategoriesAvailable => 'Tiada kategori tersedia';

  @override
  String get notificationsEmptyTitle => 'Belum ada aktiviti';

  @override
  String get notificationsEmptySubtitle =>
      'Apabila orang berinteraksi dengan kandungan anda, anda akan melihatnya di sini';

  @override
  String get appsPermissionsTitle => 'Kebenaran Integrasi';

  @override
  String get appsPermissionsRevoke => 'Batalkan';

  @override
  String get appsPermissionsEmptyTitle => 'Tiada kebenaran integrasi disimpan';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Integrasi yang diluluskan akan muncul di sini selepas anda mengingati kelulusan akses.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName mahukan kelulusan anda';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Apl ini meminta akses melalui kotak pasir Divine yang telah disemak.';

  @override
  String get nostrAppPermissionOrigin => 'Asal';

  @override
  String get nostrAppPermissionMethod => 'Kaedah';

  @override
  String get nostrAppPermissionCapability => 'Keupayaan';

  @override
  String get nostrAppPermissionEventKind => 'Jenis acara';

  @override
  String get nostrAppPermissionAllow => 'Benarkan';

  @override
  String get appsDetailDefaultTitle => 'Apl Bersepadu';

  @override
  String get appsDetailNotFoundTitle => 'Integrasi tidak ditemui';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Integrasi yang diluluskan ini tidak lagi tersedia dalam Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Cara ia berfungsi';

  @override
  String get appsDetailHowItWorksBody =>
      'Ini ialah apl pihak ketiga yang diluluskan dan berjalan dalam Divine. Divine hanya memberikan keupayaan yang telah disemak untuk integrasi ini, dan menyekat navigasi di luar asal yang diluluskan.';

  @override
  String get appsDetailAboutTitle => 'Perihal';

  @override
  String get appsDetailPrimaryOriginTitle => 'Asal utama';

  @override
  String get appsDetailApprovedOriginsTitle => 'Asal yang diluluskan';

  @override
  String get appsDetailCapabilitiesTitle => 'Keupayaan tersedia';

  @override
  String get appsDetailAskBeforeTitle => 'Tanya sebelum';

  @override
  String get appsDetailOpenButton => 'Buka Integrasi';

  @override
  String get appsDetailNoneDeclared => 'Belum diisytiharkan';

  @override
  String get appsDirectoryTitle => 'Apl Bersepadu';

  @override
  String get appsDirectoryIntroTitle => 'Apl pihak ketiga yang diluluskan';

  @override
  String get appsDirectoryIntroBody =>
      'Apl pihak ketiga yang diluluskan dan berjalan dalam Divine';

  @override
  String get appsDirectoryErrorTitle => 'Tidak dapat memuatkan apl bersepadu';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Tarik untuk mencuba integrasi yang diluluskan sekali lagi.';

  @override
  String get appsDirectoryEmptyTitle => 'Belum ada integrasi yang diluluskan';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Apl pihak ketiga yang diluluskan akan muncul di sini apabila Divine menambahnya.';

  @override
  String get appsDirectoryRefresh => 'Muat semula';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Apl Bersepadu berjalan dalam Divine mudah alih';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Integrasi yang diluluskan hanya tersedia pada mudah alih buat masa ini.';

  @override
  String get appsSandboxUnavailableTitle => 'Integrasi tidak tersedia';

  @override
  String get appsSandboxUnavailableBody =>
      'Buka integrasi yang diluluskan daripada tab Apl Bersepadu supaya Divine dapat mengenakan dasar akses yang betul.';

  @override
  String get appsSandboxLoadingTitle => 'Memuatkan integrasi';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Menyemak integrasi yang diluluskan sebelum pelancaran.';

  @override
  String get appsSandboxBlockedTitle => 'Disekat untuk keselamatan';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Integrasi ini cuba meninggalkan asal yang diluluskan.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Pautan ke siaran disalin ke papan klip';

  @override
  String get shareCopiedEventJson => 'JSON acara Nostr disalin ke papan klip';

  @override
  String get shareCopiedEventId => 'ID acara Nostr disalin ke papan klip';

  @override
  String get authHeroTaglineAuthentic => 'Detik tulen.';

  @override
  String get authHeroTaglineHuman => 'Kreativiti manusia.';

  @override
  String get keyImportFailedToImport =>
      'Gagal mengimport kunci atau menyambung bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL bunker tidak sah';

  @override
  String get keyImportInvalidFormat =>
      'Format tidak sah. Guna nsec..., hex, ncryptsec1... atau bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Format nsec tidak sah. Sepatutnya 63 aksara';

  @override
  String get keyImportKeyFieldLabel => 'Kunci peribadi atau URL bunker';

  @override
  String get keyImportKeyRequired =>
      'Sila masukkan kunci peribadi atau URL bunker anda';

  @override
  String get keyImportPasswordRequired =>
      'Sila masukkan kata laluan untuk kunci tersulit ini';

  @override
  String get keyImportSecurityWarningBody =>
      'Jangan sesekali kongsi kunci peribadi anda dengan sesiapa. Kunci ini memberi akses penuh kepada identiti Nostr anda.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Pastikan kunci peribadi anda selamat!';

  @override
  String get keyImportSubtitle =>
      'Import identiti Nostr sedia ada anda menggunakan kunci peribadi atau URL bunker.';

  @override
  String get keyImportTitle => 'Import identiti\nNostr anda';

  @override
  String get commentAuthorYouIndicator => 'Anda';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Lihat profil $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Padam komen';

  @override
  String get commentOptionsEditSemanticLabel => 'Sunting komen';

  @override
  String get commentOptionsFlagContentLabel => 'Tandakan Kandungan';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Tandakan kandungan ini';

  @override
  String get commentOptionsTitle => 'Pilihan';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Kami masih berusaha mengimport komen lama daripada arkib. Ia belum sedia lagi.';

  @override
  String get commentsEmptyClassicVineTitle => 'Vine Klasik';

  @override
  String get commentsInputEditingLabel => 'Menyunting';

  @override
  String get commentsInputSemanticHint => 'Tambah komen';

  @override
  String get commentsInputSemanticHintEdit => 'Sunting komen';

  @override
  String get commentsInputSemanticHintReply => 'Tambah balasan';

  @override
  String get commentsInputSemanticLabel => 'Input komen';

  @override
  String get commentsInputSemanticLabelEdit => 'Input suntingan';

  @override
  String get commentsInputSemanticLabelReply => 'Input balasan';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Lihat profil untuk $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Arkib Klasik sedang dimuatkan';

  @override
  String get classicsEmptyTitle => 'Tiada Klasik Ditemui';

  @override
  String get classicsErrorTitle => 'Gagal memuatkan Klasik';

  @override
  String get classicsUnavailableDescription =>
      'Klasik hanya tersedia apabila bersambung ke relay Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Tukar ke relay yang menyokong Funnelcake dalam Tetapan untuk mengakses arkib Klasik.';

  @override
  String get classicsUnavailableTitle => 'Klasik Tidak Tersedia';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Jadilah yang pertama menyiarkan video dengan hashtag ini!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Tiada video ditemui untuk #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle =>
      'Ini mungkin mengambil masa seketika';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Memuatkan video tentang #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Tambah hashtag... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Semak semula nanti untuk kandungan baharu';

  @override
  String get newDivinersTabEmptyTitle => 'Tiada video dalam Diviners Baharu';

  @override
  String get latestVideosTabEmptyTitle => 'Tiada video dalam Terkini';

  @override
  String get popularVideosContextTitle => 'Video Popular';

  @override
  String get popularVideosEmptySubtitle =>
      'Semak semula nanti untuk kandungan baharu';

  @override
  String get popularVideosEmptyTitle => 'Tiada video dalam Video Popular';

  @override
  String get popularVideosErrorTitle => 'Gagal memuatkan video trending';

  @override
  String get popularVideosFeedSourceLabel => 'Sumber suapan popular';

  @override
  String get trendingHashtagsLoading => 'Memuatkan hashtag...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Lihat video bertag $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Pengarang video: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Keterangan video: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Visi Divine ialah memberi anda pilihan algoritma yang sebenar. Daripada terkunci dalam satu algoritma kotak hitam, anda akan dapat memilih daripada pelbagai pendekatan cadangan:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Garis masa kronologi daripada pencipta yang anda ikuti';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Ini meletakkan anda mengawal perhatian anda dan bukannya menyerahkannya kepada platform. Anda patut tahu bagaimana suapan anda diurus dan mempunyai kuasa untuk mengubahnya bila-bila masa anda mahu.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Suapan tersuai ciptaan komuniti untuk topik seperti muzik, komedi atau seni';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Suapan \"Untuk Anda\" yang diperibadikan';

  @override
  String get forYouAlgorithmChoiceTitle => 'Algoritma Anda, Pilihan Anda';

  @override
  String get forYouAlgorithmChoiceTrending => 'Kandungan trending dan popular';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Isyarat kuat — anda cukup terlibat untuk membalas';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine mengambil perhatian tentang cara anda berinteraksi dengan kandungan untuk memahami apa yang anda suka. Setiap kali anda menonton video, memberi tindak balas, meninggalkan komen atau menyiarkan semula, sistem mengambil perhatian.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Cara Ia Berfungsi';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Tindakan berbeza menandakan tahap minat yang berbeza:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Jika anda belum membina sejarah tontonan, kami menunjukkan gabungan apa yang sedang popular dan trending bersama muat naik terkini. Ini memberi anda titik permulaan yang hebat untuk meneroka.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Apabila anda menonton, menyukai dan berinteraksi dengan kandungan, cadangan secara beransur-ansur menjadi lebih peribadi. Lama-kelamaan, suapan Untuk Anda memaparkan video daripada pencipta yang anda mungkin tidak pernah temui sendiri.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Baharu dengan Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Kami sedang membina sistem terbuka di mana pembangun boleh melaksanakan algoritma mereka sendiri, dan anda boleh memilih yang mana untuk digunakan — atau menarik diri sepenuhnya.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Sumber Terbuka & Telus';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Isyarat sederhana — cara pantas untuk menunjukkan penghargaan';

  @override
  String get forYouAlgorithmReactionsTitle => 'Tindak balas';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Isyarat paling kuat — berkongsi dengan pengikut anda ialah sokongan yang berkuasa';

  @override
  String get forYouAlgorithmSubtitle =>
      'Dikuasakan oleh Gorse, enjin cadangan sumber terbuka';

  @override
  String get forYouAlgorithmTitle => 'Algoritma Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Isyarat ringan — menunjukkan minat asas';

  @override
  String get forYouEmptyDescription =>
      'Tonton dan sukai beberapa video untuk mendapatkan cadangan peribadi.';

  @override
  String get forYouEmptyTitle => 'Belum Ada Cadangan';

  @override
  String get forYouErrorTitle => 'Gagal memuatkan cadangan';

  @override
  String get forYouUnavailableDescription =>
      'Cadangan peribadi memerlukan sambungan ke Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Untuk Anda Tidak Tersedia';

  @override
  String get inboxConversationOptionsLabel => 'Pilihan';

  @override
  String get inboxConversationViewProfileButton => 'Lihat profil';

  @override
  String get inboxMessageRequestsEmpty => 'Tiada permintaan mesej';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permintaan mesej, $count belum dibaca',
      zero: 'Permintaan mesej',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Permintaan mesej';

  @override
  String get inboxMessagesTab => 'Mesej';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Permintaan mesej $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Menghantar permintaan mesej';

  @override
  String get inboxRequestsMarkAllRead =>
      'Tandakan semua permintaan sebagai dibaca';

  @override
  String get inboxRequestsRemoveAll => 'Alih keluar semua permintaan';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Tolak dan alih keluar';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Permintaan $displayName ditolak';
  }

  @override
  String get messageRequestLoadFailed =>
      'Permintaan ini tidak dapat dimuatkan.';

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
      other: '$count mesej',
      one: '1 mesej',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Lihat mesej';

  @override
  String get messageRequestViewProfileButton => 'Lihat profil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName mahu menghantar mesej kepada anda, mereka telah menghantar $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Kumpulan ini mahu menghantar mesej kepada anda, mereka telah menghantar $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Dalam kumpulan ini';

  @override
  String get deleteAccountAccountChanged =>
      'Anda menukar akaun, jadi tiada apa yang dipadam. Buka semula pemadaman untuk akaun yang mahu anda alih keluar.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Untuk mengesahkan, taip:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Untuk mengesahkan, taip nama pengguna anda:';

  @override
  String get deleteAccountConfirmationHint => 'Taip DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => 'Taip nama pengguna anda';

  @override
  String get deleteAccountDeleteAllContentButton => 'Padam Semua Kandungan';

  @override
  String get accountDeletionRecoveryTitle => 'Akaun anda sedang dipadamkan';

  @override
  String get accountDeletionRecoveryBody =>
      'Kami tidak dapat melengkapkan pemadaman akaun anda. Nama pengguna anda masih ditempah untuk anda dan masih boleh dipulihkan.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'Pulihkan nama pengguna saya';

  @override
  String get accountDeletionProcessingBody =>
      'Pemadaman akaun anda boleh mengambil masa sehingga sehari. Anda boleh menutup aplikasi atau menggunakan akaun lain sementara kami menyelesaikannya.';

  @override
  String get accountDeletionOverdueBody =>
      'Pemadaman akaun anda mengambil masa lebih lama daripada sepatutnya. Hubungi sokongan dan kami akan menyelesaikannya.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Pemadaman akaun lain masih diproses pada peranti ini. Tunggu sehingga selesai sebelum memadamkan akaun ini.';

  @override
  String get accountDeletionCancellingBody =>
      'Kami sedang membatalkan pemadaman anda. Semak semula sebelum anda meninggalkan skrin ini.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Kami belum dapat memulihkan nama pengguna anda. Semak sambungan anda dan cuba lagi.';

  @override
  String get accountDeletionUsernameRestored =>
      'Nama pengguna anda telah dipulihkan. Akaun anda tidak dipadam.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Kami tidak dapat menyemak status pemadaman anda. Semak sambungan anda dan cuba lagi.';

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
      'Pemadaman akaun tidak tersedia buat masa ini. Tiada apa-apa yang dipadamkan.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Kami tidak dapat melengkapkan pemadaman akaun anda. Cuba lagi.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Pengesahan Akhir';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Permintaan pemadaman dihantar, tetapi kunci anda mungkin tidak dialih keluar sepenuhnya daripada peranti ini. Pergi ke Tetapan → Kunci Nostr → Alih Keluar Kunci untuk cuba semula.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Permintaan pemadaman dihantar dan anda telah dilog keluar, tetapi sesetengah data setempat tidak dapat dialih keluar daripada peranti ini.';

  @override
  String get deleteAccountPreparingDeletion => 'Menyediakan pemadaman...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total acara';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Ini mengalih keluar log masuk setempat untuk akaun ini daripada peranti ini. Ia tidak akan memadam akaun Divine atau identiti Nostr anda.\n\nDraf dan klip anda kekal disimpan pada peranti ini untuk akaun ini. Jika ini akaun setempat terakhir anda, anda akan kembali ke skrin log masuk.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Alih keluar daripada peranti';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Alih keluar akaun ini daripada peranti ini?';

  @override
  String get deleteAccountReauthRequired =>
      'Log masuk semula untuk memadam akaun anda. Tiada apa yang dipadam lagi.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Permintaan pemadaman dihantar untuk siaran anda, tetapi kami tidak dapat melengkapkan pemadaman akaun anda. Cuba lagi sebentar lagi.';

  @override
  String get deleteAccountSuccess =>
      'Akaun Divine anda telah dipadamkan. Permintaan pemadaman telah dihantar untuk siaran Nostr anda, tetapi sesetengah geganti, klien atau cache mungkin menyimpan salinannya.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Pemadaman akaun diminta. Sesetengah siaran sedia ada tidak dapat disahkan secara individu untuk pemadaman.';

  @override
  String get deleteAccountWarningBody =>
      'Ini menghantar permintaan pemadaman untuk akaun dan kandungan anda, memadam akaun Divine anda apabila boleh, dan melog keluar anda pada peranti ini. Sesetengah relay, klien dan indeks carian mungkin menyimpan salinan. Peranti lain yang dilog masuk kekal aktif sehingga anda mengalih keluar kunci di situ. Draf dan klip yang disimpan pada peranti ini untuk akaun ini akan dipadamkan.';

  @override
  String get findPeopleNoContacts =>
      'Tiada kenalan ditemui.\nMula mengikuti orang untuk melihat mereka di sini.';

  @override
  String get geoBlockedCityLabel => 'Bandar';

  @override
  String get geoBlockedCountryLabel => 'Negara';

  @override
  String get geoBlockedDefaultReason =>
      'Perkhidmatan ini tidak tersedia di wilayah anda kerana peraturan tempatan.';

  @override
  String get geoBlockedLegalNotice =>
      'Kami menghormati undang-undang dan peraturan tempatan anda. Sekatan ini berdasarkan lokasi alamat IP anda.';

  @override
  String get geoBlockedRegionLabel => 'Wilayah';

  @override
  String get geoBlockedTitle => 'Perkhidmatan Tidak Tersedia';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Mencuba semula muat naik…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Simpan ke Draf';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Disimpan ke draf';

  @override
  String get uploadFailureSheetTitle => 'Muat Naik Gagal';

  @override
  String get uploadFailureSheetTryAgainButton => 'Cuba Lagi';

  @override
  String get videoEditorAudioImportAudio => 'Import audio';

  @override
  String get videoEditorAudioImportFailed => 'Import audio gagal.';

  @override
  String get publishErrorNotSignedIn =>
      'Sila log masuk untuk menerbitkan video.';

  @override
  String get publishErrorNoRetry => 'Tiada muat naik untuk dicuba semula.';

  @override
  String get publishErrorNoInternet =>
      'Tiada sambungan internet. Semak Wi-Fi atau data mudah alih anda dan cuba lagi.';

  @override
  String get publishErrorServerUnreachable =>
      'Tidak dapat mencapai pelayan. Sila cuba lagi sebentar nanti.';

  @override
  String get publishErrorTimeout =>
      'Muat naik tamat masa. Cuba sambungan yang lebih kuat atau video yang lebih kecil.';

  @override
  String get publishErrorTls =>
      'Sambungan selamat gagal. Semak rangkaian anda — Wi-Fi awam boleh menyekat muat naik.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Pelayan media ($serverName) tidak tersedia. Anda boleh memilih yang lain dalam tetapan anda.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Fail video terlalu besar untuk pelayan. Cuba memangkasnya atau mengurangkan kualiti.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Pelayan media ($serverName) mengalami ralat dalaman. Anda boleh memilih yang lain dalam tetapan anda.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Pelayan media ($serverName) tidak berfungsi buat sementara. Cuba lagi sebentar nanti atau pilih yang lain dalam tetapan anda.';
  }

  @override
  String get publishErrorForbidden =>
      'Anda tidak mempunyai kebenaran untuk memuat naik ke pelayan ini.';

  @override
  String get publishErrorFileNotFound =>
      'Fail video tidak dapat ditemui. Ia mungkin telah dipadam. Rakam semula dan cuba lagi.';

  @override
  String get publishErrorLowStorage =>
      'Storan tidak mencukupi pada peranti anda. Kosongkan sedikit ruang dan cuba lagi.';

  @override
  String get publishErrorThumbnailFailed =>
      'Video dimuat naik, tetapi lakaran kecil tidak dapat disediakan. Sila cuba lagi.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Video dimuat naik tetapi siaran tidak dapat diterbitkan. Semak tetapan relay anda dan cuba lagi.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Video dimuat naik tetapi bunyinya tidak dibenarkan untuk digunakan semula. Pilih bunyi lain untuk menyiarkannya.';

  @override
  String get publishErrorInterrupted =>
      'Muat naik ini terganggu. Adakah anda mahu cuba lagi?';

  @override
  String get publishErrorAccountChanged =>
      'Video ini milik akaun lain. Tukar kembali ke akaun itu untuk menyiarkannya.';

  @override
  String get publishErrorScheduleRejected =>
      'Relay tidak dapat menyimpan siaran ini untuk kemudian. Pilih masa lain atau siarkan sekarang.';

  @override
  String get publishErrorGeneric => 'Sesuatu telah berlaku. Sila cuba lagi.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Episod ini sudah disiarkan, tetapi belum ada dalam siri anda. Cuba lagi untuk menambahkannya.';

  @override
  String get publishErrorRateLimited =>
      'Terlalu banyak muat naik sekarang. Tunggu sebentar dan cuba lagi.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Sesi muat naik anda tamat tempoh. Sila cuba lagi.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine tidak mempunyai kebenaran untuk memuat naik. Semak kebenaran apl dalam tetapan anda dan cuba lagi.';

  @override
  String get publishErrorOutOfMemory =>
      'Peranti anda kekurangan memori. Tutup beberapa apl dan cuba lagi.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Teks dan pelekat pada draf ini tidak dapat disediakan. Buka ia dalam penyunting, kemudian siarkan semula.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Akaun anda tidak boleh menyiarkan pelekat soalan, kerana jawapannya datang sebagai mesej peribadi. Alih keluar pelekat itu, kemudian siarkan semula.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Akaun anda tidak boleh menyiarkan pelekat acara. Alih keluar pelekat itu, kemudian siarkan semula.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Peranti anda tidak dapat mengeksport klip ditanggalkan sebanyak ini serentak. Kembalikan beberapa ke garis masa dan cuba lagi.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Peranti anda tidak dapat mengeksport klip ditanggalkan sebanyak ini serentak. Buka draf dalam penyunting, kembalikan beberapa ke garis masa, kemudian siarkan semula.';

  @override
  String get publishErrorUnknownServer => 'Pelayan tidak diketahui';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Penapis: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Tiada hasil ditemui untuk \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Lihat video bertag $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Bunyi: $soundName oleh $creatorName. Ketik untuk melihat butiran bunyi.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Bunyi asal oleh $creatorName. Ketik untuk menggunakan bunyi ini.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Bunyi: $soundName oleh $creatorName. Ketik untuk melihat butiran.';
  }

  @override
  String get soundDetailLoadError => 'Gagal memuatkan bunyi. Sila cuba lagi.';

  @override
  String get soundDetailNotFoundMessage => 'Bunyi ini tidak dapat ditemui';

  @override
  String get soundDetailNotFoundTitle => 'Bunyi Tidak Ditemui';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loop';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Audio daripada video ini tidak tersedia secara berasingan.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Bunyi asal - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Orang ini pernah menyiarkan Vine asli yang ditemui Divine dalam arkib. Ini bukan lencana pengesahan akaun.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Tanda semak profil';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine memberikan tanda semak ini kepada akaun pasukan. Ia berasingan daripada NIP-05, pautan akaun disahkan dan status OG Viner.';

  @override
  String get unfollowConfirmButton => 'Nyahikut';

  @override
  String get videoClipSaveFailed => 'Gagal menyimpan klip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Simpan ke $destination';
  }

  @override
  String get videoClipDelete => 'Padam klip';

  @override
  String get bugReportSendReport => 'Hantar Laporan';

  @override
  String get supportSubjectRequiredLabel => 'Subjek *';

  @override
  String get supportPublicSubmissionTitle => 'Siaran GitHub awam';

  @override
  String get supportPublicSubmissionMessage =>
      'Apa yang anda tulis di sini, bersama maklumat asas peranti seperti model telefon dan versi apl anda, akan disiarkan di GitHub supaya pasukan boleh menangani isu dalam repositori awam kami. Akaun anda dan log diagnostik apl kekal sulit dalam simpanan pasukan sokongan kami. Jangan masukkan apa-apa yang anda tidak mahu didedahkan kepada umum.';

  @override
  String get supportRequiredHelper => 'Diperlukan';

  @override
  String get supportFieldLimitReached =>
      'Itu panjang maksimum. Apa-apa selepas ini tidak ditambah.';

  @override
  String get bugReportSubjectHint => 'Ringkasan ringkas isu itu';

  @override
  String get bugReportDescriptionRequiredLabel => 'Apa yang berlaku? *';

  @override
  String get bugReportDescriptionHint => 'Terangkan isu yang anda hadapi';

  @override
  String get bugReportStepsLabel => 'Langkah untuk Menghasilkan Semula';

  @override
  String get bugReportStepsHint =>
      '1. Pergi ke...\n2. Ketik pada...\n3. Lihat ralat';

  @override
  String get bugReportExpectedBehaviorLabel => 'Kelakuan Dijangka';

  @override
  String get bugReportExpectedBehaviorHint => 'Apa yang sepatutnya berlaku?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Maklumat peranti dan log akan disertakan secara automatik.';

  @override
  String get bugReportProfileHoldTip =>
      'Pintasan: apabila bar bawah kelihatan, tekan dan tahan gambar profil anda untuk melaporkan pepijat dari mana-mana skrin.';

  @override
  String get bugReportSuccessMessage =>
      'Terima kasih! Kami telah menerima laporan anda dan akan menggunakannya untuk menjadikan Divine lebih baik.';

  @override
  String get bugReportAttachImages => 'Lampirkan imej';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$count daripada $max imej dipilih';
  }

  @override
  String get bugReportRemoveImage => 'Alih keluar imej';

  @override
  String get bugReportUploadFailed =>
      'Kami tidak dapat memuat naik imej yang dipilih. Cuba lagi atau hantar laporan tanpanya.';

  @override
  String get bugReportSendFailed =>
      'Gagal menghantar laporan pepijat. Sila cuba lagi nanti.';

  @override
  String get featureRequestSendRequest => 'Hantar Permintaan';

  @override
  String get featureRequestSubjectHint => 'Ringkasan ringkas idea anda';

  @override
  String get featureRequestDescriptionRequiredLabel =>
      'Apa yang anda inginkan? *';

  @override
  String get featureRequestDescriptionHint => 'Terangkan ciri yang anda mahu';

  @override
  String get featureRequestUsefulnessLabel => 'Bagaimana ini berguna?';

  @override
  String get featureRequestUsefulnessHint =>
      'Terangkan faedah yang ciri ini akan berikan';

  @override
  String get featureRequestWhenLabel => 'Bila anda akan menggunakan ini?';

  @override
  String get featureRequestWhenHint =>
      'Terangkan situasi di mana ini akan membantu';

  @override
  String get featureRequestSuccessMessage =>
      'Terima kasih! Kami telah menerima permintaan ciri anda dan akan menyemaknya.';

  @override
  String get featureRequestSendFailed =>
      'Gagal menghantar permintaan ciri. Sila cuba lagi nanti.';

  @override
  String get notificationFollowBack => 'Ikut balik';

  @override
  String get followingTitle => 'Mengikuti';

  @override
  String followingTitleForName(String displayName) {
    return 'Mengikuti $displayName';
  }

  @override
  String get followingFailedToLoadList => 'Gagal memuatkan senarai mengikuti';

  @override
  String get followingEmptyTitle => 'Belum mengikuti sesiapa';

  @override
  String get followersTitle => 'Pengikut';

  @override
  String followersTitleForName(String displayName) {
    return 'Pengikut $displayName';
  }

  @override
  String get followersFailedToLoadList => 'Gagal memuatkan senarai pengikut';

  @override
  String get followersEmptyTitle => 'Belum ada pengikut';

  @override
  String get followersUpdateFollowFailed =>
      'Gagal mengemas kini status ikutan. Sila cuba lagi.';

  @override
  String get followersSortSemanticLabel => 'Isih pengikut';

  @override
  String get followingSortSemanticLabel => 'Isih yang diikuti';

  @override
  String get followSortTitle => 'Isih mengikut';

  @override
  String get followSortSmart => 'Pintar';

  @override
  String get followSortNewest => 'Terbaharu dahulu';

  @override
  String get followSortOldest => 'Terlama dahulu';

  @override
  String get newMessageTitle => 'Mesej baharu';

  @override
  String get newMessageFindPeople => 'Cari orang';

  @override
  String get newMessageNoContacts =>
      'Tiada kenalan ditemui.\nIkut orang untuk melihat mereka di sini.';

  @override
  String get newMessageNoUsersFound => 'Tiada pengguna ditemui';

  @override
  String get newMessageNewGroup => 'Kumpulan baharu';

  @override
  String get newMessageStartChat => 'Mulakan sembang';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Itu hadnya: $count orang, termasuk anda.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Akaun tidak tersedia';

  @override
  String get userNotAvailableBody => 'Akaun ini tidak tersedia sekarang.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Gagal menyimpan tetapan. Sila cuba lagi.';

  @override
  String get blossomValidServerUrl =>
      'Sila masukkan URL pelayan yang sah (cth. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Tetapan Blossom disimpan';

  @override
  String get blossomSaveTooltip => 'Simpan';

  @override
  String get blossomAboutTitle => 'Perihal Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom ialah protokol storan media terdesentralisasi yang membolehkan anda memuat naik video ke mana-mana pelayan serasi. Secara lalai, video dimuat naik ke pelayan Blossom Divine. Dayakan pilihan di bawah untuk menggunakan pelayan tersuai sebaliknya.';

  @override
  String get blossomUseCustomServer => 'Guna Pelayan Blossom Tersuai';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Video akan dimuat naik ke pelayan Blossom tersuai anda';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Video anda sedang dimuat naik ke pelayan Blossom Divine';

  @override
  String get blossomCustomServerUrl => 'URL Pelayan Blossom Tersuai';

  @override
  String get blossomCustomServerHelper =>
      'Masukkan URL pelayan Blossom tersuai anda';

  @override
  String get blossomPopularServers => 'Pelayan Blossom Popular';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL pelayan Blossom mestilah menggunakan https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Gagal mengemas kini tetapan siaran silang';

  @override
  String get blueskySignInRequired =>
      'Log masuk untuk mengurus tetapan Bluesky';

  @override
  String get blueskyPublishVideos => 'Terbitkan video ke Bluesky';

  @override
  String get blueskyEnabledSubtitle => 'Video anda akan diterbitkan ke Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Video anda tidak akan diterbitkan ke Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Video lama anda juga akan disiarkan';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Apabila anda menghidupkan ini, Divine akan mula menghantar video lama anda ke Bluesky, yang paling lama dahulu, tanpa tergesa-gesa mengejar had harian.';

  @override
  String get blueskyHandle => 'Handle Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Akaun diperuntukkan dan sedia';

  @override
  String get blueskyStatusPending => 'Peruntukan akaun sedang berjalan...';

  @override
  String get blueskyStatusFailed => 'Peruntukan akaun gagal';

  @override
  String get blueskyStatusDisabled => 'Akaun dilumpuhkan';

  @override
  String get blueskyStatusNotLinked => 'Tiada akaun Bluesky dipautkan';

  @override
  String get blueskyUsernameRequired =>
      'Sediakan handle divine.video sebelum menerbitkan ke Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Penerbitan Bluesky memerlukan handle namapengguna.divine.video yang dituntut.';

  @override
  String get blueskyUsernameSyncPending =>
      'Handle Divine anda telah dituntut. Kami sedang memautkannya ke Bluesky - cuba lagi sebentar nanti.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Kami tidak dapat menyemak handle Divine anda. Cuba lagi.';

  @override
  String get blueskySetUpHandle => 'Sediakan';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Penerbitan Bluesky tidak tersedia buat sementara. Sila cuba lagi.';

  @override
  String get searchSomethingWentWrong => 'Sesuatu telah berlaku';

  @override
  String get searchTryAgain => 'Cuba lagi';

  @override
  String get searchForLists => 'Cari senarai';

  @override
  String get searchFindCuratedVideoLists => 'Cari senarai video terpilih';

  @override
  String get searchEnterQuery => 'Masukkan pertanyaan carian';

  @override
  String get searchDiscoverSomethingInteresting => 'Temui sesuatu yang menarik';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Orang';

  @override
  String get searchPeopleLoadingLabel => 'Memuatkan hasil orang';

  @override
  String get searchTagsSectionHeader => 'Tag';

  @override
  String get searchTagsLoadingLabel => 'Memuatkan hasil tag';

  @override
  String get searchVideosSectionHeader => 'Video';

  @override
  String get searchVideosLoadingLabel => 'Memuatkan hasil video';

  @override
  String get searchVideosSortOptionsLabel => 'Isih hasil video';

  @override
  String get searchVideosSortTrending => 'Hangat';

  @override
  String get searchVideosSortLoops => 'Paling banyak loop';

  @override
  String get searchVideosSortEngagement => 'Paling banyak interaksi';

  @override
  String get searchVideosSortRecent => 'Terkini';

  @override
  String get searchListsSectionHeader => 'Senarai';

  @override
  String get searchListsLoadingLabel => 'Memuatkan hasil senarai';

  @override
  String get cameraAgeRestriction =>
      'Anda mestilah berumur 16 tahun ke atas untuk mencipta kandungan';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Relay bunker mestilah menggunakan wss:// (ws:// dibenarkan untuk localhost sahaja)';

  @override
  String get timeNow => 'kini';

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
    return '${count}mgu';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}bln';
  }

  @override
  String timeShortYears(int count) {
    return '${count}thn';
  }

  @override
  String get timeVerboseNow => 'Kini';

  @override
  String timeAgo(String time) {
    return '$time lalu';
  }

  @override
  String get timeToday => 'Hari ini';

  @override
  String get timeYesterday => 'Semalam';

  @override
  String get timeJustNow => 'baru sahaja';

  @override
  String timeMinutesAgo(int count) {
    return '${count}m lalu';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}j lalu';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}h lalu';
  }

  @override
  String get draftTimeJustNow => 'Baru sahaja';

  @override
  String get contentLabelNudity => 'Kebogelan';

  @override
  String get contentLabelSexualContent => 'Kandungan Seksual';

  @override
  String get contentLabelPornography => 'Pornografi';

  @override
  String get contentLabelGraphicMedia => 'Media Grafik';

  @override
  String get contentLabelViolence => 'Keganasan';

  @override
  String get contentLabelSelfHarm => 'Mencederakan Diri/Bunuh Diri';

  @override
  String get contentLabelDrugUse => 'Penggunaan Dadah';

  @override
  String get contentLabelAlcohol => 'Alkohol';

  @override
  String get contentLabelTobacco => 'Tembakau/Merokok';

  @override
  String get contentLabelGambling => 'Perjudian';

  @override
  String get contentLabelProfanity => 'Bahasa Kasar';

  @override
  String get contentLabelHateSpeech => 'Ucapan Kebencian';

  @override
  String get contentLabelHarassment => 'Gangguan';

  @override
  String get contentLabelFlashingLights => 'Cahaya Berkelip';

  @override
  String get contentLabelAiGenerated => 'Dijana AI';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Penipuan/Scam';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Mengelirukan';

  @override
  String get contentLabelSensitiveContent => 'Kandungan Sensitif';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName menyukai video anda';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName menyukai video yang menanda anda';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName menyukai komen anda';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName menyukai komen anda';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName mengomen video anda';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName mula mengikuti anda';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName menyebut anda';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName menyiarkan semula video anda';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName menyiarkan vine baharu';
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
      other: '$count vine anda',
      one: 'vine anda',
    );
    return '$actorName menambah $_temp0 ke $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName membalas komen anda';
  }

  @override
  String get notificationAndConnector => 'dan';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orang lain',
      one: '1 orang lain',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Anda mempunyai kemas kini baharu';

  @override
  String get commentReplyToPrefix => 'Balas:';

  @override
  String get commentsErrorLoadFailed => 'Gagal memuatkan komen';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Sila log masuk untuk mengomen';

  @override
  String get commentsErrorPostCommentFailed => 'Gagal menyiarkan komen';

  @override
  String get commentsErrorPostReplyFailed => 'Gagal menyiarkan balasan';

  @override
  String get commentsErrorEditFailed => 'Gagal menyunting komen';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Sila log masuk untuk berinteraksi';

  @override
  String get commentsErrorVoteFailed => 'Gagal mengundi komen';

  @override
  String get commentsErrorBlockFailed => 'Gagal menyekat pengguna';

  @override
  String get commentsErrorDeleteFailed => 'Gagal memadam komen';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Komen',
      one: '$count Komen',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count baharu';
  }

  @override
  String get commentsVideoReplyPending => 'Menyiarkan…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Balasan video anda sedang disiarkan';

  @override
  String get commentsSortRecent => 'Terkini';

  @override
  String get commentsSortTop => 'Teratas';

  @override
  String get commentsSortSemanticLabel => 'Isihan komen';

  @override
  String get commentsHiddenToggleSemanticLabel =>
      'Tunjuk komen yang disembunyikan';

  @override
  String get commentsHiddenNotice =>
      'Pencipta sengaja menyembunyikan komen ini.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Anda menyembunyikan komen ini dalam Divine. Aplikasi dan laman lain mungkin masih memaparkannya, jadi laporkan apa-apa yang berbahaya.';

  @override
  String get commentHiddenReportPrompt => 'Mahu laporkan komen ini juga?';

  @override
  String get commentHiddenReportAction => 'Laporkan';

  @override
  String get commentHiddenByCreator => 'Disembunyikan oleh pencipta';

  @override
  String get commentHiddenByYou => 'Disembunyikan oleh anda';

  @override
  String get commentOptionsHideLabel => 'Sembunyikan komen';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Sembunyikan komen ini pada video anda';

  @override
  String get commentOptionsShowLabel => 'Tunjuk komen';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Tunjuk semula komen ini pada video anda';

  @override
  String get commentsErrorModerationFailed =>
      'Gagal mengemas kini komen yang disembunyikan. Cuba lagi.';

  @override
  String get commentReply => 'Balas';

  @override
  String get commentReplySemanticLabel => 'Balas kepada komen';

  @override
  String get commentUpvoteLabel => 'Undi atas komen';

  @override
  String get commentRemoveUpvoteLabel => 'Alih keluar undi atas';

  @override
  String get commentDownvoteLabel => 'Undi bawah komen';

  @override
  String get commentRemoveDownvoteLabel => 'Alih keluar undi bawah';

  @override
  String get commentsInputHint => 'Tambah komen...';

  @override
  String get commentsInputHintEdit => 'Sunting komen...';

  @override
  String get commentsEmptyTitle => 'Belum ada komen';

  @override
  String get commentsEmptySubtitle => 'Mulakan parti!';

  @override
  String get draftUntitled => 'Tanpa tajuk';

  @override
  String get contentWarningNone => 'Tiada';

  @override
  String get textBackgroundNone => 'Tiada';

  @override
  String get textBackgroundSolid => 'Padu';

  @override
  String get textBackgroundHighlight => 'Serlahan';

  @override
  String get textBackgroundTransparent => 'Lutsinar';

  @override
  String get textAlignLeft => 'Kiri';

  @override
  String get textAlignRight => 'Kanan';

  @override
  String get textAlignCenter => 'Tengah';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Kamera belum disokong di web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Penangkapan dan rakaman kamera belum tersedia dalam versi web.';

  @override
  String get cameraPermissionBackToFeed => 'Kembali ke suapan';

  @override
  String get cameraCouldNotStart => 'Tidak dapat memulakan kamera';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine hanya merakam dengan kamera Mac atau iPhone anda.\nJika anda ada MacBook, buka penutupnya. Jika tidak, dekatkan iPhone anda dan cuba lagi.';

  @override
  String get cameraUnsupportedPlatform =>
      'Kamera belum tersedia pada platform ini.\nAnda masih boleh melayari dan menonton video.';

  @override
  String get cameraPermissionErrorTitle => 'Ralat Kebenaran';

  @override
  String get cameraPermissionErrorDescription =>
      'Sesuatu telah berlaku semasa menyemak kebenaran.';

  @override
  String get cameraPermissionRetry => 'Cuba Semula';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Benarkan akses kamera & mikrofon';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Ini membolehkan anda merakam dan menyunting video terus dalam apl, tidak lebih daripada itu.';

  @override
  String get cameraPermissionGoToSettings => 'Pergi ke tetapan';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Kenapa enam saat?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Klip ringkas memberi ruang untuk spontaniti. Format 6 saat membantu anda merakam detik tulen seadanya.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Faham!';

  @override
  String get videoRecorderUploadTitle => 'Kenapa tiada muat naik?';

  @override
  String get videoRecorderUploadBody =>
      'Apa yang anda lihat di Divine adalah buatan manusia: mentah dan dirakam pada saat itu. Tidak seperti platform yang membenarkan muat naik yang dihasilkan secara rapi atau dijana AI, kami mengutamakan kesahihan pengalaman terus daripada kamera.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Dengan mengekalkan penciptaan di dalam apl, kami dapat lebih menjamin bahawa kandungan adalah tulen dan tidak disunting. Kami tidak membuka muat naik galeri luaran buat masa ini untuk melindungi ketulenan itu dan memastikan komuniti kami bebas daripada kandungan sintetik sebanyak yang kami mampu.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Tukar ke Capture atau Classic untuk merakam sesuatu yang tulen.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Ketahui cara pengesahan berfungsi';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Kami menemui kerja yang belum siap';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Adakah anda mahu meneruskan daripada tempat anda berhenti?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Ya, teruskan';

  @override
  String get videoRecorderAutosaveDiscardButton =>
      'Tidak, mulakan video baharu';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Tidak dapat memulihkan draf anda';

  @override
  String get videoRecorderStopRecordingTooltip => 'Berhenti merakam';

  @override
  String get videoRecorderStartRecordingTooltip => 'Mula merakam';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Merakam. Ketik di mana saja untuk berhenti';

  @override
  String get videoRecorderTapToStartLabel =>
      'Ketik di mana saja untuk mula merakam';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Padam klip terakhir';

  @override
  String get videoRecorderSwitchCameraLabel => 'Tukar kamera';

  @override
  String get videoRecorderToggleDualCameraLabel =>
      'Rakam dengan kedua-dua kamera';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Tukar kedudukan kamera';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Tukar antara potret dan segi empat sama';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Zum ke $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Togol grid';

  @override
  String get videoRecorderSoundLockedHint =>
      'Klip anda diselaraskan dengan bunyi ini. Padam klip untuk memilih bunyi lain.';

  @override
  String get videoRecorderClipDeletedMessage => 'Klip dialihkan ke tong sampah';

  @override
  String get videoRecorderClipUndoLabel => 'Buat Asal';

  @override
  String get libraryTrashEmptyTitle => 'Tong sampah kosong';

  @override
  String get libraryTrashEmptySubtitle =>
      'Klip yang dipadam berada di sini selama 30 hari sebelum dialih keluar untuk selamanya.';

  @override
  String get libraryTrashRestoreLabel => 'Pulihkan';

  @override
  String get libraryTrashDeleteNowLabel => 'Padam sekarang';

  @override
  String get libraryTrashEmptyAllLabel => 'Kosongkan tong sampah';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Padam klip sekarang?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Ini mengalih keluar klip daripada tong sampah serta-merta.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Kosongkan tong sampah?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip',
      one: '1 klip',
    );
    return 'Ini memadam $_temp0 secara kekal daripada tong sampah serta-merta.';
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
      other: '$count klip dipadam secara kekal',
      one: 'Klip dipadam secara kekal',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Tutup perakam video';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Teruskan ke penyunting video';

  @override
  String get videoRecorderCameraPreviewLabel => 'Pratonton kamera';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Fokuskan kamera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Tukar kepada mod $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Tidak dapat mencipta video. Cuba lagi.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tinggal $count syot',
      zero: 'Tiada syot tinggal',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Togol denyar';

  @override
  String get videoRecorderCycleTimerLabel => 'Tukar pemasa';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Togol nisbah aspek';

  @override
  String get videoRecorderRailFlashLabel => 'Denyar';

  @override
  String get videoRecorderRailFlipLabel => 'Terbalikkan';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Nisbah aspek';

  @override
  String get videoRecorderRailTimerLabel => 'Pemasa';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Bingkai hantu';

  @override
  String get videoRecorderGhostFrameOff => 'Mati';

  @override
  String get videoRecorderGhostFrameLastTake => 'Rakaman terakhir';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Lihat di mana rakaman terakhir anda berakhir dan sambung tepat dari situ.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Mula loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Lihat bingkai pertama video anda dan tamatkan di situ untuk loop yang lancar.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Dwi kamera';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Tunjukkan pilihan kamera';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Sembunyikan pilihan kamera';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'Buka tetapan kamera';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Tetapan';

  @override
  String get videoRecorderCameraSettingsTitle => 'Tetapan kamera';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Pemidang tilik';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Grid';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Menunjukkan garisan yang membahagikan gambar kepada tiga bahagian';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Bahagi tiga';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Bahagi dua';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Menunjukkan garisan di tengah untuk skrin terbahagi';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Bahagi empat';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Menunjukkan garisan yang membahagikan gambar kepada empat bahagian';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Petak';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Menunjukkan grid halus dengan petak kecil';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Pengukur aras';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Menunjukkan garisan yang bertukar hijau apabila kamera lurus';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Pendedahan';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Kecerahan';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'Kunci pendedahan';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Kekalkan kecerahan yang sama dari klip ke klip';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Penggalak cahaya malap';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Mencerahkan babak gelap, tetapi video mungkin kelihatan tersekat-sekat';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Gerak perlahan';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Kelajuan biasa';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Separuh kelajuan';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Suku kelajuan';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Satu perlapan kelajuan';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed pada $fps fps, tanpa bunyi';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Tidak tersedia semasa audio ditambah';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Manual';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Pendedahan manual';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Tetapkan sendiri ISO dan kelajuan pengatup. Kecerahan, penggalak cahaya malap dan denyar automatik akan dimatikan.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Kelajuan pengatup';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator saat';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Kunci fokus';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Kekalkan fokus pada jarak semasa';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Fokus manual';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Tetapkan fokus sendiri. Tepi yang tajam menyala merah semasa anda menyeret.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Jarak';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Dekat';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Jauh';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Imbangan putih';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Cahaya';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Mentol';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Pendarfluor';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Siang hari';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Mendung';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Kunci imbangan putih';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Kekalkan warna yang sama dari klip ke klip';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Hanya dengan Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Imbangan putih manual';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Tetapkan sendiri suhu warna dan ton.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Gaya';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Kelihatan dalam penyunting, bukan dalam pemidang tilik';

  @override
  String get videoRecorderFilterOriginal => 'Asal';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Tunjukkan penapis';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Pilih penapis di sebelah butang rakam, atau leret pada pemidang tilik';

  @override
  String get videoRecorderNextFilterAction => 'Penapis seterusnya';

  @override
  String get videoRecorderPreviousFilterAction => 'Penapis sebelumnya';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Penapis: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikrofon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatik';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Kamera memilih mikrofon';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Mikrofon telefon';

  @override
  String get videoRecorderMicrophoneWired => 'Berwayar';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, merakam pada kualiti lebih rendah';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Tetapkan semula semua';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Pendedahan, fokus dan imbangan putih kembali kepada auto apabila anda menterbalikkan kamera atau menutupnya.';

  @override
  String get videoRecorderStabilizationLabel => 'Penstabilan';

  @override
  String get videoRecorderStabilizationModeOff => 'Mati';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standard';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Sinematik';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Sinematik Lanjutan';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Pratonton Dioptimumkan';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Latensi Rendah';

  @override
  String get videoRecorderStabilizationModeAuto => 'Auto';

  @override
  String get videoRecorderFlashValueOff => 'Mati';

  @override
  String get videoRecorderFlashValueOn => 'Hidup';

  @override
  String get videoRecorderFlashValueAuto => 'Auto';

  @override
  String get videoRecorderTimerValueOff => 'Mati';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 saat';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 saat';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 saat';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Segi empat sama';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Menegak';

  @override
  String get videoRecorderCameraValueFront => 'Kamera hadapan';

  @override
  String get videoRecorderCameraValueBack => 'Kamera belakang';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Pustaka klip, tiada klip';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Buka pustaka klip, $clipCount klip',
      one: 'Buka pustaka klip, 1 klip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Buka pustaka stop-motion, $frameCount bingkai',
      one: 'Buka pustaka stop-motion, 1 bingkai',
      zero: 'Buka pustaka stop-motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Kamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Buka kamera';

  @override
  String get videoEditorLibraryLabel => 'Pustaka';

  @override
  String get videoEditorTextLabel => 'Teks';

  @override
  String get videoEditorDrawLabel => 'Lukis';

  @override
  String get videoEditorCensorLabel => 'Sensor';

  @override
  String get videoEditorBlurLabel => 'Kaburkan';

  @override
  String get videoEditorFilterLabel => 'Tapis';

  @override
  String get videoEditorTuneLabel => 'Laras';

  @override
  String get videoEditorEffectsLabel => 'Kesan';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Buka penyunting kesan';

  @override
  String get videoEditorEffectNone => 'Tiada';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pikselkan';

  @override
  String get videoEditorEffectRgbSplit => 'Pecahan RGB';

  @override
  String get videoEditorEffectTvStatic => 'Statik';

  @override
  String get videoEditorEffectPixelPulse => 'Denyut Piksel';

  @override
  String get videoEditorEffectOldFilm => 'Filem Lama';

  @override
  String get videoEditorEffectStrobe => 'Strob';

  @override
  String get videoEditorEffectNegativeFlash => 'Kilat Negatif';

  @override
  String get videoEditorEffectVignette => 'Vignet';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch Blok';

  @override
  String get videoEditorEffectFilmGrain => 'Butiran Filem';

  @override
  String get videoEditorEffectSignalInterference => 'Gangguan Isyarat';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Goncang';

  @override
  String get videoEditorEffectZoomPulse => 'Denyut Zum';

  @override
  String get videoEditorEffectMirror => 'Cermin';

  @override
  String get videoEditorEffectKaleidoscope => 'Kaleidoskop';

  @override
  String get videoEditorEffectSplitScreen => 'Skrin Pisah';

  @override
  String get videoEditorEffectWave => 'Gelombang';

  @override
  String get videoEditorEffectGlow => 'Sinaran';

  @override
  String get videoEditorEffectEcho => 'Gema';

  @override
  String get videoEditorEffectTimeSplit => 'Masa Terbelah';

  @override
  String get videoEditorEffectTimeMirror => 'Cermin Masa';

  @override
  String get videoEditorEffectLenticular => 'Kad Lentikular';

  @override
  String get videoEditorEffectLongExposure => 'Dedahan Panjang';

  @override
  String get videoEditorEffectMotionOnly => 'Gerakan Sahaja';

  @override
  String get videoEditorEffectStutter => 'Tersekat-sekat';

  @override
  String get videoEditorEffectTimeWarp => 'Herotan Masa';

  @override
  String get videoEditorEffectCloneTrail => 'Jejak Klon';

  @override
  String get videoEditorEffectTapeRewind => 'Putar Balik Pita';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Isih Piksel';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Regangan Piksel';

  @override
  String get videoEditorEffectFisheye => 'Mata Ikan';

  @override
  String get videoEditorEffectPinch => 'Cubit';

  @override
  String get videoEditorEffectDrops => 'Titisan';

  @override
  String get videoEditorEffectLightLeak => 'Kebocoran Cahaya';

  @override
  String get videoEditorEffectLightRays => 'Sinar Cahaya';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorfik';

  @override
  String get videoEditorEffectPrism => 'Prisma';

  @override
  String get videoEditorEffectWindowLight => 'Cahaya Tingkap';

  @override
  String get videoEditorEffectSpotlight => 'Lampu Sorot';

  @override
  String get videoEditorEffectDisco => 'Disko';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Kilat';

  @override
  String get videoEditorEffectLensFlare => 'Silau kanta';

  @override
  String get videoEditorEffectPoliceLights => 'Lampu polis';

  @override
  String get videoEditorEffectAurora => 'Aurora';

  @override
  String get videoEditorEffectFirelight => 'Cahaya api';

  @override
  String get videoEditorEffectBlackLight => 'Lampu UV';

  @override
  String get videoEditorEffectInstantPhoto => 'Foto segera';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Skrin pecah';

  @override
  String get videoEditorEffectDigitalRain => 'Hujan digital';

  @override
  String get videoEditorEffectChalkboard => 'Papan hitam';

  @override
  String get videoEditorEffectUnderwater => 'Bawah air';

  @override
  String get videoEditorEffectBlackHole => 'Lohong hitam';

  @override
  String get videoEditorEffectInsectEye => 'Mata serangga';

  @override
  String get videoEditorEffectStarGlint => 'Kilauan bintang';

  @override
  String get videoEditorEffectTilt3d => 'Condong 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Tetingkap Beku';

  @override
  String get videoEditorEffectPixelDust => 'Debu Piksel';

  @override
  String get videoEditorEffectRobotVision => 'Penglihatan Robot';

  @override
  String get videoEditorEffectKnitted => 'Kait';

  @override
  String get videoEditorEffectLineRelief => 'Relief Garis';

  @override
  String get videoEditorEffectFunhouseMirror => 'Cermin Lucu';

  @override
  String get videoEditorEffectMirrorLake => 'Tasik Cermin';

  @override
  String get videoEditorEffectFrost => 'Bunga Ais';

  @override
  String get videoEditorEffectNeonFrame => 'Bingkai Neon';

  @override
  String get videoEditorEffectPassingCar => 'Kereta Lalu';

  @override
  String get videoEditorEffectPhotoRain => 'Hujan Foto';

  @override
  String get videoEditorEffectScratchArt => 'Seni Gores';

  @override
  String get videoEditorEffectVinyl => 'Piring Hitam';

  @override
  String get videoEditorEffectSandstorm => 'Ribut Pasir';

  @override
  String get videoEditorEffectSnow => 'Salji';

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
  String get videoEditorEffectBubbles => 'Buih';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Not muzik';

  @override
  String get videoEditorEffectStars => 'Bintang';

  @override
  String get videoEditorEffectFireflies => 'Kelip-kelip';

  @override
  String get videoEditorEffectEmbers => 'Bara';

  @override
  String get videoEditorEffectMoney => 'Duit';

  @override
  String get videoEditorEffectBalloons => 'Belon';

  @override
  String get videoEditorEffectEmojiRain => 'Hujan emoji';

  @override
  String get videoEditorEffectFireworks => 'Bunga api';

  @override
  String get videoEditorEffectFog => 'Kabus';

  @override
  String get videoEditorEffectButterflies => 'Rama-rama';

  @override
  String get videoEditorEffectFlames => 'Nyalaan api';

  @override
  String get videoEditorEffectShootingStars => 'Tahi bintang';

  @override
  String get videoEditorEffectPaperPlanes => 'Kapal terbang kertas';

  @override
  String get videoEditorEffectStreamers => 'Reben kertas';

  @override
  String get videoEditorEffectDandelions => 'Dandelion';

  @override
  String get videoEditorEffectBats => 'Kelawar';

  @override
  String get videoEditorEffectStarFlight => 'Penerbangan Bintang';

  @override
  String get videoEditorEffectColorPowder => 'Serbuk Warna';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-Shift';

  @override
  String get videoEditorEffectZoomBlur => 'Kabur Zum';

  @override
  String get videoEditorEffectSpinBlur => 'Kabur Putar';

  @override
  String get videoEditorEffectHandheldSway => 'Goyang Kamera Tangan';

  @override
  String get videoEditorEffectSpeedLines => 'Garis Laju';

  @override
  String get videoEditorEffectShockwave => 'Gelombang Kejutan';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Degupan Jantung';

  @override
  String get videoEditorEffectSlowZoom => 'Zum Perlahan';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Gelombang Tenaga';

  @override
  String get videoEditorEffectSmokeBurst => 'Letupan Asap';

  @override
  String get videoEditorEffectComic => 'Komik';

  @override
  String get videoEditorEffectSwirl => 'Pusaran';

  @override
  String get videoEditorEffectRipple => 'Riak';

  @override
  String get videoEditorEffectFlutedGlass => 'Kaca Beralur';

  @override
  String get videoEditorEffectFrostedGlass => 'Kaca Kabur';

  @override
  String get videoEditorEffectTunnel => 'Terowong';

  @override
  String get videoEditorEffectSpiralTunnel => 'Terowong Berpilin';

  @override
  String get videoEditorEffectHeatHaze => 'Logamaya';

  @override
  String get videoEditorEffectShatteredGlass => 'Kaca Pecah';

  @override
  String get videoEditorEffectTinyPlanet => 'Planet Kecil';

  @override
  String get videoEditorEffectEightBit => '8-Bit';

  @override
  String get videoEditorEffectAnaglyph => 'Cermin Mata 3D';

  @override
  String get videoEditorEffectCamcorder => 'Kamkoder';

  @override
  String get videoEditorEffectHandheld => 'Skrin Konsol Genggam';

  @override
  String get videoEditorEffectFilmBurn => 'Filem Terbakar';

  @override
  String get videoEditorEffectLedWall => 'Dinding LED';

  @override
  String get videoEditorEffectCctv => 'Kamera CCTV';

  @override
  String get videoEditorEffectRiso => 'Cetakan Riso';

  @override
  String get videoEditorEffectPopArt => 'Seni Pop';

  @override
  String get videoEditorEffectPaperCut => 'Potongan Kertas';

  @override
  String get videoEditorEffectCrossStitch => 'Sulaman Silang';

  @override
  String get videoEditorEffectBricks => 'Bongkah Binaan';

  @override
  String get videoEditorEffectWatercolor => 'Cat Air';

  @override
  String get videoEditorEffectOilPaint => 'Cat Minyak';

  @override
  String get videoEditorEffectPencilSketch => 'Lakaran Pensel';

  @override
  String get videoEditorEffectNeonEdges => 'Tepi Neon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Kaca Berwarna';

  @override
  String get videoEditorEffectThermal => 'Terma';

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
  String get videoEditorEffectTealOrange => 'Teal & Oren';

  @override
  String get videoEditorEffectWarmFilm => 'Filem Hangat';

  @override
  String get videoEditorEffectSlideFilm => 'Filem Slaid';

  @override
  String get videoEditorEffectCoolFilm => 'Filem Sejuk';

  @override
  String get videoEditorEffectMatte => 'Mat';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach Bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Proses Silang';

  @override
  String get videoEditorEffectGoldenHour => 'Waktu Keemasan';

  @override
  String get videoEditorEffectMoonlight => 'Cahaya Bulan';

  @override
  String get videoEditorEffectSilver => 'Perak';

  @override
  String get videoEditorEffectInfrared => 'Inframerah';

  @override
  String get videoEditorEffectHorror => 'Seram';

  @override
  String get videoEditorEffectColorSplash => 'Percikan Warna';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Kitaran pelangi';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Seni';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Herotan';

  @override
  String get videoEditorEffectCategoryLight => 'Cahaya';

  @override
  String get videoEditorEffectCategoryMotion => 'Gerakan';

  @override
  String get videoEditorEffectCategoryTime => 'Masa';

  @override
  String get videoEditorEffectCategoryParticles => 'Zarah';

  @override
  String get videoEditorEffectCategoryLooks => 'Rona';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Kegemaran';

  @override
  String get videoEditorEffectCategoryOnVideo => 'Dalam video ini';

  @override
  String get videoEditorEffectCategoryRecent => 'Terkini';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Tambah $effect ke kegemaran';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Buang $effect daripada kegemaran';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect ditambah ke kegemaran';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect dibuang daripada kegemaran';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Kegemaran anda tidak dapat dikemas kini. Cuba lagi.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Warna Pudar, Hitam ke Putih';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Kelembutan Tepi';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Bilangan Bar';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Bilangan Lipatan';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Kekuatan Kabur';

  @override
  String get videoEditorEffectShapeTvGlow => 'Saiz Cahaya';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Kehausan Filem';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Bentuk Blok, Segi Empat ke Jalur';

  @override
  String get videoEditorEffectShapePixelateSize => 'Saiz piksel';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Bilangan Bilah';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Bilangan Bilah';

  @override
  String get videoEditorEffectShapeInkDrops => 'Bilangan Titis Dakwat';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Saiz Gigi';

  @override
  String get videoEditorEffectShapeFogDensity => 'Ketebalan Wap';

  @override
  String get videoEditorEffectShapeWipes => 'Bilangan Sapuan';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Saiz Emping Salji';

  @override
  String get videoEditorEffectShapeCoinSize => 'Saiz syiling';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Saiz belon';

  @override
  String get videoEditorEffectShapeCloudSize => 'Saiz awan';

  @override
  String get videoEditorEffectShapePetalSize => 'Saiz kelopak';

  @override
  String get videoEditorEffectFadeIn => 'Muncul Perlahan';

  @override
  String get videoEditorEffectFadeOut => 'Pudar Perlahan';

  @override
  String get videoEditorEffectCircleOpen => 'Bulatan Buka';

  @override
  String get videoEditorEffectCircleClose => 'Bulatan Tutup';

  @override
  String get videoEditorEffectCinemaOpen => 'Pawagam Buka';

  @override
  String get videoEditorEffectCinemaClose => 'Pawagam Tutup';

  @override
  String get videoEditorEffectCurtainOpen => 'Tirai Buka';

  @override
  String get videoEditorEffectCurtainClose => 'Tirai Tutup';

  @override
  String get videoEditorEffectFocusIn => 'Jadi Fokus';

  @override
  String get videoEditorEffectFocusOut => 'Jadi Kabur';

  @override
  String get videoEditorEffectTvOn => 'TV Hidup';

  @override
  String get videoEditorEffectTvOff => 'TV Mati';

  @override
  String get videoEditorEffectCountdown => 'Kira Detik';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch Masuk';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch Keluar';

  @override
  String get videoEditorEffectPixelateIn => 'Piksel Masuk';

  @override
  String get videoEditorEffectPixelateOut => 'Piksel Keluar';

  @override
  String get videoEditorEffectShutterOpen => 'Pengatup Buka';

  @override
  String get videoEditorEffectShutterClose => 'Pengatup Tutup';

  @override
  String get videoEditorEffectBlindsOpen => 'Bidai Buka';

  @override
  String get videoEditorEffectBlindsClose => 'Bidai Tutup';

  @override
  String get videoEditorEffectEyesOpen => 'Mata Buka';

  @override
  String get videoEditorEffectEyesClose => 'Mata Tutup';

  @override
  String get videoEditorEffectInkIn => 'Dakwat Masuk';

  @override
  String get videoEditorEffectInkOut => 'Dakwat Keluar';

  @override
  String get videoEditorEffectZipperOpen => 'Zip Buka';

  @override
  String get videoEditorEffectZipperClose => 'Zip Tutup';

  @override
  String get videoEditorEffectBurnIn => 'Terbakar Masuk';

  @override
  String get videoEditorEffectBurnOut => 'Terbakar Keluar';

  @override
  String get videoEditorEffectFoggyGlass => 'Kaca Berwap';

  @override
  String get videoEditorEffectFoggedUp => 'Kaca Mula Berwap';

  @override
  String get videoEditorEffectSnowWiper => 'Pengelap Salji';

  @override
  String get videoEditorEffectSnowedIn => 'Diliputi Salji';

  @override
  String get videoEditorEffectDayNight => 'Siang dan Malam';

  @override
  String get videoEditorEffectFourSeasons => 'Empat Musim';

  @override
  String get videoEditorEffectCube => 'Kiub';

  @override
  String get videoEditorEffectBurningMotion => 'Gerakan Berapi';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mozek Emoji';

  @override
  String get videoEditorEffectSandDrawing => 'Lukisan Pasir';

  @override
  String get videoEditorEffectSnowCover => 'Selimut Salji';

  @override
  String get videoEditorEffectSparkler => 'Bunga Api Tangan';

  @override
  String get videoEditorEffectGhosts => 'Hantu';

  @override
  String get videoEditorEffectEndlessZoom => 'Zum Tanpa Henti';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Buku Contengan';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh Hati';

  @override
  String get videoEditorEffectConfettiCannon => 'Meriam Konfeti';

  @override
  String get videoEditorEffectScratchOff => 'Gores Buka';

  @override
  String get videoEditorEffectScratchCard => 'Kad Gores';

  @override
  String get videoEditorEffectBalloonsAway => 'Belon Terbang';

  @override
  String get videoEditorEffectBalloonWall => 'Dinding Belon';

  @override
  String get videoEditorEffectCloudsPart => 'Awan Buka';

  @override
  String get videoEditorEffectCloudsClose => 'Awan Tutup';

  @override
  String get videoEditorEffectPetalsAway => 'Kelopak Berterbangan';

  @override
  String get videoEditorEffectRosePetals => 'Kelopak Mawar';

  @override
  String get videoEditorFilterCategoryNatural => 'Semula jadi';

  @override
  String get videoEditorFilterCategoryVibrant => 'Terang';

  @override
  String get videoEditorFilterCategoryWarm => 'Hangat';

  @override
  String get videoEditorFilterCategoryCool => 'Sejuk';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintaj';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Hitam putih';

  @override
  String get videoEditorFilterCategoryTints => 'Warna';

  @override
  String get videoEditorEffectSearchHint => 'Cari kesan';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Tiada kesan ditemui. Cuba perkataan lain.';

  @override
  String get videoEditorFilterSearchHint => 'Cari penapis';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Tiada penapis ditemui. Cuba perkataan lain.';

  @override
  String get videoEditorPickerSearchClose => 'Tutup carian';

  @override
  String get videoEditorFilterSettingsOpen => 'Tetapan tapis';

  @override
  String get videoEditorFilterLightTitle => 'Cahaya';

  @override
  String get videoEditorFilterLightReset => 'Tetapkan semula cahaya';

  @override
  String get videoEditorFilterColorReset => 'Tetapkan semula warna';

  @override
  String get videoEditorFilterOverlayTitle => 'Tindanan';

  @override
  String get videoEditorFilterOverlayReset => 'Tetapkan semula tindanan';

  @override
  String get videoEditorFilterCastTitle => 'Rona warna';

  @override
  String get videoEditorFilterCastReset => 'Tetapkan semula rona warna';

  @override
  String get videoEditorFilterBalanceTitle => 'Imbangan warna';

  @override
  String get videoEditorFilterBalanceReset => 'Tetapkan semula imbangan warna';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Bilangan';

  @override
  String get videoEditorDropsSizeLabel => 'Saiz';

  @override
  String get videoEditorDropsSpeedLabel => 'Kelajuan';

  @override
  String get videoEditorDropsFrostLabel => 'Kabur';

  @override
  String get videoEditorDropsFringesLabel => 'Pinggir warna';

  @override
  String get videoEditorDropsShuffle => 'Kocok';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Satu kesan Masa atau Datamosh pada satu masa. Dua bersama akan kelihatan berbeza selepas dieksport, jadi kami menggantikan yang satu lagi di sini.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Satu kesan Masa atau Datamosh pada satu masa. Dua bersama akan kelihatan berbeza selepas dieksport.';

  @override
  String get videoEditorEffectsOnBeat => 'Ikut rentak';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Mencari rentak…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Tiada rentak yang tetap dalam bunyi ini';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Tambah muzik atau hidupkan bunyi klip';

  @override
  String get videoEditorEffectsFollowSound => 'Ikut bunyi';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Mati';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Semua';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Bes';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Tengah';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Tinggi';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Mendengar bunyi…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Bunyi tidak dapat dibaca, jadi kesan kekal sama';

  @override
  String get videoEditorEffectSettingsOpen => 'Tetapan kesan';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Tetapan: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds saat';
  }

  @override
  String get videoEditorEffectHitDuration => 'Tempoh';

  @override
  String get videoEditorEffectHitRepeat => 'Ulang';

  @override
  String get videoEditorEffectHitOnce =>
      'Sekali, di mana kesan bermula pada garis masa';

  @override
  String get videoEditorEffectHitInterval => 'Selang';

  @override
  String get videoEditorEffectLookTitle => 'Rupa';

  @override
  String get videoEditorEffectHitHorizontal => 'Kedudukan mendatar';

  @override
  String get videoEditorEffectHitVertical => 'Kedudukan menegak';

  @override
  String get videoEditorEffectHitReach => 'Jangkauan';

  @override
  String get videoEditorEffectHitShake => 'Gegaran';

  @override
  String get videoEditorEffectHitPunch => 'Hentakan zum';

  @override
  String get videoEditorEffectLookReset => 'Tetapkan semula rupa';

  @override
  String get videoEditorEffectTimingTitle => 'Masa';

  @override
  String get videoEditorEffectTimingReset => 'Tetapkan semula masa';

  @override
  String get videoEditorEffectMotionTitle => 'Pergerakan';

  @override
  String get videoEditorEffectMotionReset => 'Tetapkan semula pergerakan';

  @override
  String get videoEditorEffectSettingFocus => 'Fokus';

  @override
  String get videoEditorEffectSettingWidth => 'Lebar';

  @override
  String get videoEditorEffectSettingDirection => 'Arah';

  @override
  String get videoEditorEffectSettingHorizontal => 'Mendatar';

  @override
  String get videoEditorEffectSettingVertical => 'Menegak';

  @override
  String get videoEditorEffectSettingClockwise => 'Ikut arah jam';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Lawan arah jam';

  @override
  String get videoEditorEffectSettingZoomIn => 'Zum masuk';

  @override
  String get videoEditorEffectSettingZoomOut => 'Zum keluar';

  @override
  String get videoEditorEffectSettingSpacing => 'Jarak';

  @override
  String get videoEditorEffectSettingAngle => 'Sudut';

  @override
  String get videoEditorEffectSettingHue => 'Rona';

  @override
  String get videoEditorEffectSettingLength => 'Panjang';

  @override
  String get videoEditorEffectSettingSensitivity => 'Kepekaan';

  @override
  String get videoEditorEffectSettingPosition => 'Kedudukan';

  @override
  String get videoEditorEffectSettingWind => 'Angin';

  @override
  String get videoEditorEffectSettingDotSize => 'Saiz titik';

  @override
  String get videoEditorEffectSettingOutline => 'Garis luar';

  @override
  String get videoEditorEffectSettingDepth => 'Kedalaman';

  @override
  String get videoEditorEffectSettingLevels => 'Tahap';

  @override
  String get videoEditorEffectSettingPixelSize => 'Saiz piksel';

  @override
  String get videoEditorEffectSettingOffset => 'Anjakan';

  @override
  String get videoEditorEffectSettingBrushSize => 'Saiz berus';

  @override
  String get videoEditorEffectSettingDensity => 'Ketumpatan';

  @override
  String get videoEditorEffectSettingGrain => 'Butiran';

  @override
  String get videoEditorEffectSettingGrid => 'Grid';

  @override
  String get videoEditorEffectSettingLayers => 'Lapisan';

  @override
  String get videoEditorEffectSettingShadow => 'Bayang';

  @override
  String get videoEditorEffectSettingFirstInk => 'Dakwat pertama';

  @override
  String get videoEditorEffectSettingSecondInk => 'Dakwat kedua';

  @override
  String get videoEditorEffectSettingLeftLight => 'Lampu kiri';

  @override
  String get videoEditorEffectSettingRightLight => 'Lampu kanan';

  @override
  String get videoEditorEffectSettingColors => 'Warna';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Asal';

  @override
  String get videoEditorEffectSettingSingleColor => 'Satu warna';

  @override
  String get videoEditorEffectSettingDelay => 'Lengah';

  @override
  String get videoEditorEffectSettingDown => 'Ke bawah';

  @override
  String get videoEditorEffectSettingUp => 'Ke atas';

  @override
  String get videoEditorEffectSettingRight => 'Ke kanan';

  @override
  String get videoEditorEffectSettingLeft => 'Ke kiri';

  @override
  String get videoEditorEffectSettingFrequency => 'Kekerapan';

  @override
  String get videoEditorEffectSettingDistance => 'Jarak';

  @override
  String get videoEditorEffectSettingScanlines => 'Garisan imbasan';

  @override
  String get videoEditorEffectSettingGrainSize => 'Saiz butiran';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Kerlipan';

  @override
  String get videoEditorEffectSettingGlow => 'Sinaran';

  @override
  String get videoEditorEffectSettingVignette => 'Vignet';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Panjang gelombang';

  @override
  String get videoEditorEffectSettingRecLight => 'REC berkelip';

  @override
  String get videoEditorEffectSettingDateStamp => 'Cop tarikh';

  @override
  String get videoEditorEffectSettingDate => 'Tarikh';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Masa';

  @override
  String get videoEditorEffectSettingLightShade => 'Warna cerah';

  @override
  String get videoEditorEffectSettingDarkShade => 'Warna gelap';

  @override
  String get videoEditorEffectSettingRange => 'Julat';

  @override
  String get videoEditorEffectSettingSoftness => 'Kelembutan';

  @override
  String get videoEditorEffectSettingShape => 'Bentuk';

  @override
  String get videoEditorEffectSettingLoop => 'Infiniti';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Lebih banyak emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Kecondongan';

  @override
  String get videoEditorEffectSettingStrength => 'Kekuatan';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect ikut rentak';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Buka penyunting pelarasan';

  @override
  String get videoEditorTuneBrightness => 'Kecerahan';

  @override
  String get videoEditorTuneContrast => 'Kontras';

  @override
  String get videoEditorTuneSaturation => 'Ketepuan';

  @override
  String get videoEditorTuneExposure => 'Pendedahan';

  @override
  String get videoEditorTuneHue => 'Rona';

  @override
  String get videoEditorTuneTemperature => 'Suhu';

  @override
  String get videoEditorTuneTint => 'Ton';

  @override
  String get videoEditorTuneFade => 'Pudar';

  @override
  String get videoEditorTuneHighlights => 'Serlahan';

  @override
  String get videoEditorTuneShadows => 'Bayang';

  @override
  String get videoEditorTuneVibrance => 'Kerancakan';

  @override
  String get videoEditorTuneSharpen => 'Ketajaman';

  @override
  String get videoEditorTuneColor => 'Warna';

  @override
  String get videoEditorTuneCurve => 'Lengkung';

  @override
  String get videoEditorTuneLightness => 'Luminans';

  @override
  String get videoEditorTuneColorRed => 'Merah';

  @override
  String get videoEditorTuneColorOrange => 'Oren';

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
  String get videoEditorTuneCurveMidtones => 'Ton tengah';

  @override
  String get videoEditorTuneCurveWhites => 'Putih';

  @override
  String get videoEditorTuneChanged => 'Diubah';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Tambah';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Buka Pustaka';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Buka penyunting audio';

  @override
  String get videoEditorCaptionsLabel => 'Sarikata';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'Buka penyunting sarikata';

  @override
  String get videoEditorCaptionsStyleTab => 'Gaya';

  @override
  String get videoEditorCaptionsCcOnly => 'CC sahaja';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Penonton boleh menghidupkan dan mematikan sarikata.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Sarikata menjadi sebahagian daripada video dan sentiasa kelihatan.';

  @override
  String get videoEditorCaptionsCueStart => 'Mula';

  @override
  String get videoEditorCaptionsCueEnd => 'Tamat';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel =>
      'Kedudukan dalam video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Tersuai';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Gaya tersuai';

  @override
  String get videoEditorCaptionsCustomApply => 'Gunakan';

  @override
  String get videoEditorCaptionsCustomFont => 'Fon';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Warna teks';

  @override
  String get videoEditorCaptionsCustomBackground => 'Latar belakang';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Warna latar belakang';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Warna serlahan';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animasi';

  @override
  String get videoEditorCaptionsAnimationNone => 'Tiada';

  @override
  String get videoEditorCaptionsAnimationFade => 'Pudar';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Spring';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Sarikata';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Mendengar pertuturan…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Menukarkan audio anda kepada cadangan sarikata.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Sarikata sudah sedia';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'Kami tidak dapat mendengar sebarang pertuturan';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Anda masih boleh menulis sarikata sendiri.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Pengecaman pertuturan tidak tersedia pada peranti ini';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Anda boleh menulis sarikata sendiri.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Pengecaman pertuturan tidak dibenarkan';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Dayakannya dalam Tetapan atau tulis sarikata sendiri.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Transkripsi tidak berjaya kali ini';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Anda boleh menulis sarikata sendiri.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Tulis sarikata sendiri';

  @override
  String get videoEditorCaptionsAddCue => 'Tambah sarikata';

  @override
  String get videoEditorCaptionsCueTextHint => 'Teks sarikata';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Alih keluar semua sarikata';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle =>
      'Alih keluar sarikata?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Semua teks dan masa sarikata akan hilang.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Tutup penyunting sarikata';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Sahkan sarikata';

  @override
  String get videoEditorCaptionsPresetTitle => 'Gaya sarikata';

  @override
  String get videoEditorCaptionsPresetSaved => 'Disimpan';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Gaya disimpan';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Simpan gaya semasa';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Belum ada yang disimpan. Cipta gaya tersuai, simpan di sini, dan gunakan semula rupa itu dalam video seterusnya.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Gaya yang anda simpan tidak dapat dimuatkan.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nama gaya';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Simpan gaya';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Simpan';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Namakan semula gaya';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Namakan semula';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Padam “$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Sari kata yang sudah menggunakan gaya ini mengekalkan rupanya.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Gunakan $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Pilihan lain untuk $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Seret untuk menyusun semula $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Disimpan sebagai “$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Gaya tidak dapat disimpan.';

  @override
  String get videoEditorTitleStylesLabel => 'Gaya';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Gaya tersimpan untuk teks ini';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Belum ada yang disimpan. Gayakan teks anda mengikut citarasa, simpan di sini, dan gunakan semula rupa itu dalam video seterusnya.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Teks yang sudah menggunakan gaya ini mengekalkan rupanya.';

  @override
  String get videoEditorEffectStylesTitle => 'Gaya kesan';

  @override
  String get videoEditorEffectStylesReadyMade => 'Sedia digunakan';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Video Rumah';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Filem Bisu';

  @override
  String get videoEditorEffectStyleDaydream => 'Lamunan';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Senja Emas';

  @override
  String get videoEditorEffectStyleClubNight => 'Malam Kelab';

  @override
  String get videoEditorEffectStyleNeonRain => 'Hujan Neon';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Malam Berhantu';

  @override
  String get videoEditorEffectStyleComicAction => 'Aksi Komik';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'Simpan kesan video ini';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Menggunakan gaya akan menggantikan kesan video ini. Gunakan Buat Asal untuk mengembalikannya.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Tambah kesan pada video ini dahulu, kemudian simpan rupanya di sini.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Belum ada yang disimpan. Simpan gabungan kesan anda di sini dan berikan video seterusnya rupa yang sama dengan satu ketikan.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Video yang sudah menggunakan gaya ini mengekalkan kesannya.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klasik';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsPresetPop => 'Pop';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zum';

  @override
  String get videoEditorCaptionsPresetSpring => 'Spring';

  @override
  String get videoEditorCaptionsPresetMono => 'Mono';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Tajuk';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Mesin Taip';

  @override
  String get videoEditorCaptionsPresetMarker => 'Penanda';

  @override
  String get videoEditorCaptionsPresetScript => 'Skrip';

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
  String get videoEditorCaptionsPresetOcean => 'Lautan';

  @override
  String get videoEditorCaptionsPresetSunny => 'Cerah';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Tulisan Tangan';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Setem';

  @override
  String get videoEditorCaptionsPresetOutline => 'Garis luar';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Sorotan';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimal';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Penyerlah';

  @override
  String get videoEditorCaptionsPresetGlow => 'Cahaya';

  @override
  String get videoEditorCaptionsPresetComic => 'Komik';

  @override
  String get videoEditorCaptionsPresetCandy => 'Gula-gula';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arked';

  @override
  String get videoEditorCaptionsPresetCinema => 'Pawagam';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Kotak perkataan';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Perkataan timbul';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Nyanyi bersama';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Satu perkataan';

  @override
  String get videoEditorCaptionsPresetTyping => 'Menaip';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Pawagam kuning';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Buka penyunting teks';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Buka penyunting lukisan';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Kaburkan atau pikselkan sebahagian video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Buka penyunting penapis';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Buka penyunting pelekat';

  @override
  String get videoEditorAudioVisualizerLabel => 'Visualizer';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Tambah visualizer yang bergerak mengikut bunyi';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Warna visualizer';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Bar';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Cermin';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Gelombang';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Bulatan';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Suara';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Blok';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Gelembung';

  @override
  String get videoEditorAudioVisualizerAdd => 'Tambah visualizer';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Kepadatan';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Kurang';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Lebih';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reaksi';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Tenang';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Rancak';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Lebar bar';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Nipis';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Lebar';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Rentak contoh';

  @override
  String get videoEditorSaveDraftTitle => 'Simpan draf anda?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Simpan suntingan anda untuk kemudian, atau buangnya dan tinggalkan penyunting.';

  @override
  String get videoEditorSaveDraftButton => 'Simpan draf';

  @override
  String get videoEditorDiscardChangesButton => 'Buang perubahan';

  @override
  String get videoEditorKeepEditingButton => 'Terus menyunting';

  @override
  String get videoEditorDeleteLayerDropZone => 'Zon lepas padam lapisan';

  @override
  String get videoEditorReleaseToDeleteLayer =>
      'Lepaskan untuk memadam lapisan';

  @override
  String get videoEditorDoneLabel => 'Siap';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Main atau jeda video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Kedudukan pemisahan tidak sah. Kedua-dua klip mestilah sekurang-kurangnya ${minDurationMs}ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Simpan klip dipilih';

  @override
  String get videoEditorSaveClip => 'Simpan klip';

  @override
  String get videoEditorClipSavedSuccess => 'Klip disimpan ke pustaka';

  @override
  String get videoEditorClipSaveFailed => 'Gagal menyimpan klip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Pemilih warna';

  @override
  String get videoEditorUndoSemanticLabel => 'Buat Asal';

  @override
  String get videoEditorRedoSemanticLabel => 'Buat Semula';

  @override
  String get videoEditorTextColorSemanticLabel => 'Warna teks';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Penjajaran teks';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Latar belakang teks';

  @override
  String get videoEditorTextDontWrap => 'Jangan balut teks';

  @override
  String get videoEditorTextWrapAtEdges => 'Balut teks di tepi';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Gaya teks';

  @override
  String get videoEditorTextOutline => 'Garis luar';

  @override
  String get videoEditorTextOutlineThickness => 'Ketebalan garis luar';

  @override
  String get videoEditorTextOutlineColor => 'Warna garis luar';

  @override
  String get videoEditorTextShadow => 'Bayang';

  @override
  String get videoEditorTextShadowStrength => 'Kekuatan bayang';

  @override
  String get videoEditorTextShadowColor => 'Warna bayang';

  @override
  String get videoEditorTextLook => 'Kesan';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Kilauan';

  @override
  String get videoEditorTextLookHollow => 'Berongga';

  @override
  String get videoEditorTextLookChrome => 'Krom';

  @override
  String get videoEditorTextLookBreathe => 'Nafas';

  @override
  String get videoEditorTextLookEclipse => 'Gerhana';

  @override
  String get videoEditorTextLookOnFire => 'Terbakar';

  @override
  String get videoEditorTextLookGold => 'Emas';

  @override
  String get videoEditorTextLookFillUp => 'Mengisi';

  @override
  String get videoEditorTextLookDrip => 'Menitis';

  @override
  String get videoEditorTextLookPixel => 'Piksel';

  @override
  String get videoEditorTextLookJelly => 'Jeli';

  @override
  String get videoEditorTextLookZoomTrail => 'Jejak zum';

  @override
  String get videoEditorTextLookSnowedIn => 'Bersalji';

  @override
  String get videoEditorTextLookDancing => 'Menari';

  @override
  String get videoEditorTextLookScramble => 'Rawak';

  @override
  String get videoEditorTextLookLava => 'Lava';

  @override
  String get videoEditorTextLookCodeRain => 'Hujan kod';

  @override
  String get videoEditorTextLookSplitFlap => 'Papan';

  @override
  String get videoEditorTextLookEarthquake => 'Gempa bumi';

  @override
  String get videoEditorTextLookShatter => 'Serpihan';

  @override
  String get videoEditorTextLookCoinFlip => 'Syiling';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Bergantung';

  @override
  String get videoEditorTextLookRansomNote => 'Keratan';

  @override
  String get videoEditorTextLookMagnifier => 'Kanta';

  @override
  String get videoEditorTextLookLeopard => 'Harimau bintang';

  @override
  String get videoEditorTextLookDiscoBall => 'Bola disko';

  @override
  String get videoEditorTextLookSprayPaint => 'Cat sembur';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Berjatuhan';

  @override
  String get videoEditorTextLookBlownAway => 'Ditiup angin';

  @override
  String get videoEditorTextLookGooglyEyes => 'Mata bergoyang';

  @override
  String get videoEditorTextLookLittleLegs => 'Kaki kecil';

  @override
  String get videoEditorTextLookRedacted => 'Dihitamkan';

  @override
  String get videoEditorTextLookClouds => 'Awan';

  @override
  String get videoEditorTextLookWordTiles => 'Jubin huruf';

  @override
  String get videoEditorTextLookSparkler => 'Bunga api';

  @override
  String get videoEditorTextLookContourLines => 'Garis kontur';

  @override
  String get videoEditorTextLookSlotMachine => 'Mesin slot';

  @override
  String get videoEditorTextLookPopcorn => 'Bertih jagung';

  @override
  String get videoEditorTextLookWhirlwind => 'Puting beliung';

  @override
  String get videoEditorTextLookParachutes => 'Payung terjun';

  @override
  String get videoEditorTextLookStrength => 'Kekuatan kesan';

  @override
  String get videoEditorTextLineHeight => 'Ketinggian baris';

  @override
  String get videoEditorTextLetterSpacing => 'Jarak huruf';

  @override
  String get videoEditorTextBold => 'Tebal';

  @override
  String get videoEditorTextItalic => 'Condong';

  @override
  String get videoEditorTextUnderline => 'Garis bawah';

  @override
  String get videoEditorTextStrikethrough => 'Garis lorek';

  @override
  String get videoEditorTextUppercase => 'Huruf besar semua';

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
  String get videoEditorTextFillSolid => 'Padu';

  @override
  String get videoEditorTextFillGradient => 'Gradien';

  @override
  String get videoEditorTextGradientPresets => 'Pratetap';

  @override
  String get videoEditorTextGradientColors => 'Warna';

  @override
  String get videoEditorTextGradientAddColor => 'Tambah warna';

  @override
  String get videoEditorTextGradientRemoveColor => 'Buang warna terakhir';

  @override
  String get videoEditorTextGradientSunset => 'Matahari terbenam';

  @override
  String get videoEditorTextGradientOcean => 'Lautan';

  @override
  String get videoEditorTextGradientRainbow => 'Pelangi';

  @override
  String get videoEditorTextGradientMint => 'Pudina';

  @override
  String get videoEditorTextGradientCandy => 'Gula-gula';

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
  String get videoEditorFontSemanticLabel => 'Fon';

  @override
  String get videoEditorFontCategorySans => 'Sans serif';

  @override
  String get videoEditorFontCategoryHeadline => 'Tajuk';

  @override
  String get videoEditorFontCategoryScript => 'Tulisan tangan & kaligrafi';

  @override
  String get videoEditorFontCategorySerif => 'Serif';

  @override
  String get videoEditorFontCategoryEffect => 'Garis luar & kesan';

  @override
  String get videoEditorFontCategoryMono => 'Mono & tech';

  @override
  String get videoEditorFontCategoryThemed => 'Bertema';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Sistem tulisan lain';

  @override
  String get videoEditorStickerCategoryParty => 'Parti & Muzik';

  @override
  String get videoEditorStickerCategoryHands => 'Tangan & Wajah';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro & Teknologi';

  @override
  String get videoEditorStickerCategoryTravel => 'Sukan & Pelancongan';

  @override
  String get videoEditorStickerCategorySigns => 'Papan Tanda';

  @override
  String get videoEditorStickerCategoryEveryday => 'Harian & Kecantikan';

  @override
  String get videoEditorNoStickersFound => 'Tiada pelekat ditemui';

  @override
  String get videoEditorNoStickersAvailable => 'Tiada pelekat tersedia';

  @override
  String get videoEditorFailedLoadStickers => 'Gagal memuatkan pelekat';

  @override
  String get videoEditorVoiceOverLabel => 'Suara latar';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Rakaman $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Rakam suara latar';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Mula merakam';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Berhenti merakam';

  @override
  String get videoEditorVoiceOverHint =>
      'Ketik untuk merakam. Tambah seberapa banyak take yang anda suka.';

  @override
  String get videoEditorCensorHint =>
      'Seret di atas bahagian yang anda mahu sembunyikan.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rakaman',
      one: '1 rakaman',
      zero: 'Belum ada rakaman',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Padam rakaman terakhir';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Akses mikrofon diperlukan';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Benarkan akses mikrofon untuk merakam suara latar.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Buka tetapan';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Rakaman bermula';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Rakaman disimpan';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Rakaman lebih panjang daripada video anda';

  @override
  String get videoEditorPlaySemanticLabel => 'Main';

  @override
  String get videoEditorPauseSemanticLabel => 'Jeda';

  @override
  String get videoEditorVolumeSemanticLabel => 'Laras volum';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Volum $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Luncur untuk melaras';

  @override
  String get videoEditorDetachLabel => 'Tanggalkan';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Tanggalkan klip dipilih daripada garis masa';

  @override
  String get videoEditorDetachTitle => 'Tanggalkan klip';

  @override
  String get videoEditorDetachDescription =>
      'Klip berpindah ke kanvas, dan anda boleh meletakkannya di mana-mana. Apa yang mengambil tempatnya pada garis masa?';

  @override
  String get videoEditorDetachReplaceRemove => 'Tiada';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Tutup ruang itu – semua selepasnya bermula lebih awal.';

  @override
  String get videoEditorDetachReplaceColor => 'Warna';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Menahan satu warna selama klip itu berjalan.';

  @override
  String get videoEditorDetachReplaceImage => 'Foto';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Ambil foto untuk menahan tempatnya.';

  @override
  String get videoEditorDetachedClipLabel => 'Klip ditanggalkan';

  @override
  String get videoEditorDetachProgressLabel => 'Meleraikan klip anda…';

  @override
  String get videoEditorDetachFailed =>
      'Klip itu tidak dapat ditanggalkan. Garis masa anda tidak berubah.';

  @override
  String get videoEditorFreezeFrameLabel => 'Bekukan';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Bekukan bingkai di bawah kepala main';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Membekukan bingkai…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Bingkai itu tidak dapat dibekukan. Garis masa anda tidak berubah.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Alihkan kepala main ke klip yang dipilih untuk membekukan bingkai.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Foto itu tidak dapat dimuatkan.';

  @override
  String get videoEditorReattachLabel => 'Kembalikan';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Kembalikan klip dipilih ke garis masa';

  @override
  String get videoEditorBackdropLabel => 'Latar';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Tukar latar yang menahan tempat ini';

  @override
  String get videoEditorBackdropTitle => 'Tukar latar';

  @override
  String get videoEditorBackdropDescription =>
      'Tempat ini menahan satu gambar pegun selama klip yang anda tanggalkan itu berjalan. Apa yang patut ditunjukkan?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Pilih satu warna, atau ubah warna yang ada sekarang.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Ambil foto baharu untuk menahan tempatnya.';

  @override
  String get videoEditorBackdropProgressLabel => 'Menukar latar…';

  @override
  String get videoEditorBackdropFailed =>
      'Latar itu tidak dapat ditukar. Tempatnya kekal dengan yang lama.';

  @override
  String get videoEditorChromaKeyLabel => 'Topeng warna';

  @override
  String get videoEditorChromaKeyTitle => 'Topeng warna';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Sediakan topeng warna untuk klip ini';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Buang perubahan topeng warna';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Gunakan topeng warna';

  @override
  String get videoEditorOpacityLabel => 'Kelegapan';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Tetapkan tahap lutsinar lapisan yang dipilih';

  @override
  String get videoEditorBlendLabel => 'Adun';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Adunkan lapisan yang dipilih dengan video di bawahnya';

  @override
  String get videoEditorBlendModeNormal => 'Biasa';

  @override
  String get videoEditorBlendModeMultiply => 'Darab';

  @override
  String get videoEditorBlendModeScreen => 'Skrin';

  @override
  String get videoEditorBlendModeOverlay => 'Tindihan';

  @override
  String get videoEditorBlendModeSoftLight => 'Cahaya lembut';

  @override
  String get videoEditorBlendModeDarken => 'Gelapkan';

  @override
  String get videoEditorBlendModeLighten => 'Cerahkan';

  @override
  String get videoEditorBlendModeAdd => 'Tambah';

  @override
  String get videoEditorBlendModeDifference => 'Beza';

  @override
  String get videoEditorShapeMaskLabel => 'Topeng bentuk';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Tunjukkan item yang dipilih di dalam bentuk';

  @override
  String get videoEditorShapeMaskHint =>
      'Seret untuk mengalihkan bentuk. Cubit untuk mengubah saiz atau memutarnya, atau seret pemegang untuk meregangkannya.';

  @override
  String get videoEditorShapeMaskNone => 'Tiada';

  @override
  String get videoEditorShapeMaskCustom => 'Tersuai';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Ketik untuk meletakkan titik di sekeliling kawasan.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Ketik titik pertama untuk menutup bentuk.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Seret titik untuk mengalihkannya. Seret bulatan kecil untuk menambah titik.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Padam titik';

  @override
  String get videoEditorShapeMaskCircle => 'Bulatan';

  @override
  String get videoEditorShapeMaskRectangle => 'Segi empat tepat';

  @override
  String get videoEditorShapeMaskHeart => 'Hati';

  @override
  String get videoEditorShapeMaskStar => 'Bintang';

  @override
  String get videoEditorShapeMaskTriangle => 'Segi tiga';

  @override
  String get videoEditorShapeMaskDiamond => 'Wajik';

  @override
  String get videoEditorShapeMaskHexagon => 'Segi enam';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Gelembung';

  @override
  String get videoEditorShapeMaskLinear => 'Linear';

  @override
  String get videoEditorShapeMaskInvert => 'Songsangkan';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Kelembutan';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Tajam';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Lembut';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Penjuru';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Bersegi';

  @override
  String get videoEditorShapeMaskCornersRound => 'Bulat';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Tambah bingkai kunci, alihkan kepala main, kemudian buka semula topeng untuk mengalihkan, mengubah saiz, memutar atau melembutkan bentuk. Bentuk meluncur dari bingkai kunci ke bingkai kunci.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Edit bingkai kunci topeng bentuk';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Latar belakang';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Kesan automatik';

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
      'Berapa banyak warna itu yang hilang';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Tepi lembut';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Melembutkan potongan supaya rambut tidak bergerigi';

  @override
  String get videoEditorChromaKeySpillLabel => 'Buang rona';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Menarik keluar rona warna itu daripada subjek anda';

  @override
  String get videoEditorChromaKeyFineTune => 'Penalaan halus';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Ganti dengan';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Tiada';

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
      'Apa sahaja di belakang klip akan kelihatan menembusinya.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Mahu tukar latar belakang? Warna terang atau dinding putih yang diterangi sekata boleh digunakan, asalkan ia memenuhi bingkai dan anda tidak memakai warna itu.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Tiada satu warna sekata di tepi bingkai. Pilih warnanya secara manual.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Membaca klip mengambil masa terlalu lama. Cuba Kesan automatik sekali lagi, atau pilih warnanya secara manual.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Ketik warna yang anda mahu buang';

  @override
  String get videoEditorChromaKeyDetecting => 'Mencari warna untuk dibuang…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Pilih klip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Pustaka anda kosong. Simpan klip dahulu, kemudian gunakannya sebagai latar.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Imej itu tidak dapat dimuatkan.';

  @override
  String get videoEditorChromaKeyRemove => 'Alih keluar topeng warna';

  @override
  String get videoEditorChromaKeyFailed =>
      'Topeng warna tidak dapat digunakan. Klip anda tidak berubah.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Topeng warna tidak dapat dialih keluar. Klip anda tidak berubah.';

  @override
  String get videoEditorChromaKeyApplying => 'Menggunakan topeng warna…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Peranti ini tidak dapat menunjukkan pratonton langsung. Tetapan anda tetap digunakan semasa eksport.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Klip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Padam';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => 'Padam item dipilih';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Bingkai setiap imej';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bingkai',
      one: '1 bingkai',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Bingkai';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count bingkai setiap imej';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Bingkai stop-motion $position daripada $total';
  }

  @override
  String get videoEditorEditLabel => 'Sunting';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'Sunting item dipilih';

  @override
  String get videoEditorDuplicateLabel => 'Duplikasi';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplikasi item dipilih';

  @override
  String get videoEditorCombineLabel => 'Gabungkan';

  @override
  String get videoEditorSeparateLabel => 'Leraikan';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Leraikan lukisan kepada strok-stroknya';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Gabungkan lukisan dipilih menjadi satu lapisan';

  @override
  String get videoEditorSplitLabel => 'Pisahkan';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Pisahkan klip dipilih';

  @override
  String get videoEditorExtractAudioLabel => 'Ekstrak Audio';

  @override
  String get videoEditorClipAudioTitle => 'Audio Klip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Ekstrak audio daripada klip dan senyapkan yang asal';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Tidak dapat mengekstrak audio: klip tidak tersedia secara setempat.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Tidak dapat mengekstrak audio. Sila cuba lagi.';

  @override
  String get videoEditorSpeedLabel => 'Kelajuan';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Tetapkan kelajuan main balik untuk klip dipilih';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Tetapkan kelajuan main balik untuk bunyi dipilih';

  @override
  String get videoEditorReverseLabel => 'Songsang';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Togol main balik songsang untuk klip dipilih';

  @override
  String get videoEditorReverseProgressLabel =>
      'Sebentar, kami sedang menyongsangkan klip anda';

  @override
  String get videoEditorTransformLabel => 'Ubah bentuk';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Pangkas, putar atau terbalikkan klip dipilih';

  @override
  String get videoEditorTransformProgressLabel =>
      'Sebentar, kami sedang mengubah bentuk klip anda';

  @override
  String get videoEditorTransformFailed =>
      'Tidak dapat mengubah bentuk klip. Sila cuba lagi.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Tidak dapat mengubah bentuk: klip tidak tersedia secara setempat.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Pangkas, putar atau balikkan bingkai dipilih';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Sekejap, kami sedang mengubah bingkai anda';

  @override
  String get videoEditorTransformFrameFailed =>
      'Bingkai tidak dapat diubah. Sila cuba lagi.';

  @override
  String get videoEditorTransformRotateLabel => 'Putar';

  @override
  String get videoEditorTransformFlipLabel => 'Terbalikkan';

  @override
  String get videoEditorTransformResetLabel => 'Tetapkan semula';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Gunakan ubah bentuk';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'Batalkan ubah bentuk';

  @override
  String get videoEditorTransformPlayLabel => 'Main';

  @override
  String get videoEditorTransformPauseLabel => 'Jeda';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Tidak dapat menyongsangkan: klip tidak tersedia secara setempat.';

  @override
  String get videoEditorReverseFailed =>
      'Tidak dapat menyongsangkan klip. Sila cuba lagi.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Togol bumerang untuk klip dipilih';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Jadikan klip dipilih satu bumerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Sebentar, kami sedang membuat bumerang anda';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Bumerang memainkan rakaman anda dua kali. Pangkas dahulu kepada $seconds s atau kurang.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Tidak dapat membuat bumerang: klip tidak tersedia secara setempat.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Rakaman asal sudah tiada, jadi klip ini kekal sebagai bumerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Tidak dapat membuat bumerang. Sila cuba lagi.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilkan';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Togol penstabilan untuk klip dipilih';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Sebentar, kami sedang menstabilkan klip anda';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Zum masuk sedikit untuk menstabilkan rakaman.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Sebentar, kami sedang mengembalikan versi asal';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Tidak dapat menstabilkan: klip tidak tersedia secara setempat.';

  @override
  String get videoEditorStabilizeFailed =>
      'Tidak dapat menstabilkan klip. Sila cuba lagi.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Rakaman asal sudah tiada, jadi klip ini kekal distabilkan.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Tidak dapat mematikan penstabilan. Sila cuba lagi.';

  @override
  String get videoEditorSpeedSheetTitle => 'Kelajuan Klip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Kelajuan Bunyi';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Kelajuan $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Malar';

  @override
  String get videoEditorSpeedModeCurve => 'Lengkung';

  @override
  String get videoEditorSpeedSmoothTitle => 'Gerak perlahan lancar';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Menggabungkan bingkai supaya gerak perlahan mengalir. Gerakan pantas boleh meninggalkan bayang.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Perlahankan klip di bawah 1× untuk melancarkannya.';

  @override
  String get videoEditorSpeedCurveCustom => 'Tersuai';

  @override
  String get videoEditorSpeedCurveMontage => 'Montaj';

  @override
  String get videoEditorSpeedCurveHero => 'Wira';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Masuk pantas';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Keluar pantas';

  @override
  String get videoEditorSpeedCurveHint =>
      'Seret titik ke atas untuk mempercepat, ke bawah untuk memperlahan';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Titik kelajuan $index daripada $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Dimainkan selama $seconds saat';
  }

  @override
  String get videoEditorFadeLabel => 'Pudar';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Tetapkan masuk dan keluar perlahan untuk bunyi dipilih';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Tetapkan masuk dan keluar perlahan untuk kesan dipilih';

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
      'Perlahankan bunyi yang dipilih semasa seseorang bercakap';

  @override
  String get videoEditorFitClipsLabel => 'Sesuaikan klip';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Sesuaikan klip dengan bunyi ini';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Lepaskan klip daripada bunyi ini';

  @override
  String get videoEditorClipsFitToSound =>
      'Klip kini sepadan dengan bunyi. Jika anda memangkas satu, yang lain akan menyesuaikan.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Klip dilepaskan daripada bunyi.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Terlalu banyak klip untuk bunyi ini.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Klip dikunci pada bunyi ini';

  @override
  String get videoEditorDuckingSheetTitle => 'Beri ruang untuk suara';

  @override
  String get videoEditorDuckingSwitchLabel =>
      'Perlahankan semasa seseorang bercakap';

  @override
  String get videoEditorDuckingDescription =>
      'Menjadi perlahan setiap kali suara latar bercakap, kemudian kembali semula.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Rakam suara latar dan bunyi ini akan menjadi perlahan setiap kali anda bercakap.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Berapa banyak lebih perlahan';

  @override
  String get videoEditorVoiceEffectLabel => 'Suara';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Tambah kesan vokal pada bunyi yang dipilih';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Kesan vokal';

  @override
  String get videoEditorVoiceEffectOriginal => 'Asal';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Tupai';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Garau';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Gema';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Pembesar suara';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Bawah air';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Nada';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Sama seperti dirakam';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Tinggi dan nyaring';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Rendah dan gagah';

  @override
  String get videoEditorVoiceEffectRobotDescription =>
      'Mendatar dan seperti logam';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'Melantun berulang kali';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Bergema seperti di dewan besar';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Nipis, seperti telefon lama';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Kuat dan serak';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Tenggelam dan beralun';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Perlahan, rendah dan mengasyikkan';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Kurangkan bising';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Membuang desisan, bunyi kipas dan bunyi bilik';

  @override
  String get videoEditorVoiceEffectApplying => 'Menggunakan kesan vokal';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Tidak dapat menukar suara. Cuba lagi.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Tukar bes, pertengahan dan trebel klip yang dipilih';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Tukar bes, pertengahan dan trebel bunyi yang dipilih';

  @override
  String get videoEditorEqualizerSheetTitle => 'Equalizer';

  @override
  String get videoEditorEqualizerVoice => 'Suara jelas';

  @override
  String get videoEditorEqualizerBassy => 'Lebih bes';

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
  String get videoEditorTransitionSheetTitle => 'Peralihan';

  @override
  String get videoEditorTransitionNone => 'Tiada';

  @override
  String get videoEditorTransitionDissolve => 'Larut';

  @override
  String get videoEditorTransitionFadeToBlack => 'Pudar ke hitam';

  @override
  String get videoEditorTransitionFadeToWhite => 'Pudar ke putih';

  @override
  String get videoEditorTransitionSlide => 'Luncur';

  @override
  String get videoEditorTransitionPush => 'Tolak';

  @override
  String get videoEditorTransitionWipe => 'Sapu';

  @override
  String get videoEditorTransitionZoomIn => 'Zum masuk';

  @override
  String get videoEditorTransitionZoomOut => 'Zum keluar';

  @override
  String get videoEditorTransitionSpin => 'Putar';

  @override
  String get videoEditorTransitionWhipPan => 'Pan pantas';

  @override
  String get videoEditorTransitionBlur => 'Kaburkan';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Kilat';

  @override
  String get videoEditorTransitionIris => 'Bulatan';

  @override
  String get videoEditorTransitionStretch => 'Regangkan';

  @override
  String get videoEditorTransitionLightLeak => 'Kebocoran Cahaya';

  @override
  String get videoEditorTransitionClockWipe => 'Sapu jam';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Sapu pepenjuru';

  @override
  String get videoEditorTransitionFlip => 'Balik';

  @override
  String get videoEditorTransitionCube => 'Kiub';

  @override
  String get videoEditorTransitionInk => 'Dakwat';

  @override
  String get videoEditorTransitionGlass => 'Kaca Pecah';

  @override
  String get videoEditorTransitionWave => 'Gelombang Air';

  @override
  String get videoEditorTransitionSmoke => 'Asap';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Sunting peralihan';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Peralihan loop';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Sunting peralihan loop';

  @override
  String get videoEditorTransitionDuration => 'Tempoh';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Dipendekkan untuk mengelakkan pertindihan dengan peralihan bersebelahan.';

  @override
  String get videoEditorTransitionCurve => 'Lengkung';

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
    return 'Lengkung reda $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animasi';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Sunting animasi lapisan';

  @override
  String get videoEditorKeyframeAdd => 'Tambah bingkai kunci';

  @override
  String get videoEditorKeyframeRemove => 'Buang bingkai kunci';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Pergi ke bingkai kunci pada $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Bingkai kunci';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Edit bingkai kunci lapisan';

  @override
  String get videoEditorKeyframesHint =>
      'Tambah bingkai kunci, alihkan kepala main, kemudian alihkan, ubah saiz atau putar lapisan. Lapisan meluncur dari bingkai kunci ke bingkai kunci.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Tambah bingkai kunci, alihkan kepala main, kemudian seret, zum atau putar video. Video meluncur dari bingkai kunci ke bingkai kunci.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Gerakkan, zum dan putar klip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Kepala main dalam klip';

  @override
  String get videoEditorTrackLabel => 'Jejak';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Jadikan lapisan mengikut sesuatu yang bergerak';

  @override
  String get videoEditorTrackRegionHint => 'Bingkaikan apa yang perlu diikuti';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'Ubah saiz bingkai';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Mula menjejak';

  @override
  String get videoEditorTrackProgressLabel => 'Mengikutinya sepanjang klip…';

  @override
  String get videoEditorTrackUnavailable =>
      'Penjejakan tidak berfungsi pada klip ini.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Tidak dapat mengikutinya. Bingkaikan sesuatu yang lebih terperinci.';

  @override
  String get videoEditorTrackFailed => 'Penjejakan tidak berjaya. Cuba lagi.';

  @override
  String get videoEditorTrackLostPartway =>
      'Hilang jejak di pertengahan jalan. Lapisan kekal diam dari situ.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Jadikan kesan mengikut sesuatu yang bergerak';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Hilang jejak di pertengahan jalan. Kesan kekal diam dari situ.';

  @override
  String get videoEditorEffectFollowsFramed =>
      'Mengikut apa yang anda bingkaikan';

  @override
  String get videoEditorEffectStopFollowing => 'Berhenti mengikut';

  @override
  String get videoEditorLoopLabel => 'Jajarkan gelung';

  @override
  String get videoEditorLoopSemanticLabel => 'Jajarkan gelung';

  @override
  String get videoEditorLoopAlreadySmooth => 'Ini sudah loop dengan lancar.';

  @override
  String get videoEditorLoopFailed => 'Tidak dapat menyemak loop. Cuba lagi.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Gelung ini tidak dapat dijajarkan';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Jajarkan gelung memadankan akhir video anda dengan permulaannya, supaya ia berulang tanpa lompatan yang ketara.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Di sini, gambar terakhir terlalu berbeza daripada yang pertama. Hasilnya paling baik apabila video berakhir seperti ia bermula.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Ia memerlukan klip video biasa, tanpa peralihan, lengkung kelajuan, topeng, bingkai kunci, foto atau stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Ia hanya berfungsi untuk video sehingga $seconds saat.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Suntingan terakhir anda masih diproses. Cuba lagi sebentar lagi.';

  @override
  String get videoEditorKeyframeEffect => 'Kesan';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Gerakan dari bingkai kunci $from ke $to';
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
  String get videoEditorLayerAnimationScaleFrom => 'Skala daripada';

  @override
  String get videoEditorLayerAnimationZoom => 'Zum';

  @override
  String get videoEditorLayerAnimationLoop => 'Ulang';

  @override
  String get videoEditorLayerAnimationWiggle => 'Goyang';

  @override
  String get videoEditorLayerAnimationBounce => 'Lantun';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Mesin taip';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Perkataan demi perkataan';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Garisan demi garisan';

  @override
  String get videoEditorLayerAnimationPulse => 'Denyut';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Kecut ke';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Kecondongan';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Ketinggian';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Ke sisi';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Atas ke bawah';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Tersuai';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Ketik video pada tempat ia patut meluncur masuk';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Ketik video pada tempat ia patut meluncur keluar';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Selesai menyunting garis masa';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Main pratonton';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Jeda pratonton';

  @override
  String get videoEditorAudioUntitledSound => 'Bunyi tanpa tajuk';

  @override
  String get videoEditorAudioUseSound => 'Guna';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Buka butiran bunyi';

  @override
  String get videoEditorAudioFileMissing =>
      'Fail audio sudah tiada pada peranti ini';

  @override
  String get videoEditorAudioUntitled => 'Tanpa tajuk';

  @override
  String get videoEditorAudioAddAudio => 'Tambah audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Tiada bunyi tersedia';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Bunyi akan muncul di sini apabila pencipta berkongsi audio';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Gagal memuatkan bunyi';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Pilih segmen audio untuk video anda';

  @override
  String get videoEditorAudioSnapToBeat => 'Lekat pada rentak';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rentak',
    );
    return '$seconds saat · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Panjang gelung';

  @override
  String get videoEditorAudioCategoryCommunity => 'Komuniti';

  @override
  String get videoEditorAudioCategoryMySounds => 'Bunyi Saya';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Kesan bunyi';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Alat pemadam';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Alat penanda';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Alat pensel';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Alat neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Alat pelangi';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'Alat kaligrafi';

  @override
  String get videoEditorTimelineLabel => 'Garis masa';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Elakkan meletakkan kandungan di belakang kawasan ini.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originals';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Kami tidak dapat memuat turun animasi untuk $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Kami tidak dapat memuat turun satu kesan dalam video ini. Pratonton dimainkan tanpanya.';

  @override
  String get videoEditorLookBlocked =>
      'Satu kesan dalam video ini tidak lagi tersedia, jadi ia tidak dipaparkan.';

  @override
  String get videoEditorEffectUnsupported =>
      'Satu kesan dalam video ini tidak berfungsi pada peranti ini, jadi ia tidak dipaparkan.';

  @override
  String get videoEditorStickersStill => 'Statik';

  @override
  String get videoEditorStickersAnimated => 'Animasi';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Pelekat statik atau animasi';

  @override
  String get videoEditorStickerSearchHint => 'Cari pelekat...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Sosial';

  @override
  String get videoEditorSocialStickerMention => 'Sebutan';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Bunyi';

  @override
  String get videoEditorSocialStickerMentionSample => 'namaanda';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Pilih seseorang';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Mereka disebut dalam siaran anda dan menerima pemberitahuan.';

  @override
  String get videoEditorSocialStickerCrew => 'Kumpulan';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first & $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count lagi',
      one: '+$count lagi',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Aisyah';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Hafiz';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Tambah seseorang';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Buang $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Seret untuk menyusun semula $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Tambah sekurang-kurangnya dua orang.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Satu pelekat tidak boleh memuatkan lebih ramai orang lagi.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Semua orang di dalamnya disebut dalam siaran anda dan menerima pemberitahuan.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Taip hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Turut ditambah pada hashtag siaran anda.';

  @override
  String get videoEditorSocialStickerLyricHint => 'Satu baris lirik (pilihan)';

  @override
  String get videoEditorSocialStickerLink => 'Pautan';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Alamat web';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Tajuk (pilihan)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Alamat ditambah pada siaran anda.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Itu belum lagi alamat web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Senarai main';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Semua resipi saya';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Tajuk';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Pilih salah satu senarai awam anda. Penonton ketik pelekat untuk membukanya.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Belum ada senarai awam. Senarai yang anda jadikan awam di profil anda muncul di sini.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Penonton tidak dapat melihat senarai peribadi. Jadikan salah satu senarai awam di profil anda untuk memilihnya di sini.';

  @override
  String get videoEditorSocialStickerChallenge => 'Cabaran';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Penonton ketik padanya untuk membuka cabaran dan menyertainya.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interaktif';

  @override
  String get videoEditorSocialStickerCountdown => 'Kira detik';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Musim panas';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Anda mengira detik untuk apa?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Penonton nampak baki masa dan boleh tetapkan peringatan.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Saat itu sudah berlalu. Pilih yang baharu.';

  @override
  String get videoEditorSocialStickerRsvp => 'Saya hadir';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sesi skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Apa acaranya?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Penonton boleh beritahu mereka akan hadir dan dapat peringatan apabila ia bermula.';

  @override
  String get videoEditorSocialStickerReply => 'Balasan';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Penonton ketik padanya untuk lihat apa yang anda balas.';

  @override
  String get videoEditorSocialStickerPoll => 'Undian';

  @override
  String get videoEditorSocialStickerQuiz => 'Kuiz';

  @override
  String get videoEditorSocialStickerSlider => 'Peluncur';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Yang mana?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Ya';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Tidak';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine dilancarkan pada tahun…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Berapa lapar anda?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Tanya soalan';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Jawapan $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Buang jawapan $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Tandakan jawapan $number sebagai betul';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Tambah jawapan';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Penonton melihat keputusan selepas mengundi. Undian adalah awam.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Tandakan jawapan yang betul. Penonton melihatnya selepas memilih satu.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Penonton menyeret emoji untuk menjawab dan melihat purata kedudukannya.';

  @override
  String get videoEditorSocialStickerQuestion => 'Soalan';

  @override
  String get videoEditorSocialStickerAddYours => 'Giliran anda';

  @override
  String get videoEditorSocialStickerReplies => 'Balasan';

  @override
  String get videoEditorSocialStickerQuestionSample => 'Tanya saya apa sahaja';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Tunjukkan susunan meja anda';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Balas dengan video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Soalan anda';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Apa yang patut orang tunjukkan?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Tajuk';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Jawapan sampai kepada anda sebagai mesej peribadi.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Penonton menjawab dengan video mereka sendiri. Setiap jawapan mendapat hashtag ini dan dipautkan kembali ke video anda.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Menunjukkan siapa yang membalas video ini dengan video. Penonton ketik padanya untuk menonton balasan.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Siapa boleh menjawab';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Semua orang';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Rakan';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Saya sahaja';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Hanya orang yang anda ikuti boleh menyertai. Orang lain melihat pelekat selepas ada yang menyertai.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Pelekat hanya memaparkan balasan video daripada orang yang anda ikuti. Orang lain melihatnya selepas salah seorang daripada mereka membalas.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Hanya anda boleh menyertai. Orang lain tidak akan melihat pelekat sehingga anda menyertai.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Pelekat hanya memaparkan balasan video anda sendiri. Orang lain tidak akan melihatnya sehingga anda membalas.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Pelekat ini kekal dalam kotak ini supaya penonton boleh mengetiknya';

  @override
  String get videoEditorSocialStickerSoundNote => 'Not';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Piring hitam';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Kaset';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Penyama';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Pemain';

  @override
  String get videoEditorInfoStickerTime => 'Masa';

  @override
  String get videoEditorInfoStickerDate => 'Tarikh';

  @override
  String get videoEditorInfoStickerLocation => 'Lokasi';

  @override
  String get videoEditorInfoStickerWeather => 'Cuaca';

  @override
  String get videoEditorInfoStickerAltitude => 'Ketinggian';

  @override
  String get videoEditorInfoStickerBattery => 'Bateri';

  @override
  String get videoEditorInfoStickerStyleLight => 'Cerah';

  @override
  String get videoEditorInfoStickerStyleDark => 'Gelap';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Hijau';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Garis luar';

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
  String get videoEditorInfoStickerStylePlain => 'Ringkas';

  @override
  String get videoEditorInfoStickerChangePlace => 'Tukar tempat';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Carian tempat tidak tersedia pada peranti ini.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Rakaman · $value';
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
  String get videoEditorInfoStickerDayCount => 'Pengira hari';

  @override
  String get videoEditorInfoStickerSun => 'Matahari';

  @override
  String get videoEditorInfoStickerMoon => 'Bulan';

  @override
  String get videoEditorInfoStickerRecTimer => 'Pemasa REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Filem';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Kamera video';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Hari ke-$day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Hari ke-$day daripada $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Hari';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Jumlah hari (pilihan)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pin';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Bendera';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Glob';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Peta';

  @override
  String get videoEditorInfoStickerMoonNew => 'Anak bulan';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Sabit muda';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Suku pertama';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Bulan cembung muda';

  @override
  String get videoEditorInfoStickerMoonFull => 'Bulan purnama';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Bulan cembung tua';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Suku akhir';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Sabit tua';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => 'Cari bandar atau tempat';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Tiada tempat ditemui';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Tidak dapat mencari tempat. Cuba lagi.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Hanya nama tempat yang masuk ke dalam video anda, bukan kedudukan tepat anda.';

  @override
  String get videoEditorInfoStickerLoading => 'Memuatkan…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Tidak dapat dimuatkan. Cuba lagi.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Data daripada MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Tiada data cuaca untuk video lama, jadi ini cuaca sekarang.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Cerah';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Malam cerah';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Separa mendung';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Mendung';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Kabus';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Hujan';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Hujan berselang';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Salji';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Ribut petir';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Masa dipaparkan dalam zon waktu telefon anda.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Suhu';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Unit';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Tahap bateri';

  @override
  String get videoEditorInfoStickerAdd => 'Tambah pelekat';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Pilih fon';

  @override
  String get videoEditorFontUnknown => 'Tidak diketahui';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Kepala main mestilah berada dalam klip yang dipilih untuk memisahkan.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Pangkas permulaan';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Pangkas penghujung';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Seret pemegang untuk melaras tempoh klip';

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
    return 'Klip $index daripada $total, $duration saat';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Tekan lama untuk menyusun semula';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Alih ke kiri';

  @override
  String get videoEditorTimelineClipMoveRight => 'Alih ke kanan';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Klip $index daripada $total, dipilih';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Klip $index daripada $total, tidak dipilih';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Pilih';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Pilih berbilang klip';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Selesai memilih klip';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dipilih',
      one: '1 klip dipilih',
      zero: 'Tiada klip dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Selesai memilih lukisan';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Padam lukisan dipilih';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lukisan dipilih',
      one: '1 lukisan dipilih',
      zero: 'Tiada lukisan dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Selesai memilih pelekat';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Padam pelekat dipilih';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pelekat dipilih',
      one: '1 pelekat dipilih',
      zero: 'Tiada pelekat dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Gabungkan pelekat dipilih menjadi satu lapisan';

  @override
  String get videoEditorCopyStyleLabel => 'Salin gaya';

  @override
  String get videoEditorPasteStyleLabel => 'Tampal gaya';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'Salin gaya klip ini';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => 'Salin gaya lapisan ini';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Tampal gaya yang disalin pada klip ini';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Tampal gaya yang disalin pada lapisan ini';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Tampal gaya yang disalin pada klip dipilih';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Tampal gaya yang disalin pada lapisan dipilih';

  @override
  String get videoEditorStyleCopied => 'Gaya disalin';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Topeng warna tidak dapat ditampal pada $count klip. Bahagian gaya yang lain sudah digunakan.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lapisan dipilih',
      zero: 'Tiada lapisan dipilih',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Padam lapisan dipilih';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Selesai memilih lapisan';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Pilih berbilang lapisan';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pelekat',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Gabungkan';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Gabungkan klip dipilih';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Padam klip dipilih';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Padam bingkai dipilih';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Songsangkan bingkai dipilih';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplikasi bingkai dipilih';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Video anda memerlukan sekurang-kurangnya ${seconds}s — rakam beberapa bingkai lagi.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Sebentar, kami sedang menggabungkan klip anda';

  @override
  String get videoEditorMergeFailed =>
      'Tidak dapat menggabungkan klip. Sila cuba lagi.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Sebentar, kami sedang menukar gambar anda menjadi klip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Gambar itu tidak dapat ditukar menjadi klip. Garis masa anda tidak berubah.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Sebentar, kami sedang menukar klip anda menjadi gambar';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Klip itu tidak dapat ditukar menjadi gambar. Garis masa anda tidak berubah.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Gambar itu tidak dapat ditemui. Garis masa anda tidak berubah.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Tekan lama untuk menyeret';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Garis masa video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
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
  String get videoEditorConfirmColorSemanticLabel => 'Sahkan warna';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Pilih warna daripada video';

  @override
  String get videoEditorEyedropperHint =>
      'Sentuh dan seret untuk memilih warna';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Berhenti memilih warna';

  @override
  String get videoEditorHueSemanticLabel => 'Rona';

  @override
  String get videoEditorLevelSemanticLabel => 'Tahap';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Saiz berus';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Tetapan animasi';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animasi';

  @override
  String get videoEditorDrawFrameModeLabel => 'Lukis bingkai demi bingkai';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Setiap lukisan dipaparkan seketika, kemudian lukisan seterusnya mengambil alih, seperti buku selak.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Tempoh bingkai';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Hingga akhir';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Tunjukkan bingkai sebelumnya';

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
    return 'Bingkai $current daripada $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Bingkai sebelumnya';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Bingkai seterusnya';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Tutup butiran siaran';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Ketepikan dialog bantuan';

  @override
  String get videoMetadataGotItButton => 'Faham!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Had 64KB dicapai. Alih keluar sesetengah kandungan untuk meneruskan.';

  @override
  String get videoMetadataExpirationLabel => 'Tamat tempoh';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Pilih masa tamat tempoh';

  @override
  String get videoMetadataScheduleLabel => 'Masa siaran';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Pilih masa siaran';

  @override
  String get videoMetadataScheduleNow => 'Sekarang';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Malam ini pada $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Esok pada $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Pilih tarikh dan masa';

  @override
  String get videoMetadataSchedulePickerTitle => 'Bila ia patut disiarkan?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Beri sekurang-kurangnya $minutes minit.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Itu lebih daripada $days hari. Pilih yang lebih dekat.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Jadualkan';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Menjadualkan video ini untuk $time';
  }

  @override
  String get videoAudienceLabel => 'Khalayak';

  @override
  String get videoAudienceEveryone => 'Semua orang';

  @override
  String get videoAudienceOnlyMe => 'Saya sahaja';

  @override
  String get videoAudienceLocalHelp =>
      'Disimpan dalam Draf pada peranti ini sahaja. Pilih Semua orang untuk menyiarkan.';

  @override
  String get videoAudiencePrivateHelp =>
      'Memuat naik video, tetapi hanya anda boleh melihatnya di Divine. Anda boleh menjadikannya awam kemudian.';

  @override
  String get privateVideoUploaded =>
      'Video anda telah dimuat naik, dan hanya anda boleh melihatnya. Di profil anda ada ikon kunci padanya.';

  @override
  String get privateVideoHideTitle => 'Jadikan video ini peribadi?';

  @override
  String get privateVideoHideMessage =>
      'Video ini hilang daripada suapan, carian dan profil awam anda di Divine. Sukaan, komen dan loop kekal disimpan dan kembali jika anda menjadikannya awam semula. Salinan di luar Divine, atau yang disimpan orang lain, boleh kekal dalam talian.';

  @override
  String get privateVideoHideConfirm => 'Jadikan peribadi';

  @override
  String get privateVideoHidden =>
      'Kini hanya anda boleh melihat video ini di Divine. Pada profil anda, video ini ada ikon kunci.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Video kini tersembunyi di Divine, tetapi failnya masih boleh dibuka melalui pautan terus.';

  @override
  String get privateVideoFileOpenTitle => 'Fail video masih terbuka';

  @override
  String get privateVideoFileOpenMessage =>
      'Siaran tersembunyi, tetapi failnya masih boleh dimainkan melalui pautan terus.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Video ini mungkin belum tersembunyi sepenuhnya';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Orang lain mungkin masih boleh melihatnya, atau membuka failnya melalui pautan terus. Jika mencuba lagi tidak membantu, tunggu beberapa minit.';

  @override
  String get privateVideoChangeFailed =>
      'Tidak dapat menukar siapa yang boleh melihat video ini. Cuba lagi.';

  @override
  String get privateVideoLimitReached =>
      'Anda sudah mencapai had video peribadi. Jadikan satu awam dahulu.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine tidak mempunyai video ini, jadi ia tidak boleh disembunyikan. Jika anda baru menyiarkannya, cuba lagi dalam beberapa minit.';

  @override
  String get privateVideoShowTitle => 'Jadikan video ini awam?';

  @override
  String get privateVideoShowMessage =>
      'Semua orang boleh melihatnya semula, bersama sukaan, komen dan loop. Ia boleh mengambil masa sehingga 10 minit untuk muncul di merata tempat.';

  @override
  String get privateVideoPostMessage =>
      'Ia akan disiarkan sekarang, dan semua orang boleh melihatnya.';

  @override
  String get privateVideoShowConfirm => 'Jadikan awam';

  @override
  String get privateVideoPublicAgain =>
      'Video anda awam semula. Ia boleh mengambil masa sehingga 10 minit untuk muncul di merata tempat.';

  @override
  String get privateVideoNotice =>
      'Hanya anda boleh melihat video ini di Divine.';

  @override
  String get privateVideoNotFound =>
      'Ini bukan salah satu video peribadi anda.';

  @override
  String get profilePrivateLabel => 'Peribadi';

  @override
  String get profilePrivateLoadFailed =>
      'Tidak dapat memuatkan video peribadi anda';

  @override
  String get videoMetadataTitleLabel => 'Tajuk';

  @override
  String get videoMetadataDescriptionLabel => 'Keterangan';

  @override
  String get videoMetadataTagsLabel => 'Tag';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Padam Tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Tambah amaran kandungan';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Pilih amaran kandungan';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Pilih semua yang berkaitan';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Kekal aktif: video anda ada kesan berkelip';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Kekal aktif: video anda berkelip dengan pantas';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Menyemak kelipan dalam video anda…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Kekal aktif: tidak dapat menyemak kelipan dalam video anda';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Kami telah menambah amaran cahaya berkelip';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Video anda berkelip cukup pantas untuk menjejaskan orang yang sensitif terhadap cahaya berkelip.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Benarkan orang lain menyimpan dan menggunakan semula audio video ini.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Benarkan orang lain menggunakan video ini';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Mereka boleh tambahkannya ke klip mereka dan siarkannya, dengan kredit kepada anda.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Lesen bunyi ini tidak membenarkan penggunaan semula.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Video anda sudah naik, tetapi bunyinya tidak diterbitkan. Sunting video untuk berkongsi bunyi itu.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Tambah kolaborator';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Jemput kolaborator';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Pengikut saling';

  @override
  String get videoMetadataInspiredByLabel => 'Tambah diilhamkan oleh';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'Tetapkan diilhamkan oleh';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Pencipta ini tidak boleh dirujuk.';

  @override
  String get videoMetadataPostDetailsTitle => 'Butiran siaran';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Disimpan ke pustaka';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Gagal menyimpan';

  @override
  String get videoMetadataGoToLibraryButton => 'Pergi ke Pustaka';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Butang simpan untuk kemudian';

  @override
  String get videoMetadataSavingVideoHint => 'Menyimpan video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Simpan video ke draf dan $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Simpan video ke draf. Belum ada video yang dirender, jadi tiada salinan dalam $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Simpan untuk Kemudian';

  @override
  String get videoMetadataPostSemanticLabel => 'Butang siarkan';

  @override
  String get videoMetadataPublishVideoHint => 'Terbitkan video ke suapan';

  @override
  String get videoMetadataPostingVideoHint => 'Menyediakan video anda';

  @override
  String get videoMetadataShareReplyToFeedTitle => 'Juga kongsi ke suapan saya';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Mati mengekalkan video ini hanya dalam urusan komen.';

  @override
  String get videoMetadataFormNotReadyHint => 'Isi borang untuk mendayakan';

  @override
  String get videoMetadataPostButton => 'Siarkan';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Buka skrin pratonton siaran';

  @override
  String get videoMetadataShareTitle => 'Kongsi';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Butiran video';

  @override
  String get videoMetadataClassicDoneButton => 'Siap';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Main pratonton';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Jeda pratonton';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Tutup pratonton video';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Alih Keluar';

  @override
  String get fullscreenFeedRemovedMessage => 'Video dialih keluar';

  @override
  String get fullscreenFeedEmptyMessage =>
      'Tiada apa-apa lagi untuk dimainkan di sini';

  @override
  String get settingsBadgesTitle => 'Lencana';

  @override
  String get settingsBadgesSubtitle =>
      'Terima anugerah dan semak status lencana yang dikeluarkan.';

  @override
  String get badgesTitle => 'Lencana';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Ikuti komuniti';

  @override
  String get badgeSubscribedAction => 'Mengikuti komuniti';

  @override
  String get badgeAcceptedHoldersTitle => 'Orang dalam komuniti ini';

  @override
  String get badgeSubscriptionLoadError =>
      'Langganan lencana anda tidak dapat dimuatkan. Cuba lagi.';

  @override
  String get badgesLoadError => 'Tidak dapat memuatkan lencana';

  @override
  String get badgesUpdateError => 'Tidak dapat mengemas kini lencana';

  @override
  String get badgesAwardedEmptyTitle => 'Belum ada anugerah lencana';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Apabila seseorang menganugerahkan anda lencana Nostr, ia akan tiba di sini.';

  @override
  String get badgesStatusAccepted => 'Diterima';

  @override
  String get badgesStatusNotAccepted => 'Tidak diterima';

  @override
  String get badgesActionRemove => 'Alih Keluar';

  @override
  String get badgesActionAccept => 'Terima';

  @override
  String get badgesActionReject => 'Tolak';

  @override
  String get badgesIssuedEmptyTitle => 'Belum ada lencana dikeluarkan';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Lencana yang anda keluarkan akan menunjukkan status penerimaan di sini.';

  @override
  String get badgesIssuedNoRecipients =>
      'Tiada penerima ditemui untuk anugerah ini.';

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
  String get badgesHiddenSnackbarUndo => 'Buat asal';

  @override
  String get badgesTabAwarded => 'Diterima';

  @override
  String get badgesTabCreated => 'Dicipta';

  @override
  String get badgesTabIssued => 'Diberikan';

  @override
  String get badgesCreateAction => 'Lencana baharu';

  @override
  String get badgesCreatedEmptyTitle => 'Belum ada lencana ciptaan anda';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Cipta satu dan berikan kepada orang yang layak.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diberikan kepada $count orang',
      one: 'Diberikan kepada 1 orang',
      zero: 'Belum diberikan',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Lencana baharu';

  @override
  String get badgeEditorEditTitle => 'Edit lencana';

  @override
  String get badgeEditorNameLabel => 'Nama';

  @override
  String get badgeEditorNameHint => 'Pencuri Tumpuan';

  @override
  String get badgeEditorIdentifierLabel => 'Pengecam';

  @override
  String get badgeEditorIdentifierHelp =>
      'Sebahagian daripada alamat lencana, jadi ia kekal selepas lencana wujud.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Anda sudah ada lencana dengan pengecam ini. Edit yang itu — menerbitkan di sini akan menggantikannya.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Setiap lencana perlukan pengecam — taip sendiri kalau nama tidak mengisinya.';

  @override
  String get badgeEditorDescriptionLabel => 'Penerangan';

  @override
  String get badgeEditorDescriptionHint =>
      'Untuk sesiapa yang mencuri tumpuan dengan satu loop sahaja.';

  @override
  String get badgeEditorArtworkLabel => 'Grafik';

  @override
  String get badgeEditorArtworkAdd => 'Tambah grafik';

  @override
  String get badgeEditorArtworkReplace => 'Ganti';

  @override
  String get badgeEditorArtworkError => 'Imej itu gagal dimuat naik';

  @override
  String get badgeEditorArtworkRequired => 'Setiap lencana perlukan grafik.';

  @override
  String get badgeEditorArtworkRemove => 'Buang grafik';

  @override
  String get badgeEditorArtworkSheetTitle => 'Grafik lencana';

  @override
  String get badgeDetailDeleteAction => 'Padam lencana';

  @override
  String get badgeDetailDeleteTitle => 'Padam lencana ini?';

  @override
  String get badgeDetailDeleteBody =>
      'Ini meminta geganti membuang lencana dan semua pemberian yang anda buat. Geganti boleh menolak, dan sesiapa yang menyematkannya akan mengekalkannya pada profil sehingga mereka membuangnya.';

  @override
  String get badgeDetailDeleteConfirm => 'Padam';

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
          '$relays tidak menjawab, jadi jika anda menerbitkan lencana ini sekarang, lencana yang tidak dapat kami lihat mungkin akan diganti. Tiada apa yang diterbitkan. Cuba lagi, atau buang relay itu.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Relay Divine tidak menjawab, jadi jika anda menerbitkan lencana ini sekarang, lencana yang tidak dapat kami lihat mungkin akan diganti. Tiada apa yang diterbitkan. Cuba lagi sebentar lagi.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Tiada satu pun relay anda dapat dihubungi, jadi tiada apa yang diterbitkan. Semak sambungan anda dan cuba lagi.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Lencana ini sudah tiada pada relay anda, jadi tiada apa yang boleh dikemas kini. Ia mungkin telah dipadam dalam apl lain.';

  @override
  String get relaysManageAction => 'Urus relay';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays tidak menjawab, jadi tiada apa yang diubah. Cuba lagi, atau buang relay itu.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Relay Divine tidak menjawab, jadi tiada apa yang diubah. Cuba lagi sebentar lagi.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Tiada satu pun relay anda dapat dihubungi, jadi tiada apa yang diubah. Semak sambungan anda dan cuba lagi.';

  @override
  String get badgeEditorLoadError => 'Lencana ini gagal dimuatkan';

  @override
  String get badgeDetailTitle => 'Lencana';

  @override
  String get badgeDetailMadeBy => 'Dicipta oleh';

  @override
  String get badgeDetailWatchSeriesAction => 'Tonton siri detik terbaik';

  @override
  String get badgeDetailRecipientsTitle => 'Diberikan kepada';

  @override
  String get badgeDetailNoRecipients => 'Belum ada sesiapa memilikinya.';

  @override
  String get badgeDetailAwardAction => 'Berikan lencana ini';

  @override
  String get badgeDetailEditAction => 'Edit lencana';

  @override
  String get badgeDetailShareAction => 'Kongsi';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Tengok lencana ini di Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Tarik balik lencana';

  @override
  String get badgeDetailRevokeTitle => 'Tarik balik lencana ini?';

  @override
  String get badgeDetailRevokeBody =>
      'Ini meminta geganti membuang pemberian yang anda buat kepada orang ini. Geganti boleh menolak, dan jika lencana itu sudah disematkan, ia kekal pada profil mereka sehingga mereka membuangnya. Apa pun, mereka tidak diberitahu.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Ini meminta geganti membuang pemberian yang anda buat kepada diri sendiri, dan menanggalkan lencana daripada profil anda. Jika geganti menolak pemadaman, tiada apa yang berubah.';

  @override
  String get badgeDetailRevokeConfirm => 'Tarik balik';

  @override
  String get badgeDetailRevokeSuccess => 'Lencana ditarik balik';

  @override
  String get badgeDetailBlockClaimantsAction => 'Sekat pemegang lencana';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Sekat pemegang lencana';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Tidak dapat memuatkan pemegang lencana ini';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Tiada sesiapa memegang lencana ini sekarang';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Kami tidak menemui sesiapa untuk disekat buat masa ini.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sekat $count akaun?',
      one: 'Sekat 1 akaun?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ini menyekat $count akaun yang sedang memegang lencana ini. Siaran mereka tidak akan muncul dalam suapan anda dan mereka tidak akan diberitahu.',
      one: 'Ini menyekat akaun yang sedang memegang lencana ini. Siaran mereka tidak akan muncul dalam suapan anda dan mereka tidak akan diberitahu.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sekat $count akaun',
      one: 'Sekat 1 akaun',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Sekat pemegang lencana seterusnya';

  @override
  String get badgeAutoBlockHelp =>
      'Peranti ini menyemak pemegang baharu apabila anda kembali. Sekatan disegerakkan antara peranti. Sekatan sedia ada kekal jika anda mematikannya dalam Keselamatan.';

  @override
  String get badgeAutoBlockEnabled =>
      'Sekatan automatik dihidupkan untuk lencana ini.';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'Pemegang lencana disekat';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Tidak dapat menyekat pemegang lencana';

  @override
  String get badgeDetailLoadError => 'Lencana ini gagal dimuatkan';

  @override
  String get badgeDetailMissing =>
      'Kami tidak jumpa lencana ini pada mana-mana geganti.';

  @override
  String get badgeDetailActionError => 'Itu tidak menjadi';

  @override
  String get badgeAwardTitle => 'Berikan lencana';

  @override
  String get badgeAwardPickAction => 'Pilih orang';

  @override
  String get badgeAwardManualLabel => 'Atau tampal kunci';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Pilih sekurang-kurangnya seorang.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berikan kepada $count orang',
      one: 'Berikan kepada 1 orang',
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
  String get profileBadgeAwardedBy => 'Dianugerahkan oleh';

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
      'Lencana ialah anugerah kecil yang sesiapa sahaja boleh buat di Nostr. Berikan satu kepada rakan, pencipta, atau seseorang yang menceriakan hari anda.';

  @override
  String get profileBadgeFooterLink => 'Cipta lencana anda sendiri';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Panduan keluarga';

  @override
  String get minorAccountReviewWelcomeTitle => 'Belum 16? Tidak mengapa.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'Kami perlukan satu langkah lagi';

  @override
  String get minorAccountReviewModerationBody =>
      'Kami diminta untuk menyemak akaun ini dengan lebih teliti kerana ia mungkin milik seseorang yang berumur bawah 16 tahun. Aliran ini memastikan langkah seterusnya peribadi dan menunjukkan laluan yang betul untuk umur anda.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Peraturannya tidak sama di mana-mana';

  @override
  String get minorAccountReviewRulesBody =>
      'Negara dan wilayah berbeza melayan penggunaan media sosial remaja secara berbeza. Itulah sebabnya kami meminta keluarga untuk berhati-hati, menyemak fakta, dan memilih langkah seterusnya bersama.';

  @override
  String get minorAccountReviewApproachTitle =>
      'Bagaimana Divine memikirkannya';

  @override
  String get minorAccountReviewApproachBody =>
      'Kami percaya tabiat teknologi yang sihat datang daripada berhenti sejenak, berfikir dan mengalihkan perhatian kepada perkara yang lebih baik, bukan daripada mengintip kanak-kanak atau menjadikan ibu bapa pengawal. Penyelidikan juga menyokong perkara itu.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Lagi untuk keluarga';

  @override
  String get minorAccountReviewKidsPolicyCta => 'Baca dasar kanak-kanak Divine';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Lawati panduan keluarga Divine untuk petua praktikal, alat perbualan dan sumber untuk membantu remaja menggunakan media sosial dengan lebih selamat.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Dapatkan panduan dan petua keluarga';

  @override
  String get minorAccountReviewFooter =>
      'Jika anda berumur 16 tahun ke atas dan sampai ke sini secara tidak sengaja, hubungi sokongan Divine supaya orang sebenar dapat menyemaknya.';

  @override
  String get minorAccountReviewTitle => 'Semakan Akaun';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Menyemak status akaun...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Sila tunggu sementara kami mengesahkan status semakan semasa akaun ini.';

  @override
  String get minorAccountReviewDefaultTitle => 'Semakan akaun diperlukan';

  @override
  String get minorAccountReviewDefaultBody =>
      'Kami perlu menyemak akaun ini sebelum ia boleh menggunakan Divine seperti biasa.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ID Kes: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ID Kes';

  @override
  String get minorAccountReviewRestrictionsTitle =>
      'Apa yang dihadkan sekarang';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Penyiaran dan penerbitan dijeda';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Komen, sukaan, siaran semula dan ikutan dijeda';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Memulakan atau membalas mesej biasa dijeda';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Sokongan dan mesej kesederhanaan anda kekal tersedia';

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
      'Buka Mesej Kesederhanaan';

  @override
  String get minorAccountReviewOpenReviewPage => 'Buka halaman semakan';

  @override
  String get minorAccountReviewCheckAgain => 'Semak Semula';

  @override
  String get minorAccountReviewLogOut => 'Log keluar';

  @override
  String get minorAccountReviewNextStepTitle => 'Langkah seterusnya';

  @override
  String get minorAccountReviewNextStepBody =>
      'Buka pusat sokongan atau mesej kesederhanaan anda jika anda perlukan bantuan dengan semakan ini.';

  @override
  String get minorAccountReviewInProgressTitle => 'Semakan sedang berjalan';

  @override
  String get minorAccountReviewInProgressBody =>
      'Kami mempunyai apa yang kami perlukan buat masa ini. Pasukan kami sedang menyemak kes ini sebelum memulihkan akses akaun biasa.';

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
  String get minorAccountReviewUnder13Title => 'Akaun bawah 13 tahun';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Jika akaun ini milik seseorang yang berumur bawah 13 tahun, ibu bapa atau penjaga mestilah menghantar e-mel ke $supportEmail dan menyertakan ID kes.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Kami belum dapat memberi anda akaun';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine tidak dibina untuk kanak-kanak bawah 13 tahun dan peraturan media sosial di seluruh dunia mengikat tangan kami.\n\nBanyak perkara di internet mendorong anda untuk berbohong untuk mendapatkan apa yang anda mahu, dan kami membencinya. Itu pengajaran yang salah untuk kehidupan, dan kami tidak akan mengajarnya kepada anda di sini.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Apa yang keluarga anda boleh lakukan sebaliknya';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Ibu bapa atau penjaga boleh memegang akaun dan membuat penyiaran, dan anda semestinya boleh berada dalam video bersama mereka. Kami mahu keluarga menikmati Divine dengan cara apa pun yang sesuai untuk mereka.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle =>
      'Apabila anda berusia 13 tahun';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Bergantung pada peraturan di tempat anda tinggal, anda mungkin boleh kembali dan memohon akaun anda sendiri. Dalam kes itu, jika anda berumur antara 13 dan 15 tahun, anda memerlukan kebenaran daripada ibu bapa atau penjaga.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Kenapa kami tidak akan menyuruh anda kembali sahaja';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Kebanyakan internet disusun untuk memberi ganjaran kepada orang yang mengatakan apa sahaja yang membolehkan mereka masuk. Kami tidak fikir itu bagus. Ya, anda boleh kembali dan mengatakan anda lebih tua daripada umur anda, tetapi itu bukan jujur, dan kami tidak akan melatih anda untuk berbohong untuk mendapatkan apa yang anda mahu.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Kami cuba membantu golongan muda menggunakan Divine dengan cara yang sihat dan positif untuk mereka dan orang di sekeliling mereka. Kami juga perlu mematuhi undang-undang yang berbeza di tempat yang berbeza. Jadi, jika anda bawah 13 tahun, jawapannya ialah anda tidak boleh mempunyai akaun sendiri hari ini.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Arahan Sokongan Ibu Bapa';

  @override
  String get minorAccountReviewErrorTitle =>
      'Kami tidak dapat memuatkan status semakan akaun anda.';

  @override
  String get minorAccountReviewErrorBody => 'Sila cuba lagi sebentar nanti.';

  @override
  String get minorAccountReviewTryAgain => 'Cuba Lagi';

  @override
  String get minorAccountReviewBackToReview => 'Kembali ke Semakan Akaun';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Sokongan Ibu Bapa';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Ibu bapa atau penjaga mestilah menghubungi Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Untuk akaun yang mungkin bawah 13 tahun, langkah seterusnya ialah hubungan ibu bapa atau penjaga melalui e-mel.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'E-mel sokongan';

  @override
  String get minorAccountReviewCopySupportEmail => 'Salin e-mel sokongan';

  @override
  String get minorAccountReviewSupportEmailCopied => 'E-mel sokongan disalin';

  @override
  String get minorAccountReviewCopyCaseId => 'Salin ID kes';

  @override
  String get minorAccountReviewCaseIdCopied => 'ID kes disalin';

  @override
  String get minorAccountReviewUnavailable => 'Tidak tersedia';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Minta ibu bapa atau penjaga menyertakan ID kes dan menerangkan bahawa mereka menghubungi Divine tentang semakan akaun ini.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Semakan akaun bawah 13 tahun untuk kes $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Hai sokongan Divine,\n\nSaya ialah ibu bapa atau penjaga untuk kanak-kanak bawah 13 tahun dan saya menghubungi Divine tentang kes semakan akaun $caseId.\n\nTerima kasih.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Simulasi Semakan Akaun Bawah Umur';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Keadaan semasa';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Terhad ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktif';

  @override
  String get devOptionsMinorReviewStateLoading => 'Memuatkan...';

  @override
  String get devOptionsMinorReviewStateError => 'Ralat memuatkan keadaan';

  @override
  String get devOptionsMinorReviewClearTitle =>
      'Kosongkan penggantian simulasi';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Guna backend atau keadaan aktif lalai semula';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Simulasikan kes semakan 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Akaun terhad dengan laluan hubungan ibu bapa';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Simulasikan kes sokongan bawah 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Akaun terhad dengan arahan e-mel ibu bapa sahaja';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Simulasi semakan akaun bawah umur dikosongkan';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Kes sokongan bawah 13 simulasi didayakan';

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
      'Simulasi Bawah Umur Dilindungi';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Keadaan semasa';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Bawah umur dilindungi (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Tidak dilindungi';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Memuatkan…';

  @override
  String get devOptionsProtectedMinorStateError => 'Ralat membaca keadaan';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Tiada penggantian (keadaan akaun sebenar)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Penggantian: paksa dilindungi';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Penggantian: paksa tidak dilindungi';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Simulasikan bawah umur dilindungi (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Paksa keadaan bawah umur dilindungi untuk QA perlindungan #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Simulasikan bukan bawah umur';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Paksa tidak dilindungi (negatif eksplisit, berbeza daripada tiada penggantian)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Kosongkan penggantian';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Kembali ke keadaan akaun sebenar dipacu Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Keadaan bawah umur dilindungi dipaksa hidup';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Keadaan bawah umur dilindungi dipaksa mati';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Penggantian bawah umur dilindungi dikosongkan';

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
  String get commentsRecordVideoButtonLabel => 'Rakam komen video';

  @override
  String get commentsOpenVideoLabel => 'Buka komen video';

  @override
  String get commentsMuteVideoReplyLabel => 'Senyapkan balasan video';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Nyahsenyap balasan video';

  @override
  String get commentsOpenReplyParentLabel => 'Buka video yang dibalas ini';

  @override
  String get commentsReplyParentSectionTitle => 'Membalas kepada';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Balas kepada $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Balas kepada video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Akaun $platform disahkan: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Akaun disahkan';

  @override
  String get profileEditGetVerifiedCta => 'Dapatkan pengesahan';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Pautkan akaun media sosial anda supaya orang tahu itu benar-benar anda.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Lawati laman web: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Tidak dapat membuka laman web';

  @override
  String get videoMetadataEditCoverTitle => 'Sunting muka depan';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Buang perubahan muka depan';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Gunakan bingkai dipilih sebagai muka depan video';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Gerak melalui video untuk memilih bingkai muka depan';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Episod $number daripada $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Potong di sini';

  @override
  String get videoEditorSeriesRemoveCut => 'Buang potongan';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Potongan antara episod $first dan episod $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Siri 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Satu minit, dalam episod';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Video Divine paling lama 6.3 saat, jadi minit anda dipotong kepada episod yang disiarkan mengikut urutan sebagai satu siri. Mahu potongan lain? Alihkan atau tambah potongan dalam editor.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Cari atau tambah tag';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Tambah tag untuk membantu orang menemui video anda';

  @override
  String get videoMetadataTagsPickerNoResults => 'Tiada tag sepadan';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtag boleh mencapai $max aksara.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Anda boleh menambah sehingga $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Anda boleh menambah sehingga $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Buang $count untuk memberi ruang.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count daripada $max aksara',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Tambah \"#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, daripada pelekat dalam video anda';
  }

  @override
  String get authUnder16Prefix => 'Belum 16? Tidak mengapa. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Ini sebabnya';

  @override
  String get generalSettingsHoldToRecord => 'Tahan untuk merakam';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Mula merakam apabila anda tekan dan tahan, kemudian berhenti apabila anda lepaskan';

  @override
  String get settingsBackUpRecordings => 'Sandarkan rakaman ke galeri';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Menyimpan salinan setiap rakaman baharu dalam galeri anda. Apl lain dan sandaran foto awan boleh melihatnya di sana.';

  @override
  String get settingsMirrorFrontCamera => 'Cerminkan kamera hadapan';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Menyimpan klip kamera hadapan seperti yang dipaparkan dalam pratonton. Teks dalam rakaman akan kelihatan terbalik.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video diterbitkan ke profil anda',
      one: 'Video diterbitkan ke profil anda',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Hantar mesej';

  @override
  String get emojiPickerSearchHint => 'Cari';

  @override
  String get emojiCategoryRecent => 'Terkini';

  @override
  String get emojiCategorySmileys => 'Smiley & Orang';

  @override
  String get emojiCategoryAnimals => 'Haiwan & Alam';

  @override
  String get emojiCategoryFood => 'Makanan & Minuman';

  @override
  String get emojiCategoryActivities => 'Aktiviti';

  @override
  String get emojiCategoryTravel => 'Pelancongan & Tempat';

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
      'Tambah penanda garis masa';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Alih keluar penanda garis masa';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Alih keluar penanda pada kepala main';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Padam penanda?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Ini mengalih keluar penanda daripada garis masa. Suntingan anda kekal utuh.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Senyapkan atau nyahsenyap semua trek';

  @override
  String get videoEditorSplitFailed => 'Pemisahan gagal. Sila cuba lagi.';

  @override
  String get videoEditEditSubtitles => 'Sunting sarikata';

  @override
  String get subtitleEditorTitle => 'Sunting sarikata';

  @override
  String get subtitleEditorSave => 'Simpan';

  @override
  String get subtitleEditorProcessing =>
      'Sarikata masih sedang dijana. Semak semula sebentar nanti.';

  @override
  String get subtitleEditorNoSpeech =>
      'Tiada pertuturan dikesan dalam video ini, jadi tiada apa-apa untuk disarikatakan.';

  @override
  String get subtitleEditorWriteOwn => 'Tulis sendiri';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Video ini sudah ada sarikata. Jika anda menulis yang baharu, sarikata lama akan diganti apabila disimpan.';

  @override
  String get subtitleEditorAddCue => 'Tambah baris';

  @override
  String get subtitleEditorRemoveCue => 'Buang baris ini';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Video tidak dapat dimainkan sekarang, tetapi anda masih boleh membetulkan kapsyen.';

  @override
  String get subtitleEditorPlayPreview => 'Main video';

  @override
  String get subtitleEditorPausePreview => 'Jeda video';

  @override
  String get subtitleEditorInvalidHint =>
      'Setiap baris perlukan teks dan masa tamat selepas masa mula.';

  @override
  String get subtitleEditorLoadError =>
      'Tidak dapat memuatkan sarikata. Cuba lagi.';

  @override
  String get subtitleEditorSaveSuccess => 'Sarikata dikemas kini';

  @override
  String get subtitleEditorSaveError =>
      'Tidak dapat menyimpan sarikata. Cuba lagi.';

  @override
  String get subtitleEditorRetry => 'Cuba Semula';

  @override
  String get subtitleEditorCueHint => 'Teks sarikata';

  @override
  String get imageCropEditorRotateLabel => 'Putar';

  @override
  String get imageCropEditorFlipLabel => 'Terbalikkan';

  @override
  String get imageCropEditorResetLabel => 'Tetapkan semula';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Batalkan pangkasan';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Gunakan pangkasan';

  @override
  String get imageCropEditorProcessing => 'Menggunakan pangkasan…';

  @override
  String get backgroundUploadNotificationTitle => 'Memuat naik video';

  @override
  String get monetizationSettingsTitle => 'Sokongan Pencipta';

  @override
  String get monetizationSettingsSubtitle => 'Tambah pautan tip dan langganan';

  @override
  String get monetizationSettingsIntroTitle => 'Pautan keluar sahaja';

  @override
  String get monetizationSettingsIntroBody =>
      'Tambah destinasi yang dikawal pencipta. Divine tidak pernah mengendalikan pembayaran atau membuka kandungan dalam apl daripada pautan ini.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    return '$count pautan aktif pada profil anda';
  }

  @override
  String get monetizationSettingsTipSection => 'Hantar tip';

  @override
  String get monetizationSettingsSubscriptionSection => 'Langgan / sokong';

  @override
  String get monetizationSettingsSave => 'Simpan pautan sokongan';

  @override
  String get monetizationSettingsSaving => 'Menyimpan...';

  @override
  String get monetizationSettingsSaved => 'Pautan sokongan dikemas kini';

  @override
  String get monetizationSettingsSaveFailed =>
      'Tidak dapat menyimpan pautan sokongan. Semak sambungan anda dan cuba lagi.';

  @override
  String get monetizationSettingsErrorEmpty => 'Tambah handle atau URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Pautan itu tidak kelihatan betul.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Guna pautan untuk penyedia ini.';

  @override
  String get monetizationSettingsHintCashApp =>
      '\$cashtag atau pautan cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'Handle PayPal.me atau pautan';

  @override
  String get monetizationSettingsHintVenmo => 'Handle Venmo atau pautan';

  @override
  String get monetizationSettingsHintPatreon => 'Handle Patreon atau pautan';

  @override
  String get monetizationSettingsHintSubstack => 'Domain Substack atau pautan';

  @override
  String get monetizationSettingsHintMedium => 'Handle Medium atau pautan';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Slug Open Collective atau pautan';

  @override
  String get profileSupportSheetTitle => 'Sokong pencipta ini';

  @override
  String get profileSupportSheetBody =>
      'Pautan ini dibuka di luar Divine. Tiada apa di sini yang membuka kandungan dalam apl.';

  @override
  String get profileSupportTipSection => 'Hantar tip';

  @override
  String get profileSupportSubscriptionSection => 'Langgan / sokong';

  @override
  String get profileSupportButtonLabel => 'Sokong';

  @override
  String get monetizationTipsSettingsTitle => 'Tip';

  @override
  String get monetizationTipsSettingsSubtitle => 'Tambah pautan tip pilihan';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Tip pilihan sahaja';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Tip ialah hadiah pilihan pengguna-kepada-pengguna. Ia tidak membuka kandungan, langganan, ciri, kedudukan, penglihatan atau akses dalam Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    return '$count pautan tip aktif pada profil anda';
  }

  @override
  String get monetizationTipsSettingsSave => 'Simpan pautan tip';

  @override
  String get monetizationTipsSettingsSaved => 'Pautan tip dikemas kini';

  @override
  String get profileTipButtonLabel => 'Tip';

  @override
  String get profileTipSheetTitle => 'Tip pencipta ini';

  @override
  String get profileTipSheetBody =>
      'Tip dibuka di luar Divine. Ia adalah pilihan dan tidak membuka kandungan, langganan, ciri atau akses dalam Divine.';

  @override
  String get settingsStorageTitle => 'Storan';

  @override
  String get settingsStorageUsedByDivine => 'Digunakan oleh Divine';

  @override
  String get settingsStorageCacheLegend => 'Cache';

  @override
  String get settingsStorageOtherLegend => 'Apl lain dan sistem';

  @override
  String get settingsStorageFreeLegend => 'Ruang kosong';

  @override
  String get settingsStorageFreeUpSpace => 'Kosongkan ruang';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Kosongkan $size';
  }

  @override
  String get settingsStorageFreeUpHint => 'Klip dan draf anda kekal.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Kosongkan $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Ini memadam video cache, lakaran kecil dan fail yang tidak lagi digunakan oleh mana-mana klip atau draf. Klip dan draf anda kekal.';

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
      'Video yang anda tonton disimpan seketika supaya ia bermula serta-merta lain kali.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatik, sehingga $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Sehingga $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Selesaikan masalah';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Semak klip anda atau set semula data apl';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '$count klip tidak dapat dimainkan';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Fail video tiada. Ketik untuk mengalih keluar.';

  @override
  String settingsStorageTrashTitle(int count) {
    return '$count klip dipadam';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Masih menggunakan $size. Ketik untuk mengosongkan tong sampah.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Ini termasuk klip daripada akaun anda yang lain pada peranti ini.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return '$count rakaman tiada dalam pustaka anda';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size digunakan. Ketik untuk memadam.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return 'Padam $count rakaman?';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tiada klip atau draf yang menggunakan rakaman-rakaman ini, tetapi semuanya masih video anda. Memadamnya membebaskan $size. Ini tidak boleh dibuat asal.',
      one:
          'Tiada klip atau draf yang menggunakan rakaman ini, tetapi ia masih video anda. Memadamnya membebaskan $size. Ini tidak boleh dibuat asal.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Rakaman dipadam';

  @override
  String get settingsStorageChecking => 'Menyemak…';

  @override
  String get settingsStorageMeasuring => 'Mengukur…';

  @override
  String get settingsStorageContentSectionTitle => 'Klip dan draf anda';

  @override
  String get settingsStorageLibraryDescription =>
      'Semak klip rosak yang fail videonya hilang.';

  @override
  String get settingsStorageScanButton => 'Semak pustaka';

  @override
  String get settingsStorageLibraryHealthy => 'Tiada klip rosak ditemui';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Klip rosak dialih keluar';

  @override
  String get settingsStorageError => 'Sesuatu telah berlaku';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Cache video maksimum';

  @override
  String get settingsStorageAutoCacheTitle => 'Saiz automatik';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Mengecil apabila telefon anda semakin penuh untuk membantu mengekalkan ruang storan kosong.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Menggunakan sehingga $size untuk video';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Lebih kecil daripada biasa kerana ruang telefon anda hampir habis';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Alih keluar klip rosak?';

  @override
  String get settingsStorageRepairDescription =>
      'Kalau apl kerap crash atau berkelakuan pelik, set semula data setempat biasanya membantu. Klip dan draf anda kekal.';

  @override
  String get settingsStorageRepairButton => 'Set semula data apl';

  @override
  String get settingsStorageRepairConfirmTitle => 'Set semula data apl?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Ini memadamkan data suapan dalam cache dan fail sementara. Klip, draf, tetapan dan log masuk anda kekal, tetapi anda perlu mulakan semula apl selepas itu.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size akan dipadam';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Set semula';

  @override
  String get settingsStorageRepairInProgress => 'Menetapkan semula…';

  @override
  String get settingsStorageRepairSuccess =>
      'Siap — mulakan semula apl untuk selesai.';

  @override
  String get settingsStorageRepairFailure =>
      'Tidak semua dapat diset semula. Cuba lagi selepas mulakan semula.';

  @override
  String get nostrSettingsSignatureVerification => 'Pengesahan tandatangan';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Pilih bila Divine menyemak tandatangan acara relay. ID acara sentiasa disahkan dahulu.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Semua relay';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Paling selamat. Sahkan setiap tandatangan acara relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relay tidak dipercayai';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Langkau semakan untuk relay yang sudah berada dalam kumpulan terkonfigurasi anda.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Relay bukan Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Percayai relay Divine, sahkan yang lain.';

  @override
  String get settingsCrosspostingTitle => 'Siaran silang';

  @override
  String get settingsCrosspostingSubtitle =>
      'Kongsi video anda ke platform lain';

  @override
  String get crosspostingSignInRequired =>
      'Log masuk dengan Divine untuk mengurus siaran silang';

  @override
  String get crosspostingLoadFailed =>
      'Tetapan siaran silang anda tidak dapat dimuatkan';

  @override
  String get crosspostingNoPlatforms =>
      'Tiada platform siaran silang tersedia buat masa ini';

  @override
  String get crosspostingRetry => 'Cuba Semula';

  @override
  String get crosspostingNotConnected => 'Tidak bersambung';

  @override
  String get crosspostingConnected => 'Bersambung';

  @override
  String get crosspostingNeedsReconnect => 'Perlu disambung semula';

  @override
  String get crosspostingConnect => 'Sambung';

  @override
  String get crosspostingReconnect => 'Sambung semula';

  @override
  String get crosspostingDisconnect => 'Putuskan sambungan';

  @override
  String get crosspostingModeOff => 'Mati';

  @override
  String get crosspostingModeManual => 'Manual';

  @override
  String get crosspostingModeManualSubtitle => 'Anda pilih untuk setiap video';

  @override
  String get crosspostingModeAutomatic => 'Automatik';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Video akan datang disiarkan secara automatik — hanya video yang anda terbitkan selepas menghidupkan ini';

  @override
  String get crosspostingNotConnectedError =>
      'Sambungkan platform ini dahulu untuk menukar cara ia menyiarkan.';

  @override
  String get crosspostingGenericError =>
      'Ada sesuatu yang tidak kena. Cuba lagi.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Halaman log masuk tidak pernah membalas. Jika anda sudah selesai menyambung di sana, muat semula — akaun anda mungkin sudah dipautkan.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform disambungkan';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Tidak dapat menyambungkan $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Sambungan dibatalkan pada $platform';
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
      'Penyokong mendapat pek pelekat tambahan untuk video dan sembang.';

  @override
  String get supporterJoinLabel => 'Jadi penyokong';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name ialah $badge';
  }

  @override
  String get supporterLightboxBadge => 'Penyokong Divine';

  @override
  String get supporterLightboxBody =>
      'Menyokong aplikasi bebas untuk internet yang lebih terbuka dan kreatif.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Membantu Divine kekal bebas';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Menyokong ciri baharu yang menarik';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Menyemarakkan komuniti yang lebih kreatif';

  @override
  String get supporterLightboxMaybeLater => 'Mungkin nanti';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Penyokong Divine';

  @override
  String get supporterTileSubtitle => 'Sokong Divine dengan langganan pilihan.';

  @override
  String get supporterHeroTitle => 'Pastikan Divine terus berjalan';

  @override
  String get supporterActiveBadge =>
      'Anda ialah Penyokong Divine. Terima kasih kerana memastikan ini terus berjalan.';

  @override
  String get supporterPreparingCheckout => 'Menyediakan pembayaran…';

  @override
  String get supporterPurchasePending =>
      'Pembelian anda sedang menunggu kelulusan.';

  @override
  String get supporterPurchaseConfirming => 'Mengesahkan sokongan anda…';

  @override
  String get supporterStoreChecking => 'Menyemak kedai…';

  @override
  String get supporterUnavailable =>
      'Langganan penyokong tidak tersedia di sini sekarang.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Dalam versi Divine ini, keahlian hanya melalui Google Play atau App Store. Cara lain untuk menyokong Divine akan datang.';

  @override
  String get supporterPricePerMonth => 'sebulan';

  @override
  String get supporterPricePerYear => 'setahun';

  @override
  String supporterSavePercent(String percent) {
    return 'Jimat $percent';
  }

  @override
  String get supporterRestorePurchases => 'Pulihkan pembelian';

  @override
  String get supporterTermsOfUse => 'Terma Penggunaan';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Pelan diperbaharui secara automatik pada harga yang ditunjukkan sehingga anda membatalkannya. Batalkan pada bila-bila masa dalam tetapan langganan App Store, sekurang-kurangnya 24 jam sebelum pembaharuan seterusnya.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Pelan diperbaharui secara automatik pada harga yang ditunjukkan sehingga anda membatalkannya. Batalkan pada bila-bila masa dalam tetapan langganan Google Play, sekurang-kurangnya 24 jam sebelum pembaharuan seterusnya.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmation termasuk dalam langganan Penyokong. Selepas menjadi Penyokong, batalkan langganan Divine Confirmation yang berasingan dalam tetapan App Store supaya anda tidak dicaj untuk kedua-duanya.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmation termasuk dalam langganan Penyokong. Selepas menjadi Penyokong, batalkan langganan Divine Confirmation yang berasingan dalam tetapan Google Play supaya anda tidak dicaj untuk kedua-duanya.';

  @override
  String get supporterDismissError => 'Ketepikan ralat';

  @override
  String get supporterErrorStoreUnavailable =>
      'Kedai tidak tersedia pada peranti ini.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Pembelian tidak selesai. Anda tidak dikenakan bayaran.';

  @override
  String get supporterErrorOfferChanged =>
      'Harga atau tawaran berubah sebelum anda membayar. Anda tidak dikenakan bayaran. Semak pelan dan cuba lagi.';

  @override
  String get supporterErrorPurchasePending =>
      'Pembelian anda sedang menunggu kelulusan.';

  @override
  String get supporterErrorRestoreFailed =>
      'Tiada langganan penyokong ditemui untuk dipulihkan.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Pembelian ini dimiliki oleh akaun Divine lain.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine tidak dapat mengesahkan status penyokong sekarang.';

  @override
  String get supporterErrorUnknown => 'Sesuatu telah berlaku. Sila cuba lagi.';

  @override
  String get profileNotifyBellOff => 'Beritahu saya tentang vine baharu';

  @override
  String get profileNotifyBellOn =>
      'Berhenti beritahu saya tentang vine baharu';

  @override
  String get profileNotifyUpdateFailed => 'Tidak dapat disimpan. Cuba lagi?';

  @override
  String get savedSoundYourLabel => 'Label anda';

  @override
  String get savedSoundAddHashtags => 'Tambah hashtag';

  @override
  String get savedSoundDeviceOnly => 'Disimpan pada peranti ini';

  @override
  String get savedSoundDetailsRetry =>
      'Butiran itu tidak dapat disimpan. Ketik untuk cuba lagi.';

  @override
  String get savedSoundFallbackTitle => 'Bunyi tersimpan';

  @override
  String get savedSoundPreviewAction => 'Dengar bunyi';

  @override
  String get savedSoundEditAction => 'Sunting butiran bunyi';

  @override
  String get savedSoundRemoveAction => 'Buang bunyi tersimpan';

  @override
  String get savedSoundOpenAction => 'Buka bunyi';

  @override
  String get savedSoundReuseUnavailable =>
      'Tidak boleh digunakan lagi dalam video baharu';

  @override
  String get savedSoundClearHashtagFilter => 'Kosongkan penapis hashtag';

  @override
  String get soundAllowRemix => 'Benarkan orang lain me-remix bunyi ini';

  @override
  String get soundReuseUnavailable =>
      'Bunyi ini tidak boleh di-remix sekarang.';

  @override
  String get soundPublicCredit => 'Kredit bunyi awam';

  @override
  String get soundCreditRequired =>
      'Tambah kredit bunyi awam sebelum menyiarkan.';

  @override
  String get soundSharedAs => 'Dikongsi sebagai';

  @override
  String get soundOwnWork => 'Saya yang buat bunyi ini';

  @override
  String soundCreatorBy(String creator) {
    return 'Oleh $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Dikongsi oleh $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remix dibenarkan';

  @override
  String get soundCreditOnly => 'Kredit sahaja';

  @override
  String get soundCreditTitleLabel => 'Tajuk bunyi';

  @override
  String get soundCreditCreatorLabel => 'Pencipta';

  @override
  String get soundCreditSourceUrlLabel => 'URL sumber';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtag awam';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel =>
      'Batalkan pemilihan tag';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Gunakan tag yang dipilih';

  @override
  String get userPickerCancelSemanticLabel => 'Batalkan pemilihan pengguna';

  @override
  String get userPickerConfirmSemanticLabel => 'Sahkan pengguna yang dipilih';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Kosongkan pemilihan pengguna';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Batalkan pemilihan amaran kandungan';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Gunakan amaran kandungan yang dipilih';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Tutup editor video';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Teruskan ke butiran siaran';

  @override
  String get videoEditorWatermarkLabel => 'Tera air';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Buang perubahan dalam $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Gunakan perubahan dalam $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Alih keluar audio';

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
  String get verifyTitle => 'Akaun disahkan';

  @override
  String get verifySignedOutMessage => 'Log masuk untuk memautkan akaun anda.';

  @override
  String get verifyIntro =>
      'Pautkan akaun yang anda sudah ada, supaya orang tahu ini memang anda.';

  @override
  String get verifyLoadFailed => 'Pautan anda gagal dimuatkan.';

  @override
  String get verifyRetry => 'Cuba lagi';

  @override
  String get verifyLinkedSectionTitle => 'Dipautkan';

  @override
  String get verifyVerifierUnreachable =>
      'Pengesah tidak dapat dihubungi, jadi semuanya dipaparkan belum disemak.';

  @override
  String get verifyAddSectionTitle => 'Tambah akaun';

  @override
  String get verifyAllPlatformsLinked =>
      'Anda sudah memautkan semua yang kami sokong.';

  @override
  String get verifyStatusVerified => 'Disahkan';

  @override
  String get verifyStatusUnverified => 'Belum disahkan';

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
      'Dapatkan tanda semak pengesahan pada profil anda yang menunjukkan akaun yang dipautkan. Pautkan akaun dengan log masuk ke setiap akaun.';

  @override
  String get verifyConfirmationIncludedTitle => 'Yang disertakan';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Tanda semak pengesahan pada profil anda';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Pautkan akaun dengan log masuk';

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
    return 'Nyahpaut akaun $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Nyahpaut $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity tidak akan dipaparkan lagi pada profil anda. Anda boleh memautkannya semula kemudian, tetapi anda perlu log masuk atau menyiarkan bukti baharu.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Nyahpaut';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Pautkan akaun $platform anda';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Satu ketik';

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
    return 'Log masuk ke $platform, kami uruskan yang selebihnya. Tiada apa-apa disiarkan.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Teruskan dengan $platform';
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
  String get verifyConnectProofTitle => 'Atau siarkan bukti';

  @override
  String get verifyConnectProofExplainer =>
      'Siarkan npub anda pada akaun anda, kemudian tampal pautan ke siaran itu.';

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
  String get verifyNpubLabel => 'npub anda';

  @override
  String get verifyCopyNpubSemanticLabel => 'Salin npub anda';

  @override
  String get verifyNpubCopied => 'npub disalin';

  @override
  String get verifyIdentityLabel => 'Nama akaun';

  @override
  String get verifyProofLabel => 'Pautan ke siaran anda';

  @override
  String get verifyConnectProofCta => 'Semak dan pautkan';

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
      'Pengesah tidak dapat dihubungi. Cuba lagi sebentar.';

  @override
  String get verifyErrorOauthFailed => 'Tak menjadi. Cuba sekali lagi.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Masukkan handle anda dahulu.';

  @override
  String get verifyErrorPublishFailed =>
      'Disahkan, tetapi tiada geganti menerima kemas kini. Cuba lagi.';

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
      'Log masuk satu ketik belum disediakan untuk yang ini. Gunakan bukti di bawah.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Buat gist awam dengan npub anda dalam fail pertama, kemudian tampal pautan gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Siarkan npub anda dalam saluran Discord yang boleh dibaca bot kami, kemudian tampal pautan mesej. Jemputan pelayan tidak membuktikan apa-apa.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Tweet npub anda dari akaun itu, kemudian tampal pautan tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Siarkan npub anda dari akaun itu, kemudian tampal pautannya. Nama akaun perlu instance — mastodon.social/@example, bukan example sahaja.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Yang dipautkan ialah saluran, bukan akaun Telegram anda. Saluran perlu pautan awam dahulu (Telegram jadikan yang baharu peribadi). Siarkan npub anda di sana dan tampal pautan mesej.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Sudah log masuk di atas? Tiada apa lagi diperlukan. Jika tidak, siarkan npub anda dan tampal pautan siaran itu.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Letak npub anda dalam kapsyen video, kemudian tampal pautan video itu.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Letak npub anda dalam penerangan video, kemudian tampal pautan video itu.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform sudah dipautkan.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Itu saluran peribadi atau jemputan. Beri saluran itu pautan awam, kemudian tampal pautan mesej.';

  @override
  String get verifyErrorRemoveFailed => 'Gagal menyahpaut. Cuba lagi.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Kami tidak dapat membaca pautan semasa anda, jadi tiada apa yang diubah. Semak sambungan anda dan cuba lagi.';

  @override
  String get verifyChannelLabel => 'Nama saluran';

  @override
  String get verifyHowItWorksTitle => 'Bagaimana ia berfungsi?';

  @override
  String get verifyHowItWorksIntro =>
      'Anggap ia sebagai jabat tangan antara dua akaun:';

  @override
  String get verifyHowItWorksYourSide =>
      'Profil Divine anda berkata: “Saya @example di Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Akaun Twitter anda mengesahkan: “Ya, profil Divine itu milik saya.”';

  @override
  String get verifyHowItWorksBothSides =>
      'Kami semak kedua-dua pihak. Jika sepadan, anda disahkan. Tiada siapa boleh memalsukannya — nama dan foto boleh disalin, menyiar dari akaun sebenar anda tidak.';

  @override
  String get verifyHowItWorksOwnership =>
      'Pautan ini berada pada identiti Nostr anda sendiri, jadi anda boleh membuangnya dari sini bila-bila masa.';

  @override
  String get generalSettingsSectionIdentity => 'Identiti';

  @override
  String get libraryFilterAll => 'Semua';

  @override
  String get libraryFilterArchive => 'Arkib';

  @override
  String get libraryFilterDeleted => 'Dipadam';

  @override
  String get libraryCategoryNewChipLabel => 'Baharu';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Cipta kategori';

  @override
  String get libraryCategoryCreateTitle => 'Kategori baharu';

  @override
  String get libraryCategoryCreateAction => 'Cipta';

  @override
  String get libraryCategoryRenameTitle => 'Namakan semula kategori';

  @override
  String get libraryCategoryRenameAction => 'Namakan semula';

  @override
  String get libraryCategoryDeleteAction => 'Padam kategori';

  @override
  String get libraryCategoryNameLabel => 'Nama kategori';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Padam “$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Klip anda kekal. Ia cuma kembali ke Semua.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Namakan semula atau padam kategori ini';

  @override
  String get libraryCategoryMoveTitle => 'Alih ke';

  @override
  String get libraryCategoryMoveNone => 'Tiada kategori';

  @override
  String get libraryCategoryMoveNewCategory => 'Kategori baharu';

  @override
  String get libraryArchiveAction => 'Arkibkan';

  @override
  String get libraryUnarchiveAction => 'Nyaharkib';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kekal dalam kategori ini?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Kekal dalam $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'Kekal dalam kategorinya';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Keluarkan dari $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Keluarkan dari kategorinya';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Alih klip yang dipilih';

  @override
  String get libraryCategoryEmptyTitle => 'Belum ada apa-apa di sini';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Pilih beberapa klip dan alihkannya ke kategori ini.';

  @override
  String get libraryArchiveEmptyTitle => 'Tiada apa-apa dalam arkib';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Klip yang diarkibkan menunggu di sini, jauh daripada pustaka utama anda.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dialihkan ke $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip dikeluarkan daripada kategorinya',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip diarkibkan',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip kembali ke pustaka anda',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Tukar e-mel';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Pindahkan akaun anda ke alamat lain';

  @override
  String get accountSettingsChangePassword => 'Tukar kata laluan';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Pilih kata laluan baharu untuk log masuk';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Sesi anda tamat. Log masuk semula untuk buat perubahan ini.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Anda log masuk dengan Google atau Apple, jadi belum ada kata laluan. Kami boleh e-melkan pautan kepada anda untuk menetapkannya.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'E-melkan pautan kepada saya';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Semak e-mel anda untuk pautan bagi menetapkan kata laluan.';

  @override
  String get accountCredentialsRateLimited =>
      'Terlalu banyak percubaan. Tunggu beberapa minit.';

  @override
  String get accountCredentialsNetwork =>
      'Tak dapat hubungi Divine. Semak sambungan anda dan cuba lagi.';

  @override
  String get accountCredentialsUnknown => 'Tak menjadi. Sila cuba lagi.';

  @override
  String get changePasswordSubtitle =>
      'Taip kata laluan semasa, kemudian pilih yang baharu.';

  @override
  String get changePasswordCurrentLabel => 'Kata laluan semasa';

  @override
  String get changePasswordWrongCurrent => 'Itu bukan kata laluan semasa anda.';

  @override
  String get changePasswordSuccess => 'Kata laluan ditukar.';

  @override
  String get changeEmailSubtitle =>
      'Kami akan menghantar pautan ke alamat e-mel baharu anda. Jika akaun anda sudah mempunyai alamat e-mel, kami juga akan menghantar pautan ke alamat itu.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Dalam akaun anda: $email';
  }

  @override
  String get changeEmailNewLabel => 'E-mel baharu';

  @override
  String get changeEmailPasswordLabel => 'Kata laluan anda';

  @override
  String get changeEmailSameAsCurrent => 'Itu memang alamat e-mel anda.';

  @override
  String get changeEmailWrongPassword => 'Itu bukan kata laluan anda.';

  @override
  String get changeEmailSubmit => 'Minta pengesahan';

  @override
  String get changeEmailSentTitle => 'Semak e-mel anda';

  @override
  String changeEmailSentMessage(String email) {
    return 'Buka pautan di $email. Jika akaun anda sudah mempunyai alamat e-mel, buka juga pautan di alamat itu.';
  }

  @override
  String get changeEmailSentExpiry =>
      'Setiap pautan tamat tempoh selepas 24 jam.';

  @override
  String get changeEmailSentDone => 'Faham';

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
  String get socialProofFollowsYou => 'Mengikuti anda';

  @override
  String get socialProofYouFollow => 'Anda ikuti';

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
      'Video tidak dapat dimuatkan sekarang.\nIni masalah kami, bukan anda — kami sedang membaikinya.';

  @override
  String get feedOfflineMessage =>
      'Anda di luar talian.\nSemak sambungan anda dan cuba lagi.';

  @override
  String get dbFailureTitle =>
      'tidak dapat membuka kunci pangkalan data setempat anda';

  @override
  String get dbFailureAdviceResettable =>
      'Memulakan semula tidak akan membaikinya. Menetapkan semula pangkalan data setempat di bawah memberi Divine permulaan yang bersih — akaun anda kekal.';

  @override
  String get dbFailureAdviceRestart =>
      'Mulakan semula Divine selepas membuka kunci peranti anda. Jika ini berterusan, kemas kini apl atau hubungi sokongan.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Cuba mulakan semula Divine sekali. Jika ini berterusan, kemas kini apl atau hubungi sokongan. Data setempat anda masih ada.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostik: $code';
  }

  @override
  String get dbFailureCloseApp => 'tutup Divine';

  @override
  String get dbFailureResetAction => 'tetapkan semula pangkalan data setempat';

  @override
  String get dbFailureConfirmTitle =>
      'tetapkan semula pangkalan data setempat anda?';

  @override
  String get dbFailureConfirmBody =>
      'Akaun anda kekal. Draf dan klip yang disimpan pada peranti ini akan dipadamkan — mesej dan suapan kembali daripada rangkaian.';

  @override
  String get dbFailureResetConfirm =>
      'tetapkan semula pangkalan data setempat sekarang';

  @override
  String get dbFailureCancel => 'batal';

  @override
  String get dbFailureResetFailed =>
      'Itu tidak berjaya. Tutup Divine dan cuba lagi.';

  @override
  String get dbFailureResetDoneTitle =>
      'pangkalan data setempat ditetapkan semula';

  @override
  String get dbFailureResetDoneBody =>
      'Tutup Divine dan buka semula — pelancaran seterusnya membina pangkalan data setempat yang baharu.';

  @override
  String get authSignInOptionsInfo => 'Tentang pilihan log masuk';

  @override
  String get authShowPassword => 'Tunjukkan kata laluan';

  @override
  String get authHidePassword => 'Sembunyikan kata laluan';

  @override
  String get followUserSemanticLabel => 'Ikut pengguna';

  @override
  String get unfollowUserSemanticLabel => 'Nyahikut pengguna';

  @override
  String get commentsLoadingSemanticLabel => 'Memuatkan komen';

  @override
  String get analyticsWindowAll => 'Semua';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Ikut pengguna $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Nyahikut pengguna $index';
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
  String get updateGentleTitle => 'Kemas kini baharu';

  @override
  String updateGentleBody(String version) {
    return 'Versi $version sudah tiba';
  }

  @override
  String get updateModerateTitle =>
      'Terdapat kemas kini sejak semakan terakhir anda';

  @override
  String get updateUrgentTitle => 'Anda kehilangan pembaikan penting';

  @override
  String get requiredUpdateTitle => 'Masa untuk mengemas kini Divine';

  @override
  String get requiredUpdateBody =>
      'Versi ini ada masalah yang tidak boleh kami biarkan. Kemas kini untuk teruskan. Draf dan klip anda kekal pada peranti ini.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Versi ini tidak boleh digunakan lagi';

  @override
  String get requiredUpdateUnavailableBody =>
      'Versi ini ada masalah yang tidak boleh kami biarkan, dan kami belum menemui kemas kini untuk peranti ini. Cuba lagi nanti atau hubungi sokongan. Jangan padam aplikasi ini, nanti draf dan klip anda hilang.';

  @override
  String get updateNotNow => 'Bukan sekarang';

  @override
  String get updateAction => 'Kemas kini';

  @override
  String get announcementViewContest => 'Lihat pertandingan';

  @override
  String get featuredFeedUnavailable =>
      'Suapan pilihan ini tidak lagi tersedia.';

  @override
  String updateNewIn(String version) {
    return 'Baharu dalam $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Kemas kini tersedia';

  @override
  String get soundUploadChooseFile => 'Pilih fail audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV atau FLAC';

  @override
  String get soundUploadChangeFile => 'Tukar';

  @override
  String get soundUploadReuseNotice =>
      'Sesiapa sahaja di Divine boleh menggunakan bunyi ini dalam video mereka. Nama anda sentiasa dikreditkan.';

  @override
  String get soundUploadShareAction => 'Kongsi bunyi';

  @override
  String get soundUploadShared =>
      'Bunyi anda sudah disiarkan dan disimpan ke Bunyi.';

  @override
  String get soundUploadFailed => 'Bunyi itu tidak dapat dikongsi. Cuba lagi.';

  @override
  String get soundUploadSignInFirst => 'Log masuk untuk berkongsi bunyi.';

  @override
  String get soundUploadAccountRestricted =>
      'Akaun anda dihadkan, jadi bunyi ini tidak dapat dikongsi.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Padam bunyi ini?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Bunyi ini milik anda, jadi ia hilang daripada senarai bunyi dan kredit di Divine untuk semua orang. Fail audio itu sendiri kekal di pautannya buat masa ini, dan video yang sudah menggunakannya mengekalkan audionya.';

  @override
  String get savedSoundDeleteForEveryone => 'Padam untuk semua orang';

  @override
  String get savedSoundRemoveLocallyOnly => 'Alih keluar daripada Bunyi sahaja';

  @override
  String get savedSoundDeleted => 'Bunyi dipadam';

  @override
  String get savedSoundDeleteFailed =>
      'Bunyi itu tidak dapat dipadam. Cuba lagi.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Anda hanya boleh memadam bunyi yang anda kongsi sendiri.';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction => 'Cuba simpan ke Bunyi sekali lagi';

  @override
  String get crosspostingBenefitTitle => 'Bawa loop anda ke merata tempat';

  @override
  String get crosspostingBenefitBody =>
      'Siarkan sekali di Divine, kongsi terus ke Instagram. Orang anda sudah ada di sana — pergi jumpa mereka. Setiap loop yang anda hantar membawa pautan kecil pulang, supaya pencipta seterusnya juga jumpa kami.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Sambung $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Tetapkan sekali sahaja';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Setiap loop baharu yang anda siarkan dihantar ke $platform untuk anda — tanpa ketikan tambahan. Hanya terpakai untuk loop yang anda terbitkan selepas menghidupkannya.';
  }

  @override
  String get crosspostingAutoEnable => 'Hidupkan automatik';

  @override
  String get settingsAccountTitle => 'Akaun';

  @override
  String get settingsWhatYouSeeTitle => 'Perkara yang anda lihat';

  @override
  String get settingsCreateShareTitle => 'Cipta dan kongsi';

  @override
  String get settingsPrivacySafetyTitle => 'Privasi dan keselamatan';

  @override
  String get settingsAppPreferencesTitle => 'Keutamaan aplikasi';

  @override
  String get settingsConnectionsTitle => 'Sambungan';

  @override
  String get settingsHelpAboutTitle => 'Bantuan dan tentang Divine';

  @override
  String get settingsCreatorToolsSection => 'Alat pencipta';

  @override
  String get settingsNostrNetworkSection => 'Rangkaian Nostr';

  @override
  String get settingsAboutDivineSection => 'Tentang Divine';

  @override
  String get settingsAdvancedSection => 'Lanjutan';

  @override
  String get settingsAccountSubtitle =>
      'Log masuk, identiti, kunci dan data akaun';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Bahasa, sari kata, susun atur video dan penapis';

  @override
  String get settingsCreateShareSubtitle =>
      'Rakaman, penerbitan dan alat pencipta';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Data penggunaan, penyederhanaan dan akaun disekat';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Paparan, bahasa, storan dan pilihan lanjutan';

  @override
  String get settingsConnectionsSubtitle =>
      'Aplikasi, geganti, pelayan media dan kebenaran';

  @override
  String get settingsHelpAboutSubtitle =>
      'Sokongan, maklumat undang-undang dan butiran aplikasi';

  @override
  String get settingsDiscordTitle => 'Sertai pelayan Discord kami';

  @override
  String get settingsDiscordSubtitle =>
      'Berbual dengan pasukan dan komuniti Divine';

  @override
  String get settingsDiscordOpenError => 'Discord tidak dapat dibuka';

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
      other: '$count ahli',
      one: '$count ahli',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Lihat semua';

  @override
  String get peopleListsLoadFailed => 'Tidak dapat memuatkan senarai ini.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Tambah orang ke dalam senarai dan video terbaharu mereka terkumpul dalam satu suapan yang boleh ditonton sesiapa sahaja.';

  @override
  String get peopleListsPublicNotice =>
      'Senarai ini terbuka kepada umum. Sesiapa sahaja boleh melihat nama, penerangan dan orang di dalamnya.';

  @override
  String get peopleListsPeopleLabel => 'Orang';

  @override
  String get peopleListsPeopleNone => 'Belum ada orang ditambah';

  @override
  String get peopleListsSessionChanged =>
      'Akaun atau akses anda kepada senarai telah berubah. Buka semula halaman ini untuk meneruskan.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Peribadi, $count',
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
          'Sambung semula akaun ini dalam tetapan siaran silang untuk terus menyiarkan: $platforms.',
      one:
          'Sambung semula $platforms dalam tetapan siaran silang untuk terus menyiarkan.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Terjemahan mesin';

  @override
  String get ideasNeedIdeas => 'Perlukan idea?';

  @override
  String get ideasHide => 'Sembunyikan idea';

  @override
  String get ideasFromVideo => 'Daripada video saya';

  @override
  String get ideasSurprise => 'Kejutkan saya';

  @override
  String get ideasPrepare => 'Sediakan cadangan pada peranti';

  @override
  String get ideasUnavailable =>
      'Idea video tidak tersedia sekarang. Cuba Kejutkan saya.';

  @override
  String get ideasSourceVideo => 'Berdasarkan video anda';

  @override
  String get ideasSourceTranscript => 'Berdasarkan transkrip anda';

  @override
  String get ideasSourcePremade => 'Sedikit inspirasi';

  @override
  String get ideasUseBoth => 'Gunakan kedua-duanya';

  @override
  String get ideasMore => 'Lagi idea';

  @override
  String get ideasGenerateTranscript => 'Jana transkrip';

  @override
  String get ideasEditTranscript => 'Edit transkrip';

  @override
  String get ideasTranscript => 'Transkrip untuk idea';

  @override
  String get ideasTranscriptionNotice =>
      'Transkripsi menggunakan perkhidmatan Divine, dengan pemprosesan pada peranti sebagai sandaran. Cadangan teks kekal pada telefon anda. Ini tidak menambah sari kata pada siaran.';

  @override
  String get ideasApplied => 'Idea ditambah. Jadikannya milik anda.';

  @override
  String get ideasUndo => 'Buat asal';

  @override
  String get ideasTitleOne => 'Detik kecil';

  @override
  String get ideasDescriptionOne => 'Rasa hendak berkongsi ini.';

  @override
  String get ideasTitleTwo => 'Ini dia';

  @override
  String get ideasDescriptionTwo => 'Sedikit daripada hari saya.';

  @override
  String get ideasTitleThree => 'Untuk ditonton berulang';

  @override
  String get ideasDescriptionThree => 'Detik yang patut disimpan.';

  @override
  String get ideasTitleFour => 'Hasil saya';

  @override
  String get ideasDescriptionFour => 'Sesuatu yang kecil daripada saya.';

  @override
  String get ideasTitleFive => 'Tanpa penjelasan panjang';

  @override
  String get ideasDescriptionFive => 'Cuma hendak berkongsi.';

  @override
  String get ideasTitleSix => 'Sedikit tentang hari ini';

  @override
  String get ideasDescriptionSix => 'Saya tinggalkan ini di sini.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bilik, $displayCount mesej belum dibaca',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount baharu',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mesej belum dibaca',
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
      other: '$displayCount mesej',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => '24 jam terakhir';

  @override
  String get messagesRoomLoading => 'Menyemak aktiviti…';

  @override
  String get messagesRoomLoadFailed => 'Aktiviti tidak dapat dimuatkan.';

  @override
  String get messagesRoomEmpty => 'Tiada mesej terkini. Jom sapa yang lain.';

  @override
  String get messagesDirect => 'Langsung';

  @override
  String get messagesRooms => 'Bilik';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Bilik ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Bilik ujian awam';

  @override
  String get messagesPublicTestDisclosure =>
      'Bilik ujian ini terbuka kepada umum. Sesiapa yang mempunyai akses boleh membaca mesej anda.';

  @override
  String get messagesNoRooms => 'Belum ada bilik';

  @override
  String get messagesRoomConnectionError =>
      'Tidak dapat mencapai bilik ini. Semak sambungan anda dan cuba lagi.';

  @override
  String get followedHashtagsTitle => 'Hashtag yang diikuti';

  @override
  String get manageHashtags => 'Urus hashtag';

  @override
  String get followedHashtagsEmpty =>
      'Ikuti hashtag dari halamannya untuk menemuinya di sini.';

  @override
  String get soundRequestAction => 'Minta bunyi ini';

  @override
  String get soundRequestTitle => 'Seseorang mahu menggunakan bunyi anda';

  @override
  String get soundRequestDescription =>
      'Benarkan penggunaan semula bunyi video ini supaya sesiapa sahaja boleh menghasilkan remix dengannya.';

  @override
  String get soundRequestEnable => 'Benarkan penggunaan semula bunyi';

  @override
  String get soundRequestSent => 'Bunyi diminta';

  @override
  String get soundReadyTitle => 'Bunyi yang anda minta sudah sedia';

  @override
  String get soundReadyDescription =>
      'Gunakannya dalam video seterusnya atau simpan ke pustaka bunyi anda.';

  @override
  String get soundReadyUse => 'Gunakan bunyi ini';

  @override
  String get soundReadySave => 'Simpan ke Bunyi Saya';

  @override
  String get soundRequestSaved => 'Disimpan';

  @override
  String get inboxRequestsMarkAllReadShort => 'Tandakan semua sudah dibaca';

  @override
  String get inboxRequestsDismissed => 'Diketepikan';

  @override
  String get inboxRequestsDismissedEmpty => 'Tiada perbualan diketepikan';

  @override
  String get inboxRequestDismiss => 'Ketepikan';

  @override
  String get inboxRequestRestore => 'Pulihkan';

  @override
  String get inboxThreadMarkRead => 'Tandakan sudah dibaca';

  @override
  String get inboxThreadMarkedRead => 'Ditandakan sudah dibaca';

  @override
  String get videoEditorLayoutLabel => 'Susun atur';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Susun klip dalam skrin terbahagi';

  @override
  String get videoEditorMakeSquareLabel => 'Segi empat sama';

  @override
  String get videoEditorMakeVerticalLabel => 'Menegak';

  @override
  String get videoEditorMakeSquareSemanticLabel =>
      'Jadikan video segi empat sama';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Jadikan video menegak';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Video kini segi empat sama';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Video kini menegak';

  @override
  String get videoEditorLayoutTitle => 'Susun atur';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Tutup susun atur';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Letakkan susun atur';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Sebelah-menyebelah';

  @override
  String get videoEditorLayoutPresetStacked => 'Atas bawah';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Tiga baris';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Satu atas dua';

  @override
  String get videoEditorLayoutPresetGrid => 'Grid empat';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Tiga sebelah-menyebelah';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Dua atas satu';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Satu sebelah dua';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Dua sebelah satu';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Satu atas tiga';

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
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Sebelah-menyebelah condong';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Atas bawah condong';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Tiga baris condong';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Empat sebelah-menyebelah';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Empat baris';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Tiga atas satu';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Satu sebelah tiga';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Tiga sebelah satu';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Tetingkap bulat, kiri atas';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Tetingkap bulat, kanan atas';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Tetingkap bulat, kiri bawah';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Tetingkap bulat, kanan bawah';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Dua tetingkap bulat';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Tiga tetingkap bulat';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Sel $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Sel $number, kosong';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Ganti klip dalam sel';

  @override
  String get videoEditorLayoutRemoveClipLabel =>
      'Alih keluar klip daripada sel';

  @override
  String get videoEditorLayoutGapLabel => 'Jarak';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Warna sempadan';

  @override
  String get videoEditorLayoutApplying => 'Menyusun susun atur anda…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Langkah $step daripada $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Susun atur tidak dapat diletakkan. Cuba lagi.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Sesetengah klip tidak muat — semua sel sudah penuh.';

  @override
  String userRowPosted(String time) {
    return 'Disiarkan $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Keluar kumpulan';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Ahli kumpulan';

  @override
  String get inboxRenameGroup => 'Namakan semula kumpulan';

  @override
  String get inboxGroupNameLabel => 'Nama kumpulan';

  @override
  String get inboxRenameGroupSave => 'Simpan';

  @override
  String get inboxRenameGroupFailed =>
      'Kumpulan tidak dapat dinamakan semula. Cuba lagi.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Anda menamakan semula kumpulan kepada “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender menamakan semula kumpulan kepada “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Kumpulan dinamakan semula kepada “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Keluar kumpulan?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Ia hilang daripada peti masuk anda, dan mesej baharu tidak akan membawanya kembali. Tulis dalam kumpulan itu lagi untuk menyertainya semula. Ahli lain tidak dimaklumkan.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Keluar';

  @override
  String get inboxLeftGroup => 'Anda telah keluar daripada kumpulan';

  @override
  String get listPrivateConversionTooLarge =>
      'Senarai ini terlalu besar untuk dijadikan peribadi. Alih keluar beberapa video dahulu. Suntingan anda kekal di sini dan belum disimpan.';

  @override
  String get listsDiscoveryLoadingLabel => 'Memuatkan senarai';

  @override
  String get listsDiscoveryEmpty =>
      'Tiada senarai yang muncul kali ini. Tarik untuk muat semula.';

  @override
  String get listSearchPeopleUnavailable =>
      'Senarai orang tidak tersedia buat masa ini.';

  @override
  String get listSearchVideosUnavailable =>
      'Senarai video tidak tersedia buat masa ini.';

  @override
  String get authAccountCleanupFailed =>
      'Data akaun sebelumnya tidak dapat dipadamkan. Cuba lagi.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Cari orang';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Alih keluar $name daripada senarai';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Tidak dapat mengemas kini senarai. Sila cuba lagi.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Tambah $name ke senarai';
  }

  @override
  String get listMakePublicLabel => 'Jadikan awam';

  @override
  String get listMakePublicSubtitle =>
      'Benarkan orang lain melihat senarai ini';

  @override
  String get listVideoNotAdded =>
      'Senarai anda telah dibuat, tetapi video ini tidak ditambahkan.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Menjadikan senarai ini peribadi turut mengalih keluar kolaboratornya.';

  @override
  String get listVideoPendingSync =>
      'Senarai dan video anda disimpan di sini. Video sedang menunggu untuk disegerakkan.';

  @override
  String get listRetrySync => 'Segerakkan sekarang';

  @override
  String get listRelayBlocked =>
      'Geganti menolak perubahan ini. Suntingan anda disimpan pada peranti ini.';

  @override
  String get listConflictNotice =>
      'Senarai ini telah berubah di tempat lain. Suntingan setempat anda masih disimpan di sini.';

  @override
  String get listUseLatestVersion => 'Guna senarai disegerakkan terkini';

  @override
  String get listDiscardDraftConfirmation =>
      'Ini akan membuang suntingan setempat anda dan menggantikannya dengan senarai disegerakkan terkini.';

  @override
  String get listDiscardLocalEdits => 'Buang suntingan setempat';

  @override
  String get listPermissionsUnconfirmed =>
      'Perubahan ini tidak dapat disahkan. Cuba lagi.';

  @override
  String get listRecoveryPending =>
      'Senarai ini mempunyai perubahan yang menunggu untuk disegerakkan.';

  @override
  String get listPermissionsRecoveryPending =>
      'Perubahan anda diterima. Ketik Segerakkan sekarang untuk menyelesaikan penyimpanan. Penyuntingan dijeda sehingga selesai.';

  @override
  String get listRecoveryReadOnly =>
      'Sesetengah perubahan yang disimpan pada senarai video perlu dipulihkan. Anda boleh melihat senarai video, tetapi penyuntingan dijeda.';

  @override
  String get listAddToLists => 'Tambah ke senarai';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Pemadaman akaun anda sedang diproses, tetapi kami tidak dapat menyelesaikan log keluar. Cuba lagi.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Akaun Divine anda telah dipadamkan, tetapi anda masih dilog masuk pada peranti ini. Cuba lagi.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Gelung dilancarkan';

  @override
  String get videoEditorLoopRepairProgress => 'Menjajarkan gelung anda…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Gelung dilancarkan. $seconds s dibuang.';
  }

  @override
  String get notificationFromDivine => 'Daripada Divine';

  @override
  String get announcementUnavailable => 'Pengumuman ini tidak lagi tersedia.';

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
  String get creatorHighlightLabel => 'Sorotan harian anda';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Video yang anda hasilkan hari ini: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Hari berkarya minggu ini: $count. Teruskan berkarya.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Jumlah tontonan setakat ini bagi video yang anda siarkan minggu ini: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Paling banyak ditonton antara video yang anda siarkan minggu ini';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tontonan setakat ini: $countString, dan terus bertambah.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Jumlah sukaan setakat ini bagi video yang anda siarkan minggu ini: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Jumlah komen setakat ini bagi video yang anda siarkan minggu ini: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Lihat statistik anda';

  @override
  String get creatorHighlightInvite => 'Ajak rakan anda';

  @override
  String get inviteFriendsTitle => 'Ajak rakan anda';

  @override
  String get inviteFriendsMessageLabel => 'Mesej anda';

  @override
  String get inviteFriendsDefaultMessage =>
      'Masih ingat Vine? Vine dah kembali, dan AI dah diharamkan!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Pautan anda ditambah di hujung: $url';
  }

  @override
  String get inviteFriendsShare => 'Kongsi';

  @override
  String get inviteFriendsShareFailed =>
      'Tidak dapat membuka perkongsian. Cuba lagi.';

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
      'Jom buat video bersama! Buka Divine, sertai bilik saya dan rakam bahagian anda.';

  @override
  String get collabRoomJoinDmBody =>
      'Saya join! Tak sabar nak rakam bahagian saya.';

  @override
  String get collabRoomDeclineDmBody =>
      'Kali ini tak dapat. Selamat berseronok!';

  @override
  String get collabRoomLeaveDmBody => 'Saya keluar dari bilik video kita.';

  @override
  String get collabRoomStartedDmBody =>
      'Kita mula merakam! Buka Divine dan rakam bahagian anda.';

  @override
  String get collabRoomPostedDmBody =>
      'Video kita dah keluar! Terima kasih kerana turut serta.';

  @override
  String get collabRoomCancelledDmBody => 'Saya batalkan bilik video kita.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Ada perubahan dalam bilik video kita. Buka Divine untuk lihat.';

  @override
  String get collabRoomCameraMode => 'Bersama';

  @override
  String get collabRoomTitle => 'Buat bersama';

  @override
  String get collabRoomMissing => 'Bilik ini sudah tiada.';

  @override
  String get collabRoomYou => 'Anda';

  @override
  String get collabRoomHost => 'Hos';

  @override
  String get collabRoomStatusInvited => 'Dijemput';

  @override
  String get collabRoomStatusJoined => 'Sertai';

  @override
  String get collabRoomStatusPartIn => 'Bahagian masuk';

  @override
  String get collabRoomStatusDeclined => 'Tak dapat';

  @override
  String get collabRoomStatusLeft => 'Keluar';

  @override
  String get collabRoomStatusRemoved => 'Tiada kali ini';

  @override
  String get collabRoomPickLayout => 'Pilih susun atur';

  @override
  String get collabRoomStartButton => 'Mula merakam';

  @override
  String get collabRoomStartHint =>
      'Mulakan selepas ada yang menyertai. Sesiapa yang belum menyertai pada masa itu tidak terlibat kali ini.';

  @override
  String get collabRoomWaitingForHost => 'Menunggu hos mula merakam.';

  @override
  String get collabRoomJoinButton => 'Sertai';

  @override
  String get collabRoomLeaveButton => 'Keluar bilik';

  @override
  String get collabRoomFilmPartButton => 'Rakam bahagian saya';

  @override
  String get collabRoomRefilmPartButton => 'Rakam semula';

  @override
  String get collabRoomFilmHint =>
      'Semua orang merakam bahagian sendiri. Ia dipotong mengikut bentuk sel anda.';

  @override
  String get collabRoomComposeButton => 'Gabungkan';

  @override
  String get collabRoomComposeWaiting => 'Menunggu bahagian semua orang.';

  @override
  String get collabRoomSoundHint => 'Ketik satu bahagian untuk guna bunyinya.';

  @override
  String get collabRoomSoundSemanticLabel => 'Guna bunyi bahagian ini';

  @override
  String get collabRoomRemoveMember => 'Buang';

  @override
  String get collabRoomCancelButton => 'Batalkan';

  @override
  String get collabRoomCancelConfirmTitle => 'Batalkan video ini?';

  @override
  String get collabRoomCancelConfirmBody => 'Bilik ditutup untuk semua orang.';

  @override
  String get collabRoomPickNewLayout =>
      'Ada yang keluar. Pilih susun atur untuk yang masih ada.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Ada yang menyertai. Pilih susun atur untuk semua.';

  @override
  String get collabRoomComposing => 'Sedang menggabungkan…';

  @override
  String get collabRoomComposeFailed =>
      'Video tidak dapat digabungkan. Cuba lagi.';

  @override
  String get collabRoomPosted => 'Video ini dah keluar. Syabas, semua!';

  @override
  String get collabRoomCancelled => 'Bilik ini telah dibatalkan.';

  @override
  String get collabRoomActionFailed =>
      'Tak berjaya. Semak sambungan anda dan cuba lagi.';

  @override
  String get collabRoomRemovedYou => 'Anda tiada dalam yang ini.';

  @override
  String get collabRoomDeclinedYou => 'Anda menolak yang ini.';

  @override
  String get collabRoomPartSent =>
      'Bahagian anda dah masuk. Hos akan gabungkan semuanya.';

  @override
  String get collabRoomPartTitle => 'Bahagian anda';

  @override
  String get collabRoomPartRendering => 'Menyediakan bahagian anda…';

  @override
  String get collabRoomPartRenderFailed =>
      'Bahagian anda tidak dapat disediakan.';

  @override
  String get collabRoomPartSendButton => 'Hantar bahagian saya';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Memuat naik bahagian anda… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Dimuat naik. Sedia untuk dihantar.';

  @override
  String get collabRoomInviteAgain => 'Jemput semula';

  @override
  String get collabRoomLeaveConfirmTitle => 'Keluar dari bilik ini?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Hanya hos boleh menjemput anda semula.';

  @override
  String get collabRoomPartSendFailed =>
      'Bahagian anda tidak dapat dihantar. Cuba lagi.';

  @override
  String get collabRoomLobbyTitle => 'Buat video bersama';

  @override
  String get collabRoomLobbyBody =>
      'Jemput sehingga 3 rakan. Semua orang merakam bahagian sendiri, dan semuanya bergabung dalam satu video skrin terbahagi.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Sehingga 3 rakan. Satu video skrin terbahagi.';

  @override
  String get collabRoomLobbyInvite => 'Jemput rakan';

  @override
  String get collabRoomInvitePickerTitle => 'Siapa yang join?';

  @override
  String get collabRoomTileHosting => 'Bilik anda sendiri';

  @override
  String get collabRoomTileGuest => 'Bilik rakan';

  @override
  String collabRoomTileOwner(String name) {
    return 'Bilik $name';
  }

  @override
  String get collabRoomTileInvited => 'Anda dijemput';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Merakam bahagian · $done daripada $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Menunggu orang menyertai';

  @override
  String get collabRoomPhaseReady => 'Sedia untuk mula merakam';

  @override
  String get collabRoomPhaseWaitingForHost => 'Menunggu hos mula merakam';

  @override
  String get collabRoomCreateFailed =>
      'Jemputan tidak dapat dihantar. Cuba lagi.';

  @override
  String get collabRoomInviteCardTitle => 'Jom buat video bersama';

  @override
  String get collabRoomInviteCardBody =>
      'Sertai bilik, dan semua orang merakam bahagian sendiri.';

  @override
  String get collabRoomOpenButton => 'Buka bilik';

  @override
  String get collabRoomCallMute => 'Senyapkan';

  @override
  String get collabRoomCallUnmute => 'Nyahsenyap';

  @override
  String get collabRoomCallCameraOn => 'Hidupkan kamera';

  @override
  String get collabRoomCallCameraOff => 'Matikan kamera';

  @override
  String get collabRoomCallConnecting => 'Menyambung panggilan anda…';

  @override
  String get collabRoomCallFailed =>
      'Panggilan tidak dapat dimulakan. Pastikan Divine dibenarkan menggunakan mikrofon anda.';

  @override
  String get collabRoomCallUnreachable =>
      'Tidak dapat menghubungi yang lain. Semak sambungan anda dan cuba lagi.';

  @override
  String get collabRoomCallJoin => 'Sertai panggilan';

  @override
  String get collabRoomCallCameraFailed =>
      'Kamera anda tidak dapat dihidupkan.';

  @override
  String get collabRoomCallMuted => 'Disenyapkan';

  @override
  String get collabRoomSwapSeatHint =>
      'Ketik dua tempat dalam susun atur untuk menukarnya.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Tukar tempat ini';

  @override
  String get collabRoomArrangementSideBySide => 'Sebelah-menyebelah';

  @override
  String get collabRoomArrangementSeries => 'Satu demi satu';

  @override
  String get collabRoomPartLengthLabel => 'Setiap bahagian';

  @override
  String get collabRoomSwapOrderHint =>
      'Ketik dua bahagian untuk menukar susunannya.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Semua orang merakam bahagian sendiri, sehingga $seconds saat. Bahagian dimainkan satu demi satu.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Semua bahagian sudah masuk. Gabungkan sekarang!';

  @override
  String get badgeDiscoveryTitle => 'Lencana menyatukan orang ramai';

  @override
  String get badgeDiscoveryBody =>
      'Sesiapa sahaja boleh mencipta dan menganugerahkan lencana. Anda memilih lencana yang muncul pada profil anda. Terokai lencana untuk mengenali komunitinya dan mengikuti ahlinya.';

  @override
  String get badgeDiscoveryMyBadges => 'Lencana saya';

  @override
  String get badgeDiscoveryEmpty =>
      'Belum ada komuniti ditemui. Tarik ke bawah untuk mencuba lagi.';

  @override
  String get badgeCommunityFollowHint =>
      'Menambahkan video komuniti pada suapan Mengikuti anda. Ikuti orang secara individu.';

  @override
  String get badgeOfficialLabel => 'Rasmi';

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
    return 'Ketahui lebih lanjut di $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Video daripada $badgeName';
  }

  @override
  String get menuBarEdit => 'Sunting';

  @override
  String get menuBarUndo => 'Buat Asal';

  @override
  String get menuBarRedo => 'Buat Semula';

  @override
  String get menuBarCut => 'Potong';

  @override
  String get menuBarCopy => 'Salin';

  @override
  String get menuBarPaste => 'Tampal';

  @override
  String get menuBarSelectAll => 'Pilih Semua';

  @override
  String get menuBarView => 'Paparan';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Video Sebelumnya';

  @override
  String get menuBarNextVideo => 'Video Seterusnya';

  @override
  String get menuBarPlayPause => 'Main/Jeda';

  @override
  String get menuBarMute => 'Senyapkan';

  @override
  String get menuBarUnmute => 'Nyahsenyap';

  @override
  String get menuBarWindow => 'Tetingkap';

  @override
  String get menuBarHelp => 'Bantuan';

  @override
  String get emailConfirmationTitle => 'Sahkan e-mel anda';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Kami telah menghantar pautan ke $email. Ketik pautan itu untuk membuka mesej dan pastikan anda sentiasa boleh kembali ke akaun anda.';
  }

  @override
  String get emailConfirmationResendButton => 'Hantar semula e-mel';

  @override
  String emailConfirmationNotice(String email) {
    return 'Anda sudah masuk! Semak $email untuk mengesahkan akaun anda.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Pengesahan diminta. Semak peti masuk anda.';

  @override
  String get emailConfirmationResendFailed =>
      'Tidak dapat dihantar. Cuba lagi sekejap lagi.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Sahkan e-mel anda untuk mula menghantar mesej';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Ketik pautan yang kami hantar ke $email. Selepas itu, mesej milik anda sepenuhnya.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Cari pautan pengesahan dalam peti masuk anda.';

  @override
  String get emailConfirmationDone => 'E-mel disahkan. Mesej sudah dibuka.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-mel disahkan.';

  @override
  String get emailConfirmationAddEmailTitle => 'Tambah e-mel';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Akaun anda tiada e-mel buat masa ini. Tambah satu supaya anda sentiasa boleh kembali ke akaun anda.';

  @override
  String get emailConfirmationAddEmailButton => 'Tambah e-mel';

  @override
  String get emailConfirmationSendBlocked =>
      'Sahkan e-mel anda untuk menghantar mesej.';

  @override
  String get emailConfirmationCapReached =>
      'Anda telah mencapai had sejam untuk akaun baharu. Sahkan e-mel anda untuk menghapuskan had ini.';

  @override
  String get findPeopleTitle => 'Cari orang';

  @override
  String get findPeopleDescription =>
      'Ikuti pencipta aktif dan arkib Vine yang dipulihkan.';

  @override
  String get findPeopleSuggested => 'Dicadangkan untuk anda';

  @override
  String get findPeopleArchive => 'Arkib Vine yang dipulihkan';

  @override
  String get findPeopleEmpty =>
      'Tiada lagi cadangan buat masa ini. Cuba cari seseorang.';

  @override
  String get findPeopleDismiss => 'Abaikan cadangan';

  @override
  String get findPeopleLoadMore => 'Muat lagi';

  @override
  String get findPeopleContinueWatching => 'Teruskan menonton';

  @override
  String get settingsSearchHint => 'Cari tetapan';

  @override
  String get settingsSearchNoResults =>
      'Tiada tetapan ditemui. Cuba perkataan lain.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'saiz fon huruf zum besarkan kecilkan lebih besar lebih kecil kebolehcapaian';

  @override
  String get settingsSearchAppearanceKeywords =>
      'tema mod gelap mod cerah warna';

  @override
  String get libraryBackupTitle => 'Sandaran pustaka';

  @override
  String get settingsStorageBackupDescription =>
      'Pindahkan klip dan draf anda ke peranti lain. Kelayakan kandungannya turut dibawa.';

  @override
  String get settingsStorageBackupButton => 'Sandarkan atau pulihkan';

  @override
  String get libraryBackupIntro =>
      'Simpan klip dan draf anda dalam satu fail, kemudian pulihkannya pada peranti lain. Kelayakan kandungan kekal bersama klip anda.';

  @override
  String get libraryBackupEncryptionNote =>
      'Fail ini disulitkan. Hanya akaun anda yang boleh membukanya.';

  @override
  String get libraryBackupBackUpButton => 'Sandarkan pustaka';

  @override
  String get libraryBackupRestoreButton => 'Pulihkan daripada sandaran';

  @override
  String get libraryBackupPreparing => 'Menyediakan pustaka anda…';

  @override
  String get libraryBackupWriting => 'Menyimpan sandaran…';

  @override
  String get libraryBackupReading => 'Membuka sandaran…';

  @override
  String get libraryBackupRestoring => 'Memulihkan pustaka…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done daripada $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'Biarkan Divine terbuka sehingga selesai.';

  @override
  String get libraryBackupSavedTitle => 'Sandaran disimpan';

  @override
  String get libraryBackupRestoredTitle => 'Pustaka dipulihkan';

  @override
  String get libraryBackupSizeLabel => 'Saiz';

  @override
  String get libraryBackupLeftOutTitle => 'Sesetengah klip tidak disertakan';

  @override
  String get libraryBackupLeftOutIntro =>
      'Sandaran hanya menyimpan klip yang mempunyai kelayakan kandungan dan draf yang semua klipnya mempunyainya, supaya semua yang dipulihkan masih terbukti dirakam dengan Divine. Ini tidak boleh dimasukkan:';

  @override
  String get libraryBackupLeftOutLabel => 'Klip yang ditinggalkan';

  @override
  String get libraryBackupBackUpRestButton => 'Sandarkan selebihnya';

  @override
  String get libraryBackupNothingLeft =>
      'Belum ada apa-apa yang boleh dimasukkan ke dalam sandaran.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Fail videonya sudah tiada pada peranti ini.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Kelayakan kandungannya tidak dapat ditambah sekarang, mungkin kerana anda di luar talian. Sandarkan semula kemudian untuk memasukkannya.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Versi Divine ini tidak dapat menambah kelayakan kandungan.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Klip stop-motion dibuat daripada foto, dan foto tidak boleh membawa kelayakan kandungan.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Klip ini tiada kelayakan kandungan, dan Divine tidak dapat menambahnya kemudian.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Kelayakan kandungannya tidak mengesahkan bahawa klip ini dirakam dengan Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Draf yang ditinggalkan';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Salah satu klipnya sudah tiada pada peranti ini.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Kelayakan kandungan untuk salah satu klipnya tidak dapat ditambah sekarang, mungkin kerana anda di luar talian. Sandarkan semula kemudian untuk memasukkannya.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Salah satu klipnya tiada kelayakan kandungan, dan Divine tidak dapat menambahnya kemudian.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Kelayakan kandungan salah satu klipnya tidak mengesahkan bahawa klip itu dirakam dengan Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Sudah ada pada peranti ini';

  @override
  String get libraryBackupUnreadableLabel => 'Dilangkau, tidak dapat dibaca';

  @override
  String get libraryBackupUnprovenLabel =>
      'Dilangkau, tiada kelayakan kandungan yang sah';

  @override
  String get libraryBackupDoneButton => 'Selesai';

  @override
  String get libraryBackupUnavailable =>
      'Akaun anda belum sedia. Cuba lagi sebentar nanti.';

  @override
  String get libraryBackupNothingToBackUp =>
      'Belum ada apa-apa untuk disandarkan.';

  @override
  String get libraryBackupSignerFailed =>
      'Kunci akaun anda tidak dapat dicapai. Semak sambungan anda dan cuba lagi.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Kelayakan kandungan tidak dapat disemak. Sambung ke internet dan cuba lagi.';

  @override
  String get libraryBackupWrongAccount =>
      'Sandaran ini milik akaun lain. Log masuk dengan akaun itu untuk memulihkannya.';

  @override
  String get libraryBackupNotABackup => 'Fail ini bukan sandaran Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Sandaran ini daripada versi Divine yang lebih baharu. Kemas kini aplikasi dan cuba lagi.';

  @override
  String get libraryBackupDamaged =>
      'Sandaran ini rosak. Tiada apa-apa dipulihkan.';

  @override
  String get libraryBackupStorageFailed =>
      'Fail tidak dapat dibaca atau ditulis. Pastikan ruang mencukupi dan cuba lagi.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Tetapan kandungan NSFW diuruskan di divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Video ini terhad mengikut umur. Urus tetapan kandungan dewasa di divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine tidak bertolak ansur terhadap kandungan yang tidak wajar atau pengguna yang menyalahgunakan platform.';

  @override
  String get cameraTipsOpenLabel => 'Tip 6 saat';

  @override
  String get cameraTipsSheetTitle => 'Tip 6 Saat';

  @override
  String get cameraTipsAttribution => 'Tutorial oleh @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Untuk alat ini';

  @override
  String get cameraTipsMoreSection => 'Lagi tip 6 saat';

  @override
  String get cameraTipsAllSection => 'Tonton tutorial 6 saat';

  @override
  String get cameraTipsLoadErrorTitle => 'Tidak dapat memuatkan tutorial video';

  @override
  String get cameraTipsLoadErrorRetry => 'Cuba lagi';

  @override
  String get cameraTipsEmptyMessage =>
      'Semak semula tidak lama lagi untuk tutorial 6 saat baharu daripada @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Mainkan tutorial';

  @override
  String get cameraTipsPauseVideoLabel => 'Jeda tutorial';

  @override
  String get cameraTipsClosePlayerLabel => 'Tutup pemain tutorial';

  @override
  String get cameraTipsFullscreenLabel => 'Tonton tutorial skrin penuh';

  @override
  String get cameraTipsExitFullscreenLabel => 'Keluar dari skrin penuh';

  @override
  String get cameraTipsLoadingLabel => 'Memuatkan tutorial';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Muzik: $work oleh $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Pencipta';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author di $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Lesen';

  @override
  String get cameraTipsCreditEdited => 'Disunting untuk tutorial ini';

  @override
  String get cameraTipsVideoUnavailable =>
      'Pratonton tidak tersedia buat masa ini';

  @override
  String get cameraTipsQuickTipCapture =>
      'Ketik atau tahan pengatup untuk merakam klip hingga 6 saat, kemudian kemaskan di editor.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Ketik pengatup untuk merakam satu bingkai setiap kali dan bina animasi gelung.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Jemput rakan untuk merakam gelung 6 saat skrin belah bersama-sama.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Ketik dan tahan di mana-mana pada pratonton segi empat untuk merakam gelung 6 saat segera.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Setiap video Divine dirakam dalam aplikasi bagi mengekalkan suapan buatan manusia.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Pangkas klip, tambah bunyi, lukis, atau letak pelekat — draf anda kekal selamat semasa meneroka.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Gayakan teks tindanan dan seret ke mana-mana pada bingkai anda.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Lakar terus pada video anda, serlahkan detik, atau tutup bahagian yang ingin disembunyikan.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Tambah sebutan, gesaan, atau pelekat balasan supaya orang lain boleh sertai gelung anda.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Lapiskan muzik, bunyi tersuai, atau suara latar dan selaraskan masanya dengan klip anda.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Susun klip dalam reka letak skrin belah atau pisahkan klip sebagai tindanan terapung.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Gabungkan kesan visual, penapis, atau pelarasan warna untuk gaya gelung tersendiri.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Ketik atau tahan untuk merakam';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Ketik untuk merakam bingkai';

  @override
  String get videoRecorderShutterHintClassic =>
      'Ketik & tahan di mana-mana untuk merakam';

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
  String get walletDisabledMessage => 'Dompet tidak tersedia untuk akaun ini.';

  @override
  String get walletApprovalNeededTitle => 'Luluskan tetapan dompet';

  @override
  String get walletApprovalNeededBody =>
      'Penandatangan anda memerlukan kebenaran untuk menyediakan dompet Cashu anda.';

  @override
  String get walletApprovalNeededAction => 'Cuba lagi';

  @override
  String get walletPendingRecoveryNotice =>
      'Menyemak pembayaran terdahulu di latar belakang. Muat semula jika baki kelihatan tidak lengkap.';

  @override
  String get walletRefreshTooltip => 'Muat semula dompet';

  @override
  String get walletDepositAction => 'Deposit';

  @override
  String get walletWithdrawAction => 'Keluar';

  @override
  String get walletReceiveTokenAction => 'Terima token';

  @override
  String get walletSendTokenAction => 'Hantar token';

  @override
  String get walletDepositTitle => 'Deposit melalui Lightning';

  @override
  String get walletAmountSatsLabel => 'Jumlah (sats)';

  @override
  String get walletCreateInvoiceAction => 'Cipta invois';

  @override
  String get walletInvoiceReadyTitle => 'Invois Lightning';

  @override
  String get walletCopyInvoiceAction => 'Salin invois';

  @override
  String get walletInvoiceCopied => 'Invois disalin ke papan keratan';

  @override
  String get walletCheckPaymentAction => 'Semak pembayaran';

  @override
  String get walletDismissAction => 'Tutup';

  @override
  String get walletWithdrawTitle => 'Bayar invois Lightning';

  @override
  String get walletInvoiceInputLabel => 'Invois BOLT11';

  @override
  String get walletPayInvoiceAction => 'Bayar invois';

  @override
  String get walletReceiveTokenTitle => 'Tebus token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Tebus';

  @override
  String get walletSendTokenTitle => 'Cipta token Cashu';

  @override
  String get walletExportTokenAction => 'Cipta token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu sedia';

  @override
  String get walletCopyTokenAction => 'Salin token';

  @override
  String get walletTokenCopied => 'Token disalin ke papan keratan';

  @override
  String get walletLightningAddressCopied => 'Alamat Lightning disalin';

  @override
  String get walletMintsSectionTitle => 'Mint';

  @override
  String get walletNoMintsConfigured => 'Tiada mint dikonfigurasikan lagi.';

  @override
  String get walletAddMintAction => 'Tambah mint';

  @override
  String get walletAddMintTitle => 'Tambah mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL mint';

  @override
  String get walletHistorySectionTitle => 'Aktiviti terkini';

  @override
  String get walletHistoryEmpty => 'Tiada aktiviti dompet lagi.';

  @override
  String get walletHistoryReceived => 'Diterima';

  @override
  String get walletHistorySent => 'Dihantar';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ditambah $count sats ke dompet anda',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Invois belum dibayar. Bayar invois dan semak semula.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Menebus $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Token $count sats dicipta',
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
  String get walletFeedbackWithdrawPending => 'Pembayaran menunggu pengesahan.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Status pembayaran tidak pasti — dana mungkin masih dalam proses. Muat semula dompet sebelum mencuba lagi.';

  @override
  String get walletFeedbackMintAdded => 'Mint ditambah';

  @override
  String get walletPaymentInsufficientBalance =>
      'Sats tidak mencukupi untuk menampung amaun dan fi.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Penerima ini tidak boleh menerima Zap.';

  @override
  String get walletGenericError => 'Operasi dompet gagal';

  @override
  String get walletNotReadyError =>
      'Dompet belum sedia. Buka Dompet dalam Tetapan untuk melengkapkan persediaan.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Zap $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Hantar Zap';

  @override
  String get zapCustomAmountLabel => 'Jumlah tersuai (sats)';

  @override
  String get zapCommentLabel => 'Nota (mungkin dapat dilihat umum)';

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
      'Baki tidak mencukupi. Deposit sats melalui Lightning untuk meneruskan.';

  @override
  String get zapAddSatsAction => 'Tambah sats melalui Lightning';

  @override
  String get zapSendingLabel => 'Menghantar Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berjaya Zap $count sats',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap menunggu pengesahan';

  @override
  String get zapUncertainTitle => 'Status Zap tidak pasti';

  @override
  String get zapUncertainBody =>
      'Pembayaran ini mungkin masih dalam proses. Jangan cuba semula tanpa semakan — muat semula dompet anda dahulu.';

  @override
  String get zapFailedTitle => 'Zap gagal';

  @override
  String get zapDoneAction => 'Selesai';

  @override
  String get zapRetryAction => 'Cuba lagi';

  @override
  String get zapCancelAction => 'Batal';

  @override
  String get walletPaymentSendingDisabled =>
      'Penghantaran Zap dinyahdayakan untuk akaun ini.';

  @override
  String get walletPaymentInvalidInput =>
      'Sila semak invois atau token dan cuba lagi.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Alihkan dana dompet anda dahulu';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Dompet anda masih menyimpan baki ecash. Keluarkan atau eksport baki anda sebelum memadamkan akaun ini — kunci tandatangan yang dipadam tidak dapat dipulihkan.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Pembayaran dompet masih diselesaikan di latar belakang. Buka dompet anda dan muat semula sehingga selesai sebelum memadamkan akaun ini.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Anda mempunyai token Cashu dieksport yang belum dituntut. Semak statusnya atau ambil semula sebelum memadamkan akaun ini.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Fail dompet setempat wujud pada peranti ini, tetapi kunci penyulitannya tidak dapat dibaca. Semak dompet anda sebelum memadamkan akaun ini.';

  @override
  String get walletOpenWalletAction => 'Buka Dompet';

  @override
  String get walletCustodyDisclosure =>
      'Baki ecash dipegang oleh mint Cashu anda, bukan oleh Divine. Divine tidak dapat memulihkan dana jika sesebuah mint ditutup atau berhenti menerima token.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Penghantaran Zap dan deposit baharu dinyahdayakan untuk akaun ini. Anda masih boleh mengeluarkan atau mengeksport baki yang tinggal.';

  @override
  String get walletTakeBackTokenAction => 'Ambil semula';

  @override
  String get walletReviewPaymentAction => 'Semak pembayaran';

  @override
  String get walletReviewTokenAction => 'Semak token';

  @override
  String get walletPreviewAmountLabel => 'Amaun';

  @override
  String get walletWithdrawFeeReserveLabel => 'Rizab fi maksimum';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Sunting';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Token ini datang daripada mint yang tidak dikenali ($mintHost). Hanya tebus token daripada mint yang anda percayai.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Anda mempunyai invois deposit Lightning aktif yang belum tamat tempoh. Buka dompet anda dan semak pembayaran sebelum memadamkan akaun ini.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Dompet anda masih menyimpan $count sats. Keluarkan atau eksport baki anda sebelum memadamkan akaun ini — kunci tandatangan yang dipadam tidak dapat dipulihkan.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Padam juga';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Hilang dana dompet secara kekal?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Memadamkan akaun ini memadamkan kunci tandatangannya secara kekal. Sebarang baki ecash yang tinggal atau pembayaran belum selesai akan hilang selama-lamanya dan tidak dapat dipulihkan oleh Divine.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Memadamkan akaun ini memadamkan kunci tandatangannya secara kekal. Baki $count sats anda akan hilang selama-lamanya dan tidak dapat dipulihkan oleh Divine.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction =>
      'Padam dan korbankan dana';

  @override
  String get yearInReviewTitle => '2026 dalam Gelung';

  @override
  String get yearInReviewUnavailable => 'Imbas kembali anda tidak tersedia.';

  @override
  String yearInReviewThrough(String date) {
    return 'Hingga $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Paparkan statistik saya';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString video saya yang paling disukai';
  }

  @override
  String get yearInReviewTagline => 'Jumpa lagi dalam gelung seterusnya.';

  @override
  String get yearInReviewPreview => 'Buat imbas kembali saya';

  @override
  String get yearInReviewSharePost => 'Kongsi siaran';

  @override
  String get yearInReviewPublicPost =>
      'Sesiapa sahaja boleh menonton dan berkongsi siaran ini.';

  @override
  String get yearInReviewPost => 'Siarkan di Divine';

  @override
  String get yearInReviewCommunity => 'Setahun Divine dalam gelung';

  @override
  String get yearInReviewPosts => 'Video yang saya kongsi';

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
      'Beberapa video tidak tersedia dan tidak disertakan dalam imbas kembali ini.';

  @override
  String get watchHistoryTitle => 'Sejarah tontonan';

  @override
  String get watchHistorySettingsSubtitle =>
      'Video yang anda tonton pada peranti ini';

  @override
  String get watchHistoryEmptyTitle => 'Belum ada yang ditonton';

  @override
  String get watchHistoryEmptyMessage =>
      'Video yang anda tonton muncul di sini supaya anda boleh mencarinya semula.';

  @override
  String get watchHistoryClearLabel => 'Kosongkan sejarah tontonan';

  @override
  String get watchHistoryClearConfirmTitle =>
      'Kosongkan sejarah tontonan anda?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Sejarah ini akan dipadamkan daripada peranti ini dan tidak boleh dibuat asal. Video yang sudah anda tonton mungkin muncul semula dalam suapan anda.';

  @override
  String get watchHistoryClearConfirmButton => 'Kosongkan';

  @override
  String get watchHistoryClearFailed =>
      'Sejarah tontonan anda tidak dapat dikosongkan. Cuba lagi.';

  @override
  String get desktopRailActivity => 'Aktiviti';

  @override
  String get desktopRailLibrary => 'Pustaka';

  @override
  String get desktopRailCreate => 'Cipta';

  @override
  String get desktopToggleAutoAdvance => 'Maju automatik';

  @override
  String get desktopToggleReactions => 'Reaksi';

  @override
  String get desktopAboutMadeWith => 'Dibuat bersama';

  @override
  String get desktopProvenanceVerified => 'Disahkan';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Dirakam dengan kamera Divine dan ditandatangani pada peranti.';

  @override
  String get desktopProvenanceHowWeVerify => 'Cara kami mengesahkan';

  @override
  String get desktopMenuComment => 'Komen';

  @override
  String get desktopCopyLink => 'Salin pautan';

  @override
  String get desktopShareTitle => 'Kongsi loop';

  @override
  String get desktopShareSendTo => 'Hantar kepada';

  @override
  String get desktopShareSaveToLibrary => 'Simpan ke Pustaka';

  @override
  String get desktopShareEscToClose => 'Esc untuk tutup';

  @override
  String get desktopCreatorLatestLoops => 'Loop terkini';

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
    return 'Diikuti oleh $first, $second dan $count lagi';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Profil disahkan';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Lihat cara profil ini disahkan';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Profil ini telah mengesahkan kawalan ke atas akaun di bawah.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation mengesahkan kawalan ke atas akaun yang dipautkan, bukan identiti sah.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Buka profil $platform untuk $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Akaun dipautkan';
}
