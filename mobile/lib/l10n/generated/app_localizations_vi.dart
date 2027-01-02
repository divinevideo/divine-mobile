// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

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
  String get homeNewCreator => 'Nhà sáng tạo mới';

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
    return 'Chuyển sang $account để mở tin nhắn này?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Tin nhắn trực tiếp';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Hiện thông báo mà không hiển thị tên người gửi hay nội dung tin nhắn.';

  @override
  String get dmNotificationMessageUnavailable => 'Tin nhắn này không khả dụng.';

  @override
  String get devOptionsClipRecovery => 'Khôi phục clip';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Tìm các bản ghi được lưu dưới tài khoản khác và các tệp video không còn mục nào tham chiếu tới.';

  @override
  String get devOptionsClipRecoveryScan => 'Quét';

  @override
  String get devOptionsClipRecoveryFailure => 'Khôi phục clip không thành công';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return 'Đang hiển thị: $clips clip, $drafts bản nháp';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Bị ẩn dưới tài khoản khác';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '$clips clip, $drafts bản nháp';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Chuyển sang tài khoản này';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Tệp không được tham chiếu: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Dựng lại trong thư viện';

  @override
  String get devOptionsClipRecoveryEmpty => 'Không có gì để khôi phục';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return 'Đã khôi phục $count clip';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Đã sao chép báo cáo khôi phục';

  @override
  String get devOptionsStorageFootprint => 'Dung lượng đã dùng';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Mọi thư mục ứng dụng ghi vào. Xóa bộ nhớ đệm chỉ giải phóng một phần trong đó.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Đo';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Tổng: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied =>
      'Đã sao chép báo cáo dung lượng';

  @override
  String get devOptionsStorageFootprintFailure => 'Không đo được dung lượng';

  @override
  String get feedTuningMoreLabel => 'Thêm kiểu này';

  @override
  String get feedTuningLessLabel => 'Bớt kiểu này';

  @override
  String get feedTuningUndo => 'Hoàn tác';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Mở video được nhắc tới';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get settingsSecureAccount => 'Bảo mật tài khoản của bạn';

  @override
  String get settingsSessionExpired => 'Phiên đăng nhập đã hết hạn';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Đăng nhập lại để khôi phục toàn bộ quyền truy cập';

  @override
  String get settingsAccountRestoreFailed => 'Không thể khôi phục tài khoản';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Chúng mình không thể mở khóa tài khoản đó trên thiết bị này. Đăng nhập lại vào đó nghĩa là bạn sẽ đăng xuất khỏi tài khoản đang dùng.';

  @override
  String get settingsCreatorAnalytics => 'Phân tích nhà sáng tạo';

  @override
  String get settingsSupportCenter => 'Trung tâm hỗ trợ';

  @override
  String get settingsNotifications => 'Thông báo';

  @override
  String get settingsBlueskyPublishing => 'Đăng lên Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Quản lý việc đăng chéo lên Bluesky';

  @override
  String get settingsNostrSettings => 'Cài đặt Nostr';

  @override
  String get settingsIntegratedApps => 'Ứng dụng tích hợp';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Các ứng dụng bên thứ ba đã được duyệt chạy bên trong Divine';

  @override
  String get settingsExperimentalFeatures => 'Tính năng thử nghiệm';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Mấy tinh chỉnh có thể hơi \"khựng\"—tò mò thì thử nhé.';

  @override
  String get settingsLegal => 'Pháp lý';

  @override
  String get settingsIntegrationPermissions => 'Quyền tích hợp';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Xem lại và thu hồi các phê duyệt tích hợp đã lưu';

  @override
  String settingsVersion(String version) {
    return 'Phiên bản $version';
  }

  @override
  String get settingsVersionEmpty => 'Phiên bản';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Chế độ nhà phát triển đã được bật sẵn';

  @override
  String get settingsDeveloperModeEnabled => 'Đã bật chế độ nhà phát triển!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'Chạm thêm $count lần nữa để bật chế độ nhà phát triển';
  }

  @override
  String get settingsShareDivine => 'Chia sẻ Divine với bạn bè';

  @override
  String get settingsSwitchAccount => 'Chuyển tài khoản';

  @override
  String get settingsAddAnotherAccount => 'Thêm tài khoản khác';

  @override
  String get settingsAccountSwitchFailed =>
      'Không thể chuyển tài khoản. Vui lòng thử lại.';

  @override
  String get settingsUnsavedDraftsTitle => 'Bản nháp chưa lưu';

  @override
  String get settingsUploadInProgressTitle => 'Đang tải lên';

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
      other: 'các video của bạn sẽ ở lại dưới dạng bản nháp',
      one: 'video của bạn sẽ ở lại dưới dạng bản nháp',
    );
    return 'Bạn vẫn còn $count $_temp0 đang tải lên. Chuyển tài khoản sẽ dừng việc tải lên — $_temp1 trong tài khoản này.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bản nháp',
      one: 'bản nháp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bản nháp',
      one: 'bản nháp',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'chúng',
      one: 'nó',
    );
    return 'Bạn có $count $_temp0 chưa lưu. Chuyển tài khoản sẽ giữ lại $_temp1 của bạn, nhưng có thể bạn muốn đăng hoặc xem lại $_temp2 trước.';
  }

  @override
  String get settingsCancel => 'Hủy';

  @override
  String get settingsSwitchAnyway => 'Vẫn chuyển';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Phiên của tài khoản đó đã hết hạn. Đăng nhập lại vào đó nghĩa là bạn sẽ đăng xuất khỏi tài khoản đang dùng.';

  @override
  String get settingsAppVersionLabel => 'Phiên bản ứng dụng';

  @override
  String get settingsAppLanguage => 'Ngôn ngữ ứng dụng';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (mặc định của thiết bị)';
  }

  @override
  String get settingsAppLanguageTitle => 'Ngôn ngữ ứng dụng';

  @override
  String get settingsAppLanguageDescription =>
      'Chọn ngôn ngữ cho giao diện ứng dụng';

  @override
  String get settingsAppLanguageUseDeviceLanguage =>
      'Dùng ngôn ngữ của thiết bị';

  @override
  String get settingsGeneralTitle => 'Cài đặt chung';

  @override
  String get settingsContentSafetyTitle => 'Nội dung & An toàn';

  @override
  String get settingsPrivacySubtitle => 'Chọn dữ liệu sử dụng mà bạn chia sẻ';

  @override
  String get privacySettingsAnalyticsSection => 'Phân tích';

  @override
  String get privacySettingsShareUsage => 'Chia sẻ dữ liệu sử dụng';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Giúp bọn mình thấy mọi người thực sự dùng gì. Nếu bạn tắt, dữ liệu đang chờ trên thiết bị này sẽ bị xóa. Báo cáo sự cố vẫn được gửi để bọn mình sửa lỗi.';

  @override
  String get privacySettingsSaveFailed =>
      'Chúng tôi không lưu được. Dữ liệu sử dụng tạm thời vẫn tắt.';

  @override
  String get privacySettingsMessagesSection => 'Tin nhắn';

  @override
  String get privacySettingsTypingIndicators => 'Chỉ báo đang nhập';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Xem khi có ai đang nhập tin nhắn cho bạn. Khi một bản cập nhật cho phép Divine chia sẻ điều này, họ cũng sẽ thấy khi bạn đang nhập.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Chúng tôi không lưu được. Chỉ báo đang nhập vẫn giữ nguyên như trước.';

  @override
  String get generalSettingsSectionIntegrations => 'Tích hợp';

  @override
  String get generalSettingsSectionViewing => 'Xem';

  @override
  String get generalSettingsSectionCreating => 'Sáng tạo';

  @override
  String get generalSettingsSectionApp => 'Ứng dụng';

  @override
  String get appearanceSettingsTitle => 'Giao diện';

  @override
  String get appearanceSettingsSubtitle =>
      'Chọn kiểu hiển thị của Divine trên thiết bị này';

  @override
  String get appearanceSettingsSystem => 'Theo hệ thống';

  @override
  String get appearanceSettingsLight => 'Sáng';

  @override
  String get appearanceSettingsDark => 'Tối';

  @override
  String get appearanceSettingsTextSize => 'Cỡ chữ';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Theo cỡ chữ đã đặt trên thiết bị của bạn';

  @override
  String get appearanceSettingsTextSizeSmall => 'Nhỏ';

  @override
  String get appearanceSettingsTextSizeMedium => 'Vừa';

  @override
  String get appearanceSettingsTextSizeLarge => 'Lớn';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Rất lớn';

  @override
  String get generalSettingsClosedCaptions => 'Phụ đề';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Hiện phụ đề khi video có sẵn';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Chỉ video vuông';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Giữ bảng tin ở định dạng vuông cổ điển';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'loop',
    );
    return '$compactCount $_temp0 tổng cộng';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount tổng cộng';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Hiện tổng số loop';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Số loop của nhà sáng tạo trên tất cả video của họ';

  @override
  String get generalSettingsShowVideoLoops => 'Hiện số loop của video';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Số lần video bạn đang xem đã lặp lại';

  @override
  String get generalSettingsShowPublishedDate => 'Hiện ngày đăng';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Thời điểm video bạn đang xem được đăng';

  @override
  String get contentPreferencesTitle => 'Tùy chọn nội dung';

  @override
  String get contentPreferencesContentFilters => 'Bộ lọc nội dung';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Quản lý bộ lọc cảnh báo nội dung';

  @override
  String get contentPreferencesContentLanguage => 'Ngôn ngữ nội dung';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (mặc định của thiết bị)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Gắn thẻ ngôn ngữ cho video của bạn để người xem có thể lọc nội dung.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Dùng ngôn ngữ thiết bị (mặc định)';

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
      'Cho phép dùng lại âm thanh của tôi';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Khi bật, người khác có thể sử dụng âm thanh từ video của bạn';

  @override
  String get contentPreferencesMusicMode => 'Chế độ âm nhạc';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Tắt bộ lọc tiếng ồn vốn làm bẹp tiếng nhạc cụ. Hợp với âm nhạc, thô hơn với giọng nói.';

  @override
  String get contentPreferencesAccountLabels => 'Nhãn tài khoản';

  @override
  String get contentPreferencesAccountLabelsEmpty =>
      'Tự gắn nhãn nội dung của bạn';

  @override
  String get contentPreferencesAccountContentLabels =>
      'Nhãn nội dung tài khoản';

  @override
  String get contentPreferencesClearAll => 'Xóa tất cả';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Chọn tất cả những gì áp dụng cho tài khoản của bạn';

  @override
  String get contentPreferencesDoneNoLabels => 'Xong (Không có nhãn)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Xong (đã chọn $count)';
  }

  @override
  String get contentFiltersAdultContent => 'Nội dung người lớn';

  @override
  String get contentFiltersViolenceGore => 'BẠO LỰC & MÁU ME';

  @override
  String get contentFiltersSubstances => 'Chất kích thích';

  @override
  String get contentFiltersOther => 'Khác';

  @override
  String get contentFiltersShow => 'Hiện';

  @override
  String get contentFiltersWarn => 'Cảnh báo';

  @override
  String get contentFiltersFilterOut => 'Lọc bỏ';

  @override
  String get contentFiltersShowDescription => 'Phát như bình thường';

  @override
  String get contentFiltersWarnDescription => 'Hỏi bạn trước';

  @override
  String get contentFiltersFilterOutDescription => 'Không bao giờ hiện';

  @override
  String get contentFiltersAgeGateTitle => 'Xác nhận bạn đủ 18 tuổi trở lên';

  @override
  String get contentFiltersAgeGateBody =>
      'Việc này mở khóa các bộ lọc có biểu tượng ổ khóa.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Mở $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable =>
      'Tài khoản này không khả dụng';

  @override
  String get profileInvalidId => 'ID hồ sơ không hợp lệ';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName trên Divine';
  }

  @override
  String get profileShareFailed => 'Không thể chia sẻ hồ sơ. Vui lòng thử lại.';

  @override
  String get profileShowLessForYou =>
      'Giảm video của tài khoản này trong Dành cho bạn';

  @override
  String get profileRestoreForYou =>
      'Hiển thị lại tài khoản này như trước trong Dành cho bạn';

  @override
  String get profileCopyPublicKey => 'Sao chép khóa công khai (npub)';

  @override
  String get profileGetEmbedCode => 'Lấy mã nhúng';

  @override
  String get profilePublicKeyCopied =>
      'Đã sao chép khóa công khai vào khay nhớ tạm';

  @override
  String get profileEmbedCodeCopied => 'Đã sao chép mã nhúng vào khay nhớ tạm';

  @override
  String get profileMoreTooltip => 'Thêm';

  @override
  String get profileMoreSemanticLabel => 'Tùy chọn khác';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Đóng ảnh đại diện';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Đóng xem trước ảnh đại diện';

  @override
  String get profileFollowingLabel => 'Đang theo dõi';

  @override
  String get profileFollowLabel => 'Theo dõi';

  @override
  String get profileBlockedLabel => 'Đã chặn';

  @override
  String get profileFollowersLabel => 'Người theo dõi';

  @override
  String get profileFollowingStatLabel => 'Đang theo dõi';

  @override
  String get profileVideosLabel => 'Video';

  @override
  String get profileCollabsLabel => 'Cộng tác';

  @override
  String get profileLikedLabel => 'Đã thích';

  @override
  String get profileRepostsLabel => 'Lượt đăng lại';

  @override
  String get profileListsLabel => 'Danh sách';

  @override
  String get profileCommentsLabel => 'Bình luận';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vẫn còn $count lời mời cộng tác chưa gửi được',
      one: 'Vẫn còn 1 lời mời cộng tác chưa gửi được',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Bọn mình đã giữ lời mời trong hàng chờ. Thử gửi lại tại đây nhé.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Cho \"$title\". Thử gửi lại tại đây nhé.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Thử lại';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Đang thử lại';

  @override
  String get profileSaveFailedTitle => 'Thay đổi hồ sơ của bạn chưa được gửi';

  @override
  String get profileSaveFailedDetail =>
      'Bọn mình đã giữ lại. Thử lại để gửi ngay bây giờ.';

  @override
  String get profileSaveRetryAction => 'Thử lại';

  @override
  String get profileSaveRetryingAction => 'Đang thử lại';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays không phản hồi, nên bọn mình không kiểm tra được hồ sơ của bạn có thay đổi mới hơn hay không. Thử lại hoặc xoá relay không phản hồi.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Relay của Divine không phản hồi, nên bọn mình không kiểm tra được hồ sơ của bạn có thay đổi mới hơn hay không. Thử lại sau giây lát.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Hiện chưa thể gửi lại lời mời cộng tác.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vẫn còn $count lời mời cộng tác chưa gửi được.',
      one: 'Vẫn còn 1 lời mời cộng tác chưa gửi được.',
      zero: 'Đã gửi lời mời cộng tác.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cộng tác viên không thể nhận lời mời.',
      one: '1 cộng tác viên không thể nhận lời mời.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count người dùng';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Chặn $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Khi bạn chặn một người dùng:';

  @override
  String get profileBlockBulletHidePosts =>
      'Bài đăng của họ sẽ không xuất hiện trong bảng tin của bạn.';

  @override
  String get profileBlockBulletCantView =>
      'Họ sẽ không thể xem hồ sơ, theo dõi bạn hoặc xem bài đăng của bạn.';

  @override
  String get profileBlockBulletNoNotify =>
      'Họ sẽ không được thông báo về thay đổi này.';

  @override
  String get profileBlockBulletYouCanView => 'Bạn vẫn có thể xem hồ sơ của họ.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Chặn $displayName';
  }

  @override
  String get profileCancelButton => 'Hủy';

  @override
  String get profileLearnMore => 'Tìm hiểu thêm';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Bỏ chặn $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'Khi bạn bỏ chặn người dùng này:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Bài đăng của họ sẽ xuất hiện trong bảng tin của bạn.';

  @override
  String get profileUnblockBulletCanView =>
      'Họ sẽ có thể xem hồ sơ, theo dõi bạn và xem bài đăng của bạn.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Họ sẽ không được thông báo về thay đổi này.';

  @override
  String get profileLearnMoreAt => 'Tìm hiểu thêm tại ';

  @override
  String get profileUnblockButton => 'Bỏ chặn';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Bỏ theo dõi $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Chặn $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Bỏ chặn $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Báo cáo $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Trao huy hiệu';

  @override
  String get profileCardUnwatched => 'Video bạn chưa xem';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Trao huy hiệu cho $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Thêm $displayName vào danh sách';
  }

  @override
  String get profileNoCollabsTitle => 'Chưa có video cộng tác nào';

  @override
  String get profileCollabsOwnEmpty =>
      'Những video bạn cộng tác sẽ xuất hiện ở đây.';

  @override
  String get profileCollabsOtherEmpty =>
      'Những video họ cộng tác sẽ xuất hiện ở đây.';

  @override
  String get profileErrorLoadingCollabs => 'Lỗi khi tải video cộng tác';

  @override
  String get profileNoSavedVideosTitle => 'Chưa lưu gì cả';

  @override
  String get profileSavedOwnEmpty =>
      'Lưu video từ bảng chia sẻ và chúng sẽ xuất hiện ở đây.';

  @override
  String get profileErrorLoadingSaved => 'Lỗi khi tải video đã lưu';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Không thể mở khoá dấu trang riêng tư của bạn nên có thể thiếu một vài mục. Kéo xuống để thử lại.';

  @override
  String get profileNoCommentsOwnTitle => 'Chưa có bình luận nào';

  @override
  String get profileNoCommentsOtherTitle => 'Chưa có bình luận nào';

  @override
  String get profileCommentsOwnEmpty =>
      'Bình luận và câu trả lời của bạn sẽ xuất hiện ở đây.';

  @override
  String get profileCommentsOtherEmpty =>
      'Bình luận và câu trả lời của họ sẽ xuất hiện ở đây.';

  @override
  String get profileErrorLoadingComments => 'Lỗi khi tải bình luận';

  @override
  String get profileVideoRepliesSection => 'Video phản hồi';

  @override
  String get profileCommentsSection => 'Bình luận';

  @override
  String get profileEditLabel => 'Chỉnh sửa';

  @override
  String get profileLibraryLabel => 'Thư viện';

  @override
  String get profileNoLikedVideosTitle => 'Chưa có lượt thích nào';

  @override
  String get profileLikedOwnEmpty =>
      'Khi có gì đó đập vào mắt bạn, hãy chạm vào trái tim. Các lượt thích của bạn sẽ xuất hiện ở đây.';

  @override
  String get profileLikedOtherEmpty =>
      'Chưa có gì lọt vào mắt xanh của họ. Kiên nhẫn chờ nhé.';

  @override
  String get profileErrorLoadingLiked => 'Lỗi khi tải video đã thích';

  @override
  String get profileNoRepostsTitle => 'Chưa có bài đăng lại nào';

  @override
  String get profileRepostsOwnEmpty =>
      'Thấy gì đáng chia sẻ không? Đăng lại và nó sẽ xuất hiện ở đây.';

  @override
  String get profileRepostsOtherEmpty =>
      'Họ chưa chia sẻ lại gì cả. Khi nào có, bạn sẽ thấy ở đây.';

  @override
  String get profileErrorLoadingReposts => 'Lỗi khi tải video đã đăng lại';

  @override
  String get profileNoVideosTitle => 'Chưa có video nào';

  @override
  String get profileVideoSearchLabel => 'Tìm video';

  @override
  String get profileVideoSearchOwnTitle => 'Tìm trong video của bạn';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Tìm trong video của $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Tìm bất kỳ video nào theo tiêu đề, mô tả hoặc hashtag.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Sân khấu đã dựng xong. Bắt đầu đăng và video của bạn sẽ ở đây.';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Cả thế giới đang chờ. Theo dõi họ để không bỏ lỡ nhé.';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Ảnh thu nhỏ video $number';
  }

  @override
  String get profileVideoPinnedValue => 'Đã ghim';

  @override
  String get profilePinSuccess => 'Đã ghim lên đầu hồ sơ của bạn.';

  @override
  String get profileUnpinSuccess => 'Đã bỏ ghim. Video về lại chỗ cũ.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bạn có thể ghim tối đa $count video. Bỏ ghim một video để có chỗ.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Không kết nối được với mạng. Kiểm tra kết nối của bạn rồi thử lại nhé.';

  @override
  String get profilePinFailed => 'Không ghim được video đó. Thử lại nhé.';

  @override
  String get profileUnpinFailed => 'Không bỏ ghim được video đó. Thử lại nhé.';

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
  String get profileShowMore => 'Xem thêm';

  @override
  String get profileShowLess => 'Thu gọn';

  @override
  String get dmMessageDisplayLimitReached =>
      'Phần còn lại của tin nhắn này không được hiển thị.';

  @override
  String get profileCompleteYourProfile => 'Hoàn thiện hồ sơ của bạn';

  @override
  String get profileCompleteSubtitle => 'Thêm tên, tiểu sử và ảnh để bắt đầu';

  @override
  String get profilePleaseTryAgain => 'Vui lòng thử lại';

  @override
  String get profileSecureYourAccount => 'Bảo mật tài khoản của bạn';

  @override
  String get profileSecureSubtitle =>
      'Thêm email & mật khẩu để khôi phục tài khoản trên mọi thiết bị';

  @override
  String get profileRetryButton => 'Thử lại';

  @override
  String get profileSessionExpired => 'Phiên đăng nhập đã hết hạn';

  @override
  String get profileSignInToRestore =>
      'Đăng nhập lại để khôi phục toàn bộ quyền truy cập';

  @override
  String get profileSignInButton => 'Đăng nhập';

  @override
  String get profileMaybeLaterLabel => 'Để sau';

  @override
  String get profileSecurePrimaryButton => 'Thêm email & mật khẩu';

  @override
  String get profileCompletePrimaryButton => 'Cập nhật hồ sơ của bạn';

  @override
  String get profileLoopsLabel => 'Loop';

  @override
  String get profileLikesLabel => 'Lượt thích';

  @override
  String get profileMyLibraryLabel => 'Thư viện của tôi';

  @override
  String get profileMessageLabel => 'Tin nhắn';

  @override
  String get profileShareLabel => 'Chia sẻ hồ sơ';

  @override
  String get profileDeletedAccountName => 'Tài khoản đã xóa';

  @override
  String get inboxActionReportVanishedAccount => 'Báo cáo tài khoản này';

  @override
  String get inboxActionBlockVanishedAccount => 'Chặn tài khoản này';

  @override
  String get inboxActionUnblockVanishedAccount => 'Bỏ chặn tài khoản này';

  @override
  String get inboxBlockedVanishedAccount => 'Đã chặn tài khoản này';

  @override
  String get inboxUnblockedVanishedAccount => 'Đã bỏ chặn tài khoản này';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'Thao tác này xóa cuộc trò chuyện khỏi hộp thư đến. Nếu họ nhắn tin cho bạn lần nữa, một cuộc trò chuyện mới sẽ bắt đầu.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'Tài khoản này đã bị xóa';

  @override
  String get profileUserFallback => 'người dùng';

  @override
  String get profileLinkCopied => 'Đã sao chép liên kết hồ sơ';

  @override
  String get profileSetupEditProfileTitle => 'Chỉnh sửa hồ sơ';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Hãy thiết lập hồ sơ trước khi thêm địa chỉ NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Tạo hồ sơ';

  @override
  String get profileSetupBackLabel => 'Quay lại';

  @override
  String get profileSetupAboutNostr => 'Về Nostr';

  @override
  String get profileSetupProfilePublished => 'Đã đăng hồ sơ thành công!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Lưu thay đổi?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Lưu chỉnh sửa của bạn trước khi rời đi, hoặc bỏ chúng và đi tiếp.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Lưu thay đổi';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Bỏ thay đổi';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Tiếp tục chỉnh sửa';

  @override
  String get profileSetupCreateNewProfile => 'Tạo hồ sơ mới?';

  @override
  String get profileSetupNoExistingProfile =>
      'Bọn mình không tìm thấy hồ sơ nào trên các relay của bạn. Đăng bây giờ sẽ tạo một hồ sơ mới. Tiếp tục chứ?';

  @override
  String get profileSetupPublishButton => 'Đăng';

  @override
  String get profileSetupUsernameTaken =>
      'Tên người dùng vừa bị người khác lấy mất. Hãy chọn tên khác nhé.';

  @override
  String get profileSetupClaimFailed =>
      'Không thể đăng ký tên người dùng. Vui lòng thử lại.';

  @override
  String get profileSetupPublishFailed =>
      'Không thể đăng hồ sơ. Vui lòng thử lại.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Không kết nối được với mạng. Kiểm tra kết nối của bạn rồi thử lại nhé.';

  @override
  String get profileSetupDisplayNameLabel => 'Tên hiển thị';

  @override
  String get profileSetupDisplayNameRequired => 'Vui lòng nhập tên hiển thị';

  @override
  String get profileSetupBioLabel => 'Tiểu sử (Không bắt buộc)';

  @override
  String get profileSetupWebsiteLabel => 'Website (Không bắt buộc)';

  @override
  String get profileSetupPublicKeyLabel => 'Khóa công khai (npub)';

  @override
  String get profileSetupUsernameLabel => 'Tên người dùng (Không bắt buộc)';

  @override
  String get profileSetupUsernameHelper =>
      'Chỉ dùng chữ cái (a-z), số và dấu gạch nối: đây sẽ là địa chỉ web của bạn, tenban.divine.video. Khoảng trắng và ký hiệu thì dùng được ở \"Tên hiển thị\".';

  @override
  String get profileSetupSaveButton => 'Lưu';

  @override
  String get profileSetupSavingButton => 'Đang lưu...';

  @override
  String get profileSetupImageUrlTitle => 'Thêm URL hình ảnh';

  @override
  String get profileSetupImageSelectionFailed =>
      'Không chọn được ảnh. Hãy dán URL hình ảnh vào bên dưới nhé.';

  @override
  String get profileSetupImagesTypeGroup => 'hình ảnh';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Quyền camera đang tắt. Bật trong Cài đặt để chụp ảnh.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Thiết bị này không cho phép truy cập camera.';

  @override
  String get cameraPickErrorBusy =>
      'Bộ chọn đang mở rồi. Đóng lại rồi thử lại.';

  @override
  String get cameraPickErrorGeneric => 'Không mở được camera. Thử lại nhé.';

  @override
  String get profileSetupGotItButton => 'Đã hiểu';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Tải lên thất bại. Vui lòng thử lại sau.';

  @override
  String get profileSetupUploadNetworkError =>
      'Lỗi mạng: Hãy kiểm tra kết nối internet của bạn rồi thử lại.';

  @override
  String get profileSetupUploadAuthError =>
      'Lỗi xác thực: Hãy thử đăng xuất rồi đăng nhập lại.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Tệp quá lớn: Hãy chọn ảnh nhỏ hơn (tối đa 10MB).';

  @override
  String get profileSetupUploadServerError =>
      'Tải lên thất bại. Máy chủ của bọn mình đang tạm thời không khả dụng. Vui lòng thử lại sau ít phút.';

  @override
  String get profileSetupBannerClearButton => 'Xóa ảnh bìa';

  @override
  String get profileSetupBannerChangeColor => 'Màu biểu ngữ';

  @override
  String get profileSetupChangeBannerTitle => 'Đổi biểu ngữ';

  @override
  String get profileSetupBannerColorPickerTitle => 'Đổi màu biểu ngữ';

  @override
  String get profileSetupBannerColorCustom => 'Tùy chỉnh';

  @override
  String get profileSetupBannerColorNone => 'Không màu';

  @override
  String get profileSetupBannerColorLime => 'Xanh chanh';

  @override
  String get profileSetupBannerColorYellow => 'Vàng';

  @override
  String get profileSetupBannerColorViolet => 'Tím nhạt';

  @override
  String get profileSetupBannerColorPink => 'Hồng';

  @override
  String get profileSetupBannerColorOrange => 'Cam';

  @override
  String get profileSetupBannerColorPurple => 'Tím';

  @override
  String get profileSetupAvatarClearButton => 'Xóa ảnh';

  @override
  String get profileSetupImageTakePhoto => 'Chụp ảnh';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Tải lên từ thư viện ảnh';

  @override
  String get profileSetupImagePasteLink => 'Dán liên kết hình ảnh';

  @override
  String get profileSetupEditAvatarLabel => 'Chỉnh sửa ảnh đại diện';

  @override
  String get profileSetupEditBannerLabel => 'Chỉnh sửa biểu ngữ';

  @override
  String get profileSetupUsernameChecking => 'Đang kiểm tra...';

  @override
  String get profileSetupUsernameAvailable => 'Tên người dùng còn trống!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Tên người dùng đã có người dùng';

  @override
  String get profileSetupUsernameReserved => 'Tên người dùng đã được giữ';

  @override
  String get profileSetupContactSupport => 'Liên hệ hỗ trợ';

  @override
  String get profileSetupCheckAgain => 'Kiểm tra lại';

  @override
  String get profileSetupUsernameBurned =>
      'Tên người dùng này không còn khả dụng';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Chỉ được dùng chữ cái (a-z), số và dấu gạch nối';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Tên người dùng không thể bắt đầu hoặc kết thúc bằng dấu gạch nối';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Tên người dùng phải dài 3-63 ký tự';

  @override
  String get profileSetupUsernameNetworkError =>
      'Không kiểm tra được. Vui lòng thử lại.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Định dạng tên người dùng không hợp lệ';

  @override
  String get profileSetupUsernameCheckFailed => 'Không kiểm tra được tên này';

  @override
  String get profileSetupUsernameReservedTitle => 'Tên người dùng đã được giữ';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Tên $username đã được giữ. Hãy cho bọn mình biết tại sao nó nên thuộc về bạn.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'VD: Đó là tên thương hiệu, nghệ danh của tôi...';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Đã liên hệ hỗ trợ rồi? Chạm \"Kiểm tra lại\" để xem tên đã được nhả cho bạn chưa.';

  @override
  String get profileSetupSupportRequestSent =>
      'Đã gửi yêu cầu hỗ trợ! Bọn mình sẽ phản hồi sớm.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Không mở được email. Hãy gửi tới: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Gửi yêu cầu';

  @override
  String get profileSetupUseOwnNip05 => 'Dùng địa chỉ NIP-05 của riêng bạn';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Một tên như ban@tenmiencuaban.com trỏ tới tài khoản Nostr của bạn. Không có tên miền riêng? Cứ bỏ qua: tên người dùng divine.video của bạn là đủ rồi.';

  @override
  String get profileSetupNip05AddressLabel => 'Địa chỉ NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Định dạng NIP-05 không hợp lệ (VD: name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Hãy dùng ô tên người dùng ở trên cho divine.video';

  @override
  String get nostrSettingsNip05Address => 'Địa chỉ NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Dùng tên người dùng divine.video của bạn, hoặc trỏ tên định danh tới một địa chỉ NIP-05 trên tên miền bạn kiểm soát.';

  @override
  String get nostrSettingsNip05AddressHint => 'ban@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Lưu NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'Đã lưu NIP-05';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Không lưu được NIP-05. Vui lòng thử lại.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Dùng NIP-05 của riêng bạn?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 liên kết một tên như ban@tenmiencuaban.com với danh tính Nostr của bạn. Bạn cần kiểm soát tên miền đó và lưu một tệp xác minh ở đúng đường dẫn. Nếu làm sai, mọi người sẽ không tìm thấy bạn và tên định danh đã xác minh của bạn sẽ biến mất. Chỉ tiếp tục nếu bạn đã thiết lập xong.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Tiếp tục';

  @override
  String get profileSetupNip05ConfirmCancel => 'Hủy';

  @override
  String get profileSetupProfilePicturePreview => 'Xem trước ảnh đại diện';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine được xây dựng trên Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' một giao thức mở chống kiểm duyệt, cho phép mọi người giao tiếp trực tuyến mà không phụ thuộc vào một công ty hay nền tảng duy nhất. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Khi bạn đăng ký Divine, bạn sẽ có một danh tính Nostr mới.';

  @override
  String get nostrInfoOwnership =>
      'Nostr cho phép bạn sở hữu nội dung, danh tính và đồ thị xã hội của mình, và mang chúng đi qua nhiều ứng dụng khác nhau. Kết quả là nhiều lựa chọn hơn, ít bị trói buộc hơn, và một internet xã hội lành mạnh, bền vững hơn.';

  @override
  String get nostrInfoLingo => 'Thuật ngữ Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Địa chỉ Nostr công khai của bạn. Có thể chia sẻ thoải mái và giúp người khác tìm, theo dõi hoặc nhắn tin cho bạn trên các ứng dụng Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Khóa riêng tư và bằng chứng sở hữu của bạn. Nó cho quyền kiểm soát toàn bộ danh tính Nostr của bạn, vì vậy ';

  @override
  String get nostrInfoNsecWarning => 'hãy luôn giữ kín nó!';

  @override
  String get nostrInfoUsernameLabel => 'Tên người dùng Nostr (địa chỉ NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Một tên dễ đọc (như @name.divine.video) liên kết tới npub của bạn. Nó giúp danh tính Nostr của bạn dễ nhận ra và dễ xác minh hơn, giống như địa chỉ email vậy.';

  @override
  String get nostrInfoLearnMoreAt => 'Tìm hiểu thêm tại ';

  @override
  String get nostrInfoGotIt => 'Đã hiểu!';

  @override
  String get videoGridRefreshLabel => 'Đang tìm thêm video';

  @override
  String get videoGridOptionsTitle => 'Tùy chọn video';

  @override
  String get videoGridEditVideo => 'Chỉnh sửa video';

  @override
  String get videoGridPinVideo => 'Ghim video';

  @override
  String get videoGridUnpinVideo => 'Bỏ ghim video';

  @override
  String get videoGridDeleteVideo => 'Xóa video';

  @override
  String get videoGridDeletingContent => 'Đang xóa nội dung...';

  @override
  String get exploreTabFeatured => 'Nổi bật';

  @override
  String get exploreTabClassics => 'Kinh điển';

  @override
  String get exploreTabLatest => 'Mới nhất';

  @override
  String get exploreTabNew => 'Mới';

  @override
  String get exploreTabNewDiviners => 'Diviners mới';

  @override
  String get exploreTabPopular => 'Phổ biến';

  @override
  String get exploreTabCategories => 'Danh mục';

  @override
  String get exploreTabForYou => 'Dành cho bạn';

  @override
  String get exploreTabLists => 'Danh sách';

  @override
  String get exploreTabIntegratedApps => 'Ứng dụng tích hợp';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Được tài trợ bởi $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, được tài trợ';
  }

  @override
  String get featuredTabEmpty => 'Chưa có gì ở đây. Quay lại sau nhé.';

  @override
  String get featuredTabLoadFailed => 'Không tải được bộ sưu tập này.';

  @override
  String get featuredTabRetry => 'Thử lại';

  @override
  String get exploreNoVideosAvailable => 'Không có video nào';

  @override
  String get exploreErrorLoadingLists =>
      'Lỗi khi tải danh sách. Vui lòng thử lại.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video mới',
      one: '1 video mới',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Phát video';

  @override
  String get videoPlayerMute => 'Tắt tiếng video';

  @override
  String get videoPlayerUnmute => 'Bật tiếng video';

  @override
  String get videoPlayerTapHint =>
      'Chạm để phát hoặc tạm dừng. Chạm hai lần để thích.';

  @override
  String get videoSettingsMenuOpen => 'Mở cài đặt phát lại';

  @override
  String get videoSettingsMenuClose => 'Đóng cài đặt phát lại';

  @override
  String get videoSettingsCaptionsEnable => 'Bật phụ đề';

  @override
  String get videoSettingsCaptionsDisable => 'Tắt phụ đề';

  @override
  String get videoSettingsAutoAdvanceOn => 'Đã bật tự động chuyển video';

  @override
  String get videoSettingsAutoAdvanceOff => 'Đã tắt tự động chuyển video';

  @override
  String get videoSettingsCaptionsOn => 'Đã bật phụ đề';

  @override
  String get videoSettingsCaptionsOff => 'Đã tắt phụ đề';

  @override
  String get videoSettingsReactionsOn => 'Đã bật phản hồi';

  @override
  String get videoSettingsReactionsOff => 'Đã tắt phản hồi';

  @override
  String get videoSettingsReactionsEnable => 'Hiện phản hồi';

  @override
  String get videoSettingsReactionsDisable => 'Ẩn phản hồi';

  @override
  String get feedReactionDismiss => 'Ẩn phản hồi này';

  @override
  String get feedReactionOpenComment => 'Mở trong bình luận';

  @override
  String get contentWarningLabel => 'Cảnh báo nội dung';

  @override
  String get contentWarningNudity => 'Khỏa thân';

  @override
  String get contentWarningSexualContent => 'Nội dung tình dục';

  @override
  String get contentWarningPornography => 'Nội dung khiêu dâm';

  @override
  String get contentWarningGraphicMedia => 'Hình ảnh rùng rợn';

  @override
  String get contentWarningViolence => 'Bạo lực';

  @override
  String get contentWarningSelfHarm => 'Tự gây hại';

  @override
  String get contentWarningDrugUse => 'Sử dụng ma túy';

  @override
  String get contentWarningAlcohol => 'Rượu bia';

  @override
  String get contentWarningTobacco => 'Thuốc lá';

  @override
  String get contentWarningGambling => 'Cờ bạc';

  @override
  String get contentWarningProfanity => 'Ngôn từ thô tục';

  @override
  String get contentWarningFlashingLights => 'Ánh sáng nhấp nháy';

  @override
  String get contentWarningAiGenerated => 'Do AI tạo ra';

  @override
  String get contentWarningSpoiler => 'Tiết lộ nội dung';

  @override
  String get contentWarningSensitiveContent => 'Nội dung nhạy cảm';

  @override
  String get contentWarningDescNudity =>
      'Chứa cảnh khỏa thân hoàn toàn hoặc một phần';

  @override
  String get contentWarningDescSexual => 'Chứa nội dung tình dục';

  @override
  String get contentWarningDescPorn => 'Chứa nội dung khiêu dâm lộ liễu';

  @override
  String get contentWarningDescGraphicMedia =>
      'Chứa hình ảnh rùng rợn hoặc gây khó chịu';

  @override
  String get contentWarningDescViolence => 'Chứa nội dung bạo lực';

  @override
  String get contentWarningDescSelfHarm =>
      'Chứa nội dung liên quan đến tự gây hại';

  @override
  String get contentWarningDescDrugs => 'Chứa nội dung liên quan đến ma túy';

  @override
  String get contentWarningDescAlcohol =>
      'Chứa nội dung liên quan đến rượu bia';

  @override
  String get contentWarningDescTobacco =>
      'Chứa nội dung liên quan đến thuốc lá';

  @override
  String get contentWarningDescGambling => 'Chứa nội dung liên quan đến cờ bạc';

  @override
  String get contentWarningDescProfanity => 'Chứa ngôn từ thô tục';

  @override
  String get contentWarningDescFlashingLights =>
      'Chứa ánh sáng nhấp nháy (cảnh báo cho người nhạy cảm với ánh sáng)';

  @override
  String get contentWarningDescAiGenerated => 'Nội dung này do AI tạo ra';

  @override
  String get contentWarningDescSpoiler => 'Chứa tiết lộ nội dung';

  @override
  String get contentWarningDescContentWarning =>
      'Nhà sáng tạo đã đánh dấu nội dung này là nhạy cảm';

  @override
  String get contentWarningDescDefault => 'Nhà sáng tạo đã gắn cờ nội dung này';

  @override
  String get contentWarningDetailsTitle => 'Cảnh báo nội dung';

  @override
  String get contentWarningDetailsSubtitle =>
      'Nhà sáng tạo đã áp dụng các nhãn này:';

  @override
  String get contentWarningManageFilters => 'Quản lý bộ lọc nội dung';

  @override
  String get contentWarningViewAnyway => 'Vẫn xem';

  @override
  String get contentWarningReportContentTooltip => 'Báo cáo nội dung';

  @override
  String get contentWarningBlockUserTooltip => 'Chặn người dùng';

  @override
  String get contentWarningBlockedTitle => 'Nội dung bị chặn';

  @override
  String get contentWarningBlockedPolicy =>
      'Nội dung này đã bị chặn do vi phạm chính sách.';

  @override
  String get contentWarningNoticeTitle => 'Lưu ý về nội dung';

  @override
  String get contentWarningPotentiallyHarmfulTitle => 'Nội dung có thể gây hại';

  @override
  String get contentWarningView => 'Xem';

  @override
  String get contentWarningReportAction => 'Báo cáo';

  @override
  String get contentWarningHideAllLikeThis => 'Ẩn tất cả nội dung kiểu này';

  @override
  String get contentWarningNoFilterYet =>
      'Chưa có bộ lọc nào cho cảnh báo này.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Từ giờ bọn mình sẽ ẩn các bài đăng như thế này.';

  @override
  String get communitySuggestTitle => 'Giúp phân loại video này';

  @override
  String get communitySuggestSubtitle =>
      'Thiếu cảnh báo nội dung? Gợi ý của bạn là công khai, có chữ ký và không thể rút lại.';

  @override
  String get communitySuggestSubmit => 'Gợi ý';

  @override
  String get communitySuggestSuccess => 'Cảm ơn bạn. Gợi ý đã được gửi.';

  @override
  String get communitySuggestFailure =>
      'Không gửi được gợi ý của bạn. Thử lại nhé.';

  @override
  String get communitySuggestAlready => 'Bạn đã gợi ý nhãn này';

  @override
  String get videoErrorNotFound => 'Không tìm thấy video';

  @override
  String get videoErrorPlayback => 'Lỗi phát video';

  @override
  String get videoErrorAgeRestricted => 'Nội dung giới hạn độ tuổi';

  @override
  String get videoErrorUnavailable => 'Video không khả dụng';

  @override
  String get videoErrorUnavailableBody => 'Video này hiện không khả dụng.';

  @override
  String get videoErrorRetry => 'Thử lại';

  @override
  String get videoErrorContentRestricted => 'Nội dung bị hạn chế';

  @override
  String get videoErrorContentRestrictedBody =>
      'Video này đã bị gỡ vì vi phạm quy tắc nội dung của bọn mình.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Xác minh tuổi của bạn để xem video này.';

  @override
  String get videoErrorSkip => 'Bỏ qua';

  @override
  String get videoErrorVerifyAgeButton => 'Xác minh tuổi';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Không xác minh được tuổi của bạn. Vui lòng thử lại.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Không thể bắt đầu video này. Vui lòng thử lại.';

  @override
  String get videoErrorAdultContentLocked =>
      'Video này chỉ dành cho người lớn.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Xác minh đã hết thời gian chờ. Kiểm tra kết nối của bạn hoặc thử lại sau ít phút.';

  @override
  String get videoErrorAdultContentHiddenTitle => 'Nội dung người lớn đang tắt';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Bật trong bộ lọc nội dung để xem video này.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Mở bộ lọc nội dung';

  @override
  String get videoDetailLoadError => 'Không thể tải video';

  @override
  String get videoDetailLoadErrorBody =>
      'Có gì đó trục trặc trên đường tới đây. Thử lại nhé.';

  @override
  String get videoDetailNotFoundBody =>
      'Có thể nó đã bị xoá, ngoài tầm với, hoặc bị ẩn bởi cài đặt của bạn.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Dữ liệu cục bộ của bạn bị rối tung';

  @override
  String get databaseCorruptionBody =>
      'Đóng Divine rồi mở lại — bọn mình sẽ tự động vá nó. Bọn mình sẽ cứu những bản nháp và clip nào cứu được, mọi thứ khác sẽ được tải lại.';

  @override
  String get databaseCorruptionCloseButton => 'Đóng Divine';

  @override
  String get videoDetailContextTitle => 'Video được chia sẻ';

  @override
  String get videoDetailCloseSemanticLabel => 'Đóng trình phát video';

  @override
  String get videoFollowButtonFollow => 'Theo dõi';

  @override
  String get audioAttributionOriginalSound => 'Âm thanh gốc';

  @override
  String get audioAttributionUnavailableSound => 'Âm thanh không khả dụng';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'cùng @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'cùng @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cộng tác viên',
      one: '1 cộng tác viên',
    );
    return '$_temp0. Chạm để xem hồ sơ.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Đang chờ';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Cộng tác viên đang chờ';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending đang chờ)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Chạm để xem hồ sơ.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Chạm để xem video với hashtag này.';
  }

  @override
  String get listAttributionFallback => 'Danh sách';

  @override
  String get shareVideoLabel => 'Chia sẻ video';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Không gửi được cho $recipientName';
  }

  @override
  String get shareFailedToSend => 'Không gửi được video';

  @override
  String get shareAddedToBookmarks => 'Đã thêm vào dấu trang';

  @override
  String get shareRemovedFromBookmarks => 'Đã xóa khỏi dấu trang';

  @override
  String get shareFailedToAddBookmark => 'Không thêm được dấu trang';

  @override
  String get shareFailedToRemoveBookmark => 'Không xóa được dấu trang';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Không thể mở khoá dấu trang riêng tư của bạn nên chưa có gì thay đổi. Hãy thử lại sau giây lát.';

  @override
  String get shareActionFailed => 'Thao tác thất bại';

  @override
  String get shareWithTitle => 'Chia sẻ với';

  @override
  String get shareFindPeople => 'Tìm người';

  @override
  String get shareFindPeopleMultiline => 'Tìm\nngười';

  @override
  String get shareDeliveryFailed => 'Chưa gửi được';

  @override
  String shareDeliveryHeld(String name) {
    return 'Sẽ gửi khi có thể liên lạc với $name';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Đã gửi';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'Đã chọn $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Gửi cho $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Chạm để gửi. Nhấn giữ để thêm lời nhắn.';

  @override
  String get shareMessageHint => 'Thêm tin nhắn (không bắt buộc)...';

  @override
  String get videoActionUnlike => 'Bỏ thích video';

  @override
  String get videoActionLike => 'Thích video';

  @override
  String get videoActionAutoLabel => 'Tuyển tập';

  @override
  String get videoActionLikeLabel => 'Thích';

  @override
  String get videoActionRepostLabel => 'Revine';

  @override
  String get videoActionShareLabel => 'Chia sẻ';

  @override
  String get videoActionReportLabel => 'Báo cáo';

  @override
  String get videoActionReport => 'Báo cáo video';

  @override
  String get videoActionSave => 'Lưu video';

  @override
  String get videoActionEdit => 'Chỉnh sửa video';

  @override
  String get videoActionAboutLabel => 'Giới thiệu';

  @override
  String get videoActionEnableAutoAdvance => 'Bật tự động chuyển video';

  @override
  String get videoActionDisableAutoAdvance => 'Tắt tự động chuyển video';

  @override
  String get videoActionRemoveRepost => 'Gỡ bài đăng lại';

  @override
  String get videoActionRepost => 'Đăng lại video';

  @override
  String get videoActionViewComments => 'Xem bình luận';

  @override
  String get videoActionMoreOptions => 'Tùy chọn khác';

  @override
  String get videoEngagementLikersTitle => 'Người đã thích';

  @override
  String get videoEngagementRepostersTitle => 'Người đã đăng lại';

  @override
  String get videoEngagementLikersEmpty => 'Chưa có lượt thích nào';

  @override
  String get videoEngagementRepostersEmpty => 'Chưa có bài đăng lại nào';

  @override
  String get videoEngagementLoadFailed => 'Không tải được danh sách đó';

  @override
  String get videoEngagementListIncomplete => 'Không tải được tất cả mọi người';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Mở chi tiết video';

  @override
  String get videoOverlayOpenMetadataFromDescription => 'Mở chi tiết video';

  @override
  String get videoOverlayCommentBarHint => 'Thêm bình luận...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Thêm bình luận';

  @override
  String get videoOverlayCommentBarSendLabel => 'Gửi bình luận';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Đã đăng bình luận';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Không đăng được bình luận';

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
  String get metadataBadgeNotDivine => 'Không phải Divine';

  @override
  String get metadataBadgeHumanMade => 'Do người làm';

  @override
  String get metadataSoundsLabel => 'Âm thanh';

  @override
  String get metadataLinksLabel => 'Liên kết';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Nhãn dán liên kết, mở $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Nhãn dán danh sách phát, mở $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Nhãn dán thử thách, mở $title';
  }

  @override
  String get videoStickerMentionSemanticLabel => 'Nhãn dán nhắc đến, mở hồ sơ';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Nhãn dán hashtag, mở #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'Nhãn dán âm thanh, mở âm thanh';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Nhãn dán địa điểm, mở $place trên bản đồ';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Nhãn dán đếm ngược, đặt lời nhắc';

  @override
  String get videoStickerReplySemanticLabel =>
      'Nhãn dán trả lời, mở nội dung video này trả lời';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Nhãn dán hội, cho biết những ai có trong video này';

  @override
  String get videoStickerCrewSheetTitle => 'Trong video này';

  @override
  String get videoStickerCrewSheetEmpty => 'Không có ai để hiển thị ở đây.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ngày',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Đã đặt lời nhắc. Chúng mình sẽ báo khi đến giờ.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Đã xóa lời nhắc.';

  @override
  String get videoStickerCountdownOver => 'Đếm ngược này đã kết thúc.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Bật thông báo cho Divine để nhận lời nhắc.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Đến giờ rồi! Đếm ngược bạn đã lưu vừa kết thúc.';

  @override
  String get videoStickerRsvpButton => 'Mình tham gia';

  @override
  String get videoStickerRsvpGoingButton => 'Bạn sẽ tham gia';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count người tham gia',
      one: '$count người tham gia',
      zero: 'Chưa có ai',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count người tham gia';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Mình tham gia: $title';
  }

  @override
  String get videoStickerRsvpSignIn => 'Đăng nhập để báo bạn tham gia.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Tài khoản của bạn không thể tham gia sự kiện.';

  @override
  String get videoStickerRsvpFailed => 'Chưa gửi được. Hãy thử lại.';

  @override
  String get videoStickerRsvpJoined =>
      'Bạn đã tham gia! Mình sẽ nhắc khi sự kiện bắt đầu.';

  @override
  String get videoStickerRsvpReminderBody =>
      'Sắp bắt đầu rồi. Bạn đã báo tham gia.';

  @override
  String get videoStickerQuizRightAnswer => 'Đáp án đúng';

  @override
  String get videoStickerQuizWrongAnswer => 'Đáp án sai';

  @override
  String get videoStickerPollSignInToVote => 'Đăng nhập để bình chọn.';

  @override
  String get videoStickerPollNotReady =>
      'Vẫn đang kết nối. Thử lại sau giây lát.';

  @override
  String get videoStickerPollVoteFailed =>
      'Phiếu bầu của bạn chưa được gửi. Hãy thử lại.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Phiếu bầu là công khai. Ai cũng có thể thấy bạn đã chọn gì.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phiếu bầu',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Chạm để trả lời';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Trả lời: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Đến lượt bạn';

  @override
  String get videoStickerAddYoursWatchSeries => 'Xem loạt video';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Xem loạt video: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Tập $episode/$total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Loạt video $seriesName, tập $episode/$total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Tập $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Tập $episode';
  }

  @override
  String get seriesStripLabel => 'Các tập';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Tập $episode, đã xem';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Tập $episode, đang phát';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Tập $episode, chưa xem';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Tập $episode, mới';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Tập $episode, không khả dụng';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted tập',
      one: '$formatted tập',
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
  String get seriesSheetSeriesPage => 'Trang loạt video';

  @override
  String get seriesSheetPlaying => 'Đang phát';

  @override
  String get seriesSheetNew => 'Mới';

  @override
  String get seriesStripShowAllEpisodes => 'Xem tất cả các tập';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Bắt đầu từ tập $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Xem từ tập $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Nhận thông báo khi tập $episode ra mắt';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Chúng tôi sẽ báo cho bạn khi có tập mới ra mắt.';

  @override
  String get seriesShelfTitle => 'Loạt video';

  @override
  String get seriesShelfSeeAll => 'Xem tất cả';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Đã xem đến tập $episode/$total';
  }

  @override
  String get seriesShelfEmpty => 'Chưa có loạt video nào';

  @override
  String get exploreTabSeries => 'Loạt video';

  @override
  String get seriesDiscoveryEmptyTitle => 'Chưa có loạt video nào';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Khi nhà sáng tạo bắt đầu đăng tập, loạt video của họ sẽ hiện ở đây.';

  @override
  String get seriesDiscoveryErrorTitle => 'Không thể tải loạt video';

  @override
  String get seriesDiscoveryErrorBody => 'Hãy kiểm tra kết nối rồi thử lại.';

  @override
  String get seriesDiscoveryRetry => 'Thử lại';

  @override
  String get seriesDiscoveryLoadingLabel => 'Đang tải loạt video';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Tập $episode, xem tiếp';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Không thể tạo loạt video của bạn. Hãy kiểm tra kết nối rồi thử lại.';

  @override
  String get videoSeriesPartTooShort =>
      'Trước khi đăng, hãy đảm bảo mỗi tập dài ít nhất nửa giây.';

  @override
  String get videoSeriesScheduled =>
      'Loạt 60s được đăng ngay, nên không thể đặt giờ đăng. Hãy chọn “Bây giờ” cho giờ đăng.';

  @override
  String get videoMetadataSeriesLabel => 'Loạt video';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Chọn loạt video';

  @override
  String get videoMetadataSeriesNone => 'Không có';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · đăng thành tập $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Loạt video chưa đặt tên';

  @override
  String get videoSeriesPickerTitle => 'Thêm vào loạt video';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tập',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'video này sẽ là tập $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'sẽ là tập $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Không thuộc loạt video nào';

  @override
  String get seriesAddEpisodesAction => 'Thêm tập';

  @override
  String get seriesAddEpisodesHint =>
      'Chạm vào các video theo thứ tự bạn muốn phát.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Thêm $count tập',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã thêm $count tập',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Không thể thêm $count video. Hãy thử lại.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Không còn video nào khác để thêm';

  @override
  String get seriesCreateNext => 'Tiếp theo';

  @override
  String get seriesCreateSkip => 'Bỏ qua';

  @override
  String get seriesCreateEmptyTitle => 'Thêm tập sau?';

  @override
  String get seriesCreateEmptyBody =>
      'Loạt video trống không xuất hiện trong Khám phá hoặc trên hồ sơ công khai của bạn. Bất kỳ ai có đường liên kết đều có thể mở chúng.';

  @override
  String get seriesManageEpisodesTitle => 'Quản lý các tập';

  @override
  String get seriesManageEpisodesEmpty => 'Không còn tập nào';

  @override
  String get seriesManageEpisodesSuccess => 'Đã cập nhật các tập';

  @override
  String get seriesManageEpisodesFailure =>
      'Không lưu được thay đổi của bạn. Hãy thử lại.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Đã đăng vào $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Gỡ tập $episode';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Gỡ tập $episode?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Tập này sẽ rời loạt video khi bạn lưu. Video sẽ không bị xóa.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Gỡ';

  @override
  String get seriesMoveEpisodesTitle => 'Chuyển sang loạt video này?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count video đang là tập của loạt video khác và sẽ bị bỏ khỏi đó.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Chuyển';

  @override
  String get videoSeriesNewSeries => 'Loạt video mới';

  @override
  String get videoSeriesNameLabel => 'Tên loạt video';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Thẻ cho các tập';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Các tập mới sẽ bắt đầu với những thẻ này. Bạn vẫn có thể đổi chúng ở từng bài đăng.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count người đã tham gia',
      one: '$count người đã tham gia',
      zero: 'Hãy là người đầu tiên',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count người đã tham gia';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => 'Xem ai đã tham gia';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Đến lượt bạn: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phản hồi',
      one: '$count phản hồi',
      zero: 'Chưa có phản hồi',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count phản hồi';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Xem $count video phản hồi',
      one: 'Xem $count video phản hồi',
      zero: 'Video phản hồi, chưa có',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Xem $count video phản hồi';
  }

  @override
  String get videoStickerQuestionSignIn => 'Đăng nhập để trả lời.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Tài khoản của bạn không thể trả lời câu hỏi.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Trả lời';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Câu trả lời của bạn';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Chỉ $name thấy câu trả lời của bạn. Họ có thể chia sẻ nó trong một video, không kèm tên bạn.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Gửi';

  @override
  String get videoStickerQuestionAnswerSent => 'Đã gửi câu trả lời.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Câu trả lời này quá dài để gửi.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Câu trả lời của bạn chưa được gửi. Hãy thử lại.';

  @override
  String get videoStickerAddYoursSignIn => 'Đăng nhập để tham gia.';

  @override
  String get videoStickerRepliesManageTitle => 'Video phản hồi';

  @override
  String get videoStickerRepliesEmpty => 'Chưa có video phản hồi nào.';

  @override
  String get videoStickerRepliesLoadFailed => 'Không tải được các phản hồi.';

  @override
  String get videoStickerRepliesRetry => 'Thử lại';

  @override
  String get videoStickerRepliesPin => 'Ghim';

  @override
  String get videoStickerRepliesUnpin => 'Bỏ ghim';

  @override
  String get videoStickerRepliesHide => 'Ẩn';

  @override
  String get videoStickerRepliesShow => 'Hiện';

  @override
  String get videoStickerRepliesPinned => 'Đã ghim';

  @override
  String get videoStickerRepliesHidden => 'Đã ẩn';

  @override
  String get videoStickerRepliesSaveFailed => 'Không lưu được. Thử lại nhé.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Xem phản hồi của $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Liên kết này mở bên ngoài Divine. Hãy kiểm tra địa chỉ trước khi tiếp tục.';

  @override
  String get metadataOriginalSound => 'Âm thanh gốc';

  @override
  String get metadataVerificationLabel => 'Xác minh';

  @override
  String get metadataDeviceAttestation => 'Chứng thực thiết bị';

  @override
  String get metadataPgpSignature => 'Chữ ký PGP';

  @override
  String get metadataC2paCredentials => 'Chứng nhận nội dung C2PA';

  @override
  String get metadataProofManifest => 'Tệp chứng minh';

  @override
  String get metadataVerificationInfoTooltip =>
      'Những kiểm tra này nghĩa là gì?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Ý nghĩa của những kiểm tra này';

  @override
  String get metadataVerificationInfoIntro =>
      'Dấu tích cho biết phần bằng chứng đó đã vượt qua bước kiểm tra.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Chứng thực thiết bị hợp lệ có thể cho thấy chính ứng dụng Divine thật đã xử lý tệp này. Điều đó không cho biết video được quay như thế nào.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Chữ ký PGP hợp lệ giúp xác định rằng video hoàn chỉnh chưa bị thay đổi kể từ khi được ký.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Bản ghi nguồn gốc theo chuẩn ngành, đi kèm bên trong tệp — nên các ứng dụng khác ngoài Divine cũng kiểm tra được.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Bản ghi ProofMode được đăng cùng video: dấu vân tay của tệp và các bằng chứng đi kèm.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Nếu thiếu dấu tích thì chúng tôi chưa thể xác nhận phần đó. Điều này không có nghĩa là video giả.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Tìm hiểu thêm tại $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: đã đạt';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: chưa xác nhận';
  }

  @override
  String get metadataCreatorLabel => 'Nhà sáng tạo';

  @override
  String get metadataCollaboratorsLabel => 'Cộng tác viên';

  @override
  String get metadataInspiredByLabel => 'Lấy cảm hứng từ';

  @override
  String get metadataRepostedByLabel => 'Được đăng lại bởi';

  @override
  String get metadataInListsLabel => 'Có trong danh sách';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count danh sách nữa',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Xem tất cả';

  @override
  String get videoListsTitle => 'Danh sách có video này';

  @override
  String get videoListsEmpty => 'Không tìm thấy danh sách công khai nào';

  @override
  String get videoListsIncomplete =>
      'Đang hiển thị các danh sách được cập nhật gần đây nhất.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count người nữa';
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
  String get metadataLikesLabel => 'Lượt thích';

  @override
  String get metadataCommentsLabel => 'Bình luận';

  @override
  String get metadataRepostsLabel => 'Lượt đăng lại';

  @override
  String get metadataVineStatsLabel => 'Trên Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops loop · $likes lượt thích · $comments bình luận · $reposts lượt đăng lại';
  }

  @override
  String get metadataDivineStatsLabel => 'Trên Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views lượt xem · $likes lượt thích · $comments bình luận · $reposts lượt đăng lại';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes lượt thích · $comments bình luận · $reposts lượt đăng lại';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Đã đăng vào $date';
  }

  @override
  String get devOptionsTitle => 'Tùy chọn nhà phát triển';

  @override
  String get devOptionsDisableDeveloperMode => 'Tắt chế độ nhà phát triển';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Ẩn tùy chọn nhà phát triển khỏi cài đặt';

  @override
  String get devOptionsDisableDeveloperModeToast =>
      'Đã tắt chế độ nhà phát triển';

  @override
  String get devOptionsShorebirdTitle => 'Bản vá Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Bản vá đang chạy';

  @override
  String get devOptionsShorebirdNoPatch => 'Chưa cài bản vá';

  @override
  String get devOptionsShorebirdUnavailable => 'Không có trong bản dựng này';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Bản vá chỉ hoạt động trong bản dựng được tạo bằng shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Đang đọc trạng thái bản vá…';

  @override
  String get devOptionsShorebirdNotChecked => 'Chưa kiểm tra kênh thử nghiệm.';

  @override
  String get devOptionsShorebirdCheck => 'Kiểm tra kênh thử nghiệm';

  @override
  String get devOptionsShorebirdApply => 'Áp dụng bản vá thử nghiệm';

  @override
  String get devOptionsShorebirdUseStable => 'Quay lại cập nhật ổn định';

  @override
  String get devOptionsShorebirdChecking => 'Đang kiểm tra kênh thử nghiệm…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Có bản vá thử nghiệm sẵn sàng áp dụng.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Không có bản vá thử nghiệm cho bản phát hành này.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Đã tải xuống. Khởi động lại ứng dụng để tải bản vá.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Đã sẵn sàng hoàn tác. Khởi động lại để trở về bản phát hành gốc.';

  @override
  String get devOptionsShorebirdApplying => 'Đang tải xuống và cài đặt…';

  @override
  String get devOptionsShorebirdApplied =>
      'Đã cài đặt. Khởi động lại ứng dụng để tải bản vá.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Không có gì được cài đặt. Hãy kiểm tra kênh thử nghiệm và thử lại.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Đang chọn kênh ổn định…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Đã chọn kênh ổn định. Khởi động lại ứng dụng để kiểm tra bản vá ổn định.';

  @override
  String get devOptionsShorebirdFailure =>
      'Không thành công. Hãy xem nhật ký để biết chi tiết.';

  @override
  String get devOptionsPageLoadTimes => 'Thời gian tải trang';

  @override
  String get devOptionsNoPageLoads =>
      'Chưa ghi nhận lần tải trang nào.\nĐiều hướng quanh ứng dụng để xem dữ liệu thời gian.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Hiển thị: ${visibleMs}ms  |  Dữ liệu: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Màn hình chậm nhất';

  @override
  String get devOptionsVideoPlaybackFormat => 'Định dạng phát video';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Chuyển môi trường?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Chuyển sang $envName?\n\nThao tác này sẽ xóa dữ liệu video đã lưu và kết nối lại với relay mới.';
  }

  @override
  String get devOptionsCancel => 'Hủy';

  @override
  String get devOptionsSwitch => 'Chuyển';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Đã chuyển sang $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Đã chuyển sang $formatName — đã xóa bộ nhớ đệm';
  }

  @override
  String get featureFlagTitle => 'Cờ tính năng';

  @override
  String get featureFlagResetAllTooltip => 'Đặt lại tất cả cờ về mặc định';

  @override
  String get featureFlagError => 'Lỗi';

  @override
  String get relaySettingsTitle => 'Relay';

  @override
  String get relaySettingsInfoTitle =>
      'Divine là một hệ thống mở - bạn kiểm soát kết nối của mình';

  @override
  String get relaySettingsInfoDescription =>
      'Các relay này phân phối nội dung của bạn trên mạng Nostr phi tập trung. Bạn có thể thêm hoặc bớt relay tùy thích.';

  @override
  String get relaySettingsLearnMoreNostr => 'Tìm hiểu thêm về Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Tìm relay công khai tại nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Ứng dụng không hoạt động';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine cần ít nhất một relay để tải video, đăng nội dung và đồng bộ dữ liệu.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Khôi phục relay mặc định';

  @override
  String get relaySettingsAddCustomRelay => 'Thêm relay tùy chỉnh';

  @override
  String get relaySettingsAddRelay => 'Thêm relay';

  @override
  String get relaySettingsRetry => 'Thử lại';

  @override
  String get relaySettingsNoStats => 'Chưa có số liệu thống kê';

  @override
  String get relaySettingsConnection => 'Kết nối';

  @override
  String get relaySettingsConnected => 'Đã kết nối';

  @override
  String get relaySettingsDisconnected => 'Đã ngắt kết nối';

  @override
  String get relaySettingsSessionDuration => 'Thời lượng phiên';

  @override
  String get relaySettingsLastConnected => 'Kết nối gần nhất';

  @override
  String get relaySettingsDisconnectedLabel => 'Đã ngắt kết nối';

  @override
  String get relaySettingsReason => 'Lý do';

  @override
  String get relaySettingsActiveSubscriptions => 'Đăng ký đang hoạt động';

  @override
  String get relaySettingsTotalSubscriptions => 'Tổng số đăng ký';

  @override
  String get relaySettingsEventsReceived => 'Sự kiện đã nhận';

  @override
  String get relaySettingsEventsSent => 'Sự kiện đã gửi';

  @override
  String get relaySettingsRequestsThisSession => 'Yêu cầu trong phiên này';

  @override
  String get relaySettingsFailedRequests => 'Yêu cầu thất bại';

  @override
  String get relaySettingsLoadingRelayInfo => 'Đang tải thông tin relay...';

  @override
  String get relaySettingsAboutRelay => 'Về relay';

  @override
  String get relaySettingsSupportedNips => 'Các NIP được hỗ trợ';

  @override
  String get relaySettingsSoftware => 'Phần mềm';

  @override
  String get relaySettingsViewWebsite => 'Xem website';

  @override
  String get relaySettingsRemoveRelayTitle => 'Xóa relay?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Bạn có chắc muốn xóa relay này không?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Xoá relay của Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Xoá relay của Divine sẽ làm giảm trải nghiệm trong ứng dụng. Video, đăng bài và đồng bộ có thể kém ổn định hơn. Chỉ nên làm điều này nếu bạn đã quen dùng Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Xoá relay';

  @override
  String get relaySettingsCancel => 'Hủy';

  @override
  String get relaySettingsRemove => 'Xóa';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Đã xóa relay: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'Không xóa được relay';

  @override
  String get relaySettingsForcingReconnection =>
      'Đang buộc kết nối lại relay...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return 'Đã kết nối tới $count relay!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Không kết nối được với relay. Vui lòng kiểm tra kết nối mạng của bạn.';

  @override
  String get relaySettingsStillConnecting =>
      'Vẫn đang kết nối với relay. Vui lòng chờ một chút.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Đã lưu trên thiết bị này. Chúng tôi sẽ đồng bộ với tài khoản của bạn khi việc đăng lại hoạt động.';

  @override
  String get relaySettingsAddRelayTitle => 'Thêm relay';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Nhập URL WebSocket của relay bạn muốn thêm:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Duyệt relay công khai tại nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Thêm';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Đã thêm relay: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Không thêm được relay. Vui lòng kiểm tra URL rồi thử lại.';

  @override
  String get relaySettingsInvalidUrl =>
      'URL relay phải bắt đầu bằng wss:// hoặc ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'URL relay phải dùng wss:// (ws:// chỉ được phép cho localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Đã khôi phục relay mặc định: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Không khôi phục được relay mặc định. Vui lòng kiểm tra kết nối mạng của bạn.';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'Không mở được trình duyệt';

  @override
  String get relaySettingsFailedToOpenLink => 'Không mở được liên kết';

  @override
  String get relaySettingsExternalRelay => 'Relay bên ngoài';

  @override
  String get relaySettingsNotConnected => 'Chưa kết nối';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Đã ngắt kết nối $duration trước';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count đăng ký';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count sự kiện';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration trước';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine dùng giao thức Nostr để xuất bản phi tập trung. Nội dung của bạn nằm trên các relay do bạn chọn, và khóa của bạn chính là danh tính của bạn.';

  @override
  String get nostrSettingsSectionNetwork => 'Mạng';

  @override
  String get nostrSettingsSectionAccount => 'Tài khoản';

  @override
  String get nostrSettingsSectionDangerZone => 'Vùng nguy hiểm';

  @override
  String get nostrSettingsRelays => 'Relay';

  @override
  String get nostrSettingsRelaysSubtitle => 'Quản lý kết nối relay Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Chẩn đoán relay';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Gỡ lỗi kết nối relay và sự cố mạng';

  @override
  String get nostrSettingsMediaServers => 'Máy chủ media';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Cấu hình máy chủ tải lên Blossom';

  @override
  String get settingsDeveloperOptions => 'Tùy chọn nhà phát triển';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Chuyển môi trường và cài đặt gỡ lỗi';

  @override
  String get nostrSettingsKeyManagement => 'Quản lý khóa';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Xuất, sao lưu và khôi phục khóa Nostr của bạn';

  @override
  String get nostrSettingsClientAttribution => 'Ghi nhận ứng dụng';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Gắn thẻ ứng dụng Divine lên các sự kiện bạn xuất bản để các ứng dụng Nostr khác ghi nhận đúng nguồn. Không có nó, các báo cáo bạn gửi sẽ có ít trọng lượng hơn khi người kiểm duyệt của chúng tôi xem xét. Danh sách bạn lưu mà không có nó sẽ không hiển thị trong Khám phá.';

  @override
  String get nostrSettingsMoveAccount => 'Di chuyển tài khoản của bạn';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Tải xuống kho lưu trữ của bạn và chuyển bài đăng cùng video sang relay hoặc máy chủ media khác.';

  @override
  String get nostrSettingsRemoveKeys => 'Xóa tài khoản này khỏi thiết bị này';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Xóa đăng nhập cục bộ của tài khoản này khỏi thiết bị. Các bản nháp và clip cục bộ của tài khoản này vẫn được giữ.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Không xóa được tài khoản này khỏi thiết bị. Vui lòng thử lại.';

  @override
  String get nostrSettingsDeleteAccount => 'Xóa tài khoản và dữ liệu';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Gửi yêu cầu xóa nội dung của bạn và đăng xuất bạn trên thiết bị này. Các relay, ứng dụng khác, chỉ mục tìm kiếm và thiết bị đã đăng nhập khác có thể vẫn giữ bản sao.';

  @override
  String get relayDiagnosticTitle => 'Chẩn đoán relay';

  @override
  String get relayDiagnosticRefreshTooltip => 'Làm mới chẩn đoán';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Làm mới gần nhất: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Trạng thái relay';

  @override
  String get relayDiagnosticInitialized => 'Đã khởi tạo';

  @override
  String get relayDiagnosticReady => 'Sẵn sàng';

  @override
  String get relayDiagnosticNotInitialized => 'Chưa khởi tạo';

  @override
  String get relayDiagnosticDatabaseEvents => 'Sự kiện cơ sở dữ liệu';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Đăng ký đang hoạt động';

  @override
  String get relayDiagnosticExternalRelays => 'Relay bên ngoài';

  @override
  String get relayDiagnosticConfigured => 'Đã cấu hình';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count relay';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Đã kết nối';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Sự kiện video';

  @override
  String get relayDiagnosticHomeFeed => 'Bảng tin chính';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count video';
  }

  @override
  String get relayDiagnosticDiscovery => 'Khám phá';

  @override
  String get relayDiagnosticLoading => 'Đang tải';

  @override
  String get relayDiagnosticYes => 'Có';

  @override
  String get relayDiagnosticNo => 'Không';

  @override
  String get relayDiagnosticTestDirectQuery => 'Kiểm tra truy vấn trực tiếp';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Kết nối mạng';

  @override
  String get relayDiagnosticRunNetworkTest => 'Chạy kiểm tra mạng';

  @override
  String get relayDiagnosticBlossomServer => 'Máy chủ Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Kiểm tra tất cả endpoint';

  @override
  String get relayDiagnosticStatus => 'Trạng thái';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Lỗi';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'URL gốc';

  @override
  String get relayDiagnosticSummary => 'Tóm tắt';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (TB ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Kiểm tra lại tất cả';

  @override
  String get relayDiagnosticRetrying => 'Đang thử lại...';

  @override
  String get relayDiagnosticRetryConnection => 'Thử kết nối lại';

  @override
  String get relayDiagnosticTroubleshooting => 'Xử lý sự cố';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Trạng thái xanh lá = Đã kết nối và hoạt động\n• Trạng thái đỏ = Kết nối thất bại\n• Nếu kiểm tra mạng thất bại, hãy kiểm tra kết nối internet\n• Nếu relay đã cấu hình nhưng chưa kết nối, chạm \"Thử kết nối lại\"\n• Chụp màn hình này để gỡ lỗi';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Tất cả endpoint REST đều khỏe mạnh!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Một số endpoint REST thất bại - xem chi tiết ở trên';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'Tìm thấy $count sự kiện video trong cơ sở dữ liệu';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Truy vấn thất bại. Vui lòng thử lại.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return 'Đã kết nối tới $count relay!';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Không kết nối được với relay nào';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Thử kết nối lại thất bại. Vui lòng thử lại.';

  @override
  String get relayDiagnosticConnectedAuthenticated => 'Đã kết nối & xác thực';

  @override
  String get relayDiagnosticConnectedOnly => 'Đã kết nối';

  @override
  String get relayDiagnosticNotConnected => 'Chưa kết nối';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'Chưa cấu hình relay nào';

  @override
  String get relayDiagnosticFailed => 'Thất bại';

  @override
  String get notificationSettingsTitle => 'Thông báo';

  @override
  String get notificationSettingsResetTooltip => 'Đặt lại về mặc định';

  @override
  String get notificationSettingsDelivery => 'Cách gửi';

  @override
  String get notificationSettingsDeliveryInstant => 'Tức thì';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Mọi thông báo, ngay khi có chuyện xảy ra';

  @override
  String get notificationSettingsDeliverySummarized => 'Tóm tắt';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Ít thông báo hơn: gom lượt thích và bài đăng lại, giữ yên lặng vào ban đêm';

  @override
  String get notificationSettingsTypes => 'Loại thông báo';

  @override
  String get notificationSettingsLikes => 'Lượt thích';

  @override
  String get notificationSettingsLikesSubtitle =>
      'Khi có người thích video của bạn';

  @override
  String get notificationSettingsComments => 'Bình luận';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Khi có người bình luận video của bạn';

  @override
  String get notificationSettingsFollows => 'Lượt theo dõi';

  @override
  String get notificationSettingsFollowsSubtitle => 'Khi có người theo dõi bạn';

  @override
  String get notificationSettingsMentions => 'Lượt nhắc đến';

  @override
  String get notificationSettingsMentionsSubtitle => 'Khi bạn được nhắc đến';

  @override
  String get notificationSettingsReposts => 'Bài đăng lại';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Khi có người đăng lại video của bạn';

  @override
  String get notificationSettingsNewPosts => 'Vine mới';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Khi người bạn theo dõi đăng bài';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Hiện hoạt động của bài đăng mới trên Màn hình khóa';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Lượt xem, lượt thích và bình luận trong giờ đầu của bài đăng';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Live Activities đang tắt cho Divine trong Cài đặt iPhone';

  @override
  String get notificationSettingsActions => 'Thao tác';

  @override
  String get notificationSettingsMarkAllAsRead => 'Đánh dấu tất cả là đã đọc';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Đánh dấu tất cả thông báo là đã đọc';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Đã đánh dấu tất cả thông báo là đã đọc';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Không đánh dấu được tất cả là đã đọc';

  @override
  String get notificationSettingsResetToDefaults =>
      'Đã đặt lại cài đặt về mặc định';

  @override
  String get notificationSettingsAbout => 'Về thông báo';

  @override
  String get notificationSettingsAboutDescription =>
      'Thông báo chạy trên giao thức Nostr. Cập nhật thời gian thực phụ thuộc vào kết nối của bạn tới các relay Nostr. Một số thông báo có thể đến chậm.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Chỉ hiện video do Divine lưu trữ';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Ẩn video phát từ máy chủ media khác';

  @override
  String get safetySettingsModeration => 'Kiểm duyệt';

  @override
  String get safetySettingsBlockedUsers => 'Người dùng bị chặn';

  @override
  String get safetySettingsAgeVerification => 'Xác minh độ tuổi';

  @override
  String get safetySettingsAgeConfirmation =>
      'Tôi xác nhận tôi đủ 18 tuổi trở lên';

  @override
  String get safetySettingsAgeRequired => 'Bắt buộc để xem nội dung người lớn';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Mở khóa bộ lọc về rượu bia, thuốc lá, ma túy, ngôn từ thô tục và cờ bạc. Cài đặt nội dung NSFW được quản lý trên divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Đã khóa cho tài khoản của bạn';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Tài khoản của bạn chưa được xác nhận, nên cài đặt này đang tạm dừng.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Thử lại';

  @override
  String get safetySettingsAgeCheckInProgress => 'Đang kiểm tra...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Hiện không kiểm tra được tài khoản của bạn. Thử lại sau một lát nhé.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Dịch vụ kiểm duyệt chính thức (bật mặc định)';

  @override
  String get safetySettingsPeopleIFollow => 'Người tôi theo dõi';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Đăng ký nhãn từ những người bạn theo dõi';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Thêm bên gắn nhãn tùy chỉnh';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Nhập npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle =>
      'Thêm bên gắn nhãn tùy chỉnh';

  @override
  String get safetySettingsRemoveLabeler => 'Xóa bên gắn nhãn';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'Nhập địa chỉ npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Không có người dùng bị chặn';

  @override
  String get safetySettingsUnblock => 'Bỏ chặn';

  @override
  String get safetySettingsUserUnblocked => 'Đã bỏ chặn người dùng';

  @override
  String get safetySettingsCancel => 'Hủy';

  @override
  String get safetySettingsAdd => 'Thêm';

  @override
  String get analyticsTitle => 'Phân tích nhà sáng tạo';

  @override
  String get analyticsDiagnosticsTooltip => 'Chẩn đoán';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Bật/tắt chẩn đoán';

  @override
  String get analyticsRetry => 'Thử lại';

  @override
  String get analyticsUnableToLoad => 'Không thể tải phân tích.';

  @override
  String get analyticsServerUnavailable =>
      'Phân tích nhà sáng tạo đang gặp sự cố máy chủ. Vui lòng thử lại sau một lát.';

  @override
  String get analyticsConnectionIssue =>
      'Phân tích nhà sáng tạo không thể kết nối. Kiểm tra kết nối của bạn rồi thử lại.';

  @override
  String get analyticsSignInRequired =>
      'Đăng nhập để xem phân tích nhà sáng tạo.';

  @override
  String get analyticsViewDataUnavailable =>
      'Hiện relay chưa có dữ liệu lượt xem cho các bài đăng này. Số liệu thích/bình luận/đăng lại vẫn chính xác.';

  @override
  String get analyticsViewDataTitle => 'Dữ liệu lượt xem';

  @override
  String get analyticsOlderVideosMissing =>
      'Ở đây chỉ tính các video mới nhất của bạn. Video cũ hơn chưa tải được.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Cập nhật $time • Điểm số dùng lượt thích, bình luận, đăng lại và lượt xem/loop từ Funnelcake khi có sẵn.';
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
  String get analyticsViews => 'Lượt xem';

  @override
  String get analyticsUniqueViewers => 'Người xem riêng biệt';

  @override
  String get analyticsInteractions => 'Tương tác';

  @override
  String get analyticsEngagement => 'Mức độ tương tác';

  @override
  String get analyticsFollowers => 'Người theo dõi';

  @override
  String get analyticsAvgPerPost => 'TB/Bài đăng';

  @override
  String get analyticsInteractionMix => 'Tỷ trọng tương tác';

  @override
  String get analyticsLikes => 'Lượt thích';

  @override
  String get analyticsComments => 'Bình luận';

  @override
  String get analyticsReposts => 'Bài đăng lại';

  @override
  String get analyticsPerformanceHighlights => 'Điểm nổi bật hiệu suất';

  @override
  String get analyticsMostViewed => 'Được xem nhiều nhất';

  @override
  String get analyticsMostDiscussed => 'Được bàn luận nhiều nhất';

  @override
  String get analyticsMostReposted => 'Được đăng lại nhiều nhất';

  @override
  String get analyticsNoVideosYet => 'Chưa có video nào';

  @override
  String get analyticsViewDataUnavailableShort => 'Chưa có dữ liệu lượt xem';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count lượt xem';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count bình luận';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count lượt đăng lại';
  }

  @override
  String get analyticsTopContent => 'Nội dung hàng đầu';

  @override
  String get analyticsPublishPrompt => 'Đăng vài video để xem bảng xếp hạng.';

  @override
  String get analyticsYourSounds => 'Âm thanh của bạn';

  @override
  String get analyticsYourSoundsExplainer =>
      'Số video dùng từng âm thanh của bạn, từ trước đến nay. Dùng nhiều nhất xếp trước.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Chưa có âm thanh nào. Tải một âm thanh lên hoặc cho phép dùng lại âm thanh của bạn, rồi xem nó lan xa đến đâu.';

  @override
  String get analyticsEngagementRateExplainer =>
      '% bên phải = Tỷ lệ tương tác (tương tác chia cho lượt xem).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Tỷ lệ tương tác cần dữ liệu lượt xem; giá trị sẽ hiện N/A cho đến khi có dữ liệu lượt xem.';

  @override
  String get analyticsEngagementLabel => 'Mức độ tương tác';

  @override
  String get analyticsViewsUnavailable => 'chưa có dữ liệu lượt xem';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count tương tác';
  }

  @override
  String get analyticsPostAnalytics => 'Phân tích bài đăng';

  @override
  String get analyticsOpenPost => 'Mở bài đăng';

  @override
  String get analyticsStatsOnTheirWay => 'Số liệu sắp có';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Chưa có lượt xem · đã đăng $minutes phút',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Không tìm thấy số liệu cho bài đăng này';

  @override
  String get analyticsViewPost => 'Xem bài đăng';

  @override
  String get analyticsStopLiveActivity => 'Dừng hoạt động trên Màn hình khóa';

  @override
  String get analyticsRecentDailyInteractions => 'Tương tác hằng ngày gần đây';

  @override
  String get analyticsNoActivityYet =>
      'Chưa có hoạt động nào trong khoảng này.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Tương tác = lượt thích + bình luận + đăng lại theo ngày đăng.';

  @override
  String get analyticsDailyBarExplainer =>
      'Độ dài thanh tương đối với ngày cao nhất của bạn trong khoảng này.';

  @override
  String get analyticsAudienceSnapshot => 'Bức tranh khán giả';

  @override
  String analyticsFollowersCount(String count) {
    return 'Người theo dõi: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Đang theo dõi: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Phân tích nguồn/vùng/thời gian của khán giả sẽ xuất hiện khi Funnelcake bổ sung endpoint phân tích khán giả.';

  @override
  String get analyticsSocialCountsInfoLabel => 'Về số người theo dõi bạn';

  @override
  String get analyticsSocialCountsInfoTitle => 'Về số người theo dõi bạn';

  @override
  String get analyticsFollowerCountsBody =>
      'Số người theo dõi bạn cho biết những người theo dõi bạn trên Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Tìm hiểu thêm';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Tìm hiểu thêm tại $url';
  }

  @override
  String get analyticsRetention => 'Tỷ lệ giữ chân';

  @override
  String get analyticsRetentionWithViews =>
      'Đường cong giữ chân và phân tích thời gian xem sẽ xuất hiện khi Funnelcake trả về dữ liệu giữ chân theo giây/theo nhóm.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Chưa có dữ liệu giữ chân cho đến khi Funnelcake trả về phân tích lượt xem + thời gian xem.';

  @override
  String get analyticsDiagnostics => 'Chẩn đoán';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Tổng số video: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Có lượt xem: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Thiếu lượt xem: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Đã nạp (hàng loạt): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Đã nạp (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Nguồn: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Nguồn bị lỗi: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Dùng dữ liệu mẫu';

  @override
  String get analyticsNa => 'Không có';

  @override
  String get authCreateNewAccount => 'Tạo tài khoản Divine mới';

  @override
  String get authCreateNewAccountShort => 'Tạo tài khoản mới';

  @override
  String get authSignInDifferentAccount => 'Đăng nhập bằng tài khoản hiện có';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Khóa này đã được liên kết với một tài khoản Divine. Đăng nhập bằng email của bạn để khôi phục tài khoản.';

  @override
  String get authUseAnotherAccount => 'Dùng tài khoản khác';

  @override
  String authContinueAs(String displayName) {
    return 'Tiếp tục với $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Các bản nháp và clip của bạn đang được lưu cho tài khoản này';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Đăng nhập ở đây sẽ ẩn các bản nháp và clip đó';

  @override
  String get authWatchClassicsAsGuest => 'Xem clip kinh điển với tư cách khách';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Điều khoản dịch vụ';

  @override
  String get authPrivacyPolicy => 'Chính sách quyền riêng tư';

  @override
  String get authTermsAnd => ', và ';

  @override
  String get authSafetyStandards => 'Tiêu chuẩn an toàn';

  @override
  String get authAmberNotInstalled => 'Chưa cài đặt ứng dụng Amber';

  @override
  String get authAmberConnectionFailed => 'Không kết nối được với Amber';

  @override
  String get authPasswordResetSent =>
      'Nếu có tài khoản với email đó, liên kết đặt lại mật khẩu đã được gửi.';

  @override
  String get authSignInTitle => 'Đăng nhập';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Mật khẩu';

  @override
  String get authConfirmPasswordLabel => 'Xác nhận mật khẩu';

  @override
  String get authEmailRequired => 'Email là bắt buộc';

  @override
  String get authEmailInvalid => 'Vui lòng nhập email hợp lệ';

  @override
  String get authPasswordRequired => 'Mật khẩu là bắt buộc';

  @override
  String get authConfirmPasswordRequired =>
      'Vui lòng xác nhận mật khẩu của bạn';

  @override
  String get authPasswordsDoNotMatch => 'Mật khẩu không khớp';

  @override
  String get authForgotPassword => 'Quên mật khẩu?';

  @override
  String get authImportNostrKey => 'Nhập khóa Nostr';

  @override
  String get authConnectSignerApp => 'Kết nối với ứng dụng ký';

  @override
  String get authSignInWithAmber => 'Đăng nhập bằng Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Đăng nhập bằng tiện ích trình duyệt';

  @override
  String get authNip07ConnectionFailed =>
      'Không kết nối được với tiện ích trình duyệt của bạn.';

  @override
  String get authNip07ExtensionNotFound =>
      'Không tìm thấy tiện ích trình duyệt nào. Hãy cài Alby, nos2x hoặc tiện ích tương thích NIP-07 khác.';

  @override
  String get authSignInOptionsTitle => 'Tùy chọn đăng nhập';

  @override
  String get authInfoEmailPasswordTitle => 'Email & Mật khẩu';

  @override
  String get authInfoEmailPasswordDescription =>
      'Đăng nhập bằng tài khoản Divine của bạn. Nếu bạn đã đăng ký bằng email và mật khẩu, hãy dùng chúng ở đây.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Đã có danh tính Nostr? Hãy nhập khóa riêng tư nsec của bạn từ ứng dụng khác.';

  @override
  String get authInfoSignerAppTitle => 'Ứng dụng ký';

  @override
  String get authInfoSignerAppDescription =>
      'Kết nối bằng trình ký từ xa tương thích NIP-46 như nsecBunker để bảo mật khóa tốt hơn.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Dùng ứng dụng ký Amber trên Android để quản lý khóa Nostr của bạn an toàn.';

  @override
  String get authInfoBrowserExtensionTitle => 'Tiện ích trình duyệt';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Đăng nhập bằng tiện ích trình duyệt NIP-07 như Alby hoặc nos2x. Khóa của bạn nằm trong tiện ích — Divine không bao giờ nhìn thấy chúng.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Sai email hoặc mật khẩu. Thử lại nhé.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Hãy xác minh email trước khi đăng nhập — kiểm tra hộp thư để lấy liên kết.';

  @override
  String get authSignInErrorInvalidEmail =>
      'Trông không giống địa chỉ email hợp lệ lắm.';

  @override
  String get authSignInErrorNetwork =>
      'Không kết nối được với máy chủ. Kiểm tra kết nối của bạn rồi thử lại nhé.';

  @override
  String get authSignInErrorGeneric => 'Có gì đó không ổn. Vui lòng thử lại.';

  @override
  String get authContinueWithApple => 'Tiếp tục với Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Tiếp tục với Google hoặc Apple';

  @override
  String get authContinueWithGoogle => 'Tiếp tục với Google';

  @override
  String get authContinueWithNostr => 'Tiếp tục với Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Cách đăng nhập này không khả dụng trên thiết bị này.';

  @override
  String get authSocialMailboxCodeTitle => 'Kiểm tra email của bạn';

  @override
  String get authSocialMailboxCodeBody =>
      'Chúng tôi vừa gửi cho bạn một mã qua email để xác nhận địa chỉ này là của bạn. Nhập mã để hoàn tất đăng nhập. Mã có hiệu lực trong 5 phút.';

  @override
  String get authSocialMailboxCodeLabel => 'Mã';

  @override
  String get authSocialMailboxCodeSubmit => 'Tiếp tục';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Mã này không đúng hoặc đã hết hạn. Hãy kiểm tra lại, hoặc quay lại và bắt đầu lại.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Email này đã có tài khoản Divine. Hãy đăng nhập bằng email và mật khẩu của bạn.';

  @override
  String get authSocialSignInEmailMissing =>
      'Chúng tôi cần email của bạn để tạo tài khoản. Hãy chia sẻ email khi đăng nhập, hoặc dùng email và mật khẩu.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Email này chưa được xác minh. Hãy xác minh với Google hoặc Apple trước, rồi thử lại.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Không nhớ lần trước bạn vào bằng cách nào? ';

  @override
  String get authSignInOptionsHintCta => 'Xem mọi cách đăng nhập';

  @override
  String get authCreateAccountTitle => 'Tạo tài khoản';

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
  String get authContinueWithEmail => 'Tiếp tục bằng email';

  @override
  String get authSkipConfirmTitle => 'Tài khoản không có bản sao lưu';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Nếu mất thiết bị này hoặc xóa dữ liệu ứng dụng hay trình duyệt, bạn có thể mất quyền truy cập tài khoản vĩnh viễn.';

  @override
  String get authRecoveryReminder =>
      'Khi vẫn còn dùng được thiết bị này, bạn có thể thêm email và mật khẩu trong phần Cài đặt.';

  @override
  String get authAddEmailPassword => 'Thêm email & mật khẩu';

  @override
  String get authUseThisDeviceOnly => 'Chỉ dùng thiết bị này';

  @override
  String get authCompleteRegistration => 'Hoàn tất đăng ký của bạn';

  @override
  String get authVerifying => 'Đang xác minh...';

  @override
  String get authVerificationLinkSent =>
      'Bọn mình đã gửi liên kết xác minh tới:';

  @override
  String get authClickVerificationLink =>
      'Hãy bấm vào liên kết trong email để\nhoàn tất đăng ký của bạn.';

  @override
  String get authPleaseWaitVerifying =>
      'Vui lòng chờ trong khi bọn mình xác minh email của bạn...';

  @override
  String get authWaitingForVerification => 'Đang chờ xác minh';

  @override
  String get authOpenEmailApp => 'Mở ứng dụng email';

  @override
  String get authVerificationPinPrompt => 'Hoặc nhập mã 6 số từ email của bạn';

  @override
  String get authVerificationPinFieldLabel => 'Mã 6 số';

  @override
  String get authVerificationPinSubmit => 'Xác minh mã';

  @override
  String get authVerificationResendPrompt => 'Chưa nhận được?';

  @override
  String get authVerificationResend => 'Gửi lại';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Gửi lại sau $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Bọn mình không gửi lại được email. Thử lại nhé.';

  @override
  String get authVerificationResendExpired =>
      'Lượt đăng ký đó đã hết hạn. Bắt đầu lại để nhận mã mới.';

  @override
  String get authVerificationResendUnavailable =>
      'Hiện không gửi lại được. Hãy dùng mã 6 chữ số trong email chúng tôi đã gửi cho bạn.';

  @override
  String get authVerificationPollingStopped =>
      'Chúng tôi đã ngừng kiểm tra giúp bạn. Nhập mã 6 chữ số trong email để hoàn tất đăng nhập.';

  @override
  String get authWelcomeToDivine => 'Chào mừng đến với Divine!';

  @override
  String get authEmailVerified => 'Email của bạn đã được xác minh.';

  @override
  String get authSigningYouIn => 'Đang đăng nhập cho bạn';

  @override
  String get authErrorTitle => 'Ối.';

  @override
  String get authVerificationFailed =>
      'Bọn mình không xác minh được email của bạn.\nVui lòng thử lại.';

  @override
  String get authStartOver => 'Bắt đầu lại';

  @override
  String get authEmailVerifiedLogin =>
      'Email đã xác minh! Vui lòng đăng nhập để tiếp tục.';

  @override
  String get authVerificationLinkExpired =>
      'Liên kết xác minh này không còn hợp lệ.';

  @override
  String get authVerificationConnectionError =>
      'Không xác minh được email. Kiểm tra kết nối của bạn rồi thử lại nhé.';

  @override
  String get authTryAgain => 'Thử lại';

  @override
  String get authContactSupport => 'Liên hệ hỗ trợ';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Không mở được $email';
  }

  @override
  String get authGeneratingConnection => 'Đang tạo kết nối...';

  @override
  String get authConnectedAuthenticating => 'Đã kết nối! Đang xác thực...';

  @override
  String get authConnectionTimedOut => 'Kết nối hết thời gian chờ';

  @override
  String get authApproveConnection =>
      'Hãy chắc chắn bạn đã duyệt kết nối trong ứng dụng ký của mình.';

  @override
  String get authConnectionCancelled => 'Đã hủy kết nối';

  @override
  String get authConnectionCancelledMessage => 'Kết nối đã bị hủy.';

  @override
  String get authConnectionFailed => 'Kết nối thất bại';

  @override
  String get authUnknownError => 'Đã xảy ra lỗi không xác định.';

  @override
  String get authNostrConnectStartFailed =>
      'Không kết nối được với trình ký. Kiểm tra kết nối của bạn rồi thử lại.';

  @override
  String get authNostrConnectInvalidSession =>
      'Liên kết kết nối này không còn hợp lệ. Hãy tạo liên kết mới.';

  @override
  String get authNostrConnectSetupFailed =>
      'Gần xong rồi — bọn mình chưa hoàn tất đăng nhập cho bạn được. Thử lại nhé.';

  @override
  String get authUrlCopied => 'Đã sao chép URL vào khay nhớ tạm';

  @override
  String get authConnectToDivine => 'Kết nối với Divine';

  @override
  String get authPasteBunkerUrl => 'Dán URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'URL bunker không hợp lệ. Nó phải bắt đầu bằng bunker://';

  @override
  String get authScanSignerApp => 'Quét bằng ứng dụng ký\ncủa bạn để kết nối.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Đang chờ kết nối... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Sao chép URL';

  @override
  String get authShare => 'Chia sẻ';

  @override
  String get authAddBunker => 'Thêm bunker';

  @override
  String get authCompatibleSignerApps => 'Ứng dụng ký tương thích';

  @override
  String get authFailedToConnect => 'Kết nối thất bại';

  @override
  String get authResetPasswordTitle => 'Đặt lại mật khẩu';

  @override
  String get authResetPasswordSubtitle =>
      'Vui lòng nhập mật khẩu mới. Mật khẩu phải dài ít nhất 8 ký tự.';

  @override
  String get authNewPasswordLabel => 'Mật khẩu mới';

  @override
  String get authConfirmNewPasswordLabel => 'Xác nhận mật khẩu mới';

  @override
  String get authPasswordTooShort => 'Mật khẩu phải dài ít nhất 8 ký tự';

  @override
  String get authPasswordTooWeak =>
      'Mật khẩu đó quá dễ đoán. Hãy dùng ít nhất 8 ký tự và tránh những mật khẩu phổ biến.';

  @override
  String get authPasswordResetSuccess =>
      'Đặt lại mật khẩu thành công. Vui lòng đăng nhập.';

  @override
  String get authPasswordResetFailed => 'Đặt lại mật khẩu thất bại';

  @override
  String get authUnexpectedError => 'Đã xảy ra lỗi bất ngờ. Vui lòng thử lại.';

  @override
  String get authUpdatePassword => 'Cập nhật mật khẩu';

  @override
  String get authSecureAccountTitle => 'Bảo mật tài khoản';

  @override
  String get authUnableToAccessKeys =>
      'Không truy cập được khóa của bạn. Vui lòng thử lại.';

  @override
  String get authRegistrationFailed => 'Đăng ký thất bại';

  @override
  String get authRegistrationComplete =>
      'Đăng ký hoàn tất. Vui lòng kiểm tra email của bạn.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'Không gửi được email đặt lại.';

  @override
  String get authSending => 'Đang gửi...';

  @override
  String get authSignInButton => 'Đăng nhập';

  @override
  String get authVerificationErrorTimeout =>
      'Xác minh hết thời gian chờ. Vui lòng đăng ký lại.';

  @override
  String get authVerificationErrorMissingCode =>
      'Xác minh thất bại — thiếu mã ủy quyền.';

  @override
  String get authVerificationErrorPollFailed =>
      'Xác minh thất bại. Vui lòng thử lại.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Lỗi mạng trong lúc đăng nhập. Vui lòng thử lại.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Xác minh thất bại. Vui lòng đăng ký lại.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Đăng nhập thất bại. Vui lòng thử đăng nhập thủ công.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Email này đã được đăng ký. Hãy đăng nhập nhé.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Mã đó không khớp. Kiểm tra lại rồi thử lại nhé.';

  @override
  String get authVerificationErrorPinExpired =>
      'Mã đó đã hết hạn. Chạm gửi lại để lấy mã mới.';

  @override
  String get authVerificationErrorPinLocked =>
      'Thử sai quá nhiều lần. Chạm gửi lại để lấy mã mới.';

  @override
  String get authVerificationErrorPinFailed =>
      'Bọn mình không xác minh được mã đó. Vui lòng thử lại.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Hiện không nhập mã được. Hãy bấm liên kết trong email, hoặc gửi lại để lấy mã mới.';

  @override
  String get shareSheetSave => 'Lưu';

  @override
  String get shareSheetRemoveFromSaved => 'Xóa khỏi mục đã lưu';

  @override
  String get shareSheetSaveToGallery => 'Lưu vào thư viện ảnh';

  @override
  String get shareSheetSaveWithWatermark => 'Lưu kèm watermark';

  @override
  String get dmVideoUnavailable => 'Không mở được video này';

  @override
  String get dmVideoSent => 'Đã gửi video';

  @override
  String get dmVideoSendFailed => 'Không gửi được video';

  @override
  String get dmVideoSendConnectionLost =>
      'Kết nối của bạn bị ngắt khi đang gửi. Thử lại nhé.';

  @override
  String get dmDraftSendConnectionLost =>
      'Kết nối của bạn bị ngắt khi đang gửi bản nháp. Thử lại nhé.';

  @override
  String get dmVideoSendServerError =>
      'Máy chủ của chúng tôi gặp trục trặc. Thử lại sau ít phút nhé.';

  @override
  String get dmDraftSendServerError =>
      'Máy chủ của chúng tôi gặp trục trặc khi gửi bản nháp. Thử lại sau ít phút nhé.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Video này quá lớn để gửi. Hãy chọn video dưới $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Clip từ thư viện của bạn';

  @override
  String get dmAttachVideoFromGallery => 'Video từ thư viện ảnh của bạn';

  @override
  String get dmAttachDraftFromLibrary => 'Bản nháp từ thư viện của bạn';

  @override
  String get dmDraftPickerTitle => 'Thêm bản nháp';

  @override
  String get dmComposerShowEmoji => 'Hiện biểu tượng cảm xúc';

  @override
  String get dmComposerShowKeyboard => 'Hiện bàn phím';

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
  String get dmAttachRecordVideo => 'Quay video';

  @override
  String get dmComposerAttachmentVideo => 'Video';

  @override
  String get dmComposerAttachmentDraft => 'Bản nháp';

  @override
  String get dmAttachSticker => 'Thêm nhãn dán';

  @override
  String get dmSticker => 'Nhãn dán';

  @override
  String dmStickerLabel(String name) {
    return 'Nhãn dán: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Người nhận có thể dùng nội dung bạn gửi';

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
      'Đang kiểm tra clip này có được quay bằng Divine không…';

  @override
  String get dmClipNotVerified =>
      'Chúng tôi không thể xác nhận clip này được quay bằng camera Divine, nên nó không được thêm vào clip của bạn.';

  @override
  String get dmClipCheckUnavailable =>
      'Hiện không kiểm tra được clip này. Thử lại sau một lát nhé.';

  @override
  String get dmPendingVideoWaiting => 'Đang chờ…';

  @override
  String get dmPendingVideoPreparing => 'Đang chuẩn bị…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Đang tải lên $percent';
  }

  @override
  String get dmPendingVideoSending => 'Đang gửi…';

  @override
  String get dmPendingVideoRemove => 'Gỡ bỏ';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Đang gửi video, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Không gửi được video';

  @override
  String get dmClipNotVerifiedWarning =>
      'Chúng tôi không thể xác nhận clip này được quay bằng camera Divine, nên người nhận sẽ không thể thêm nó vào clip của họ.';

  @override
  String get dmClipSendAnyway => 'Vẫn gửi';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Không thể xác minh một clip. Mở cuộc trò chuyện để vẫn gửi clip đó.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Clip chưa được gửi';

  @override
  String get dmAttachReuseNotice =>
      'Người nhận có thể thêm nội dung bạn gửi vào clip của họ và đăng lên, kèm ghi công cho bạn.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Đã gửi $sent/$total clip. Phần còn lại chưa gửi được.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Lưu video';

  @override
  String get shareSheetAddToClips => 'Thêm vào clip';

  @override
  String get shareSheetNameClipTitle => 'Đặt tên clip này';

  @override
  String get shareSheetNameClipSubtitle =>
      'Chọn một cái tên dễ nhận ra trong thư viện của bạn.';

  @override
  String get shareSheetClipTitleLabel => 'Tên clip';

  @override
  String get shareSheetSaveClip => 'Lưu clip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'Đã lưu \"$title\" vào clip';
  }

  @override
  String get shareSheetUntitledClip => 'Clip chưa đặt tên';

  @override
  String get shareSheetAddToClipsFailed => 'Không thêm được vào clip';

  @override
  String get remixBlockedByCreator => 'Nhà sáng tạo này không cho phép remix.';

  @override
  String get remixConsentCheckFailed =>
      'Không kiểm tra được video này có thể remix hay không. Hãy thử lại.';

  @override
  String get remixStartFailed => 'Không bắt đầu được bản remix. Hãy thử lại.';

  @override
  String get remixNoCameraProofTitle => 'Thiếu bằng chứng từ camera';

  @override
  String get remixNoCameraProofBody =>
      'Chúng tôi không tìm thấy bằng chứng C2PA cho thấy video này được quay bằng camera Divine. Không có bằng chứng đó, bạn không thể remix hoặc thêm video vào clip của mình.';

  @override
  String get libraryClipNoCameraProof =>
      'Chúng tôi không tìm thấy bằng chứng C2PA cho thấy clip này được quay bằng camera Divine. Không có bằng chứng đó, bạn không thể dùng clip này. Clip vẫn nằm trong thư viện của bạn.';

  @override
  String get libraryClipsNoCameraProof =>
      'Chúng tôi không tìm thấy bằng chứng C2PA cho thấy một số clip này được quay bằng camera Divine. Chúng tôi đã bỏ chúng khỏi lựa chọn của bạn. Các clip vẫn nằm trong thư viện của bạn.';

  @override
  String get remixSettingSaveFailed =>
      'Không thể cập nhật cài đặt remix của bạn. Hãy thử lại.';

  @override
  String get remixSettingAllowTitle =>
      'Cho phép người khác remix video của tôi';

  @override
  String get remixSettingAllowSubtitle =>
      'Người khác có thể dùng video của bạn làm clip trong bài đăng của họ.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Dùng clip của $name';
  }

  @override
  String get metadataRemixAction => 'Remix';

  @override
  String get remixWebAppNudge => 'Bạn có thể remix trong ứng dụng Divine.';

  @override
  String get remixWebGetTheApp => 'Tải ứng dụng';

  @override
  String get metadataRemixesLabel => 'Bản remix';

  @override
  String get metadataReportRemix => 'Báo cáo bản remix này';

  @override
  String get shareSheetAddToList => 'Thêm vào danh sách';

  @override
  String get shareSheetCopy => 'Sao chép';

  @override
  String get shareSheetShareVia => 'Chia sẻ qua';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON sự kiện';

  @override
  String get shareSheetEventId => 'ID sự kiện';

  @override
  String get shareSheetMoreActions => 'Thao tác khác';

  @override
  String get shareSheetCrosspost => 'Đăng chéo';

  @override
  String get crosspostSheetTitle => 'Đăng chéo video này';

  @override
  String get crosspostSheetSubtitle =>
      'Gửi nó tới các nền tảng bạn đã kết nối. Việc đăng có thể mất vài phút.';

  @override
  String get crosspostStarted => 'Đang đăng lên các nền tảng khác trong nền.';

  @override
  String get crosspostSubmit => 'Đăng chéo';

  @override
  String get crosspostStatusQueued => 'Đang chờ';

  @override
  String get crosspostStatusUploading => 'Đang tải lên';

  @override
  String get crosspostStatusProcessing => 'Đang xử lý';

  @override
  String get crosspostStatusPosted => 'Đã đăng';

  @override
  String get crosspostStatusFailed => 'Thất bại';

  @override
  String get crosspostStatusSkipped => 'Đã bỏ qua';

  @override
  String get crosspostStatusNeedsReauth => 'Cần kết nối lại';

  @override
  String get crosspostViewPost => 'Xem bài đăng';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Kết nối lại $platform trong cài đặt đăng chéo để tiếp tục đăng.';
  }

  @override
  String get crosspostReconnect => 'Kết nối lại';

  @override
  String get crosspostErrorNotOwner =>
      'Chỉ có video của chính bạn mới đăng chéo được.';

  @override
  String get crosspostErrorNotEligible =>
      'Video này không đủ điều kiện đăng chéo.';

  @override
  String get crosspostErrorNotConnected => 'Nền tảng đó chưa được kết nối.';

  @override
  String get crosspostErrorUnauthorized =>
      'Hãy kết nối lại tài khoản của bạn rồi thử lại.';

  @override
  String get crosspostErrorNetwork =>
      'Không kết nối được với dịch vụ đăng chéo. Thử lại sau ít phút.';

  @override
  String get crosspostFailedGeneric => 'Đăng chéo thất bại.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Vẫn đang xử lý. Bạn có thể đóng cái này — việc đăng tiếp tục chạy ngầm.';

  @override
  String get crosspostDone => 'Xong';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Đã lưu vào thư viện ảnh';

  @override
  String get watermarkDownloadShare => 'Chia sẻ';

  @override
  String get watermarkDownloadDone => 'Xong';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Cần quyền truy cập Ảnh';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Để lưu video, hãy cho phép truy cập Ảnh trong Cài đặt.';

  @override
  String get watermarkDownloadOpenSettings => 'Mở Cài đặt';

  @override
  String get watermarkDownloadNotNow => 'Để sau';

  @override
  String get watermarkDownloadFailed => 'Tải xuống thất bại';

  @override
  String get watermarkDownloadDismiss => 'Bỏ qua';

  @override
  String get watermarkDownloadStageDownloading => 'Đang tải video xuống';

  @override
  String get watermarkDownloadStageWatermarking => 'Đang thêm watermark';

  @override
  String get watermarkDownloadStageSaving => 'Đang lưu vào thư viện ảnh';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Đang lấy video từ mạng...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Đang áp watermark Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Đang lưu video đã gắn watermark vào thư viện ảnh của bạn...';

  @override
  String get instagramStoryShareOpening => 'Đang mở Instagram';

  @override
  String get instagramStoryShareFailed => 'Không chia sẻ được lên Instagram';

  @override
  String get shareMenuBookmarks => 'Dấu trang';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return 'Có $count nhóm theo dõi';
  }

  @override
  String get peopleListsAddToList => 'Thêm vào danh sách';

  @override
  String get peopleListsEmptyTitle => 'Chưa có danh sách nào';

  @override
  String get peopleListsEmptySubtitle =>
      'Tạo một danh sách để bắt đầu nhóm mọi người.';

  @override
  String get peopleListsNewListTitle => 'Danh sách mới';

  @override
  String get peopleListsRouteTitle => 'Danh sách người';

  @override
  String get peopleListsListNameLabel => 'Tên danh sách';

  @override
  String get peopleListsListNameHint => 'Bạn thân';

  @override
  String get peopleListsCreateButton => 'Tạo';

  @override
  String get peopleListsAddPeopleTitle => 'Thêm người';

  @override
  String get peopleListsAddPeopleTooltip => 'Thêm người';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Thêm người vào danh sách';

  @override
  String get peopleListsListNotFoundTitle => 'Không tìm thấy danh sách';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Không tìm thấy danh sách. Có thể nó đã bị xóa.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Danh sách này có thể đã bị xóa.';

  @override
  String get peopleListsNoPeopleTitle => 'Chưa có ai trong danh sách này';

  @override
  String get peopleListsNoPeopleSubtitle => 'Thêm vài người để bắt đầu';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Chưa có video nào';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Video từ các thành viên trong danh sách sẽ xuất hiện ở đây';

  @override
  String get peopleListsFailedToLoadVideos => 'Không tải được video';

  @override
  String get peopleListsVideoNotAvailable => 'Video không khả dụng';

  @override
  String get peopleListsErrorLoadingVideos => 'Lỗi khi tải video';

  @override
  String get peopleListsNoPeopleToAdd => 'Không có ai để thêm.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Thêm vào $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Không tải được danh sách người. Vui lòng thử lại.';

  @override
  String get peopleListsAddPeopleRetry => 'Thử lại';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trong $count danh sách',
      one: 'Trong 1 danh sách',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Xóa $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'Họ sẽ bị xóa khỏi danh sách này.';

  @override
  String get peopleListsRemove => 'Xóa';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'Đã xóa $name khỏi danh sách';
  }

  @override
  String get peopleListsUndo => 'Hoàn tác';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Hồ sơ của $name. Nhấn giữ để xóa.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Xem hồ sơ của $name';
  }

  @override
  String get shareMenuEditVideo => 'Chỉnh sửa video';

  @override
  String get shareMenuDeleteVideo => 'Xóa video';

  @override
  String shareMenuVideoCount(int count) {
    return '$count video';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'Video này sẽ bị xóa vĩnh viễn khỏi Divine. Nó vẫn có thể xuất hiện trên các ứng dụng Nostr bên thứ ba dùng relay khác.';

  @override
  String get shareMenuCancel => 'Hủy';

  @override
  String get shareMenuDelete => 'Xóa';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Chức năng xóa chưa sẵn sàng. Thử lại sau ít phút.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Bạn chỉ có thể xóa video của chính mình.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Hãy đăng nhập lại rồi thử xóa.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Không ký được yêu cầu xóa. Thử lại nhé.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Relay không chấp nhận yêu cầu xóa này. Thử lại sau ít phút.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Không kết nối được với relay. Kiểm tra kết nối của bạn rồi thử lại.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Đã xoá. Không phải relay nào cũng xác nhận, nên nó có thể vẫn hiện ở app khác.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Không xóa được video này. Thử lại nhé.';

  @override
  String get shareMenuUpdate => 'Cập nhật';

  @override
  String get shareMenuChangeCover => 'Đổi ảnh bìa';

  @override
  String get shareMenuVideoUpdated => 'Đã cập nhật video thành công';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lời mời cộng tác không gửi được.',
      one: '1 lời mời cộng tác không gửi được.',
    );
    return 'Đã cập nhật video, nhưng $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated => 'Đăng nhập lại rồi thử lại.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Video này không có nguồn phát được nên không thể chỉnh sửa.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Không ký được bản cập nhật. Thử lại nhé.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Relay không chấp nhận bản cập nhật. Thử lại sau giây lát.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Video này đã thay đổi trên thiết bị khác và giờ có quá nhiều thẻ hoặc cộng tác viên. Mở lại rồi xoá bớt nhé.';

  @override
  String get videoUpdateErrorGeneric =>
      'Không cập nhật được video này. Thử lại nhé.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Xóa video?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Đang xóa video…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Đã xóa video.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Đã xóa video. Có thể mất một lúc để video biến mất ở mọi nơi.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Đã xóa video. Một số bản sao có thể vẫn còn.';

  @override
  String get authSessionExpired =>
      'Phiên đăng nhập của bạn đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String get authAccountRestoreFailed =>
      'Chúng mình không thể mở khóa tài khoản đó trên thiết bị này. Đăng nhập lại.';

  @override
  String get authSignInFailed => 'Đăng nhập thất bại. Vui lòng thử lại.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Không hỗ trợ xác thực web ở chế độ bảo mật. Hãy dùng ứng dụng di động để quản lý khóa an toàn.';

  @override
  String get webAuthEnterBunkerUri => 'Vui lòng nhập URI bunker';

  @override
  String get webAuthConnectTitle => 'Kết nối với Divine';

  @override
  String get webAuthChooseMethod => 'Chọn phương thức xác thực Nostr bạn thích';

  @override
  String get webAuthBrowserExtension => 'Tiện ích trình duyệt';

  @override
  String get webAuthRecommended => 'KHUYÊN DÙNG';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Kết nối tới trình ký từ xa';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Dán từ khay nhớ tạm';

  @override
  String get webAuthConnectToBunker => 'Kết nối tới Bunker';

  @override
  String get webAuthNewToNostr => 'Mới dùng Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Cài tiện ích trình duyệt như Alby hoặc nos2x cho trải nghiệm dễ nhất, hoặc dùng nsec bunker để ký từ xa an toàn.';

  @override
  String get soundsTitle => 'Âm thanh';

  @override
  String get soundsSearchHint => 'Tìm âm thanh...';

  @override
  String get soundsSearchResults => 'Kết quả tìm kiếm';

  @override
  String get soundsNoSoundsFound => 'Không tìm thấy âm thanh nào';

  @override
  String get soundsNoSoundsFoundDescription => 'Thử từ khóa khác nhé';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tìm thấy $count âm thanh',
      zero: 'Không tìm thấy âm thanh nào',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Đã lưu vào Âm thanh';

  @override
  String get soundsAlreadySavedToLibrary => 'Đã có trong Âm thanh';

  @override
  String get soundsSavedEmptyTitle => 'Chưa có âm thanh đã lưu';

  @override
  String get soundsSavedEmptyDescription =>
      'Mở âm thanh của một video rồi chạm Lưu để giữ nó ở đây.';

  @override
  String get soundsAddSound => 'Thêm âm thanh';

  @override
  String get soundsAddSoundHint => 'Nhập tệp hoặc tự ghi âm';

  @override
  String get soundsAddSharePublicly => 'Chia sẻ công khai';

  @override
  String get soundsAddPromptDescription =>
      'Chọn một tệp âm thanh hoặc ghi âm. Giữ riêng tư trong Âm thanh của tôi, hoặc chia sẻ để mọi người trên Divine đều dùng được.';

  @override
  String get soundsRecordAction => 'Ghi âm';

  @override
  String get soundsRecordAgainAction => 'Ghi lại';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Bản ghi $dateTime';
  }

  @override
  String get soundsRecordPermissionBody => 'Cho phép truy cập micro để ghi âm.';

  @override
  String get soundsRecordFailed => 'Không ghi âm được. Thử lại nhé.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Đặt tiêu đề cho âm thanh để chia sẻ.';

  @override
  String get soundsShareCoverLabel => 'Ảnh bìa';

  @override
  String get soundsShareCoverDescription =>
      'Không bắt buộc. Mọi người thấy ảnh này cạnh âm thanh của bạn khi chọn âm thanh.';

  @override
  String get soundsShareCoverAdd => 'Thêm ảnh bìa';

  @override
  String get soundsShareCoverReplace => 'Thay ảnh';

  @override
  String get soundsShareCoverRemove => 'Gỡ ảnh bìa';

  @override
  String get soundsShareCoverSheetTitle => 'Ảnh bìa âm thanh';

  @override
  String get soundsImportUnsupportedFormat =>
      'Loại tệp đó không được hỗ trợ. Hãy thử MP3, M4A, AAC, WAV hoặc FLAC.';

  @override
  String get soundsImportUnreadable => 'Không đọc được tệp âm thanh đó.';

  @override
  String get soundsAddSilent =>
      'Âm thanh này không có tiếng gì để nghe, nên không thể thêm.';

  @override
  String get soundsImportAccountChanged =>
      'Bạn đã đổi tài khoản nên âm thanh này chưa được thêm.';

  @override
  String get soundsRemoveSavedSound => 'Xóa âm thanh';

  @override
  String get savedSoundSaveAction => 'Lưu';

  @override
  String get savedSoundPausePreviewAction => 'Tạm dừng nghe thử';

  @override
  String get savedSoundResumePreviewAction => 'Tiếp tục nghe thử';

  @override
  String get savedSoundDetailsSheetTitle => 'Chi tiết âm thanh';

  @override
  String get savedSoundRemoveConfirmTitle => 'Xóa âm thanh này?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Nó biến mất khỏi thư viện của bạn, nhưng bạn có thể lưu lại từ bất kỳ video nào dùng nó.';

  @override
  String get soundsRemovedFromLibrary => 'Đã xóa khỏi Âm thanh';

  @override
  String get soundsSaveFailed => 'Không lưu được âm thanh đó. Thử lại nhé.';

  @override
  String get soundsRemoveFailed => 'Không gỡ được âm thanh đó. Thử lại nhé.';

  @override
  String get soundSyncStatusFailed =>
      'Không đồng bộ được âm thanh của bạn. Chúng tôi sẽ thử lại.';

  @override
  String get soundSyncStatusLocked =>
      'Không thể mở khoá thư viện đã đồng bộ trên thiết bị này.';

  @override
  String get profileTitle => 'Hồ sơ';

  @override
  String get profileMoreOptions => 'Tùy chọn khác';

  @override
  String profileBlockedUser(String name) {
    return 'Đã chặn $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Đã bỏ chặn $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Đã bỏ theo dõi $name';
  }

  @override
  String get profileVideosLoadFailedTitle => 'Không tải được video của bạn';

  @override
  String get profileVideosLoadFailedOtherTitle => 'Không tải được video';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Kiểm tra kết nối của bạn rồi thử lại nhé.';

  @override
  String get profileVideosLoadFailedRetry => 'Thử lại';

  @override
  String get profileFeedLoadMoreError =>
      'Không tải thêm được video. Kéo để làm mới.';

  @override
  String get notificationsTabAll => 'Tất cả';

  @override
  String get notificationsTabLikes => 'Lượt thích';

  @override
  String get notificationsTabComments => 'Bình luận';

  @override
  String get notificationsTabFollows => 'Lượt theo dõi';

  @override
  String get notificationsTabReposts => 'Bài đăng lại';

  @override
  String get notificationsFailedToLoad => 'Không tải được thông báo';

  @override
  String get notificationsRetry => 'Thử lại';

  @override
  String get notificationsRefreshError =>
      'Không làm mới được — hiện những gì bạn đang có';

  @override
  String get notificationsUnreadPrefix => 'Thông báo chưa đọc';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thông báo chưa đọc',
      one: '1 thông báo chưa đọc',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Xem hồ sơ của $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Xem hồ sơ';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Ảnh thu nhỏ video của $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Ảnh thu nhỏ video';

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
  String get notificationsVideoUnavailable => 'Video không khả dụng';

  @override
  String get feedFailedToLoadVideos => 'Không tải được video';

  @override
  String get feedRetry => 'Thử lại';

  @override
  String get feedNoFollowedUsers =>
      'Chưa theo dõi ai.\nTheo dõi ai đó để xem video của họ ở đây.';

  @override
  String get feedModeForYou => 'Dành cho bạn';

  @override
  String get feedModeNew => 'Mới';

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
  String get feedModeFollowing => 'Đang theo dõi';

  @override
  String get feedModeClassics => 'Kinh điển';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Chế độ bảng tin: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Tác giả video: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Ảnh đại diện tác giả';

  @override
  String get userAvatarLabel => 'Ảnh đại diện';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Ảnh đại diện của $name';
  }

  @override
  String get feedFilteredTitle => 'Không còn video nào để hiển thị';

  @override
  String get feedHiddenCamera =>
      'Bạn chỉ xem được video mà chúng tôi đã xác minh là quay bằng camera. Chúng tôi chưa thể xác minh điều đó với những video này.';

  @override
  String get feedHiddenHost =>
      'Bạn chỉ xem được video do Divine lưu trữ. Những video này được lưu trữ ở nơi khác.';

  @override
  String get feedHiddenShape =>
      'Bạn chỉ xem được video vuông. Những video này có hình dạng khác.';

  @override
  String get feedHiddenLabels =>
      'Bộ lọc nội dung và an toàn đã ẩn video ở đây.';

  @override
  String get feedHiddenBlocked =>
      'Cài đặt chặn hoặc tắt tiếng đã ẩn video ở đây.';

  @override
  String get feedHiddenUnavailable =>
      'Những video này không còn khả dụng hoặc không phát được trên thiết bị này. Hãy thử bảng tin khác.';

  @override
  String get feedReviewSettings => 'Xem lại cài đặt';

  @override
  String get feedForYouEmpty =>
      'Bảng tin Dành cho bạn đang trống.\nKhám phá video và theo dõi nhà sáng tạo để định hình nó.';

  @override
  String get feedFollowingNothingNew =>
      'Không có gì mới từ người bạn theo dõi.\nTìm thêm nhà sáng tạo bạn thích và theo dõi họ nhé.';

  @override
  String get feedFollowingAllSeen =>
      'Bạn đã xem hết rồi.\nBạn đã xem tất cả video từ những người bạn theo dõi.';

  @override
  String get feedFollowingShowSeen => 'Xem lại';

  @override
  String get feedLatestEmpty => 'Chưa có video mới.\nQuay lại sau nhé.';

  @override
  String get feedClassicEmpty =>
      'Chưa có Vine kinh điển nào.\nQuay lại sau nhé.';

  @override
  String get feedExploreVideos => 'Khám phá video';

  @override
  String get feedLoadingMore => 'Đang tải thêm video…';

  @override
  String get feedRefreshed => 'Đã làm mới bảng tin';

  @override
  String get uploadUploadingVideo => 'Đang tải video lên';

  @override
  String get postPublishConfirmationTitle => 'Đã được đăng lên hồ sơ của bạn';

  @override
  String get postPublishConfirmationView => 'Xem';

  @override
  String get postPublishConfirmationShare => 'Chia sẻ';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Ảnh thu nhỏ của video bạn vừa đăng';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Gửi loop này lên $platforms luôn nhé?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Đăng một lần, xuất hiện cả trên $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Đang tự động lên $platforms.';
  }

  @override
  String get userSearchNoResults => 'Không tìm thấy người dùng nào';

  @override
  String get userPickerFilterByNameHint => 'Lọc theo tên...';

  @override
  String get userPickerSearchByNameHint => 'Tìm theo tên...';

  @override
  String get userPickerClearSearchSemantics => 'Xóa tìm kiếm';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name đã được thêm';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Chọn $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Xóa $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Hội của bạn đang ở ngoài kia';

  @override
  String get userPickerEmptyFollowListBody =>
      'Theo dõi những người hợp gu với bạn. Khi họ theo dõi lại, bạn có thể cộng tác.';

  @override
  String get userPickerGoBack => 'Quay lại';

  @override
  String get userPickerTypeNameToSearch => 'Gõ tên để tìm kiếm';

  @override
  String get userPickerUnavailable =>
      'Tìm kiếm người dùng hiện không khả dụng. Vui lòng thử lại sau.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Tìm kiếm thất bại. Vui lòng thử lại.';

  @override
  String get forgotPasswordTitle => 'Đặt lại mật khẩu';

  @override
  String get forgotPasswordDescription =>
      'Nhập địa chỉ email của bạn và bọn mình sẽ gửi liên kết để đặt lại mật khẩu.';

  @override
  String get forgotPasswordEmailLabel => 'Địa chỉ email';

  @override
  String get forgotPasswordCancel => 'Hủy';

  @override
  String get forgotPasswordSendLink => 'Gửi liên kết đặt lại qua email';

  @override
  String get ageVerificationContentWarning => 'Cảnh báo nội dung';

  @override
  String get ageVerificationTitle => 'Xác minh độ tuổi';

  @override
  String get ageVerificationAdultDescription =>
      'Nội dung này đã bị gắn cờ là có thể chứa tài liệu người lớn. Bạn phải đủ 18 tuổi để xem.';

  @override
  String get ageVerificationCreationDescription =>
      'Để dùng camera và tạo nội dung, bạn phải đủ 16 tuổi.';

  @override
  String get ageVerificationAdultQuestion => 'Bạn đã đủ 18 tuổi chưa?';

  @override
  String get ageVerificationCreationQuestion => 'Bạn đã đủ 16 tuổi chưa?';

  @override
  String get ageVerificationNo => 'Chưa';

  @override
  String get ageVerificationYes => 'Rồi';

  @override
  String get navHome => 'Trang chủ';

  @override
  String get navExplore => 'Khám phá';

  @override
  String get navInbox => 'Hộp thư';

  @override
  String get navProfile => 'Hồ sơ';

  @override
  String get navProfileLongPressHint => 'Báo lỗi';

  @override
  String get navMyProfile => 'Hồ sơ của tôi';

  @override
  String get navNotifications => 'Thông báo';

  @override
  String get navOpenCamera => 'Mở camera';

  @override
  String get navExploreClassics => 'Kinh điển';

  @override
  String get navExploreTrending => 'Thịnh hành';

  @override
  String get navExploreForYou => 'Dành cho bạn';

  @override
  String get navExploreLists => 'Danh sách';

  @override
  String get routeErrorTitle => 'Lỗi';

  @override
  String get routeInvalidHashtag => 'Hashtag không hợp lệ';

  @override
  String get routeInvalidConversationId => 'ID cuộc trò chuyện không hợp lệ';

  @override
  String get routeInvalidRequestId => 'ID yêu cầu không hợp lệ';

  @override
  String get routeInvalidListId => 'ID danh sách không hợp lệ';

  @override
  String get routeInvalidUserId => 'ID người dùng không hợp lệ';

  @override
  String get routeInvalidVideoId => 'ID video không hợp lệ';

  @override
  String get routeInvalidSoundId => 'ID âm thanh không hợp lệ';

  @override
  String get routeInvalidQuestion => 'Liên kết câu hỏi không hợp lệ';

  @override
  String get routeInvalidCategory => 'Danh mục không hợp lệ';

  @override
  String get routeNoVideosToDisplay => 'Không có video nào để hiển thị';

  @override
  String get routeGoHome => 'Về trang chủ';

  @override
  String get routeInvalidProfileId => 'ID hồ sơ không hợp lệ';

  @override
  String get routeUnknownPath => 'Trang đó không có trong ứng dụng.';

  @override
  String get routeDefaultListName => 'Danh sách';

  @override
  String get supportTitle => 'Trung tâm hỗ trợ';

  @override
  String get supportContactSupport => 'Liên hệ hỗ trợ';

  @override
  String get supportAppealEmailSubject => 'Kháng nghị về tài khoản';

  @override
  String get supportAppealEmailBody =>
      'Vui lòng xem xét lại quyết định về tài khoản của tôi.\n\nTên người dùng của tôi (không bắt buộc)\n\nChuyện đã xảy ra';

  @override
  String get supportContactSupportSubtitle =>
      'Bắt đầu cuộc trò chuyện hoặc xem tin nhắn cũ';

  @override
  String get supportReportBug => 'Báo lỗi';

  @override
  String get supportReportBugSubtitle => 'Sự cố kỹ thuật của ứng dụng';

  @override
  String get supportRequestFeature => 'Yêu cầu tính năng';

  @override
  String get supportRequestFeatureSubtitle =>
      'Đề xuất cải tiến hoặc tính năng mới';

  @override
  String get supportSaveLogs => 'Lưu nhật ký';

  @override
  String get supportSaveLogsSubtitle => 'Xuất nhật ký ra tệp để gửi thủ công';

  @override
  String get supportClearLogs => 'Xóa nhật ký';

  @override
  String get supportClearLogsSubtitle => 'Xóa nhật ký đã ghi và bắt đầu lại';

  @override
  String get supportClearLogsConfirmTitle => 'Xóa nhật ký đã ghi?';

  @override
  String get supportClearLogsConfirmButton => 'Xóa';

  @override
  String get supportLogsCleared => 'Đã xóa nhật ký';

  @override
  String get supportFaq => 'Câu hỏi thường gặp';

  @override
  String get supportFaqSubtitle => 'Câu hỏi & câu trả lời phổ biến';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Giúp phụ huynh và thanh thiếu niên xây dựng thói quen lành mạnh trực tuyến';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Cách chúng tôi xử lý tài khoản theo độ tuổi';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Tìm hiểu về xác minh và tính xác thực';

  @override
  String get supportLoginRequired => 'Đăng nhập để liên hệ hỗ trợ';

  @override
  String get supportExportingLogs => 'Đang xuất nhật ký...';

  @override
  String get supportExportLogsFailed => 'Không xuất được nhật ký';

  @override
  String get supportNoLogsToExport =>
      'Chưa có nhật ký — nhật ký bắt đầu lại mỗi lần mở ứng dụng. Lặp lại thao tác gây ra sự cố rồi quay lại mà không khởi động lại ứng dụng.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Đã chuyển nhật ký sang ứng dụng. Kiểm tra ứng dụng bạn đã chia sẻ nhật ký đến.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Đã lưu nhật ký vào $path';
  }

  @override
  String get supportRevealLogsAction => 'Hiện trong thư mục';

  @override
  String get supportCouldNotOpenMessages => 'Không mở được tin nhắn hỗ trợ';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Không mở được $pageName';
  }

  @override
  String get reportWhyReporting => 'Tại sao bạn báo cáo nội dung này?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine sẽ xử lý báo cáo nội dung trong vòng 24 giờ bằng cách gỡ nội dung và loại người dùng đăng nội dung vi phạm.';

  @override
  String get reportPrivateNotice =>
      'Báo cáo này được gửi riêng tư đến đội kiểm duyệt của Divine. Báo cáo không được đăng công khai.';

  @override
  String get reportIncludeMessageTitle => 'Gửi kèm tin nhắn này';

  @override
  String get reportIncludeMessageDescription =>
      'Đội kiểm duyệt của Divine sẽ xem tin nhắn này. Tin nhắn vẫn được giữ riêng tư và không được đăng công khai.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Tin nhắn này quá dài để gửi kèm. Bỏ chọn “$optionTitle” rồi thử lại.';
  }

  @override
  String get reportDetailsTooLong =>
      'Phần chi tiết của bạn quá dài để gửi. Rút ngắn rồi thử lại.';

  @override
  String get reportBlockUser => 'Chặn người dùng này';

  @override
  String get reportCancel => 'Hủy';

  @override
  String get reportSubmit => 'Báo cáo';

  @override
  String get reportSelectReason => 'Vui lòng chọn lý do báo cáo nội dung này';

  @override
  String get reportOtherRequiresDetails =>
      'Vui lòng mô tả vấn đề khi chọn Khác';

  @override
  String get reportDetailsRequired => 'Vui lòng mô tả vấn đề';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Chỉ văn bản — không thể đính kèm ảnh hoặc GIF ở đây.';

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
  String get reportReasonSpam => 'Spam hoặc nội dung không mong muốn';

  @override
  String get reportReasonSpamSubtitle =>
      'Nội dung không mong muốn hoặc lặp lại';

  @override
  String get reportReasonImpersonation => 'Mạo danh';

  @override
  String get reportReasonImpersonationSubtitle => 'Giả vờ là người khác';

  @override
  String get reportReasonHarassment => 'Quấy rối, bắt nạt hoặc đe dọa';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Trả lời hoặc nhắc đến có hại và không mong muốn';

  @override
  String get reportReasonViolence => 'Nội dung bạo lực hoặc cực đoan';

  @override
  String get reportReasonViolenceSubtitle =>
      'Nội dung bạo lực, cực đoan hoặc có hại';

  @override
  String get reportReasonSexualContent => 'Nội dung tình dục hoặc người lớn';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Khỏa thân, khiêu dâm hoặc nội dung lộ liễu';

  @override
  String get reportReasonCopyright => 'Vi phạm bản quyền';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Sử dụng tài sản trí tuệ trái phép';

  @override
  String get reportReasonFalseInfo => 'Thông tin sai lệch';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Tuyên bố gây hiểu lầm hoặc sai sự thật';

  @override
  String get reportReasonChildSafety => 'Vi phạm an toàn trẻ em';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Lo ngại chung về an toàn của trẻ vị thành niên';

  @override
  String get reportReasonCsam => 'Xâm hại tình dục trẻ em';

  @override
  String get reportReasonCsamSubtitle =>
      'Nội dung mô tả hành vi xâm hại tình dục trẻ vị thành niên';

  @override
  String get reportReasonUnderageUser => 'Người dùng có vẻ dưới 16 tuổi';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Chủ tài khoản có vẻ chưa đủ tuổi';

  @override
  String get reportReasonAiGenerated => 'Nội dung do AI tạo ra';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Nghi ngờ nội dung do AI tạo ra';

  @override
  String get reportReasonOther => 'Vi phạm chính sách khác';

  @override
  String get reportReasonOtherSubtitle =>
      'Các vi phạm không có trong danh sách trên';

  @override
  String get reportFailed => 'Không báo cáo được nội dung. Vui lòng thử lại.';

  @override
  String get reportReceivedTitle => 'Đã lưu báo cáo';

  @override
  String get reportReceivedThankYou => 'Cảm ơn bạn đã giúp giữ Divine an toàn.';

  @override
  String get reportReceivedReviewNotice =>
      'Chúng tôi sẽ tự động gửi khi bạn có kết nối mạng. Đội ngũ của bọn mình sẽ xem xét báo cáo của bạn và có hành động phù hợp. Bạn có thể nhận được cập nhật qua tin nhắn trực tiếp.';

  @override
  String get reportContactModeration => 'Nhắn tin cho đội kiểm duyệt';

  @override
  String get reportLearnMoreAt => 'Tìm hiểu thêm tại';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Đóng';

  @override
  String listVideoCount(int count) {
    return '$count video';
  }

  @override
  String listByAuthor(String name) {
    return 'bởi $name';
  }

  @override
  String get listDone => 'Xong';

  @override
  String get listErrorLoading => 'Lỗi khi tải danh sách';

  @override
  String get listCreateNewList => 'Tạo danh sách mới';

  @override
  String get listTypeSheetTitle => 'Danh sách mới';

  @override
  String get listTypeVideoList => 'Danh sách video';

  @override
  String get listTypePeopleList => 'Danh sách người';

  @override
  String get listNewPeopleList => 'Danh sách người mới';

  @override
  String get listNameLabel => 'Tên danh sách';

  @override
  String get listDescriptionLabel => 'Mô tả (không bắt buộc)';

  @override
  String get listPrivateListSubtitle =>
      'Video vẫn riêng tư. Tên, mô tả, thẻ và ảnh bìa vẫn hiển thị.';

  @override
  String get listVisibilityPublic => 'Công khai';

  @override
  String get listVisibilityPrivate => 'Riêng tư';

  @override
  String get profileListsEmpty =>
      'Chưa có danh sách nào. Tạo một cái cho những loop bạn muốn để chung.';

  @override
  String get seriesCoverLabel => 'Ảnh bìa';

  @override
  String get seriesCoverPickerTitle => 'Chọn ảnh bìa';

  @override
  String get seriesEditInfoAction => 'Sửa thông tin loạt video';

  @override
  String get seriesNameLabel => 'Tên loạt video';

  @override
  String get seriesMakePublicSubtitle => 'Cho người khác xem loạt video này';

  @override
  String get seriesSaveVideoAction => 'Lưu thành một video';

  @override
  String get seriesSaveVideoBody =>
      'Tất cả các tập của bạn nối tiếp nhau, trong một video.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Hiện chỉ có $available/$total tập khả dụng. Các tập còn lại sẽ không có trong video.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Đang tải các tập xuống: $done/$total';
  }

  @override
  String get seriesSaveVideoJoining => 'Đang ghép các tập của bạn';

  @override
  String get seriesSaveVideoKeepOpen => 'Hãy để Divine mở cho đến khi xong.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Không thể tải xuống tất cả các tập. Hãy kiểm tra kết nối rồi thử lại.';

  @override
  String get seriesSaveVideoFailed =>
      'Không thể lưu loạt video của bạn thành một video. Hãy thử lại.';

  @override
  String get seriesEditVideoAction => 'Chỉnh sửa trước khi lưu';

  @override
  String get seriesEditVideoPreparing => 'Đang chuẩn bị các tập của bạn';

  @override
  String get seriesEditVideoFailed =>
      'Không thể mở loạt video của bạn trong trình chỉnh sửa. Hãy thử lại.';

  @override
  String get seriesDeleteAction => 'Xóa loạt video';

  @override
  String get seriesDeleteConfirmTitle => 'Xóa loạt video?';

  @override
  String get seriesDeleteConfirmBody =>
      'Thao tác này xóa loạt video khỏi các relay. Video trong loạt sẽ không bị xóa.';

  @override
  String get seriesDeleteFailed => 'Không xóa được loạt video';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Khi bạn lưu, ảnh bìa bạn đã chọn sẽ bị gỡ. Chỉ bạn mới xem được danh sách tập. Tên, mô tả và thẻ vẫn hiển thị.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Khi bạn lưu, ảnh bìa bạn đã chọn sẽ bị gỡ. Danh sách tập sẽ được mã hóa để chỉ bạn mới xem được. Tên, mô tả và thẻ vẫn hiển thị, và những bản đã chia sẻ trước đó vẫn có thể còn.';

  @override
  String get seriesEditTitle => 'Sửa loạt video';

  @override
  String get listEditTitle => 'Sửa danh sách';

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
  String get listShareButton => 'Chia sẻ';

  @override
  String get listManageButton => 'Quản lý';

  @override
  String get peopleListsManagePeopleButton => 'Quản lý người';

  @override
  String get listShareFailed =>
      'Không chia sẻ được danh sách này. Thử lại nhé.';

  @override
  String get listSave => 'Lưu';

  @override
  String get listContinue => 'Tiếp tục';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Không cập nhật được danh sách này. Thử lại nhé.';

  @override
  String get listMakePrivateTitle => 'Chuyển danh sách này thành riêng tư?';

  @override
  String get listMakePrivateWarning =>
      'Video sẽ được mã hóa nên chỉ mình bạn xem được. Tên, mô tả, thẻ và ảnh bìa vẫn hiển thị, và những bản đã chia sẻ trước đó vẫn có thể còn.';

  @override
  String get listMakePublicTitle => 'Chuyển danh sách này thành công khai?';

  @override
  String get listMakePublicWarning =>
      'Bất kỳ ai có liên kết đều xem được danh sách này và các video trong đó.';

  @override
  String listShareSubject(String name) {
    return '$name trên Divine';
  }

  @override
  String get listCreate => 'Tạo';

  @override
  String get listCreateFailed => 'Không tạo được danh sách';

  @override
  String get keyManagementTitle => 'Khóa Nostr';

  @override
  String get keyManagementWhatAreKeys => 'Khóa Nostr là gì?';

  @override
  String get keyManagementExplanation =>
      'Danh tính Nostr của bạn là một cặp khóa mã hóa:\n\n• Khóa công khai (npub) giống tên người dùng của bạn - chia sẻ thoải mái\n• Khóa riêng tư (nsec) giống mật khẩu của bạn - hãy giữ kín!\n\nnsec của bạn cho phép truy cập tài khoản trên bất kỳ ứng dụng Nostr nào.';

  @override
  String get keyManagementImportTitle => 'Nhập khóa hiện có';

  @override
  String get keyManagementImportSubtitle =>
      'Đã có tài khoản Nostr? Dán khóa riêng tư (nsec) của bạn để truy cập tại đây.';

  @override
  String get keyManagementImportButton => 'Nhập khóa';

  @override
  String get keyManagementImportWarning =>
      'Việc này sẽ thay thế khóa hiện tại của bạn!';

  @override
  String get keyManagementBackupTitle => 'Sao lưu khóa của bạn';

  @override
  String get keyManagementBackupSubtitle =>
      'Lưu khóa riêng tư (nsec) để dùng tài khoản của bạn trong các ứng dụng Nostr khác.';

  @override
  String get keyManagementCopyNsec => 'Sao chép khóa riêng tư của tôi (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Đừng bao giờ chia sẻ nsec của bạn với bất kỳ ai!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Khóa của bạn nằm trên dịch vụ đăng nhập của Divine, không phải trên thiết bị này. Xác nhận bằng mật khẩu của bạn, rồi bọn mình sẽ lấy khóa về cho bạn.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Khóa của bạn do dịch vụ đăng nhập của Divine giữ. Nhập mật khẩu tài khoản và bọn mình sẽ lấy khóa về.';

  @override
  String get keyManagementKeycastCopyKey => 'Sao chép khóa';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Thiết bị của bạn đã chặn thao tác sao chép, nên khóa của bạn chưa vào được khay nhớ tạm.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'Mật khẩu đó không khớp. Thử lại nhé.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Thử sai quá nhiều lần. Đóng lại rồi bắt đầu lại nhé.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Quá nhiều yêu cầu lấy khóa. Chờ vài phút rồi thử lại.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Phiên đăng nhập của bạn đã hết hạn. Đăng nhập lại để sao chép khóa.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Hãy xác minh địa chỉ email của bạn trước khi sao chép khóa.';

  @override
  String get keyManagementKeycastDenied =>
      'Khóa của tài khoản này do Divine quản lý, nên không sao chép được ở đây.';

  @override
  String get keyManagementKeycastNoKey =>
      'Không có khóa nào được lưu cho tài khoản này.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Không kết nối được với dịch vụ đăng nhập. Vui lòng thử lại.';

  @override
  String get keyManagementRestrictedTitle => 'Khóa của bạn do Divine quản lý';

  @override
  String get keyManagementRestrictedBody =>
      'Để giữ an toàn cho tài khoản của bạn, sao lưu khóa và nhập khóa khác không khả dụng ở đây.';

  @override
  String get keyManagementPasteKey => 'Vui lòng dán khóa riêng tư của bạn';

  @override
  String get keyManagementInvalidFormat =>
      'Định dạng khóa không hợp lệ. Phải bắt đầu bằng \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Nhập khóa này?';

  @override
  String get keyManagementConfirmImportBody =>
      'Việc này sẽ thay thế danh tính hiện tại của bạn bằng danh tính được nhập.\n\nKhóa hiện tại của bạn sẽ mất trừ khi bạn đã sao lưu trước.';

  @override
  String get keyManagementImportConfirm => 'Nhập';

  @override
  String get keyManagementImportSuccess => 'Đã nhập khóa thành công!';

  @override
  String get keyManagementImportFailed =>
      'Không nhập được khóa. Vui lòng thử lại.';

  @override
  String get keyManagementExportSuccess =>
      'Đã sao chép khóa riêng tư vào khay nhớ tạm!\n\nHãy cất nó ở nơi an toàn.';

  @override
  String get keyManagementExportFailed =>
      'Không xuất được khóa. Vui lòng thử lại.';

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
  String get keyManagementYourPublicKeyLabel => 'Khóa công khai của bạn (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Sao chép khóa công khai';

  @override
  String get keyManagementPublicKeyCopied => 'Đã sao chép khóa công khai';

  @override
  String get saveOriginalSavedToCameraRoll => 'Đã lưu vào thư viện ảnh';

  @override
  String get saveOriginalShare => 'Chia sẻ';

  @override
  String get saveOriginalDone => 'Xong';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Cần quyền truy cập Ảnh';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Để lưu video, hãy cho phép truy cập Ảnh trong Cài đặt.';

  @override
  String get saveOriginalOpenSettings => 'Mở Cài đặt';

  @override
  String get saveOriginalNotNow => 'Để sau';

  @override
  String get saveOriginalDownloadFailed => 'Tải xuống thất bại';

  @override
  String get saveOriginalDismiss => 'Bỏ qua';

  @override
  String get saveOriginalDownloadingVideo => 'Đang tải video xuống';

  @override
  String get saveOriginalSavingToCameraRoll => 'Đang lưu vào thư viện ảnh';

  @override
  String get saveOriginalFetchingVideo => 'Đang lấy video từ mạng...';

  @override
  String get saveOriginalSavingVideo =>
      'Đang lưu video gốc vào thư viện ảnh của bạn...';

  @override
  String get soundTitle => 'Âm thanh';

  @override
  String get soundOriginalSound => 'Âm thanh gốc';

  @override
  String get soundSourceVideo => 'Video nguồn';

  @override
  String get soundNoVideosYet => 'Chưa có video nào';

  @override
  String get soundBeFirstToUse => 'Hãy là người đầu tiên dùng âm thanh này!';

  @override
  String get soundFailedToLoadVideos => 'Không tải được video';

  @override
  String get soundRetry => 'Thử lại';

  @override
  String get soundVideosUnavailable => 'Video không khả dụng';

  @override
  String get soundCouldNotLoadDetails => 'Không tải được chi tiết video';

  @override
  String get soundPreview => 'Nghe thử';

  @override
  String get soundStop => 'Dừng';

  @override
  String get soundUseSound => 'Dùng âm thanh';

  @override
  String get soundNoVideoCount => 'Chưa có video nào';

  @override
  String get soundOneVideo => '1 video';

  @override
  String soundVideoCount(int count) {
    return '$count video';
  }

  @override
  String get soundUnableToPreview => 'Không nghe thử được - không có audio';

  @override
  String get soundPreviewFailed =>
      'Không phát được bản nghe thử. Vui lòng thử lại.';

  @override
  String get soundViewSource => 'Xem nguồn';

  @override
  String get soundCreditEdited => 'đã chỉnh sửa';

  @override
  String get soundCloseTooltip => 'Đóng';

  @override
  String get legalTitle => 'Pháp lý';

  @override
  String get legalTermsOfService => 'Điều khoản dịch vụ';

  @override
  String get legalTermsOfServiceSubtitle => 'Điều khoản và điều kiện sử dụng';

  @override
  String get legalPrivacyPolicy => 'Chính sách quyền riêng tư';

  @override
  String get legalPrivacyPolicySubtitle =>
      'Cách bọn mình xử lý dữ liệu của bạn';

  @override
  String get legalSafetyStandards => 'Tiêu chuẩn an toàn';

  @override
  String get legalSafetyStandardsSubtitle => 'Hướng dẫn cộng đồng và an toàn';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Chính sách bản quyền và gỡ nội dung';

  @override
  String get legalOpenSourceLicenses => 'Giấy phép mã nguồn mở';

  @override
  String get legalOpenSourceLicensesSubtitle => 'Ghi nhận gói bên thứ ba';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Không mở được $pageName';
  }

  @override
  String get categoryAction => 'Hành động';

  @override
  String get categoryAdventure => 'Phiêu lưu';

  @override
  String get categoryAnimals => 'Động vật';

  @override
  String get categoryAnimation => 'Hoạt hình';

  @override
  String get categoryArchitecture => 'Kiến trúc';

  @override
  String get categoryArt => 'Nghệ thuật';

  @override
  String get categoryAutomotive => 'Ô tô';

  @override
  String get categoryAwardShow => 'Lễ trao giải';

  @override
  String get categoryAwards => 'Giải thưởng';

  @override
  String get categoryBaseball => 'Bóng chày';

  @override
  String get categoryBasketball => 'Bóng rổ';

  @override
  String get categoryBeauty => 'Làm đẹp';

  @override
  String get categoryBeverage => 'Đồ uống';

  @override
  String get categoryCars => 'Xe hơi';

  @override
  String get categoryCelebration => 'Ăn mừng';

  @override
  String get categoryCelebrities => 'Người nổi tiếng';

  @override
  String get categoryCelebrity => 'Người nổi tiếng';

  @override
  String get categoryCityscape => 'Cảnh đô thị';

  @override
  String get categoryComedy => 'Hài';

  @override
  String get categoryConcert => 'Hòa nhạc';

  @override
  String get categoryCooking => 'Nấu ăn';

  @override
  String get categoryCostume => 'Trang phục';

  @override
  String get categoryCrafts => 'Thủ công';

  @override
  String get categoryCrime => 'Tội phạm';

  @override
  String get categoryCulture => 'Văn hóa';

  @override
  String get categoryDance => 'Khiêu vũ';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'Chính kịch';

  @override
  String get categoryEducation => 'Giáo dục';

  @override
  String get categoryEmotional => 'Cảm xúc';

  @override
  String get categoryEmotions => 'Cảm xúc';

  @override
  String get categoryEntertainment => 'Giải trí';

  @override
  String get categoryEvent => 'Sự kiện';

  @override
  String get categoryFamily => 'Gia đình';

  @override
  String get categoryFans => 'Người hâm mộ';

  @override
  String get categoryFantasy => 'Giả tưởng';

  @override
  String get categoryFashion => 'Thời trang';

  @override
  String get categoryFestival => 'Lễ hội';

  @override
  String get categoryFilm => 'Điện ảnh';

  @override
  String get categoryFitness => 'Thể hình';

  @override
  String get categoryFood => 'Ẩm thực';

  @override
  String get categoryFootball => 'Bóng đá';

  @override
  String get categoryFurniture => 'Nội thất';

  @override
  String get categoryGaming => 'Game';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Chải chuốt';

  @override
  String get categoryGuitar => 'Guitar';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Sức khỏe';

  @override
  String get categoryHockey => 'Khúc côn cầu';

  @override
  String get categoryHoliday => 'Ngày lễ';

  @override
  String get categoryHome => 'Nhà cửa';

  @override
  String get categoryHomeImprovement => 'Cải tạo nhà';

  @override
  String get categoryHorror => 'Kinh dị';

  @override
  String get categoryHospital => 'Bệnh viện';

  @override
  String get categoryHumor => 'Hài hước';

  @override
  String get categoryInteriorDesign => 'Thiết kế nội thất';

  @override
  String get categoryInterview => 'Phỏng vấn';

  @override
  String get categoryKids => 'Trẻ em';

  @override
  String get categoryLifestyle => 'Lối sống';

  @override
  String get categoryMagic => 'Ảo thuật';

  @override
  String get categoryMakeup => 'Trang điểm';

  @override
  String get categoryMedical => 'Y khoa';

  @override
  String get categoryMusic => 'Âm nhạc';

  @override
  String get categoryMystery => 'Bí ẩn';

  @override
  String get categoryNature => 'Thiên nhiên';

  @override
  String get categoryNews => 'Tin tức';

  @override
  String get categoryOutdoor => 'Ngoài trời';

  @override
  String get categoryParty => 'Tiệc tùng';

  @override
  String get categoryPeople => 'Con người';

  @override
  String get categoryPerformance => 'Biểu diễn';

  @override
  String get categoryPets => 'Thú cưng';

  @override
  String get categoryPolitics => 'Chính trị';

  @override
  String get categoryPrank => 'Trò chơi khăm';

  @override
  String get categoryPranks => 'Trò chơi khăm';

  @override
  String get categoryRealityShow => 'Truyền hình thực tế';

  @override
  String get categoryRelationship => 'Mối quan hệ';

  @override
  String get categoryRelationships => 'Mối quan hệ';

  @override
  String get categoryRomance => 'Lãng mạn';

  @override
  String get categorySchool => 'Trường học';

  @override
  String get categoryScienceFiction => 'Khoa học viễn tưởng';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Mua sắm';

  @override
  String get categorySkateboarding => 'Trượt ván';

  @override
  String get categorySkincare => 'Chăm sóc da';

  @override
  String get categorySoccer => 'Bóng đá';

  @override
  String get categorySocialGathering => 'Tụ họp';

  @override
  String get categorySocialMedia => 'Mạng xã hội';

  @override
  String get categorySports => 'Thể thao';

  @override
  String get categoryTalkShow => 'Talk show';

  @override
  String get categoryTech => 'Công nghệ';

  @override
  String get categoryTechnology => 'Công nghệ';

  @override
  String get categoryTelevision => 'Truyền hình';

  @override
  String get categoryToys => 'Đồ chơi';

  @override
  String get categoryTransportation => 'Giao thông';

  @override
  String get categoryTravel => 'Du lịch';

  @override
  String get categoryUrban => 'Đô thị';

  @override
  String get categoryViolence => 'Bạo lực';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogging';

  @override
  String get categoryWrestling => 'Đấu vật';

  @override
  String get profileSetupUploadStaged => 'Đã tải lên — chạm Lưu để áp dụng';

  @override
  String inboxBlockedUser(String displayName) {
    return 'Đã chặn $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'Đã bỏ chặn $displayName';
  }

  @override
  String get inboxRemovedConversation => 'Đã xóa cuộc trò chuyện';

  @override
  String get inboxRestorePausedTitle =>
      'Một số cuộc trò chuyện chưa khôi phục xong';

  @override
  String get conversationRestorePausedTitle =>
      'Cuộc trò chuyện này chưa khôi phục xong';

  @override
  String get inboxRestoreRetryAction => 'Thử lại';

  @override
  String get inboxRestoringMessages => 'Đang khôi phục tin nhắn của bạn…';

  @override
  String get inboxEmptyTitle => 'Chưa có tin nhắn nào';

  @override
  String get inboxEmptySubtitle => 'Nút + kia không cắn đâu.';

  @override
  String get inboxLoadErrorTitle => 'Tin nhắn không tải được';

  @override
  String get inboxLoadErrorSubtitle => 'Kiểm tra kết nối rồi thử lại nhé.';

  @override
  String get inboxFilterAll => 'Tất cả';

  @override
  String get inboxFilterUnread => 'Chưa đọc';

  @override
  String get dmBlockedThreadTitle => 'Bạn đã chặn tài khoản này';

  @override
  String get dmBlockedThreadBody =>
      'Tin nhắn vẫn ở đây để bạn có thể đọc hoặc chụp màn hình. Bỏ chặn để trả lời.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Bạn đã chặn $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bạn đã chặn $count người ở đây',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Tin nhắn vẫn ở đây để bạn có thể đọc hoặc chụp màn hình. Bỏ chặn từ hồ sơ của họ để trả lời.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tin nhắn của họ được ẩn ở đây. Họ vẫn có thể xem những gì bạn gửi.',
      one: 'Tin nhắn của người này được ẩn ở đây. Người này vẫn có thể xem những gì bạn gửi.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cuộc trò chuyện mới không có họ',
      one: 'Trò chuyện mới không có người này',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Tin nhắn đã ẩn';

  @override
  String get dmHiddenMessageShowAction => 'Hiện';

  @override
  String get dmUnresolvedThreadTitle => 'Không tải được cuộc trò chuyện này';

  @override
  String get dmUnresolvedThreadBody =>
      'Hãy quay lại và mở lại nó. Bạn có thể trả lời khi tải xong.';

  @override
  String get inboxFilterBlocked => 'Đã chặn';

  @override
  String get inboxBlockedEmptyTitle => 'Không có cuộc trò chuyện bị chặn';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Các tài khoản bạn chặn sẽ xuất hiện ở đây.';

  @override
  String get inboxBlockedNoMessages => 'Không có tin nhắn';

  @override
  String get inboxUnreadEmptyTitle => 'Bạn đã đọc hết rồi';

  @override
  String get inboxUnreadEmptySubtitle => 'Hiện không có tin nhắn chưa đọc.';

  @override
  String get inboxSearchHint => 'Tìm tin nhắn';

  @override
  String get inboxSupportRowTitle => 'Kiểm duyệt Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Lỗi, kiểm duyệt, chuyện tài khoản — bọn mình đang lắng nghe.';

  @override
  String get inboxSearchEmptyTitle => 'Không có kết quả';

  @override
  String get inboxSearchEmptySubtitle => 'Thử một tên hoặc từ khác nhé.';

  @override
  String inboxActionReport(String displayName) {
    return 'Báo cáo $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Chặn $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Bỏ chặn $displayName';
  }

  @override
  String get inboxActionRemove => 'Xóa cuộc trò chuyện';

  @override
  String get inboxRemoveConfirmTitle => 'Xóa cuộc trò chuyện?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'Thao tác này xóa cuộc trò chuyện của bạn với $displayName khỏi hộp thư đến. Nếu họ nhắn tin cho bạn lần nữa, một cuộc trò chuyện mới sẽ bắt đầu.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Xóa';

  @override
  String get inboxCollabInviteCardTitle => 'Lời mời cộng tác';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Video chưa đặt tên';

  @override
  String get clickableTextViewVideoLink => 'Xem video';

  @override
  String get messageExternalLinkDialogTitle => 'Mở liên kết ngoài?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Liên kết này dẫn tới một trang bên ngoài và có thể không an toàn:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Mở';

  @override
  String get inboxCollabInviteCoPostButton => 'Đăng chung';

  @override
  String get inboxCollabInviteNotMineButton => 'Không phải của tôi';

  @override
  String get inboxCollabInvitePreviewTitle => 'Lời mời đăng chung';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Lời mời đăng chung từ $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Đăng chung sẽ thêm video này vào dòng thời gian của bạn như một video cộng tác.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Đã chấp nhận';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Đã bỏ qua';

  @override
  String get inboxCollabInviteAcceptError =>
      'Không chấp nhận được. Thử lại nhé.';

  @override
  String get inboxCollabInviteSentStatus => 'Đã gửi lời mời';

  @override
  String get inboxSharedVideoPreview => 'Đã chia sẻ một video';

  @override
  String get inboxFileMessageFile => 'Tệp';

  @override
  String get inboxFileMessagePhoto => 'Ảnh';

  @override
  String get inboxFileMessageUnopenable => 'Divine chưa thể mở mục này.';

  @override
  String get inboxFilePreviewFile => 'Đã gửi một tệp';

  @override
  String get inboxFilePreviewPhoto => 'Đã gửi một ảnh';

  @override
  String get inboxFilePreviewVideo => 'Đã gửi một video';

  @override
  String get inboxFilePreviewAudio => 'Đã gửi một tin nhắn âm thanh';

  @override
  String get inboxVoiceMessageLabel => 'Tin nhắn thoại';

  @override
  String get inboxVoiceMessagePlay => 'Phát tin nhắn thoại';

  @override
  String get inboxVoiceMessagePause => 'Tạm dừng tin nhắn thoại';

  @override
  String get inboxVoiceMessageLoading => 'Đang tải tin nhắn thoại';

  @override
  String get inboxVoiceMessagePosition => 'Vị trí trong tin nhắn thoại';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position trên $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Không tải được tin nhắn thoại này. Nhấn phát để thử lại.';

  @override
  String get inboxVoiceMessageGone => 'Tin nhắn thoại này không còn khả dụng.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Không thể phát tin nhắn thoại này ở đây.';

  @override
  String get inboxConversationCollabInvitePreview => 'Lời mời cộng tác';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Bạn được mời cộng tác vào $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Bạn được mời cộng tác vào một video: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lời mời cộng tác không gửi được.',
      one: '1 lời mời cộng tác không gửi được.',
    );
    return 'Đã đăng video, nhưng $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Không xác định được cuộc trò chuyện này với ai. Hãy mở lại từ hộp thư đến.';

  @override
  String get dmSendBlockedMessage =>
      'Bạn chỉ có thể nhắn tin cho các tài khoản Divine chính thức';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Không ai đọc cuộc trò chuyện này. Hãy nhắn cho Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage => 'Không xóa được với mọi người.';

  @override
  String get dmDeleteRefusedDetails =>
      'Một số người vẫn có thể nhìn thấy tin nhắn này.';

  @override
  String get dmRetiredThreadClosedTitle => 'Cuộc trò chuyện này đã đóng.';

  @override
  String get dmFormerModerationAccountName => 'Tài khoản kiểm duyệt cũ';

  @override
  String get dmNoteToSelfName => 'Tôi';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Không thể xóa thông báo Divine Moderation này.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Chúng tôi đã chuyển Divine Moderation sang một tài khoản mới. Không còn ai đọc tài khoản này nữa.';

  @override
  String get dmRetiredThreadOpenSupport => 'Nhắn tin cho Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Tin nhắn không gửi được';

  @override
  String get dmResendFailedMessage => 'Vẫn không gửi được';

  @override
  String get dmSendFailedSubtitle => 'Gửi lại ngay, hoặc ngừng thử.';

  @override
  String get dmSendFailedRetry => 'Thử lại';

  @override
  String get dmSendPartialMessage =>
      'Đã gửi, nhưng chưa đồng bộ sang các thiết bị khác của bạn';

  @override
  String get dmConversationLoadError => 'Không tải được tin nhắn';

  @override
  String get dmConversationTyping => 'Đang nhập…';

  @override
  String get dmMessageInputHint => 'Nói gì đó đi…';

  @override
  String get dmMessageBubbleSentHint => 'Tin nhắn đã gửi';

  @override
  String get dmMessageBubbleReceivedHint => 'Tin nhắn đã nhận';

  @override
  String get dmMessageBubbleLongPressHint => 'Thao tác với tin nhắn';

  @override
  String get dmMessageBubbleFailedTapHint => 'Gửi lại hoặc xóa tin nhắn này';

  @override
  String get dmMessageActionCopyText => 'Sao chép văn bản';

  @override
  String get dmMessageActionCopyVideoUrl => 'Sao chép URL video';

  @override
  String get dmMessageActionDeleteForEveryone => 'Xóa cho mọi người';

  @override
  String get dmMessageActionReport => 'Báo cáo';

  @override
  String get dmMessageActionRetrySend => 'Gửi lại';

  @override
  String get dmMessageActionCancelSend => 'Ngừng thử';

  @override
  String get dmReactionAddCustomA11yLabel => 'Thêm cảm xúc tùy chỉnh';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Nhắn cho $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Trả lời chính mình…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Trả lời reel này';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Đã trả lời câu hỏi của bạn: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Bạn đã trả lời: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Trả lời bằng video';

  @override
  String get dmReelReplyViewChat => 'Xem trò chuyện';

  @override
  String get dmReelReplySentAnnouncement => 'Đã gửi câu trả lời';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Đã thả cảm xúc $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Không gửi được';

  @override
  String get dmReelReplyUnverified => 'Không xác nhận được đã gửi';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Cảm xúc của bạn: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name đã thả cảm xúc $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Đang gửi cảm xúc: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Không gửi được cảm xúc $emoji của bạn. Chạm hai lần để thử lại';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Đang thử lại cảm xúc';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Hãy hoàn tất việc xóa cảm xúc trước đó trước khi thêm cảm xúc khác.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Cảm xúc';

  @override
  String get dmReactionsViewA11yLabel => 'Xem ai đã thả cảm xúc';

  @override
  String get dmReactionRemoveAction => 'Xóa';

  @override
  String get dmReactionRetryAction => 'Thử lại';

  @override
  String get dmFormatBold => 'Đậm';

  @override
  String get dmFormatItalic => 'Nghiêng';

  @override
  String get dmFormatStrikethrough => 'Gạch ngang';

  @override
  String get dmFormatCode => 'Mã';

  @override
  String get dmStatusFailed => 'Gửi thất bại';

  @override
  String get dmStatusNotSentToEveryone => 'Không phải ai cũng nhận được';

  @override
  String get dmStatusNotSent => 'Không được gửi';

  @override
  String get inboxConversationActionsSheetLabel =>
      'Thao tác với cuộc trò chuyện';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Cuộc trò chuyện với $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Chưa đọc, cuộc trò chuyện với $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint =>
      'Hiện thao tác với cuộc trò chuyện';

  @override
  String get exploreSearchHint => 'Tìm kiếm...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count video';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Không cập nhật được đăng ký. Vui lòng thử lại.';

  @override
  String get curatedListEmptyTitle => 'Chưa có video nào trong danh sách này';

  @override
  String get curatedListEmptySubtitle => 'Thêm vài video để bắt đầu';

  @override
  String get curatedListLoadingVideos => 'Đang tải video...';

  @override
  String get curatedListFailedToLoad => 'Không tải được danh sách';

  @override
  String get curatedListVideoNotAvailable => 'Video không khả dụng';

  @override
  String get curatedListActionsTooltip => 'Thao tác với danh sách';

  @override
  String get curatedListDeleteConfirmTitle => 'Xóa danh sách?';

  @override
  String get curatedListDeleteConfirmBody =>
      'Thao tác này xóa danh sách khỏi các relay. Video trong danh sách sẽ không bị xóa.';

  @override
  String get curatedListDeletedSnack => 'Đã xóa danh sách';

  @override
  String get curatedListDeleteFailed => 'Không xóa được danh sách';

  @override
  String get peopleListsActionsTooltip => 'Thao tác với danh sách';

  @override
  String get listDeleteAction => 'Xóa danh sách';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Xóa danh sách?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'Thao tác này xóa danh sách cho tất cả mọi người. Những người trong danh sách sẽ không bị bỏ theo dõi.';

  @override
  String get peopleListsDeleteFailed => 'Không xóa được danh sách';

  @override
  String get commonRetry => 'Thử lại';

  @override
  String get commonSomethingWentWrong => 'Có gì đó không ổn';

  @override
  String get commonDelete => 'Xóa';

  @override
  String get commonCancel => 'Hủy';

  @override
  String get commonBack => 'Quay lại';

  @override
  String get commonReload => 'Tải lại';

  @override
  String get commonClose => 'Đóng';

  @override
  String get commonNotNow => 'Để sau';

  @override
  String get commonLoading => 'Đang tải';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Không cập nhật được ảnh bìa. Thử lại nhé.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'Đã cập nhật ảnh bìa';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Đăng mà không có chứng nhận nội dung?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Bọn mình không thêm được chứng nhận nội dung vào video này. Tạo lại để thử lần nữa, hoặc đăng nguyên trạng.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Chứng nhận nội dung cần kết nối internet.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Dịch vụ chứng nhận nội dung không phản hồi. Đây không phải lỗi kết nối của bạn.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Tạo lại';

  @override
  String get videoMetadataC2paMissingSkip => 'Bỏ qua';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Phiên bản này không có chứng nhận nội dung';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Phiên bản Divine này không gắn được chứng nhận nội dung vào video của bạn. Bạn vẫn có thể đăng như bình thường.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Cài Divine từ Zapstore hoặc Google Play để thêm chứng nhận nội dung.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Cài Divine từ App Store để thêm chứng nhận nội dung.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Chưa tải được ảnh động';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Không tải được ảnh động cho $names. Hãy thử lại hoặc tiếp tục với phiên bản tĩnh.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Dùng phiên bản tĩnh';

  @override
  String get videoMetadataLooksMissingTitle => 'Chưa tải được hiệu ứng';

  @override
  String get videoMetadataLooksMissingBody =>
      'Không tải được một hiệu ứng trong video này. Hãy thử lại hoặc tiếp tục mà không có hiệu ứng đó.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Tiếp tục không có hiệu ứng';

  @override
  String get videoMetadataGenerationFailed => 'Tạo thất bại';

  @override
  String get videoMetadataTags => 'Thẻ';

  @override
  String get videoMetadataExpiration => 'Hết hạn';

  @override
  String get videoMetadataExpirationNotExpire => 'Không hết hạn';

  @override
  String get videoMetadataExpirationOneDay => '1 ngày';

  @override
  String get videoMetadataExpirationOneWeek => '1 tuần';

  @override
  String get videoMetadataExpirationOneMonth => '1 tháng';

  @override
  String get videoMetadataExpirationOneYear => '1 năm';

  @override
  String get videoMetadataExpirationOneDecade => '1 thập kỷ';

  @override
  String get videoMetadataContentWarnings => 'Cảnh báo nội dung';

  @override
  String get videoEditorStickers => 'Nhãn dán';

  @override
  String get trendingTitle => 'Thịnh hành';

  @override
  String get libraryDeleteConfirm => 'Xóa';

  @override
  String get libraryWebUnavailableHeadline =>
      'Thư viện có trong ứng dụng di động';

  @override
  String get libraryWebUnavailableDescription =>
      'Bản nháp và clip được lưu trên thiết bị của bạn, nên hãy mở Divine trên điện thoại để quản lý chúng.';

  @override
  String get librarySeriesGuideTitle => 'Cách hoạt động của loạt video';

  @override
  String get librarySeriesIntro =>
      'Loạt video là tập hợp các video của bạn mà mọi người có thể xem theo thứ tự.';

  @override
  String get librarySeriesVisibility =>
      'Tên và mô tả loạt video của bạn được công khai ngay cả trước khi bạn thêm tập đầu tiên.';

  @override
  String get librarySeriesAddHelp =>
      'Chọn các video bạn đã đăng theo thứ tự bạn muốn phát. Khi bạn chuyển một video sang loạt video khác, video đó sẽ được gỡ khỏi loạt ban đầu.';

  @override
  String get librarySeriesPostHelp =>
      'Chọn một loạt video trong phần “Chi tiết bài đăng”. Bản nháp chỉ trở thành một tập khi bạn đăng.';

  @override
  String get librarySeriesManageHelp =>
      'Chạm vào một loạt video để chỉnh sửa thông tin. Khi bạn gỡ một tập khỏi loạt video, video đó vẫn còn trên trang cá nhân của bạn.';

  @override
  String get librarySeriesOrderHelp =>
      'Kéo sáu chấm bên cạnh một tập để di chuyển tập đó, rồi chạm vào dấu tích để lưu thay đổi. Video đầu tiên là tập 1.';

  @override
  String get librarySeriesSignIn =>
      'Đăng nhập để tạo và quản lý các loạt video.';

  @override
  String get librarySeriesEdit => 'Chỉnh sửa loạt video';

  @override
  String get libraryNoDraftsForSeries => 'Không có bản nháp nào để thêm';

  @override
  String get librarySeriesAddDrafts => 'Thêm bản nháp';

  @override
  String get libraryTabDrafts => 'Bản nháp';

  @override
  String get libraryTabClips => 'Clip';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Từ người khác';

  @override
  String get libraryScheduledSectionTitle => 'Đã lên lịch';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Lên sóng $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Đang chờ máy chủ';

  @override
  String get libraryScheduledBadgeFailed => 'Chưa lên sóng';

  @override
  String get libraryScheduledBadgeUploading => 'Đang tải lên';

  @override
  String get libraryScheduledRemoteTitle => 'Được lên lịch trên thiết bị khác';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Thêm thao tác cho $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Đổi giờ';

  @override
  String get libraryScheduledActionPublishNow => 'Đăng ngay';

  @override
  String get libraryScheduledActionRetry => 'Thử lại';

  @override
  String get libraryScheduledActionCancel => 'Hủy bài đăng';

  @override
  String get libraryScheduledCancelTitle => 'Hủy bài đăng này?';

  @override
  String get libraryScheduledCancelMessage =>
      'Nó quay lại bản nháp của bạn. Không có gì được đăng.';

  @override
  String get libraryScheduledCancelConfirm => 'Ừ, hủy đi';

  @override
  String get libraryScheduledCancelKeep => 'Giữ lại';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Đã hủy. Nó đã về lại bản nháp của bạn.';

  @override
  String get libraryScheduledRescheduledSnackbar => 'Đã dời sang giờ mới.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Đã đăng.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Đang thử lại.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Muộn rồi — bài đó đã lên sóng.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Không kết nối được với relay. Thử lại sau một lát.';

  @override
  String get libraryScheduledActionFailedSnackbar => 'Không được. Thử lại nhé.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Xóa clip đã chọn';

  @override
  String get libraryCloseSemanticLabel => 'Đóng thư viện';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'Dừng chọn clip';

  @override
  String get librarySelectClipsSemanticLabel => 'Chọn clip';

  @override
  String get libraryGridSizeLabel => 'Kích thước lưới';

  @override
  String get libraryDisplayOptionsLabel => 'Sắp xếp và cỡ lưới';

  @override
  String get libraryMoreActionsSemanticLabel => 'Thao tác thư viện khác';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cột',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Chọn';

  @override
  String get librarySortNewestCreation => 'Mới tạo nhất';

  @override
  String get librarySortOldestCreation => 'Cũ nhất';

  @override
  String get librarySortLongestClip => 'Clip dài nhất';

  @override
  String get librarySortShortestClip => 'Clip ngắn nhất';

  @override
  String get librarySortSquareFirst => 'Vuông trước';

  @override
  String get librarySortVerticalFirst => 'Dọc trước';

  @override
  String get libraryDeleteClipsWarning => 'Không thể hoàn tác thao tác này.';

  @override
  String get libraryPreparingVideo => 'Đang chuẩn bị video...';

  @override
  String libraryCreateVideo(int count) {
    return 'Tạo video ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip',
      one: '1 clip',
    );
    return 'Đã lưu $_temp0 vào $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return 'Đã lưu $successCount, thất bại $failureCount';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Không lưu được vào $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Quyền truy cập $destination bị từ chối';
  }

  @override
  String get libraryGalleryImportLabel => 'Thêm clip từ thư viện ảnh';

  @override
  String get libraryGalleryImportExplainerTitle => 'Lấy lại clip của bạn';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Bạn chỉ có thể lấy lại các clip đã quay bằng camera Divine. Chúng tôi xác minh từng clip bằng C2PA trước, để không có gì khác lọt vào clip của bạn.';

  @override
  String get libraryGalleryImportExplainerButton => 'Chọn clip';

  @override
  String get libraryGalleryImportTitle => 'Thêm từ thư viện ảnh';

  @override
  String get libraryGalleryImportItemWaiting => 'Đang chờ…';

  @override
  String get libraryGalleryImportItemChecking => 'Đang kiểm tra…';

  @override
  String get libraryGalleryImportItemAdded => 'Đã thêm vào clip của bạn';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Đã có trong clip của bạn';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Không thể xác nhận clip được quay bằng Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Hiện không kiểm tra được. Thử lại sau nhé.';

  @override
  String get libraryGalleryImportDone => 'Xong';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Lưu các clip đã chọn vào thư viện ảnh';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Đã lưu $count clip mà không có bằng chứng, nên các clip này không thể quay lại clip của bạn.',
      one: 'Đã lưu 1 clip mà không có bằng chứng, nên clip này không thể quay lại clip của bạn.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Chi tiết';

  @override
  String get libraryGallerySaveWarningTitle => 'Đã lưu không có bằng chứng';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Chỉ những clip có bằng chứng được quay bằng Divine mới có thể quay lại từ thư viện ảnh. Bản sao của các clip này đã được lưu mà không có bằng chứng đó.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Hiện chưa thêm được bằng chứng, có thể vì bạn đang ngoại tuyến. Thử lại để lưu một bản sao có bằng chứng.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Clip stop-motion được tạo từ ảnh, mà ảnh thì không thể mang bằng chứng.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Phiên bản Divine này không thể thêm bằng chứng vào clip.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Clip này không có bằng chứng, và Divine không thể thêm vào sau.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Đã lưu kèm bằng chứng';

  @override
  String get libraryGallerySaveSigning =>
      'Đang thêm bằng chứng vào clip của bạn…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Đang lưu clip $current/$total…',
      one: 'Đang lưu clip của bạn…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã xóa $count clip',
      one: 'Đã xóa 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Hoàn tác';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Tự động xóa sau $daysLeft ngày',
      one: 'Tự động xóa ngày mai',
      zero: 'Tự động xóa hôm nay',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => 'Không tải được bản nháp';

  @override
  String get libraryCouldNotLoadClips => 'Không tải được clip';

  @override
  String get libraryOpenErrorDescription =>
      'Có gì đó không ổn khi mở thư viện của bạn. Bạn có thể thử lại.';

  @override
  String get libraryNoDraftsYetTitle => 'Chưa có bản nháp nào';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Video bạn lưu nháp sẽ xuất hiện ở đây';

  @override
  String get libraryNoSavedClipsTitle => 'Chưa có clip nào được lưu';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Các clip của người khác mà bạn lưu sẽ xuất hiện ở đây.';

  @override
  String get libraryNoClipsYetTitle => 'Chưa có clip nào';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Các clip video bạn quay sẽ xuất hiện ở đây';

  @override
  String get libraryDraftDeletedSnackbar => 'Đã xóa bản nháp';

  @override
  String get libraryDraftDeleteFailedSnackbar => 'Không xóa được bản nháp';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Đã nhân bản bản nháp';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Không nhân bản được bản nháp';

  @override
  String get libraryDraftInProgressBadge => 'Đang thực hiện';

  @override
  String get libraryDraftActionPost => 'Đăng';

  @override
  String get libraryDraftActionEdit => 'Sửa';

  @override
  String get libraryDraftActionDuplicate => 'Nhân bản';

  @override
  String get libraryDraftActionConvertToClip => 'Chuyển thành clip';

  @override
  String get libraryDraftConvertingToClip => 'Đang chuyển thành clip...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Đã chuyển bản nháp thành clip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Không chuyển được bản nháp';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Không chuẩn bị được chữ và nhãn dán trên bản nháp này. Mở nó trong trình chỉnh sửa rồi thử lại.';

  @override
  String get libraryDraftActionShare => 'Chia sẻ bản nháp';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Gửi bản nháp có thể chỉnh sửa cho $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Bạn đang chia sẻ các clip gốc và lịch sử chỉnh sửa. Người nhận có thể xem những đoạn bạn đã cắt, chỉnh sửa bản sao của họ, đăng hoặc gửi lại cho bạn.';

  @override
  String get libraryDraftShareFailed => 'Không thể gửi bản nháp.';

  @override
  String get libraryDraftShareTooLarge => 'Bản nháp quá lớn để gửi.';

  @override
  String get dmSharedDraft => 'Bản nháp đã chia sẻ';

  @override
  String get dmOpenDraft => 'Nhập và chỉnh sửa';

  @override
  String get dmDraftImportFailed => 'Không thể nhập bản nháp.';

  @override
  String get libraryDraftSent => 'Đã gửi bản nháp';

  @override
  String get libraryDraftActionDelete => 'Xóa bản nháp';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (bản sao $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Xóa bản nháp';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Bạn có chắc muốn xóa \"$title\" không?';
  }

  @override
  String get libraryDeleteClipTitle => 'Xóa clip';

  @override
  String get libraryDeleteClipMessage => 'Bạn có chắc muốn xóa clip này không?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Clip sẽ vào thùng rác trước, nên bạn vẫn có thể khôi phục.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds giây';
  }

  @override
  String get libraryRecordVideo => 'Quay video';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Clip video, $duration giây';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Đã lưu trữ. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Chưa có trong thư viện ảnh của bạn. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'Có trong thư viện ảnh của bạn nhưng không có chứng nhận nội dung. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Đoạn stop-motion, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Đã chọn, số $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Chưa chọn';

  @override
  String get videoClipSemanticHintDisabled => 'Đã tắt';

  @override
  String get videoClipSemanticHintSelect => 'Chạm để chọn';

  @override
  String get videoClipSemanticHintDeselect => 'Chạm để bỏ chọn';

  @override
  String get videoClipSemanticHintPreview => 'Chạm để xem thử';

  @override
  String get routerInvalidCreator => 'Nhà sáng tạo không hợp lệ';

  @override
  String get routerInvalidHashtagRoute => 'Tuyến hashtag không hợp lệ';

  @override
  String get categoryGalleryCouldNotLoadVideos => 'Không tải được video';

  @override
  String get categoryGalleryNoVideosInCategory =>
      'Không có video nào trong danh mục này';

  @override
  String get categoryGallerySortOptionsLabel => 'Tùy chọn sắp xếp danh mục';

  @override
  String get categoryGallerySortHot => 'Nổi bật';

  @override
  String get categoryGallerySortNew => 'Mới';

  @override
  String get categoryGallerySortClassic => 'Kinh điển';

  @override
  String get categoryGallerySortForYou => 'Dành cho bạn';

  @override
  String get categoriesCouldNotLoadCategories => 'Không tải được danh mục';

  @override
  String get categoriesNoCategoriesAvailable => 'Không có danh mục nào';

  @override
  String get notificationsEmptyTitle => 'Chưa có hoạt động nào';

  @override
  String get notificationsEmptySubtitle =>
      'Khi mọi người tương tác với nội dung của bạn, bạn sẽ thấy ở đây';

  @override
  String get appsPermissionsTitle => 'Quyền tích hợp';

  @override
  String get appsPermissionsRevoke => 'Thu hồi';

  @override
  String get appsPermissionsEmptyTitle => 'Chưa có quyền tích hợp nào được lưu';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Các tích hợp đã duyệt sẽ xuất hiện ở đây sau khi bạn lưu một phê duyệt truy cập.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName muốn xin phê duyệt của bạn';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Ứng dụng này đang yêu cầu quyền truy cập qua sandbox đã kiểm duyệt của Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Nguồn gốc';

  @override
  String get nostrAppPermissionMethod => 'Phương thức';

  @override
  String get nostrAppPermissionCapability => 'Quyền năng';

  @override
  String get nostrAppPermissionEventKind => 'Loại sự kiện';

  @override
  String get nostrAppPermissionAllow => 'Cho phép';

  @override
  String get appsDetailDefaultTitle => 'Ứng dụng tích hợp';

  @override
  String get appsDetailNotFoundTitle => 'Không tìm thấy tích hợp';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Tích hợp đã duyệt này không còn khả dụng trong Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Cách hoạt động';

  @override
  String get appsDetailHowItWorksBody =>
      'Đây là ứng dụng bên thứ ba đã duyệt chạy bên trong Divine. Divine chỉ cấp các quyền năng đã xem xét cho tích hợp này, và chặn điều hướng ra ngoài các nguồn gốc đã duyệt.';

  @override
  String get appsDetailAboutTitle => 'Giới thiệu';

  @override
  String get appsDetailPrimaryOriginTitle => 'Nguồn gốc chính';

  @override
  String get appsDetailApprovedOriginsTitle => 'Nguồn gốc đã duyệt';

  @override
  String get appsDetailCapabilitiesTitle => 'Quyền năng khả dụng';

  @override
  String get appsDetailAskBeforeTitle => 'Hỏi trước khi';

  @override
  String get appsDetailOpenButton => 'Mở tích hợp';

  @override
  String get appsDetailNoneDeclared => 'Chưa khai báo gì';

  @override
  String get appsDirectoryTitle => 'Ứng dụng tích hợp';

  @override
  String get appsDirectoryIntroTitle => 'Ứng dụng bên thứ ba đã duyệt';

  @override
  String get appsDirectoryIntroBody =>
      'Các ứng dụng bên thứ ba đã duyệt chạy bên trong Divine';

  @override
  String get appsDirectoryErrorTitle => 'Không tải được ứng dụng tích hợp';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Kéo để thử lại các tích hợp đã duyệt.';

  @override
  String get appsDirectoryEmptyTitle => 'Chưa có tích hợp đã duyệt nào';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Các ứng dụng bên thứ ba đã duyệt sẽ xuất hiện ở đây khi Divine bổ sung.';

  @override
  String get appsDirectoryRefresh => 'Làm mới';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Ứng dụng tích hợp chạy trong Divine mobile';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Các tích hợp đã duyệt hiện chỉ có trên di động.';

  @override
  String get appsSandboxUnavailableTitle => 'Tích hợp không khả dụng';

  @override
  String get appsSandboxUnavailableBody =>
      'Hãy mở các tích hợp đã duyệt từ tab Ứng dụng tích hợp để Divine áp dụng đúng chính sách truy cập.';

  @override
  String get appsSandboxLoadingTitle => 'Đang tải tích hợp';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Đang kiểm tra tích hợp đã duyệt trước khi khởi chạy.';

  @override
  String get appsSandboxBlockedTitle => 'Đã chặn vì an toàn';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Tích hợp này đã cố rời khỏi nguồn gốc đã duyệt của nó.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink =>
      'Đã sao chép liên kết bài đăng vào khay nhớ tạm';

  @override
  String get shareCopiedEventJson =>
      'Đã sao chép JSON sự kiện Nostr vào khay nhớ tạm';

  @override
  String get shareCopiedEventId =>
      'Đã sao chép ID sự kiện Nostr vào khay nhớ tạm';

  @override
  String get authHeroTaglineAuthentic => 'Khoảnh khắc chân thật.';

  @override
  String get authHeroTaglineHuman => 'Sáng tạo của con người.';

  @override
  String get keyImportFailedToImport =>
      'Không nhập được khóa hoặc không kết nối được bunker';

  @override
  String get keyImportInvalidBunkerUrl => 'URL bunker không hợp lệ';

  @override
  String get keyImportInvalidFormat =>
      'Định dạng không hợp lệ. Dùng nsec..., hex, ncryptsec1..., hoặc bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Định dạng nsec không hợp lệ. Phải dài 63 ký tự';

  @override
  String get keyImportKeyFieldLabel => 'Khóa riêng tư hoặc URL bunker';

  @override
  String get keyImportKeyRequired =>
      'Vui lòng nhập khóa riêng tư hoặc URL bunker của bạn';

  @override
  String get keyImportPasswordRequired =>
      'Vui lòng nhập mật khẩu cho khóa đã mã hóa này';

  @override
  String get keyImportSecurityWarningBody =>
      'Đừng bao giờ chia sẻ khóa riêng tư với bất kỳ ai. Khóa này cho quyền truy cập toàn bộ danh tính Nostr của bạn.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Giữ an toàn cho khóa riêng tư của bạn!';

  @override
  String get keyImportSubtitle =>
      'Nhập danh tính Nostr hiện có của bạn bằng khóa riêng tư hoặc URL bunker.';

  @override
  String get keyImportTitle => 'Nhập danh tính\nNostr của bạn';

  @override
  String get commentAuthorYouIndicator => 'Bạn';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Xem hồ sơ của $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Xóa bình luận';

  @override
  String get commentOptionsEditSemanticLabel => 'Sửa bình luận';

  @override
  String get commentOptionsFlagContentLabel => 'Gắn cờ nội dung';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Gắn cờ nội dung này';

  @override
  String get commentOptionsTitle => 'Tùy chọn';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Bọn mình vẫn đang nhập các bình luận cũ từ kho lưu trữ. Chưa xong đâu.';

  @override
  String get commentsEmptyClassicVineTitle => 'Vine kinh điển';

  @override
  String get commentsInputEditingLabel => 'Đang sửa';

  @override
  String get commentsInputSemanticHint => 'Thêm bình luận';

  @override
  String get commentsInputSemanticHintEdit => 'Sửa bình luận';

  @override
  String get commentsInputSemanticHintReply => 'Thêm câu trả lời';

  @override
  String get commentsInputSemanticLabel => 'Ô nhập bình luận';

  @override
  String get commentsInputSemanticLabelEdit => 'Ô nhập chỉnh sửa';

  @override
  String get commentsInputSemanticLabelReply => 'Ô nhập trả lời';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Xem hồ sơ của $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Kho lưu trữ Kinh điển đang được tải';

  @override
  String get classicsEmptyTitle => 'Không tìm thấy Kinh điển nào';

  @override
  String get classicsErrorTitle => 'Không tải được Kinh điển';

  @override
  String get classicsUnavailableDescription =>
      'Kinh điển chỉ khả dụng khi kết nối với relay Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Chuyển sang relay hỗ trợ Funnelcake trong Cài đặt để truy cập kho lưu trữ Kinh điển.';

  @override
  String get classicsUnavailableTitle => 'Kinh điển không khả dụng';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Hãy là người đầu tiên đăng video với hashtag này!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Không tìm thấy video nào cho #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'Có thể mất vài giây';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Đang tải video về #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Thêm hashtag... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle =>
      'Quay lại sau để xem nội dung mới nhé';

  @override
  String get newDivinersTabEmptyTitle => 'Chưa có video trong Diviners mới';

  @override
  String get latestVideosTabEmptyTitle => 'Chưa có video trong Mới nhất';

  @override
  String get popularVideosContextTitle => 'Video phổ biến';

  @override
  String get popularVideosEmptySubtitle =>
      'Quay lại sau để xem nội dung mới nhé';

  @override
  String get popularVideosEmptyTitle => 'Chưa có video trong Video phổ biến';

  @override
  String get popularVideosErrorTitle => 'Không tải được video thịnh hành';

  @override
  String get popularVideosFeedSourceLabel => 'Nguồn bảng tin phổ biến';

  @override
  String get trendingHashtagsLoading => 'Đang tải hashtag...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Xem video gắn thẻ $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Tác giả video: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Mô tả video: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Tầm nhìn của Divine là cho bạn quyền chọn thuật toán thật sự. Thay vì bị khóa vào một thuật toán hộp đen duy nhất, bạn sẽ có thể chọn giữa nhiều cách gợi ý:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Dòng thời gian theo thứ tự thời gian từ những nhà sáng tạo bạn theo dõi';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'Điều này trao cho bạn quyền kiểm soát sự chú ý của chính mình thay vì để nền tảng quyết định. Bạn xứng đáng biết bảng tin của mình được tuyển chọn thế nào và có quyền thay đổi nó bất cứ lúc nào.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Bảng tin tùy chỉnh do cộng đồng tạo cho các chủ đề như nhạc, hài, hoặc nghệ thuật';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Bảng tin \"Dành cho bạn\" được cá nhân hóa';

  @override
  String get forYouAlgorithmChoiceTitle =>
      'Thuật toán của bạn, lựa chọn của bạn';

  @override
  String get forYouAlgorithmChoiceTrending => 'Nội dung thịnh hành và phổ biến';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Tín hiệu mạnh — bạn đã đủ hứng thú để phản hồi';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine để ý cách bạn tương tác với nội dung để hiểu bạn thích gì. Mỗi lần bạn xem video, thả cảm xúc, bình luận hay đăng lại, hệ thống đều ghi nhận.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Cách hoạt động';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Mỗi hành động thể hiện mức độ hứng thú khác nhau:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Nếu bạn chưa có lịch sử xem, bọn mình sẽ hiện hỗn hợp gồm nội dung đang phổ biến, thịnh hành và các video mới đăng. Đây là điểm khởi đầu tốt để khám phá.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'Khi bạn xem, thích và tương tác với nội dung, gợi ý sẽ dần cá nhân hóa hơn. Theo thời gian, bảng tin Dành cho bạn sẽ đưa lên video từ những nhà sáng tạo mà có lẽ bạn không bao giờ tự tìm ra.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Mới dùng Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Bọn mình đang xây dựng một hệ thống mở nơi nhà phát triển có thể tự viết thuật toán của họ, và bạn có thể chọn dùng cái nào — hoặc không dùng gì cả.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Mã nguồn mở & Minh bạch';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Tín hiệu vừa — cách nhanh để bày tỏ sự yêu thích';

  @override
  String get forYouAlgorithmReactionsTitle => 'Cảm xúc';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Tín hiệu mạnh nhất — chia sẻ với người theo dõi bạn là một lời tán thưởng lớn';

  @override
  String get forYouAlgorithmSubtitle =>
      'Chạy bằng Gorse, một công cụ gợi ý mã nguồn mở';

  @override
  String get forYouAlgorithmTitle => 'Thuật toán Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Tín hiệu nhẹ — cho thấy sự quan tâm cơ bản';

  @override
  String get forYouEmptyDescription =>
      'Xem và thích vài video để nhận gợi ý cá nhân hóa.';

  @override
  String get forYouEmptyTitle => 'Chưa có gợi ý nào';

  @override
  String get forYouErrorTitle => 'Không tải được gợi ý';

  @override
  String get forYouUnavailableDescription =>
      'Gợi ý cá nhân hóa cần kết nối với Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Dành cho bạn không khả dụng';

  @override
  String get inboxConversationOptionsLabel => 'Tùy chọn';

  @override
  String get inboxConversationViewProfileButton => 'Xem hồ sơ';

  @override
  String get inboxMessageRequestsEmpty => 'Không có yêu cầu nhắn tin nào';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Yêu cầu nhắn tin, $count chưa đọc',
      zero: 'Yêu cầu nhắn tin',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Yêu cầu nhắn tin';

  @override
  String get inboxMessagesTab => 'Tin nhắn';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Yêu cầu nhắn tin từ $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Đã gửi yêu cầu nhắn tin';

  @override
  String get inboxRequestsMarkAllRead => 'Đánh dấu tất cả yêu cầu là đã đọc';

  @override
  String get inboxRequestsRemoveAll => 'Xóa tất cả yêu cầu';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Từ chối và xóa';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Đã từ chối yêu cầu của $displayName';
  }

  @override
  String get messageRequestLoadFailed => 'Không tải được yêu cầu này.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count người theo dõi';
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
      other: '$count tin nhắn',
      one: '1 tin nhắn',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Xem tin nhắn';

  @override
  String get messageRequestViewProfileButton => 'Xem hồ sơ';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName muốn nhắn tin cho bạn, họ đã gửi $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Nhóm này muốn nhắn tin cho bạn, họ đã gửi $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'Trong nhóm này';

  @override
  String get deleteAccountAccountChanged =>
      'Bạn đã chuyển tài khoản nên không có gì bị xóa. Hãy mở lại mục xóa cho tài khoản bạn muốn gỡ.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Để xác nhận, gõ:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Để xác nhận, gõ tên người dùng của bạn:';

  @override
  String get deleteAccountConfirmationHint => 'Gõ DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Gõ tên người dùng của bạn';

  @override
  String get deleteAccountDeleteAllContentButton => 'Xóa tất cả nội dung';

  @override
  String get accountDeletionRecoveryTitle => 'Đang xóa tài khoản của bạn';

  @override
  String get accountDeletionRecoveryBody =>
      'Bọn mình chưa xóa xong tài khoản của bạn. Tên người dùng vẫn được giữ cho bạn và vẫn có thể lấy lại.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername =>
      'Lấy lại tên người dùng của mình';

  @override
  String get accountDeletionProcessingBody =>
      'Việc xóa tài khoản của bạn có thể mất đến một ngày. Bạn có thể đóng ứng dụng hoặc dùng một tài khoản khác trong lúc chúng tôi hoàn tất.';

  @override
  String get accountDeletionOverdueBody =>
      'Việc xóa tài khoản của bạn đang mất nhiều thời gian hơn dự kiến. Hãy liên hệ bộ phận hỗ trợ và chúng tôi sẽ hoàn tất.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Việc xóa một tài khoản khác vẫn đang được xử lý trên thiết bị này. Hãy đợi quá trình đó hoàn tất trước khi xóa tài khoản này.';

  @override
  String get accountDeletionCancellingBody =>
      'Chúng tôi đang hủy yêu cầu xóa của bạn. Kiểm tra lại trước khi rời màn hình này nhé.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Bọn mình chưa lấy lại được tên người dùng của bạn. Kiểm tra kết nối và thử lại.';

  @override
  String get accountDeletionUsernameRestored =>
      'Tên người dùng của bạn đã được lấy lại. Tài khoản của bạn chưa bị xóa.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Bọn mình không kiểm tra được trạng thái xóa của bạn. Kiểm tra kết nối và thử lại.';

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
      'Hiện chưa thể xóa tài khoản. Chưa có gì bị xóa.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Bọn mình chưa xóa xong tài khoản của bạn. Thử lại nhé.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ Xác nhận lần cuối';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Đã gửi yêu cầu xóa, nhưng khóa của bạn có thể chưa được gỡ hết khỏi thiết bị này. Vào Cài đặt → Khóa Nostr → Xóa khóa để thử lại.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Đã gửi yêu cầu xóa và bạn đã đăng xuất, nhưng một số dữ liệu cục bộ không gỡ được khỏi thiết bị này.';

  @override
  String get deleteAccountPreparingDeletion => 'Đang chuẩn bị xóa...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total sự kiện';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'Thao tác này gỡ đăng nhập cục bộ của tài khoản này khỏi thiết bị. Nó không xóa tài khoản Divine hay danh tính Nostr của bạn.\n\nCác bản nháp và clip của tài khoản này vẫn được lưu trên thiết bị. Nếu đây là tài khoản cục bộ cuối cùng, bạn sẽ quay về màn hình đăng nhập.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Gỡ khỏi thiết bị';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Gỡ tài khoản này khỏi thiết bị này?';

  @override
  String get deleteAccountReauthRequired =>
      'Đăng nhập lại để xóa tài khoản của bạn. Chưa có gì bị xóa cả.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Đã gửi yêu cầu xóa cho các bài đăng của bạn, nhưng bọn mình chưa xóa xong tài khoản của bạn. Thử lại sau một lát nhé.';

  @override
  String get deleteAccountSuccess =>
      'Tài khoản Divine của bạn đã bị xóa. Yêu cầu xóa các bài đăng Nostr của bạn đã được gửi, nhưng một số relay, ứng dụng khách hoặc bộ nhớ đệm có thể vẫn giữ bản sao.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Đã yêu cầu xóa tài khoản. Không thể xác nhận riêng việc xóa một số bài đăng hiện có.';

  @override
  String get deleteAccountWarningBody =>
      'Thao tác này gửi yêu cầu xóa cho tài khoản và nội dung của bạn, xóa tài khoản Divine của bạn khi có thể, và đăng xuất bạn trên thiết bị này. Một số relay, ứng dụng và chỉ mục tìm kiếm có thể vẫn giữ bản sao. Các thiết bị đã đăng nhập khác vẫn hoạt động cho đến khi bạn gỡ khóa ở đó. Các bản nháp và clip mà tài khoản này đã lưu trên thiết bị này sẽ bị xóa.';

  @override
  String get findPeopleNoContacts =>
      'Không tìm thấy liên hệ nào.\nBắt đầu theo dõi mọi người để thấy họ ở đây.';

  @override
  String get geoBlockedCityLabel => 'Thành phố';

  @override
  String get geoBlockedCountryLabel => 'Quốc gia';

  @override
  String get geoBlockedDefaultReason =>
      'Dịch vụ này không khả dụng tại khu vực của bạn do quy định địa phương.';

  @override
  String get geoBlockedLegalNotice =>
      'Bọn mình tôn trọng luật và quy định địa phương của bạn. Giới hạn này dựa trên vị trí địa chỉ IP của bạn.';

  @override
  String get geoBlockedRegionLabel => 'Khu vực';

  @override
  String get geoBlockedTitle => 'Dịch vụ không khả dụng';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Đang thử tải lên lại…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => 'Lưu vào bản nháp';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => 'Đã lưu vào bản nháp';

  @override
  String get uploadFailureSheetTitle => 'Tải lên thất bại';

  @override
  String get uploadFailureSheetTryAgainButton => 'Thử lại';

  @override
  String get videoEditorAudioImportAudio => 'Nhập âm thanh';

  @override
  String get videoEditorAudioImportFailed => 'Nhập âm thanh thất bại.';

  @override
  String get publishErrorNotSignedIn => 'Vui lòng đăng nhập để đăng video.';

  @override
  String get publishErrorNoRetry => 'Không có lần tải lên nào để thử lại.';

  @override
  String get publishErrorNoInternet =>
      'Không có kết nối internet. Kiểm tra Wi-Fi hoặc dữ liệu di động rồi thử lại.';

  @override
  String get publishErrorServerUnreachable =>
      'Không kết nối được với máy chủ. Vui lòng thử lại sau ít phút.';

  @override
  String get publishErrorTimeout =>
      'Tải lên hết thời gian chờ. Thử kết nối mạnh hơn hoặc video nhỏ hơn.';

  @override
  String get publishErrorTls =>
      'Kết nối bảo mật thất bại. Kiểm tra mạng của bạn — Wi-Fi công cộng có thể chặn tải lên.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Máy chủ media ($serverName) không khả dụng. Bạn có thể chọn máy chủ khác trong cài đặt.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Tệp video quá lớn so với máy chủ. Thử cắt ngắn hoặc giảm chất lượng.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Máy chủ media ($serverName) gặp lỗi nội bộ. Bạn có thể chọn máy chủ khác trong cài đặt.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Máy chủ media ($serverName) đang tạm thời sập. Thử lại sau ít phút hoặc chọn máy chủ khác trong cài đặt.';
  }

  @override
  String get publishErrorForbidden => 'Bạn không có quyền tải lên máy chủ này.';

  @override
  String get publishErrorFileNotFound =>
      'Không tìm thấy tệp video. Có thể nó đã bị xóa. Quay lại rồi thử lại nhé.';

  @override
  String get publishErrorLowStorage =>
      'Thiết bị của bạn không đủ dung lượng. Giải phóng bớt chỗ rồi thử lại nhé.';

  @override
  String get publishErrorThumbnailFailed =>
      'Video đã tải lên nhưng không chuẩn bị được ảnh thu nhỏ. Vui lòng thử lại.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Video đã tải lên nhưng không đăng được bài. Kiểm tra cài đặt relay rồi thử lại.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Video đã tải lên nhưng âm thanh này không được phép dùng lại. Chọn âm thanh khác để đăng nhé.';

  @override
  String get publishErrorInterrupted =>
      'Lần tải lên này đã bị gián đoạn. Bạn có muốn thử lại không?';

  @override
  String get publishErrorAccountChanged =>
      'Video này thuộc về một tài khoản khác. Chuyển lại tài khoản đó để đăng nhé.';

  @override
  String get publishErrorScheduleRejected =>
      'Relay không giữ được bài này cho lần sau. Chọn giờ khác hoặc đăng ngay.';

  @override
  String get publishErrorGeneric => 'Có gì đó không ổn. Vui lòng thử lại.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Tập này đã được đăng nhưng chưa có trong loạt video của bạn. Hãy thử lại để thêm vào.';

  @override
  String get publishErrorRateLimited =>
      'Hiện đang có quá nhiều lượt tải lên. Chờ một chút rồi thử lại.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Phiên tải lên của bạn đã hết hạn. Vui lòng thử lại.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine không có quyền tải lên. Kiểm tra quyền ứng dụng trong cài đặt của bạn rồi thử lại.';

  @override
  String get publishErrorOutOfMemory =>
      'Thiết bị của bạn sắp hết bộ nhớ. Đóng bớt ứng dụng rồi thử lại nhé.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Không chuẩn bị được chữ và nhãn dán trên bản nháp này. Mở nó trong trình chỉnh sửa rồi đăng lại.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Tài khoản của bạn không thể đăng nhãn dán câu hỏi, vì câu trả lời đến dưới dạng tin nhắn riêng. Hãy gỡ nó ra rồi đăng lại.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Tài khoản của bạn không thể đăng nhãn dán sự kiện. Hãy gỡ nó ra rồi đăng lại.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Thiết bị của bạn không thể xuất cùng lúc nhiều clip đã tách rời như vậy. Đưa vài clip trở lại timeline rồi thử lại nhé.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Thiết bị của bạn không thể xuất cùng lúc nhiều clip đã tách rời như vậy. Mở bản nháp trong trình chỉnh sửa, đưa vài clip trở lại timeline rồi đăng lại nhé.';

  @override
  String get publishErrorUnknownServer => 'Máy chủ không xác định';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Bộ lọc: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Không tìm thấy kết quả cho \"$query\"';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Xem video gắn thẻ $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Âm thanh: $soundName của $creatorName. Chạm để xem chi tiết âm thanh.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Âm thanh gốc của $creatorName. Chạm để dùng âm thanh này.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Âm thanh: $soundName của $creatorName. Chạm để xem chi tiết.';
  }

  @override
  String get soundDetailLoadError =>
      'Không tải được âm thanh. Vui lòng thử lại.';

  @override
  String get soundDetailNotFoundMessage => 'Không tìm thấy âm thanh này';

  @override
  String get soundDetailNotFoundTitle => 'Không tìm thấy âm thanh';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count loop';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Âm thanh từ video này không có sẵn riêng.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Âm thanh gốc - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Người này đã đăng một Vine gốc mà Divine tìm thấy trong kho lưu trữ. Đây không phải huy hiệu xác minh tài khoản.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Dấu tích hồ sơ';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine trao dấu tích này cho các tài khoản của đội ngũ. Nó tách biệt với NIP-05, liên kết tài khoản đã xác minh và trạng thái OG Viner.';

  @override
  String get unfollowConfirmButton => 'Bỏ theo dõi';

  @override
  String get videoClipSaveFailed => 'Không lưu được clip';

  @override
  String videoClipSaveTo(String destination) {
    return 'Lưu vào $destination';
  }

  @override
  String get videoClipDelete => 'Xóa clip';

  @override
  String get bugReportSendReport => 'Gửi báo cáo';

  @override
  String get supportSubjectRequiredLabel => 'Chủ đề *';

  @override
  String get supportPublicSubmissionTitle => 'Bài đăng GitHub công khai';

  @override
  String get supportPublicSubmissionMessage =>
      'Nội dung bạn viết tại đây, kèm theo thông tin cơ bản về thiết bị như mẫu điện thoại và phiên bản ứng dụng, sẽ được đăng lên GitHub để đội ngũ có thể xử lý các vấn đề trong các kho mã công khai của chúng tôi. Tài khoản của bạn và nhật ký chẩn đoán của ứng dụng vẫn được giữ riêng tư với đội hỗ trợ của chúng tôi. Đừng đưa vào bất cứ điều gì bạn không muốn công khai.';

  @override
  String get supportRequiredHelper => 'Bắt buộc';

  @override
  String get supportFieldLimitReached =>
      'Đó là độ dài tối đa. Phần vượt quá đã không được thêm vào.';

  @override
  String get bugReportSubjectHint => 'Tóm tắt ngắn gọn vấn đề';

  @override
  String get bugReportDescriptionRequiredLabel => 'Chuyện gì đã xảy ra? *';

  @override
  String get bugReportDescriptionHint => 'Mô tả vấn đề bạn gặp phải';

  @override
  String get bugReportStepsLabel => 'Các bước tái hiện';

  @override
  String get bugReportStepsHint => '1. Vào...\n2. Chạm vào...\n3. Thấy lỗi';

  @override
  String get bugReportExpectedBehaviorLabel => 'Hành vi mong đợi';

  @override
  String get bugReportExpectedBehaviorHint => 'Đáng lẽ phải xảy ra điều gì?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Thông tin thiết bị và nhật ký sẽ được đính kèm tự động.';

  @override
  String get bugReportProfileHoldTip =>
      'Phím tắt: khi thanh dưới cùng đang hiển thị, hãy nhấn giữ ảnh đại diện của bạn để báo lỗi từ bất kỳ màn hình nào.';

  @override
  String get bugReportSuccessMessage =>
      'Cảm ơn bạn! Bọn mình đã nhận được báo cáo và sẽ dùng nó để làm Divine tốt hơn.';

  @override
  String get bugReportAttachImages => 'Đính kèm hình ảnh';

  @override
  String bugReportImagesCount(int count, int max) {
    return 'Đã chọn $count/$max hình ảnh';
  }

  @override
  String get bugReportRemoveImage => 'Xóa hình ảnh';

  @override
  String get bugReportUploadFailed =>
      'Bọn mình không tải được hình ảnh đã chọn. Thử lại hoặc gửi báo cáo không kèm nó.';

  @override
  String get bugReportSendFailed =>
      'Không gửi được báo cáo lỗi. Vui lòng thử lại sau.';

  @override
  String get featureRequestSendRequest => 'Gửi yêu cầu';

  @override
  String get featureRequestSubjectHint => 'Tóm tắt ngắn gọn ý tưởng của bạn';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Bạn muốn gì? *';

  @override
  String get featureRequestDescriptionHint => 'Mô tả tính năng bạn muốn';

  @override
  String get featureRequestUsefulnessLabel => 'Nó sẽ hữu ích thế nào?';

  @override
  String get featureRequestUsefulnessHint =>
      'Giải thích lợi ích mà tính năng này mang lại';

  @override
  String get featureRequestWhenLabel => 'Khi nào bạn sẽ dùng nó?';

  @override
  String get featureRequestWhenHint =>
      'Mô tả những tình huống mà nó sẽ giúp ích';

  @override
  String get featureRequestSuccessMessage =>
      'Cảm ơn bạn! Bọn mình đã nhận được yêu cầu tính năng và sẽ xem xét.';

  @override
  String get featureRequestSendFailed =>
      'Không gửi được yêu cầu tính năng. Vui lòng thử lại sau.';

  @override
  String get notificationFollowBack => 'Theo dõi lại';

  @override
  String get followingTitle => 'Đang theo dõi';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName đang theo dõi';
  }

  @override
  String get followingFailedToLoadList =>
      'Không tải được danh sách đang theo dõi';

  @override
  String get followingEmptyTitle => 'Chưa theo dõi ai';

  @override
  String get followersTitle => 'Người theo dõi';

  @override
  String followersTitleForName(String displayName) {
    return 'Người theo dõi $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Không tải được danh sách người theo dõi';

  @override
  String get followersEmptyTitle => 'Chưa có người theo dõi';

  @override
  String get followersUpdateFollowFailed =>
      'Không cập nhật được trạng thái theo dõi. Vui lòng thử lại.';

  @override
  String get followersSortSemanticLabel => 'Sắp xếp người theo dõi';

  @override
  String get followingSortSemanticLabel => 'Sắp xếp đang theo dõi';

  @override
  String get followSortTitle => 'Sắp xếp theo';

  @override
  String get followSortSmart => 'Thông minh';

  @override
  String get followSortNewest => 'Mới nhất trước';

  @override
  String get followSortOldest => 'Cũ nhất trước';

  @override
  String get newMessageTitle => 'Tin nhắn mới';

  @override
  String get newMessageFindPeople => 'Tìm người';

  @override
  String get newMessageNoContacts =>
      'Không tìm thấy liên hệ nào.\nTheo dõi mọi người để thấy họ ở đây.';

  @override
  String get newMessageNoUsersFound => 'Không tìm thấy người dùng nào';

  @override
  String get newMessageNewGroup => 'Nhóm mới';

  @override
  String get newMessageStartChat => 'Bắt đầu trò chuyện';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tối đa rồi: $count người, tính cả bạn.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Tài khoản không khả dụng';

  @override
  String get userNotAvailableBody => 'Tài khoản này hiện không khả dụng.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Không lưu được cài đặt. Vui lòng thử lại.';

  @override
  String get blossomValidServerUrl =>
      'Vui lòng nhập URL máy chủ hợp lệ (VD: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Đã lưu cài đặt Blossom';

  @override
  String get blossomSaveTooltip => 'Lưu';

  @override
  String get blossomAboutTitle => 'Về Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom là giao thức lưu trữ media phi tập trung cho phép bạn tải video lên bất kỳ máy chủ tương thích nào. Mặc định, video được tải lên máy chủ Blossom của Divine. Bật tùy chọn bên dưới để dùng máy chủ tùy chỉnh.';

  @override
  String get blossomUseCustomServer => 'Dùng máy chủ Blossom tùy chỉnh';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Video sẽ được tải lên máy chủ Blossom tùy chỉnh của bạn';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Video của bạn hiện đang được tải lên máy chủ Blossom của Divine';

  @override
  String get blossomCustomServerUrl => 'URL máy chủ Blossom tùy chỉnh';

  @override
  String get blossomCustomServerHelper =>
      'Nhập URL máy chủ Blossom tùy chỉnh của bạn';

  @override
  String get blossomPopularServers => 'Máy chủ Blossom phổ biến';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL máy chủ Blossom phải dùng https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Không cập nhật được cài đặt đăng chéo';

  @override
  String get blueskySignInRequired => 'Đăng nhập để quản lý cài đặt Bluesky';

  @override
  String get blueskyPublishVideos => 'Đăng video lên Bluesky';

  @override
  String get blueskyEnabledSubtitle => 'Video của bạn sẽ được đăng lên Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Video của bạn sẽ không được đăng lên Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Video cũ của bạn cũng sẽ được đăng';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Khi bật tính năng này, Divine sẽ bắt đầu gửi các video cũ hơn của bạn lên Bluesky, từ cũ nhất trước, không vội chạm giới hạn hằng ngày.';

  @override
  String get blueskyHandle => 'Tên định danh Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Trạng thái';

  @override
  String get blueskyStatusReady => 'Tài khoản đã cấp và sẵn sàng';

  @override
  String get blueskyStatusPending => 'Đang cấp tài khoản...';

  @override
  String get blueskyStatusFailed => 'Cấp tài khoản thất bại';

  @override
  String get blueskyStatusDisabled => 'Tài khoản đã tắt';

  @override
  String get blueskyStatusNotLinked => 'Chưa liên kết tài khoản Bluesky';

  @override
  String get blueskyUsernameRequired =>
      'Thiết lập tên định danh divine.video trước khi đăng lên Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Đăng lên Bluesky cần một tên định danh username.divine.video đã đăng ký.';

  @override
  String get blueskyUsernameSyncPending =>
      'Tên định danh Divine của bạn đã đăng ký. Bọn mình đang liên kết nó với Bluesky - thử lại sau ít phút.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Bọn mình không kiểm tra được tên định danh Divine của bạn. Thử lại nhé.';

  @override
  String get blueskySetUpHandle => 'Thiết lập';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Đăng lên Bluesky tạm thời không khả dụng. Vui lòng thử lại.';

  @override
  String get searchSomethingWentWrong => 'Có gì đó không ổn';

  @override
  String get searchTryAgain => 'Thử lại';

  @override
  String get searchForLists => 'Tìm danh sách';

  @override
  String get searchFindCuratedVideoLists => 'Tìm danh sách video tuyển chọn';

  @override
  String get searchEnterQuery => 'Nhập từ khóa tìm kiếm';

  @override
  String get searchDiscoverSomethingInteresting => 'Khám phá điều gì đó thú vị';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Mọi người';

  @override
  String get searchPeopleLoadingLabel => 'Đang tải kết quả người';

  @override
  String get searchTagsSectionHeader => 'Thẻ';

  @override
  String get searchTagsLoadingLabel => 'Đang tải kết quả thẻ';

  @override
  String get searchVideosSectionHeader => 'Video';

  @override
  String get searchVideosLoadingLabel => 'Đang tải kết quả video';

  @override
  String get searchVideosSortOptionsLabel => 'Sắp xếp kết quả video';

  @override
  String get searchVideosSortTrending => 'Nổi bật';

  @override
  String get searchVideosSortLoops => 'Nhiều loop nhất';

  @override
  String get searchVideosSortEngagement => 'Nhiều tương tác nhất';

  @override
  String get searchVideosSortRecent => 'Gần đây';

  @override
  String get searchListsSectionHeader => 'Danh sách';

  @override
  String get searchListsLoadingLabel => 'Đang tải kết quả danh sách';

  @override
  String get cameraAgeRestriction => 'Bạn phải đủ 16 tuổi để tạo nội dung';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Relay bunker phải dùng wss:// (ws:// chỉ được phép cho localhost)';

  @override
  String get timeNow => 'vừa xong';

  @override
  String timeShortMinutes(int count) {
    return '${count}p';
  }

  @override
  String timeShortHours(int count) {
    return '${count}g';
  }

  @override
  String timeShortDays(int count) {
    return '$count ng';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}t';
  }

  @override
  String timeShortMonths(int count) {
    return '$count th';
  }

  @override
  String timeShortYears(int count) {
    return '$count n';
  }

  @override
  String get timeVerboseNow => 'Bây giờ';

  @override
  String timeAgo(String time) {
    return '$time trước';
  }

  @override
  String get timeToday => 'Hôm nay';

  @override
  String get timeYesterday => 'Hôm qua';

  @override
  String get timeJustNow => 'vừa xong';

  @override
  String timeMinutesAgo(int count) {
    return '$count phút trước';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count giờ trước';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count ngày trước';
  }

  @override
  String get draftTimeJustNow => 'Vừa xong';

  @override
  String get contentLabelNudity => 'Khỏa thân';

  @override
  String get contentLabelSexualContent => 'Nội dung tình dục';

  @override
  String get contentLabelPornography => 'Nội dung khiêu dâm';

  @override
  String get contentLabelGraphicMedia => 'Hình ảnh rùng rợn';

  @override
  String get contentLabelViolence => 'Bạo lực';

  @override
  String get contentLabelSelfHarm => 'Tự gây hại/Tự tử';

  @override
  String get contentLabelDrugUse => 'Sử dụng ma túy';

  @override
  String get contentLabelAlcohol => 'Rượu bia';

  @override
  String get contentLabelTobacco => 'Thuốc lá/Hút thuốc';

  @override
  String get contentLabelGambling => 'Cờ bạc';

  @override
  String get contentLabelProfanity => 'Ngôn từ thô tục';

  @override
  String get contentLabelHateSpeech => 'Ngôn từ thù ghét';

  @override
  String get contentLabelHarassment => 'Quấy rối';

  @override
  String get contentLabelFlashingLights => 'Ánh sáng nhấp nháy';

  @override
  String get contentLabelAiGenerated => 'Do AI tạo ra';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Lừa đảo/Gian lận';

  @override
  String get contentLabelSpoiler => 'Tiết lộ nội dung';

  @override
  String get contentLabelMisleading => 'Gây hiểu lầm';

  @override
  String get contentLabelSensitiveContent => 'Nội dung nhạy cảm';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName đã thích video của bạn';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName đã thích một video có gắn thẻ bạn';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName đã thích bình luận của bạn';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName đã thích bình luận của bạn';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName đã bình luận video của bạn';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName đã bắt đầu theo dõi bạn';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName đã nhắc đến bạn';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName đã đăng lại video của bạn';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName đã đăng một vine mới';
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
      other: '$count vine của bạn',
      one: 'vine của bạn',
    );
    return '$actorName đã thêm $_temp0 vào $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName đã trả lời bình luận của bạn';
  }

  @override
  String get notificationAndConnector => 'và';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count người khác',
      one: '1 người khác',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Bạn có cập nhật mới';

  @override
  String get commentReplyToPrefix => 'Trả lời:';

  @override
  String get commentsErrorLoadFailed => 'Không tải được bình luận';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Vui lòng đăng nhập để bình luận';

  @override
  String get commentsErrorPostCommentFailed => 'Không đăng được bình luận';

  @override
  String get commentsErrorPostReplyFailed => 'Không đăng được câu trả lời';

  @override
  String get commentsErrorEditFailed => 'Không sửa được bình luận';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Vui lòng đăng nhập để tương tác';

  @override
  String get commentsErrorVoteFailed => 'Không bình chọn được bình luận';

  @override
  String get commentsErrorBlockFailed => 'Không chặn được người dùng';

  @override
  String get commentsErrorDeleteFailed => 'Không xóa được bình luận';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bình luận',
      one: '$count bình luận',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count mới';
  }

  @override
  String get commentsVideoReplyPending => 'Đang đăng…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Câu trả lời video của bạn đang được đăng';

  @override
  String get commentsSortRecent => 'Gần đây';

  @override
  String get commentsSortTop => 'Nổi bật';

  @override
  String get commentsSortSemanticLabel => 'Sắp xếp bình luận';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Hiện bình luận đã ẩn';

  @override
  String get commentsHiddenNotice =>
      'Nhà sáng tạo đã cố ý ẩn những bình luận này.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Bạn đã ẩn những bình luận này trên Divine. Ứng dụng và trang web khác vẫn có thể hiển thị chúng, nên hãy báo cáo bất cứ điều gì gây hại.';

  @override
  String get commentHiddenReportPrompt =>
      'Bạn có muốn báo cáo bình luận này luôn không?';

  @override
  String get commentHiddenReportAction => 'Báo cáo';

  @override
  String get commentHiddenByCreator => 'Nhà sáng tạo đã ẩn';

  @override
  String get commentHiddenByYou => 'Bạn đã ẩn';

  @override
  String get commentOptionsHideLabel => 'Ẩn bình luận';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Ẩn bình luận này trên video của bạn';

  @override
  String get commentOptionsShowLabel => 'Hiện bình luận';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Hiện lại bình luận này trên video của bạn';

  @override
  String get commentsErrorModerationFailed =>
      'Không cập nhật được các bình luận đã ẩn. Hãy thử lại.';

  @override
  String get commentReply => 'Trả lời';

  @override
  String get commentReplySemanticLabel => 'Trả lời bình luận';

  @override
  String get commentUpvoteLabel => 'Upvote bình luận';

  @override
  String get commentRemoveUpvoteLabel => 'Bỏ upvote';

  @override
  String get commentDownvoteLabel => 'Downvote bình luận';

  @override
  String get commentRemoveDownvoteLabel => 'Bỏ downvote';

  @override
  String get commentsInputHint => 'Thêm bình luận...';

  @override
  String get commentsInputHintEdit => 'Sửa bình luận...';

  @override
  String get commentsEmptyTitle => 'Chưa có bình luận nào';

  @override
  String get commentsEmptySubtitle => 'Khai tiệc đi nào!';

  @override
  String get draftUntitled => 'Chưa đặt tên';

  @override
  String get contentWarningNone => 'Không có';

  @override
  String get textBackgroundNone => 'Không có';

  @override
  String get textBackgroundSolid => 'Đặc';

  @override
  String get textBackgroundHighlight => 'Tô sáng';

  @override
  String get textBackgroundTransparent => 'Trong suốt';

  @override
  String get textAlignLeft => 'Trái';

  @override
  String get textAlignRight => 'Phải';

  @override
  String get textAlignCenter => 'Giữa';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Chưa hỗ trợ camera trên web';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Chưa thể quay và ghi hình trong phiên bản web.';

  @override
  String get cameraPermissionBackToFeed => 'Quay lại bảng tin';

  @override
  String get cameraCouldNotStart => 'Không khởi động được máy ảnh';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine chỉ quay bằng camera của máy Mac hoặc iPhone của bạn.\nNếu bạn dùng MacBook, hãy mở nắp máy. Nếu không, hãy đưa iPhone lại gần rồi thử lại.';

  @override
  String get cameraUnsupportedPlatform =>
      'Máy ảnh chưa khả dụng trên nền tảng này.\nBạn vẫn có thể duyệt và xem video.';

  @override
  String get cameraPermissionErrorTitle => 'Lỗi quyền truy cập';

  @override
  String get cameraPermissionErrorDescription =>
      'Có gì đó không ổn khi kiểm tra quyền.';

  @override
  String get cameraPermissionRetry => 'Thử lại';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Cho phép truy cập camera & micro';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'Điều này cho phép bạn quay và chỉnh sửa video ngay trong ứng dụng, không gì hơn.';

  @override
  String get cameraPermissionGoToSettings => 'Đi tới cài đặt';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Tại sao 6 giây?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Clip ngắn tạo chỗ cho sự ngẫu hứng. Định dạng 6 giây giúp bạn bắt trọn những khoảnh khắc chân thật khi chúng xảy ra.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Đã hiểu!';

  @override
  String get videoRecorderUploadTitle => 'Sao không cho tải lên?';

  @override
  String get videoRecorderUploadBody =>
      'Những gì bạn thấy trên Divine đều do người làm: mộc mạc và được ghi lại trong khoảnh khắc. Khác với các nền tảng cho phép tải lên nội dung dàn dựng kỹ hoặc do AI tạo ra, bọn mình ưu tiên sự chân thật của trải nghiệm quay trực tiếp từ camera.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Bằng cách giữ việc sáng tạo trong ứng dụng, bọn mình có thể đảm bảo tốt hơn rằng nội dung là thật và chưa qua chỉnh sửa. Hiện bọn mình chưa mở tải lên từ thư viện ngoài để bảo vệ sự chân thật đó và giữ cộng đồng không có nội dung tổng hợp nhất có thể.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Chuyển sang Capture hoặc Classic để quay thứ gì đó thật sự.';

  @override
  String get videoRecorderUploadLearnMore => 'Tìm hiểu cách xác minh hoạt động';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Bọn mình tìm thấy nội dung đang làm dở';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Bạn có muốn tiếp tục từ chỗ đã dừng không?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Có, tiếp tục';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Không, làm video mới';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Không khôi phục được bản nháp của bạn';

  @override
  String get videoRecorderStopRecordingTooltip => 'Dừng quay';

  @override
  String get videoRecorderStartRecordingTooltip => 'Bắt đầu quay';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Đang quay. Chạm bất cứ đâu để dừng';

  @override
  String get videoRecorderTapToStartLabel => 'Chạm bất cứ đâu để bắt đầu quay';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Xóa clip cuối';

  @override
  String get videoRecorderSwitchCameraLabel => 'Đổi camera';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Quay bằng cả hai camera';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Hoán đổi camera';

  @override
  String get videoRecorderDualCameraShapeHint => 'Chuyển giữa dọc và vuông';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Thu phóng tới $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Bật/tắt lưới';

  @override
  String get videoRecorderSoundLockedHint =>
      'Các clip của bạn đã được đồng bộ với âm thanh này. Hãy xóa chúng để chọn âm thanh khác.';

  @override
  String get videoRecorderClipDeletedMessage => 'Đã chuyển clip vào thùng rác';

  @override
  String get videoRecorderClipUndoLabel => 'Hoàn tác';

  @override
  String get libraryTrashEmptyTitle => 'Thùng rác trống';

  @override
  String get libraryTrashEmptySubtitle =>
      'Clip đã xóa nằm ở đây 30 ngày trước khi bị xóa hẳn.';

  @override
  String get libraryTrashRestoreLabel => 'Khôi phục';

  @override
  String get libraryTrashDeleteNowLabel => 'Xóa ngay';

  @override
  String get libraryTrashEmptyAllLabel => 'Dọn sạch thùng rác';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Xóa clip ngay?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'Thao tác này xóa clip khỏi thùng rác ngay lập tức.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Dọn sạch thùng rác?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip',
      one: '1 clip',
    );
    return 'Thao tác này xóa vĩnh viễn $_temp0 khỏi thùng rác ngay lập tức.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã khôi phục $count clip',
      one: 'Đã khôi phục clip',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã xóa vĩnh viễn $count clip',
      one: 'Đã xóa vĩnh viễn clip',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Đóng máy quay';

  @override
  String get videoRecorderContinueToEditorLabel =>
      'Tiếp tục tới trình chỉnh sửa video';

  @override
  String get videoRecorderCameraPreviewLabel => 'Bản xem trước camera';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Lấy nét camera';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Chuyển sang chế độ $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Không tạo được video. Thử lại nhé.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Còn $count lượt chụp',
      zero: 'Hết lượt chụp',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Bật/tắt đèn flash';

  @override
  String get videoRecorderCycleTimerLabel => 'Chuyển hẹn giờ';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Đổi tỷ lệ khung hình';

  @override
  String get videoRecorderRailFlashLabel => 'Đèn flash';

  @override
  String get videoRecorderRailFlipLabel => 'Lật';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Tỷ lệ khung hình';

  @override
  String get videoRecorderRailTimerLabel => 'Hẹn giờ';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Khung ma';

  @override
  String get videoRecorderGhostFrameOff => 'Tắt';

  @override
  String get videoRecorderGhostFrameLastTake => 'Cảnh quay cuối';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Xem cảnh quay cuối kết thúc ở đâu và quay tiếp ngay từ đó.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Điểm bắt đầu loop';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Xem khung hình đầu tiên của video và kết thúc ở đó để loop liền mạch.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Camera kép';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Hiện tùy chọn camera';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Ẩn tùy chọn camera';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'Mở cài đặt camera';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Cài đặt';

  @override
  String get videoRecorderCameraSettingsTitle => 'Cài đặt camera';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Khung ngắm';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Lưới';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Hiện các đường kẻ chia khung hình thành ba phần';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Chia ba';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Chia đôi';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Hiện các đường kẻ ở giữa cho kiểu chia màn hình';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Chia tư';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Hiện các đường kẻ chia khung hình thành bốn phần';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Ô vuông';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Hiện lưới dày gồm các ô vuông nhỏ';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Thước cân bằng';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Hiện một đường kẻ chuyển sang màu xanh lá khi camera thẳng';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Phơi sáng';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Độ sáng';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => 'Khóa phơi sáng';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Giữ độ sáng như nhau giữa các clip';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Tăng sáng khi thiếu sáng';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Làm sáng cảnh tối, nhưng video có thể bị giật ở đó';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Quay chậm';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal =>
      'Tốc độ bình thường';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Nửa tốc độ';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter =>
      'Một phần tư tốc độ';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Một phần tám tốc độ';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed ở $fps fps, không có âm thanh';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Không dùng được khi đã thêm âm thanh';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Tự động';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Thủ công';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Phơi sáng thủ công';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Tự đặt ISO và tốc độ màn trập. Độ sáng, tăng sáng khi thiếu sáng và đèn flash tự động sẽ tắt.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Tốc độ màn trập';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator giây';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Lấy nét';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Khóa lấy nét';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Giữ lấy nét ở khoảng cách hiện tại';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Lấy nét thủ công';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Tự lấy nét. Các cạnh sắc nét sẽ sáng màu đỏ khi bạn kéo.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Khoảng cách';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Gần';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Xa';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Cân bằng trắng';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Ánh sáng';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Tự động';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Bóng đèn';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Huỳnh quang';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Ánh sáng ban ngày';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Nhiều mây';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Khóa cân bằng trắng';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Giữ màu sắc như nhau giữa các clip';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Chỉ khi ở Tự động';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Cân bằng trắng thủ công';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Tự đặt nhiệt độ màu và sắc màu.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Phong cách';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Hiện trong trình chỉnh sửa, không hiện ở khung ngắm';

  @override
  String get videoRecorderFilterOriginal => 'Gốc';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Hiện bộ lọc';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Chọn bộ lọc cạnh nút quay, hoặc vuốt trên khung ngắm';

  @override
  String get videoRecorderNextFilterAction => 'Bộ lọc tiếp theo';

  @override
  String get videoRecorderPreviousFilterAction => 'Bộ lọc trước';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Bộ lọc: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Micrô';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Tự động';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Camera tự chọn micrô';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Micrô của điện thoại';

  @override
  String get videoRecorderMicrophoneWired => 'Có dây';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, ghi âm chất lượng thấp hơn';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Đặt lại tất cả';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Phơi sáng, lấy nét và cân bằng trắng trở về tự động khi bạn lật camera hoặc đóng nó.';

  @override
  String get videoRecorderStabilizationLabel => 'Chống rung';

  @override
  String get videoRecorderStabilizationModeOff => 'Tắt';

  @override
  String get videoRecorderStabilizationModeStandard => 'Chuẩn';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Điện ảnh';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Điện ảnh mở rộng';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Tối ưu xem trước';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Độ trễ thấp';

  @override
  String get videoRecorderStabilizationModeAuto => 'Tự động';

  @override
  String get videoRecorderFlashValueOff => 'Tắt';

  @override
  String get videoRecorderFlashValueOn => 'Bật';

  @override
  String get videoRecorderFlashValueAuto => 'Tự động';

  @override
  String get videoRecorderTimerValueOff => 'Tắt';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 giây';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 giây';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 giây';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Vuông';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Dọc';

  @override
  String get videoRecorderCameraValueFront => 'Camera trước';

  @override
  String get videoRecorderCameraValueBack => 'Camera sau';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Thư viện clip, không có clip';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Mở thư viện clip, $clipCount clip',
      one: 'Mở thư viện clip, 1 clip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Mở thư viện stop-motion, $frameCount khung hình',
      one: 'Mở thư viện stop-motion, 1 khung hình',
      zero: 'Mở thư viện stop-motion',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Máy quay';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Mở camera';

  @override
  String get videoEditorLibraryLabel => 'Thư viện';

  @override
  String get videoEditorTextLabel => 'Chữ';

  @override
  String get videoEditorDrawLabel => 'Vẽ';

  @override
  String get videoEditorCensorLabel => 'Kiểm duyệt';

  @override
  String get videoEditorBlurLabel => 'Làm mờ';

  @override
  String get videoEditorFilterLabel => 'Bộ lọc';

  @override
  String get videoEditorTuneLabel => 'Điều chỉnh';

  @override
  String get videoEditorEffectsLabel => 'Hiệu ứng';

  @override
  String get videoEditorOpenEffectsSemanticLabel =>
      'Mở trình chỉnh sửa hiệu ứng';

  @override
  String get videoEditorEffectNone => 'Không có';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pixel hóa';

  @override
  String get videoEditorEffectRgbSplit => 'Tách RGB';

  @override
  String get videoEditorEffectTvStatic => 'Nhiễu';

  @override
  String get videoEditorEffectPixelPulse => 'Nhịp điểm ảnh';

  @override
  String get videoEditorEffectOldFilm => 'Phim cũ';

  @override
  String get videoEditorEffectStrobe => 'Nhấp nháy';

  @override
  String get videoEditorEffectNegativeFlash => 'Chớp âm bản';

  @override
  String get videoEditorEffectVignette => 'Làm tối viền';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch khối';

  @override
  String get videoEditorEffectFilmGrain => 'Hạt phim';

  @override
  String get videoEditorEffectSignalInterference => 'Nhiễu sóng';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Rung lắc';

  @override
  String get videoEditorEffectZoomPulse => 'Phóng to nhịp';

  @override
  String get videoEditorEffectMirror => 'Gương';

  @override
  String get videoEditorEffectKaleidoscope => 'Kính vạn hoa';

  @override
  String get videoEditorEffectSplitScreen => 'Chia màn hình';

  @override
  String get videoEditorEffectWave => 'Sóng';

  @override
  String get videoEditorEffectGlow => 'Phát sáng';

  @override
  String get videoEditorEffectEcho => 'Tiếng vọng';

  @override
  String get videoEditorEffectTimeSplit => 'Tách thời gian';

  @override
  String get videoEditorEffectTimeMirror => 'Gương thời gian';

  @override
  String get videoEditorEffectLenticular => 'Thẻ ảnh đổi hình';

  @override
  String get videoEditorEffectLongExposure => 'Phơi sáng dài';

  @override
  String get videoEditorEffectMotionOnly => 'Chỉ chuyển động';

  @override
  String get videoEditorEffectStutter => 'Giật hình';

  @override
  String get videoEditorEffectTimeWarp => 'Bẻ cong thời gian';

  @override
  String get videoEditorEffectCloneTrail => 'Vệt nhân bản';

  @override
  String get videoEditorEffectTapeRewind => 'Tua lại băng';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Sắp xếp điểm ảnh';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Kéo giãn điểm ảnh';

  @override
  String get videoEditorEffectFisheye => 'Mắt cá';

  @override
  String get videoEditorEffectPinch => 'Bóp';

  @override
  String get videoEditorEffectDrops => 'Giọt nước';

  @override
  String get videoEditorEffectLightLeak => 'Rò sáng';

  @override
  String get videoEditorEffectLightRays => 'Tia sáng';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorphic';

  @override
  String get videoEditorEffectPrism => 'Lăng kính';

  @override
  String get videoEditorEffectWindowLight => 'Ánh sáng cửa sổ';

  @override
  String get videoEditorEffectSpotlight => 'Đèn rọi';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Tia chớp';

  @override
  String get videoEditorEffectLensFlare => 'Lóe sáng ống kính';

  @override
  String get videoEditorEffectPoliceLights => 'Đèn cảnh sát';

  @override
  String get videoEditorEffectAurora => 'Cực quang';

  @override
  String get videoEditorEffectFirelight => 'Ánh lửa';

  @override
  String get videoEditorEffectBlackLight => 'Đèn UV';

  @override
  String get videoEditorEffectInstantPhoto => 'Ảnh chụp lấy liền';

  @override
  String get videoEditorEffectWebcam => 'Webcam 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Màn hình vỡ';

  @override
  String get videoEditorEffectDigitalRain => 'Mưa kỹ thuật số';

  @override
  String get videoEditorEffectChalkboard => 'Bảng phấn';

  @override
  String get videoEditorEffectUnderwater => 'Dưới nước';

  @override
  String get videoEditorEffectBlackHole => 'Hố đen';

  @override
  String get videoEditorEffectInsectEye => 'Mắt côn trùng';

  @override
  String get videoEditorEffectStarGlint => 'Tia sao lấp lánh';

  @override
  String get videoEditorEffectTilt3d => 'Nghiêng 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Cửa sổ bị treo';

  @override
  String get videoEditorEffectPixelDust => 'Bụi pixel';

  @override
  String get videoEditorEffectRobotVision => 'Tầm nhìn robot';

  @override
  String get videoEditorEffectKnitted => 'Đan len';

  @override
  String get videoEditorEffectLineRelief => 'Phù điêu đường kẻ';

  @override
  String get videoEditorEffectFunhouseMirror => 'Gương nhà cười';

  @override
  String get videoEditorEffectMirrorLake => 'Hồ gương';

  @override
  String get videoEditorEffectFrost => 'Hoa băng';

  @override
  String get videoEditorEffectNeonFrame => 'Khung neon';

  @override
  String get videoEditorEffectPassingCar => 'Xe chạy qua';

  @override
  String get videoEditorEffectPhotoRain => 'Mưa ảnh';

  @override
  String get videoEditorEffectScratchArt => 'Tranh cào';

  @override
  String get videoEditorEffectVinyl => 'Đĩa than';

  @override
  String get videoEditorEffectSandstorm => 'Bão cát';

  @override
  String get videoEditorEffectSnow => 'Tuyết';

  @override
  String get videoEditorEffectConfetti => 'Hoa giấy';

  @override
  String get videoEditorEffectHearts => 'Trái tim';

  @override
  String get videoEditorEffectSparkles => 'Lấp lánh';

  @override
  String get videoEditorEffectRain => 'Mưa';

  @override
  String get videoEditorEffectLeaves => 'Lá rơi';

  @override
  String get videoEditorEffectBlossoms => 'Hoa anh đào';

  @override
  String get videoEditorEffectBubbles => 'Bong bóng';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Nốt nhạc';

  @override
  String get videoEditorEffectStars => 'Ngôi sao';

  @override
  String get videoEditorEffectFireflies => 'Đom đóm';

  @override
  String get videoEditorEffectEmbers => 'Than hồng';

  @override
  String get videoEditorEffectMoney => 'Tiền';

  @override
  String get videoEditorEffectBalloons => 'Bóng bay';

  @override
  String get videoEditorEffectEmojiRain => 'Mưa emoji';

  @override
  String get videoEditorEffectFireworks => 'Pháo hoa';

  @override
  String get videoEditorEffectFog => 'Sương mù';

  @override
  String get videoEditorEffectButterflies => 'Bướm';

  @override
  String get videoEditorEffectFlames => 'Ngọn lửa';

  @override
  String get videoEditorEffectShootingStars => 'Sao băng';

  @override
  String get videoEditorEffectPaperPlanes => 'Máy bay giấy';

  @override
  String get videoEditorEffectStreamers => 'Dây giấy xoắn';

  @override
  String get videoEditorEffectDandelions => 'Bồ công anh';

  @override
  String get videoEditorEffectBats => 'Đàn dơi';

  @override
  String get videoEditorEffectStarFlight => 'Bay giữa các vì sao';

  @override
  String get videoEditorEffectColorPowder => 'Bột màu';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Mờ phóng to';

  @override
  String get videoEditorEffectSpinBlur => 'Mờ xoay';

  @override
  String get videoEditorEffectHandheldSway => 'Máy quay cầm tay';

  @override
  String get videoEditorEffectSpeedLines => 'Đường tốc độ';

  @override
  String get videoEditorEffectShockwave => 'Sóng xung kích';

  @override
  String get videoEditorEffectSubwoofer => 'Loa siêu trầm';

  @override
  String get videoEditorEffectHeartbeat => 'Nhịp tim';

  @override
  String get videoEditorEffectSlowZoom => 'Thu phóng chậm';

  @override
  String get videoEditorEffectPlasma => 'Plasma';

  @override
  String get videoEditorEffectEnergyWave => 'Sóng năng lượng';

  @override
  String get videoEditorEffectSmokeBurst => 'Vụ nổ khói';

  @override
  String get videoEditorEffectComic => 'Truyện tranh';

  @override
  String get videoEditorEffectSwirl => 'Xoáy';

  @override
  String get videoEditorEffectRipple => 'Gợn sóng';

  @override
  String get videoEditorEffectFlutedGlass => 'Kính gân';

  @override
  String get videoEditorEffectFrostedGlass => 'Kính mờ';

  @override
  String get videoEditorEffectTunnel => 'Đường hầm';

  @override
  String get videoEditorEffectSpiralTunnel => 'Đường hầm xoắn ốc';

  @override
  String get videoEditorEffectHeatHaze => 'Hơi nóng';

  @override
  String get videoEditorEffectShatteredGlass => 'Kính vỡ';

  @override
  String get videoEditorEffectTinyPlanet => 'Hành tinh tí hon';

  @override
  String get videoEditorEffectEightBit => '8-bit';

  @override
  String get videoEditorEffectAnaglyph => 'Kính 3D';

  @override
  String get videoEditorEffectCamcorder => 'Máy quay video';

  @override
  String get videoEditorEffectHandheld => 'Màn hình máy chơi game cầm tay';

  @override
  String get videoEditorEffectFilmBurn => 'Phim cháy';

  @override
  String get videoEditorEffectLedWall => 'Màn hình LED';

  @override
  String get videoEditorEffectCctv => 'Camera an ninh';

  @override
  String get videoEditorEffectRiso => 'In Riso';

  @override
  String get videoEditorEffectPopArt => 'Pop art';

  @override
  String get videoEditorEffectPaperCut => 'Cắt giấy';

  @override
  String get videoEditorEffectCrossStitch => 'Thêu chữ thập';

  @override
  String get videoEditorEffectBricks => 'Gạch xếp hình';

  @override
  String get videoEditorEffectWatercolor => 'Màu nước';

  @override
  String get videoEditorEffectOilPaint => 'Sơn dầu';

  @override
  String get videoEditorEffectPencilSketch => 'Phác thảo chì';

  @override
  String get videoEditorEffectNeonEdges => 'Viền neon';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Kính màu';

  @override
  String get videoEditorEffectThermal => 'Ảnh nhiệt';

  @override
  String get videoEditorEffectNightVision => 'Nhìn đêm';

  @override
  String get videoEditorEffectXRay => 'X-quang';

  @override
  String get videoEditorEffectHologram => 'Ảnh toàn ký';

  @override
  String get videoEditorEffectEmboss => 'Chạm nổi';

  @override
  String get videoEditorEffectBlueprint => 'Bản thiết kế';

  @override
  String get videoEditorEffectTealOrange => 'Xanh ngọc & Cam';

  @override
  String get videoEditorEffectWarmFilm => 'Phim ấm';

  @override
  String get videoEditorEffectSlideFilm => 'Phim dương bản';

  @override
  String get videoEditorEffectCoolFilm => 'Phim lạnh';

  @override
  String get videoEditorEffectMatte => 'Mờ';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Tráng chéo';

  @override
  String get videoEditorEffectGoldenHour => 'Giờ vàng';

  @override
  String get videoEditorEffectMoonlight => 'Ánh trăng';

  @override
  String get videoEditorEffectSilver => 'Bạc';

  @override
  String get videoEditorEffectInfrared => 'Hồng ngoại';

  @override
  String get videoEditorEffectHorror => 'Kinh dị';

  @override
  String get videoEditorEffectColorSplash => 'Điểm nhấn màu';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Chu kỳ cầu vồng';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Nghệ thuật';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Biến dạng';

  @override
  String get videoEditorEffectCategoryLight => 'Ánh sáng';

  @override
  String get videoEditorEffectCategoryMotion => 'Chuyển động';

  @override
  String get videoEditorEffectCategoryTime => 'Thời gian';

  @override
  String get videoEditorEffectCategoryParticles => 'Hạt';

  @override
  String get videoEditorEffectCategoryLooks => 'Tông màu';

  @override
  String get videoEditorEffectCategoryIntro => 'Mở đầu';

  @override
  String get videoEditorEffectCategoryOutro => 'Kết thúc';

  @override
  String get videoEditorEffectCategoryFavorites => 'Yêu thích';

  @override
  String get videoEditorEffectCategoryOnVideo => 'Trong video này';

  @override
  String get videoEditorEffectCategoryRecent => 'Gần đây';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Thêm $effect vào yêu thích';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Xóa $effect khỏi yêu thích';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return 'Đã thêm $effect vào yêu thích';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return 'Đã xóa $effect khỏi yêu thích';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Không cập nhật được mục yêu thích. Thử lại nhé.';

  @override
  String get videoEditorEffectShapeFadeColor => 'Màu chuyển, từ đen sang trắng';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Độ mềm của viền';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Số thanh';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Số nếp gấp';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Độ mờ';

  @override
  String get videoEditorEffectShapeTvGlow => 'Độ lớn vầng sáng';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Độ cũ của phim';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Hình khối, từ ô vuông đến dải';

  @override
  String get videoEditorEffectShapePixelateSize => 'Kích thước điểm ảnh';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Số lá khẩu';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Số nan';

  @override
  String get videoEditorEffectShapeInkDrops => 'Số giọt mực';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Kích thước răng khóa';

  @override
  String get videoEditorEffectShapeFogDensity => 'Độ dày hơi nước';

  @override
  String get videoEditorEffectShapeWipes => 'Số lần gạt';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Kích thước bông tuyết';

  @override
  String get videoEditorEffectShapeCoinSize => 'Kích thước đồng xu';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Kích thước bóng bay';

  @override
  String get videoEditorEffectShapeCloudSize => 'Kích thước đám mây';

  @override
  String get videoEditorEffectShapePetalSize => 'Kích thước cánh hoa';

  @override
  String get videoEditorEffectFadeIn => 'Hiện dần';

  @override
  String get videoEditorEffectFadeOut => 'Mờ dần';

  @override
  String get videoEditorEffectCircleOpen => 'Mở vòng tròn';

  @override
  String get videoEditorEffectCircleClose => 'Đóng vòng tròn';

  @override
  String get videoEditorEffectCinemaOpen => 'Mở điện ảnh';

  @override
  String get videoEditorEffectCinemaClose => 'Đóng điện ảnh';

  @override
  String get videoEditorEffectCurtainOpen => 'Mở rèm';

  @override
  String get videoEditorEffectCurtainClose => 'Đóng rèm';

  @override
  String get videoEditorEffectFocusIn => 'Lấy nét';

  @override
  String get videoEditorEffectFocusOut => 'Mất nét';

  @override
  String get videoEditorEffectTvOn => 'Bật TV';

  @override
  String get videoEditorEffectTvOff => 'Tắt TV';

  @override
  String get videoEditorEffectCountdown => 'Đếm ngược';

  @override
  String get videoEditorEffectGlitchIn => 'Glitch mở đầu';

  @override
  String get videoEditorEffectGlitchOut => 'Glitch kết thúc';

  @override
  String get videoEditorEffectPixelateIn => 'Pixel hóa mở đầu';

  @override
  String get videoEditorEffectPixelateOut => 'Pixel hóa kết thúc';

  @override
  String get videoEditorEffectShutterOpen => 'Mở màn trập';

  @override
  String get videoEditorEffectShutterClose => 'Đóng màn trập';

  @override
  String get videoEditorEffectBlindsOpen => 'Mở rèm sáo';

  @override
  String get videoEditorEffectBlindsClose => 'Đóng rèm sáo';

  @override
  String get videoEditorEffectEyesOpen => 'Mở mắt';

  @override
  String get videoEditorEffectEyesClose => 'Nhắm mắt';

  @override
  String get videoEditorEffectInkIn => 'Mực mở đầu';

  @override
  String get videoEditorEffectInkOut => 'Mực kết thúc';

  @override
  String get videoEditorEffectZipperOpen => 'Mở khóa kéo';

  @override
  String get videoEditorEffectZipperClose => 'Đóng khóa kéo';

  @override
  String get videoEditorEffectBurnIn => 'Cháy mở đầu';

  @override
  String get videoEditorEffectBurnOut => 'Cháy kết thúc';

  @override
  String get videoEditorEffectFoggyGlass => 'Kính mờ hơi nước';

  @override
  String get videoEditorEffectFoggedUp => 'Kính phủ hơi nước';

  @override
  String get videoEditorEffectSnowWiper => 'Cần gạt tuyết';

  @override
  String get videoEditorEffectSnowedIn => 'Tuyết phủ kín';

  @override
  String get videoEditorEffectDayNight => 'Ngày và đêm';

  @override
  String get videoEditorEffectFourSeasons => 'Bốn mùa';

  @override
  String get videoEditorEffectCube => 'Khối lập phương';

  @override
  String get videoEditorEffectBurningMotion => 'Chuyển động rực lửa';

  @override
  String get videoEditorEffectEmojiMosaic => 'Tranh ghép emoji';

  @override
  String get videoEditorEffectSandDrawing => 'Vẽ trên cát';

  @override
  String get videoEditorEffectSnowCover => 'Tuyết phủ dày';

  @override
  String get videoEditorEffectSparkler => 'Pháo bông que';

  @override
  String get videoEditorEffectGhosts => 'Những con ma';

  @override
  String get videoEditorEffectEndlessZoom => 'Thu phóng vô tận';

  @override
  String get videoEditorEffectZoetrope => 'Trống hoạt hình';

  @override
  String get videoEditorEffectDoodleNotebook => 'Vở vẽ nguệch ngoạc';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh trái tim';

  @override
  String get videoEditorEffectConfettiCannon => 'Pháo hoa giấy';

  @override
  String get videoEditorEffectScratchOff => 'Cào mở';

  @override
  String get videoEditorEffectScratchCard => 'Thẻ cào';

  @override
  String get videoEditorEffectBalloonsAway => 'Bóng bay lên';

  @override
  String get videoEditorEffectBalloonWall => 'Tường bóng bay';

  @override
  String get videoEditorEffectCloudsPart => 'Mây tan';

  @override
  String get videoEditorEffectCloudsClose => 'Mây che kín';

  @override
  String get videoEditorEffectPetalsAway => 'Cánh hoa bay';

  @override
  String get videoEditorEffectRosePetals => 'Cánh hoa hồng';

  @override
  String get videoEditorFilterCategoryNatural => 'Tự nhiên';

  @override
  String get videoEditorFilterCategoryVibrant => 'Rực rỡ';

  @override
  String get videoEditorFilterCategoryWarm => 'Ấm';

  @override
  String get videoEditorFilterCategoryCool => 'Lạnh';

  @override
  String get videoEditorFilterCategoryVintage => 'Cổ điển';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Đen trắng';

  @override
  String get videoEditorFilterCategoryTints => 'Tông màu';

  @override
  String get videoEditorEffectSearchHint => 'Tìm hiệu ứng';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Không tìm thấy hiệu ứng. Thử từ khác nhé.';

  @override
  String get videoEditorFilterSearchHint => 'Tìm bộ lọc';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Không tìm thấy bộ lọc. Thử từ khác nhé.';

  @override
  String get videoEditorPickerSearchClose => 'Đóng tìm kiếm';

  @override
  String get videoEditorFilterSettingsOpen => 'Cài đặt bộ lọc';

  @override
  String get videoEditorFilterLightTitle => 'Ánh sáng';

  @override
  String get videoEditorFilterLightReset => 'Đặt lại ánh sáng';

  @override
  String get videoEditorFilterColorReset => 'Đặt lại màu';

  @override
  String get videoEditorFilterOverlayTitle => 'Lớp phủ';

  @override
  String get videoEditorFilterOverlayReset => 'Đặt lại lớp phủ';

  @override
  String get videoEditorFilterCastTitle => 'Ám màu';

  @override
  String get videoEditorFilterCastReset => 'Đặt lại ám màu';

  @override
  String get videoEditorFilterBalanceTitle => 'Cân bằng màu';

  @override
  String get videoEditorFilterBalanceReset => 'Đặt lại cân bằng màu';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Số lượng';

  @override
  String get videoEditorDropsSizeLabel => 'Kích thước';

  @override
  String get videoEditorDropsSpeedLabel => 'Tốc độ';

  @override
  String get videoEditorDropsFrostLabel => 'Mờ sương';

  @override
  String get videoEditorDropsFringesLabel => 'Viền màu';

  @override
  String get videoEditorDropsShuffle => 'Xáo trộn';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Mỗi lúc chỉ một hiệu ứng Thời gian hoặc Datamosh. Dùng hai cùng lúc sẽ trông khác sau khi xuất, nên chúng mình đã thay hiệu ứng kia ở đây.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Mỗi lúc chỉ một hiệu ứng Thời gian hoặc Datamosh. Dùng hai cùng lúc sẽ trông khác sau khi xuất.';

  @override
  String get videoEditorEffectsOnBeat => 'Theo nhịp';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Đang tìm nhịp…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'Âm thanh này không có nhịp đều';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Thêm nhạc hoặc bật âm thanh của một clip';

  @override
  String get videoEditorEffectsFollowSound => 'Theo âm thanh';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Tắt';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Tất cả';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Trầm';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Trung';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Cao';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Đang nghe âm thanh…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Không đọc được âm thanh nên hiệu ứng giữ nguyên';

  @override
  String get videoEditorEffectSettingsOpen => 'Cài đặt hiệu ứng';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Cài đặt: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds giây';
  }

  @override
  String get videoEditorEffectHitDuration => 'Thời lượng';

  @override
  String get videoEditorEffectHitRepeat => 'Lặp lại';

  @override
  String get videoEditorEffectHitOnce =>
      'Một lần, tại điểm hiệu ứng bắt đầu trên dòng thời gian';

  @override
  String get videoEditorEffectHitInterval => 'Khoảng cách';

  @override
  String get videoEditorEffectLookTitle => 'Giao diện';

  @override
  String get videoEditorEffectHitHorizontal => 'Vị trí ngang';

  @override
  String get videoEditorEffectHitVertical => 'Vị trí dọc';

  @override
  String get videoEditorEffectHitReach => 'Phạm vi';

  @override
  String get videoEditorEffectHitShake => 'Rung';

  @override
  String get videoEditorEffectHitPunch => 'Cú thu phóng';

  @override
  String get videoEditorEffectLookReset => 'Đặt lại giao diện';

  @override
  String get videoEditorEffectTimingTitle => 'Thời điểm';

  @override
  String get videoEditorEffectTimingReset => 'Đặt lại thời điểm';

  @override
  String get videoEditorEffectMotionTitle => 'Chuyển động';

  @override
  String get videoEditorEffectMotionReset => 'Đặt lại chuyển động';

  @override
  String get videoEditorEffectSettingFocus => 'Tiêu điểm';

  @override
  String get videoEditorEffectSettingWidth => 'Độ rộng';

  @override
  String get videoEditorEffectSettingDirection => 'Hướng';

  @override
  String get videoEditorEffectSettingHorizontal => 'Ngang';

  @override
  String get videoEditorEffectSettingVertical => 'Dọc';

  @override
  String get videoEditorEffectSettingClockwise => 'Theo chiều kim đồng hồ';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Ngược chiều kim đồng hồ';

  @override
  String get videoEditorEffectSettingZoomIn => 'Phóng to';

  @override
  String get videoEditorEffectSettingZoomOut => 'Thu nhỏ';

  @override
  String get videoEditorEffectSettingSpacing => 'Khoảng cách';

  @override
  String get videoEditorEffectSettingAngle => 'Góc';

  @override
  String get videoEditorEffectSettingHue => 'Sắc độ';

  @override
  String get videoEditorEffectSettingLength => 'Độ dài';

  @override
  String get videoEditorEffectSettingSensitivity => 'Độ nhạy';

  @override
  String get videoEditorEffectSettingPosition => 'Vị trí';

  @override
  String get videoEditorEffectSettingWind => 'Gió';

  @override
  String get videoEditorEffectSettingDotSize => 'Kích thước chấm';

  @override
  String get videoEditorEffectSettingOutline => 'Đường viền';

  @override
  String get videoEditorEffectSettingDepth => 'Độ sâu';

  @override
  String get videoEditorEffectSettingLevels => 'Mức';

  @override
  String get videoEditorEffectSettingPixelSize => 'Kích thước điểm ảnh';

  @override
  String get videoEditorEffectSettingOffset => 'Độ lệch';

  @override
  String get videoEditorEffectSettingBrushSize => 'Cỡ cọ';

  @override
  String get videoEditorEffectSettingDensity => 'Mật độ';

  @override
  String get videoEditorEffectSettingGrain => 'Hạt';

  @override
  String get videoEditorEffectSettingGrid => 'Lưới';

  @override
  String get videoEditorEffectSettingLayers => 'Lớp';

  @override
  String get videoEditorEffectSettingShadow => 'Bóng';

  @override
  String get videoEditorEffectSettingFirstInk => 'Mực thứ nhất';

  @override
  String get videoEditorEffectSettingSecondInk => 'Mực thứ hai';

  @override
  String get videoEditorEffectSettingLeftLight => 'Đèn bên trái';

  @override
  String get videoEditorEffectSettingRightLight => 'Đèn bên phải';

  @override
  String get videoEditorEffectSettingColors => 'Màu sắc';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Gốc';

  @override
  String get videoEditorEffectSettingSingleColor => 'Một màu';

  @override
  String get videoEditorEffectSettingDelay => 'Độ trễ';

  @override
  String get videoEditorEffectSettingDown => 'Xuống';

  @override
  String get videoEditorEffectSettingUp => 'Lên';

  @override
  String get videoEditorEffectSettingRight => 'Sang phải';

  @override
  String get videoEditorEffectSettingLeft => 'Sang trái';

  @override
  String get videoEditorEffectSettingFrequency => 'Tần suất';

  @override
  String get videoEditorEffectSettingDistance => 'Khoảng cách';

  @override
  String get videoEditorEffectSettingScanlines => 'Đường quét';

  @override
  String get videoEditorEffectSettingGrainSize => 'Kích thước hạt';

  @override
  String get videoEditorEffectSettingSepia => 'Màu nâu cổ';

  @override
  String get videoEditorEffectSettingFlicker => 'Nhấp nháy';

  @override
  String get videoEditorEffectSettingGlow => 'Quầng sáng';

  @override
  String get videoEditorEffectSettingVignette => 'Viền tối';

  @override
  String get videoEditorEffectSettingTempo => 'Nhịp độ';

  @override
  String get videoEditorEffectSettingWavelength => 'Bước sóng';

  @override
  String get videoEditorEffectSettingRecLight => 'REC nhấp nháy';

  @override
  String get videoEditorEffectSettingDateStamp => 'Dấu ngày';

  @override
  String get videoEditorEffectSettingDate => 'Ngày';

  @override
  String get videoEditorEffectSettingDateFormat => 'Định dạng';

  @override
  String get videoEditorEffectSettingTime => 'Giờ';

  @override
  String get videoEditorEffectSettingLightShade => 'Tông sáng';

  @override
  String get videoEditorEffectSettingDarkShade => 'Tông tối';

  @override
  String get videoEditorEffectSettingRange => 'Phạm vi';

  @override
  String get videoEditorEffectSettingSoftness => 'Độ mềm';

  @override
  String get videoEditorEffectSettingShape => 'Hình dạng';

  @override
  String get videoEditorEffectSettingLoop => 'Vô cực';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Thêm emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Độ nghiêng';

  @override
  String get videoEditorEffectSettingStrength => 'Cường độ';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect theo nhịp';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel =>
      'Mở trình chỉnh sửa điều chỉnh';

  @override
  String get videoEditorTuneBrightness => 'Độ sáng';

  @override
  String get videoEditorTuneContrast => 'Độ tương phản';

  @override
  String get videoEditorTuneSaturation => 'Độ bão hòa';

  @override
  String get videoEditorTuneExposure => 'Phơi sáng';

  @override
  String get videoEditorTuneHue => 'Tông màu';

  @override
  String get videoEditorTuneTemperature => 'Nhiệt độ màu';

  @override
  String get videoEditorTuneTint => 'Sắc màu';

  @override
  String get videoEditorTuneFade => 'Mờ dần';

  @override
  String get videoEditorTuneHighlights => 'Vùng sáng';

  @override
  String get videoEditorTuneShadows => 'Vùng tối';

  @override
  String get videoEditorTuneVibrance => 'Độ sống động';

  @override
  String get videoEditorTuneSharpen => 'Độ sắc nét';

  @override
  String get videoEditorTuneColor => 'Màu';

  @override
  String get videoEditorTuneCurve => 'Đường cong';

  @override
  String get videoEditorTuneLightness => 'Độ chói';

  @override
  String get videoEditorTuneColorRed => 'Đỏ';

  @override
  String get videoEditorTuneColorOrange => 'Cam';

  @override
  String get videoEditorTuneColorYellow => 'Vàng';

  @override
  String get videoEditorTuneColorGreen => 'Lục';

  @override
  String get videoEditorTuneColorAqua => 'Xanh ngọc';

  @override
  String get videoEditorTuneColorBlue => 'Lam';

  @override
  String get videoEditorTuneColorPurple => 'Tím';

  @override
  String get videoEditorTuneColorMagenta => 'Hồng tím';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Vùng đen';

  @override
  String get videoEditorTuneCurveMidtones => 'Vùng trung';

  @override
  String get videoEditorTuneCurveWhites => 'Vùng trắng';

  @override
  String get videoEditorTuneChanged => 'Đã thay đổi';

  @override
  String get videoEditorAudioLabel => 'Âm thanh';

  @override
  String get videoEditorAddTitle => 'Thêm';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Mở thư viện';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Mở trình chỉnh sửa âm thanh';

  @override
  String get videoEditorCaptionsLabel => 'Phụ đề';

  @override
  String get videoEditorOpenCaptionsSemanticLabel =>
      'Mở trình chỉnh sửa phụ đề';

  @override
  String get videoEditorCaptionsStyleTab => 'Kiểu';

  @override
  String get videoEditorCaptionsCcOnly => 'Chỉ CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Người xem có thể bật và tắt phụ đề.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Phụ đề nằm cố định trong video và luôn hiển thị.';

  @override
  String get videoEditorCaptionsCueStart => 'Bắt đầu';

  @override
  String get videoEditorCaptionsCueEnd => 'Kết thúc';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Vị trí trong video';

  @override
  String get videoEditorCaptionsPresetCustom => 'Tùy chỉnh';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Kiểu tùy chỉnh';

  @override
  String get videoEditorCaptionsCustomApply => 'Áp dụng';

  @override
  String get videoEditorCaptionsCustomFont => 'Phông chữ';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Màu chữ';

  @override
  String get videoEditorCaptionsCustomBackground => 'Nền';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Màu nền';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Màu tô sáng';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Hiệu ứng';

  @override
  String get videoEditorCaptionsAnimationNone => 'Không có';

  @override
  String get videoEditorCaptionsAnimationFade => 'Mờ dần';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Nảy';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Phụ đề';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Đang nghe giọng nói…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Đang chuyển âm thanh của bạn thành gợi ý phụ đề.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Phụ đề đã sẵn sàng';

  @override
  String get videoEditorCaptionsNoSpeechTitle =>
      'Bọn mình không nghe thấy giọng nói nào';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Bạn vẫn có thể tự viết phụ đề.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Thiết bị này không có nhận diện giọng nói';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Bạn có thể tự viết phụ đề.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Nhận diện giọng nói chưa được cho phép';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Bật nó trong Cài đặt hoặc tự viết phụ đề.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Lần này phiên âm không thành công';

  @override
  String get videoEditorCaptionsFailedSubtitle => 'Bạn có thể tự viết phụ đề.';

  @override
  String get videoEditorCaptionsStartEmptyButton => 'Tự viết phụ đề';

  @override
  String get videoEditorCaptionsAddCue => 'Thêm phụ đề';

  @override
  String get videoEditorCaptionsCueTextHint => 'Nội dung phụ đề';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Xóa tất cả phụ đề';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'Xóa phụ đề?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Tất cả nội dung và thời điểm phụ đề sẽ mất.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel =>
      'Đóng trình chỉnh sửa phụ đề';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Xác nhận phụ đề';

  @override
  String get videoEditorCaptionsPresetTitle => 'Kiểu phụ đề';

  @override
  String get videoEditorCaptionsPresetSaved => 'Đã lưu';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Kiểu đã lưu';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Lưu kiểu hiện tại';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Chưa lưu gì cả. Tạo một kiểu tuỳ chỉnh, lưu vào đây rồi dùng lại diện mạo đó cho video tiếp theo.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Không tải được các kiểu bạn đã lưu.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Tên kiểu';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Lưu kiểu';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Lưu';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Đổi tên kiểu';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Đổi tên';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Xoá “$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Những phụ đề đang dùng kiểu này vẫn giữ nguyên diện mạo.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Áp dụng $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Tuỳ chọn khác cho $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Kéo để sắp xếp lại $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Đã lưu với tên “$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => 'Không lưu được kiểu.';

  @override
  String get videoEditorTitleStylesLabel => 'Kiểu';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Kiểu đã lưu cho chữ này';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Chưa lưu gì cả. Tạo kiểu chữ theo ý bạn, lưu vào đây rồi dùng lại diện mạo đó cho video tiếp theo.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Chữ đang dùng kiểu này vẫn giữ nguyên diện mạo.';

  @override
  String get videoEditorEffectStylesTitle => 'Kiểu hiệu ứng';

  @override
  String get videoEditorEffectStylesReadyMade => 'Có sẵn';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Video gia đình';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Phim câm';

  @override
  String get videoEditorEffectStyleDaydream => 'Mộng mơ';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Chiều hè';

  @override
  String get videoEditorEffectStyleClubNight => 'Đêm câu lạc bộ';

  @override
  String get videoEditorEffectStyleNeonRain => 'Mưa neon';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Đêm ma ám';

  @override
  String get videoEditorEffectStyleComicAction => 'Hành động truyện tranh';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'Lưu hiệu ứng của video này';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Áp dụng một kiểu sẽ thay thế các hiệu ứng của video này. Dùng Hoàn tác để lấy lại.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Hãy thêm một hiệu ứng vào video này trước, rồi lưu diện mạo đó ở đây.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Chưa lưu gì cả. Lưu bộ hiệu ứng của bạn vào đây và cho video tiếp theo cùng diện mạo chỉ với một chạm.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Video đang dùng kiểu này vẫn giữ nguyên hiệu ứng.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Cổ điển';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsPresetPop => 'Pop';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'Nảy';

  @override
  String get videoEditorCaptionsPresetMono => 'Mono';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Tiêu đề';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Máy đánh chữ';

  @override
  String get videoEditorCaptionsPresetMarker => 'Bút dạ';

  @override
  String get videoEditorCaptionsPresetScript => 'Thư pháp';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Thanh lịch';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bong bóng';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Đậm';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Mơ mộng';

  @override
  String get videoEditorCaptionsPresetOcean => 'Đại dương';

  @override
  String get videoEditorCaptionsPresetSunny => 'Nắng';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Chữ viết tay';

  @override
  String get videoEditorCaptionsPresetSerif => 'Serif';

  @override
  String get videoEditorCaptionsPresetStamp => 'Con dấu';

  @override
  String get videoEditorCaptionsPresetOutline => 'Viền chữ';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Tiêu điểm';

  @override
  String get videoEditorCaptionsPresetHype => 'Sôi động';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Tối giản';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Bút nhớ dòng';

  @override
  String get videoEditorCaptionsPresetGlow => 'Phát sáng';

  @override
  String get videoEditorCaptionsPresetComic => 'Truyện tranh';

  @override
  String get videoEditorCaptionsPresetCandy => 'Kẹo';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Điện ảnh';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Khung từ';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Từ nổi bật';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Hát theo';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Máy nhắc chữ';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Một từ';

  @override
  String get videoEditorCaptionsPresetTyping => 'Gõ chữ';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Vàng điện ảnh';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Mở trình chỉnh sửa chữ';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Mở trình chỉnh sửa vẽ';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Làm mờ hoặc pixel hóa một phần video';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Mở trình chỉnh sửa bộ lọc';

  @override
  String get videoEditorOpenStickerSemanticLabel =>
      'Mở trình chỉnh sửa nhãn dán';

  @override
  String get videoEditorAudioVisualizerLabel => 'Sóng nhạc';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Thêm sóng nhạc chuyển động theo âm thanh';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Màu sóng nhạc';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Thanh';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Gương';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Sóng';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Vòng tròn';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Giọng nói';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Khối';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Bong bóng';

  @override
  String get videoEditorAudioVisualizerAdd => 'Thêm sóng nhạc';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Mật độ';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Ít hơn';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Nhiều hơn';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Phản ứng';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Êm';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Sôi động';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Độ rộng thanh';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Mảnh';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Rộng';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Nhịp mẫu';

  @override
  String get videoEditorSaveDraftTitle => 'Lưu bản nháp của bạn?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Giữ các chỉnh sửa để làm sau, hoặc bỏ chúng và rời trình chỉnh sửa.';

  @override
  String get videoEditorSaveDraftButton => 'Lưu bản nháp';

  @override
  String get videoEditorDiscardChangesButton => 'Bỏ các thay đổi';

  @override
  String get videoEditorKeepEditingButton => 'Tiếp tục chỉnh sửa';

  @override
  String get videoEditorDeleteLayerDropZone => 'Vùng thả để xóa lớp';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Thả ra để xóa lớp';

  @override
  String get videoEditorDoneLabel => 'Xong';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Phát hoặc tạm dừng video';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Vị trí tách không hợp lệ. Cả hai clip phải dài ít nhất ${minDurationMs}ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Lưu clip đã chọn';

  @override
  String get videoEditorSaveClip => 'Lưu clip';

  @override
  String get videoEditorClipSavedSuccess => 'Đã lưu clip vào thư viện';

  @override
  String get videoEditorClipSaveFailed => 'Không lưu được clip';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Bộ chọn màu';

  @override
  String get videoEditorUndoSemanticLabel => 'Hoàn tác';

  @override
  String get videoEditorRedoSemanticLabel => 'Làm lại';

  @override
  String get videoEditorTextColorSemanticLabel => 'Màu chữ';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Căn chỉnh chữ';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Nền chữ';

  @override
  String get videoEditorTextDontWrap => 'Không xuống dòng';

  @override
  String get videoEditorTextWrapAtEdges => 'Xuống dòng ở mép';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Kiểu văn bản';

  @override
  String get videoEditorTextOutline => 'Viền';

  @override
  String get videoEditorTextOutlineThickness => 'Độ dày viền';

  @override
  String get videoEditorTextOutlineColor => 'Màu viền';

  @override
  String get videoEditorTextShadow => 'Bóng';

  @override
  String get videoEditorTextShadowStrength => 'Độ đậm của bóng';

  @override
  String get videoEditorTextShadowColor => 'Màu bóng';

  @override
  String get videoEditorTextLook => 'Hiệu ứng';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Vệt sáng';

  @override
  String get videoEditorTextLookHollow => 'Rỗng';

  @override
  String get videoEditorTextLookChrome => 'Crôm';

  @override
  String get videoEditorTextLookBreathe => 'Nhịp thở';

  @override
  String get videoEditorTextLookEclipse => 'Nhật thực';

  @override
  String get videoEditorTextLookOnFire => 'Bốc cháy';

  @override
  String get videoEditorTextLookGold => 'Vàng';

  @override
  String get videoEditorTextLookFillUp => 'Dâng đầy';

  @override
  String get videoEditorTextLookDrip => 'Nhỏ giọt';

  @override
  String get videoEditorTextLookPixel => 'Pixel';

  @override
  String get videoEditorTextLookJelly => 'Thạch';

  @override
  String get videoEditorTextLookZoomTrail => 'Vệt zoom';

  @override
  String get videoEditorTextLookSnowedIn => 'Phủ tuyết';

  @override
  String get videoEditorTextLookDancing => 'Nhảy múa';

  @override
  String get videoEditorTextLookScramble => 'Xáo chữ';

  @override
  String get videoEditorTextLookLava => 'Dung nham';

  @override
  String get videoEditorTextLookCodeRain => 'Mưa mã';

  @override
  String get videoEditorTextLookSplitFlap => 'Bảng lật';

  @override
  String get videoEditorTextLookEarthquake => 'Động đất';

  @override
  String get videoEditorTextLookShatter => 'Vỡ vụn';

  @override
  String get videoEditorTextLookCoinFlip => 'Đồng xu';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Treo dây';

  @override
  String get videoEditorTextLookRansomNote => 'Cắt báo';

  @override
  String get videoEditorTextLookMagnifier => 'Kính lúp';

  @override
  String get videoEditorTextLookLeopard => 'Da báo';

  @override
  String get videoEditorTextLookDiscoBall => 'Quả cầu disco';

  @override
  String get videoEditorTextLookSprayPaint => 'Sơn xịt';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Rơi rụng';

  @override
  String get videoEditorTextLookBlownAway => 'Gió cuốn';

  @override
  String get videoEditorTextLookGooglyEyes => 'Mắt lúc lắc';

  @override
  String get videoEditorTextLookLittleLegs => 'Chân nhỏ';

  @override
  String get videoEditorTextLookRedacted => 'Bôi đen';

  @override
  String get videoEditorTextLookClouds => 'Mây';

  @override
  String get videoEditorTextLookWordTiles => 'Ô chữ gỗ';

  @override
  String get videoEditorTextLookSparkler => 'Pháo bông que';

  @override
  String get videoEditorTextLookContourLines => 'Đường đồng mức';

  @override
  String get videoEditorTextLookSlotMachine => 'Máy quay số';

  @override
  String get videoEditorTextLookPopcorn => 'Bắp rang';

  @override
  String get videoEditorTextLookWhirlwind => 'Lốc xoáy';

  @override
  String get videoEditorTextLookParachutes => 'Nhảy dù';

  @override
  String get videoEditorTextLookStrength => 'Độ đậm của hiệu ứng';

  @override
  String get videoEditorTextLineHeight => 'Chiều cao dòng';

  @override
  String get videoEditorTextLetterSpacing => 'Giãn cách chữ';

  @override
  String get videoEditorTextBold => 'In đậm';

  @override
  String get videoEditorTextItalic => 'In nghiêng';

  @override
  String get videoEditorTextUnderline => 'Gạch chân';

  @override
  String get videoEditorTextStrikethrough => 'Gạch ngang';

  @override
  String get videoEditorTextUppercase => 'Viết hoa tất cả';

  @override
  String get videoEditorTextCurve => 'Uốn cong';

  @override
  String get videoEditorTextStyleFormat => 'Định dạng';

  @override
  String get videoEditorTextThickness => 'Độ dày';

  @override
  String get videoEditorTextStrength => 'Độ đậm';

  @override
  String get videoEditorTextStyleInUse => 'Đang dùng';

  @override
  String get videoEditorTextFillSolid => 'Đơn sắc';

  @override
  String get videoEditorTextFillGradient => 'Chuyển màu';

  @override
  String get videoEditorTextGradientPresets => 'Mẫu có sẵn';

  @override
  String get videoEditorTextGradientColors => 'Màu';

  @override
  String get videoEditorTextGradientAddColor => 'Thêm màu';

  @override
  String get videoEditorTextGradientRemoveColor => 'Xóa màu cuối';

  @override
  String get videoEditorTextGradientSunset => 'Hoàng hôn';

  @override
  String get videoEditorTextGradientOcean => 'Đại dương';

  @override
  String get videoEditorTextGradientRainbow => 'Cầu vồng';

  @override
  String get videoEditorTextGradientMint => 'Bạc hà';

  @override
  String get videoEditorTextGradientCandy => 'Kẹo ngọt';

  @override
  String get videoEditorTextGradientAurora => 'Cực quang';

  @override
  String get videoEditorTextGradientLeftToRight => 'Từ trái sang phải';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Từ trên trái xuống dưới phải';

  @override
  String get videoEditorTextGradientTopToBottom => 'Từ trên xuống dưới';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Từ trên phải xuống dưới trái';

  @override
  String get videoEditorTextGradientRightToLeft => 'Từ phải sang trái';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Từ dưới phải lên trên trái';

  @override
  String get videoEditorTextGradientBottomToTop => 'Từ dưới lên trên';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Từ dưới trái lên trên phải';

  @override
  String get videoEditorFontSemanticLabel => 'Phông chữ';

  @override
  String get videoEditorFontCategorySans => 'Không chân';

  @override
  String get videoEditorFontCategoryHeadline => 'Tiêu đề';

  @override
  String get videoEditorFontCategoryScript => 'Viết tay & thư pháp';

  @override
  String get videoEditorFontCategorySerif => 'Có chân';

  @override
  String get videoEditorFontCategoryEffect => 'Viền & hiệu ứng';

  @override
  String get videoEditorFontCategoryMono => 'Mono & công nghệ';

  @override
  String get videoEditorFontCategoryThemed => 'Theo chủ đề';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Hệ chữ khác';

  @override
  String get videoEditorStickerCategoryParty => 'Tiệc tùng & Âm nhạc';

  @override
  String get videoEditorStickerCategoryHands => 'Bàn tay & Khuôn mặt';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro & Công nghệ';

  @override
  String get videoEditorStickerCategoryTravel => 'Thể thao & Du lịch';

  @override
  String get videoEditorStickerCategorySigns => 'Biển báo';

  @override
  String get videoEditorStickerCategoryEveryday => 'Hằng ngày & Làm đẹp';

  @override
  String get videoEditorNoStickersFound => 'Không tìm thấy nhãn dán nào';

  @override
  String get videoEditorNoStickersAvailable => 'Không có nhãn dán nào';

  @override
  String get videoEditorFailedLoadStickers => 'Không tải được nhãn dán';

  @override
  String get videoEditorVoiceOverLabel => 'Lồng tiếng';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Bản ghi $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Ghi lồng tiếng';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Bắt đầu ghi';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Dừng ghi';

  @override
  String get videoEditorVoiceOverHint =>
      'Chạm để ghi. Thêm bao nhiêu bản tùy thích.';

  @override
  String get videoEditorCensorHint => 'Kéo qua phần bạn muốn ẩn.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bản ghi',
      one: '1 bản ghi',
      zero: 'Chưa có bản ghi nào',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Xóa bản ghi cuối';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'Cần quyền truy cập micro';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Cho phép truy cập micro để ghi lồng tiếng.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Mở cài đặt';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Đã bắt đầu ghi';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Đã lưu bản ghi';

  @override
  String get videoEditorVoiceOverTooLong => 'Bản ghi dài hơn video của bạn';

  @override
  String get videoEditorPlaySemanticLabel => 'Phát';

  @override
  String get videoEditorPauseSemanticLabel => 'Tạm dừng';

  @override
  String get videoEditorVolumeSemanticLabel => 'Điều chỉnh âm lượng';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Âm lượng $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Trượt để điều chỉnh';

  @override
  String get videoEditorDetachLabel => 'Tách rời';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Tách clip đã chọn khỏi timeline';

  @override
  String get videoEditorDetachTitle => 'Tách rời clip';

  @override
  String get videoEditorDetachDescription =>
      'Clip chuyển sang khung nền, bạn đặt nó ở đâu cũng được. Cái gì sẽ thay chỗ nó trên timeline?';

  @override
  String get videoEditorDetachReplaceRemove => 'Không gì cả';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Khép khoảng trống – mọi thứ phía sau bắt đầu sớm hơn.';

  @override
  String get videoEditorDetachReplaceColor => 'Màu';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Giữ một màu đặc đúng bằng thời lượng clip.';

  @override
  String get videoEditorDetachReplaceImage => 'Ảnh';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Chụp một tấm ảnh để giữ chỗ.';

  @override
  String get videoEditorDetachedClipLabel => 'Clip đã tách rời';

  @override
  String get videoEditorDetachProgressLabel => 'Đang tách clip của bạn…';

  @override
  String get videoEditorDetachFailed =>
      'Không tách được clip đó. Timeline của bạn vẫn nguyên.';

  @override
  String get videoEditorFreezeFrameLabel => 'Đóng băng';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Đóng băng khung hình tại đầu phát';

  @override
  String get videoEditorFreezeFrameProgressLabel =>
      'Đang đóng băng khung hình…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Không đóng băng được khung hình đó. Timeline của bạn vẫn nguyên.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Di chuyển đầu phát vào clip đã chọn để đóng băng một khung hình.';

  @override
  String get videoEditorDetachImagePickFailed => 'Không tải được ảnh đó.';

  @override
  String get videoEditorReattachLabel => 'Về timeline';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Đưa clip đã chọn trở lại timeline';

  @override
  String get videoEditorBackdropLabel => 'Nền';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Đổi phần nền đang giữ chỗ này';

  @override
  String get videoEditorBackdropTitle => 'Đổi nền';

  @override
  String get videoEditorBackdropDescription =>
      'Chỗ này giữ một ảnh tĩnh đúng bằng thời lượng clip bạn đã tách. Nó nên hiển thị gì?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Chọn một màu đặc, hoặc chỉnh lại màu đang có.';

  @override
  String get videoEditorBackdropImageDetail => 'Chụp ảnh mới để giữ chỗ.';

  @override
  String get videoEditorBackdropProgressLabel => 'Đang đổi nền…';

  @override
  String get videoEditorBackdropFailed =>
      'Không đổi được nền đó. Chỗ này vẫn giữ nền cũ.';

  @override
  String get videoEditorChromaKeyLabel => 'Mặt nạ màu';

  @override
  String get videoEditorChromaKeyTitle => 'Mặt nạ màu';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Thiết lập mặt nạ màu cho clip này';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Bỏ các thay đổi mặt nạ màu';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Áp dụng mặt nạ màu';

  @override
  String get videoEditorOpacityLabel => 'Độ mờ';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Đặt mức trong suốt cho lớp đã chọn';

  @override
  String get videoEditorBlendLabel => 'Hòa trộn';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Hòa trộn lớp đã chọn với video bên dưới';

  @override
  String get videoEditorBlendModeNormal => 'Bình thường';

  @override
  String get videoEditorBlendModeMultiply => 'Nhân';

  @override
  String get videoEditorBlendModeScreen => 'Màn hình';

  @override
  String get videoEditorBlendModeOverlay => 'Phủ';

  @override
  String get videoEditorBlendModeSoftLight => 'Ánh sáng dịu';

  @override
  String get videoEditorBlendModeDarken => 'Làm tối';

  @override
  String get videoEditorBlendModeLighten => 'Làm sáng';

  @override
  String get videoEditorBlendModeAdd => 'Cộng';

  @override
  String get videoEditorBlendModeDifference => 'Khác biệt';

  @override
  String get videoEditorShapeMaskLabel => 'Mặt nạ hình dạng';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Hiển thị mục đã chọn bên trong một hình';

  @override
  String get videoEditorShapeMaskHint =>
      'Kéo để di chuyển hình. Chụm hai ngón để đổi kích thước hoặc xoay, hoặc kéo tay nắm để kéo giãn.';

  @override
  String get videoEditorShapeMaskNone => 'Không';

  @override
  String get videoEditorShapeMaskCustom => 'Tùy chỉnh';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Chạm để đặt các điểm quanh vùng cần chọn.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Chạm vào điểm đầu tiên để khép kín hình.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Kéo một điểm để di chuyển. Kéo vòng tròn nhỏ để thêm điểm.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Xóa điểm';

  @override
  String get videoEditorShapeMaskCircle => 'Hình tròn';

  @override
  String get videoEditorShapeMaskRectangle => 'Hình chữ nhật';

  @override
  String get videoEditorShapeMaskHeart => 'Trái tim';

  @override
  String get videoEditorShapeMaskStar => 'Ngôi sao';

  @override
  String get videoEditorShapeMaskTriangle => 'Tam giác';

  @override
  String get videoEditorShapeMaskDiamond => 'Hình thoi';

  @override
  String get videoEditorShapeMaskHexagon => 'Lục giác';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Bong bóng';

  @override
  String get videoEditorShapeMaskLinear => 'Tuyến tính';

  @override
  String get videoEditorShapeMaskInvert => 'Đảo ngược';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Độ mềm';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Sắc nét';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Mềm';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Góc';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Vuông';

  @override
  String get videoEditorShapeMaskCornersRound => 'Bo tròn';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Thêm khung hình chính, di chuyển đầu phát, rồi mở lại mặt nạ để di chuyển, đổi kích thước, xoay hoặc làm mềm hình. Hình sẽ lướt từ khung hình chính này sang khung hình chính tiếp theo.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Chỉnh sửa khung hình chính của mặt nạ hình dạng';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Nền';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Tự động nhận diện';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Xanh lá';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Xanh dương';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Màu cần ẩn';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Mức độ';

  @override
  String get videoEditorChromaKeyAmountHint => 'Ẩn bao nhiêu phần màu đó';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Viền mềm';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Làm mềm phần cắt để tóc không bị răng cưa';

  @override
  String get videoEditorChromaKeySpillLabel => 'Khử ám màu';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Kéo sắc màu đó ra khỏi chủ thể của bạn';

  @override
  String get videoEditorChromaKeyFineTune => 'Tinh chỉnh';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Thay bằng';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Không gì cả';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Đen';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Màu';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Ảnh';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Clip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'Bất cứ thứ gì phía sau clip sẽ hiện xuyên qua.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Muốn thay nền? Một màu nổi bật hoặc bức tường trắng được chiếu sáng đều đều được, miễn là nó phủ kín khung hình và bạn không mặc màu đó.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Không tìm thấy một màu đồng đều nào quanh các cạnh khung hình. Hãy tự chọn màu nhé.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Đọc clip mất quá lâu. Thử Tự động nhận diện lại, hoặc tự chọn màu.';

  @override
  String get videoEditorChromaKeyTapToPick => 'Chạm vào màu bạn muốn xóa';

  @override
  String get videoEditorChromaKeyDetecting => 'Đang tìm màu cần xóa…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Chọn một clip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Thư viện của bạn đang trống. Lưu một clip trước đã, rồi dùng nó làm nền.';

  @override
  String get videoEditorChromaKeyImagePickFailed => 'Không tải được ảnh đó.';

  @override
  String get videoEditorChromaKeyRemove => 'Gỡ mặt nạ màu';

  @override
  String get videoEditorChromaKeyFailed =>
      'Không áp dụng được mặt nạ màu. Clip của bạn vẫn nguyên.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Không gỡ được mặt nạ màu. Clip của bạn vẫn nguyên.';

  @override
  String get videoEditorChromaKeyApplying => 'Đang áp dụng mặt nạ màu…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'Thiết bị này không hiển thị được bản xem trước trực tiếp. Cài đặt của bạn vẫn được áp dụng khi xuất.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Clip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Xóa';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => 'Xóa mục đã chọn';

  @override
  String get videoEditorStopMotionFramesPerImageLabel =>
      'Số khung hình mỗi ảnh';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count khung hình',
      one: '1 khung hình',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Khung hình';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count khung hình mỗi ảnh';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Khung hình stop-motion $position/$total';
  }

  @override
  String get videoEditorEditLabel => 'Sửa';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => 'Sửa mục đã chọn';

  @override
  String get videoEditorDuplicateLabel => 'Nhân bản';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Nhân bản mục đã chọn';

  @override
  String get videoEditorCombineLabel => 'Kết hợp';

  @override
  String get videoEditorSeparateLabel => 'Tách nét';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Tách hình vẽ thành từng nét';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Kết hợp các hình vẽ đã chọn thành một lớp';

  @override
  String get videoEditorSplitLabel => 'Tách';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => 'Tách clip đã chọn';

  @override
  String get videoEditorExtractAudioLabel => 'Tách âm thanh';

  @override
  String get videoEditorClipAudioTitle => 'Âm thanh clip';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Tách âm thanh khỏi clip và tắt tiếng bản gốc';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Không thể tách âm thanh: clip không có sẵn trên máy.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Không tách được âm thanh. Vui lòng thử lại.';

  @override
  String get videoEditorSpeedLabel => 'Tốc độ';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Đặt tốc độ phát cho clip đã chọn';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Đặt tốc độ phát cho âm thanh đã chọn';

  @override
  String get videoEditorReverseLabel => 'Đảo ngược';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Bật/tắt phát ngược cho clip đã chọn';

  @override
  String get videoEditorReverseProgressLabel =>
      'Một chút thôi, bọn mình đang đảo ngược clip của bạn';

  @override
  String get videoEditorTransformLabel => 'Biến đổi';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Cắt, xoay hoặc lật clip đã chọn';

  @override
  String get videoEditorTransformProgressLabel =>
      'Một chút thôi, bọn mình đang biến đổi clip của bạn';

  @override
  String get videoEditorTransformFailed =>
      'Không biến đổi được clip. Vui lòng thử lại.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Không thể biến đổi: clip không có sẵn trên máy.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Cắt, xoay hoặc lật khung hình đã chọn';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Chờ chút, chúng tôi đang biến đổi khung hình của bạn';

  @override
  String get videoEditorTransformFrameFailed =>
      'Không thể biến đổi khung hình. Vui lòng thử lại.';

  @override
  String get videoEditorTransformRotateLabel => 'Xoay';

  @override
  String get videoEditorTransformFlipLabel => 'Lật';

  @override
  String get videoEditorTransformResetLabel => 'Đặt lại';

  @override
  String get videoEditorTransformApplySemanticLabel => 'Áp dụng biến đổi';

  @override
  String get videoEditorTransformCancelSemanticLabel => 'Hủy biến đổi';

  @override
  String get videoEditorTransformPlayLabel => 'Phát';

  @override
  String get videoEditorTransformPauseLabel => 'Tạm dừng';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Không thể đảo ngược: clip không có sẵn trên máy.';

  @override
  String get videoEditorReverseFailed =>
      'Không đảo ngược được clip. Vui lòng thử lại.';

  @override
  String get videoEditorBoomerangLabel => 'Boomerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Bật/tắt boomerang cho clip đã chọn';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Biến các clip đã chọn thành một boomerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Một chút thôi, bọn mình đang tạo boomerang cho bạn';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Boomerang phát đoạn phim của bạn hai lần. Hãy cắt xuống còn $seconds giây hoặc ngắn hơn trước.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Không thể tạo boomerang: clip không có sẵn trên máy.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Đoạn phim gốc không còn nữa, nên clip này vẫn là boomerang.';

  @override
  String get videoEditorBoomerangFailed =>
      'Không tạo được boomerang. Vui lòng thử lại.';

  @override
  String get videoEditorStabilizeLabel => 'Chống rung';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Bật/tắt chống rung cho clip đã chọn';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Một chút thôi, bọn mình đang chống rung clip của bạn';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Phóng to nhẹ để khung hình ổn định hơn.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Một chút thôi, bọn mình đang khôi phục bản gốc';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Không thể chống rung: clip không có sẵn trên máy.';

  @override
  String get videoEditorStabilizeFailed =>
      'Không chống rung được clip. Vui lòng thử lại.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Đoạn phim gốc không còn nữa, nên clip này vẫn giữ chế độ chống rung.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Không tắt được chống rung. Vui lòng thử lại.';

  @override
  String get videoEditorSpeedSheetTitle => 'Tốc độ clip';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Tốc độ âm thanh';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Tốc độ $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Cố định';

  @override
  String get videoEditorSpeedModeCurve => 'Đường cong';

  @override
  String get videoEditorSpeedSmoothTitle => 'Quay chậm mượt';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Trộn các khung hình để quay chậm mượt mà. Chuyển động nhanh có thể để lại bóng mờ.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Làm clip chậm hơn 1× để làm mượt.';

  @override
  String get videoEditorSpeedCurveCustom => 'Tùy chỉnh';

  @override
  String get videoEditorSpeedCurveMontage => 'Montage';

  @override
  String get videoEditorSpeedCurveHero => 'Anh hùng';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Vào nhanh';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Ra nhanh';

  @override
  String get videoEditorSpeedCurveHint =>
      'Kéo một điểm lên để tăng tốc, xuống để chậm lại';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Điểm tốc độ $index/$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Phát trong $seconds giây';
  }

  @override
  String get videoEditorFadeLabel => 'Tăng giảm dần';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Đặt tăng dần và giảm dần cho âm thanh đã chọn';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Đặt hiện dần và mờ dần cho hiệu ứng đã chọn';

  @override
  String get videoEditorFadeSheetTitle => 'Tăng dần & giảm dần';

  @override
  String get videoEditorFadeInLabel => 'Tăng dần';

  @override
  String get videoEditorFadeOutLabel => 'Giảm dần';

  @override
  String get videoEditorDuckingLabel => 'Giảm tự động';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Giảm âm thanh đã chọn khi có người nói';

  @override
  String get videoEditorFitClipsLabel => 'Khớp clip';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Khớp các clip với âm thanh này';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Bỏ khóa các clip khỏi âm thanh này';

  @override
  String get videoEditorClipsFitToSound =>
      'Các clip đã khớp với âm thanh. Khi bạn cắt một clip, các clip khác sẽ tự điều chỉnh.';

  @override
  String get videoEditorClipsUnlockedFromSound =>
      'Đã bỏ khóa các clip khỏi âm thanh.';

  @override
  String get videoEditorClipsCannotFitSound =>
      'Quá nhiều clip cho âm thanh này.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Các clip đã khóa theo âm thanh này';

  @override
  String get videoEditorDuckingSheetTitle => 'Nhường chỗ cho giọng nói';

  @override
  String get videoEditorDuckingSwitchLabel => 'Giảm khi có người nói';

  @override
  String get videoEditorDuckingDescription =>
      'Nhỏ lại mỗi khi phần lồng tiếng nói, rồi trở lại như cũ.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Ghi âm lồng tiếng và âm thanh này sẽ nhỏ lại mỗi khi bạn nói.';

  @override
  String get videoEditorDuckingStrengthLabel => 'Giảm bao nhiêu';

  @override
  String get videoEditorVoiceEffectLabel => 'Giọng';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Thêm hiệu ứng giọng cho âm thanh đã chọn';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Hiệu ứng giọng';

  @override
  String get videoEditorVoiceEffectOriginal => 'Gốc';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Sóc chuột';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Trầm';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Tiếng vang';

  @override
  String get videoEditorVoiceEffectReverb => 'Reverb';

  @override
  String get videoEditorVoiceEffectTelephone => 'Điện thoại';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Loa phóng thanh';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Dưới nước';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Cao độ';

  @override
  String get videoEditorVoiceEffectOriginalDescription => 'Y như lúc thu';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Cao và the thé';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Trầm và uy lực';

  @override
  String get videoEditorVoiceEffectRobotDescription =>
      'Đều đều, như tiếng kim loại';

  @override
  String get videoEditorVoiceEffectEchoDescription =>
      'Vọng lại hết lần này đến lần khác';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Ngân vang như trong hội trường lớn';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Mỏng, như qua điện thoại cũ';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'To và rè';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Nghèn nghẹt và bồng bềnh';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Chậm, trầm và mơ màng';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Bớt tiếng ồn';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Loại bỏ tiếng xì, tiếng quạt và tiếng ồn trong phòng';

  @override
  String get videoEditorVoiceEffectApplying => 'Đang áp dụng hiệu ứng giọng';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Không thể đổi giọng. Hãy thử lại.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Thay đổi âm trầm, âm trung và âm cao của clip đã chọn';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Thay đổi âm trầm, âm trung và âm cao của âm thanh đã chọn';

  @override
  String get videoEditorEqualizerSheetTitle => 'Bộ chỉnh âm';

  @override
  String get videoEditorEqualizerVoice => 'Giọng rõ';

  @override
  String get videoEditorEqualizerBassy => 'Trầm hơn';

  @override
  String get videoEditorEqualizerBright => 'Sáng hơn';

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
  String get videoEditorEqualizerCurveHint => 'Kéo một điểm lên hoặc xuống';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Giảm $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Tăng $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Chuyển cảnh';

  @override
  String get videoEditorTransitionNone => 'Không có';

  @override
  String get videoEditorTransitionDissolve => 'Hòa tan';

  @override
  String get videoEditorTransitionFadeToBlack => 'Mờ về đen';

  @override
  String get videoEditorTransitionFadeToWhite => 'Mờ về trắng';

  @override
  String get videoEditorTransitionSlide => 'Trượt';

  @override
  String get videoEditorTransitionPush => 'Đẩy';

  @override
  String get videoEditorTransitionWipe => 'Quét';

  @override
  String get videoEditorTransitionZoomIn => 'Phóng to';

  @override
  String get videoEditorTransitionZoomOut => 'Thu nhỏ';

  @override
  String get videoEditorTransitionSpin => 'Xoay';

  @override
  String get videoEditorTransitionWhipPan => 'Lia nhanh';

  @override
  String get videoEditorTransitionBlur => 'Làm mờ';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Lóe sáng';

  @override
  String get videoEditorTransitionIris => 'Vòng tròn';

  @override
  String get videoEditorTransitionStretch => 'Kéo giãn';

  @override
  String get videoEditorTransitionLightLeak => 'Rò sáng';

  @override
  String get videoEditorTransitionClockWipe => 'Quét đồng hồ';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Quét chéo';

  @override
  String get videoEditorTransitionFlip => 'Lật';

  @override
  String get videoEditorTransitionCube => 'Khối lập phương';

  @override
  String get videoEditorTransitionInk => 'Mực';

  @override
  String get videoEditorTransitionGlass => 'Kính vỡ';

  @override
  String get videoEditorTransitionWave => 'Sóng nước';

  @override
  String get videoEditorTransitionSmoke => 'Khói';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Sửa chuyển cảnh';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Chuyển cảnh loop';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Sửa chuyển cảnh loop';

  @override
  String get videoEditorTransitionDuration => 'Thời lượng';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Đã rút ngắn để tránh chồng lấn chuyển cảnh bên cạnh.';

  @override
  String get videoEditorTransitionCurve => 'Đường cong';

  @override
  String get videoEditorTransitionDirection => 'Hướng';

  @override
  String get videoEditorTransitionDirectionLeft => 'Trái';

  @override
  String get videoEditorTransitionDirectionRight => 'Phải';

  @override
  String get videoEditorTransitionDirectionUp => 'Lên';

  @override
  String get videoEditorTransitionDirectionDown => 'Xuống';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'Lên trái';

  @override
  String get videoEditorTransitionDirectionUpRight => 'Lên phải';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'Xuống trái';

  @override
  String get videoEditorTransitionDirectionDownRight => 'Xuống phải';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Đường cong easing $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Hiệu ứng';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel => 'Sửa hiệu ứng lớp';

  @override
  String get videoEditorKeyframeAdd => 'Thêm khung hình chính';

  @override
  String get videoEditorKeyframeRemove => 'Xóa khung hình chính';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Đến khung hình chính tại $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Khung hình chính';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Chỉnh sửa khung hình chính của lớp';

  @override
  String get videoEditorKeyframesHint =>
      'Thêm khung hình chính, di chuyển đầu phát, rồi di chuyển, đổi kích thước hoặc xoay lớp. Lớp sẽ lướt từ khung hình chính này sang khung hình chính tiếp theo.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Thêm khung hình chính, di chuyển đầu phát, rồi kéo, phóng to hoặc xoay video. Video sẽ lướt từ khung hình chính này sang khung hình chính tiếp theo.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Di chuyển, phóng to và xoay clip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Đầu phát trong clip';

  @override
  String get videoEditorTrackLabel => 'Theo dõi';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Cho lớp đi theo thứ đang chuyển động';

  @override
  String get videoEditorTrackRegionHint =>
      'Đóng khung thứ mà lớp này sẽ đi theo';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel =>
      'Đổi kích thước khung';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Bắt đầu theo dõi';

  @override
  String get videoEditorTrackProgressLabel => 'Đang theo dõi suốt clip…';

  @override
  String get videoEditorTrackUnavailable => 'Không thể theo dõi trên clip này.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Không theo dõi được. Hãy đóng khung thứ gì đó có nhiều chi tiết hơn.';

  @override
  String get videoEditorTrackFailed =>
      'Theo dõi không thành công. Thử lại nhé.';

  @override
  String get videoEditorTrackLostPartway =>
      'Mất dấu giữa chừng. Từ đó lớp sẽ đứng yên.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Cho hiệu ứng đi theo thứ đang chuyển động';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Mất dấu giữa chừng. Từ đó hiệu ứng sẽ đứng yên.';

  @override
  String get videoEditorEffectFollowsFramed => 'Đang đi theo thứ bạn đã khoanh';

  @override
  String get videoEditorEffectStopFollowing => 'Ngừng đi theo';

  @override
  String get videoEditorLoopLabel => 'Căn chỉnh vòng lặp';

  @override
  String get videoEditorLoopSemanticLabel => 'Căn chỉnh vòng lặp';

  @override
  String get videoEditorLoopAlreadySmooth => 'Video này đã loop mượt rồi.';

  @override
  String get videoEditorLoopFailed => 'Không kiểm tra được loop. Thử lại nhé.';

  @override
  String get videoEditorLoopUnavailableTitle =>
      'Không thể căn chỉnh vòng lặp này';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Căn chỉnh vòng lặp khớp đoạn cuối video của bạn với đoạn đầu, để video lặp lại mà không bị giật thấy rõ.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Ở đây, hình cuối quá khác hình đầu. Tính năng này hoạt động tốt nhất khi video kết thúc giống như lúc bắt đầu.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Tính năng này cần các đoạn video đơn giản, không có chuyển cảnh, đường cong tốc độ, mặt nạ, khung hình chính, ảnh hay stop-motion.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Tính năng này chỉ dùng được cho video dài tối đa $seconds giây.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Chỉnh sửa gần nhất của bạn vẫn đang được xử lý. Hãy thử lại sau giây lát.';

  @override
  String get videoEditorKeyframeEffect => 'Hiệu ứng';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Chuyển động từ khung hình chính $from đến $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Xuất hiện';

  @override
  String get videoEditorLayerAnimationLeave => 'Biến mất';

  @override
  String get videoEditorLayerAnimationFade => 'Mờ dần';

  @override
  String get videoEditorLayerAnimationScale => 'Thu phóng';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Thu phóng từ';

  @override
  String get videoEditorLayerAnimationZoom => 'Phóng to';

  @override
  String get videoEditorLayerAnimationLoop => 'Lặp lại';

  @override
  String get videoEditorLayerAnimationWiggle => 'Lắc lư';

  @override
  String get videoEditorLayerAnimationBounce => 'Nảy';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Máy đánh chữ';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Từng từ';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Từng nét';

  @override
  String get videoEditorLayerAnimationPulse => 'Nhịp đập';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Thu nhỏ đến';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Độ nghiêng';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Độ cao';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Sang ngang';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Từ trên xuống';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Tùy chỉnh';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Chạm vào video tại nơi bạn muốn hiệu ứng trượt bắt đầu';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Chạm vào video tại nơi bạn muốn hiệu ứng trượt kết thúc';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Hoàn tất chỉnh sửa timeline';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Phát thử';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Tạm dừng nghe thử';

  @override
  String get videoEditorAudioUntitledSound => 'Âm thanh chưa đặt tên';

  @override
  String get videoEditorAudioUseSound => 'Dùng';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Mở chi tiết âm thanh';

  @override
  String get videoEditorAudioFileMissing =>
      'Tệp âm thanh không còn trên thiết bị';

  @override
  String get videoEditorAudioUntitled => 'Chưa đặt tên';

  @override
  String get videoEditorAudioAddAudio => 'Thêm âm thanh';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => 'Không có âm thanh nào';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Âm thanh sẽ xuất hiện ở đây khi nhà sáng tạo chia sẻ audio';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'Không tải được âm thanh';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Chọn đoạn âm thanh cho video của bạn';

  @override
  String get videoEditorAudioSnapToBeat => 'Bám theo nhịp';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nhịp',
    );
    return '$seconds giây · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Độ dài vòng lặp';

  @override
  String get videoEditorAudioCategoryCommunity => 'Cộng đồng';

  @override
  String get videoEditorAudioCategoryMySounds => 'Âm thanh của tôi';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Hiệu ứng âm thanh';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Công cụ tẩy';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Công cụ bút dạ';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Công cụ bút chì';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Công cụ neon';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Công cụ cầu vồng';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'Công cụ thư pháp';

  @override
  String get videoEditorTimelineLabel => 'Timeline';

  @override
  String get videoEditorVideoLabel => 'Video';

  @override
  String get videoEditorFeedPreviewContent =>
      'Tránh đặt nội dung sau những khu vực này.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Originals';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Không tải được ảnh động cho $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Không tải được một hiệu ứng trong video này. Bản xem trước sẽ phát mà không có hiệu ứng đó.';

  @override
  String get videoEditorLookBlocked =>
      'Một hiệu ứng trong video này không còn nữa nên sẽ không hiển thị.';

  @override
  String get videoEditorEffectUnsupported =>
      'Một hiệu ứng trong video này không hoạt động trên thiết bị này nên sẽ không hiển thị.';

  @override
  String get videoEditorStickersStill => 'Tĩnh';

  @override
  String get videoEditorStickersAnimated => 'Động';

  @override
  String get videoEditorStickersModeSemanticLabel => 'Nhãn dán tĩnh hoặc động';

  @override
  String get videoEditorStickerSearchHint => 'Tìm nhãn dán...';

  @override
  String get videoEditorInfoStickersTitle => 'Thông tin';

  @override
  String get videoEditorSocialStickersTitle => 'Xã hội';

  @override
  String get videoEditorSocialStickerMention => 'Nhắc đến';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Âm thanh';

  @override
  String get videoEditorSocialStickerMentionSample => 'tencuaban';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Chọn một người';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Người này được nhắc đến trong bài đăng của bạn và nhận thông báo.';

  @override
  String get videoEditorSocialStickerCrew => 'Hội';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first và $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count người khác',
      one: '+$count người khác',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Lan';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Minh';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Thêm người';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Xóa $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Kéo để sắp xếp lại $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => 'Thêm ít nhất hai người.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Một nhãn dán không chứa thêm người được nữa.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Mọi người trong đó được nhắc đến trong bài đăng của bạn và nhận thông báo.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Nhập hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Cũng được thêm vào hashtag của bài đăng.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Một dòng lời bài hát (không bắt buộc)';

  @override
  String get videoEditorSocialStickerLink => 'Liên kết';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Địa chỉ web';

  @override
  String get videoEditorSocialStickerLinkTitleHint =>
      'Tiêu đề (không bắt buộc)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Địa chỉ được thêm vào bài đăng của bạn.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'Đây chưa phải là địa chỉ web.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Danh sách phát';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'Mọi công thức của tôi';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Tiêu đề';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Chọn một trong các danh sách công khai của bạn. Người xem chạm vào nhãn dán để mở danh sách.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Chưa có danh sách công khai nào. Các danh sách bạn đặt công khai trên hồ sơ sẽ hiện ở đây.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Người xem không thấy danh sách riêng tư. Hãy đặt một danh sách thành công khai trên hồ sơ để chọn ở đây.';

  @override
  String get videoEditorSocialStickerChallenge => 'Thử thách';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Người xem chạm vào để mở thử thách và tham gia.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Tương tác';

  @override
  String get videoEditorSocialStickerCountdown => 'Đếm ngược';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Mùa hè';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Bạn đang đếm ngược đến điều gì?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Người xem thấy thời gian còn lại và có thể đặt lời nhắc.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Thời điểm đó đã qua. Chọn thời điểm mới nhé.';

  @override
  String get videoEditorSocialStickerRsvp => 'Tham gia';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Buổi trượt ván';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Có sự kiện gì?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Người xem có thể báo tham gia và nhận lời nhắc khi sự kiện bắt đầu.';

  @override
  String get videoEditorSocialStickerReply => 'Trả lời';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Người xem chạm vào để thấy bạn đang trả lời điều gì.';

  @override
  String get videoEditorSocialStickerPoll => 'Bình chọn';

  @override
  String get videoEditorSocialStickerQuiz => 'Đố vui';

  @override
  String get videoEditorSocialStickerSlider => 'Thanh trượt';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Cái nào?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Có';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Không';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine ra mắt năm…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'Bạn đói cỡ nào?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Đặt câu hỏi';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Câu trả lời $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Xóa câu trả lời $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Đánh dấu câu trả lời $number là đúng';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Thêm câu trả lời';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Người xem thấy kết quả sau khi bình chọn. Phiếu bầu là công khai.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Đánh dấu câu trả lời đúng. Người xem sẽ thấy sau khi chọn một đáp án.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Người xem kéo biểu tượng cảm xúc để trả lời và thấy mức trung bình.';

  @override
  String get videoEditorSocialStickerQuestion => 'Câu hỏi';

  @override
  String get videoEditorSocialStickerAddYours => 'Đến lượt bạn';

  @override
  String get videoEditorSocialStickerReplies => 'Phản hồi';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Hỏi mình bất cứ điều gì';

  @override
  String get videoEditorSocialStickerAddYoursSample =>
      'Khoe góc làm việc của bạn';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Phản hồi bằng video';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Câu hỏi của bạn';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Mọi người nên khoe gì?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Tiêu đề';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Câu trả lời sẽ đến với bạn dưới dạng tin nhắn riêng.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Người xem trả lời bằng video của riêng họ. Mỗi câu trả lời đều có hashtag này và liên kết về video của bạn.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Hiển thị những ai đã phản hồi video này bằng video. Người xem chạm vào để xem các phản hồi.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Ai có thể trả lời';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Mọi người';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Bạn bè';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Chỉ mình tôi';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Chỉ những người bạn theo dõi mới có thể tham gia. Người khác sẽ thấy nhãn dán khi đã có ai tham gia.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Nhãn dán chỉ hiển thị phản hồi bằng video từ những người bạn theo dõi. Người khác sẽ thấy nhãn dán khi một trong số họ đã phản hồi.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Chỉ bạn mới có thể tham gia. Người khác sẽ không thấy nhãn dán cho đến khi bạn tham gia.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Nhãn dán chỉ hiển thị phản hồi bằng video của chính bạn. Người khác sẽ không thấy nhãn dán cho đến khi bạn phản hồi.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Nhãn dán này nằm trong khung này để người xem có thể chạm vào';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nốt nhạc';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Đĩa than';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Băng cassette';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Bộ chỉnh âm';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Trình phát';

  @override
  String get videoEditorInfoStickerTime => 'Giờ';

  @override
  String get videoEditorInfoStickerDate => 'Ngày';

  @override
  String get videoEditorInfoStickerLocation => 'Địa điểm';

  @override
  String get videoEditorInfoStickerWeather => 'Thời tiết';

  @override
  String get videoEditorInfoStickerAltitude => 'Độ cao';

  @override
  String get videoEditorInfoStickerBattery => 'Pin';

  @override
  String get videoEditorInfoStickerStyleLight => 'Sáng';

  @override
  String get videoEditorInfoStickerStyleDark => 'Tối';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Xanh lá';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Viền';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Kỹ thuật số';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Kim';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Kính';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Vàng';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Đơn giản';

  @override
  String get videoEditorInfoStickerChangePlace => 'Đổi địa điểm';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Tìm kiếm địa điểm không khả dụng trên thiết bị này.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Lúc quay · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Bây giờ · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Hôm nay · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Đếm ngày';

  @override
  String get videoEditorInfoStickerSun => 'Mặt trời';

  @override
  String get videoEditorInfoStickerMoon => 'Mặt trăng';

  @override
  String get videoEditorInfoStickerRecTimer => 'Bộ đếm REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Phim';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Máy quay';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Ngày $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Ngày $day/$total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Ngày';

  @override
  String get videoEditorInfoStickerDayTotalLabel =>
      'Tổng số ngày (không bắt buộc)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Ghim';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Cờ';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Quả địa cầu';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Bản đồ';

  @override
  String get videoEditorInfoStickerMoonNew => 'Trăng non';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent =>
      'Trăng lưỡi liềm đầu tháng';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Bán nguyệt đầu tháng';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous =>
      'Trăng khuyết đầu tháng';

  @override
  String get videoEditorInfoStickerMoonFull => 'Trăng tròn';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous =>
      'Trăng khuyết cuối tháng';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Bán nguyệt cuối tháng';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent =>
      'Trăng lưỡi liềm cuối tháng';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Tìm thành phố hoặc địa điểm';

  @override
  String get videoEditorInfoStickerPlaceNoResults =>
      'Không tìm thấy địa điểm nào';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Không tìm được địa điểm. Thử lại nhé.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Video của bạn chỉ có tên địa điểm, không bao giờ có vị trí chính xác của bạn.';

  @override
  String get videoEditorInfoStickerLoading => 'Đang tải…';

  @override
  String get videoEditorInfoStickerLoadFailed => 'Không tải được. Thử lại nhé.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Dữ liệu từ MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Không có thời tiết cho video cũ hơn, nên đây là thời tiết hiện tại.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Nắng';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Đêm quang';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => 'Ít mây';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Nhiều mây';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Sương mù';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Mưa';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Mưa rào';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Tuyết';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Dông';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Thời gian theo múi giờ trên điện thoại của bạn.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Nhiệt độ';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Đơn vị';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Mức pin';

  @override
  String get videoEditorInfoStickerAdd => 'Thêm nhãn dán';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Chọn phông chữ';

  @override
  String get videoEditorFontUnknown => 'Không xác định';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Đầu phát phải nằm trong clip đã chọn để tách.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Cắt đầu';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Cắt cuối';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Kéo các tay cầm để điều chỉnh thời lượng clip';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Đang kéo clip $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Clip $index/$total, $duration giây';
  }

  @override
  String get videoEditorTimelineClipReorderHint => 'Nhấn giữ để sắp xếp lại';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Dời sang trái';

  @override
  String get videoEditorTimelineClipMoveRight => 'Dời sang phải';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Clip $index/$total, đã chọn';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Clip $index/$total, chưa chọn';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Chọn';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Chọn nhiều clip';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Chọn clip xong';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count clip',
      one: 'Đã chọn 1 clip',
      zero: 'Chưa chọn clip nào',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Chọn hình vẽ xong';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Xóa các hình vẽ đã chọn';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count hình vẽ',
      one: 'Đã chọn 1 hình vẽ',
      zero: 'Chưa chọn hình vẽ nào',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Chọn nhãn dán xong';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Xóa các nhãn dán đã chọn';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count nhãn dán',
      one: 'Đã chọn 1 nhãn dán',
      zero: 'Chưa chọn nhãn dán nào',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Kết hợp các nhãn dán đã chọn thành một lớp';

  @override
  String get videoEditorCopyStyleLabel => 'Sao chép kiểu';

  @override
  String get videoEditorPasteStyleLabel => 'Dán kiểu';

  @override
  String get videoEditorCopyClipStyleSemanticLabel =>
      'Sao chép kiểu của clip này';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Sao chép kiểu của lớp này';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Dán kiểu đã sao chép vào clip này';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Dán kiểu đã sao chép vào lớp này';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Dán kiểu đã sao chép vào các clip đã chọn';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Dán kiểu đã sao chép vào các lớp đã chọn';

  @override
  String get videoEditorStyleCopied => 'Đã sao chép kiểu';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Không dán được mặt nạ màu vào $count clip. Phần còn lại của kiểu đã được áp dụng.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count lớp',
      zero: 'Chưa chọn lớp nào',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Xóa các lớp đã chọn';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel => 'Chọn lớp xong';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => 'Chọn nhiều lớp';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nhãn dán',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Ghép';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Ghép các clip đã chọn';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Xóa các clip đã chọn';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Xóa các khung hình đã chọn';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Đảo ngược các khung hình đã chọn';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Nhân bản các khung hình đã chọn';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Video của bạn cần ít nhất ${seconds}s — hãy chụp thêm vài khung hình.';
  }

  @override
  String get videoEditorMergeProgressLabel =>
      'Một chút thôi, bọn mình đang ghép các clip của bạn';

  @override
  String get videoEditorMergeFailed =>
      'Không ghép được các clip. Vui lòng thử lại.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Một chút thôi, bọn mình đang ghép các ảnh của bạn thành clip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Không ghép được các ảnh đó thành clip. Timeline của bạn vẫn nguyên.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Một chút thôi, bọn mình đang tách clip của bạn thành các ảnh';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Không tách được clip đó thành các ảnh. Timeline của bạn vẫn nguyên.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Không tìm thấy các ảnh đó. Timeline của bạn vẫn nguyên.';

  @override
  String get videoEditorTimelineLongPressToDragHint => 'Nhấn giữ để kéo';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Timeline video';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes phút $seconds giây';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, đã chọn';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Đóng bộ chọn màu';

  @override
  String get videoEditorPickColorTitle => 'Chọn màu';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Xác nhận màu';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Chọn màu từ video';

  @override
  String get videoEditorEyedropperHint => 'Chạm và kéo để chọn màu';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => 'Dừng chọn màu';

  @override
  String get videoEditorHueSemanticLabel => 'Tông màu';

  @override
  String get videoEditorLevelSemanticLabel => 'Mức';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Kích thước cọ';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Cài đặt hoạt ảnh';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Hoạt ảnh';

  @override
  String get videoEditorDrawFrameModeLabel => 'Vẽ từng khung hình';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Mỗi hình vẽ hiện trong giây lát rồi hình tiếp theo thay thế, như một cuốn sách lật.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Độ dài khung hình';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Đến cuối';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Hiện các khung hình trước';

  @override
  String get videoEditorDrawOnionSkinOff => 'Tắt';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Khung $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Khung hình $current trên $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Khung hình trước';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Khung hình tiếp theo';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Đóng chi tiết bài đăng';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Đóng hộp thoại trợ giúp';

  @override
  String get videoMetadataGotItButton => 'Đã hiểu!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Đã đạt giới hạn 64KB. Bớt nội dung để tiếp tục.';

  @override
  String get videoMetadataExpirationLabel => 'Hết hạn';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Chọn thời gian hết hạn';

  @override
  String get videoMetadataScheduleLabel => 'Giờ đăng';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => 'Chọn giờ đăng';

  @override
  String get videoMetadataScheduleNow => 'Bây giờ';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Tối nay lúc $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Ngày mai lúc $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Chọn ngày và giờ';

  @override
  String get videoMetadataSchedulePickerTitle => 'Khi nào thì lên sóng?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Để cách ít nhất $minutes phút.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Cái đó cách hơn $days ngày. Chọn sớm hơn đi.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Lên lịch';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Lên lịch video này vào $time';
  }

  @override
  String get videoAudienceLabel => 'Đối tượng';

  @override
  String get videoAudienceEveryone => 'Mọi người';

  @override
  String get videoAudienceOnlyMe => 'Chỉ mình tôi';

  @override
  String get videoAudienceLocalHelp =>
      'Chỉ lưu vào Bản nháp trên thiết bị này. Chọn Mọi người để đăng.';

  @override
  String get videoAudiencePrivateHelp =>
      'Tải video lên, nhưng chỉ bạn xem được trên Divine. Bạn có thể đặt công khai sau.';

  @override
  String get privateVideoUploaded =>
      'Video của bạn đã được tải lên và chỉ bạn xem được. Trên hồ sơ của bạn, video có biểu tượng ổ khóa.';

  @override
  String get privateVideoHideTitle => 'Đặt video này ở chế độ riêng tư?';

  @override
  String get privateVideoHideMessage =>
      'Video sẽ biến mất khỏi bảng tin, tìm kiếm và hồ sơ công khai của bạn trên Divine. Lượt thích, bình luận và loop được giữ lại và sẽ trở lại nếu bạn công khai video lần nữa. Các bản sao bên ngoài Divine hoặc do người khác lưu có thể vẫn còn trên mạng.';

  @override
  String get privateVideoHideConfirm => 'Đặt riêng tư';

  @override
  String get privateVideoHidden =>
      'Giờ chỉ bạn xem được video này trên Divine. Trên hồ sơ của bạn, video có biểu tượng ổ khóa.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Video đã được ẩn trên Divine, nhưng tệp vẫn mở được bằng liên kết trực tiếp.';

  @override
  String get privateVideoFileOpenTitle => 'Tệp video vẫn còn mở';

  @override
  String get privateVideoFileOpenMessage =>
      'Bài đăng đã được ẩn, nhưng tệp vẫn phát được bằng liên kết trực tiếp.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Video này có thể chưa được ẩn hoàn toàn';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Người khác có thể vẫn xem được, hoặc mở tệp bằng liên kết trực tiếp. Nếu thử lại không được, hãy đợi vài phút.';

  @override
  String get privateVideoChangeFailed =>
      'Không đổi được người có thể xem video này. Hãy thử lại.';

  @override
  String get privateVideoLimitReached =>
      'Bạn đã đạt giới hạn video riêng tư. Hãy công khai bớt một video trước.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine không có video này nên không thể ẩn. Nếu bạn vừa đăng, hãy thử lại sau vài phút.';

  @override
  String get privateVideoShowTitle => 'Công khai video này?';

  @override
  String get privateVideoShowMessage =>
      'Mọi người lại xem được video, cùng lượt thích, bình luận và loop. Có thể mất tới 10 phút để video xuất hiện ở mọi nơi.';

  @override
  String get privateVideoPostMessage =>
      'Video sẽ được đăng ngay và mọi người đều xem được.';

  @override
  String get privateVideoShowConfirm => 'Công khai';

  @override
  String get privateVideoPublicAgain =>
      'Video của bạn đã công khai trở lại. Có thể mất tới 10 phút để video xuất hiện ở mọi nơi.';

  @override
  String get privateVideoNotice => 'Chỉ bạn xem được video này trên Divine.';

  @override
  String get privateVideoNotFound =>
      'Đây không phải là video riêng tư của bạn.';

  @override
  String get profilePrivateLabel => 'Riêng tư';

  @override
  String get profilePrivateLoadFailed =>
      'Không tải được video riêng tư của bạn';

  @override
  String get videoMetadataTitleLabel => 'Tiêu đề';

  @override
  String get videoMetadataDescriptionLabel => 'Mô tả';

  @override
  String get videoMetadataTagsLabel => 'Thẻ';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Xóa thẻ $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Thêm cảnh báo nội dung';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Chọn cảnh báo nội dung';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Chọn tất cả những gì áp dụng';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Luôn bật: video của bạn có hiệu ứng nhấp nháy';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Luôn bật: video của bạn nhấp nháy nhanh';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Đang kiểm tra video của bạn xem có nhấp nháy không…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Luôn bật: không thể kiểm tra video của bạn xem có nhấp nháy không';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Chúng tôi đã thêm cảnh báo ánh sáng nhấp nháy';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Video của bạn nhấp nháy đủ nhanh để có thể ảnh hưởng đến những người nhạy cảm với ánh sáng nhấp nháy.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Cho phép người khác lưu và dùng lại âm thanh của video này.';

  @override
  String get videoMetadataVideoReuseTitle =>
      'Cho phép người khác dùng video này';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Họ có thể thêm video vào clip của họ và đăng lên, kèm ghi công cho bạn.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Giấy phép của âm thanh này không cho phép sử dụng lại.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Video của bạn đã lên, nhưng âm thanh chưa đăng được. Chỉnh sửa video để chia sẻ âm thanh.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Thêm cộng tác viên';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Mời cộng tác viên';

  @override
  String get videoMetadataMutualFollowersSearchText =>
      'Người theo dõi lẫn nhau';

  @override
  String get videoMetadataInspiredByLabel => 'Thêm lấy cảm hứng từ';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'Đặt lấy cảm hứng từ';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Không thể tham chiếu nhà sáng tạo này.';

  @override
  String get videoMetadataPostDetailsTitle => 'Chi tiết bài đăng';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Đã lưu vào thư viện';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Không lưu được';

  @override
  String get videoMetadataGoToLibraryButton => 'Đi tới Thư viện';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => 'Nút lưu để làm sau';

  @override
  String get videoMetadataSavingVideoHint => 'Đang lưu video...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Lưu video vào bản nháp và $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Lưu video vào bản nháp. Chưa có video đã kết xuất nên không có bản sao trong $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Lưu để làm sau';

  @override
  String get videoMetadataPostSemanticLabel => 'Nút đăng';

  @override
  String get videoMetadataPublishVideoHint => 'Đăng video lên bảng tin';

  @override
  String get videoMetadataPostingVideoHint => 'Đang chuẩn bị video của bạn';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Cũng chia sẻ lên bảng tin của tôi';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Tắt sẽ giữ video này chỉ trong chuỗi bình luận.';

  @override
  String get videoMetadataFormNotReadyHint => 'Điền vào biểu mẫu để bật';

  @override
  String get videoMetadataPostButton => 'Đăng';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Mở màn hình xem trước bài đăng';

  @override
  String get videoMetadataShareTitle => 'Chia sẻ';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Chi tiết video';

  @override
  String get videoMetadataClassicDoneButton => 'Xong';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Phát thử';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Tạm dừng xem thử';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Đóng xem trước video';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Xóa';

  @override
  String get fullscreenFeedRemovedMessage => 'Video đã bị gỡ';

  @override
  String get fullscreenFeedEmptyMessage => 'Không còn gì để phát ở đây';

  @override
  String get settingsBadgesTitle => 'Huy hiệu';

  @override
  String get settingsBadgesSubtitle =>
      'Nhận giải thưởng và kiểm tra trạng thái huy hiệu đã phát.';

  @override
  String get badgesTitle => 'Huy hiệu';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Theo dõi cộng đồng';

  @override
  String get badgeSubscribedAction => 'Đang theo dõi cộng đồng';

  @override
  String get badgeAcceptedHoldersTitle => 'Những người trong cộng đồng này';

  @override
  String get badgeSubscriptionLoadError =>
      'Không thể tải các đăng ký huy hiệu của bạn. Hãy thử lại.';

  @override
  String get badgesLoadError => 'Không tải được huy hiệu';

  @override
  String get badgesUpdateError => 'Không cập nhật được huy hiệu';

  @override
  String get badgesAwardedEmptyTitle => 'Chưa có huy hiệu nào';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Khi ai đó trao cho bạn một huy hiệu Nostr, nó sẽ xuất hiện ở đây.';

  @override
  String get badgesStatusAccepted => 'Đã chấp nhận';

  @override
  String get badgesStatusNotAccepted => 'Chưa chấp nhận';

  @override
  String get badgesActionRemove => 'Gỡ';

  @override
  String get badgesActionAccept => 'Chấp nhận';

  @override
  String get badgesActionReject => 'Từ chối';

  @override
  String get badgesIssuedEmptyTitle => 'Chưa phát huy hiệu nào';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Huy hiệu bạn phát sẽ hiện trạng thái chấp nhận ở đây.';

  @override
  String get badgesIssuedNoRecipients =>
      'Không tìm thấy người nhận cho giải này.';

  @override
  String get badgesRecipientAcceptedStatus => 'Người nhận đã chấp nhận';

  @override
  String get badgesRecipientWaitingStatus => 'Đang chờ người nhận';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã ẩn ($count)',
      one: 'Đã ẩn (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Khôi phục';

  @override
  String get badgesHiddenSnackbar => 'Đã ẩn huy hiệu';

  @override
  String get badgesHiddenSnackbarUndo => 'Hoàn tác';

  @override
  String get badgesTabAwarded => 'Đã nhận';

  @override
  String get badgesTabCreated => 'Đã tạo';

  @override
  String get badgesTabIssued => 'Đã trao';

  @override
  String get badgesCreateAction => 'Huy hiệu mới';

  @override
  String get badgesCreatedEmptyTitle => 'Bạn chưa tạo huy hiệu nào';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Tạo một cái và trao cho người xứng đáng.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã trao cho $count người',
      one: 'Đã trao cho 1 người',
      zero: 'Chưa trao cho ai',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Huy hiệu mới';

  @override
  String get badgeEditorEditTitle => 'Sửa huy hiệu';

  @override
  String get badgeEditorNameLabel => 'Tên';

  @override
  String get badgeEditorNameHint => 'Kẻ cướp spotlight';

  @override
  String get badgeEditorIdentifierLabel => 'Định danh';

  @override
  String get badgeEditorIdentifierHelp =>
      'Đây là một phần địa chỉ của huy hiệu, nên nó cố định sau khi huy hiệu được tạo.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Bạn đã có một huy hiệu với định danh này. Hãy sửa cái đó — đăng ở đây sẽ thay thế nó.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Mỗi huy hiệu cần một định danh — hãy tự nhập nếu tên không điền giúp.';

  @override
  String get badgeEditorDescriptionLabel => 'Mô tả';

  @override
  String get badgeEditorDescriptionHint =>
      'Dành cho người cướp spotlight chỉ với một vòng lặp.';

  @override
  String get badgeEditorArtworkLabel => 'Hình ảnh';

  @override
  String get badgeEditorArtworkAdd => 'Thêm hình';

  @override
  String get badgeEditorArtworkReplace => 'Thay hình';

  @override
  String get badgeEditorArtworkError => 'Không tải lên được hình đó';

  @override
  String get badgeEditorArtworkRequired => 'Mỗi huy hiệu đều cần một hình ảnh.';

  @override
  String get badgeEditorArtworkRemove => 'Gỡ hình ảnh';

  @override
  String get badgeEditorArtworkSheetTitle => 'Hình ảnh huy hiệu';

  @override
  String get badgeDetailDeleteAction => 'Xoá huy hiệu';

  @override
  String get badgeDetailDeleteTitle => 'Xoá huy hiệu này?';

  @override
  String get badgeDetailDeleteBody =>
      'Thao tác này yêu cầu các relay bỏ huy hiệu và mọi lần trao mà bạn đã thực hiện. Relay có thể từ chối, và ai đã ghim nó vẫn giữ trên hồ sơ cho đến khi tự gỡ.';

  @override
  String get badgeDetailDeleteConfirm => 'Xoá';

  @override
  String get badgeEditorSaveAction => 'Đăng huy hiệu';

  @override
  String get badgeEditorSaveError => 'Không đăng được huy hiệu';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays không phản hồi, nên nếu đăng lúc này thì có thể ghi đè lên một huy hiệu mà chúng tôi không thấy. Chưa có gì được đăng. Thử lại hoặc xoá relay không phản hồi.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Relay của Divine không phản hồi, nên nếu đăng lúc này thì có thể ghi đè lên một huy hiệu mà chúng tôi không thấy. Chưa có gì được đăng. Thử lại sau giây lát.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Không kết nối được với relay nào của bạn, nên chưa có gì được đăng. Kiểm tra kết nối của bạn rồi thử lại.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Huy hiệu này không còn trên các relay của bạn, nên không có gì để cập nhật. Có thể nó đã bị xoá ở ứng dụng khác.';

  @override
  String get relaysManageAction => 'Quản lý relay';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays không phản hồi, nên chưa có gì thay đổi. Thử lại hoặc xoá relay không phản hồi.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Relay của Divine không phản hồi, nên chưa có gì thay đổi. Thử lại sau giây lát.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Không kết nối được với relay nào của bạn, nên chưa có gì thay đổi. Kiểm tra kết nối của bạn rồi thử lại.';

  @override
  String get badgeEditorLoadError => 'Không tải được huy hiệu này';

  @override
  String get badgeDetailTitle => 'Huy hiệu';

  @override
  String get badgeDetailMadeBy => 'Người tạo';

  @override
  String get badgeDetailWatchSeriesAction => 'Xem loạt video nổi bật';

  @override
  String get badgeDetailRecipientsTitle => 'Đã trao cho';

  @override
  String get badgeDetailNoRecipients => 'Chưa ai có huy hiệu này.';

  @override
  String get badgeDetailAwardAction => 'Trao huy hiệu này';

  @override
  String get badgeDetailEditAction => 'Sửa huy hiệu';

  @override
  String get badgeDetailShareAction => 'Chia sẻ';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Xem huy hiệu này trên Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Thu hồi huy hiệu';

  @override
  String get badgeDetailRevokeTitle => 'Thu hồi huy hiệu này?';

  @override
  String get badgeDetailRevokeBody =>
      'Thao tác này yêu cầu các relay bỏ lần trao mà bạn đã dành cho người này. Relay có thể từ chối, và nếu họ đã ghim huy hiệu thì nó vẫn nằm trên hồ sơ cho đến khi họ tự gỡ. Dù thế nào, họ cũng không được báo.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'Thao tác này yêu cầu các relay bỏ lần trao mà bạn đã dành cho chính mình, và gỡ huy hiệu khỏi hồ sơ của bạn. Nếu relay từ chối xoá, sẽ không có gì thay đổi.';

  @override
  String get badgeDetailRevokeConfirm => 'Thu hồi';

  @override
  String get badgeDetailRevokeSuccess => 'Đã thu hồi huy hiệu';

  @override
  String get badgeDetailBlockClaimantsAction => 'Chặn những người gắn huy hiệu';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Chặn những người gắn huy hiệu';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Không tải được những người gắn huy hiệu này';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Hiện chưa ai gắn huy hiệu này';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Chúng tôi không tìm thấy ai để chặn lúc này.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chặn $count tài khoản?',
      one: 'Chặn 1 tài khoản?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Thao tác này chặn $count tài khoản đang gắn huy hiệu này. Bài đăng của họ sẽ không xuất hiện trong bảng tin của bạn và họ sẽ không được thông báo.',
      one: 'Thao tác này chặn tài khoản đang gắn huy hiệu này. Bài đăng của họ sẽ không xuất hiện trong bảng tin của bạn và họ sẽ không được thông báo.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chặn $count tài khoản',
      one: 'Chặn 1 tài khoản',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Chặn người gắn huy hiệu sau này';

  @override
  String get badgeAutoBlockHelp =>
      'Thiết bị này kiểm tra người mới gắn huy hiệu khi bạn quay lại. Danh sách chặn được đồng bộ giữa các thiết bị. Tắt tùy chọn này trong mục An toàn sẽ giữ nguyên các lượt chặn hiện có.';

  @override
  String get badgeAutoBlockEnabled =>
      'Đã bật tính năng tự động chặn cho huy hiệu này.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Đã chặn những người gắn huy hiệu';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Không chặn được những người gắn huy hiệu';

  @override
  String get badgeDetailLoadError => 'Không tải được huy hiệu này';

  @override
  String get badgeDetailMissing =>
      'Chúng tôi không tìm thấy huy hiệu này trên relay nào.';

  @override
  String get badgeDetailActionError => 'Thao tác không thành công';

  @override
  String get badgeAwardTitle => 'Trao huy hiệu';

  @override
  String get badgeAwardPickAction => 'Chọn người';

  @override
  String get badgeAwardManualLabel => 'Hoặc dán khoá';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Chọn ít nhất một người.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trao cho $count người',
      one: 'Trao cho 1 người',
      zero: 'Trao huy hiệu',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Trao';

  @override
  String get badgeAwardToProfileAwarded => 'Đã trao';

  @override
  String get badgeAwardToProfileSuccess => 'Đã trao huy hiệu';

  @override
  String get profileBadgeAwardedBy => 'Trao bởi';

  @override
  String get profileBadgeRecipients => 'Người nhận';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count người nữa';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Huy hiệu $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Huy hiệu';

  @override
  String get profileBadgeFooterBody =>
      'Huy hiệu là những phần thưởng nhỏ mà bất kỳ ai cũng có thể tạo trên Nostr. Tặng một huy hiệu cho bạn bè, nhà sáng tạo, hoặc người đã làm bừng sáng ngày của bạn.';

  @override
  String get profileBadgeFooterLink => 'Tạo huy hiệu của riêng bạn';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Hướng dẫn gia đình';

  @override
  String get minorAccountReviewWelcomeTitle => 'Chưa đủ 16? Không sao cả.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'Bọn mình cần thêm một bước nữa';

  @override
  String get minorAccountReviewModerationBody =>
      'Bọn mình được yêu cầu xem xét kỹ hơn tài khoản này vì nó có thể thuộc về người dưới 16 tuổi. Quy trình này giữ riêng tư các bước tiếp theo và chỉ cho bạn con đường phù hợp với độ tuổi của mình.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Quy định không giống nhau ở mọi nơi';

  @override
  String get minorAccountReviewRulesBody =>
      'Các quốc gia và khu vực khác nhau có cách khác nhau với việc dùng mạng xã hội của thanh thiếu niên. Đó là lý do bọn mình đề nghị các gia đình chậm lại, kiểm tra thông tin, và cùng nhau chọn bước tiếp theo.';

  @override
  String get minorAccountReviewApproachTitle =>
      'Divine nghĩ về việc này thế nào';

  @override
  String get minorAccountReviewApproachBody =>
      'Bọn mình tin thói quen công nghệ lành mạnh đến từ việc dừng lại, suy ngẫm và hướng sự chú ý tới những điều tốt hơn, chứ không phải từ việc do thám trẻ em hay biến cha mẹ thành người giám sát hành lang. Nghiên cứu cũng ủng hộ điều đó.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Thêm cho gia đình';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Đọc chính sách trẻ em của Divine';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Ghé hướng dẫn gia đình Divine để có mẹo thực tế, công cụ trò chuyện và tài nguyên giúp thanh thiếu niên dùng mạng xã hội an toàn hơn.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Xem hướng dẫn và mẹo cho gia đình';

  @override
  String get minorAccountReviewFooter =>
      'Nếu bạn đủ 16 tuổi và bị đưa tới đây do nhầm lẫn, hãy liên hệ hỗ trợ Divine để một người thật xem xét.';

  @override
  String get minorAccountReviewTitle => 'Xem xét tài khoản';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Đang kiểm tra trạng thái tài khoản...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Vui lòng chờ trong khi bọn mình xác nhận trạng thái xem xét hiện tại của tài khoản này.';

  @override
  String get minorAccountReviewDefaultTitle => 'Cần xem xét tài khoản';

  @override
  String get minorAccountReviewDefaultBody =>
      'Bọn mình cần xem xét tài khoản này trước khi nó có thể dùng Divine bình thường.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Mã hồ sơ: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Mã hồ sơ';

  @override
  String get minorAccountReviewRestrictionsTitle => 'Những gì đang bị hạn chế';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Đăng và xuất bản đang tạm dừng';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Bình luận, thích, đăng lại và theo dõi đang tạm dừng';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Bắt đầu hoặc trả lời tin nhắn thường đang tạm dừng';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Hỗ trợ và tin nhắn kiểm duyệt của bạn vẫn khả dụng';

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
      'Mở tin nhắn kiểm duyệt';

  @override
  String get minorAccountReviewOpenReviewPage => 'Mở trang xem xét';

  @override
  String get minorAccountReviewCheckAgain => 'Kiểm tra lại';

  @override
  String get minorAccountReviewLogOut => 'Đăng xuất';

  @override
  String get minorAccountReviewNextStepTitle => 'Bước tiếp theo';

  @override
  String get minorAccountReviewNextStepBody =>
      'Mở trung tâm hỗ trợ hoặc tin nhắn kiểm duyệt của bạn nếu cần giúp với việc xem xét này.';

  @override
  String get minorAccountReviewInProgressTitle => 'Đang xem xét';

  @override
  String get minorAccountReviewInProgressBody =>
      'Bọn mình đã có đủ thông tin cần thiết. Đội ngũ của bọn mình đang xem xét hồ sơ này trước khi khôi phục quyền truy cập bình thường.';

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
  String get minorAccountReviewUnder13Title => 'Tài khoản dưới 13';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Nếu tài khoản này thuộc về người dưới 13, cha mẹ hoặc người giám hộ phải email $supportEmail kèm mã hồ sơ.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Bọn mình chưa thể cấp tài khoản cho bạn';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine không được xây cho trẻ dưới 13 và các quy định mạng xã hội trên thế giới buộc bọn mình phải tuân theo.\n\nNhiều thứ trên internet xúi bạn nói dối để có được thứ mình muốn, và bọn mình ghét điều đó. Đó là bài học sai cho cuộc sống, và bọn mình sẽ không dạy bạn điều đó ở đây.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Gia đình bạn có thể làm gì thay thế';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Cha mẹ hoặc người giám hộ có thể giữ tài khoản và đăng bài, và bạn hoàn toàn có thể xuất hiện trong video cùng họ. Bọn mình muốn các gia đình tận hưởng Divine theo cách phù hợp với họ.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Khi bạn tròn 13';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'Tùy quy định nơi bạn sống, bạn có thể quay lại và đăng ký tài khoản riêng. Trong trường hợp đó, nếu bạn từ 13 đến 15 tuổi, bạn sẽ cần sự đồng ý của cha mẹ hoặc người giám hộ.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Tại sao bọn mình không bảo bạn cứ bấm quay lại';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Phần lớn internet được thiết kế để thưởng cho những người nói bất cứ gì giúp họ qua được cổng. Bọn mình không thấy điều đó hay. Vâng, bạn có thể quay lại và nói mình lớn tuổi hơn thật, nhưng điều đó không trung thực, và bọn mình sẽ không hướng dẫn bạn nói dối để có được thứ mình muốn.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Bọn mình đang cố giúp người trẻ dùng Divine theo cách lành mạnh và tích cực cho họ và những người xung quanh. Bọn mình cũng phải tuân theo luật vốn khác nhau tùy nơi. Vì vậy, nếu bạn dưới 13, câu trả lời là hôm nay bạn chưa thể có tài khoản riêng.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Hướng dẫn hỗ trợ phụ huynh';

  @override
  String get minorAccountReviewErrorTitle =>
      'Bọn mình không tải được trạng thái xem xét tài khoản của bạn.';

  @override
  String get minorAccountReviewErrorBody => 'Vui lòng thử lại sau ít phút.';

  @override
  String get minorAccountReviewTryAgain => 'Thử lại';

  @override
  String get minorAccountReviewBackToReview => 'Quay lại Xem xét tài khoản';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Hỗ trợ phụ huynh';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Cha mẹ hoặc người giám hộ phải liên hệ Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'Với các tài khoản có khả năng dưới 13, bước tiếp theo là cha mẹ hoặc người giám hộ liên hệ qua email.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'Email hỗ trợ';

  @override
  String get minorAccountReviewCopySupportEmail => 'Sao chép email hỗ trợ';

  @override
  String get minorAccountReviewSupportEmailCopied => 'Đã sao chép email hỗ trợ';

  @override
  String get minorAccountReviewCopyCaseId => 'Sao chép mã hồ sơ';

  @override
  String get minorAccountReviewCaseIdCopied => 'Đã sao chép mã hồ sơ';

  @override
  String get minorAccountReviewUnavailable => 'Không khả dụng';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Nhờ cha mẹ hoặc người giám hộ ghi kèm mã hồ sơ và giải thích rằng họ đang liên hệ Divine về việc xem xét tài khoản này.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Xem xét tài khoản dưới 13 cho hồ sơ $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Chào đội hỗ trợ Divine,\n\nTôi là cha mẹ hoặc người giám hộ của một bé dưới 13 tuổi và tôi liên hệ Divine về hồ sơ xem xét tài khoản $caseId.\n\nCảm ơn.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Mô phỏng xem xét tài khoản vị thành niên';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Trạng thái hiện tại';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Bị hạn chế ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Đang hoạt động';

  @override
  String get devOptionsMinorReviewStateLoading => 'Đang tải...';

  @override
  String get devOptionsMinorReviewStateError => 'Lỗi khi tải trạng thái';

  @override
  String get devOptionsMinorReviewClearTitle => 'Xóa ghi đè mô phỏng';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Dùng lại trạng thái backend hoặc mặc định';

  @override
  String get devOptionsMinorReviewTeenTitle => 'Mô phỏng hồ sơ xem xét 13-15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Tài khoản bị hạn chế với đường liên hệ phụ huynh';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Mô phỏng hồ sơ hỗ trợ dưới 13';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Tài khoản bị hạn chế chỉ với hướng dẫn email phụ huynh';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Đã xóa mô phỏng xem xét tài khoản vị thành niên';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Đã bật mô phỏng hồ sơ hỗ trợ dưới 13';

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
      'Mô phỏng vị thành niên được bảo vệ';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Trạng thái hiện tại';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Vị thành niên được bảo vệ (13-15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Không được bảo vệ';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Đang tải…';

  @override
  String get devOptionsProtectedMinorStateError => 'Lỗi khi đọc trạng thái';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Không ghi đè (trạng thái tài khoản thật)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Ghi đè: ép được bảo vệ';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Ghi đè: ép không được bảo vệ';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Mô phỏng vị thành niên được bảo vệ (13-15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Ép trạng thái vị thành niên được bảo vệ để QA các biện pháp bảo vệ #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Mô phỏng không phải vị thành niên';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Ép không được bảo vệ (phủ định rõ ràng, khác với không ghi đè)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Xóa ghi đè';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Quay về trạng thái tài khoản thật do Keycast điều khiển';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Đã ép bật trạng thái vị thành niên được bảo vệ';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Đã ép tắt trạng thái vị thành niên được bảo vệ';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Đã xóa ghi đè vị thành niên được bảo vệ';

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
  String get commentsRecordVideoButtonLabel => 'Quay bình luận video';

  @override
  String get commentsOpenVideoLabel => 'Mở bình luận video';

  @override
  String get commentsMuteVideoReplyLabel => 'Tắt tiếng video phản hồi';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Bật tiếng video phản hồi';

  @override
  String get commentsOpenReplyParentLabel =>
      'Mở video mà nội dung này phản hồi';

  @override
  String get commentsReplyParentSectionTitle => 'Phản hồi';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Phản hồi $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Phản hồi video';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Tài khoản $platform đã xác minh: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Tài khoản đã xác minh';

  @override
  String get profileEditGetVerifiedCta => 'Được xác minh';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Liên kết tài khoản mạng xã hội của bạn để mọi người biết đó thật sự là bạn.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Ghé website: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Không mở được website';

  @override
  String get videoMetadataEditCoverTitle => 'Chỉnh sửa ảnh bìa';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel => 'Hủy thay đổi ảnh bìa';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Dùng khung hình đã chọn làm ảnh bìa video';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Tua video để chọn khung hình làm ảnh bìa';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Tập $number/$count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Cắt ở đây';

  @override
  String get videoEditorSeriesRemoveCut => 'Bỏ điểm cắt';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Điểm cắt giữa tập $first và tập $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Loạt 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Một phút, chia thành các tập';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Video Divine dài tối đa 6,3 giây, nên một phút của bạn được cắt thành các tập và đăng theo thứ tự thành một loạt. Muốn cắt khác? Hãy di chuyển hoặc thêm điểm cắt trong trình chỉnh sửa.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Tìm hoặc thêm thẻ';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Thêm thẻ để giúp mọi người khám phá video của bạn';

  @override
  String get videoMetadataTagsPickerNoResults => 'Không có thẻ phù hợp';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtag có thể dài tối đa $max ký tự.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Bạn có thể thêm tối đa $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Bạn có thể thêm tối đa $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hãy xóa bớt $count cái để có chỗ.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count/$max ký tự',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Thêm \"#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, từ một sticker trong video của bạn';
  }

  @override
  String get authUnder16Prefix => 'Chưa đủ 16? Không sao. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Đây là lý do';

  @override
  String get generalSettingsHoldToRecord => 'Giữ để quay';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Bắt đầu quay khi bạn nhấn giữ, dừng khi bạn thả ra';

  @override
  String get settingsBackUpRecordings => 'Sao lưu bản quay vào thư viện ảnh';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Lưu một bản sao của mỗi bản quay mới vào thư viện ảnh của bạn. Ứng dụng khác và bản sao lưu ảnh trên đám mây có thể thấy nó ở đó.';

  @override
  String get settingsMirrorFrontCamera => 'Lật gương camera trước';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Lưu clip từ camera trước đúng như bản xem trước hiển thị. Chữ trong khung hình sẽ bị ngược.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã đăng $count video lên hồ sơ của bạn',
      one: 'Đã đăng video lên hồ sơ của bạn',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Gửi tin nhắn';

  @override
  String get emojiPickerSearchHint => 'Tìm kiếm';

  @override
  String get emojiCategoryRecent => 'Gần đây';

  @override
  String get emojiCategorySmileys => 'Mặt cười & Con người';

  @override
  String get emojiCategoryAnimals => 'Động vật & Thiên nhiên';

  @override
  String get emojiCategoryFood => 'Đồ ăn & Thức uống';

  @override
  String get emojiCategoryActivities => 'Hoạt động';

  @override
  String get emojiCategoryTravel => 'Du lịch & Địa điểm';

  @override
  String get emojiCategoryObjects => 'Đồ vật';

  @override
  String get emojiCategorySymbols => 'Biểu tượng';

  @override
  String get emojiCategoryFlags => 'Cờ';

  @override
  String get videoEditorMarkerLabel => 'Đánh dấu';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Thêm đánh dấu timeline';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Xóa đánh dấu timeline';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Xóa đánh dấu tại đầu phát';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Xóa đánh dấu?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Thao tác này xóa đánh dấu khỏi timeline. Chỉnh sửa của bạn vẫn nguyên vẹn.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Tắt hoặc bật tiếng tất cả các rãnh';

  @override
  String get videoEditorSplitFailed => 'Tách thất bại. Vui lòng thử lại.';

  @override
  String get videoEditEditSubtitles => 'Chỉnh sửa phụ đề';

  @override
  String get subtitleEditorTitle => 'Chỉnh sửa phụ đề';

  @override
  String get subtitleEditorSave => 'Lưu';

  @override
  String get subtitleEditorProcessing =>
      'Phụ đề vẫn đang được tạo. Quay lại sau ít phút.';

  @override
  String get subtitleEditorNoSpeech =>
      'Không phát hiện giọng nói nào trong video này, nên không có gì để làm phụ đề.';

  @override
  String get subtitleEditorWriteOwn => 'Tự viết phụ đề';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Video này đã có phụ đề. Nếu bạn viết phụ đề mới, phụ đề cũ sẽ bị thay thế khi lưu.';

  @override
  String get subtitleEditorAddCue => 'Thêm một dòng';

  @override
  String get subtitleEditorRemoveCue => 'Xoá dòng này';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Hiện không phát được video, nhưng bạn vẫn có thể sửa phụ đề.';

  @override
  String get subtitleEditorPlayPreview => 'Phát video';

  @override
  String get subtitleEditorPausePreview => 'Tạm dừng video';

  @override
  String get subtitleEditorInvalidHint =>
      'Mỗi dòng cần có nội dung và thời điểm kết thúc sau lúc bắt đầu.';

  @override
  String get subtitleEditorLoadError => 'Không tải được phụ đề. Thử lại nhé.';

  @override
  String get subtitleEditorSaveSuccess => 'Đã cập nhật phụ đề';

  @override
  String get subtitleEditorSaveError => 'Không lưu được phụ đề. Thử lại nhé.';

  @override
  String get subtitleEditorRetry => 'Thử lại';

  @override
  String get subtitleEditorCueHint => 'Nội dung phụ đề';

  @override
  String get imageCropEditorRotateLabel => 'Xoay';

  @override
  String get imageCropEditorFlipLabel => 'Lật';

  @override
  String get imageCropEditorResetLabel => 'Đặt lại';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Hủy cắt';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Áp dụng cắt';

  @override
  String get imageCropEditorProcessing => 'Đang áp dụng cắt…';

  @override
  String get backgroundUploadNotificationTitle => 'Đang tải video lên';

  @override
  String get monetizationSettingsTitle => 'Hỗ trợ nhà sáng tạo';

  @override
  String get monetizationSettingsSubtitle => 'Thêm liên kết tip và đăng ký';

  @override
  String get monetizationSettingsIntroTitle => 'Chỉ liên kết ra ngoài';

  @override
  String get monetizationSettingsIntroBody =>
      'Thêm các điểm đến do nhà sáng tạo kiểm soát. Divine không bao giờ xử lý thanh toán hay mở khóa nội dung trong ứng dụng từ các liên kết này.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    return '$count liên kết đang hoạt động trên hồ sơ của bạn';
  }

  @override
  String get monetizationSettingsTipSection => 'Gửi tip';

  @override
  String get monetizationSettingsSubscriptionSection => 'Đăng ký / ủng hộ';

  @override
  String get monetizationSettingsSave => 'Lưu liên kết hỗ trợ';

  @override
  String get monetizationSettingsSaving => 'Đang lưu...';

  @override
  String get monetizationSettingsSaved => 'Đã cập nhật liên kết hỗ trợ';

  @override
  String get monetizationSettingsSaveFailed =>
      'Không lưu được liên kết hỗ trợ. Kiểm tra kết nối của bạn rồi thử lại.';

  @override
  String get monetizationSettingsErrorEmpty => 'Thêm tên định danh hoặc URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Liên kết đó trông không đúng lắm.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Dùng liên kết của nhà cung cấp này.';

  @override
  String get monetizationSettingsHintCashApp =>
      '\$cashtag hoặc liên kết cash.app';

  @override
  String get monetizationSettingsHintPayPal =>
      'Tên định danh hoặc liên kết PayPal.me';

  @override
  String get monetizationSettingsHintVenmo =>
      'Tên định danh hoặc liên kết Venmo';

  @override
  String get monetizationSettingsHintPatreon =>
      'Tên định danh hoặc liên kết Patreon';

  @override
  String get monetizationSettingsHintSubstack =>
      'Tên miền hoặc liên kết Substack';

  @override
  String get monetizationSettingsHintMedium =>
      'Tên định danh hoặc liên kết Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Slug hoặc liên kết Open Collective';

  @override
  String get profileSupportSheetTitle => 'Ủng hộ nhà sáng tạo này';

  @override
  String get profileSupportSheetBody =>
      'Các liên kết này mở bên ngoài Divine. Không có gì ở đây mở khóa nội dung trong ứng dụng.';

  @override
  String get profileSupportTipSection => 'Gửi tip';

  @override
  String get profileSupportSubscriptionSection => 'Đăng ký / ủng hộ';

  @override
  String get profileSupportButtonLabel => 'Ủng hộ';

  @override
  String get monetizationTipsSettingsTitle => 'Tip';

  @override
  String get monetizationTipsSettingsSubtitle => 'Thêm liên kết tip tùy chọn';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Chỉ tip tùy chọn';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Tip là quà tùy chọn giữa người dùng với nhau. Chúng không mở khóa nội dung, đăng ký, tính năng, thứ hạng, khả năng hiển thị hay quyền truy cập trong Divine.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    return '$count liên kết tip đang hoạt động trên hồ sơ của bạn';
  }

  @override
  String get monetizationTipsSettingsSave => 'Lưu liên kết tip';

  @override
  String get monetizationTipsSettingsSaved => 'Đã cập nhật liên kết tip';

  @override
  String get profileTipButtonLabel => 'Ủng hộ';

  @override
  String get profileTipSheetTitle => 'Tip nhà sáng tạo này';

  @override
  String get profileTipSheetBody =>
      'Tip mở bên ngoài Divine. Chúng là tùy chọn và không mở khóa nội dung, đăng ký, tính năng hay quyền truy cập trong Divine.';

  @override
  String get settingsStorageTitle => 'Dung lượng';

  @override
  String get settingsStorageUsedByDivine => 'Divine đang dùng';

  @override
  String get settingsStorageCacheLegend => 'Bộ nhớ đệm';

  @override
  String get settingsStorageOtherLegend => 'Ứng dụng khác và hệ thống';

  @override
  String get settingsStorageFreeLegend => 'Dung lượng trống';

  @override
  String get settingsStorageFreeUpSpace => 'Giải phóng dung lượng';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Giải phóng $size';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Clip và bản nháp của bạn vẫn được giữ.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Giải phóng $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Thao tác này xóa video đã lưu đệm, hình thu nhỏ và các tệp không còn được clip hay bản nháp nào sử dụng. Clip và bản nháp của bạn vẫn được giữ.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Giải phóng';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Đã giải phóng $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Bộ nhớ đệm video';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Video bạn xem được lưu một thời gian để lần sau phát ngay.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Tự động, tối đa $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Tối đa $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Khắc phục sự cố';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Kiểm tra clip hoặc đặt lại dữ liệu ứng dụng';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '$count clip không phát được';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Thiếu tệp video. Nhấn để xóa.';

  @override
  String settingsStorageTrashTitle(int count) {
    return '$count clip đã xóa';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Vẫn đang chiếm $size. Nhấn để dọn sạch thùng rác.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Bao gồm cả clip từ các tài khoản khác của bạn trên thiết bị này.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return '$count bản ghi không có trong thư viện của bạn';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return 'Đang dùng $size. Nhấn để xóa.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return 'Xóa $count bản ghi?';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Không clip hay bản nháp nào dùng các bản ghi này, nhưng đây vẫn là video của bạn. Xóa sẽ giải phóng $size. Không thể hoàn tác.',
      one:
          'Không clip hay bản nháp nào dùng bản ghi này, nhưng đây vẫn là video của bạn. Xóa sẽ giải phóng $size. Không thể hoàn tác.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Đã xóa bản ghi';

  @override
  String get settingsStorageChecking => 'Đang kiểm tra…';

  @override
  String get settingsStorageMeasuring => 'Đang đo…';

  @override
  String get settingsStorageContentSectionTitle => 'Clip và bản nháp của bạn';

  @override
  String get settingsStorageLibraryDescription =>
      'Kiểm tra các clip hỏng bị thiếu tệp video.';

  @override
  String get settingsStorageScanButton => 'Kiểm tra thư viện';

  @override
  String get settingsStorageLibraryHealthy => 'Không tìm thấy clip hỏng';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Đã xóa clip hỏng';

  @override
  String get settingsStorageError => 'Có gì đó không ổn';

  @override
  String get settingsStorageMaxVideoCacheLabel => 'Bộ nhớ đệm video tối đa';

  @override
  String get settingsStorageAutoCacheTitle => 'Tự động điều chỉnh dung lượng';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Thu nhỏ khi điện thoại của bạn đầy dần để giúp giữ dung lượng trống.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Dùng tối đa $size cho video';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Nhỏ hơn bình thường vì điện thoại của bạn sắp hết dung lượng';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count video';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => 'Xóa các clip hỏng?';

  @override
  String get settingsStorageRepairDescription =>
      'Nếu ứng dụng cứ bị lỗi hoặc chạy lạ, đặt lại dữ liệu cục bộ thường sẽ khắc phục được. Clip và bản nháp của bạn vẫn còn.';

  @override
  String get settingsStorageRepairButton => 'Đặt lại dữ liệu ứng dụng';

  @override
  String get settingsStorageRepairConfirmTitle => 'Đặt lại dữ liệu ứng dụng?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'Thao tác này xóa dữ liệu bảng tin đã lưu tạm và tệp tạm. Clip, bản nháp, cài đặt và phiên đăng nhập của bạn vẫn còn, nhưng sau đó bạn phải khởi động lại ứng dụng.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Sẽ xóa $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Đặt lại';

  @override
  String get settingsStorageRepairInProgress => 'Đang đặt lại…';

  @override
  String get settingsStorageRepairSuccess =>
      'Xong — khởi động lại ứng dụng để hoàn tất.';

  @override
  String get settingsStorageRepairFailure =>
      'Không đặt lại được tất cả. Thử lại sau khi khởi động lại.';

  @override
  String get nostrSettingsSignatureVerification => 'Xác minh chữ ký';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Chọn khi nào Divine kiểm tra chữ ký sự kiện của relay. ID sự kiện luôn được xác thực trước.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Tất cả relay';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'An toàn nhất. Xác minh chữ ký của mọi sự kiện relay.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted =>
      'Relay không tin cậy';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Bỏ qua kiểm tra cho các relay đã có trong nhóm cấu hình của bạn.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Relay không phải Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Tin tưởng relay Divine, xác minh phần còn lại.';

  @override
  String get settingsCrosspostingTitle => 'Đăng chéo';

  @override
  String get settingsCrosspostingSubtitle =>
      'Chia sẻ video của bạn lên các nền tảng khác';

  @override
  String get crosspostingSignInRequired =>
      'Đăng nhập bằng Divine để quản lý đăng chéo';

  @override
  String get crosspostingLoadFailed =>
      'Không tải được cài đặt đăng chéo của bạn';

  @override
  String get crosspostingNoPlatforms =>
      'Hiện chưa có nền tảng đăng chéo nào khả dụng';

  @override
  String get crosspostingRetry => 'Thử lại';

  @override
  String get crosspostingNotConnected => 'Chưa kết nối';

  @override
  String get crosspostingConnected => 'Đã kết nối';

  @override
  String get crosspostingNeedsReconnect => 'Cần kết nối lại';

  @override
  String get crosspostingConnect => 'Kết nối';

  @override
  String get crosspostingReconnect => 'Kết nối lại';

  @override
  String get crosspostingDisconnect => 'Ngắt kết nối';

  @override
  String get crosspostingModeOff => 'Tắt';

  @override
  String get crosspostingModeManual => 'Thủ công';

  @override
  String get crosspostingModeManualSubtitle => 'Bạn chọn cho từng video';

  @override
  String get crosspostingModeAutomatic => 'Tự động';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Các video sau sẽ tự đăng — chỉ những video bạn đăng sau khi bật cái này';

  @override
  String get crosspostingNotConnectedError =>
      'Kết nối nền tảng này trước đã để đổi cách nó đăng.';

  @override
  String get crosspostingGenericError => 'Có gì đó không ổn. Thử lại nhé.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Trang đăng nhập không phản hồi. Nếu bạn đã kết nối xong ở đó, hãy làm mới — tài khoản của bạn có thể đã được liên kết rồi.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return 'Đã kết nối $platform';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Không kết nối được $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Kết nối đã bị hủy trên $platform';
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
      'Người ủng hộ được mở khóa thêm các bộ nhãn dán cho video và tin nhắn.';

  @override
  String get supporterJoinLabel => 'Trở thành người ủng hộ';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name là $badge';
  }

  @override
  String get supporterLightboxBadge => 'Người ủng hộ Divine';

  @override
  String get supporterLightboxBody =>
      'Ủng hộ ứng dụng độc lập vì một internet cởi mở và sáng tạo hơn.';

  @override
  String get supporterLightboxBenefitIndependent => 'Giúp Divine luôn độc lập';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Hỗ trợ những tính năng mới thú vị';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Tiếp sức cho cộng đồng sáng tạo hơn';

  @override
  String get supporterLightboxMaybeLater => 'Để sau';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Người ủng hộ Divine';

  @override
  String get supporterTileSubtitle =>
      'Ủng hộ Divine bằng gói đăng ký tùy chọn.';

  @override
  String get supporterHeroTitle => 'Giữ Divine hoạt động';

  @override
  String get supporterActiveBadge =>
      'Bạn là Người ủng hộ Divine. Cảm ơn bạn đã giữ cho điều này tiếp tục.';

  @override
  String get supporterPreparingCheckout => 'Đang chuẩn bị thanh toán…';

  @override
  String get supporterPurchasePending =>
      'Giao dịch mua của bạn đang chờ phê duyệt.';

  @override
  String get supporterPurchaseConfirming => 'Đang xác nhận sự ủng hộ của bạn…';

  @override
  String get supporterStoreChecking => 'Đang kiểm tra cửa hàng…';

  @override
  String get supporterUnavailable =>
      'Gói đăng ký ủng hộ hiện không khả dụng ở đây.';

  @override
  String get supporterStoreNotInThisBuild =>
      'Trong phiên bản Divine này, gói thành viên chỉ có qua Google Play hoặc App Store. Những cách khác để ủng hộ Divine sắp ra mắt.';

  @override
  String get supporterPricePerMonth => 'mỗi tháng';

  @override
  String get supporterPricePerYear => 'mỗi năm';

  @override
  String supporterSavePercent(String percent) {
    return 'Tiết kiệm $percent';
  }

  @override
  String get supporterRestorePurchases => 'Khôi phục giao dịch mua';

  @override
  String get supporterTermsOfUse => 'Điều khoản sử dụng';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Các gói sẽ tự động gia hạn với mức giá hiển thị cho đến khi bạn hủy. Bạn có thể hủy bất cứ lúc nào trong phần cài đặt gói đăng ký của App Store, ít nhất 24 giờ trước kỳ gia hạn tiếp theo.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Các gói sẽ tự động gia hạn với mức giá hiển thị cho đến khi bạn hủy. Bạn có thể hủy bất cứ lúc nào trong phần cài đặt gói đăng ký của Google Play, ít nhất 24 giờ trước kỳ gia hạn tiếp theo.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Gói Người ủng hộ đã bao gồm Divine Confirmation. Sau khi trở thành Người ủng hộ, hãy hủy gói Divine Confirmation riêng trong phần cài đặt của App Store để không bị tính phí cả hai gói.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Gói Người ủng hộ đã bao gồm Divine Confirmation. Sau khi trở thành Người ủng hộ, hãy hủy gói Divine Confirmation riêng trong phần cài đặt của Google Play để không bị tính phí cả hai gói.';

  @override
  String get supporterDismissError => 'Bỏ qua lỗi';

  @override
  String get supporterErrorStoreUnavailable =>
      'Cửa hàng không khả dụng trên thiết bị này.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Giao dịch mua không hoàn tất. Bạn không bị trừ tiền.';

  @override
  String get supporterErrorOfferChanged =>
      'Giá hoặc ưu đãi đã thay đổi trước khi bạn thanh toán. Bạn không bị trừ tiền. Hãy xem lại các gói và thử lại.';

  @override
  String get supporterErrorPurchasePending =>
      'Giao dịch mua của bạn đang chờ phê duyệt.';

  @override
  String get supporterErrorRestoreFailed =>
      'Không tìm thấy gói đăng ký ủng hộ nào để khôi phục.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Giao dịch mua này thuộc về một tài khoản Divine khác.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine hiện không xác nhận được trạng thái người ủng hộ.';

  @override
  String get supporterErrorUnknown => 'Có gì đó không ổn. Vui lòng thử lại.';

  @override
  String get profileNotifyBellOff => 'Nhận thông báo về vine mới';

  @override
  String get profileNotifyBellOn => 'Ngừng thông báo về vine mới';

  @override
  String get profileNotifyUpdateFailed => 'Không lưu được. Thử lại nhé?';

  @override
  String get savedSoundYourLabel => 'Nhãn của bạn';

  @override
  String get savedSoundAddHashtags => 'Thêm hashtag';

  @override
  String get savedSoundDeviceOnly => 'Đã lưu trên thiết bị này';

  @override
  String get savedSoundDetailsRetry =>
      'Không lưu được các chi tiết đó. Chạm để thử lại.';

  @override
  String get savedSoundFallbackTitle => 'Âm thanh đã lưu';

  @override
  String get savedSoundPreviewAction => 'Nghe thử âm thanh';

  @override
  String get savedSoundEditAction => 'Chỉnh sửa chi tiết âm thanh';

  @override
  String get savedSoundRemoveAction => 'Gỡ âm thanh đã lưu';

  @override
  String get savedSoundOpenAction => 'Mở âm thanh';

  @override
  String get savedSoundReuseUnavailable =>
      'Không còn dùng được trong video mới';

  @override
  String get savedSoundClearHashtagFilter => 'Xóa bộ lọc hashtag';

  @override
  String get soundAllowRemix => 'Cho phép người khác remix âm thanh này';

  @override
  String get soundReuseUnavailable => 'Hiện chưa thể remix âm thanh này.';

  @override
  String get soundPublicCredit => 'Ghi công âm thanh công khai';

  @override
  String get soundCreditRequired =>
      'Thêm ghi công âm thanh công khai trước khi đăng.';

  @override
  String get soundSharedAs => 'Chia sẻ dưới dạng';

  @override
  String get soundOwnWork => 'Tôi tạo ra âm thanh này';

  @override
  String soundCreatorBy(String creator) {
    return 'Bởi $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Chia sẻ bởi $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Cho phép remix';

  @override
  String get soundCreditOnly => 'Chỉ ghi công';

  @override
  String get soundCreditTitleLabel => 'Tên âm thanh';

  @override
  String get soundCreditCreatorLabel => 'Người tạo';

  @override
  String get soundCreditSourceUrlLabel => 'URL nguồn';

  @override
  String get soundCreditPublicHashtagsLabel => 'Hashtag công khai';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => 'Hủy chọn thẻ';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Áp dụng các thẻ đã chọn';

  @override
  String get userPickerCancelSemanticLabel => 'Hủy chọn người dùng';

  @override
  String get userPickerConfirmSemanticLabel => 'Xác nhận người dùng đã chọn';

  @override
  String get userPickerClearSelectionSemanticLabel => 'Xóa lựa chọn người dùng';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Hủy chọn cảnh báo nội dung';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Áp dụng các cảnh báo nội dung đã chọn';

  @override
  String get videoEditorCloseEditorSemanticLabel =>
      'Đóng trình chỉnh sửa video';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Tiếp tục đến chi tiết bài đăng';

  @override
  String get videoEditorWatermarkLabel => 'Watermark';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Hủy thay đổi trong $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Áp dụng thay đổi trong $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Xóa âm thanh';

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
  String get verifyTitle => 'Tài khoản đã xác minh';

  @override
  String get verifySignedOutMessage =>
      'Đăng nhập để liên kết tài khoản của bạn.';

  @override
  String get verifyIntro =>
      'Liên kết những tài khoản bạn đã có, để mọi người biết đúng là bạn.';

  @override
  String get verifyLoadFailed => 'Không tải được các liên kết của bạn.';

  @override
  String get verifyRetry => 'Thử lại';

  @override
  String get verifyLinkedSectionTitle => 'Đã liên kết';

  @override
  String get verifyVerifierUnreachable =>
      'Không liên hệ được dịch vụ xác minh, nên tất cả hiện là chưa kiểm tra.';

  @override
  String get verifyAddSectionTitle => 'Thêm tài khoản';

  @override
  String get verifyAllPlatformsLinked =>
      'Bạn đã liên kết mọi nền tảng chúng tôi hỗ trợ.';

  @override
  String get verifyStatusVerified => 'Đã xác minh';

  @override
  String get verifyStatusUnverified => 'Chưa xác minh';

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
      'Nhận dấu xác nhận trên hồ sơ để hiển thị các tài khoản bạn đã liên kết. Liên kết tài khoản bằng cách đăng nhập vào từng tài khoản.';

  @override
  String get verifyConfirmationIncludedTitle => 'Các tính năng đi kèm';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Dấu xác nhận trên hồ sơ của bạn';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Liên kết tài khoản bằng cách đăng nhập';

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
  String get verifyGetConfirmation => 'Nhận Divine Confirmation';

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
    return 'Hủy liên kết tài khoản $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Hủy liên kết $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity sẽ không còn hiển thị trên hồ sơ của bạn. Bạn có thể liên kết lại sau, nhưng sẽ phải đăng nhập lại hoặc đăng một bằng chứng mới.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Hủy liên kết';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Liên kết tài khoản $platform của bạn';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Một chạm';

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
    return 'Đăng nhập $platform, phần còn lại để chúng tôi lo. Không đăng gì cả.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Tiếp tục với $platform';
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
  String get verifyConnectProofTitle => 'Hoặc đăng một bằng chứng';

  @override
  String get verifyConnectProofExplainer =>
      'Đăng npub của bạn trên tài khoản đó, rồi dán liên kết tới bài đăng.';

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
  String get verifyNpubLabel => 'npub của bạn';

  @override
  String get verifyCopyNpubSemanticLabel => 'Sao chép npub của bạn';

  @override
  String get verifyNpubCopied => 'Đã sao chép npub';

  @override
  String get verifyIdentityLabel => 'Tên tài khoản';

  @override
  String get verifyProofLabel => 'Liên kết tới bài đăng';

  @override
  String get verifyConnectProofCta => 'Kiểm tra và liên kết';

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
      'Không liên hệ được dịch vụ xác minh. Thử lại sau chút.';

  @override
  String get verifyErrorOauthFailed => 'Chưa xong. Thử lại lần nữa nhé.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Nhập handle của bạn trước đã.';

  @override
  String get verifyErrorPublishFailed =>
      'Đã xác minh, nhưng không relay nào nhận cập nhật. Thử lại.';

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
      'Đăng nhập một chạm chưa được thiết lập cho mục này. Dùng bằng chứng bên dưới.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Tạo một gist công khai với npub của bạn ở tệp đầu tiên, rồi dán liên kết gist.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Đăng npub của bạn trong kênh Discord mà bot của chúng tôi đọc được, rồi dán liên kết tin nhắn. Lời mời máy chủ không chứng minh được gì.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Đăng npub của bạn từ tài khoản đó, rồi dán liên kết tới tweet.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Đăng npub của bạn từ tài khoản đó, rồi dán liên kết. Tên tài khoản phải kèm máy chủ — mastodon.social/@example, không chỉ example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Cái được liên kết là kênh, không phải tài khoản Telegram của bạn. Kênh cần liên kết công khai trước (Telegram tạo kênh mới ở chế độ riêng tư). Đăng npub ở đó rồi dán liên kết tin nhắn.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Đã đăng nhập ở trên? Không cần gì thêm. Nếu chưa, đăng npub và dán liên kết bài đăng.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Đặt npub của bạn vào chú thích video, rồi dán liên kết video đó.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Đặt npub của bạn vào mô tả video, rồi dán liên kết video đó.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return 'Đã liên kết $platform.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'Đó là kênh riêng tư hoặc lời mời. Hãy đặt liên kết công khai cho kênh, rồi dán liên kết tin nhắn.';

  @override
  String get verifyErrorRemoveFailed => 'Không hủy liên kết được. Thử lại nhé.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Chúng tôi không đọc được các liên kết hiện tại của bạn, nên không thay đổi gì cả. Kiểm tra kết nối rồi thử lại.';

  @override
  String get verifyChannelLabel => 'Tên kênh';

  @override
  String get verifyHowItWorksTitle => 'Cái này hoạt động thế nào?';

  @override
  String get verifyHowItWorksIntro =>
      'Hãy hình dung như một cái bắt tay giữa hai tài khoản:';

  @override
  String get verifyHowItWorksYourSide =>
      'Hồ sơ Divine của bạn nói: “Tôi là @example trên Twitter.”';

  @override
  String get verifyHowItWorksOtherSide =>
      'Tài khoản Twitter của bạn xác nhận: “Đúng, hồ sơ Divine đó là của tôi.”';

  @override
  String get verifyHowItWorksBothSides =>
      'Chúng tôi kiểm tra cả hai phía. Khớp nhau là bạn được xác minh. Không ai giả được — tên và ảnh thì sao chép được, đăng từ tài khoản thật của bạn thì không.';

  @override
  String get verifyHowItWorksOwnership =>
      'Các liên kết nằm trên chính danh tính Nostr của bạn, nên bạn có thể gỡ chúng ở đây bất cứ lúc nào.';

  @override
  String get generalSettingsSectionIdentity => 'Danh tính';

  @override
  String get libraryFilterAll => 'Tất cả';

  @override
  String get libraryFilterArchive => 'Lưu trữ';

  @override
  String get libraryFilterDeleted => 'Đã xoá';

  @override
  String get libraryCategoryNewChipLabel => 'Mới';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Tạo danh mục';

  @override
  String get libraryCategoryCreateTitle => 'Danh mục mới';

  @override
  String get libraryCategoryCreateAction => 'Tạo';

  @override
  String get libraryCategoryRenameTitle => 'Đổi tên danh mục';

  @override
  String get libraryCategoryRenameAction => 'Đổi tên';

  @override
  String get libraryCategoryDeleteAction => 'Xoá danh mục';

  @override
  String get libraryCategoryNameLabel => 'Tên danh mục';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Xoá “$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Các clip vẫn còn đó. Chúng chỉ quay lại mục Tất cả.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Đổi tên hoặc xoá danh mục này';

  @override
  String get libraryCategoryMoveTitle => 'Chuyển tới';

  @override
  String get libraryCategoryMoveNone => 'Không có danh mục';

  @override
  String get libraryCategoryMoveNewCategory => 'Danh mục mới';

  @override
  String get libraryArchiveAction => 'Lưu trữ';

  @override
  String get libraryUnarchiveAction => 'Bỏ lưu trữ';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Giữ trong các danh mục này?',
      one: 'Giữ trong danh mục này?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Giữ trong $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed =>
      'Giữ trong danh mục của chúng';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Xóa khỏi $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed =>
      'Xóa khỏi danh mục của chúng';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Chuyển các clip đã chọn';

  @override
  String get libraryCategoryEmptyTitle => 'Chưa có gì ở đây';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Chọn vài clip rồi chuyển vào danh mục này.';

  @override
  String get libraryArchiveEmptyTitle => 'Chưa lưu trữ gì';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Clip đã lưu trữ nằm chờ ở đây, tách khỏi thư viện chính của bạn.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chuyển $count clip tới $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã đưa $count clip ra khỏi danh mục',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã lưu trữ $count clip',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clip đã trở lại thư viện',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Đổi email';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Chuyển tài khoản sang địa chỉ khác';

  @override
  String get accountSettingsChangePassword => 'Đổi mật khẩu';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Chọn mật khẩu mới để đăng nhập';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Phiên đăng nhập đã hết hạn. Đăng nhập lại để thực hiện thay đổi này.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Bạn đã đăng nhập bằng Google hoặc Apple nên chưa có mật khẩu. Chúng tôi có thể gửi email cho bạn một liên kết để tạo mật khẩu.';

  @override
  String get accountCredentialsPasswordSetupSend =>
      'Gửi liên kết qua email cho tôi';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Hãy kiểm tra email để tìm liên kết tạo mật khẩu.';

  @override
  String get accountCredentialsRateLimited =>
      'Thử quá nhiều lần. Đợi vài phút nhé.';

  @override
  String get accountCredentialsNetwork =>
      'Không kết nối được với Divine. Kiểm tra kết nối rồi thử lại.';

  @override
  String get accountCredentialsUnknown => 'Chưa được. Thử lại nhé.';

  @override
  String get changePasswordSubtitle =>
      'Nhập mật khẩu hiện tại, rồi chọn mật khẩu mới.';

  @override
  String get changePasswordCurrentLabel => 'Mật khẩu hiện tại';

  @override
  String get changePasswordWrongCurrent =>
      'Đó không phải mật khẩu hiện tại của bạn.';

  @override
  String get changePasswordSuccess => 'Đã đổi mật khẩu.';

  @override
  String get changeEmailSubtitle =>
      'Bọn mình sẽ gửi một liên kết đến địa chỉ email mới của bạn. Nếu tài khoản của bạn đã có địa chỉ email, bọn mình cũng sẽ gửi một liên kết đến đó.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Trong tài khoản: $email';
  }

  @override
  String get changeEmailNewLabel => 'Email mới';

  @override
  String get changeEmailPasswordLabel => 'Mật khẩu của bạn';

  @override
  String get changeEmailSameAsCurrent => 'Đó đã là địa chỉ email của bạn.';

  @override
  String get changeEmailWrongPassword => 'Đó không phải mật khẩu của bạn.';

  @override
  String get changeEmailSubmit => 'Yêu cầu xác nhận';

  @override
  String get changeEmailSentTitle => 'Kiểm tra email của bạn';

  @override
  String changeEmailSentMessage(String email) {
    return 'Mở liên kết được gửi đến $email. Nếu tài khoản của bạn đã có địa chỉ email, hãy mở cả liên kết được gửi đến đó.';
  }

  @override
  String get changeEmailSentExpiry => 'Mỗi liên kết hết hạn sau 24 giờ.';

  @override
  String get changeEmailSentDone => 'Đã hiểu';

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
  String get socialProofMutual => 'Theo dõi lẫn nhau';

  @override
  String get socialProofFollowsYou => 'Đang theo dõi bạn';

  @override
  String get socialProofYouFollow => 'Bạn đang theo dõi';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount người theo dõi',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Hiện không tải được video.\nLỗi từ phía chúng tôi — chúng tôi đang khắc phục.';

  @override
  String get feedOfflineMessage =>
      'Bạn đang ngoại tuyến.\nKiểm tra kết nối rồi thử lại.';

  @override
  String get dbFailureTitle => 'không thể mở khóa cơ sở dữ liệu cục bộ của bạn';

  @override
  String get dbFailureAdviceResettable =>
      'Khởi động lại sẽ không khắc phục được. Đặt lại cơ sở dữ liệu cục bộ bên dưới giúp Divine bắt đầu lại từ đầu — tài khoản của bạn vẫn còn.';

  @override
  String get dbFailureAdviceRestart =>
      'Khởi động lại Divine sau khi mở khóa thiết bị. Nếu vẫn tiếp diễn, hãy cập nhật ứng dụng hoặc liên hệ bộ phận hỗ trợ.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Hãy thử khởi động lại Divine một lần. Nếu tình trạng này vẫn tiếp diễn, hãy cập nhật ứng dụng hoặc liên hệ bộ phận hỗ trợ. Dữ liệu cục bộ của bạn vẫn còn nguyên.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Chẩn đoán: $code';
  }

  @override
  String get dbFailureCloseApp => 'đóng Divine';

  @override
  String get dbFailureResetAction => 'đặt lại cơ sở dữ liệu cục bộ';

  @override
  String get dbFailureConfirmTitle => 'đặt lại cơ sở dữ liệu cục bộ của bạn?';

  @override
  String get dbFailureConfirmBody =>
      'Tài khoản của bạn vẫn còn. Bản nháp và clip đã lưu trên thiết bị này sẽ bị xóa — tin nhắn và bảng tin sẽ được tải lại từ mạng.';

  @override
  String get dbFailureResetConfirm => 'đặt lại cơ sở dữ liệu cục bộ ngay';

  @override
  String get dbFailureCancel => 'hủy';

  @override
  String get dbFailureResetFailed =>
      'Không thành công. Hãy đóng Divine và thử lại.';

  @override
  String get dbFailureResetDoneTitle => 'đã đặt lại cơ sở dữ liệu cục bộ';

  @override
  String get dbFailureResetDoneBody =>
      'Đóng Divine rồi mở lại — lần khởi chạy tiếp theo sẽ tạo cơ sở dữ liệu cục bộ mới.';

  @override
  String get authSignInOptionsInfo => 'Giới thiệu về tùy chọn đăng nhập';

  @override
  String get authShowPassword => 'Hiện mật khẩu';

  @override
  String get authHidePassword => 'Ẩn mật khẩu';

  @override
  String get followUserSemanticLabel => 'Theo dõi người dùng';

  @override
  String get unfollowUserSemanticLabel => 'Bỏ theo dõi người dùng';

  @override
  String get commentsLoadingSemanticLabel => 'Đang tải bình luận';

  @override
  String get analyticsWindowAll => 'Tất cả';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Theo dõi người dùng $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Bỏ theo dõi người dùng $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / tháng';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / năm';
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
  String get updateGentleTitle => 'Bản cập nhật mới';

  @override
  String updateGentleBody(String version) {
    return 'Vừa có phiên bản $version';
  }

  @override
  String get updateModerateTitle =>
      'Đã có bản cập nhật kể từ lần cuối bạn kiểm tra';

  @override
  String get updateUrgentTitle => 'Bạn đang thiếu các bản sửa lỗi quan trọng';

  @override
  String get requiredUpdateTitle => 'Đến lúc cập nhật Divine rồi';

  @override
  String get requiredUpdateBody =>
      'Phiên bản này có một lỗi mà bọn mình không thể để tiếp tục chạy. Hãy cập nhật để tiếp tục. Bản nháp và clip của bạn vẫn ở trên thiết bị này.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Phiên bản này không dùng được nữa';

  @override
  String get requiredUpdateUnavailableBody =>
      'Phiên bản này có một lỗi mà bọn mình không thể để tiếp tục chạy, và hiện chưa có bản cập nhật cho thiết bị này. Hãy thử lại sau hoặc liên hệ bộ phận hỗ trợ. Đừng xoá ứng dụng, nếu không bạn sẽ mất bản nháp và clip.';

  @override
  String get updateNotNow => 'Để sau';

  @override
  String get updateAction => 'Cập nhật';

  @override
  String get announcementViewContest => 'Xem cuộc thi';

  @override
  String get featuredFeedUnavailable =>
      'Bảng tin nổi bật này không còn khả dụng.';

  @override
  String updateNewIn(String version) {
    return 'Điểm mới trong $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Có bản cập nhật';

  @override
  String get soundUploadChooseFile => 'Chọn tệp âm thanh';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV hoặc FLAC';

  @override
  String get soundUploadChangeFile => 'Đổi';

  @override
  String get soundUploadReuseNotice =>
      'Bất kỳ ai trên Divine cũng có thể dùng âm thanh này trong video của họ. Bạn luôn được ghi tên.';

  @override
  String get soundUploadShareAction => 'Chia sẻ âm thanh';

  @override
  String get soundUploadShared =>
      'Âm thanh của bạn đã lên sóng và được lưu vào Âm thanh.';

  @override
  String get soundUploadFailed =>
      'Không chia sẻ được âm thanh đó. Thử lại nhé.';

  @override
  String get soundUploadSignInFirst => 'Đăng nhập để chia sẻ âm thanh.';

  @override
  String get soundUploadAccountRestricted =>
      'Tài khoản của bạn đang bị hạn chế nên không chia sẻ được âm thanh này.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Xóa âm thanh này?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Đây là âm thanh của bạn, nên nó sẽ biến mất khỏi danh sách âm thanh và phần ghi công trên Divine cho tất cả mọi người. Tệp âm thanh hiện vẫn còn ở đường dẫn của nó, và những video đã dùng nó vẫn giữ nguyên phần âm thanh.';

  @override
  String get savedSoundDeleteForEveryone => 'Xóa cho tất cả mọi người';

  @override
  String get savedSoundRemoveLocallyOnly => 'Chỉ gỡ khỏi Âm thanh';

  @override
  String get savedSoundDeleted => 'Đã xóa âm thanh';

  @override
  String get savedSoundDeleteFailed =>
      'Không xóa được âm thanh đó. Thử lại nhé.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Bạn chỉ có thể xóa những âm thanh do chính bạn chia sẻ.';

  @override
  String get audioPickerTypeGroup => 'Âm thanh';

  @override
  String get soundUploadRetrySaveAction => 'Thử lưu lại vào Âm thanh';

  @override
  String get crosspostingBenefitTitle => 'Mang loop của bạn đi khắp nơi';

  @override
  String get crosspostingBenefitBody =>
      'Đăng một lần trên Divine, chia sẻ thẳng lên Instagram. Người của bạn đã ở đó rồi — đến gặp họ đi. Mỗi loop bạn gửi đều mang theo một liên kết nhỏ về nhà, để nhà sáng tạo tiếp theo cũng tìm thấy chúng ta.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Kết nối $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Thiết lập một lần';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Mỗi loop mới bạn đăng sẽ tự động đến $platform thay bạn — không cần thêm thao tác. Chỉ áp dụng cho những loop bạn đăng sau khi bật tính năng này.';
  }

  @override
  String get crosspostingAutoEnable => 'Bật tự động';

  @override
  String get settingsAccountTitle => 'Tài khoản';

  @override
  String get settingsWhatYouSeeTitle => 'Nội dung bạn xem';

  @override
  String get settingsCreateShareTitle => 'Tạo và chia sẻ';

  @override
  String get settingsPrivacySafetyTitle => 'Quyền riêng tư và an toàn';

  @override
  String get settingsAppPreferencesTitle => 'Tùy chọn ứng dụng';

  @override
  String get settingsConnectionsTitle => 'Kết nối';

  @override
  String get settingsHelpAboutTitle => 'Trợ giúp và giới thiệu Divine';

  @override
  String get settingsCreatorToolsSection => 'Công cụ sáng tạo';

  @override
  String get settingsNostrNetworkSection => 'Mạng Nostr';

  @override
  String get settingsAboutDivineSection => 'Giới thiệu Divine';

  @override
  String get settingsAdvancedSection => 'Nâng cao';

  @override
  String get settingsAccountSubtitle =>
      'Đăng nhập, danh tính, khóa và dữ liệu tài khoản';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Ngôn ngữ, phụ đề, bố cục video và bộ lọc';

  @override
  String get settingsCreateShareSubtitle =>
      'Quay video, đăng tải và công cụ sáng tạo';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Dữ liệu sử dụng, kiểm duyệt và tài khoản bị chặn';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Giao diện, ngôn ngữ, lưu trữ và tùy chọn nâng cao';

  @override
  String get settingsConnectionsSubtitle =>
      'Ứng dụng, relay, máy chủ media và quyền truy cập';

  @override
  String get settingsHelpAboutSubtitle =>
      'Hỗ trợ, thông tin pháp lý và chi tiết ứng dụng';

  @override
  String get settingsDiscordTitle => 'Tham gia máy chủ Discord của chúng mình';

  @override
  String get settingsDiscordSubtitle =>
      'Trò chuyện với đội ngũ và cộng đồng Divine';

  @override
  String get settingsDiscordOpenError => 'Không thể mở Discord';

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
      other: '$count người',
      one: '$count người',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thành viên',
      one: '$count thành viên',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Xem tất cả';

  @override
  String get peopleListsLoadFailed => 'Không tải được danh sách này.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Thêm mọi người vào danh sách, video mới nhất của họ sẽ gom vào một bảng tin mà ai cũng xem được.';

  @override
  String get peopleListsPublicNotice =>
      'Danh sách này là công khai. Ai cũng có thể xem tên, mô tả và những người trong danh sách.';

  @override
  String get peopleListsPeopleLabel => 'Mọi người';

  @override
  String get peopleListsPeopleNone => 'Chưa thêm ai';

  @override
  String get peopleListsSessionChanged =>
      'Tài khoản hoặc quyền truy cập danh sách của bạn đã thay đổi. Mở lại trang này để tiếp tục.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Riêng tư, $count',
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
          'Kết nối lại các tài khoản này trong cài đặt đăng chéo để tiếp tục đăng: $platforms.',
      one: 'Kết nối lại $platforms trong cài đặt đăng chéo để tiếp tục đăng.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Bản dịch máy';

  @override
  String get ideasNeedIdeas => 'Cần ý tưởng?';

  @override
  String get ideasHide => 'Ẩn ý tưởng';

  @override
  String get ideasFromVideo => 'Từ video của tôi';

  @override
  String get ideasSurprise => 'Làm tôi bất ngờ';

  @override
  String get ideasPrepare => 'Chuẩn bị gợi ý trên thiết bị';

  @override
  String get ideasUnavailable =>
      'Chưa có ý tưởng từ video lúc này. Hãy thử Làm tôi bất ngờ.';

  @override
  String get ideasSourceVideo => 'Dựa trên video của bạn';

  @override
  String get ideasSourceTranscript => 'Dựa trên bản chép lời của bạn';

  @override
  String get ideasSourcePremade => 'Một chút cảm hứng';

  @override
  String get ideasUseBoth => 'Dùng cả hai';

  @override
  String get ideasMore => 'Thêm ý tưởng';

  @override
  String get ideasGenerateTranscript => 'Tạo bản chép lời';

  @override
  String get ideasEditTranscript => 'Sửa bản chép lời';

  @override
  String get ideasTranscript => 'Bản chép lời cho ý tưởng';

  @override
  String get ideasTranscriptionNotice =>
      'Việc chép lời dùng dịch vụ Divine, với xử lý trên thiết bị làm phương án dự phòng. Gợi ý câu chữ nằm trên điện thoại của bạn. Việc này không thêm phụ đề vào bài đăng.';

  @override
  String get ideasApplied => 'Đã thêm ý tưởng. Hãy thêm dấu ấn của bạn.';

  @override
  String get ideasUndo => 'Hoàn tác';

  @override
  String get ideasTitleOne => 'Một khoảnh khắc nhỏ';

  @override
  String get ideasDescriptionOne => 'Muốn chia sẻ điều này.';

  @override
  String get ideasTitleTwo => 'Bắt đầu thôi';

  @override
  String get ideasDescriptionTwo => 'Một chút trong ngày của tôi.';

  @override
  String get ideasTitleThree => 'Để xem lại mãi';

  @override
  String get ideasDescriptionThree => 'Khoảnh khắc đáng giữ lại.';

  @override
  String get ideasTitleFour => 'Tôi làm đấy';

  @override
  String get ideasDescriptionFour => 'Một chút gì đó từ tôi.';

  @override
  String get ideasTitleFive => 'Không cần giải thích nhiều';

  @override
  String get ideasDescriptionFive => 'Chỉ muốn chia sẻ thôi.';

  @override
  String get ideasTitleSix => 'Một chút hôm nay';

  @override
  String get ideasDescriptionSix => 'Để điều này ở đây.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Phòng, $displayCount tin nhắn chưa đọc',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount mới',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount tin nhắn chưa đọc',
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
      other: '$displayCount người',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount tin nhắn',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => '24 giờ qua';

  @override
  String get messagesRoomLoading => 'Đang kiểm tra hoạt động…';

  @override
  String get messagesRoomLoadFailed => 'Không tải được hoạt động.';

  @override
  String get messagesRoomEmpty =>
      'Gần đây chưa có tin nhắn. Chào mọi người nào.';

  @override
  String get messagesDirect => 'Trực tiếp';

  @override
  String get messagesRooms => 'Phòng';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Phòng ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Phòng thử nghiệm công khai';

  @override
  String get messagesPublicTestDisclosure =>
      'Các phòng thử nghiệm này là công khai. Bất kỳ ai có quyền truy cập đều có thể đọc tin nhắn của bạn.';

  @override
  String get messagesNoRooms => 'Chưa có phòng nào';

  @override
  String get messagesRoomConnectionError =>
      'Không kết nối được với phòng này. Kiểm tra kết nối của bạn rồi thử lại nhé.';

  @override
  String get followedHashtagsTitle => 'Hashtag đang theo dõi';

  @override
  String get manageHashtags => 'Quản lý hashtag';

  @override
  String get followedHashtagsEmpty =>
      'Theo dõi hashtag từ trang của nó để tìm thấy ở đây.';

  @override
  String get soundRequestAction => 'Yêu cầu âm thanh này';

  @override
  String get soundRequestTitle => 'Có người muốn dùng âm thanh của bạn';

  @override
  String get soundRequestDescription =>
      'Cho phép sử dụng lại âm thanh của video này để mọi người có thể tạo bản phối lại.';

  @override
  String get soundRequestEnable => 'Cho phép sử dụng lại âm thanh';

  @override
  String get soundRequestSent => 'Đã yêu cầu âm thanh';

  @override
  String get soundReadyTitle => 'Âm thanh bạn yêu cầu đã sẵn sàng';

  @override
  String get soundReadyDescription =>
      'Dùng trong video tiếp theo hoặc lưu vào thư viện âm thanh của bạn.';

  @override
  String get soundReadyUse => 'Dùng âm thanh này';

  @override
  String get soundReadySave => 'Lưu vào Âm thanh của tôi';

  @override
  String get soundRequestSaved => 'Đã lưu';

  @override
  String get inboxRequestsMarkAllReadShort => 'Đánh dấu tất cả đã đọc';

  @override
  String get inboxRequestsDismissed => 'Đã để sang bên';

  @override
  String get inboxRequestsDismissedEmpty =>
      'Chưa có cuộc trò chuyện nào được để sang bên';

  @override
  String get inboxRequestDismiss => 'Để sang bên';

  @override
  String get inboxRequestRestore => 'Khôi phục';

  @override
  String get inboxThreadMarkRead => 'Đánh dấu đã đọc';

  @override
  String get inboxThreadMarkedRead => 'Đã đánh dấu đã đọc';

  @override
  String get videoEditorLayoutLabel => 'Bố cục';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Sắp xếp clip theo kiểu chia màn hình';

  @override
  String get videoEditorMakeSquareLabel => 'Vuông';

  @override
  String get videoEditorMakeVerticalLabel => 'Dọc';

  @override
  String get videoEditorMakeSquareSemanticLabel =>
      'Chuyển video sang khung vuông';

  @override
  String get videoEditorMakeVerticalSemanticLabel =>
      'Chuyển video sang khung dọc';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Video giờ là khung vuông';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Video giờ là khung dọc';

  @override
  String get videoEditorLayoutTitle => 'Bố cục';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Đóng bố cục';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Đặt bố cục';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Cạnh nhau';

  @override
  String get videoEditorLayoutPresetStacked => 'Trên dưới';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Ba hàng';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Một trên, hai dưới';

  @override
  String get videoEditorLayoutPresetGrid => 'Lưới bốn ô';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Ba cạnh nhau';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Hai trên, một dưới';

  @override
  String get videoEditorLayoutPresetOneBesideTwo =>
      'Một bên trái, hai bên phải';

  @override
  String get videoEditorLayoutPresetTwoBesideOne =>
      'Hai bên trái, một bên phải';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Một trên, ba dưới';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Hình trong hình, góc trên bên trái';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Hình trong hình, góc trên bên phải';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Hình trong hình, góc dưới bên trái';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Hình trong hình, góc dưới bên phải';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => 'Cạnh nhau, chéo';

  @override
  String get videoEditorLayoutPresetSlantedStacked => 'Trên dưới, chéo';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => 'Ba hàng chéo';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Bốn cạnh nhau';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Bốn hàng';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Ba trên, một dưới';

  @override
  String get videoEditorLayoutPresetOneBesideThree =>
      'Một bên trái, ba bên phải';

  @override
  String get videoEditorLayoutPresetThreeBesideOne =>
      'Ba bên trái, một bên phải';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Cửa sổ tròn, góc trên bên trái';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Cửa sổ tròn, góc trên bên phải';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Cửa sổ tròn, góc dưới bên trái';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Cửa sổ tròn, góc dưới bên phải';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Hai cửa sổ tròn';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Ba cửa sổ tròn';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Ô $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Ô $number, trống';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Thay clip trong ô';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Gỡ clip khỏi ô';

  @override
  String get videoEditorLayoutGapLabel => 'Khoảng cách';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Màu viền';

  @override
  String get videoEditorLayoutApplying => 'Đang sắp xếp bố cục của bạn…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Bước $step/$count';
  }

  @override
  String get videoEditorLayoutFailed => 'Không đặt được bố cục. Thử lại nhé.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Một số clip không vừa: tất cả các ô đã đầy.';

  @override
  String userRowPosted(String time) {
    return 'Đã đăng $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Rời nhóm';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Thành viên nhóm';

  @override
  String get inboxRenameGroup => 'Đổi tên nhóm';

  @override
  String get inboxGroupNameLabel => 'Tên nhóm';

  @override
  String get inboxRenameGroupSave => 'Lưu';

  @override
  String get inboxRenameGroupFailed => 'Không đổi được tên nhóm. Thử lại nhé.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Bạn đã đổi tên nhóm thành “$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender đã đổi tên nhóm thành “$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Nhóm đã được đổi tên thành “$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Rời nhóm?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Nhóm sẽ biến mất khỏi hộp thư đến và tin nhắn mới sẽ không đưa nhóm trở lại. Hãy viết lại vào nhóm để tham gia lại. Những người khác sẽ không được thông báo.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Rời';

  @override
  String get inboxLeftGroup => 'Đã rời nhóm';

  @override
  String get listPrivateConversionTooLarge =>
      'Danh sách này quá lớn để chuyển sang riêng tư. Hãy xóa bớt một số video trước. Các chỉnh sửa của bạn vẫn ở đây và chưa được lưu.';

  @override
  String get listsDiscoveryLoadingLabel => 'Đang tải danh sách';

  @override
  String get listsDiscoveryEmpty =>
      'Lần này chẳng thấy danh sách nào. Kéo để làm mới.';

  @override
  String get listSearchPeopleUnavailable =>
      'Danh sách người hiện không khả dụng.';

  @override
  String get listSearchVideosUnavailable =>
      'Danh sách video hiện không khả dụng.';

  @override
  String get authAccountCleanupFailed =>
      'Không thể xóa dữ liệu của tài khoản trước. Hãy thử lại.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Tìm người';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Xóa $name khỏi danh sách';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Không cập nhật được danh sách. Vui lòng thử lại.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Thêm $name vào danh sách';
  }

  @override
  String get listMakePublicLabel => 'Đặt công khai';

  @override
  String get listMakePublicSubtitle => 'Cho người khác xem danh sách này';

  @override
  String get listVideoNotAdded =>
      'Danh sách của bạn đã được tạo, nhưng video này chưa được thêm.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Đặt danh sách này ở chế độ riêng tư cũng sẽ xóa các cộng tác viên.';

  @override
  String get listVideoPendingSync =>
      'Danh sách và video của bạn đã được lưu tại đây. Video đang chờ đồng bộ.';

  @override
  String get listRetrySync => 'Đồng bộ ngay';

  @override
  String get listRelayBlocked =>
      'Máy chủ chuyển tiếp đã từ chối thay đổi này. Các chỉnh sửa của bạn đã được lưu trên thiết bị này.';

  @override
  String get listConflictNotice =>
      'Danh sách này đã thay đổi ở nơi khác. Các chỉnh sửa cục bộ của bạn vẫn được lưu ở đây.';

  @override
  String get listUseLatestVersion => 'Dùng danh sách đã đồng bộ mới nhất';

  @override
  String get listDiscardDraftConfirmation =>
      'Thao tác này sẽ bỏ các chỉnh sửa cục bộ của bạn và thay bằng danh sách đã đồng bộ mới nhất.';

  @override
  String get listDiscardLocalEdits => 'Bỏ các chỉnh sửa cục bộ';

  @override
  String get listPermissionsUnconfirmed =>
      'Không thể xác nhận thay đổi này. Hãy thử lại.';

  @override
  String get listRecoveryPending =>
      'Danh sách này có các thay đổi đang chờ đồng bộ.';

  @override
  String get listPermissionsRecoveryPending =>
      'Thay đổi đã được chấp nhận. Nhấn Đồng bộ ngay để hoàn tất lưu. Việc chỉnh sửa tạm dừng cho đến lúc đó.';

  @override
  String get listRecoveryReadOnly =>
      'Một số thay đổi đã lưu trong danh sách video cần được khôi phục. Bạn có thể xem danh sách video, nhưng việc chỉnh sửa đang tạm dừng.';

  @override
  String get listAddToLists => 'Thêm vào danh sách';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Tài khoản của bạn đang được xử lý xóa, nhưng chúng tôi chưa thể đăng xuất cho bạn. Hãy thử lại.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Tài khoản Divine của bạn đã bị xóa, nhưng bạn vẫn đang đăng nhập trên thiết bị này. Hãy thử lại.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Đã làm mượt vòng lặp';

  @override
  String get videoEditorLoopRepairProgress => 'Đang căn chỉnh vòng lặp…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Đã làm mượt vòng lặp. Đã cắt $seconds giây.';
  }

  @override
  String get notificationFromDivine => 'Từ Divine';

  @override
  String get announcementUnavailable => 'Thông báo này không còn khả dụng.';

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
  String get creatorHighlightLabel => 'Điểm nhấn hôm nay của bạn';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Video bạn đã tạo hôm nay: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Số ngày sáng tạo trong tuần này: $count. Cứ tiếp tục nhé.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tổng lượt xem tính đến hiện tại của các video bạn đăng trong tuần này: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Video được xem nhiều nhất trong số video bạn đăng tuần này';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Lượt xem đến nay: $countString và vẫn tiếp tục.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tổng lượt thích tính đến hiện tại của các video bạn đăng trong tuần này: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tổng bình luận tính đến hiện tại của các video bạn đăng trong tuần này: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Xem số liệu của bạn';

  @override
  String get creatorHighlightInvite => 'Rủ bạn bè cùng tham gia';

  @override
  String get inviteFriendsTitle => 'Rủ bạn bè cùng tham gia';

  @override
  String get inviteFriendsMessageLabel => 'Tin nhắn của bạn';

  @override
  String get inviteFriendsDefaultMessage =>
      'Còn nhớ Vine không? Vine trở lại rồi, mà họ còn cấm cả AI nữa!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Liên kết của bạn được thêm vào cuối: $url';
  }

  @override
  String get inviteFriendsShare => 'Chia sẻ';

  @override
  String get inviteFriendsShareFailed => 'Không mở được chia sẻ. Thử lại nhé.';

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
      'Cùng làm video nhé! Mở Divine, vào phòng của mình và quay phần của bạn.';

  @override
  String get collabRoomJoinDmBody =>
      'Mình tham gia! Nóng lòng quay phần của mình rồi.';

  @override
  String get collabRoomDeclineDmBody =>
      'Lần này mình không tham gia được. Chơi vui nhé!';

  @override
  String get collabRoomLeaveDmBody => 'Mình đã rời phòng video của chúng ta.';

  @override
  String get collabRoomStartedDmBody =>
      'Bắt đầu quay rồi! Mở Divine và quay phần của bạn.';

  @override
  String get collabRoomPostedDmBody =>
      'Video của chúng ta đã lên sóng! Cảm ơn bạn đã tham gia.';

  @override
  String get collabRoomCancelledDmBody =>
      'Mình đã hủy phòng video của chúng ta.';

  @override
  String get collabRoomUpdatedDmBody =>
      'Phòng video của chúng ta có thay đổi. Mở Divine để xem nhé.';

  @override
  String get collabRoomCameraMode => 'Cùng nhau';

  @override
  String get collabRoomTitle => 'Cùng nhau làm';

  @override
  String get collabRoomMissing => 'Phòng này không còn nữa.';

  @override
  String get collabRoomYou => 'Bạn';

  @override
  String get collabRoomHost => 'Chủ phòng';

  @override
  String get collabRoomStatusInvited => 'Đã mời';

  @override
  String get collabRoomStatusJoined => 'Đã vào';

  @override
  String get collabRoomStatusPartIn => 'Đã nộp phần';

  @override
  String get collabRoomStatusDeclined => 'Không tham gia được';

  @override
  String get collabRoomStatusLeft => 'Đã rời';

  @override
  String get collabRoomStatusRemoved => 'Không tham gia lần này';

  @override
  String get collabRoomPickLayout => 'Chọn bố cục';

  @override
  String get collabRoomStartButton => 'Bắt đầu quay';

  @override
  String get collabRoomStartHint =>
      'Bắt đầu khi có người tham gia. Ai chưa tham gia lúc đó sẽ không có mặt lần này.';

  @override
  String get collabRoomWaitingForHost => 'Đang chờ chủ phòng bắt đầu quay.';

  @override
  String get collabRoomJoinButton => 'Tham gia';

  @override
  String get collabRoomLeaveButton => 'Rời phòng';

  @override
  String get collabRoomFilmPartButton => 'Quay phần của mình';

  @override
  String get collabRoomRefilmPartButton => 'Quay lại';

  @override
  String get collabRoomFilmHint =>
      'Mỗi người quay phần của mình. Phần đó được cắt theo hình ô của bạn.';

  @override
  String get collabRoomComposeButton => 'Ghép lại';

  @override
  String get collabRoomComposeWaiting => 'Đang chờ phần của mọi người.';

  @override
  String get collabRoomSoundHint =>
      'Chạm vào một phần để dùng âm thanh của phần đó.';

  @override
  String get collabRoomSoundSemanticLabel => 'Dùng âm thanh của phần này';

  @override
  String get collabRoomRemoveMember => 'Xóa';

  @override
  String get collabRoomCancelButton => 'Hủy';

  @override
  String get collabRoomCancelConfirmTitle => 'Hủy video này?';

  @override
  String get collabRoomCancelConfirmBody =>
      'Phòng sẽ đóng với tất cả mọi người.';

  @override
  String get collabRoomPickNewLayout =>
      'Có người đã rời. Chọn bố cục cho những người còn lại.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Có người mới tham gia. Chọn bố cục cho mọi người.';

  @override
  String get collabRoomComposing => 'Đang ghép…';

  @override
  String get collabRoomComposeFailed => 'Không ghép được video. Hãy thử lại.';

  @override
  String get collabRoomPosted =>
      'Video này đã lên sóng. Mọi người làm tốt lắm!';

  @override
  String get collabRoomCancelled => 'Phòng này đã bị hủy.';

  @override
  String get collabRoomActionFailed =>
      'Không gửi được. Kiểm tra kết nối và thử lại.';

  @override
  String get collabRoomRemovedYou => 'Lần này bạn không tham gia.';

  @override
  String get collabRoomDeclinedYou => 'Bạn đã từ chối lần này.';

  @override
  String get collabRoomPartSent =>
      'Đã nhận phần của bạn. Chủ phòng sẽ ghép tất cả lại.';

  @override
  String get collabRoomPartTitle => 'Phần của bạn';

  @override
  String get collabRoomPartRendering => 'Đang chuẩn bị phần của bạn…';

  @override
  String get collabRoomPartRenderFailed => 'Không chuẩn bị được phần của bạn.';

  @override
  String get collabRoomPartSendButton => 'Gửi phần của mình';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Đang tải phần của bạn lên… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Đã tải lên. Sẵn sàng gửi.';

  @override
  String get collabRoomInviteAgain => 'Mời lại';

  @override
  String get collabRoomLeaveConfirmTitle => 'Rời phòng này?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Chỉ chủ phòng mới mời bạn quay lại được.';

  @override
  String get collabRoomPartSendFailed =>
      'Không gửi được phần của bạn. Hãy thử lại.';

  @override
  String get collabRoomLobbyTitle => 'Cùng làm video';

  @override
  String get collabRoomLobbyBody =>
      'Mời tối đa 3 người bạn. Mỗi người quay phần của mình, rồi tất cả ghép thành một video chia màn hình.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Tối đa 3 người bạn. Một video chia màn hình.';

  @override
  String get collabRoomLobbyInvite => 'Mời bạn bè';

  @override
  String get collabRoomInvitePickerTitle => 'Ai tham gia?';

  @override
  String get collabRoomTileHosting => 'Phòng bạn tạo';

  @override
  String get collabRoomTileGuest => 'Phòng của bạn bè';

  @override
  String collabRoomTileOwner(String name) {
    return 'Phòng của $name';
  }

  @override
  String get collabRoomTileInvited => 'Bạn có lời mời';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Đang quay các phần · $done / $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Đang chờ mọi người tham gia';

  @override
  String get collabRoomPhaseReady => 'Sẵn sàng quay';

  @override
  String get collabRoomPhaseWaitingForHost => 'Đang chờ chủ phòng bắt đầu quay';

  @override
  String get collabRoomCreateFailed => 'Không gửi được lời mời. Hãy thử lại.';

  @override
  String get collabRoomInviteCardTitle => 'Cùng làm video nhé';

  @override
  String get collabRoomInviteCardBody =>
      'Vào phòng, rồi mỗi người quay phần của mình.';

  @override
  String get collabRoomOpenButton => 'Mở phòng';

  @override
  String get collabRoomCallMute => 'Tắt tiếng';

  @override
  String get collabRoomCallUnmute => 'Bật tiếng';

  @override
  String get collabRoomCallCameraOn => 'Bật camera';

  @override
  String get collabRoomCallCameraOff => 'Tắt camera';

  @override
  String get collabRoomCallConnecting => 'Đang kết nối cuộc gọi…';

  @override
  String get collabRoomCallFailed =>
      'Không bắt đầu được cuộc gọi. Hãy kiểm tra Divine có được dùng micro của bạn không.';

  @override
  String get collabRoomCallUnreachable =>
      'Không kết nối được với mọi người. Kiểm tra kết nối và thử lại.';

  @override
  String get collabRoomCallJoin => 'Tham gia cuộc gọi';

  @override
  String get collabRoomCallCameraFailed => 'Không bật được camera của bạn.';

  @override
  String get collabRoomCallMuted => 'Đã tắt tiếng';

  @override
  String get collabRoomSwapSeatHint =>
      'Chạm vào hai vị trí trong bố cục để đổi chỗ.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Đổi vị trí này';

  @override
  String get collabRoomArrangementSideBySide => 'Cạnh nhau';

  @override
  String get collabRoomArrangementSeries => 'Lần lượt';

  @override
  String get collabRoomPartLengthLabel => 'Mỗi phần';

  @override
  String get collabRoomSwapOrderHint => 'Chạm vào hai phần để đổi thứ tự.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Mỗi người quay phần của mình, tối đa $seconds giây. Các phần phát lần lượt.';
  }

  @override
  String get collabRoomSeriesReadyHint => 'Đã có đủ các phần. Ghép lại thôi!';

  @override
  String get badgeDiscoveryTitle => 'Huy hiệu kết nối mọi người';

  @override
  String get badgeDiscoveryBody =>
      'Ai cũng có thể tạo và trao huy hiệu. Bạn chọn huy hiệu nào xuất hiện trên hồ sơ của mình. Khám phá một huy hiệu để tìm hiểu cộng đồng và theo dõi những người trong đó.';

  @override
  String get badgeDiscoveryMyBadges => 'Huy hiệu của tôi';

  @override
  String get badgeDiscoveryEmpty =>
      'Chưa tìm thấy cộng đồng nào. Kéo xuống để thử lại.';

  @override
  String get badgeCommunityFollowHint =>
      'Thêm video cộng đồng vào bảng tin Đang theo dõi. Theo dõi từng người riêng lẻ.';

  @override
  String get badgeOfficialLabel => 'Chính thức';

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
    return 'Tìm hiểu thêm tại $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Video từ $badgeName';
  }

  @override
  String get menuBarEdit => 'Sửa';

  @override
  String get menuBarUndo => 'Hoàn tác';

  @override
  String get menuBarRedo => 'Làm lại';

  @override
  String get menuBarCut => 'Cắt';

  @override
  String get menuBarCopy => 'Sao chép';

  @override
  String get menuBarPaste => 'Dán';

  @override
  String get menuBarSelectAll => 'Chọn tất cả';

  @override
  String get menuBarView => 'Xem';

  @override
  String get menuBarVideo => 'Video';

  @override
  String get menuBarPreviousVideo => 'Video trước';

  @override
  String get menuBarNextVideo => 'Video tiếp theo';

  @override
  String get menuBarPlayPause => 'Phát/Tạm dừng';

  @override
  String get menuBarMute => 'Tắt tiếng';

  @override
  String get menuBarUnmute => 'Bật tiếng';

  @override
  String get menuBarWindow => 'Cửa sổ';

  @override
  String get menuBarHelp => 'Trợ giúp';

  @override
  String get emailConfirmationTitle => 'Xác nhận email của bạn';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Bọn mình đã gửi liên kết đến $email. Bấm vào đó để mở khóa tin nhắn và đảm bảo bạn luôn vào lại được tài khoản.';
  }

  @override
  String get emailConfirmationResendButton => 'Gửi lại email';

  @override
  String emailConfirmationNotice(String email) {
    return 'Bạn vào rồi! Kiểm tra $email để xác nhận tài khoản nhé.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Đã yêu cầu xác nhận. Hãy kiểm tra hộp thư đến.';

  @override
  String get emailConfirmationResendFailed =>
      'Chưa gửi được. Thử lại sau chút nhé.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Xác nhận email để bắt đầu nhắn tin';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Bấm vào liên kết bọn mình đã gửi đến $email. Sau đó tha hồ nhắn tin.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Tìm liên kết xác nhận trong hộp thư đến của bạn.';

  @override
  String get emailConfirmationDone =>
      'Đã xác nhận email. Tin nhắn đã được mở khóa.';

  @override
  String get emailConfirmationLinkConfirmed => 'Đã xác nhận email.';

  @override
  String get emailConfirmationAddEmailTitle => 'Thêm email';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Tài khoản của bạn hiện không có email. Thêm một email để bạn luôn vào lại được nhé.';

  @override
  String get emailConfirmationAddEmailButton => 'Thêm email';

  @override
  String get emailConfirmationSendBlocked => 'Xác nhận email để gửi tin nhắn.';

  @override
  String get emailConfirmationCapReached =>
      'Đó là giới hạn mỗi giờ cho tài khoản mới. Xác nhận email để gỡ giới hạn nhé.';

  @override
  String get findPeopleTitle => 'Tìm người';

  @override
  String get findPeopleDescription =>
      'Theo dõi các nhà sáng tạo đang hoạt động và kho Vine được khôi phục.';

  @override
  String get findPeopleSuggested => 'Gợi ý cho bạn';

  @override
  String get findPeopleArchive => 'Kho Vine được khôi phục';

  @override
  String get findPeopleEmpty =>
      'Hiện chưa có thêm gợi ý. Hãy thử tìm kiếm ai đó.';

  @override
  String get findPeopleDismiss => 'Ẩn gợi ý';

  @override
  String get findPeopleLoadMore => 'Tải thêm';

  @override
  String get findPeopleContinueWatching => 'Tiếp tục xem';

  @override
  String get settingsSearchHint => 'Tìm trong cài đặt';

  @override
  String get settingsSearchNoResults =>
      'Không tìm thấy cài đặt. Thử từ khác nhé.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'kích thước phông chữ thu phóng phóng to thu nhỏ chữ to chữ nhỏ trợ năng';

  @override
  String get settingsSearchAppearanceKeywords =>
      'chủ đề chế độ tối chế độ sáng màu sắc';

  @override
  String get libraryBackupTitle => 'Sao lưu thư viện';

  @override
  String get settingsStorageBackupDescription =>
      'Chuyển clip và bản nháp của bạn sang thiết bị khác. Chứng nhận nội dung đi kèm theo.';

  @override
  String get settingsStorageBackupButton => 'Sao lưu hoặc khôi phục';

  @override
  String get libraryBackupIntro =>
      'Lưu clip và bản nháp của bạn vào một tệp, rồi khôi phục trên thiết bị khác. Chứng nhận nội dung vẫn đi cùng clip của bạn.';

  @override
  String get libraryBackupEncryptionNote =>
      'Tệp được mã hóa. Chỉ tài khoản của bạn mới mở được.';

  @override
  String get libraryBackupBackUpButton => 'Sao lưu thư viện';

  @override
  String get libraryBackupRestoreButton => 'Khôi phục từ bản sao lưu';

  @override
  String get libraryBackupPreparing => 'Đang chuẩn bị thư viện của bạn…';

  @override
  String get libraryBackupWriting => 'Đang lưu bản sao lưu…';

  @override
  String get libraryBackupReading => 'Đang mở bản sao lưu…';

  @override
  String get libraryBackupRestoring => 'Đang khôi phục thư viện…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get libraryBackupKeepOpen => 'Hãy giữ Divine mở cho đến khi xong.';

  @override
  String get libraryBackupSavedTitle => 'Đã lưu bản sao lưu';

  @override
  String get libraryBackupRestoredTitle => 'Đã khôi phục thư viện';

  @override
  String get libraryBackupSizeLabel => 'Dung lượng';

  @override
  String get libraryBackupLeftOutTitle => 'Một số clip sẽ không được đưa vào';

  @override
  String get libraryBackupLeftOutIntro =>
      'Bản sao lưu chỉ chứa clip có chứng nhận nội dung và bản nháp có mọi clip đều có chứng nhận, để mọi thứ được khôi phục vẫn chứng minh được là quay bằng Divine. Những mục này không thể đưa vào:';

  @override
  String get libraryBackupLeftOutLabel => 'Clip không được đưa vào';

  @override
  String get libraryBackupBackUpRestButton => 'Sao lưu phần còn lại';

  @override
  String get libraryBackupNothingLeft =>
      'Chưa có gì có thể đưa vào bản sao lưu.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Tệp video của clip không còn trên thiết bị này.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Chưa thể thêm chứng nhận nội dung lúc này, có thể vì bạn đang ngoại tuyến. Hãy sao lưu lại sau để đưa clip vào.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Phiên bản Divine này không thể thêm chứng nhận nội dung.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Clip stop-motion được tạo từ ảnh, mà ảnh thì không thể mang chứng nhận nội dung.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Clip không có chứng nhận nội dung, và Divine không thể thêm sau.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Chứng nhận nội dung của clip không xác nhận được là quay bằng Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Bản nháp không được đưa vào';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Một clip trong bản nháp không còn trên thiết bị này.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Chưa thể thêm chứng nhận nội dung cho một clip trong bản nháp lúc này, có thể vì bạn đang ngoại tuyến. Hãy sao lưu lại sau để đưa bản nháp vào.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Một clip trong bản nháp không có chứng nhận nội dung, và Divine không thể thêm sau.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Chứng nhận nội dung của một clip trong bản nháp không xác nhận được là quay bằng Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Đã có trên thiết bị này';

  @override
  String get libraryBackupUnreadableLabel => 'Bị bỏ qua, không đọc được';

  @override
  String get libraryBackupUnprovenLabel =>
      'Bị bỏ qua, không có chứng nhận nội dung hợp lệ';

  @override
  String get libraryBackupDoneButton => 'Xong';

  @override
  String get libraryBackupUnavailable =>
      'Tài khoản của bạn chưa sẵn sàng. Hãy thử lại sau giây lát.';

  @override
  String get libraryBackupNothingToBackUp => 'Chưa có gì để sao lưu.';

  @override
  String get libraryBackupSignerFailed =>
      'Không truy cập được khóa của tài khoản bạn. Hãy kiểm tra kết nối và thử lại.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Không kiểm tra được chứng nhận nội dung. Hãy kết nối internet và thử lại.';

  @override
  String get libraryBackupWrongAccount =>
      'Bản sao lưu này thuộc về tài khoản khác. Hãy đăng nhập bằng tài khoản đó để khôi phục.';

  @override
  String get libraryBackupNotABackup =>
      'Tệp này không phải bản sao lưu của Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Bản sao lưu này từ phiên bản Divine mới hơn. Hãy cập nhật ứng dụng rồi thử lại.';

  @override
  String get libraryBackupDamaged =>
      'Bản sao lưu này bị hỏng. Không có gì được khôi phục.';

  @override
  String get libraryBackupStorageFailed =>
      'Không thể đọc hoặc ghi tệp. Hãy kiểm tra dung lượng trống và thử lại.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Cài đặt nội dung NSFW được quản lý trên divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Video này bị giới hạn độ tuổi. Hãy quản lý cài đặt nội dung người lớn trên divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine không dung thứ cho nội dung phản cảm hoặc người dùng lạm dụng.';

  @override
  String get cameraTipsOpenLabel => 'Mẹo 6 giây';

  @override
  String get cameraTipsSheetTitle => 'Mẹo 6 giây';

  @override
  String get cameraTipsAttribution => 'Hướng dẫn bởi @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Cho công cụ này';

  @override
  String get cameraTipsMoreSection => 'Thêm mẹo 6 giây';

  @override
  String get cameraTipsAllSection => 'Xem hướng dẫn 6 giây';

  @override
  String get cameraTipsLoadErrorTitle => 'Không thể tải video hướng dẫn';

  @override
  String get cameraTipsLoadErrorRetry => 'Thử lại';

  @override
  String get cameraTipsEmptyMessage =>
      'Hãy quay lại sớm để xem các hướng dẫn 6 giây mới từ @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Phát hướng dẫn';

  @override
  String get cameraTipsPauseVideoLabel => 'Tạm dừng hướng dẫn';

  @override
  String get cameraTipsClosePlayerLabel => 'Đóng trình phát hướng dẫn';

  @override
  String get cameraTipsFullscreenLabel => 'Xem hướng dẫn toàn màn hình';

  @override
  String get cameraTipsExitFullscreenLabel => 'Thoát toàn màn hình';

  @override
  String get cameraTipsLoadingLabel => 'Đang tải hướng dẫn';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Nhạc: $work của $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Tác giả';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author trên $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Giấy phép';

  @override
  String get cameraTipsCreditEdited => 'Đã chỉnh sửa cho hướng dẫn này';

  @override
  String get cameraTipsVideoUnavailable => 'Hiện chưa xem trước được';

  @override
  String get cameraTipsQuickTipCapture =>
      'Chạm hoặc giữ nút chụp để quay các đoạn tối đa 6 giây, rồi chỉnh sửa trong trình biên tập.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Chạm nút chụp để chụp từng khung hình và tạo hoạt ảnh lặp lại.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Mời bạn bè cùng quay vòng lặp 6 giây chia đôi màn hình.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Chạm và giữ bất kỳ đâu trên khung xem trước vuông để quay vòng lặp 6 giây tức thì.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Mọi video Divine đều được quay trong ứng dụng để giữ bảng tin hoàn toàn do con người tạo ra.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Cắt clip, thêm âm thanh, vẽ hoặc dán nhãn — bản nháp của bạn luôn an toàn khi bạn khám phá.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Tùy chỉnh kiểu chữ và kéo đến bất kỳ vị trí nào trên khung hình.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Vẽ trực tiếp lên video, làm nổi bật khoảnh khắc hoặc che đi phần bạn muốn ẩn.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Thêm lượt nhắc, gợi ý hoặc nhãn trả lời để mọi người cùng tham gia vòng lặp của bạn.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Lồng nhạc, âm thanh riêng hoặc thuyết minh và căn chỉnh khớp với các clip.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Sắp xếp clip theo bố cục chia màn hình hoặc tách clip thành lớp phủ nổi.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Kết hợp hiệu ứng hình ảnh, bộ lọc hoặc chỉnh màu để tạo phong cách riêng cho vòng lặp.';

  @override
  String get videoRecorderShutterHintCapture => 'Chạm hoặc giữ để quay';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Chạm để chụp một khung hình';

  @override
  String get videoRecorderShutterHintClassic =>
      'Chạm và giữ bất kỳ đâu để quay';

  @override
  String get walletTitle => 'Ví';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu và Zap';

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
  String get walletDisabledMessage => 'Ví không khả dụng cho tài khoản này.';

  @override
  String get walletApprovalNeededTitle => 'Phê duyệt thiết lập ví';

  @override
  String get walletApprovalNeededBody =>
      'Trình ký của bạn cần quyền để thiết lập ví Cashu.';

  @override
  String get walletApprovalNeededAction => 'Thử lại';

  @override
  String get walletPendingRecoveryNotice =>
      'Đang kiểm tra giao dịch trước ở chế độ nền. Làm mới nếu số dư có vẻ chưa đủ.';

  @override
  String get walletRefreshTooltip => 'Làm mới ví';

  @override
  String get walletDepositAction => 'Nạp';

  @override
  String get walletWithdrawAction => 'Rút';

  @override
  String get walletReceiveTokenAction => 'Nhận token';

  @override
  String get walletSendTokenAction => 'Gửi token';

  @override
  String get walletDepositTitle => 'Nạp qua Lightning';

  @override
  String get walletAmountSatsLabel => 'Số lượng (sats)';

  @override
  String get walletCreateInvoiceAction => 'Tạo hóa đơn';

  @override
  String get walletInvoiceReadyTitle => 'Hóa đơn Lightning';

  @override
  String get walletCopyInvoiceAction => 'Sao chép hóa đơn';

  @override
  String get walletInvoiceCopied => 'Đã sao chép hóa đơn vào bộ nhớ tạm';

  @override
  String get walletCheckPaymentAction => 'Kiểm tra thanh toán';

  @override
  String get walletDismissAction => 'Đóng';

  @override
  String get walletWithdrawTitle => 'Thanh toán hóa đơn Lightning';

  @override
  String get walletInvoiceInputLabel => 'Hóa đơn BOLT11';

  @override
  String get walletPayInvoiceAction => 'Thanh toán hóa đơn';

  @override
  String get walletReceiveTokenTitle => 'Đổi token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Đổi';

  @override
  String get walletSendTokenTitle => 'Tạo token Cashu';

  @override
  String get walletExportTokenAction => 'Tạo token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu đã sẵn sàng';

  @override
  String get walletCopyTokenAction => 'Sao chép token';

  @override
  String get walletTokenCopied => 'Đã sao chép token vào bộ nhớ tạm';

  @override
  String get walletLightningAddressCopied => 'Đã sao chép địa chỉ Lightning';

  @override
  String get walletMintsSectionTitle => 'Mint';

  @override
  String get walletNoMintsConfigured => 'Chưa cấu hình mint nào.';

  @override
  String get walletAddMintAction => 'Thêm mint';

  @override
  String get walletAddMintTitle => 'Thêm mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL mint';

  @override
  String get walletHistorySectionTitle => 'Hoạt động gần đây';

  @override
  String get walletHistoryEmpty => 'Chưa có hoạt động ví.';

  @override
  String get walletHistoryReceived => 'Đã nhận';

  @override
  String get walletHistorySent => 'Đã gửi';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã thêm $count sats vào ví của bạn',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Hóa đơn chưa được thanh toán. Thanh toán rồi kiểm tra lại.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã đổi $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã tạo token $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã thanh toán $count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => 'Thanh toán đang chờ xác nhận.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Trạng thái thanh toán chưa chắc chắn — tiền có thể vẫn đang được xử lý. Hãy làm mới ví trước khi thử lại.';

  @override
  String get walletFeedbackMintAdded => 'Đã thêm mint';

  @override
  String get walletPaymentInsufficientBalance =>
      'Không đủ sats để trả số tiền và phí.';

  @override
  String get zapRecipientWalletUnavailable => 'Người này không thể nhận Zap.';

  @override
  String get walletGenericError => 'Thao tác ví thất bại';

  @override
  String get walletNotReadyError =>
      'Ví chưa sẵn sàng. Mở Ví trong Cài đặt để hoàn tất thiết lập.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Zap cho $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Gửi Zap';

  @override
  String get zapCustomAmountLabel => 'Số lượng tùy chỉnh (sats)';

  @override
  String get zapCommentLabel => 'Lời nhắn (có thể công khai)';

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
      'Số dư không đủ. Nạp sats qua Lightning để tiếp tục.';

  @override
  String get zapAddSatsAction => 'Thêm sats qua Lightning';

  @override
  String get zapSendingLabel => 'Đang gửi Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã Zap $count sats',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap đang chờ xác nhận';

  @override
  String get zapUncertainTitle => 'Trạng thái Zap chưa chắc chắn';

  @override
  String get zapUncertainBody =>
      'Thanh toán này có thể vẫn đang được xử lý. Đừng thử lại vội — hãy làm mới ví để kiểm tra trước.';

  @override
  String get zapFailedTitle => 'Zap thất bại';

  @override
  String get zapDoneAction => 'Xong';

  @override
  String get zapRetryAction => 'Thử lại';

  @override
  String get zapCancelAction => 'Hủy';

  @override
  String get walletPaymentSendingDisabled =>
      'Tính năng gửi Zap đã bị tắt cho tài khoản này.';

  @override
  String get walletPaymentInvalidInput =>
      'Vui lòng kiểm tra hóa đơn hoặc token rồi thử lại.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Hãy chuyển tiền trong ví trước';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Ví của bạn vẫn còn sats ecash. Hãy rút hoặc xuất số dư trước khi xóa tài khoản này — khóa ký đã xóa không thể khôi phục.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Một giao dịch ví vẫn đang xử lý ở nền. Hãy mở ví và làm mới cho đến khi hoàn tất trước khi xóa tài khoản này.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Bạn có một token Cashu đã xuất nhưng chưa có ai nhận. Hãy kiểm tra trạng thái hoặc thu hồi lại trước khi xóa tài khoản này.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Có tệp ví cục bộ trên thiết bị này nhưng không thể đọc khóa mã hóa của tệp. Hãy kiểm tra ví trước khi xóa tài khoản này.';

  @override
  String get walletOpenWalletAction => 'Mở ví';

  @override
  String get walletCustodyDisclosure =>
      'Số dư ecash được giữ bởi mint Cashu của bạn, không phải Divine. Divine không thể khôi phục tiền nếu một mint ngừng hoạt động hoặc ngừng chấp nhận token.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Tính năng gửi Zap và nạp mới đã bị tắt cho tài khoản này. Bạn vẫn có thể rút hoặc xuất số dư còn lại.';

  @override
  String get walletTakeBackTokenAction => 'Thu hồi lại';

  @override
  String get walletReviewPaymentAction => 'Xem lại thanh toán';

  @override
  String get walletReviewTokenAction => 'Xem lại token';

  @override
  String get walletPreviewAmountLabel => 'Số tiền';

  @override
  String get walletWithdrawFeeReserveLabel => 'Dự phòng phí tối đa';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Chỉnh sửa';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Token này đến từ một mint lạ ($mintHost). Chỉ nhận token từ các mint bạn tin tưởng.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Bạn đang có một hóa đơn nạp Lightning chưa hết hạn. Hãy mở ví và kiểm tra thanh toán trước khi xóa tài khoản này.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ví của bạn vẫn còn $count sats. Hãy rút hoặc xuất số dư trước khi xóa tài khoản này — khóa ký đã xóa không thể khôi phục.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Vẫn xóa';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Chấp nhận mất vĩnh viễn tiền trong ví?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Xóa tài khoản này sẽ xóa vĩnh viễn khóa ký của tài khoản. Mọi số dư ecash còn lại hoặc giao dịch đang chờ sẽ mất mãi mãi và Divine không thể khôi phục.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Xóa tài khoản này sẽ xóa vĩnh viễn khóa ký của tài khoản. $count sats còn lại của bạn sẽ mất mãi mãi và Divine không thể khôi phục.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => 'Xóa và mất tiền';

  @override
  String get yearInReviewTitle => '2026 qua những vòng lặp';

  @override
  String get yearInReviewUnavailable =>
      'Bản tổng kết của bạn hiện không có sẵn.';

  @override
  String yearInReviewThrough(String date) {
    return 'Đến $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Hiện số liệu của tôi';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString video được thích nhất của tôi';
  }

  @override
  String get yearInReviewTagline => 'Hẹn gặp ở vòng lặp tiếp theo.';

  @override
  String get yearInReviewPreview => 'Tạo bản tổng kết của tôi';

  @override
  String get yearInReviewSharePost => 'Chia sẻ bài đăng';

  @override
  String get yearInReviewPublicPost =>
      'Ai cũng có thể xem và chia sẻ bài đăng này.';

  @override
  String get yearInReviewPost => 'Đăng lên Divine';

  @override
  String get yearInReviewCommunity => 'Một năm của Divine qua những vòng lặp';

  @override
  String get yearInReviewPosts => 'Video tôi đã đăng';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Người đã xem kể từ $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Một số video không có sẵn và đã bị bỏ qua trong bản tổng kết.';

  @override
  String get watchHistoryTitle => 'Lịch sử xem';

  @override
  String get watchHistorySettingsSubtitle =>
      'Video bạn đã xem trên thiết bị này';

  @override
  String get watchHistoryEmptyTitle => 'Chưa xem gì cả';

  @override
  String get watchHistoryEmptyMessage =>
      'Video bạn xem sẽ xuất hiện ở đây để bạn dễ tìm lại.';

  @override
  String get watchHistoryClearLabel => 'Xóa lịch sử xem';

  @override
  String get watchHistoryClearConfirmTitle => 'Xóa lịch sử xem của bạn?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Lịch sử sẽ bị xóa khỏi thiết bị này và không thể hoàn tác. Video bạn đã xem có thể xuất hiện lại trong bảng tin của bạn.';

  @override
  String get watchHistoryClearConfirmButton => 'Xóa';

  @override
  String get watchHistoryClearFailed =>
      'Không thể xóa lịch sử xem của bạn. Hãy thử lại.';

  @override
  String get desktopRailActivity => 'Hoạt động';

  @override
  String get desktopRailLibrary => 'Thư viện';

  @override
  String get desktopRailCreate => 'Tạo';

  @override
  String get desktopToggleAutoAdvance => 'Tự động chuyển video';

  @override
  String get desktopToggleReactions => 'Phản hồi';

  @override
  String get desktopAboutMadeWith => 'Làm cùng';

  @override
  String get desktopProvenanceVerified => 'Đã xác minh';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Quay bằng camera Divine và ký ngay trên thiết bị.';

  @override
  String get desktopProvenanceHowWeVerify => 'Cách chúng tôi xác minh';

  @override
  String get desktopMenuComment => 'Bình luận';

  @override
  String get desktopCopyLink => 'Sao chép liên kết';

  @override
  String get desktopShareTitle => 'Chia sẻ loop';

  @override
  String get desktopShareSendTo => 'Gửi tới';

  @override
  String get desktopShareSaveToLibrary => 'Lưu vào Thư viện';

  @override
  String get desktopShareEscToClose => 'Esc để đóng';

  @override
  String get desktopCreatorLatestLoops => 'Loop mới nhất';

  @override
  String get desktopCreatorOpenProfile => 'Mở hồ sơ';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name đang theo dõi';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first và $second đang theo dõi';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first, $second và $count người khác đang theo dõi';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Hồ sơ đã xác nhận';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Xem cách hồ sơ này được xác nhận';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Hồ sơ này đã xác nhận quyền kiểm soát các tài khoản bên dưới.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation xác nhận quyền kiểm soát các tài khoản đã liên kết, không phải danh tính pháp lý.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Mở hồ sơ $platform của $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Tài khoản đã liên kết';
}
