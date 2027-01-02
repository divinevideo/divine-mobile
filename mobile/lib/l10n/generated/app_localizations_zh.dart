// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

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
  String get homeNewCreator => '新创作者';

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
    return '切换到 $account 以打开这条消息吗？';
  }

  @override
  String get notificationSettingsDirectMessages => '私信';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      '显示通知，但不显示发送者姓名或消息内容。';

  @override
  String get dmNotificationMessageUnavailable => '这条消息无法查看。';

  @override
  String get devOptionsClipRecovery => '片段恢复';

  @override
  String get devOptionsClipRecoveryDescription =>
      '查找存储在其他账号下的录制内容，以及已无任何记录引用的视频文件。';

  @override
  String get devOptionsClipRecoveryScan => '扫描';

  @override
  String get devOptionsClipRecoveryFailure => '片段恢复失败';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return '当前可见：$clips 个片段，$drafts 个草稿';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => '隐藏在其他账号下';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '$clips 个片段，$drafts 个草稿';
  }

  @override
  String get devOptionsClipRecoveryClaim => '移至此账号';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return '无引用的文件：$count 个（$size）';
  }

  @override
  String get devOptionsClipRecoveryImport => '在库中重建';

  @override
  String get devOptionsClipRecoveryEmpty => '没有可恢复的内容';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return '已恢复 $count 个片段';
  }

  @override
  String get devOptionsClipRecoveryCopied => '已复制恢复报告';

  @override
  String get devOptionsStorageFootprint => '存储占用';

  @override
  String get devOptionsStorageFootprintDescription =>
      '应用写入的所有目录。清除缓存只能释放其中一部分。';

  @override
  String get devOptionsStorageFootprintMeasure => '测量';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return '共计：$size';
  }

  @override
  String get devOptionsStorageFootprintCopied => '已复制存储报告';

  @override
  String get devOptionsStorageFootprintFailure => '无法测量存储占用';

  @override
  String get feedTuningMoreLabel => '更多这类内容';

  @override
  String get feedTuningLessLabel => '少看这类内容';

  @override
  String get feedTuningUndo => '撤销';

  @override
  String get dmMessageBubbleVideoReplyHint => '打开引用的视频';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSecureAccount => '保护你的账号';

  @override
  String get settingsSessionExpired => '登录已过期';

  @override
  String get settingsSessionExpiredSubtitle => '重新登录即可恢复完整访问权限';

  @override
  String get settingsAccountRestoreFailed => '账号恢复失败';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      '我们无法在这台设备上解锁该账号。重新登录它意味着要退出你现在使用的账号。';

  @override
  String get settingsCreatorAnalytics => '创作者数据';

  @override
  String get settingsSupportCenter => '帮助中心';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsBlueskyPublishing => 'Bluesky 发布';

  @override
  String get settingsBlueskyPublishingSubtitle => '管理同步到 Bluesky 的跨平台发布';

  @override
  String get settingsNostrSettings => 'Nostr 设置';

  @override
  String get settingsIntegratedApps => '集成应用';

  @override
  String get settingsIntegratedAppsSubtitle => '获准在 Divine 内运行的第三方应用';

  @override
  String get settingsExperimentalFeatures => '实验性功能';

  @override
  String get settingsExperimentalFeaturesSubtitle => '可能会偶尔抽风的小调整，好奇就试试看。';

  @override
  String get settingsLegal => '法律信息';

  @override
  String get settingsIntegrationPermissions => '集成权限';

  @override
  String get settingsIntegrationPermissionsSubtitle => '查看并撤销已记住的集成授权';

  @override
  String settingsVersion(String version) {
    return '版本 $version';
  }

  @override
  String get settingsVersionEmpty => '版本';

  @override
  String get settingsDeveloperModeAlreadyEnabled => '开发者模式已开启';

  @override
  String get settingsDeveloperModeEnabled => '开发者模式开启啦！';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '再点 $count 次即可开启开发者模式';
  }

  @override
  String get settingsShareDivine => '与朋友分享 Divine';

  @override
  String get settingsSwitchAccount => '切换账号';

  @override
  String get settingsAddAnotherAccount => '添加其他账号';

  @override
  String get settingsAccountSwitchFailed => '切换账号失败，请重试。';

  @override
  String get settingsUnsavedDraftsTitle => '未保存的草稿';

  @override
  String get settingsUploadInProgressTitle => '正在上传';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '视频',
      one: '视频',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '视频会作为草稿留在这个账号里',
      one: '视频会作为草稿留在这个账号里',
    );
    return '你还有 $count 个$_temp0正在上传。切换账号会中断上传——$_temp1。';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '草稿',
      one: '草稿',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '草稿',
      one: '草稿',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '它们',
      one: '它',
    );
    return '你有 $count 条未保存的$_temp0。切换账号会保留你的$_temp1，但建议先把$_temp2发布或检查一下。';
  }

  @override
  String get settingsCancel => '取消';

  @override
  String get settingsSwitchAnyway => '仍然切换';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      '该账号的登录状态已过期。重新登录它意味着要退出你现在使用的账号。';

  @override
  String get settingsAppVersionLabel => '应用版本';

  @override
  String get settingsAppLanguage => '应用语言';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language（系统默认）';
  }

  @override
  String get settingsAppLanguageTitle => '应用语言';

  @override
  String get settingsAppLanguageDescription => '选择应用界面使用的语言';

  @override
  String get settingsAppLanguageUseDeviceLanguage => '跟随系统语言';

  @override
  String get settingsGeneralTitle => '通用设置';

  @override
  String get settingsContentSafetyTitle => '内容与安全';

  @override
  String get settingsPrivacySubtitle => '选择你分享哪些使用数据';

  @override
  String get privacySettingsAnalyticsSection => '数据分析';

  @override
  String get privacySettingsShareUsage => '分享使用数据';

  @override
  String get privacySettingsShareUsageSubtitle =>
      '帮我们了解大家实际在用什么。关闭后，这台设备上排队等待的数据会被删除。崩溃报告仍会发送，方便我们修复问题。';

  @override
  String get privacySettingsSaveFailed => '没能保存。使用数据暂时保持关闭。';

  @override
  String get privacySettingsMessagesSection => '消息';

  @override
  String get privacySettingsTypingIndicators => '输入状态提示';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      '看到有人正在给你输入消息。待后续更新让 Divine 能分享这项功能后，对方也会看到你正在输入。';

  @override
  String get privacySettingsTypingSaveFailed => '没能保存。输入状态提示保持原样。';

  @override
  String get generalSettingsSectionIntegrations => '集成';

  @override
  String get generalSettingsSectionViewing => '观看';

  @override
  String get generalSettingsSectionCreating => '创作';

  @override
  String get generalSettingsSectionApp => '应用';

  @override
  String get appearanceSettingsTitle => '外观';

  @override
  String get appearanceSettingsSubtitle => '选择 Divine 在这台设备上的样子';

  @override
  String get appearanceSettingsSystem => '跟随系统';

  @override
  String get appearanceSettingsLight => '浅色';

  @override
  String get appearanceSettingsDark => '深色';

  @override
  String get appearanceSettingsTextSize => '文字大小';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle => '跟随设备上设置的文字大小';

  @override
  String get appearanceSettingsTextSizeSmall => '小';

  @override
  String get appearanceSettingsTextSizeMedium => '中';

  @override
  String get appearanceSettingsTextSizeLarge => '大';

  @override
  String get appearanceSettingsTextSizeExtraLarge => '特大';

  @override
  String get generalSettingsClosedCaptions => '隐藏字幕';

  @override
  String get generalSettingsClosedCaptionsSubtitle => '视频带字幕时自动显示';

  @override
  String get generalSettingsVideoShapeSquareOnly => '仅方形视频';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle => '让信息流保持经典方形格式';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '次循环',
    );
    return '累计 $compactCount $_temp0';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '累计 $compactCount 次';
  }

  @override
  String get generalSettingsShowTotalLoops => '显示总循环次数';

  @override
  String get generalSettingsShowTotalLoopsSubtitle => '创作者所有视频的循环总次数';

  @override
  String get generalSettingsShowVideoLoops => '显示视频循环次数';

  @override
  String get generalSettingsShowVideoLoopsSubtitle => '你正在观看的视频已经循环了多少次';

  @override
  String get generalSettingsShowPublishedDate => '显示发布日期';

  @override
  String get generalSettingsShowPublishedDateSubtitle => '你正在观看的视频的发布时间';

  @override
  String get contentPreferencesTitle => '内容偏好';

  @override
  String get contentPreferencesContentFilters => '内容过滤';

  @override
  String get contentPreferencesContentFiltersSubtitle => '管理内容警告过滤';

  @override
  String get contentPreferencesContentLanguage => '内容语言';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language（系统默认）';
  }

  @override
  String get contentPreferencesTagYourVideos => '给你的视频标上语言，方便观众筛选内容。';

  @override
  String get contentPreferencesUseDeviceLanguage => '跟随系统语言（默认）';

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
  String get contentPreferencesAudioSharing => '允许他人二次使用我的音频';

  @override
  String get contentPreferencesAudioSharingSubtitle => '开启后，其他人可以使用你视频中的音频';

  @override
  String get contentPreferencesMusicMode => '音乐模式';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      '关掉会压扁乐器声的降噪处理。更适合音乐，人声会糙一点。';

  @override
  String get contentPreferencesAccountLabels => '账号标签';

  @override
  String get contentPreferencesAccountLabelsEmpty => '为自己的内容打标签';

  @override
  String get contentPreferencesAccountContentLabels => '账号内容标签';

  @override
  String get contentPreferencesClearAll => '全部清除';

  @override
  String get contentPreferencesSelectAllThatApply => '选择所有适用于你账号的标签';

  @override
  String get contentPreferencesDoneNoLabels => '完成（未选标签）';

  @override
  String contentPreferencesDoneCount(int count) {
    return '完成（已选 $count 个）';
  }

  @override
  String get contentFiltersAdultContent => '成人内容';

  @override
  String get contentFiltersViolenceGore => '暴力与血腥';

  @override
  String get contentFiltersSubstances => '酒精与药物';

  @override
  String get contentFiltersOther => '其他';

  @override
  String get contentFiltersShow => '显示';

  @override
  String get contentFiltersWarn => '提醒';

  @override
  String get contentFiltersFilterOut => '过滤';

  @override
  String get contentFiltersShowDescription => '照常播放';

  @override
  String get contentFiltersWarnDescription => '先征求你的同意';

  @override
  String get contentFiltersFilterOutDescription => '从不显示';

  @override
  String get contentFiltersAgeGateTitle => '确认你已年满 18 周岁';

  @override
  String get contentFiltersAgeGateBody => '即可解锁带锁标记的筛选项。';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '打开“$settingsPage”';
  }

  @override
  String get profileBlockedAccountNotAvailable => '该账号不可用';

  @override
  String get profileInvalidId => '无效的个人资料 ID';

  @override
  String profileShareSubject(String displayName) {
    return 'Divine 上的 $displayName';
  }

  @override
  String get profileShareFailed => '分享主页失败，请重试。';

  @override
  String get profileShowLessForYou => '在“为你推荐”中减少这位创作者的视频';

  @override
  String get profileRestoreForYou => '在“为你推荐”中恢复这位创作者的视频推荐频率';

  @override
  String get profileCopyPublicKey => '复制公钥（npub）';

  @override
  String get profileGetEmbedCode => '获取嵌入代码';

  @override
  String get profilePublicKeyCopied => '公钥已复制到剪贴板';

  @override
  String get profileEmbedCodeCopied => '嵌入代码已复制到剪贴板';

  @override
  String get profileMoreTooltip => '更多';

  @override
  String get profileMoreSemanticLabel => '更多选项';

  @override
  String get profileAvatarLightboxBarrierLabel => '关闭头像';

  @override
  String get profileAvatarLightboxCloseSemanticLabel => '关闭头像预览';

  @override
  String get profileFollowingLabel => '已关注';

  @override
  String get profileFollowLabel => '关注';

  @override
  String get profileBlockedLabel => '已屏蔽';

  @override
  String get profileFollowersLabel => '粉丝';

  @override
  String get profileFollowingStatLabel => '关注';

  @override
  String get profileVideosLabel => '视频';

  @override
  String get profileCollabsLabel => '合作';

  @override
  String get profileLikedLabel => '已点赞';

  @override
  String get profileRepostsLabel => '转发';

  @override
  String get profileListsLabel => '列表';

  @override
  String get profileCommentsLabel => '评论';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个合作邀请待发送',
      one: '还有 1 个合作邀请待发送',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail => '邀请还在队列里，点这里重试。';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return '《$title》。点这里重试。';
  }

  @override
  String get profileCollaboratorInviteRetryAction => '重试';

  @override
  String get profileCollaboratorInviteRetryingAction => '重试中';

  @override
  String get profileSaveFailedTitle => '你的个人资料更改未发送';

  @override
  String get profileSaveFailedDetail => '我们保留了这些更改。点重试立即发送。';

  @override
  String get profileSaveRetryAction => '重试';

  @override
  String get profileSaveRetryingAction => '重试中';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$relays 没有响应，所以我们无法确认你的个人资料是否有更新的更改。请重试，或移除没有响应的中继。',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine 的中继没有响应，所以我们无法确认你的个人资料是否有更新的更改。过一会儿再试。';

  @override
  String get profileCollaboratorInviteRetryUnavailable => '暂时无法重试合作邀请。';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个合作邀请待发送。',
      one: '还有 1 个合作邀请待发送。',
      zero: '合作邀请已全部发送。',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位协作者无法接收邀请。',
      one: '1 位协作者无法接收邀请。',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count 位用户';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '屏蔽 $displayName？';
  }

  @override
  String get profileBlockExplanation => '屏蔽用户后：';

  @override
  String get profileBlockBulletHidePosts => '对方的帖子不会出现在你的信息流中。';

  @override
  String get profileBlockBulletCantView => '对方将无法查看你的主页、关注你或查看你的帖子。';

  @override
  String get profileBlockBulletNoNotify => '对方不会收到此操作的通知。';

  @override
  String get profileBlockBulletYouCanView => '你仍可查看对方的主页。';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '屏蔽 $displayName';
  }

  @override
  String get profileCancelButton => '取消';

  @override
  String get profileLearnMore => '了解更多';

  @override
  String profileUnblockTitle(String displayName) {
    return '取消屏蔽 $displayName？';
  }

  @override
  String get profileUnblockExplanation => '取消屏蔽该用户后：';

  @override
  String get profileUnblockBulletShowPosts => '对方的帖子会重新出现在你的信息流中。';

  @override
  String get profileUnblockBulletCanView => '对方将能够查看你的主页、关注你并查看你的帖子。';

  @override
  String get profileUnblockBulletNoNotify => '对方不会收到此操作的通知。';

  @override
  String get profileLearnMoreAt => '了解更多：';

  @override
  String get profileUnblockButton => '取消屏蔽';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '取消关注 $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '屏蔽 $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '取消屏蔽 $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '举报 $displayName';
  }

  @override
  String get profileCardAwardBadge => '颁发徽章';

  @override
  String get profileCardUnwatched => '你还没看过的视频';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '给 $displayName 颁发徽章';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '把 $displayName 加入列表';
  }

  @override
  String get profileNoCollabsTitle => '还没有合作';

  @override
  String get profileCollabsOwnEmpty => '你参与合作的视频会显示在这里。';

  @override
  String get profileCollabsOtherEmpty => 'TA 参与合作的视频会显示在这里。';

  @override
  String get profileErrorLoadingCollabs => '加载合作视频出错';

  @override
  String get profileNoSavedVideosTitle => '还没有收藏';

  @override
  String get profileSavedOwnEmpty => '在分享面板里收藏视频，就会显示在这里。';

  @override
  String get profileErrorLoadingSaved => '加载收藏视频出错';

  @override
  String get profileSavedPrivateItemsLocked => '无法解锁你的私密收藏，所以可能缺了一些。下拉即可重试。';

  @override
  String get profileNoCommentsOwnTitle => '还没有评论';

  @override
  String get profileNoCommentsOtherTitle => '还没有评论';

  @override
  String get profileCommentsOwnEmpty => '你的评论和回复会显示在这里。';

  @override
  String get profileCommentsOtherEmpty => 'TA 的评论和回复会显示在这里。';

  @override
  String get profileErrorLoadingComments => '加载评论出错';

  @override
  String get profileVideoRepliesSection => '视频回复';

  @override
  String get profileCommentsSection => '评论';

  @override
  String get profileEditLabel => '编辑';

  @override
  String get profileLibraryLabel => '作品库';

  @override
  String get profileNoLikedVideosTitle => '还没有点赞';

  @override
  String get profileLikedOwnEmpty => '看到心动的内容就点个爱心，你的点赞会显示在这里。';

  @override
  String get profileLikedOtherEmpty => '还没有内容打动 TA，再等等吧。';

  @override
  String get profileErrorLoadingLiked => '加载点赞视频出错';

  @override
  String get profileNoRepostsTitle => '还没有转发';

  @override
  String get profileRepostsOwnEmpty => '看到值得分享的内容？转发一下，它就会出现在这里。';

  @override
  String get profileRepostsOtherEmpty => 'TA 还没有转发过内容，转发后会显示在这里。';

  @override
  String get profileErrorLoadingReposts => '加载转发视频出错';

  @override
  String get profileNoVideosTitle => '还没有视频';

  @override
  String get profileVideoSearchLabel => '搜索视频';

  @override
  String get profileVideoSearchOwnTitle => '搜索你的视频';

  @override
  String profileVideoSearchTitle(String name) {
    return '搜索 $name 的视频';
  }

  @override
  String get profileVideoSearchSubtitle => '按标题、简介或话题标签查找任意视频。';

  @override
  String get profileNoVideosOwnSubtitle => '舞台已经搭好，开始发布吧，你的视频会在这里安家。';

  @override
  String get profileNoVideosOtherSubtitle => '全世界都在等。关注 TA，就不会错过。';

  @override
  String profileVideoThumbnailLabel(int number) {
    return '视频缩略图 $number';
  }

  @override
  String get profileVideoPinnedValue => '已置顶';

  @override
  String get profilePinSuccess => '已置顶到你的主页顶部。';

  @override
  String get profileUnpinSuccess => '已取消置顶，回到原来的位置。';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '最多可以置顶 $count 个视频。取消一个置顶来腾出位置。',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed => '无法连接网络。请检查连接后重试。';

  @override
  String get profilePinFailed => '无法置顶这个视频，再试一次。';

  @override
  String get profileUnpinFailed => '无法取消置顶这个视频，再试一次。';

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
  String get profileShowMore => '显示更多';

  @override
  String get profileShowLess => '收起';

  @override
  String get dmMessageDisplayLimitReached => '此消息的其余部分不会显示。';

  @override
  String get profileCompleteYourProfile => '完善你的资料';

  @override
  String get profileCompleteSubtitle => '添加名字、简介和头像，马上开始';

  @override
  String get profilePleaseTryAgain => '请重试';

  @override
  String get profileSecureYourAccount => '保护你的账号';

  @override
  String get profileSecureSubtitle => '添加邮箱和密码，即可在任意设备上找回账号';

  @override
  String get profileRetryButton => '重试';

  @override
  String get profileSessionExpired => '登录已过期';

  @override
  String get profileSignInToRestore => '重新登录即可恢复完整访问权限';

  @override
  String get profileSignInButton => '登录';

  @override
  String get profileMaybeLaterLabel => '以后再说';

  @override
  String get profileSecurePrimaryButton => '添加邮箱和密码';

  @override
  String get profileCompletePrimaryButton => '更新你的资料';

  @override
  String get profileLoopsLabel => '循环';

  @override
  String get profileLikesLabel => '点赞';

  @override
  String get profileMyLibraryLabel => '我的作品库';

  @override
  String get profileMessageLabel => '私信';

  @override
  String get profileShareLabel => '分享主页';

  @override
  String get profileDeletedAccountName => '已注销账号';

  @override
  String get inboxActionReportVanishedAccount => '举报此账号';

  @override
  String get inboxActionBlockVanishedAccount => '屏蔽此账号';

  @override
  String get inboxActionUnblockVanishedAccount => '取消屏蔽此账号';

  @override
  String get inboxBlockedVanishedAccount => '已屏蔽此账号';

  @override
  String get inboxUnblockedVanishedAccount => '已取消屏蔽此账号';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      '这会从你的收件箱中移除这段会话。如果对方再次给你发消息，会开始一个新会话。';

  @override
  String get inboxConversationDeletedAccountSubtitle => '该账号已注销';

  @override
  String get profileUserFallback => '用户';

  @override
  String get profileLinkCopied => '主页链接已复制';

  @override
  String get profileSetupEditProfileTitle => '编辑资料';

  @override
  String get nostrSettingsNip05ProfileRequired => '添加 NIP-05 地址前，请先设置个人资料。';

  @override
  String get nostrSettingsNip05CreateProfileAction => '创建个人资料';

  @override
  String get profileSetupBackLabel => '返回';

  @override
  String get profileSetupAboutNostr => '关于 Nostr';

  @override
  String get profileSetupProfilePublished => '资料发布成功！';

  @override
  String get profileSetupUnsavedChangesTitle => '保存更改？';

  @override
  String get profileSetupUnsavedChangesSubtitle => '离开前保存你的修改，或者放弃它们继续。';

  @override
  String get profileSetupUnsavedChangesSaveButton => '保存更改';

  @override
  String get profileSetupUnsavedChangesDiscardButton => '放弃更改';

  @override
  String get profileSetupUnsavedChangesKeepButton => '继续编辑';

  @override
  String get profileSetupCreateNewProfile => '创建新资料？';

  @override
  String get profileSetupNoExistingProfile =>
      '我们没有在你的中继上找到已有资料。发布会创建一份新资料，继续吗？';

  @override
  String get profileSetupPublishButton => '发布';

  @override
  String get profileSetupUsernameTaken => '用户名刚被抢注了，请换一个。';

  @override
  String get profileSetupClaimFailed => '注册用户名失败，请重试。';

  @override
  String get profileSetupPublishFailed => '发布资料失败，请重试。';

  @override
  String get profileSetupNoRelaysConnected => '无法连接网络。请检查连接后重试。';

  @override
  String get profileSetupDisplayNameLabel => '昵称';

  @override
  String get profileSetupDisplayNameRequired => '请输入昵称';

  @override
  String get profileSetupBioLabel => '简介（可选）';

  @override
  String get profileSetupWebsiteLabel => '网站（可选）';

  @override
  String get profileSetupPublicKeyLabel => '公钥（npub）';

  @override
  String get profileSetupUsernameLabel => '用户名（可选）';

  @override
  String get profileSetupUsernameHelper =>
      '请只用英文字母（a-z）、数字和连字符：用户名会成为你的网址 yourname.divine.video。空格和符号可以写进“昵称”。';

  @override
  String get profileSetupSaveButton => '保存';

  @override
  String get profileSetupSavingButton => '保存中...';

  @override
  String get profileSetupImageUrlTitle => '添加图片链接';

  @override
  String get profileSetupImageSelectionFailed => '选择图片失败，请在下方粘贴图片链接。';

  @override
  String get profileSetupImagesTypeGroup => '图片';

  @override
  String get cameraPickErrorPermissionDenied => '相机权限已关闭，请在设置中开启后拍照。';

  @override
  String get cameraPickErrorPermissionRestricted => '此设备不允许访问相机。';

  @override
  String get cameraPickErrorBusy => '选择器已经打开，请关闭后重试。';

  @override
  String get cameraPickErrorGeneric => '无法打开相机，请重试。';

  @override
  String get profileSetupGotItButton => '知道了';

  @override
  String get profileSetupUploadFailedGeneric => '上传失败，请稍后重试。';

  @override
  String get profileSetupUploadNetworkError => '网络错误：请检查网络连接后重试。';

  @override
  String get profileSetupUploadAuthError => '认证错误：请退出登录后重新登录。';

  @override
  String get profileSetupUploadFileTooLarge => '文件过大：请选择更小的图片（最大 10MB）。';

  @override
  String get profileSetupUploadServerError => '上传失败。我们的服务器暂时开小差了，请稍后再试。';

  @override
  String get profileSetupBannerClearButton => '清除头图';

  @override
  String get profileSetupBannerChangeColor => '横幅颜色';

  @override
  String get profileSetupChangeBannerTitle => '更改横幅';

  @override
  String get profileSetupBannerColorPickerTitle => '更改横幅颜色';

  @override
  String get profileSetupBannerColorCustom => '自定义';

  @override
  String get profileSetupBannerColorNone => '无颜色';

  @override
  String get profileSetupBannerColorLime => '青柠色';

  @override
  String get profileSetupBannerColorYellow => '黄色';

  @override
  String get profileSetupBannerColorViolet => '紫罗兰色';

  @override
  String get profileSetupBannerColorPink => '粉色';

  @override
  String get profileSetupBannerColorOrange => '橙色';

  @override
  String get profileSetupBannerColorPurple => '紫色';

  @override
  String get profileSetupAvatarClearButton => '移除照片';

  @override
  String get profileSetupImageTakePhoto => '拍照';

  @override
  String get profileSetupImageUploadFromCameraRoll => '从相册上传';

  @override
  String get profileSetupImagePasteLink => '粘贴图片链接';

  @override
  String get profileSetupEditAvatarLabel => '编辑头像';

  @override
  String get profileSetupEditBannerLabel => '编辑横幅';

  @override
  String get profileSetupUsernameChecking => '正在检查可用性...';

  @override
  String get profileSetupUsernameAvailable => '用户名可用！';

  @override
  String get profileSetupUsernameTakenIndicator => '用户名已被占用';

  @override
  String get profileSetupUsernameReserved => '该用户名已被保留';

  @override
  String get profileSetupContactSupport => '联系客服';

  @override
  String get profileSetupCheckAgain => '再查一次';

  @override
  String get profileSetupUsernameBurned => '该用户名已不可用';

  @override
  String get profileSetupUsernameInvalidFormat => '仅允许英文字母（a-z）、数字和连字符';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement => '用户名不能以连字符开头或结尾';

  @override
  String get profileSetupUsernameInvalidLength => '用户名长度须为 3-63 个字符';

  @override
  String get profileSetupUsernameNetworkError => '无法检查可用性，请重试。';

  @override
  String get profileSetupUsernameInvalidFormatGeneric => '用户名格式无效';

  @override
  String get profileSetupUsernameCheckFailed => '检查可用性失败';

  @override
  String get profileSetupUsernameReservedTitle => '用户名已被保留';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return '$username 这个名称已被保留。告诉我们它为什么应该属于你。';
  }

  @override
  String get profileSetupUsernameReservedHint => '例如：这是我的品牌名、艺名等。';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      '已经联系过客服？点“再查一次”看看是否已经释放给你。';

  @override
  String get profileSetupSupportRequestSent => '请求已发送！我们会尽快回复你。';

  @override
  String get profileSetupCouldntOpenEmail => '无法打开邮箱。请发送至：names@divine.video';

  @override
  String get profileSetupSendRequest => '发送请求';

  @override
  String get profileSetupUseOwnNip05 => '使用你自己的 NIP-05 地址';

  @override
  String get profileSetupUseOwnNip05Helper =>
      '像 you@yourdomain.com 这样的名称，指向你的 Nostr 账号。没有自己的域名？跳过就好：你的 divine.video 用户名已经够用了。';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 地址';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'NIP-05 格式无效（例如 name@domain.com）';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'divine.video 请使用上方的用户名输入框';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 地址';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      '使用你的 divine.video 用户名，或将你的昵称指向你自己控制的域名上的 NIP-05 地址。';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => '保存 NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 已保存';

  @override
  String get nostrSettingsNip05SaveFailed => '无法保存 NIP-05，请重试。';

  @override
  String get profileSetupNip05ConfirmTitle => '使用自己的 NIP-05？';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 会把 you@yourdomain.com 这样的名称映射到你的 Nostr 身份。你需要控制该域名，并在正确的路径托管验证文件。如果配置有误，别人会找不到你，你的认证昵称也会消失。请确认已设置好再继续。';

  @override
  String get profileSetupNip05ConfirmContinue => '继续';

  @override
  String get profileSetupNip05ConfirmCancel => '取消';

  @override
  String get profileSetupProfilePicturePreview => '头像预览';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine 构建于 Nostr 之上，';

  @override
  String get nostrInfoIntroDescription => ' 一个抗审查的开放协议，让人们在网上交流时不必依赖某一家公司或平台。';

  @override
  String get nostrInfoIntroIdentity => '注册 Divine 时，你会获得一个全新的 Nostr 身份。';

  @override
  String get nostrInfoOwnership =>
      'Nostr 让你拥有自己的内容、身份和社交图谱，可以跨多个应用使用。这意味着更多选择、更少锁定，以及一个更健康、更有韧性的社交互联网。';

  @override
  String get nostrInfoLingo => 'Nostr 黑话：';

  @override
  String get nostrInfoNpubLabel => 'npub：';

  @override
  String get nostrInfoNpubDescription =>
      ' 你的 Nostr 公开地址。可以放心分享，别人可以通过它在各个 Nostr 应用里找到你、关注你或给你发消息。';

  @override
  String get nostrInfoNsecLabel => 'nsec：';

  @override
  String get nostrInfoNsecDescription => ' 你的私钥，也是所有权证明。它能完全控制你的 Nostr 身份，所以';

  @override
  String get nostrInfoNsecWarning => '一定要保密！';

  @override
  String get nostrInfoUsernameLabel => 'Nostr 用户名（NIP-05 地址）：';

  @override
  String get nostrInfoUsernameDescription =>
      ' 一个可读的名字（比如 @name.divine.video），指向你的 npub。它让你的 Nostr 身份更容易识别和验证，类似邮箱地址。';

  @override
  String get nostrInfoLearnMoreAt => '了解更多：';

  @override
  String get nostrInfoGotIt => '知道了！';

  @override
  String get videoGridRefreshLabel => '正在寻找更多视频';

  @override
  String get videoGridOptionsTitle => '视频选项';

  @override
  String get videoGridEditVideo => '编辑视频';

  @override
  String get videoGridPinVideo => '置顶视频';

  @override
  String get videoGridUnpinVideo => '取消置顶';

  @override
  String get videoGridDeleteVideo => '删除视频';

  @override
  String get videoGridDeletingContent => '正在删除内容...';

  @override
  String get exploreTabFeatured => '精选';

  @override
  String get exploreTabClassics => '经典';

  @override
  String get exploreTabLatest => '最近';

  @override
  String get exploreTabNew => '最新';

  @override
  String get exploreTabNewDiviners => '新 Diviners';

  @override
  String get exploreTabPopular => '热门';

  @override
  String get exploreTabCategories => '分类';

  @override
  String get exploreTabForYou => '为你推荐';

  @override
  String get exploreTabLists => '列表';

  @override
  String get exploreTabIntegratedApps => '集成应用';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return '由 $sponsor 赞助';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name，有赞助';
  }

  @override
  String get featuredTabEmpty => '这里还没有内容。稍后再来看看。';

  @override
  String get featuredTabLoadFailed => '无法加载此合集。';

  @override
  String get featuredTabRetry => '重试';

  @override
  String get exploreNoVideosAvailable => '暂无视频';

  @override
  String get exploreErrorLoadingLists => '加载列表出错，请重试。';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条新视频',
      one: '1 条新视频',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => '播放视频';

  @override
  String get videoPlayerMute => '视频静音';

  @override
  String get videoPlayerUnmute => '取消静音';

  @override
  String get videoPlayerTapHint => '点按播放或暂停，双击点赞。';

  @override
  String get videoSettingsMenuOpen => '打开播放设置';

  @override
  String get videoSettingsMenuClose => '关闭播放设置';

  @override
  String get videoSettingsCaptionsEnable => '开启字幕';

  @override
  String get videoSettingsCaptionsDisable => '关闭字幕';

  @override
  String get videoSettingsAutoAdvanceOn => '自动连播已开启';

  @override
  String get videoSettingsAutoAdvanceOff => '自动连播已关闭';

  @override
  String get videoSettingsCaptionsOn => '字幕已开启';

  @override
  String get videoSettingsCaptionsOff => '字幕已关闭';

  @override
  String get videoSettingsReactionsOn => '反应已开启';

  @override
  String get videoSettingsReactionsOff => '反应已关闭';

  @override
  String get videoSettingsReactionsEnable => '显示反应';

  @override
  String get videoSettingsReactionsDisable => '隐藏反应';

  @override
  String get feedReactionDismiss => '隐藏此反应';

  @override
  String get feedReactionOpenComment => '在评论中打开';

  @override
  String get contentWarningLabel => '内容警告';

  @override
  String get contentWarningNudity => '裸露';

  @override
  String get contentWarningSexualContent => '性内容';

  @override
  String get contentWarningPornography => '色情内容';

  @override
  String get contentWarningGraphicMedia => '引人不适画面';

  @override
  String get contentWarningViolence => '暴力';

  @override
  String get contentWarningSelfHarm => '自残';

  @override
  String get contentWarningDrugUse => '药物滥用';

  @override
  String get contentWarningAlcohol => '酒精';

  @override
  String get contentWarningTobacco => '烟草';

  @override
  String get contentWarningGambling => '赌博';

  @override
  String get contentWarningProfanity => '粗口';

  @override
  String get contentWarningFlashingLights => '闪烁灯光';

  @override
  String get contentWarningAiGenerated => 'AI 生成';

  @override
  String get contentWarningSpoiler => '剧透';

  @override
  String get contentWarningSensitiveContent => '敏感内容';

  @override
  String get contentWarningDescNudity => '包含裸露或半裸内容';

  @override
  String get contentWarningDescSexual => '包含性内容';

  @override
  String get contentWarningDescPorn => '包含露骨色情内容';

  @override
  String get contentWarningDescGraphicMedia => '包含血腥或令人不安的画面';

  @override
  String get contentWarningDescViolence => '包含暴力内容';

  @override
  String get contentWarningDescSelfHarm => '提及自残内容';

  @override
  String get contentWarningDescDrugs => '包含毒品相关内容';

  @override
  String get contentWarningDescAlcohol => '包含酒精相关内容';

  @override
  String get contentWarningDescTobacco => '包含烟草相关内容';

  @override
  String get contentWarningDescGambling => '包含赌博相关内容';

  @override
  String get contentWarningDescProfanity => '包含粗俗语言';

  @override
  String get contentWarningDescFlashingLights => '包含闪烁灯光（光敏性警告）';

  @override
  String get contentWarningDescAiGenerated => '该内容由 AI 生成';

  @override
  String get contentWarningDescSpoiler => '包含剧透';

  @override
  String get contentWarningDescContentWarning => '创作者将其标记为敏感内容';

  @override
  String get contentWarningDescDefault => '创作者标记了该内容';

  @override
  String get contentWarningDetailsTitle => '内容警告';

  @override
  String get contentWarningDetailsSubtitle => '创作者添加了以下标签：';

  @override
  String get contentWarningManageFilters => '管理内容过滤';

  @override
  String get contentWarningViewAnyway => '仍然查看';

  @override
  String get contentWarningReportContentTooltip => '举报内容';

  @override
  String get contentWarningBlockUserTooltip => '屏蔽用户';

  @override
  String get contentWarningBlockedTitle => '内容已屏蔽';

  @override
  String get contentWarningBlockedPolicy => '该内容因违反平台政策已被屏蔽。';

  @override
  String get contentWarningNoticeTitle => '内容提示';

  @override
  String get contentWarningPotentiallyHarmfulTitle => '潜在有害内容';

  @override
  String get contentWarningView => '查看';

  @override
  String get contentWarningReportAction => '举报';

  @override
  String get contentWarningHideAllLikeThis => '隐藏所有类似内容';

  @override
  String get contentWarningNoFilterYet => '此警告还没有已保存的过滤设置。';

  @override
  String get contentWarningHiddenConfirmation => '从现在开始，我们会隐藏这类帖子。';

  @override
  String get communitySuggestTitle => '帮忙分类一下';

  @override
  String get communitySuggestSubtitle => '缺少内容警告？你的建议会公开并签名，且无法撤回。';

  @override
  String get communitySuggestSubmit => '提交建议';

  @override
  String get communitySuggestSuccess => '谢谢，你的建议已发送。';

  @override
  String get communitySuggestFailure => '建议发送失败，请重试。';

  @override
  String get communitySuggestAlready => '你已建议过此项';

  @override
  String get videoErrorNotFound => '找不到视频';

  @override
  String get videoErrorPlayback => '视频播放出错';

  @override
  String get videoErrorAgeRestricted => '年龄限制内容';

  @override
  String get videoErrorUnavailable => '视频不可用';

  @override
  String get videoErrorUnavailableBody => '此视频目前不可用。';

  @override
  String get videoErrorRetry => '重试';

  @override
  String get videoErrorContentRestricted => '内容受限';

  @override
  String get videoErrorContentRestrictedBody => '该视频因违反我们的内容规则已被移除。';

  @override
  String get videoErrorVerifyAgeBody => '验证年龄后即可观看此视频。';

  @override
  String get videoErrorSkip => '跳过';

  @override
  String get videoErrorVerifyAgeButton => '验证年龄';

  @override
  String get videoErrorVerifyAgeFailed => '无法验证你的年龄，请重试。';

  @override
  String get videoErrorPlaybackStartFailed => '无法开始播放此视频，请重试。';

  @override
  String get videoErrorAdultContentLocked => '此视频仅限成人观看。';

  @override
  String get videoErrorVerifyAgeSignerUnreachable => '验证超时。请检查网络连接，或稍后再试。';

  @override
  String get videoErrorAdultContentHiddenTitle => '成人内容已关闭';

  @override
  String get videoErrorAdultContentHiddenBody => '在内容过滤中开启后就能看这个视频了。';

  @override
  String get videoErrorAdultContentHiddenAction => '打开内容过滤';

  @override
  String get videoDetailLoadError => '视频加载失败';

  @override
  String get videoDetailLoadErrorBody => '路上出了点岔子，再试一次吧。';

  @override
  String get videoDetailNotFoundBody => '可能被删了，可能够不到，也可能被你的设置隐藏了。';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => '你的本地数据乱套了';

  @override
  String get databaseCorruptionBody =>
      '关掉 Divine 再重新打开——我们会自动修补。草稿和片段能救多少救多少，其他内容都会重新加载。';

  @override
  String get databaseCorruptionCloseButton => '关闭 Divine';

  @override
  String get videoDetailContextTitle => '分享的视频';

  @override
  String get videoDetailCloseSemanticLabel => '关闭视频播放器';

  @override
  String get videoFollowButtonFollow => '关注';

  @override
  String get audioAttributionOriginalSound => '原声';

  @override
  String get audioAttributionUnavailableSound => '声音不可用';

  @override
  String videoCollaboratorWithOne(String name) {
    return '与 @$name 合作';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return '与 @$name +$count 人合作';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位协作者',
      one: '1 位协作者',
    );
    return '$_temp0。点按查看主页。';
  }

  @override
  String get videoCollaboratorPendingDecoration => '待确认';

  @override
  String get videoCollaboratorPendingSemanticLabel => '待确认的协作者';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label（$pending 位待确认）';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name。点按查看主页。';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag。点按查看该话题标签下的视频。';
  }

  @override
  String get listAttributionFallback => '列表';

  @override
  String get shareVideoLabel => '分享视频';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return '无法发送给 $recipientName';
  }

  @override
  String get shareFailedToSend => '视频发送失败';

  @override
  String get shareAddedToBookmarks => '已加入收藏';

  @override
  String get shareRemovedFromBookmarks => '已从收藏移除';

  @override
  String get shareFailedToAddBookmark => '加入收藏失败';

  @override
  String get shareFailedToRemoveBookmark => '移除收藏失败';

  @override
  String get shareBookmarkPrivateItemsLocked => '无法解锁你的私密收藏，所以没有任何改动。请稍后再试。';

  @override
  String get shareActionFailed => '操作失败';

  @override
  String get shareWithTitle => '分享给';

  @override
  String get shareFindPeople => '找人';

  @override
  String get shareFindPeopleMultiline => '寻找\n朋友';

  @override
  String get shareDeliveryFailed => '暂时无法发送';

  @override
  String shareDeliveryHeld(String name) {
    return '可联系到$name时将发送';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => '已发送';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '已选择 $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return '发送给$name';
  }

  @override
  String get shareRecipientGestureHint => '轻点即可发送，长按可添加留言。';

  @override
  String get shareMessageHint => '附上一句话（可选）...';

  @override
  String get videoActionUnlike => '取消点赞视频';

  @override
  String get videoActionLike => '点赞视频';

  @override
  String get videoActionAutoLabel => '合集';

  @override
  String get videoActionLikeLabel => '点赞';

  @override
  String get videoActionRepostLabel => 'Revine';

  @override
  String get videoActionShareLabel => '分享';

  @override
  String get videoActionReportLabel => '举报';

  @override
  String get videoActionReport => '举报视频';

  @override
  String get videoActionSave => '保存视频';

  @override
  String get videoActionEdit => '编辑视频';

  @override
  String get videoActionAboutLabel => '关于';

  @override
  String get videoActionEnableAutoAdvance => '开启自动连播';

  @override
  String get videoActionDisableAutoAdvance => '关闭自动连播';

  @override
  String get videoActionRemoveRepost => '取消转发';

  @override
  String get videoActionRepost => '转发视频';

  @override
  String get videoActionViewComments => '查看评论';

  @override
  String get videoActionMoreOptions => '更多选项';

  @override
  String get videoEngagementLikersTitle => '点赞的人';

  @override
  String get videoEngagementRepostersTitle => '转发的人';

  @override
  String get videoEngagementLikersEmpty => '还没有点赞';

  @override
  String get videoEngagementRepostersEmpty => '还没有转发';

  @override
  String get videoEngagementLoadFailed => '列表加载失败';

  @override
  String get videoEngagementListIncomplete => '未能加载全部';

  @override
  String get videoOverlayOpenMetadataFromTitle => '打开视频详情';

  @override
  String get videoOverlayOpenMetadataFromDescription => '打开视频详情';

  @override
  String get videoOverlayCommentBarHint => '说点什么...';

  @override
  String get videoOverlayCommentBarSemanticLabel => '添加评论';

  @override
  String get videoOverlayCommentBarSendLabel => '发送评论';

  @override
  String get videoOverlayCommentPostedSnackbar => '评论已发布';

  @override
  String get videoOverlayCommentPostFailedSnackbar => '评论发布失败';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '次循环',
      one: '次循环',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => '非 Divine';

  @override
  String get metadataBadgeHumanMade => '人类创作';

  @override
  String get metadataSoundsLabel => '声音';

  @override
  String get metadataLinksLabel => '链接';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return '链接贴纸，打开 $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return '播放列表贴纸，打开 $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return '挑战贴纸，打开 $title';
  }

  @override
  String get videoStickerMentionSemanticLabel => '提及贴纸，打开个人主页';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return '话题标签贴纸，打开 #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel => '声音贴纸，打开声音';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return '地点贴纸，在地图中打开 $place';
  }

  @override
  String get videoStickerCountdownSemanticLabel => '倒计时贴纸，设置提醒';

  @override
  String get videoStickerReplySemanticLabel => '回复贴纸，打开这个视频回复的内容';

  @override
  String get videoStickerCrewSemanticLabel => '伙伴贴纸，显示这个视频里有谁';

  @override
  String get videoStickerCrewSheetTitle => '视频里的人';

  @override
  String get videoStickerCrewSheetEmpty => '这里没有可显示的人。';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet => '提醒已设置，到时间我们会通知你。';

  @override
  String get videoStickerCountdownReminderRemoved => '提醒已移除。';

  @override
  String get videoStickerCountdownOver => '这个倒计时已经结束了。';

  @override
  String get videoStickerCountdownNotificationsOff => '打开 Divine 的通知才能收到提醒。';

  @override
  String get videoStickerCountdownReminderBody => '时间到！你保存的倒计时刚刚结束。';

  @override
  String get videoStickerRsvpButton => '我要去';

  @override
  String get videoStickerRsvpGoingButton => '你会去';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人要去',
      one: '$count 人要去',
      zero: '还没有人报名',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count 人要去';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return '我要去：$title';
  }

  @override
  String get videoStickerRsvpSignIn => '登录后才能报名。';

  @override
  String get videoStickerRsvpUnavailable => '你的账号无法参加活动。';

  @override
  String get videoStickerRsvpFailed => '没有发送成功，请重试。';

  @override
  String get videoStickerRsvpJoined => '报名成功！开始时会提醒你。';

  @override
  String get videoStickerRsvpReminderBody => '现在开始了。你已报名。';

  @override
  String get videoStickerQuizRightAnswer => '正确答案';

  @override
  String get videoStickerQuizWrongAnswer => '错误答案';

  @override
  String get videoStickerPollSignInToVote => '登录后才能投票。';

  @override
  String get videoStickerPollNotReady => '仍在连接中，请稍后再试。';

  @override
  String get videoStickerPollVoteFailed => '你的投票没有发送成功，请重试。';

  @override
  String get videoStickerPollVotesArePublic => '投票是公开的，任何人都能看到你的选择。';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 票',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => '点按回答';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return '回答：$question';
  }

  @override
  String get videoStickerAddYoursButton => '轮到你了';

  @override
  String get videoStickerAddYoursWatchSeries => '观看系列';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return '观看系列：$prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return '第 $episode 集 / 共 $total 集';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return '系列 $seriesName，第 $episode 集 / 共 $total 集';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return '第 $episode 集';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return '第 $episode 集';
  }

  @override
  String get seriesStripLabel => '剧集';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return '第 $episode 集，已看';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return '第 $episode 集，正在播放';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return '第 $episode 集，还没看';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return '第 $episode 集，新';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return '第 $episode 集，无法播放';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted 集',
      one: '$formatted 集',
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
  String get seriesSheetSeriesPage => '系列页面';

  @override
  String get seriesSheetPlaying => '正在播放';

  @override
  String get seriesSheetNew => '新';

  @override
  String get seriesStripShowAllEpisodes => '显示全部剧集';

  @override
  String seriesStartNudgeMessage(String episode) {
    return '直接从第 $episode 集看？';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return '从第 $first 集开始';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return '第 $episode 集上线时通知我';
  }

  @override
  String get seriesNotifyBellSubscribed => '有新剧集上线时，我们会通知你。';

  @override
  String get seriesShelfTitle => '系列';

  @override
  String get seriesShelfSeeAll => '查看全部';

  @override
  String seriesShelfProgress(String episode, String total) {
    return '已看到第 $episode 集，共 $total 集';
  }

  @override
  String get seriesShelfEmpty => '还没有系列';

  @override
  String get exploreTabSeries => '系列';

  @override
  String get seriesDiscoveryEmptyTitle => '还没有系列';

  @override
  String get seriesDiscoveryEmptyBody => '创作者开始发布剧集后，他们的系列会显示在这里。';

  @override
  String get seriesDiscoveryErrorTitle => '无法加载系列';

  @override
  String get seriesDiscoveryErrorBody => '请检查网络连接后重试。';

  @override
  String get seriesDiscoveryRetry => '再试一次';

  @override
  String get seriesDiscoveryLoadingLabel => '正在加载系列';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return '第 $episode 集，接下来看';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status：$title';
  }

  @override
  String get videoSeriesNotCreated => '无法创建你的系列。请检查网络连接后重试。';

  @override
  String get videoSeriesPartTooShort => '发布前，请确保每集时长至少为半秒。';

  @override
  String get videoSeriesScheduled => '60秒系列会立即发布，因此不能设置发布时间。请将发布时间设为“立即”。';

  @override
  String get videoMetadataSeriesLabel => '系列';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => '选择系列';

  @override
  String get videoMetadataSeriesNone => '无';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · 作为第 $episode 集发布';
  }

  @override
  String get videoMetadataSeriesUnnamed => '未命名系列';

  @override
  String get videoSeriesPickerTitle => '添加到系列';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 集',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return '此视频将成为第 $episode 集';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return '将是第 $episode 集';
  }

  @override
  String get videoSeriesPickerNoSeries => '不加入系列';

  @override
  String get seriesAddEpisodesAction => '添加剧集';

  @override
  String get seriesAddEpisodesHint => '按你想要的播放顺序点按视频。';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '添加 $count 集',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 集',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '无法添加 $count 个视频。请重试。',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => '没有其他可添加的视频';

  @override
  String get seriesCreateNext => '下一步';

  @override
  String get seriesCreateSkip => '跳过';

  @override
  String get seriesCreateEmptyTitle => '稍后添加剧集？';

  @override
  String get seriesCreateEmptyBody => '空系列不会显示在探索页面或你的公开主页上。任何拥有链接的人都可以打开它们。';

  @override
  String get seriesManageEpisodesTitle => '管理剧集';

  @override
  String get seriesManageEpisodesEmpty => '没有剩余剧集';

  @override
  String get seriesManageEpisodesSuccess => '剧集已更新';

  @override
  String get seriesManageEpisodesFailure => '无法保存你的更改。请重试。';

  @override
  String seriesEpisodePosted(String date) {
    return '发布于 $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return '移除第 $episode 集';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return '移除第 $episode 集？';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody => '保存后，它会从该系列中移除。视频不会被删除。';

  @override
  String get seriesRemoveEpisodeConfirmButton => '移除';

  @override
  String get seriesMoveEpisodesTitle => '移到这个系列？';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个视频是其他系列的剧集，移动后会从那个系列中移除。',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => '移动';

  @override
  String get videoSeriesNewSeries => '新系列';

  @override
  String get videoSeriesNameLabel => '系列名称';

  @override
  String get videoSeriesEpisodeTagsLabel => '每集标签';

  @override
  String get videoSeriesEpisodeTagsHelper => '新的一集会默认带上这些标签。你仍然可以在每次发布时修改。';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人已参与',
      one: '$count 人已参与',
      zero: '来做第一个吧',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count 人已参与';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => '看看谁参与了';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return '轮到你了：$prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条回复',
      one: '$count 条回复',
      zero: '还没有回复',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count 条回复';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '观看 $count 条视频回复',
      one: '观看 $count 条视频回复',
      zero: '视频回复，暂无',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '观看 $count 条视频回复';
  }

  @override
  String get videoStickerQuestionSignIn => '登录后才能回答。';

  @override
  String get videoStickerQuestionUnavailable => '你的账号无法回答问题。';

  @override
  String get videoStickerQuestionAnswerTitle => '回答';

  @override
  String get videoStickerQuestionAnswerFieldLabel => '你的回答';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return '只有 $name 能看到你的回答。对方可能会在视频里分享它，但不会显示你的名字。';
  }

  @override
  String get videoStickerQuestionAnswerSend => '发送';

  @override
  String get videoStickerQuestionAnswerSent => '回答已发送。';

  @override
  String get videoStickerQuestionAnswerTooLong => '回答太长，发不出去。';

  @override
  String get videoStickerQuestionAnswerFailed => '你的回答没有发送成功，请重试。';

  @override
  String get videoStickerAddYoursSignIn => '登录后才能参与。';

  @override
  String get videoStickerRepliesManageTitle => '视频回复';

  @override
  String get videoStickerRepliesEmpty => '还没有视频回复。';

  @override
  String get videoStickerRepliesLoadFailed => '无法加载回复。';

  @override
  String get videoStickerRepliesRetry => '再试一次';

  @override
  String get videoStickerRepliesPin => '置顶';

  @override
  String get videoStickerRepliesUnpin => '取消置顶';

  @override
  String get videoStickerRepliesHide => '隐藏';

  @override
  String get videoStickerRepliesShow => '显示';

  @override
  String get videoStickerRepliesPinned => '已置顶';

  @override
  String get videoStickerRepliesHidden => '已隐藏';

  @override
  String get videoStickerRepliesSaveFailed => '没能保存，再试一次。';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return '观看 $name 的回复';
  }

  @override
  String get videoStickerLinkSheetBody => '此链接会在 Divine 之外打开。继续之前请先核对网址。';

  @override
  String get metadataOriginalSound => '原声';

  @override
  String get metadataVerificationLabel => '验证';

  @override
  String get metadataDeviceAttestation => '设备证明';

  @override
  String get metadataPgpSignature => 'PGP 签名';

  @override
  String get metadataC2paCredentials => 'C2PA 内容凭证';

  @override
  String get metadataProofManifest => '证明清单';

  @override
  String get metadataVerificationInfoTooltip => '这些检查是什么意思？';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section。$question';
  }

  @override
  String get metadataVerificationInfoTitle => '这些检查的含义';

  @override
  String get metadataVerificationInfoIntro => '勾号表示这部分证明已通过检查。';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      '有效的设备证明可以表明这个文件由真正的 Divine 应用处理过。但这并不说明画面是怎么拍摄的。';

  @override
  String get metadataVerificationInfoPgpSignature =>
      '有效的 PGP 签名有助于确认成品视频自签名以来未被修改。';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      '随文件一同携带的行业标准来源记录——所以 Divine 之外的应用也能验证。';

  @override
  String get metadataVerificationInfoProofManifest =>
      '随视频发布的 ProofMode 记录：文件指纹以及附带的各项证明。';

  @override
  String get metadataVerificationInfoFootnote => '没有勾号表示我们无法确认这一部分，并不意味着视频是假的。';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return '了解更多：$url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check：已通过';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check：未确认';
  }

  @override
  String get metadataCreatorLabel => '创作者';

  @override
  String get metadataCollaboratorsLabel => '协作者';

  @override
  String get metadataInspiredByLabel => '灵感来自';

  @override
  String get metadataRepostedByLabel => '转发自';

  @override
  String get metadataInListsLabel => '所在列表';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => '查看全部';

  @override
  String get videoListsTitle => '包含此视频的列表';

  @override
  String get videoListsEmpty => '未找到公开列表';

  @override
  String get videoListsIncomplete => '显示最近更新的列表。';

  @override
  String metadataMoreReposters(int count) {
    return '还有 $count 人';
  }

  @override
  String metadataLoopsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '次循环',
      one: '次循环',
    );
    return '$_temp0';
  }

  @override
  String get metadataLikesLabel => '点赞';

  @override
  String get metadataCommentsLabel => '评论';

  @override
  String get metadataRepostsLabel => '转发';

  @override
  String get metadataVineStatsLabel => 'Vine 上';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops 次循环 · $likes 次点赞 · $comments 条评论 · $reposts 次转发';
  }

  @override
  String get metadataDivineStatsLabel => 'Divine 上';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views 次观看 · $likes 次点赞 · $comments 条评论 · $reposts 次转发';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes 次点赞 · $comments 条评论 · $reposts 次转发';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return '发布于 $date';
  }

  @override
  String get devOptionsTitle => '开发者选项';

  @override
  String get devOptionsDisableDeveloperMode => '关闭开发者模式';

  @override
  String get devOptionsDisableDeveloperModeSubtitle => '在设置中隐藏开发者选项';

  @override
  String get devOptionsDisableDeveloperModeToast => '开发者模式已关闭';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird 补丁';

  @override
  String get devOptionsShorebirdPatchLabel => '当前补丁';

  @override
  String get devOptionsShorebirdNoPatch => '未安装补丁';

  @override
  String get devOptionsShorebirdUnavailable => '此构建版本不可用';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      '补丁仅适用于通过 shorebird release 创建的构建版本。';

  @override
  String get devOptionsShorebirdLoading => '正在读取补丁状态…';

  @override
  String get devOptionsShorebirdNotChecked => '尚未检查预发布通道。';

  @override
  String get devOptionsShorebirdCheck => '检查预发布通道';

  @override
  String get devOptionsShorebirdApply => '应用预发布补丁';

  @override
  String get devOptionsShorebirdUseStable => '恢复稳定版更新';

  @override
  String get devOptionsShorebirdChecking => '正在检查预发布通道…';

  @override
  String get devOptionsShorebirdUpdateAvailable => '有预发布补丁可供应用。';

  @override
  String get devOptionsShorebirdUpToDate => '此版本没有预发布补丁。';

  @override
  String get devOptionsShorebirdRestartRequired => '已下载。请重启应用以加载补丁。';

  @override
  String get devOptionsShorebirdRollbackRequired => '回滚已准备就绪。请重启以返回基础版本。';

  @override
  String get devOptionsShorebirdApplying => '正在下载并安装…';

  @override
  String get devOptionsShorebirdApplied => '已安装。请重启应用以加载补丁。';

  @override
  String get devOptionsShorebirdUnchanged => '未安装任何内容。请检查预发布通道后重试。';

  @override
  String get devOptionsShorebirdSelectingStableTrack => '正在选择稳定版通道…';

  @override
  String get devOptionsShorebirdStableRestored => '已选择稳定版通道。请重启应用以检查稳定版补丁。';

  @override
  String get devOptionsShorebirdFailure => '操作失败。请查看日志了解详情。';

  @override
  String get devOptionsPageLoadTimes => '页面加载时间';

  @override
  String get devOptionsNoPageLoads => '还没有记录到页面加载。\n在应用里逛逛，就能看到计时数据。';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return '可见：${visibleMs}ms  |  数据：${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => '最慢的页面';

  @override
  String get devOptionsVideoPlaybackFormat => '视频播放格式';

  @override
  String get devOptionsSwitchEnvironmentTitle => '切换环境？';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return '切换到 $envName？\n\n这会清除已缓存的视频数据，并重新连接到新的中继。';
  }

  @override
  String get devOptionsCancel => '取消';

  @override
  String get devOptionsSwitch => '切换';

  @override
  String devOptionsSwitchedTo(String envName) {
    return '已切换到 $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return '已切换到 $formatName——缓存已清除';
  }

  @override
  String get featureFlagTitle => '功能开关';

  @override
  String get featureFlagResetAllTooltip => '将所有开关重置为默认值';

  @override
  String get featureFlagError => '错误';

  @override
  String get relaySettingsTitle => '中继';

  @override
  String get relaySettingsInfoTitle => 'Divine 是开放系统——连接由你掌控';

  @override
  String get relaySettingsInfoDescription =>
      '这些中继在去中心化的 Nostr 网络上分发你的内容。你可以随意添加或移除中继。';

  @override
  String get relaySettingsLearnMoreNostr => '了解 Nostr 的更多信息 →';

  @override
  String get relaySettingsFindPublicRelays => '在 nostr.co.uk 上寻找公共中继 →';

  @override
  String get relaySettingsAppNotFunctional => '应用无法运行';

  @override
  String get relaySettingsRequiresRelay => 'Divine 至少需要一个中继才能加载视频、发布内容和同步数据。';

  @override
  String get relaySettingsRestoreDefaultRelay => '恢复默认中继';

  @override
  String get relaySettingsAddCustomRelay => '添加自定义中继';

  @override
  String get relaySettingsAddRelay => '添加中继';

  @override
  String get relaySettingsRetry => '重试';

  @override
  String get relaySettingsNoStats => '暂无统计数据';

  @override
  String get relaySettingsConnection => '连接';

  @override
  String get relaySettingsConnected => '已连接';

  @override
  String get relaySettingsDisconnected => '已断开';

  @override
  String get relaySettingsSessionDuration => '会话时长';

  @override
  String get relaySettingsLastConnected => '上次连接';

  @override
  String get relaySettingsDisconnectedLabel => '已断开';

  @override
  String get relaySettingsReason => '原因';

  @override
  String get relaySettingsActiveSubscriptions => '活跃订阅';

  @override
  String get relaySettingsTotalSubscriptions => '订阅总数';

  @override
  String get relaySettingsEventsReceived => '已接收事件';

  @override
  String get relaySettingsEventsSent => '已发送事件';

  @override
  String get relaySettingsRequestsThisSession => '本次会话请求数';

  @override
  String get relaySettingsFailedRequests => '失败请求';

  @override
  String get relaySettingsLoadingRelayInfo => '正在加载中继信息...';

  @override
  String get relaySettingsAboutRelay => '关于中继';

  @override
  String get relaySettingsSupportedNips => '支持的 NIP';

  @override
  String get relaySettingsSoftware => '软件';

  @override
  String get relaySettingsViewWebsite => '查看网站';

  @override
  String get relaySettingsRemoveRelayTitle => '移除中继？';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return '确定要移除此中继吗？\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => '移除 Divine 中继？';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return '移除 Divine 的中继会让应用体验变差。视频、发布和同步可能变得不太可靠。建议只有熟悉 Nostr 的用户才这么做。\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => '移除中继';

  @override
  String get relaySettingsCancel => '取消';

  @override
  String get relaySettingsRemove => '移除';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return '已移除中继：$relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => '移除中继失败';

  @override
  String get relaySettingsForcingReconnection => '正在强制重新连接中继...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return '已连接 $count 个中继！';
  }

  @override
  String get relaySettingsFailedToConnectCheck => '连接中继失败。请检查网络连接。';

  @override
  String get relaySettingsStillConnecting => '仍在连接中继。请稍候。';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      '已保存在此设备上。发布恢复正常后，我们会将它同步到你的账号。';

  @override
  String get relaySettingsAddRelayTitle => '添加中继';

  @override
  String get relaySettingsAddRelayPrompt => '输入要添加的中继 WebSocket URL：';

  @override
  String get relaySettingsBrowsePublicRelays => '在 nostr.co.uk 浏览公共中继';

  @override
  String get relaySettingsAdd => '添加';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return '已添加中继：$relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay => '添加中继失败。请检查 URL 后重试。';

  @override
  String get relaySettingsInvalidUrl => '中继 URL 必须以 wss:// 或 ws:// 开头';

  @override
  String get relaySettingsInsecureUrl =>
      '中继 URL 必须使用 wss://（仅 localhost 允许 ws://）';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return '已恢复默认中继：$defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault => '恢复默认中继失败。请检查网络连接。';

  @override
  String get relaySettingsCouldNotOpenBrowser => '无法打开浏览器';

  @override
  String get relaySettingsFailedToOpenLink => '打开链接失败';

  @override
  String get relaySettingsExternalRelay => '外部中继';

  @override
  String get relaySettingsNotConnected => '未连接';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return '已在 $duration 前断开';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count 个订阅';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count 个事件';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration 前';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine 使用 Nostr 协议进行去中心化发布。你的内容存放在你自己选择的中继上，你的密钥就是你的身份。';

  @override
  String get nostrSettingsSectionNetwork => '网络';

  @override
  String get nostrSettingsSectionAccount => '账号';

  @override
  String get nostrSettingsSectionDangerZone => '危险区';

  @override
  String get nostrSettingsRelays => '中继';

  @override
  String get nostrSettingsRelaysSubtitle => '管理 Nostr 中继连接';

  @override
  String get nostrSettingsRelayDiagnostics => '中继诊断';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle => '排查中继连接和网络问题';

  @override
  String get nostrSettingsMediaServers => '媒体服务器';

  @override
  String get nostrSettingsMediaServersSubtitle => '配置 Blossom 上传服务器';

  @override
  String get settingsDeveloperOptions => '开发者选项';

  @override
  String get settingsDeveloperOptionsSubtitle => '环境切换和调试设置';

  @override
  String get nostrSettingsKeyManagement => '密钥管理';

  @override
  String get nostrSettingsKeyManagementSubtitle => '导出、备份和恢复你的 Nostr 密钥';

  @override
  String get nostrSettingsClientAttribution => '客户端署名';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      '在你发布的事件上附带 Divine 客户端标记，方便其他 Nostr 应用正确识别来源。没有它，你提交的举报在我们审核时的权重会更低。不带它保存的列表不会出现在探索中。';

  @override
  String get nostrSettingsMoveAccount => '迁移你的账号';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      '下载你的归档，并将帖子和视频迁移到另一个中继或媒体服务器。';

  @override
  String get nostrSettingsRemoveKeys => '从此设备移除此账号';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      '从此设备移除此账号的本地登录。此账号的本地草稿和片段仍会保留。';

  @override
  String get nostrSettingsCouldNotRemoveKeys => '无法从此设备移除此账号，请重试。';

  @override
  String get nostrSettingsDeleteAccount => '删除账号和数据';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      '为你的内容发送删除请求，并在此设备上退出登录。中继、客户端、搜索索引和其他已登录设备可能仍会保留副本。';

  @override
  String get relayDiagnosticTitle => '中继诊断';

  @override
  String get relayDiagnosticRefreshTooltip => '刷新诊断';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return '上次刷新：$time';
  }

  @override
  String get relayDiagnosticRelayStatus => '中继状态';

  @override
  String get relayDiagnosticInitialized => '已初始化';

  @override
  String get relayDiagnosticReady => '就绪';

  @override
  String get relayDiagnosticNotInitialized => '未初始化';

  @override
  String get relayDiagnosticDatabaseEvents => '数据库事件';

  @override
  String get relayDiagnosticActiveSubscriptions => '活跃订阅';

  @override
  String get relayDiagnosticExternalRelays => '外部中继';

  @override
  String get relayDiagnosticConfigured => '已配置';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count 个中继';
  }

  @override
  String get relayDiagnosticConnectedLabel => '已连接';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => '视频事件';

  @override
  String get relayDiagnosticHomeFeed => '首页信息流';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count 个视频';
  }

  @override
  String get relayDiagnosticDiscovery => '发现';

  @override
  String get relayDiagnosticLoading => '加载中';

  @override
  String get relayDiagnosticYes => '是';

  @override
  String get relayDiagnosticNo => '否';

  @override
  String get relayDiagnosticTestDirectQuery => '测试直接查询';

  @override
  String get relayDiagnosticNetworkConnectivity => '网络连接';

  @override
  String get relayDiagnosticRunNetworkTest => '运行网络测试';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom 服务器';

  @override
  String get relayDiagnosticTestAllEndpoints => '测试所有端点';

  @override
  String get relayDiagnosticStatus => '状态';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => '错误';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => '基础 URL';

  @override
  String get relayDiagnosticSummary => '摘要';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount 正常（平均 ${avgMs}ms）';
  }

  @override
  String get relayDiagnosticRetestAll => '全部重测';

  @override
  String get relayDiagnosticRetrying => '重试中...';

  @override
  String get relayDiagnosticRetryConnection => '重试连接';

  @override
  String get relayDiagnosticTroubleshooting => '故障排查';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• 绿色状态 = 已连接且正常\n• 红色状态 = 连接失败\n• 如果网络测试失败，请检查网络连接\n• 如果中继已配置但未连接，点“重试连接”\n• 截图此页面以便调试';

  @override
  String get relayDiagnosticAllEndpointsHealthy => '所有 REST 端点都健康！';

  @override
  String get relayDiagnosticSomeEndpointsFailed => '部分 REST 端点失败——详见上文';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return '在数据库中找到 $count 个视频事件';
  }

  @override
  String get relayDiagnosticQueryFailed => '查询失败，请重试。';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return '已连接 $count 个中继！';
  }

  @override
  String get relayDiagnosticFailedToConnect => '无法连接到任何中继';

  @override
  String get relayDiagnosticConnectionRetryFailed => '连接重试失败，请重试。';

  @override
  String get relayDiagnosticConnectedAuthenticated => '已连接并完成认证';

  @override
  String get relayDiagnosticConnectedOnly => '已连接';

  @override
  String get relayDiagnosticNotConnected => '未连接';

  @override
  String get relayDiagnosticNoRelaysConfigured => '未配置中继';

  @override
  String get relayDiagnosticFailed => '失败';

  @override
  String get notificationSettingsTitle => '通知';

  @override
  String get notificationSettingsResetTooltip => '重置为默认';

  @override
  String get notificationSettingsDelivery => '推送方式';

  @override
  String get notificationSettingsDeliveryInstant => '即时';

  @override
  String get notificationSettingsDeliveryInstantSubtitle => '每条通知都在发生的那一刻送达';

  @override
  String get notificationSettingsDeliverySummarized => '汇总';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      '减少打扰：合并点赞和转发，夜间保持安静';

  @override
  String get notificationSettingsTypes => '通知类型';

  @override
  String get notificationSettingsLikes => '点赞';

  @override
  String get notificationSettingsLikesSubtitle => '当有人点赞你的视频时';

  @override
  String get notificationSettingsComments => '评论';

  @override
  String get notificationSettingsCommentsSubtitle => '当有人评论你的视频时';

  @override
  String get notificationSettingsFollows => '关注';

  @override
  String get notificationSettingsFollowsSubtitle => '当有人关注你时';

  @override
  String get notificationSettingsMentions => '提及';

  @override
  String get notificationSettingsMentionsSubtitle => '当有人提到你时';

  @override
  String get notificationSettingsReposts => '转发';

  @override
  String get notificationSettingsRepostsSubtitle => '当有人转发你的视频时';

  @override
  String get notificationSettingsNewPosts => '新视频';

  @override
  String get notificationSettingsNewPostsSubtitle => '当你关注的人发布内容时';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle => '在锁定屏幕上显示新帖子的动态';

  @override
  String get notificationSettingsLiveActivitySubtitle => '帖子第一个小时的观看、点赞和评论';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Divine 的实时活动在 iPhone 设置中已关闭';

  @override
  String get notificationSettingsActions => '操作';

  @override
  String get notificationSettingsMarkAllAsRead => '全部标为已读';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle => '将所有通知标记为已读';

  @override
  String get notificationSettingsAllMarkedAsRead => '所有通知已标为已读';

  @override
  String get notificationSettingsMarkAllAsReadFailed => '全部标为已读失败';

  @override
  String get notificationSettingsResetToDefaults => '设置已重置为默认值';

  @override
  String get notificationSettingsAbout => '关于通知';

  @override
  String get notificationSettingsAboutDescription =>
      '通知由 Nostr 协议驱动。实时更新取决于你与 Nostr 中继的连接，部分通知可能会有延迟。';

  @override
  String get safetySettingsShowDivineHostedOnly => '只显示 Divine 托管的视频';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle => '隐藏来自其他媒体托管的视频';

  @override
  String get safetySettingsModeration => '内容管理';

  @override
  String get safetySettingsBlockedUsers => '已屏蔽用户';

  @override
  String get safetySettingsAgeVerification => '年龄验证';

  @override
  String get safetySettingsAgeConfirmation => '我确认我已年满 18 岁';

  @override
  String get safetySettingsAgeRequired => '查看成人内容前必须完成验证';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      '解锁酒精、烟草、毒品、粗口和赌博内容的筛选项。NSFW 内容设置可在 divine.video 上管理。';

  @override
  String get safetySettingsAgeLockedForMinor => '你的账号已锁定此项';

  @override
  String get safetySettingsAgeAccountNotConfirmed => '你的账号还没有确认，所以这项设置暂时搁置。';

  @override
  String get safetySettingsAgeCheckTryAgain => '再试一次';

  @override
  String get safetySettingsAgeCheckInProgress => '正在检查...';

  @override
  String get safetySettingsAgeCheckFailed => '现在无法检查你的账号，请稍后再试。';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle => '官方内容管理服务（默认开启）';

  @override
  String get safetySettingsPeopleIFollow => '我关注的人';

  @override
  String get safetySettingsPeopleIFollowSubtitle => '订阅你关注的人给出的标签';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => '添加自定义标记服务';

  @override
  String get safetySettingsAddCustomLabelerHint => '输入 npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => '添加自定义标记服务';

  @override
  String get safetySettingsRemoveLabeler => '移除标记服务';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => '输入 npub 地址';

  @override
  String get safetySettingsNoBlockedUsers => '没有已屏蔽的用户';

  @override
  String get safetySettingsUnblock => '取消屏蔽';

  @override
  String get safetySettingsUserUnblocked => '已取消屏蔽';

  @override
  String get safetySettingsCancel => '取消';

  @override
  String get safetySettingsAdd => '添加';

  @override
  String get analyticsTitle => '创作者数据';

  @override
  String get analyticsDiagnosticsTooltip => '诊断';

  @override
  String get analyticsDiagnosticsSemanticLabel => '切换诊断显示';

  @override
  String get analyticsRetry => '重试';

  @override
  String get analyticsUnableToLoad => '无法加载数据。';

  @override
  String get analyticsServerUnavailable => '创作者数据的服务器出了点问题。请稍后重试。';

  @override
  String get analyticsConnectionIssue => '创作者数据无法连接。检查你的网络连接后重试。';

  @override
  String get analyticsSignInRequired => '登录后即可查看创作者数据。';

  @override
  String get analyticsViewDataUnavailable =>
      '这些帖子的观看数据暂时无法从中继获取。点赞/评论/转发数据仍然准确。';

  @override
  String get analyticsViewDataTitle => '观看数据';

  @override
  String get analyticsOlderVideosMissing => '这里只统计了你最新的视频，较早的视频没有加载出来。';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return '更新于 $time • 分数使用点赞、评论、转发以及 Funnelcake 提供的观看/循环数据（如有）。';
  }

  @override
  String get analyticsVideos => '视频';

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
  String get analyticsViews => '观看';

  @override
  String get analyticsUniqueViewers => '独立观众';

  @override
  String get analyticsInteractions => '互动';

  @override
  String get analyticsEngagement => '互动';

  @override
  String get analyticsFollowers => '粉丝';

  @override
  String get analyticsAvgPerPost => '平均每帖';

  @override
  String get analyticsInteractionMix => '互动构成';

  @override
  String get analyticsLikes => '点赞';

  @override
  String get analyticsComments => '评论';

  @override
  String get analyticsReposts => '转发';

  @override
  String get analyticsPerformanceHighlights => '表现亮点';

  @override
  String get analyticsMostViewed => '观看最多';

  @override
  String get analyticsMostDiscussed => '讨论最多';

  @override
  String get analyticsMostReposted => '转发最多';

  @override
  String get analyticsNoVideosYet => '还没有视频';

  @override
  String get analyticsViewDataUnavailableShort => '观看数据不可用';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count 次观看';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count 条评论';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count 次转发';
  }

  @override
  String get analyticsTopContent => '热门内容';

  @override
  String get analyticsPublishPrompt => '发布几条视频后就能看到排名。';

  @override
  String get analyticsYourSounds => '你的声音';

  @override
  String get analyticsYourSoundsExplainer => '使用你每个声音的视频数，累计至今。使用最多的排在前面。';

  @override
  String get analyticsYourSoundsEmpty => '还没有声音。上传一个，或允许他人复用你的音频，看看它能传多远。';

  @override
  String get analyticsEngagementRateExplainer => '右侧百分比 = 互动率（互动数除以观看数）。';

  @override
  String get analyticsEngagementRateNoViews => '互动率需要观看数据；在拿到观看数据前会显示为 N/A。';

  @override
  String get analyticsEngagementLabel => '互动';

  @override
  String get analyticsViewsUnavailable => '观看数据不可用';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count 次互动';
  }

  @override
  String get analyticsPostAnalytics => '帖子数据';

  @override
  String get analyticsOpenPost => '打开帖子';

  @override
  String get analyticsStatsOnTheirWay => '数据马上就来';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '还没有观看 · 已发布 $minutes 分钟',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => '找不到这条帖子的数据';

  @override
  String get analyticsViewPost => '查看帖子';

  @override
  String get analyticsStopLiveActivity => '停止锁定屏幕上的动态';

  @override
  String get analyticsRecentDailyInteractions => '近期每日互动';

  @override
  String get analyticsNoActivityYet => '该时间段内还没有活动。';

  @override
  String get analyticsDailyInteractionsExplainer =>
      '互动 = 按发布日期统计的点赞 + 评论 + 转发。';

  @override
  String get analyticsDailyBarExplainer => '条形长度相对于该时间段内你最高的一天。';

  @override
  String get analyticsAudienceSnapshot => '受众概览';

  @override
  String analyticsFollowersCount(String count) {
    return '粉丝：$count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return '关注：$count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      '等 Funnelcake 增加受众分析端点后，这里会显示受众来源/地区/时间分布。';

  @override
  String get analyticsSocialCountsInfoLabel => '关于你的粉丝数量';

  @override
  String get analyticsSocialCountsInfoTitle => '关于你的粉丝数量';

  @override
  String get analyticsFollowerCountsBody => '你的粉丝数量显示在 Divine 上关注你的人数。';

  @override
  String get analyticsSocialCountsLearnMore => '了解更多';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return '了解更多：$url';
  }

  @override
  String get analyticsRetention => '留存';

  @override
  String get analyticsRetentionWithViews =>
      '等 Funnelcake 提供按秒/按分段的留存数据后，这里会显示留存曲线和观看时长分布。';

  @override
  String get analyticsRetentionWithoutViews =>
      '在 Funnelcake 返回观看+观看时长数据前，留存数据不可用。';

  @override
  String get analyticsDiagnostics => '诊断';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return '视频总数：$count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return '有观看数据：$count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return '缺观看数据：$count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return '已补全（批量）：$count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return '已补全（/views）：$count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return '来源：$sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return '出错的数据源：$sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => '使用示例数据';

  @override
  String get analyticsNa => '不适用';

  @override
  String get authCreateNewAccount => '创建新的 Divine 账号';

  @override
  String get authCreateNewAccountShort => '创建新账号';

  @override
  String get authSignInDifferentAccount => '使用已有账号登录';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      '此密钥已关联到一个 Divine 账号。使用你的邮箱登录以恢复账号。';

  @override
  String get authUseAnotherAccount => '使用其他账号';

  @override
  String authContinueAs(String displayName) {
    return '以 $displayName 的身份继续';
  }

  @override
  String get authRecoveryDraftsOwner => '你的草稿和片段都保存在此账号下';

  @override
  String get authRecoveryOtherAccountWarning => '在这里登录会隐藏那些草稿和片段';

  @override
  String get authWatchClassicsAsGuest => '以访客身份观看经典视频';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => '服务条款';

  @override
  String get authPrivacyPolicy => '隐私政策';

  @override
  String get authTermsAnd => '，以及';

  @override
  String get authSafetyStandards => '安全准则';

  @override
  String get authAmberNotInstalled => '未安装 Amber 应用';

  @override
  String get authAmberConnectionFailed => '连接 Amber 失败';

  @override
  String get authPasswordResetSent => '如果该邮箱已注册账号，密码重置链接已发送。';

  @override
  String get authSignInTitle => '登录';

  @override
  String get authEmailLabel => '邮箱';

  @override
  String get authPasswordLabel => '密码';

  @override
  String get authConfirmPasswordLabel => '确认密码';

  @override
  String get authEmailRequired => '请输入邮箱';

  @override
  String get authEmailInvalid => '请输入有效的邮箱地址';

  @override
  String get authPasswordRequired => '请输入密码';

  @override
  String get authConfirmPasswordRequired => '请确认你的密码';

  @override
  String get authPasswordsDoNotMatch => '两次输入的密码不一致';

  @override
  String get authForgotPassword => '忘记密码？';

  @override
  String get authImportNostrKey => '导入 Nostr 密钥';

  @override
  String get authConnectSignerApp => '连接签名应用';

  @override
  String get authSignInWithAmber => '使用 Amber 登录';

  @override
  String get authSignInWithBrowserExtension => '使用浏览器扩展登录';

  @override
  String get authNip07ConnectionFailed => '无法连接你的浏览器扩展。';

  @override
  String get authNip07ExtensionNotFound =>
      '未找到浏览器扩展。请安装 Alby、nos2x 或其他兼容 NIP-07 的扩展。';

  @override
  String get authSignInOptionsTitle => '登录选项';

  @override
  String get authInfoEmailPasswordTitle => '邮箱和密码';

  @override
  String get authInfoEmailPasswordDescription =>
      '使用你的 Divine 账号登录。如果你注册时用了邮箱和密码，在这里输入。';

  @override
  String get authInfoImportNostrKeyDescription =>
      '已经有 Nostr 身份了？从其他客户端导入你的 nsec 私钥。';

  @override
  String get authInfoSignerAppTitle => '签名应用';

  @override
  String get authInfoSignerAppDescription =>
      '通过 nsecBunker 等兼容 NIP-46 的远程签名器连接，密钥更安全。';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      '使用 Android 上的 Amber 签名应用安全管理你的 Nostr 密钥。';

  @override
  String get authInfoBrowserExtensionTitle => '浏览器扩展';

  @override
  String get authInfoBrowserExtensionDescription =>
      '通过 Alby 或 nos2x 等 NIP-07 浏览器扩展登录。密钥留在扩展里——Divine 永远看不到。';

  @override
  String get authSignInErrorInvalidCredentials => '邮箱或密码不对，再试一次。';

  @override
  String get authSignInErrorEmailNotVerified => '登录前请先验证邮箱——去收件箱找验证链接。';

  @override
  String get authSignInErrorInvalidEmail => '这看起来不是一个有效的邮箱地址。';

  @override
  String get authSignInErrorNetwork => '连不上服务器。请检查网络连接后重试。';

  @override
  String get authSignInErrorGeneric => '出了点问题，请重试。';

  @override
  String get authContinueWithApple => '通过 Apple 继续';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => '通过 Google 或 Apple 继续';

  @override
  String get authContinueWithGoogle => '通过 Google 继续';

  @override
  String get authContinueWithNostr => '通过 Nostr 继续';

  @override
  String get authSocialSignInUnavailable => '此设备不支持这种登录方式。';

  @override
  String get authSocialMailboxCodeTitle => '查看你的邮箱';

  @override
  String get authSocialMailboxCodeBody =>
      '我们刚给你发了一个验证码，用来确认这个邮箱属于你。输入验证码即可完成登录。验证码 5 分钟内有效。';

  @override
  String get authSocialMailboxCodeLabel => '验证码';

  @override
  String get authSocialMailboxCodeSubmit => '继续';

  @override
  String get authSocialMailboxCodeInvalid => '验证码不正确或已过期。请检查一下，或者返回重新开始。';

  @override
  String get authSocialSignInAccountLinkRequired =>
      '这个邮箱已经有 Divine 账号了。请用邮箱和密码登录。';

  @override
  String get authSocialSignInEmailMissing => '创建账号需要你的邮箱。登录时请共享邮箱，或改用邮箱和密码。';

  @override
  String get authSocialSignInEmailNotVerified =>
      '这个邮箱还没有验证。请先在 Google 或 Apple 完成验证，再试一次。';

  @override
  String get authSignInOptionsHintPrefix => '不记得上次是怎么登录的？';

  @override
  String get authSignInOptionsHintCta => '查看所有登录方式';

  @override
  String get authCreateAccountTitle => '创建账号';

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
  String get authContinueWithEmail => '使用邮箱继续';

  @override
  String get authSkipConfirmTitle => '账号无备份';

  @override
  String get authSkipConfirmRecommendEmail =>
      '如果丢失此设备或清除应用或浏览器数据，你可能会永久失去此账号的访问权限。';

  @override
  String get authRecoveryReminder => '你可以趁还能使用此设备时，在设置中添加邮箱和密码。';

  @override
  String get authAddEmailPassword => '添加邮箱和密码';

  @override
  String get authUseThisDeviceOnly => '仅此设备使用';

  @override
  String get authCompleteRegistration => '完成注册';

  @override
  String get authVerifying => '验证中...';

  @override
  String get authVerificationLinkSent => '我们已将验证链接发送至：';

  @override
  String get authClickVerificationLink => '请点击邮箱中的链接\n以完成注册。';

  @override
  String get authPleaseWaitVerifying => '请稍候，我们正在验证你的邮箱...';

  @override
  String get authWaitingForVerification => '等待验证';

  @override
  String get authOpenEmailApp => '打开邮箱应用';

  @override
  String get authVerificationPinPrompt => '或输入邮件中的 6 位验证码';

  @override
  String get authVerificationPinFieldLabel => '6 位验证码';

  @override
  String get authVerificationPinSubmit => '验证';

  @override
  String get authVerificationResendPrompt => '没收到？';

  @override
  String get authVerificationResend => '重新发送';

  @override
  String authVerificationResendCooldown(String time) {
    return '$time 后可重发';
  }

  @override
  String get authVerificationResendFailed => '邮件重发失败，请重试。';

  @override
  String get authVerificationResendExpired => '该注册已过期。请重新开始以获取新验证码。';

  @override
  String get authVerificationResendUnavailable =>
      '目前无法重新发送。请使用我们已发送到你邮箱的 6 位验证码。';

  @override
  String get authVerificationPollingStopped => '我们已停止为你检查。请输入邮件中的 6 位验证码完成登录。';

  @override
  String get authWelcomeToDivine => '欢迎来到 Divine！';

  @override
  String get authEmailVerified => '你的邮箱已通过验证。';

  @override
  String get authSigningYouIn => '正在为你登录';

  @override
  String get authErrorTitle => '哎呀。';

  @override
  String get authVerificationFailed => '邮箱验证失败。\n请重试。';

  @override
  String get authStartOver => '重新开始';

  @override
  String get authEmailVerifiedLogin => '邮箱已验证！请登录继续。';

  @override
  String get authVerificationLinkExpired => '该验证链接已失效。';

  @override
  String get authVerificationConnectionError => '无法验证邮箱。请检查网络连接后重试。';

  @override
  String get authTryAgain => '再试一次';

  @override
  String get authContactSupport => '联系客服';

  @override
  String authCouldNotOpenEmail(String email) {
    return '无法打开 $email';
  }

  @override
  String get authGeneratingConnection => '正在生成连接...';

  @override
  String get authConnectedAuthenticating => '已连接！正在认证...';

  @override
  String get authConnectionTimedOut => '连接超时';

  @override
  String get authApproveConnection => '请确保已在你的签名应用中批准该连接。';

  @override
  String get authConnectionCancelled => '连接已取消';

  @override
  String get authConnectionCancelledMessage => '连接已被取消。';

  @override
  String get authConnectionFailed => '连接失败';

  @override
  String get authUnknownError => '发生未知错误。';

  @override
  String get authNostrConnectStartFailed => '连不上签名器。请检查网络连接后重试。';

  @override
  String get authNostrConnectInvalidSession => '该连接链接已失效，请重新生成一个。';

  @override
  String get authNostrConnectSetupFailed => '就差一点——登录没能完成，请重试。';

  @override
  String get authUrlCopied => 'URL 已复制到剪贴板';

  @override
  String get authConnectToDivine => '连接到 Divine';

  @override
  String get authPasteBunkerUrl => '粘贴 bunker:// URL';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl => '无效的 bunker URL，应以 bunker:// 开头';

  @override
  String get authScanSignerApp => '用你的签名应用\n扫码连接。';

  @override
  String authWaitingForConnection(int seconds) {
    return '等待连接中... $seconds秒';
  }

  @override
  String get authCopyUrl => '复制 URL';

  @override
  String get authShare => '分享';

  @override
  String get authAddBunker => '添加 bunker';

  @override
  String get authCompatibleSignerApps => '兼容的签名应用';

  @override
  String get authFailedToConnect => '连接失败';

  @override
  String get authResetPasswordTitle => '重置密码';

  @override
  String get authResetPasswordSubtitle => '请输入你的新密码，长度至少 8 个字符。';

  @override
  String get authNewPasswordLabel => '新密码';

  @override
  String get authConfirmNewPasswordLabel => '确认新密码';

  @override
  String get authPasswordTooShort => '密码至少 8 个字符';

  @override
  String get authPasswordTooWeak => '这个密码太容易被猜到了。请至少使用 8 个字符，并避免使用常见密码。';

  @override
  String get authPasswordResetSuccess => '密码重置成功，请登录。';

  @override
  String get authPasswordResetFailed => '密码重置失败';

  @override
  String get authUnexpectedError => '发生意外错误，请重试。';

  @override
  String get authUpdatePassword => '更新密码';

  @override
  String get authSecureAccountTitle => '保护账号';

  @override
  String get authUnableToAccessKeys => '无法访问你的密钥，请重试。';

  @override
  String get authRegistrationFailed => '注册失败';

  @override
  String get authRegistrationComplete => '注册完成。请查收你的邮箱。';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => '重置邮件发送失败。';

  @override
  String get authSending => '发送中...';

  @override
  String get authSignInButton => '登录';

  @override
  String get authVerificationErrorTimeout => '验证超时。请重新注册。';

  @override
  String get authVerificationErrorMissingCode => '验证失败——缺少授权码。';

  @override
  String get authVerificationErrorPollFailed => '验证失败，请重试。';

  @override
  String get authVerificationErrorNetworkExchange => '登录过程中网络出错，请重试。';

  @override
  String get authVerificationErrorOAuthExchange => '验证失败。请重新注册。';

  @override
  String get authVerificationErrorSignInFailed => '登录失败。请尝试手动登录。';

  @override
  String get authVerificationEmailAlreadyRegistered => '该邮箱已注册，请直接登录。';

  @override
  String get authVerificationErrorPinInvalid => '验证码不对，请核对后再试。';

  @override
  String get authVerificationErrorPinExpired => '验证码已过期。点重新发送获取新码。';

  @override
  String get authVerificationErrorPinLocked => '尝试次数过多。点重新发送获取新码。';

  @override
  String get authVerificationErrorPinFailed => '无法验证该验证码，请重试。';

  @override
  String get authVerificationErrorPinUnavailable =>
      '暂时无法输入验证码。请点击邮件中的链接，或重新发送获取新码。';

  @override
  String get shareSheetSave => '保存';

  @override
  String get shareSheetRemoveFromSaved => '移除收藏';

  @override
  String get shareSheetSaveToGallery => '保存到相册';

  @override
  String get shareSheetSaveWithWatermark => '保存（带水印）';

  @override
  String get dmVideoUnavailable => '无法打开此视频';

  @override
  String get dmVideoSent => '视频已发送';

  @override
  String get dmVideoSendFailed => '无法发送视频';

  @override
  String get dmVideoSendConnectionLost => '发送时连接中断了，请重试。';

  @override
  String get dmDraftSendConnectionLost => '发送草稿时连接中断了，请重试。';

  @override
  String get dmVideoSendServerError => '我们的服务器出了点问题，请稍后再试。';

  @override
  String get dmDraftSendServerError => '发送草稿时我们的服务器出了点问题，请稍后再试。';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return '这个视频太大，无法发送。请选择小于 $maxMegabytes MB 的视频';
  }

  @override
  String get dmAttachClipFromLibrary => '作品库中的片段';

  @override
  String get dmAttachVideoFromGallery => '相册中的视频';

  @override
  String get dmAttachDraftFromLibrary => '作品库中的草稿';

  @override
  String get dmDraftPickerTitle => '添加草稿';

  @override
  String get dmComposerShowEmoji => '显示表情';

  @override
  String get dmComposerShowKeyboard => '显示键盘';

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
  String get dmAttachRecordVideo => '录制视频';

  @override
  String get dmComposerAttachmentVideo => '视频';

  @override
  String get dmComposerAttachmentDraft => '草稿';

  @override
  String get dmAttachSticker => '添加贴纸';

  @override
  String get dmSticker => '贴纸';

  @override
  String dmStickerLabel(String name) {
    return '贴纸：$name';
  }

  @override
  String get dmShareNoticeTitle => '对方可以使用你发送的内容';

  @override
  String get dmClipBadge => '片段';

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
  String get dmClipChecking => '正在确认这个片段是否用 Divine 拍摄…';

  @override
  String get dmClipNotVerified => '无法确认这是用 Divine 相机拍摄的，所以没有加入你的片段库。';

  @override
  String get dmClipCheckUnavailable => '现在无法检查这个片段，请稍后再试。';

  @override
  String get dmPendingVideoWaiting => '等待中…';

  @override
  String get dmPendingVideoPreparing => '准备中…';

  @override
  String dmPendingVideoUploading(String percent) {
    return '正在上传 $percent';
  }

  @override
  String get dmPendingVideoSending => '发送中…';

  @override
  String get dmPendingVideoRemove => '移除';

  @override
  String dmPendingVideoSemantics(String percent) {
    return '正在发送视频，$percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => '视频发送失败';

  @override
  String get dmClipNotVerifiedWarning =>
      '无法确认这个片段是用 Divine 相机拍摄的，所以对方无法把它加入自己的片段库。';

  @override
  String get dmClipSendAnyway => '仍然发送';

  @override
  String get dmClipNotVerifiedOutcome => '有一个片段无法验证。打开聊天即可仍然发送。';

  @override
  String get dmPendingClipNotVerifiedSemantics => '片段尚未发送';

  @override
  String get dmAttachReuseNotice => '对方可以把你发送的内容加入他们的片段库并发布，同时会注明你。';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '已发送 $sent/$total 个片段。其余的没有发出去。',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => '保存视频';

  @override
  String get shareSheetAddToClips => '加入片段库';

  @override
  String get shareSheetNameClipTitle => '给这个片段起个名';

  @override
  String get shareSheetNameClipSubtitle => '起个你在片段库里一眼能认出的名字。';

  @override
  String get shareSheetClipTitleLabel => '片段标题';

  @override
  String get shareSheetSaveClip => '保存片段';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '已将“$title”存入片段库';
  }

  @override
  String get shareSheetUntitledClip => '未命名片段';

  @override
  String get shareSheetAddToClipsFailed => '无法加入片段库';

  @override
  String get remixBlockedByCreator => '该创作者不允许混剪。';

  @override
  String get remixConsentCheckFailed => '无法确认此视频能否混剪。请重试。';

  @override
  String get remixStartFailed => '无法开始混剪。请重试。';

  @override
  String get remixNoCameraProofTitle => '缺少相机证明';

  @override
  String get remixNoCameraProofBody =>
      '我们没有找到能证明这个视频是用 Divine 相机拍摄的 C2PA 证明。没有这份证明，你无法混剪这个视频，也无法将它加入你的片段库。';

  @override
  String get libraryClipNoCameraProof =>
      '我们没有找到能证明这个片段是用 Divine 相机拍摄的 C2PA 证明。没有这份证明，你无法使用它。片段仍保留在你的片段库里。';

  @override
  String get libraryClipsNoCameraProof =>
      '我们没有找到能证明其中一些片段是用 Divine 相机拍摄的 C2PA 证明，已将它们从你的选择中移除。片段仍保留在你的片段库里。';

  @override
  String get remixSettingSaveFailed => '无法更新你的混剪设置。请重试。';

  @override
  String get remixSettingAllowTitle => '允许他人混剪我的视频';

  @override
  String get remixSettingAllowSubtitle => '其他人可以把你的视频作为片段用在自己的帖子里。';

  @override
  String videoMetadataClipCreditRow(String name) {
    return '使用了 $name 的片段';
  }

  @override
  String get metadataRemixAction => '混剪';

  @override
  String get remixWebAppNudge => '混剪需要在 Divine 应用中进行。';

  @override
  String get remixWebGetTheApp => '获取应用';

  @override
  String get metadataRemixesLabel => '混剪';

  @override
  String get metadataReportRemix => '举报此混剪';

  @override
  String get shareSheetAddToList => '加入列表';

  @override
  String get shareSheetCopy => '复制';

  @override
  String get shareSheetShareVia => '分享方式';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => '事件 JSON';

  @override
  String get shareSheetEventId => '事件 ID';

  @override
  String get shareSheetMoreActions => '更多操作';

  @override
  String get shareSheetCrosspost => '跨平台发布';

  @override
  String get crosspostSheetTitle => '跨平台发布此视频';

  @override
  String get crosspostSheetSubtitle => '发送到你已连接的平台。发布可能需要几分钟。';

  @override
  String get crosspostStarted => '正在后台发布到其他平台。';

  @override
  String get crosspostSubmit => '跨平台发布';

  @override
  String get crosspostStatusQueued => '排队中';

  @override
  String get crosspostStatusUploading => '上传中';

  @override
  String get crosspostStatusProcessing => '处理中';

  @override
  String get crosspostStatusPosted => '已发布';

  @override
  String get crosspostStatusFailed => '失败';

  @override
  String get crosspostStatusSkipped => '已跳过';

  @override
  String get crosspostStatusNeedsReauth => '需要重新连接';

  @override
  String get crosspostViewPost => '查看帖子';

  @override
  String crosspostReconnectPrompt(String platform) {
    return '在跨平台发布设置中重新连接 $platform，才能继续发布。';
  }

  @override
  String get crosspostReconnect => '重新连接';

  @override
  String get crosspostErrorNotOwner => '只有自己的视频才能跨平台发布。';

  @override
  String get crosspostErrorNotEligible => '此视频不符合跨平台发布条件。';

  @override
  String get crosspostErrorNotConnected => '该平台尚未连接。';

  @override
  String get crosspostErrorUnauthorized => '请重新连接你的账号，然后再试。';

  @override
  String get crosspostErrorNetwork => '连不上跨平台发布服务，请稍后再试。';

  @override
  String get crosspostFailedGeneric => '跨平台发布失败。';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform：$reason';
  }

  @override
  String get crosspostStillWorking => '仍在处理中。你可以关掉这个页面——发布会在后台继续。';

  @override
  String get crosspostDone => '完成';

  @override
  String get watermarkDownloadSavedToCameraRoll => '已保存到相册';

  @override
  String get watermarkDownloadShare => '分享';

  @override
  String get watermarkDownloadDone => '完成';

  @override
  String get watermarkDownloadPhotosAccessNeeded => '需要照片访问权限';

  @override
  String get watermarkDownloadPhotosAccessDescription => '要保存视频，请在设置中允许访问照片。';

  @override
  String get watermarkDownloadOpenSettings => '打开设置';

  @override
  String get watermarkDownloadNotNow => '暂不';

  @override
  String get watermarkDownloadFailed => '下载失败';

  @override
  String get watermarkDownloadDismiss => '忽略';

  @override
  String get watermarkDownloadStageDownloading => '正在下载视频';

  @override
  String get watermarkDownloadStageWatermarking => '正在添加水印';

  @override
  String get watermarkDownloadStageSaving => '正在保存到相册';

  @override
  String get watermarkDownloadStageDownloadingDesc => '正在从网络获取视频...';

  @override
  String get watermarkDownloadStageWatermarkingDesc => '正在盖上 Divine 水印...';

  @override
  String get watermarkDownloadStageSavingDesc => '正在把带水印的视频保存到你的相册...';

  @override
  String get instagramStoryShareOpening => '正在打开 Instagram';

  @override
  String get instagramStoryShareFailed => '无法分享到 Instagram';

  @override
  String get shareMenuBookmarks => '收藏';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '有 $count 个关注集合可用';
  }

  @override
  String get peopleListsAddToList => '加入列表';

  @override
  String get peopleListsEmptyTitle => '还没有列表';

  @override
  String get peopleListsEmptySubtitle => '创建一个列表，开始给人们分组。';

  @override
  String get peopleListsNewListTitle => '新列表';

  @override
  String get peopleListsRouteTitle => '人物列表';

  @override
  String get peopleListsListNameLabel => '列表名称';

  @override
  String get peopleListsListNameHint => '亲密好友';

  @override
  String get peopleListsCreateButton => '创建';

  @override
  String get peopleListsAddPeopleTitle => '添加成员';

  @override
  String get peopleListsAddPeopleTooltip => '添加成员';

  @override
  String get peopleListsAddPeopleSemanticLabel => '把成员加入列表';

  @override
  String get peopleListsListNotFoundTitle => '找不到列表';

  @override
  String get peopleListsListNotFoundSubtitle => '找不到该列表，可能已被删除。';

  @override
  String get peopleListsListDeletedSubtitle => '该列表可能已被删除。';

  @override
  String get peopleListsNoPeopleTitle => '列表里还没有人';

  @override
  String get peopleListsNoPeopleSubtitle => '加一些人进来吧';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => '还没有视频';

  @override
  String get peopleListsNoVideosSubtitle => '列表成员的视频会显示在这里';

  @override
  String get peopleListsFailedToLoadVideos => '视频加载失败';

  @override
  String get peopleListsVideoNotAvailable => '视频不可用';

  @override
  String get peopleListsErrorLoadingVideos => '加载视频出错';

  @override
  String get peopleListsNoPeopleToAdd => '没有可添加的人。';

  @override
  String peopleListsAddToListName(String name) {
    return '加入$name';
  }

  @override
  String get peopleListsAddPeopleError => '加载用户失败，请重试。';

  @override
  String get peopleListsAddPeopleRetry => '再试一次';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已在 $count 个列表中',
      one: '已在 1 个列表中',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get peopleListsRemoveConfirmBody => '对方将从该列表中移除。';

  @override
  String get peopleListsRemove => '移除';

  @override
  String peopleListsRemovedFromList(String name) {
    return '已将 $name 从列表移除';
  }

  @override
  String get peopleListsUndo => '撤销';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return '$name 的主页。长按可移除。';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return '查看 $name 的主页';
  }

  @override
  String get shareMenuEditVideo => '编辑视频';

  @override
  String get shareMenuDeleteVideo => '删除视频';

  @override
  String shareMenuVideoCount(int count) {
    return '$count 个视频';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      '这会从 Divine 永久删除该视频。使用其他中继的第三方 Nostr 客户端上可能仍会显示。';

  @override
  String get shareMenuCancel => '取消';

  @override
  String get shareMenuDelete => '删除';

  @override
  String get shareMenuDeleteFailedNotInitialized => '删除功能还没准备好，请稍后再试。';

  @override
  String get shareMenuDeleteFailedNotOwner => '你只能删除自己的视频。';

  @override
  String get shareMenuDeleteFailedNotAuthenticated => '请重新登录后再删除。';

  @override
  String get shareMenuDeleteFailedCouldNotSign => '无法为删除请求签名，请重试。';

  @override
  String get shareMenuDeleteFailedRelayRejected => '中继拒绝了该删除请求，请稍后再试。';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse => '连不上中继。请检查网络连接后重试。';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      '已删除。不是所有中继都确认了，所以它可能还会出现在其他应用里。';

  @override
  String get shareMenuDeleteFailedGeneric => '无法删除此视频，请重试。';

  @override
  String get shareMenuUpdate => '更新';

  @override
  String get shareMenuChangeCover => '更换封面';

  @override
  String get shareMenuVideoUpdated => '视频更新成功';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个合作邀请未能发送。',
      one: '有 1 个合作邀请未能发送。',
    );
    return '视频已更新，但$_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated => '请重新登录后再试。';

  @override
  String get videoUpdateErrorNoPlayableVideo => '这个视频没有可播放的源，无法编辑。';

  @override
  String get videoUpdateErrorCouldNotSign => '更新签名失败，请重试。';

  @override
  String get videoUpdateErrorPublishRejected => '中继未接受此次更新，请稍后重试。';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      '这个视频在另一台设备上被修改了，现在标签或协作者太多了。重新打开它，删掉一些吧。';

  @override
  String get videoUpdateErrorGeneric => '无法更新这个视频，请重试。';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => '删除视频？';

  @override
  String get shareMenuDeleteCleanupInProgress => '正在移除视频…';

  @override
  String get shareMenuDeleteCleanupConfirmed => '视频已删除。';

  @override
  String get shareMenuDeleteCleanupDelayed => '视频已删除。它可能需要一点时间才能从所有地方消失。';

  @override
  String get shareMenuDeleteCleanupFailed => '视频已删除。部分副本可能仍然可用。';

  @override
  String get authSessionExpired => '你的登录已过期，请重新登录。';

  @override
  String get authAccountRestoreFailed => '我们无法在这台设备上解锁该账号。请重新登录。';

  @override
  String get authSignInFailed => '登录失败，请重试。';

  @override
  String get webAuthNotSupportedSecureMode => '安全模式下不支持网页认证。请使用移动应用进行安全的密钥管理。';

  @override
  String get webAuthEnterBunkerUri => '请输入 bunker URI';

  @override
  String get webAuthConnectTitle => '连接到 Divine';

  @override
  String get webAuthChooseMethod => '选择你偏好的 Nostr 认证方式';

  @override
  String get webAuthBrowserExtension => '浏览器扩展';

  @override
  String get webAuthRecommended => '推荐';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => '连接远程签名器';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => '从剪贴板粘贴';

  @override
  String get webAuthConnectToBunker => '连接到 Bunker';

  @override
  String get webAuthNewToNostr => 'Nostr 新手？';

  @override
  String get webAuthNostrHelp =>
      '安装 Alby 或 nos2x 等浏览器扩展体验最省事，也可以用 nsec bunker 进行安全的远程签名。';

  @override
  String get soundsTitle => '声音';

  @override
  String get soundsSearchHint => '搜索声音...';

  @override
  String get soundsSearchResults => '搜索结果';

  @override
  String get soundsNoSoundsFound => '没有找到声音';

  @override
  String get soundsNoSoundsFoundDescription => '换个搜索词试试';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 个声音',
      zero: '没有找到声音',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => '已存入声音库';

  @override
  String get soundsAlreadySavedToLibrary => '已在声音库中';

  @override
  String get soundsSavedEmptyTitle => '还没有保存的声音';

  @override
  String get soundsSavedEmptyDescription => '打开视频里的声音，点“保存”，就会保存在这里。';

  @override
  String get soundsAddSound => '添加声音';

  @override
  String get soundsAddSoundHint => '导入文件或自己录制';

  @override
  String get soundsAddSharePublicly => '公开分享';

  @override
  String get soundsAddPromptDescription =>
      '选择一个音频文件，或录制一段声音。可以私下保存在“我的声音”里，也可以分享出去，让 Divine 上的任何人都能使用。';

  @override
  String get soundsRecordAction => '录制声音';

  @override
  String get soundsRecordAgainAction => '重新录制';

  @override
  String soundsRecordingTitle(String dateTime) {
    return '录音 $dateTime';
  }

  @override
  String get soundsRecordPermissionBody => '允许访问麦克风才能录制声音。';

  @override
  String get soundsRecordFailed => '录制失败。请重试。';

  @override
  String get soundsShareTitleRequiredHint => '给你的声音起个标题才能分享。';

  @override
  String get soundsShareCoverLabel => '封面';

  @override
  String get soundsShareCoverDescription => '可选。大家挑选声音时，会在你的声音旁边看到它。';

  @override
  String get soundsShareCoverAdd => '添加封面';

  @override
  String get soundsShareCoverReplace => '替换';

  @override
  String get soundsShareCoverRemove => '移除封面';

  @override
  String get soundsShareCoverSheetTitle => '声音封面';

  @override
  String get soundsImportUnsupportedFormat =>
      '不支持该文件类型。请使用 MP3、M4A、AAC、WAV 或 FLAC 文件。';

  @override
  String get soundsImportUnreadable => '无法读取该音频文件。';

  @override
  String get soundsAddSilent => '这个声音里听不到任何内容，因此无法添加。';

  @override
  String get soundsImportAccountChanged => '你切换了账号，因此这个声音没有被添加。';

  @override
  String get soundsRemoveSavedSound => '移除声音';

  @override
  String get savedSoundSaveAction => '保存';

  @override
  String get savedSoundPausePreviewAction => '暂停试听';

  @override
  String get savedSoundResumePreviewAction => '继续试听';

  @override
  String get savedSoundDetailsSheetTitle => '声音详情';

  @override
  String get savedSoundRemoveConfirmTitle => '要移除这个声音吗？';

  @override
  String get savedSoundRemoveConfirmMessage => '它会从你的音库中消失，但你可以从任何用到它的视频里重新保存。';

  @override
  String get soundsRemovedFromLibrary => '已从声音库移除';

  @override
  String get soundsSaveFailed => '无法保存该声音。请重试。';

  @override
  String get soundsRemoveFailed => '无法移除该声音。请重试。';

  @override
  String get soundSyncStatusFailed => '无法同步你的声音，我们会再试一次。';

  @override
  String get soundSyncStatusLocked => '无法在此设备上解锁你的同步音库。';

  @override
  String get profileTitle => '主页';

  @override
  String get profileMoreOptions => '更多选项';

  @override
  String profileBlockedUser(String name) {
    return '已屏蔽 $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return '已取消屏蔽 $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '已取消关注 $name';
  }

  @override
  String get profileVideosLoadFailedTitle => '无法加载你的视频';

  @override
  String get profileVideosLoadFailedOtherTitle => '无法加载视频';

  @override
  String get profileVideosLoadFailedSubtitle => '请检查网络连接后重试。';

  @override
  String get profileVideosLoadFailedRetry => '再试一次';

  @override
  String get profileFeedLoadMoreError => '无法加载更多视频。下拉刷新试试。';

  @override
  String get notificationsTabAll => '全部';

  @override
  String get notificationsTabLikes => '点赞';

  @override
  String get notificationsTabComments => '评论';

  @override
  String get notificationsTabFollows => '关注';

  @override
  String get notificationsTabReposts => '转发';

  @override
  String get notificationsFailedToLoad => '通知加载失败';

  @override
  String get notificationsRetry => '重试';

  @override
  String get notificationsRefreshError => '刷新失败——先看你已有的';

  @override
  String get notificationsUnreadPrefix => '未读通知';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读通知',
      one: '1 条未读通知',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return '查看 $displayName 的主页';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => '查看主页';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return '$title 的视频缩略图';
  }

  @override
  String get notificationsVideoThumbnail => '视频缩略图';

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
  String get notificationsVideoUnavailable => '视频不可用';

  @override
  String get feedFailedToLoadVideos => '视频加载失败';

  @override
  String get feedRetry => '重试';

  @override
  String get feedNoFollowedUsers => '你还没有关注任何人。\n关注一些人，就能在这里看到他们的视频。';

  @override
  String get feedModeForYou => '为你推荐';

  @override
  String get feedModeNew => '最新';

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
  String get feedModeFollowing => '关注';

  @override
  String get feedModeClassics => '经典';

  @override
  String feedModeSemanticLabel(String label) {
    return '信息流模式：$label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return '视频作者：$displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => '作者头像';

  @override
  String get userAvatarLabel => '用户头像';

  @override
  String userAvatarNamedLabel(String name) {
    return '$name 的头像';
  }

  @override
  String get feedFilteredTitle => '没有可显示的视频了';

  @override
  String get feedHiddenCamera => '你设置了只显示经核实由相机拍摄的视频。我们无法确认这些视频是否由相机拍摄。';

  @override
  String get feedHiddenHost => '你设置了只显示由 Divine 托管的视频。这些视频由其他平台托管。';

  @override
  String get feedHiddenShape => '你设置了只显示正方形视频。这些视频的宽度和高度不同。';

  @override
  String get feedHiddenLabels => '内容和安全过滤器隐藏了这里的视频。';

  @override
  String get feedHiddenBlocked => '屏蔽或静音设置隐藏了这里的视频。';

  @override
  String get feedHiddenUnavailable => '这些视频已无法访问，或无法在此设备上播放。试试其他信息流。';

  @override
  String get feedReviewSettings => '查看设置';

  @override
  String get feedForYouEmpty => '你的“为你推荐”还是空的。\n去逛逛视频、关注些创作者，它就会越来越懂你。';

  @override
  String get feedFollowingNothingNew => '你关注的人暂时没有新视频。\n去找找更多喜欢的创作者，关注他们吧。';

  @override
  String get feedFollowingAllSeen => '你已经看完啦。\n你关注的人的视频你都看过了。';

  @override
  String get feedFollowingShowSeen => '再看一遍';

  @override
  String get feedLatestEmpty => '还没有新视频。\n过会儿再来看看。';

  @override
  String get feedClassicEmpty => '还没有经典 Vine。\n过会儿再来看看。';

  @override
  String get feedExploreVideos => '去探索视频';

  @override
  String get feedLoadingMore => '正在加载更多视频…';

  @override
  String get feedRefreshed => '信息流已刷新';

  @override
  String get uploadUploadingVideo => '正在上传视频';

  @override
  String get postPublishConfirmationTitle => '已发布到你的主页';

  @override
  String get postPublishConfirmationView => '查看';

  @override
  String get postPublishConfirmationShare => '分享';

  @override
  String get postPublishConfirmationThumbnailLabel => '你刚发布的视频缩略图';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return '也把这个循环发到 $platforms 吗？';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return '发布一次，也出现在 $platform 上。';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return '正在自动发布到 $platforms。';
  }

  @override
  String get userSearchNoResults => '没有找到用户';

  @override
  String get userPickerFilterByNameHint => '按名字筛选...';

  @override
  String get userPickerSearchByNameHint => '按名字搜索...';

  @override
  String get userPickerClearSearchSemantics => '清除搜索';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name 已添加';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '选择 $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '移除 $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => '你的同好就在外面';

  @override
  String get userPickerEmptyFollowListBody => '关注和你对味的人。等他们回关，你们就能合作了。';

  @override
  String get userPickerGoBack => '返回';

  @override
  String get userPickerTypeNameToSearch => '输入名字开始搜索';

  @override
  String get userPickerUnavailable => '用户搜索暂不可用，请稍后再试。';

  @override
  String get userPickerSearchFailedTryAgain => '搜索失败，请重试。';

  @override
  String get forgotPasswordTitle => '重置密码';

  @override
  String get forgotPasswordDescription => '输入你的邮箱地址，我们会发送密码重置链接。';

  @override
  String get forgotPasswordEmailLabel => '邮箱地址';

  @override
  String get forgotPasswordCancel => '取消';

  @override
  String get forgotPasswordSendLink => '发送重置链接';

  @override
  String get ageVerificationContentWarning => '内容警告';

  @override
  String get ageVerificationTitle => '年龄验证';

  @override
  String get ageVerificationAdultDescription =>
      '该内容被标记为可能包含成人内容。你必须年满 18 岁才能查看。';

  @override
  String get ageVerificationCreationDescription => '要使用相机创作内容，你必须年满 16 岁。';

  @override
  String get ageVerificationAdultQuestion => '你年满 18 岁吗？';

  @override
  String get ageVerificationCreationQuestion => '你年满 16 岁吗？';

  @override
  String get ageVerificationNo => '否';

  @override
  String get ageVerificationYes => '是';

  @override
  String get navHome => '首页';

  @override
  String get navExplore => '探索';

  @override
  String get navInbox => '私信';

  @override
  String get navProfile => '我的';

  @override
  String get navProfileLongPressHint => '报告 Bug';

  @override
  String get navMyProfile => '我的主页';

  @override
  String get navNotifications => '通知';

  @override
  String get navOpenCamera => '打开相机';

  @override
  String get navExploreClassics => '经典';

  @override
  String get navExploreTrending => '热门';

  @override
  String get navExploreForYou => '为你推荐';

  @override
  String get navExploreLists => '列表';

  @override
  String get routeErrorTitle => '错误';

  @override
  String get routeInvalidHashtag => '无效的话题标签';

  @override
  String get routeInvalidConversationId => '无效的会话 ID';

  @override
  String get routeInvalidRequestId => '无效的请求 ID';

  @override
  String get routeInvalidListId => '无效的列表 ID';

  @override
  String get routeInvalidUserId => '无效的用户 ID';

  @override
  String get routeInvalidVideoId => '无效的视频 ID';

  @override
  String get routeInvalidSoundId => '无效的声音 ID';

  @override
  String get routeInvalidQuestion => '无效的提问链接';

  @override
  String get routeInvalidCategory => '无效的分类';

  @override
  String get routeNoVideosToDisplay => '没有可显示的视频';

  @override
  String get routeGoHome => '回到首页';

  @override
  String get routeInvalidProfileId => '无效的主页 ID';

  @override
  String get routeUnknownPath => '这个页面不在应用里。';

  @override
  String get routeDefaultListName => '列表';

  @override
  String get supportTitle => '帮助中心';

  @override
  String get supportContactSupport => '联系客服';

  @override
  String get supportAppealEmailSubject => '账号申诉';

  @override
  String get supportAppealEmailBody => '请重新审核对我账号的处理决定。\n\n我的用户名（可选）\n\n事情经过';

  @override
  String get supportContactSupportSubtitle => '开始咨询或查看历史消息';

  @override
  String get supportReportBug => '报告 Bug';

  @override
  String get supportReportBugSubtitle => '应用的技术问题';

  @override
  String get supportRequestFeature => '功能建议';

  @override
  String get supportRequestFeatureSubtitle => '提出改进建议或新功能想法';

  @override
  String get supportSaveLogs => '保存日志';

  @override
  String get supportSaveLogsSubtitle => '导出日志到文件，手动发送';

  @override
  String get supportClearLogs => '清除日志';

  @override
  String get supportClearLogsSubtitle => '清除已记录的日志，重新开始';

  @override
  String get supportClearLogsConfirmTitle => '清除已记录的日志？';

  @override
  String get supportClearLogsConfirmButton => '清除';

  @override
  String get supportLogsCleared => '日志已清除';

  @override
  String get supportFaq => '常见问题';

  @override
  String get supportFaqSubtitle => '常见问题与解答';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle => '帮助家长和青少年养成健康的上网习惯';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => '我们如何按年龄区分处理账户';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => '了解验证与真实性';

  @override
  String get supportLoginRequired => '登录后才能联系客服';

  @override
  String get supportExportingLogs => '正在导出日志...';

  @override
  String get supportExportLogsFailed => '日志导出失败';

  @override
  String get supportNoLogsToExport => '还没有日志——每次启动应用都会重新记录。重现问题后再回来，期间不要重启应用。';

  @override
  String get supportExportLogsUnconfirmed => '日志已交给分享的应用。检查你分享日志的那个应用。';

  @override
  String supportLogsSavedTo(String path) {
    return '日志已保存到 $path';
  }

  @override
  String get supportRevealLogsAction => '在文件夹中显示';

  @override
  String get supportCouldNotOpenMessages => '无法打开客服消息';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '无法打开$pageName';
  }

  @override
  String get reportWhyReporting => '你为什么要举报该内容？';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine 会在 24 小时内处理内容举报：移除违规内容，并将发布违规内容的用户清出平台。';

  @override
  String get reportPrivateNotice => '这条举报会私下发给 Divine 审核团队，不会公开发布。';

  @override
  String get reportIncludeMessageTitle => '附上这条消息';

  @override
  String get reportIncludeMessageDescription =>
      'Divine 审核团队会看到这条消息。它会保持私密，不会公开发布。';

  @override
  String reportMessageTooLong(String optionTitle) {
    return '这条消息太长，无法附上。请取消勾选“$optionTitle”后重试。';
  }

  @override
  String get reportDetailsTooLong => '你填写的详情太长，无法发送。请精简后重试。';

  @override
  String get reportBlockUser => '屏蔽该用户';

  @override
  String get reportCancel => '取消';

  @override
  String get reportSubmit => '举报';

  @override
  String get reportSelectReason => '请选择举报该内容的原因';

  @override
  String get reportOtherRequiresDetails => '选择“其他”时请描述问题';

  @override
  String get reportDetailsRequired => '请描述问题';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly => '仅限文字——无法在此附加照片或 GIF。';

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
  String get reportReasonSpam => '垃圾或不受欢迎的内容';

  @override
  String get reportReasonSpamSubtitle => '不受欢迎或重复的内容';

  @override
  String get reportReasonImpersonation => '冒充他人';

  @override
  String get reportReasonImpersonationSubtitle => '假装是其他人';

  @override
  String get reportReasonHarassment => '骚扰、霸凌或威胁';

  @override
  String get reportReasonHarassmentSubtitle => '有害且不受欢迎的回复或提及';

  @override
  String get reportReasonViolence => '暴力或极端主义内容';

  @override
  String get reportReasonViolenceSubtitle => '暴力、极端或有害的内容';

  @override
  String get reportReasonSexualContent => '色情或成人内容';

  @override
  String get reportReasonSexualContentSubtitle => '裸露、色情或露骨内容';

  @override
  String get reportReasonCopyright => '侵犯版权';

  @override
  String get reportReasonCopyrightSubtitle => '未经授权使用知识产权';

  @override
  String get reportReasonFalseInfo => '虚假信息';

  @override
  String get reportReasonFalseInfoSubtitle => '误导性或虚假言论';

  @override
  String get reportReasonChildSafety => '儿童安全违规';

  @override
  String get reportReasonChildSafetySubtitle => '关于未成年人安全的一般性担忧';

  @override
  String get reportReasonCsam => '儿童性虐待';

  @override
  String get reportReasonCsamSubtitle => '描绘对未成年人实施性虐待的内容';

  @override
  String get reportReasonUnderageUser => '用户疑似未满 16 岁';

  @override
  String get reportReasonUnderageUserSubtitle => '账号持有者疑似未成年';

  @override
  String get reportReasonAiGenerated => 'AI 生成内容';

  @override
  String get reportReasonAiGeneratedSubtitle => '疑似 AI 生成的内容';

  @override
  String get reportReasonOther => '其他违规';

  @override
  String get reportReasonOtherSubtitle => '以上未列出的违规行为';

  @override
  String get reportFailed => '举报内容失败，请重试。';

  @override
  String get reportReceivedTitle => '举报已保存';

  @override
  String get reportReceivedThankYou => '谢谢你帮助维护 Divine 的安全。';

  @override
  String get reportReceivedReviewNotice =>
      '联网后我们会自动发送。 我们的团队会审核你的举报并采取适当措施。你可能会通过私信收到进展通知。';

  @override
  String get reportContactModeration => '给管理团队发消息';

  @override
  String get reportLearnMoreAt => '了解更多：';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => '关闭';

  @override
  String listVideoCount(int count) {
    return '$count 个视频';
  }

  @override
  String listByAuthor(String name) {
    return '来自 $name';
  }

  @override
  String get listDone => '完成';

  @override
  String get listErrorLoading => '加载列表出错';

  @override
  String get listCreateNewList => '创建新列表';

  @override
  String get listTypeSheetTitle => '新列表';

  @override
  String get listTypeVideoList => '视频列表';

  @override
  String get listTypePeopleList => '人物列表';

  @override
  String get listNewPeopleList => '新人物列表';

  @override
  String get listNameLabel => '列表名称';

  @override
  String get listDescriptionLabel => '描述（可选）';

  @override
  String get listPrivateListSubtitle => '视频保持私密。名称、描述、标签和封面仍会显示。';

  @override
  String get listVisibilityPublic => '公开';

  @override
  String get listVisibilityPrivate => '私密';

  @override
  String get profileListsEmpty => '还没有列表。为想放在一起的循环建一个吧。';

  @override
  String get seriesCoverLabel => '封面';

  @override
  String get seriesCoverPickerTitle => '选择封面';

  @override
  String get seriesEditInfoAction => '编辑系列信息';

  @override
  String get seriesNameLabel => '系列名称';

  @override
  String get seriesMakePublicSubtitle => '让其他人看到此系列';

  @override
  String get seriesSaveVideoAction => '保存为一个视频';

  @override
  String get seriesSaveVideoBody => '你的所有剧集依次播放，合成一个视频。';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return '目前 $total 集中只有 $available 集可用。其余的不会出现在视频中。';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return '正在下载剧集：$done/$total';
  }

  @override
  String get seriesSaveVideoJoining => '正在合并你的剧集';

  @override
  String get seriesSaveVideoKeepOpen => '完成前请保持 Divine 打开。';

  @override
  String get seriesSaveVideoDownloadFailed => '无法下载全部剧集。请检查网络连接后重试。';

  @override
  String get seriesSaveVideoFailed => '无法将你的系列保存为一个视频。请重试。';

  @override
  String get seriesEditVideoAction => '保存前先编辑';

  @override
  String get seriesEditVideoPreparing => '正在准备你的剧集';

  @override
  String get seriesEditVideoFailed => '无法在编辑器中打开你的系列。请重试。';

  @override
  String get seriesDeleteAction => '删除系列';

  @override
  String get seriesDeleteConfirmTitle => '删除系列？';

  @override
  String get seriesDeleteConfirmBody => '这会从中继移除该系列。系列中的视频不会被删除。';

  @override
  String get seriesDeleteFailed => '删除系列失败';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      '保存后将移除你选择的封面。只有你能看到分集列表。名称、描述和标签仍会显示。';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      '保存后将移除你选择的封面。分集列表会被加密，只有你能看到。名称、描述和标签仍然可见，之前分享出去的副本可能仍会留存。';

  @override
  String get seriesEditTitle => '编辑系列';

  @override
  String get listEditTitle => '编辑列表';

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
  String get listShareButton => '分享';

  @override
  String get listManageButton => '管理';

  @override
  String get peopleListsManagePeopleButton => '管理成员';

  @override
  String get listShareFailed => '无法分享此列表，请重试。';

  @override
  String get listSave => '保存';

  @override
  String get listContinue => '继续';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => '无法更新此列表，请重试。';

  @override
  String get listMakePrivateTitle => '将此列表设为私密？';

  @override
  String get listMakePrivateWarning =>
      '视频会被加密，只有你能看到。名称、描述、标签和封面仍然可见，之前分享出去的副本可能仍会留存。';

  @override
  String get listMakePublicTitle => '将此列表设为公开？';

  @override
  String get listMakePublicWarning => '任何拿到链接的人都能看到此列表及其视频。';

  @override
  String listShareSubject(String name) {
    return 'Divine 上的 $name';
  }

  @override
  String get listCreate => '创建';

  @override
  String get listCreateFailed => '创建列表失败';

  @override
  String get keyManagementTitle => 'Nostr 密钥';

  @override
  String get keyManagementWhatAreKeys => '什么是 Nostr 密钥？';

  @override
  String get keyManagementExplanation =>
      '你的 Nostr 身份是一对加密密钥：\n\n• 公钥（npub）就像你的用户名——可以随意分享\n• 私钥（nsec）就像你的密码——必须保密！\n\n有了 nsec，你可以在任何 Nostr 应用上访问你的账号。';

  @override
  String get keyManagementImportTitle => '导入已有密钥';

  @override
  String get keyManagementImportSubtitle =>
      '已经有 Nostr 账号了？粘贴你的私钥（nsec）即可在这里访问。';

  @override
  String get keyManagementImportButton => '导入密钥';

  @override
  String get keyManagementImportWarning => '这会替换你当前的密钥！';

  @override
  String get keyManagementBackupTitle => '备份你的密钥';

  @override
  String get keyManagementBackupSubtitle =>
      '保存你的私钥（nsec），即可在其他 Nostr 应用中使用你的账号。';

  @override
  String get keyManagementCopyNsec => '复制我的私钥（nsec）';

  @override
  String get keyManagementNeverShare => '千万不要把 nsec 分享给任何人！';

  @override
  String get keyManagementKeycastRemoteSigning =>
      '你的私钥保存在 Divine 的登录服务上，不在这台设备里。确认一下密码，我们就帮你取回来。';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      '你的私钥由 Divine 的登录服务保管。输入你的账号密码，我们这就帮你取来。';

  @override
  String get keyManagementKeycastCopyKey => '复制私钥';

  @override
  String get keyManagementKeycastCopyBlocked => '你的设备阻止了这次复制，私钥没能进入剪贴板。';

  @override
  String get keyManagementKeycastWrongPassword => '密码不对，再试一次。';

  @override
  String get keyManagementKeycastTooManyAttempts => '尝试次数过多。关掉这个窗口，重新来过。';

  @override
  String get keyManagementKeycastRateLimited => '请求私钥太频繁了。等几分钟再试。';

  @override
  String get keyManagementKeycastSignInAgain => '你的登录已过期。重新登录后再复制私钥。';

  @override
  String get keyManagementKeycastEmailUnverified => '复制私钥前请先验证你的邮箱地址。';

  @override
  String get keyManagementKeycastDenied => '这个账号的密钥由 Divine 托管，所以这里无法复制。';

  @override
  String get keyManagementKeycastNoKey => '这个账号没有任何密钥记录。';

  @override
  String get keyManagementKeycastGenericFailure => '连不上登录服务，请重试。';

  @override
  String get keyManagementRestrictedTitle => '你的密钥由 Divine 托管';

  @override
  String get keyManagementRestrictedBody => '为了保护你的账号安全，这里不提供密钥备份和导入其他密钥。';

  @override
  String get keyManagementPasteKey => '请粘贴你的私钥';

  @override
  String get keyManagementInvalidFormat => '密钥格式无效，必须以“nsec1”开头';

  @override
  String get keyManagementConfirmImportTitle => '导入该密钥？';

  @override
  String get keyManagementConfirmImportBody =>
      '这会用导入的身份替换你当前的身份。\n\n如果事先没有备份，你当前的密钥将会丢失。';

  @override
  String get keyManagementImportConfirm => '导入';

  @override
  String get keyManagementImportSuccess => '密钥导入成功！';

  @override
  String get keyManagementImportFailed => '导入密钥失败，请重试。';

  @override
  String get keyManagementExportSuccess => '私钥已复制到剪贴板！\n\n请妥善保管。';

  @override
  String get keyManagementExportFailed => '导出密钥失败，请重试。';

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
  String get keyManagementYourPublicKeyLabel => '你的公钥（npub）';

  @override
  String get keyManagementCopyPublicKeyTooltip => '复制公钥';

  @override
  String get keyManagementPublicKeyCopied => '公钥已复制';

  @override
  String get saveOriginalSavedToCameraRoll => '已保存到相册';

  @override
  String get saveOriginalShare => '分享';

  @override
  String get saveOriginalDone => '完成';

  @override
  String get saveOriginalPhotosAccessNeeded => '需要照片访问权限';

  @override
  String get saveOriginalPhotosAccessMessage => '要保存视频，请在设置中允许访问照片。';

  @override
  String get saveOriginalOpenSettings => '打开设置';

  @override
  String get saveOriginalNotNow => '暂不';

  @override
  String get saveOriginalDownloadFailed => '下载失败';

  @override
  String get saveOriginalDismiss => '忽略';

  @override
  String get saveOriginalDownloadingVideo => '正在下载视频';

  @override
  String get saveOriginalSavingToCameraRoll => '正在保存到相册';

  @override
  String get saveOriginalFetchingVideo => '正在从网络获取视频...';

  @override
  String get saveOriginalSavingVideo => '正在把原始视频保存到你的相册...';

  @override
  String get soundTitle => '声音';

  @override
  String get soundOriginalSound => '原声';

  @override
  String get soundSourceVideo => '来源视频';

  @override
  String get soundNoVideosYet => '还没有视频';

  @override
  String get soundBeFirstToUse => '做第一个用这个声音的人！';

  @override
  String get soundFailedToLoadVideos => '视频加载失败';

  @override
  String get soundRetry => '重试';

  @override
  String get soundVideosUnavailable => '视频不可用';

  @override
  String get soundCouldNotLoadDetails => '无法加载视频详情';

  @override
  String get soundPreview => '预览';

  @override
  String get soundStop => '停止';

  @override
  String get soundUseSound => '使用声音';

  @override
  String get soundNoVideoCount => '还没有视频';

  @override
  String get soundOneVideo => '1 个视频';

  @override
  String soundVideoCount(int count) {
    return '$count 个视频';
  }

  @override
  String get soundUnableToPreview => '无法预览声音——没有可用音频';

  @override
  String get soundPreviewFailed => '预览播放失败，请重试。';

  @override
  String get soundViewSource => '查看来源';

  @override
  String get soundCreditEdited => '已编辑';

  @override
  String get soundCloseTooltip => '关闭';

  @override
  String get legalTitle => '法律信息';

  @override
  String get legalTermsOfService => '服务条款';

  @override
  String get legalTermsOfServiceSubtitle => '使用条款与条件';

  @override
  String get legalPrivacyPolicy => '隐私政策';

  @override
  String get legalPrivacyPolicySubtitle => '我们如何处理你的数据';

  @override
  String get legalSafetyStandards => '安全准则';

  @override
  String get legalSafetyStandardsSubtitle => '社区规范与安全';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => '版权与下架政策';

  @override
  String get legalOpenSourceLicenses => '开源许可证';

  @override
  String get legalOpenSourceLicensesSubtitle => '第三方软件包声明';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '无法打开$pageName';
  }

  @override
  String get categoryAction => '动作';

  @override
  String get categoryAdventure => '冒险';

  @override
  String get categoryAnimals => '动物';

  @override
  String get categoryAnimation => '动画';

  @override
  String get categoryArchitecture => '建筑';

  @override
  String get categoryArt => '艺术';

  @override
  String get categoryAutomotive => '汽车';

  @override
  String get categoryAwardShow => '颁奖典礼';

  @override
  String get categoryAwards => '奖项';

  @override
  String get categoryBaseball => '棒球';

  @override
  String get categoryBasketball => '篮球';

  @override
  String get categoryBeauty => '美妆';

  @override
  String get categoryBeverage => '饮品';

  @override
  String get categoryCars => '汽车';

  @override
  String get categoryCelebration => '庆祝';

  @override
  String get categoryCelebrities => '名人';

  @override
  String get categoryCelebrity => '明星';

  @override
  String get categoryCityscape => '城市风光';

  @override
  String get categoryComedy => '喜剧';

  @override
  String get categoryConcert => '演唱会';

  @override
  String get categoryCooking => '烹饪';

  @override
  String get categoryCostume => '服装';

  @override
  String get categoryCrafts => '手工';

  @override
  String get categoryCrime => '犯罪';

  @override
  String get categoryCulture => '文化';

  @override
  String get categoryDance => '舞蹈';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => '剧情';

  @override
  String get categoryEducation => '教育';

  @override
  String get categoryEmotional => '情感';

  @override
  String get categoryEmotions => '情绪';

  @override
  String get categoryEntertainment => '娱乐';

  @override
  String get categoryEvent => '活动';

  @override
  String get categoryFamily => '家庭';

  @override
  String get categoryFans => '粉丝';

  @override
  String get categoryFantasy => '奇幻';

  @override
  String get categoryFashion => '时尚';

  @override
  String get categoryFestival => '节日';

  @override
  String get categoryFilm => '电影';

  @override
  String get categoryFitness => '健身';

  @override
  String get categoryFood => '美食';

  @override
  String get categoryFootball => '橄榄球';

  @override
  String get categoryFurniture => '家具';

  @override
  String get categoryGaming => '游戏';

  @override
  String get categoryGolf => '高尔夫';

  @override
  String get categoryGrooming => '理容';

  @override
  String get categoryGuitar => '吉他';

  @override
  String get categoryHalloween => '万圣节';

  @override
  String get categoryHealth => '健康';

  @override
  String get categoryHockey => '冰球';

  @override
  String get categoryHoliday => '假日';

  @override
  String get categoryHome => '居家';

  @override
  String get categoryHomeImprovement => '家装';

  @override
  String get categoryHorror => '恐怖';

  @override
  String get categoryHospital => '医院';

  @override
  String get categoryHumor => '幽默';

  @override
  String get categoryInteriorDesign => '室内设计';

  @override
  String get categoryInterview => '访谈';

  @override
  String get categoryKids => '儿童';

  @override
  String get categoryLifestyle => '生活方式';

  @override
  String get categoryMagic => '魔术';

  @override
  String get categoryMakeup => '化妆';

  @override
  String get categoryMedical => '医疗';

  @override
  String get categoryMusic => '音乐';

  @override
  String get categoryMystery => '悬疑';

  @override
  String get categoryNature => '自然';

  @override
  String get categoryNews => '新闻';

  @override
  String get categoryOutdoor => '户外';

  @override
  String get categoryParty => '派对';

  @override
  String get categoryPeople => '人物';

  @override
  String get categoryPerformance => '表演';

  @override
  String get categoryPets => '宠物';

  @override
  String get categoryPolitics => '政治';

  @override
  String get categoryPrank => '恶作剧';

  @override
  String get categoryPranks => '整蛊';

  @override
  String get categoryRealityShow => '真人秀';

  @override
  String get categoryRelationship => '情感关系';

  @override
  String get categoryRelationships => '人际关系';

  @override
  String get categoryRomance => '浪漫';

  @override
  String get categorySchool => '校园';

  @override
  String get categoryScienceFiction => '科幻';

  @override
  String get categorySelfie => '自拍';

  @override
  String get categoryShopping => '购物';

  @override
  String get categorySkateboarding => '滑板';

  @override
  String get categorySkincare => '护肤';

  @override
  String get categorySoccer => '足球';

  @override
  String get categorySocialGathering => '聚会';

  @override
  String get categorySocialMedia => '社交媒体';

  @override
  String get categorySports => '运动';

  @override
  String get categoryTalkShow => '脱口秀';

  @override
  String get categoryTech => '科技';

  @override
  String get categoryTechnology => '技术';

  @override
  String get categoryTelevision => '电视';

  @override
  String get categoryToys => '玩具';

  @override
  String get categoryTransportation => '交通';

  @override
  String get categoryTravel => '旅行';

  @override
  String get categoryUrban => '都市';

  @override
  String get categoryViolence => '暴力';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => '拍Vlog';

  @override
  String get categoryWrestling => '摔角';

  @override
  String get profileSetupUploadStaged => '已上传——点保存生效';

  @override
  String inboxBlockedUser(String displayName) {
    return '已屏蔽 $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '已取消屏蔽 $displayName';
  }

  @override
  String get inboxRemovedConversation => '已删除会话';

  @override
  String get inboxRestorePausedTitle => '部分聊天还没恢复完';

  @override
  String get conversationRestorePausedTitle => '这个聊天还没恢复完';

  @override
  String get inboxRestoreRetryAction => '重试';

  @override
  String get inboxRestoringMessages => '正在恢复你的消息…';

  @override
  String get inboxEmptyTitle => '还没有消息';

  @override
  String get inboxEmptySubtitle => '那个 + 按钮又不会咬人。';

  @override
  String get inboxLoadErrorTitle => '消息加载失败';

  @override
  String get inboxLoadErrorSubtitle => '检查网络连接，再试一次。';

  @override
  String get inboxFilterAll => '全部';

  @override
  String get inboxFilterUnread => '未读';

  @override
  String get dmBlockedThreadTitle => '你已屏蔽此账号';

  @override
  String get dmBlockedThreadBody => '消息会保留在这里，方便你查看或截图。解除屏蔽后即可回复。';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return '你已屏蔽$name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你已屏蔽这个群聊里的$count人',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody => '消息会保留在这里，方便你查看或截图。在对方主页解除屏蔽后即可回复。';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已屏蔽成员的消息在这里已隐藏。他们仍能看到你发送的内容。',
      one: '该成员的消息在这里已隐藏。此人仍能看到你发送的内容。',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '发起不含已屏蔽成员的新聊天',
      one: '发起不含该成员的新聊天',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => '已隐藏的消息';

  @override
  String get dmHiddenMessageShowAction => '显示';

  @override
  String get dmUnresolvedThreadTitle => '无法加载此对话';

  @override
  String get dmUnresolvedThreadBody => '返回后重新打开。加载完成后即可回复。';

  @override
  String get inboxFilterBlocked => '已屏蔽';

  @override
  String get inboxBlockedEmptyTitle => '没有已屏蔽的聊天';

  @override
  String get inboxBlockedEmptySubtitle => '你屏蔽的账号会显示在这里。';

  @override
  String get inboxBlockedNoMessages => '暂无消息';

  @override
  String get inboxUnreadEmptyTitle => '都看完啦';

  @override
  String get inboxUnreadEmptySubtitle => '现在没有未读消息。';

  @override
  String get inboxSearchHint => '搜索消息';

  @override
  String get inboxSupportRowTitle => 'Divine 审核';

  @override
  String get inboxSupportRowSubtitle => 'Bug、内容管理、账号问题——我们都在听。';

  @override
  String get inboxSearchEmptyTitle => '没有匹配结果';

  @override
  String get inboxSearchEmptySubtitle => '换个名字或词试试。';

  @override
  String inboxActionReport(String displayName) {
    return '举报 $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '屏蔽 $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '取消屏蔽 $displayName';
  }

  @override
  String get inboxActionRemove => '删除会话';

  @override
  String get inboxRemoveConfirmTitle => '删除会话？';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return '这会从你的收件箱中移除你与 $displayName 的会话。如果对方再次给你发消息，会开始一个新会话。';
  }

  @override
  String get inboxRemoveConfirmConfirm => '删除';

  @override
  String get inboxCollabInviteCardTitle => '合作邀请';

  @override
  String get inboxCollabInviteCardUntitledVideo => '未命名视频';

  @override
  String get clickableTextViewVideoLink => '查看视频';

  @override
  String get messageExternalLinkDialogTitle => '打开外部链接？';

  @override
  String messageExternalLinkDialogBody(String url) {
    return '该链接指向外部网站，可能不安全：\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => '打开';

  @override
  String get inboxCollabInviteCoPostButton => '共同发布';

  @override
  String get inboxCollabInviteNotMineButton => '不是我的';

  @override
  String get inboxCollabInvitePreviewTitle => '共同发布邀请';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return '来自 $displayName 的共同发布邀请';
  }

  @override
  String get inboxCollabInviteTimelineConsequence => '共同发布会把该视频作为合作内容添加到你的时间线。';

  @override
  String get inboxCollabInviteAcceptedStatus => '已接受';

  @override
  String get inboxCollabInviteIgnoredStatus => '已忽略';

  @override
  String get inboxCollabInviteAcceptError => '无法接受，请重试。';

  @override
  String get inboxCollabInviteSentStatus => '邀请已发送';

  @override
  String get inboxSharedVideoPreview => '分享了一个视频';

  @override
  String get inboxFileMessageFile => '文件';

  @override
  String get inboxFileMessagePhoto => '照片';

  @override
  String get inboxFileMessageUnopenable => 'Divine 暂时无法打开此内容。';

  @override
  String get inboxFilePreviewFile => '发送了一个文件';

  @override
  String get inboxFilePreviewPhoto => '发送了一张照片';

  @override
  String get inboxFilePreviewVideo => '发送了一个视频';

  @override
  String get inboxFilePreviewAudio => '发送了一条音频消息';

  @override
  String get inboxVoiceMessageLabel => '语音消息';

  @override
  String get inboxVoiceMessagePlay => '播放语音消息';

  @override
  String get inboxVoiceMessagePause => '暂停语音消息';

  @override
  String get inboxVoiceMessageLoading => '正在加载语音消息';

  @override
  String get inboxVoiceMessagePosition => '语音消息播放位置';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position / $duration';
  }

  @override
  String get inboxVoiceMessageFailed => '无法加载这条语音消息。点按播放重试。';

  @override
  String get inboxVoiceMessageGone => '这条语音消息已不可用。';

  @override
  String get inboxVoiceMessageUnplayable => '这条语音消息无法在此播放。';

  @override
  String get inboxConversationCollabInvitePreview => '合作邀请';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return '你受邀参与合作制作 $title：$url\n\n打开 Divine 查看并接受。';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return '你受邀参与合作制作一个视频：$url\n\n打开 Divine 查看并接受。';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个合作邀请未能发送。',
      one: '有 1 个合作邀请未能发送。',
    );
    return '视频已发布，但$_temp0';
  }

  @override
  String get dmSendNoRecipientMessage => '无法确定这个会话的对象。请从收件箱重新打开。';

  @override
  String get dmSendBlockedMessage => '你只能给 Divine 官方账号发私信';

  @override
  String get dmSendBlockedRetiredMessage =>
      '没有人会看到这个对话。请改为给 Divine Moderation 发私信。';

  @override
  String get dmDeleteRefusedMessage => '无法对所有人删除。';

  @override
  String get dmDeleteRefusedDetails => '有些人可能仍然能看到这条消息。';

  @override
  String get dmRetiredThreadClosedTitle => '此对话已关闭。';

  @override
  String get dmFormerModerationAccountName => '以前的审核账号';

  @override
  String get dmNoteToSelfName => '我';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      '无法移除此 Divine Moderation 通知。';

  @override
  String get dmRetiredThreadClosedBody =>
      '我们已把 Divine Moderation 迁移到新账号。这个账号已经没人看了。';

  @override
  String get dmRetiredThreadOpenSupport => '给 Divine Moderation 发私信';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => '消息发送失败';

  @override
  String get dmResendFailedMessage => '仍然发送失败';

  @override
  String get dmSendFailedSubtitle => '立即重发，或放弃发送。';

  @override
  String get dmSendFailedRetry => '重试';

  @override
  String get dmSendPartialMessage => '已发送，但未能同步到你的其他设备';

  @override
  String get dmConversationLoadError => '无法加载消息';

  @override
  String get dmConversationTyping => '正在输入…';

  @override
  String get dmMessageInputHint => '说点什么…';

  @override
  String get dmMessageBubbleSentHint => '已发送的消息';

  @override
  String get dmMessageBubbleReceivedHint => '收到的消息';

  @override
  String get dmMessageBubbleLongPressHint => '消息操作';

  @override
  String get dmMessageBubbleFailedTapHint => '重发或删除此消息';

  @override
  String get dmMessageActionCopyText => '复制文本';

  @override
  String get dmMessageActionCopyVideoUrl => '复制视频 URL';

  @override
  String get dmMessageActionDeleteForEveryone => '为所有人删除';

  @override
  String get dmMessageActionReport => '举报';

  @override
  String get dmMessageActionRetrySend => '重发';

  @override
  String get dmMessageActionCancelSend => '放弃发送';

  @override
  String get dmReactionAddCustomA11yLabel => '添加自定义表情回应';

  @override
  String dmReelReplyComposerHint(String name) {
    return '回复 $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => '回复自己…';

  @override
  String get dmReelReplyComposerSemanticLabel => '回复此视频';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return '回答了你的问题：$question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return '你回答了：$question';
  }

  @override
  String get dmQuestionAnswerWithVideo => '用视频回答';

  @override
  String get dmReelReplyViewChat => '查看聊天';

  @override
  String get dmReelReplySentAnnouncement => '回复已发送';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return '已回应 $emoji';
  }

  @override
  String get dmReelReplyFailed => '发送失败';

  @override
  String get dmReelReplyUnverified => '无法确认是否已发送';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return '你的回应：$emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name 回应了 $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return '正在发送回应：$emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return '无法发送你的 $emoji 回应，双击重试';
  }

  @override
  String get dmReactionChipRetryAnnouncement => '正在重试回应';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval => '请先完成移除之前的回应，再添加其他回应。';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => '回应';

  @override
  String get dmReactionsViewA11yLabel => '查看谁回应了';

  @override
  String get dmReactionRemoveAction => '移除';

  @override
  String get dmReactionRetryAction => '重试';

  @override
  String get dmFormatBold => '加粗';

  @override
  String get dmFormatItalic => '斜体';

  @override
  String get dmFormatStrikethrough => '删除线';

  @override
  String get dmFormatCode => '代码';

  @override
  String get dmStatusFailed => '发送失败';

  @override
  String get dmStatusNotSentToEveryone => '未发送给所有人';

  @override
  String get dmStatusNotSent => '未发送';

  @override
  String get inboxConversationActionsSheetLabel => '会话操作';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '与 $displayName 的会话';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return '未读，与 $displayName 的会话';
  }

  @override
  String get inboxConversationTileLongPressHint => '显示会话操作';

  @override
  String get exploreSearchHint => '搜索...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count 个视频';
  }

  @override
  String get discoverListsFailedToUpdateSubscription => '更新订阅失败，请重试。';

  @override
  String get curatedListEmptyTitle => '该列表还没有视频';

  @override
  String get curatedListEmptySubtitle => '加一些视频开始吧';

  @override
  String get curatedListLoadingVideos => '视频加载中...';

  @override
  String get curatedListFailedToLoad => '列表加载失败';

  @override
  String get curatedListVideoNotAvailable => '视频不可用';

  @override
  String get curatedListActionsTooltip => '列表操作';

  @override
  String get curatedListDeleteConfirmTitle => '删除列表？';

  @override
  String get curatedListDeleteConfirmBody => '这会从中继移除该列表。列表中的视频不会被删除。';

  @override
  String get curatedListDeletedSnack => '已删除列表';

  @override
  String get curatedListDeleteFailed => '删除列表失败';

  @override
  String get peopleListsActionsTooltip => '列表操作';

  @override
  String get listDeleteAction => '删除列表';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => '删除列表？';

  @override
  String get peopleListsDeleteConfirmBody => '这会为所有人移除该列表。列表中的人不会被取消关注。';

  @override
  String get peopleListsDeleteFailed => '删除列表失败';

  @override
  String get commonRetry => '重试';

  @override
  String get commonSomethingWentWrong => '出了点问题';

  @override
  String get commonDelete => '删除';

  @override
  String get commonCancel => '取消';

  @override
  String get commonBack => '返回';

  @override
  String get commonReload => '重新加载';

  @override
  String get commonClose => '关闭';

  @override
  String get commonNotNow => '暂不';

  @override
  String get commonLoading => '加载中';

  @override
  String get videoMetadataEditCoverFailedSnackbar => '封面更新失败，请重试。';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => '封面已更新';

  @override
  String get videoMetadataC2paMissingTitle => '不带内容凭证就发布？';

  @override
  String get videoMetadataC2paMissingBody => '我们没能为该视频添加内容凭证。重新生成再试一次，或者就这样发布。';

  @override
  String get videoMetadataC2paMissingNote => '添加内容凭证需要网络连接。';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      '内容凭证服务没有响应。这不是你的网络问题。';

  @override
  String get videoMetadataC2paMissingRegenerate => '重新生成';

  @override
  String get videoMetadataC2paMissingSkip => '跳过';

  @override
  String get videoMetadataC2paUnavailableTitle => '此版本没有内容凭证';

  @override
  String get videoMetadataC2paUnavailableBody =>
      '这个版本的 Divine 无法在你的视频中嵌入内容凭证。你仍然可以照常发布。';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      '从 Zapstore 或 Google Play 安装 Divine，即可添加内容凭证。';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      '从 App Store 安装 Divine，即可添加内容凭证。';

  @override
  String get videoMetadataAnimatedStickersMissingTitle => '动画未下载成功';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return '无法下载$names的动画。请重试，或继续使用静态版本。';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill => '使用静态版本';

  @override
  String get videoMetadataLooksMissingTitle => '特效未下载成功';

  @override
  String get videoMetadataLooksMissingBody => '无法下载此视频中的一个特效。请重试，或不带该特效继续。';

  @override
  String get videoMetadataLooksMissingLeaveOut => '不带特效继续';

  @override
  String get videoMetadataGenerationFailed => '生成失败';

  @override
  String get videoMetadataTags => '标签';

  @override
  String get videoMetadataExpiration => '有效期';

  @override
  String get videoMetadataExpirationNotExpire => '不过期';

  @override
  String get videoMetadataExpirationOneDay => '1 天';

  @override
  String get videoMetadataExpirationOneWeek => '1 周';

  @override
  String get videoMetadataExpirationOneMonth => '1 个月';

  @override
  String get videoMetadataExpirationOneYear => '1 年';

  @override
  String get videoMetadataExpirationOneDecade => '10 年';

  @override
  String get videoMetadataContentWarnings => '内容警告';

  @override
  String get videoEditorStickers => '贴纸';

  @override
  String get trendingTitle => '热门';

  @override
  String get libraryDeleteConfirm => '删除';

  @override
  String get libraryWebUnavailableHeadline => '请在移动应用中使用作品库';

  @override
  String get libraryWebUnavailableDescription =>
      '草稿和片段都保存在你的设备上，打开手机上的 Divine 就能管理它们。';

  @override
  String get librarySeriesGuideTitle => '系列的使用方法';

  @override
  String get librarySeriesIntro => '你可以把自己的视频放在一个系列里，方便大家按顺序观看。';

  @override
  String get librarySeriesVisibility => '即使还没添加第一集，所有人也都能看到你的系列名称和简介。';

  @override
  String get librarySeriesAddHelp =>
      '按你想要的播放顺序选择你已发布的视频。将视频移到另一个系列后，它就会从原系列中移除。';

  @override
  String get librarySeriesPostHelp => '在“帖子详情”中选择一个系列。草稿只有在发布后才会成为系列中的一集。';

  @override
  String get librarySeriesManageHelp => '点按系列即可编辑详情。从系列中移除某一集后，视频仍会保留在你的个人主页上。';

  @override
  String get librarySeriesOrderHelp =>
      '拖动某一集旁边的六个点来调整位置，然后点按对勾保存更改。第一个视频就是第 1 集。';

  @override
  String get librarySeriesSignIn => '登录后即可创建和管理系列。';

  @override
  String get librarySeriesEdit => '编辑系列';

  @override
  String get libraryNoDraftsForSeries => '没有可添加的草稿';

  @override
  String get librarySeriesAddDrafts => '添加草稿';

  @override
  String get libraryTabDrafts => '草稿';

  @override
  String get libraryTabClips => '片段';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => '来自他人';

  @override
  String get libraryScheduledSectionTitle => '定时';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$time 发布';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => '等待服务器';

  @override
  String get libraryScheduledBadgeFailed => '没发出去';

  @override
  String get libraryScheduledBadgeUploading => '上传中';

  @override
  String get libraryScheduledRemoteTitle => '在其他设备上定时';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return '$title 的更多操作';
  }

  @override
  String get libraryScheduledActionReschedule => '改时间';

  @override
  String get libraryScheduledActionPublishNow => '立即发布';

  @override
  String get libraryScheduledActionRetry => '再试一次';

  @override
  String get libraryScheduledActionCancel => '取消发布';

  @override
  String get libraryScheduledCancelTitle => '要取消这条帖子吗？';

  @override
  String get libraryScheduledCancelMessage => '它会回到你的草稿，什么都不会发布。';

  @override
  String get libraryScheduledCancelConfirm => '好，取消';

  @override
  String get libraryScheduledCancelKeep => '先留着';

  @override
  String get libraryScheduledCancelledSnackbar => '已取消，帖子回到你的草稿了。';

  @override
  String get libraryScheduledRescheduledSnackbar => '已改到新时间。';

  @override
  String get libraryScheduledPublishedNowSnackbar => '已发布。';

  @override
  String get libraryScheduledRetryQueuedSnackbar => '正在重试。';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar => '来不及了，那条已经发出去了。';

  @override
  String get libraryScheduledUnavailableSnackbar => '连不上中继。过一会儿再试。';

  @override
  String get libraryScheduledActionFailedSnackbar => '没成功，再试一次。';

  @override
  String get libraryDeleteSelectedClipsTooltip => '删除选中片段';

  @override
  String get libraryCloseSemanticLabel => '关闭素材库';

  @override
  String get libraryStopSelectingClipsSemanticLabel => '停止选择片段';

  @override
  String get librarySelectClipsSemanticLabel => '选择片段';

  @override
  String get libraryGridSizeLabel => '网格大小';

  @override
  String get libraryDisplayOptionsLabel => '排序和网格大小';

  @override
  String get libraryMoreActionsSemanticLabel => '更多作品库操作';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count列',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => '选择';

  @override
  String get librarySortNewestCreation => '最新创建';

  @override
  String get librarySortOldestCreation => '最早创建';

  @override
  String get librarySortLongestClip => '最长片段';

  @override
  String get librarySortShortestClip => '最短片段';

  @override
  String get librarySortSquareFirst => '方形优先';

  @override
  String get librarySortVerticalFirst => '竖屏优先';

  @override
  String get libraryDeleteClipsWarning => '此操作无法撤销。';

  @override
  String get libraryPreparingVideo => '正在准备视频...';

  @override
  String libraryCreateVideo(int count) {
    return '创作视频 ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个片段',
      one: '1 个片段',
    );
    return '$_temp0已保存到$destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount 个已保存，$failureCount 个失败';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return '保存到$destination失败';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination权限被拒绝';
  }

  @override
  String get libraryGalleryImportLabel => '从相册添加片段';

  @override
  String get libraryGalleryImportExplainerTitle => '找回你的片段';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      '你只能找回用 Divine 相机拍摄的片段。我们会先用 C2PA 逐一验证，确保不会有其他内容进入你的片段库。';

  @override
  String get libraryGalleryImportExplainerButton => '选择片段';

  @override
  String get libraryGalleryImportTitle => '从相册添加';

  @override
  String get libraryGalleryImportItemWaiting => '等待中…';

  @override
  String get libraryGalleryImportItemChecking => '正在检查…';

  @override
  String get libraryGalleryImportItemAdded => '已加入你的片段库';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => '已在你的片段库中';

  @override
  String get libraryGalleryImportItemNotVerified => '无法确认是用 Divine 拍摄的';

  @override
  String get libraryGalleryImportItemCheckUnavailable => '现在无法检查，请稍后再试。';

  @override
  String get libraryGalleryImportDone => '完成';

  @override
  String get librarySaveSelectedClipsTooltip => '将所选片段保存到相册';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个片段在没有证明的情况下保存，因此无法回到你的片段库。',
      one: '1 个片段在没有证明的情况下保存，因此无法回到你的片段库。',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => '详情';

  @override
  String get libraryGallerySaveWarningTitle => '已保存但没有证明';

  @override
  String get libraryGallerySaveWarningIntro =>
      '只有能证明是用 Divine 拍摄的片段才能从相册找回。这些片段的副本保存时没有附带证明。';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      '暂时无法添加证明，可能是因为你当时处于离线状态。重试即可保存一份带证明的副本。';

  @override
  String get libraryGallerySaveWarningStopMotion => '定格动画片段由照片组成，照片无法附带证明。';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      '此版本的 Divine 无法为片段添加证明。';

  @override
  String get libraryGallerySaveWarningNoProof => '这个片段没有证明，Divine 也无法事后添加。';

  @override
  String get libraryGallerySaveWarningSavedWithProof => '已连同证明一起保存';

  @override
  String get libraryGallerySaveSigning => '正在为你的片段添加证明…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '正在保存第 $current 个片段，共 $total 个…',
      one: '正在保存你的片段…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 个片段',
      one: '已删除 1 个片段',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => '撤销';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: '$daysLeft 天后自动删除',
      one: '明天自动删除。',
      zero: '今天自动删除。',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => '草稿加载失败';

  @override
  String get libraryCouldNotLoadClips => '片段加载失败';

  @override
  String get libraryOpenErrorDescription => '打开作品库时出了点问题，你可以重试。';

  @override
  String get libraryNoDraftsYetTitle => '还没有草稿';

  @override
  String get libraryNoDraftsYetSubtitle => '存为草稿的视频会显示在这里';

  @override
  String get libraryNoSavedClipsTitle => '还没有保存的片段';

  @override
  String get libraryNoSavedClipsSubtitle => '你保存的其他人的片段会显示在这里。';

  @override
  String get libraryNoClipsYetTitle => '还没有片段';

  @override
  String get libraryNoClipsYetSubtitle => '你录制的视频片段会显示在这里';

  @override
  String get libraryDraftDeletedSnackbar => '草稿已删除';

  @override
  String get libraryDraftDeleteFailedSnackbar => '删除草稿失败';

  @override
  String get libraryDraftDuplicatedSnackbar => '草稿已复制';

  @override
  String get libraryDraftDuplicateFailedSnackbar => '复制草稿失败';

  @override
  String get libraryDraftInProgressBadge => '进行中';

  @override
  String get libraryDraftActionPost => '发布';

  @override
  String get libraryDraftActionEdit => '编辑';

  @override
  String get libraryDraftActionDuplicate => '创建副本';

  @override
  String get libraryDraftActionConvertToClip => '转换为片段';

  @override
  String get libraryDraftConvertingToClip => '正在转换为片段...';

  @override
  String get libraryDraftConvertedToClipSnackbar => '草稿已转换为片段';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => '转换草稿失败';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      '这份草稿上的文字和贴纸没能准备好。到编辑器里打开，然后再试一次。';

  @override
  String get libraryDraftActionShare => '分享草稿';

  @override
  String libraryDraftShareConfirm(String name) {
    return '向$name发送可编辑的草稿？';
  }

  @override
  String get libraryDraftShareNotice =>
      '你将分享原始片段和编辑记录。对方可以看到你剪掉的部分，也可以编辑、发布或发回自己的副本。';

  @override
  String get libraryDraftShareFailed => '无法发送草稿。';

  @override
  String get libraryDraftShareTooLarge => '草稿太大，无法发送。';

  @override
  String get dmSharedDraft => '已分享的草稿';

  @override
  String get dmOpenDraft => '导入并编辑';

  @override
  String get dmDraftImportFailed => '无法导入草稿。';

  @override
  String get libraryDraftSent => '草稿已发送';

  @override
  String get libraryDraftActionDelete => '删除草稿';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title（副本 $number）';
  }

  @override
  String get libraryDeleteDraftTitle => '删除草稿';

  @override
  String libraryDeleteDraftMessage(String title) {
    return '确定要删除“$title”吗？';
  }

  @override
  String get libraryDeleteClipTitle => '删除片段';

  @override
  String get libraryDeleteClipMessage => '确定要删除这个片段吗？';

  @override
  String get libraryDeleteClipTrashNote => '片段会先进入回收站，你仍然可以恢复它。';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get libraryRecordVideo => '录制视频';

  @override
  String videoClipSemanticLabel(String duration) {
    return '视频片段，$duration 秒';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return '已归档。$label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return '尚未保存到你的相册。$label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return '已保存到你的相册，但没有内容凭证。$label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return '定格动画片段，$frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return '已选中，第 $position 个';
  }

  @override
  String get videoClipSemanticValueNotSelected => '未选中';

  @override
  String get videoClipSemanticHintDisabled => '已禁用';

  @override
  String get videoClipSemanticHintSelect => '点按选择';

  @override
  String get videoClipSemanticHintDeselect => '点按取消选择';

  @override
  String get videoClipSemanticHintPreview => '点按预览';

  @override
  String get routerInvalidCreator => '无效的创作者';

  @override
  String get routerInvalidHashtagRoute => '无效的话题标签路由';

  @override
  String get categoryGalleryCouldNotLoadVideos => '视频加载失败';

  @override
  String get categoryGalleryNoVideosInCategory => '该分类下还没有视频';

  @override
  String get categoryGallerySortOptionsLabel => '分类排序选项';

  @override
  String get categoryGallerySortHot => '最热';

  @override
  String get categoryGallerySortNew => '最新';

  @override
  String get categoryGallerySortClassic => '经典';

  @override
  String get categoryGallerySortForYou => '为你推荐';

  @override
  String get categoriesCouldNotLoadCategories => '分类加载失败';

  @override
  String get categoriesNoCategoriesAvailable => '暂无分类';

  @override
  String get notificationsEmptyTitle => '还没有动态';

  @override
  String get notificationsEmptySubtitle => '当有人与你的内容互动时，会显示在这里';

  @override
  String get appsPermissionsTitle => '集成权限';

  @override
  String get appsPermissionsRevoke => '撤销';

  @override
  String get appsPermissionsEmptyTitle => '没有已保存的集成权限';

  @override
  String get appsPermissionsEmptySubtitle => '当你记住某个访问授权后，已批准的集成会显示在这里。';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName 请求你的批准';
  }

  @override
  String get nostrAppPermissionDescription => '该应用正在通过 Divine 的审核沙箱请求访问权限。';

  @override
  String get nostrAppPermissionOrigin => '来源';

  @override
  String get nostrAppPermissionMethod => '方法';

  @override
  String get nostrAppPermissionCapability => '能力';

  @override
  String get nostrAppPermissionEventKind => '事件类型';

  @override
  String get nostrAppPermissionAllow => '允许';

  @override
  String get appsDetailDefaultTitle => '集成应用';

  @override
  String get appsDetailNotFoundTitle => '找不到集成';

  @override
  String get appsDetailNotFoundSubtitle => '该已批准的集成在 Divine 中已不可用。';

  @override
  String get appsDetailHowItWorksTitle => '工作原理';

  @override
  String get appsDetailHowItWorksBody =>
      '这是一个获准在 Divine 内运行的第三方应用。Divine 只授予经过审核的能力，并阻止其跳出已批准的来源。';

  @override
  String get appsDetailAboutTitle => '关于';

  @override
  String get appsDetailPrimaryOriginTitle => '主要来源';

  @override
  String get appsDetailApprovedOriginsTitle => '已批准的来源';

  @override
  String get appsDetailCapabilitiesTitle => '可用能力';

  @override
  String get appsDetailAskBeforeTitle => '使用前询问';

  @override
  String get appsDetailOpenButton => '打开集成';

  @override
  String get appsDetailNoneDeclared => '尚未声明';

  @override
  String get appsDirectoryTitle => '集成应用';

  @override
  String get appsDirectoryIntroTitle => '已批准的第三方应用';

  @override
  String get appsDirectoryIntroBody => '获准在 Divine 内运行的第三方应用';

  @override
  String get appsDirectoryErrorTitle => '集成应用加载失败';

  @override
  String get appsDirectoryErrorSubtitle => '下拉重试已批准的集成。';

  @override
  String get appsDirectoryEmptyTitle => '还没有已批准的集成';

  @override
  String get appsDirectoryEmptySubtitle => '随着 Divine 引入更多第三方应用，已批准的应用会显示在这里。';

  @override
  String get appsDirectoryRefresh => '刷新';

  @override
  String get appsDirectoryUnsupportedTitle => '集成应用在 Divine 移动版中运行';

  @override
  String get appsDirectoryUnsupportedSubtitle => '已批准的集成目前仅在移动端可用。';

  @override
  String get appsSandboxUnavailableTitle => '集成不可用';

  @override
  String get appsSandboxUnavailableBody =>
      '请从“集成应用”标签页打开已批准的集成，Divine 才能应用正确的访问策略。';

  @override
  String get appsSandboxLoadingTitle => '正在加载集成';

  @override
  String get appsSandboxLoadingSubtitle => '启动前正在检查该集成是否已获批准。';

  @override
  String get appsSandboxBlockedTitle => '为安全起见已阻止';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return '该集成试图跳出其已批准的来源。\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => '帖子链接已复制到剪贴板';

  @override
  String get shareCopiedEventJson => 'Nostr 事件 JSON 已复制到剪贴板';

  @override
  String get shareCopiedEventId => 'Nostr 事件 ID 已复制到剪贴板';

  @override
  String get authHeroTaglineAuthentic => '真实的瞬间。';

  @override
  String get authHeroTaglineHuman => '人类的创造力。';

  @override
  String get keyImportFailedToImport => '导入密钥或连接 bunker 失败';

  @override
  String get keyImportInvalidBunkerUrl => '无效的 bunker URL';

  @override
  String get keyImportInvalidFormat =>
      '格式无效。请使用 nsec...、hex、ncryptsec1... 或 bunker://...';

  @override
  String get keyImportInvalidNsecFormat => 'nsec 格式无效，应为 63 个字符';

  @override
  String get keyImportKeyFieldLabel => '私钥或 bunker URL';

  @override
  String get keyImportKeyRequired => '请输入你的私钥或 bunker URL';

  @override
  String get keyImportPasswordRequired => '请输入该加密密钥的密码';

  @override
  String get keyImportSecurityWarningBody => '千万不要把私钥分享给任何人。它能完全控制你的 Nostr 身份。';

  @override
  String get keyImportSecurityWarningTitle => '保管好你的私钥！';

  @override
  String get keyImportSubtitle => '用你的私钥或 bunker URL 导入已有的 Nostr 身份。';

  @override
  String get keyImportTitle => '导入你的\nNostr 身份';

  @override
  String get commentAuthorYouIndicator => '你';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return '查看 $name 的主页';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => '删除评论';

  @override
  String get commentOptionsEditSemanticLabel => '编辑评论';

  @override
  String get commentOptionsFlagContentLabel => '标记内容';

  @override
  String get commentOptionsFlagContentSemanticLabel => '标记此内容';

  @override
  String get commentOptionsTitle => '选项';

  @override
  String get commentsEmptyClassicVineMessage => '我们还在从存档中导入旧评论，还没准备好。';

  @override
  String get commentsEmptyClassicVineTitle => '经典 Vine';

  @override
  String get commentsInputEditingLabel => '编辑中';

  @override
  String get commentsInputSemanticHint => '添加评论';

  @override
  String get commentsInputSemanticHintEdit => '编辑评论';

  @override
  String get commentsInputSemanticHintReply => '添加回复';

  @override
  String get commentsInputSemanticLabel => '评论输入框';

  @override
  String get commentsInputSemanticLabelEdit => '编辑输入框';

  @override
  String get commentsInputSemanticLabelReply => '回复输入框';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return '查看 $displayName 的主页';
  }

  @override
  String get classicsEmptyDescription => '经典存档正在加载';

  @override
  String get classicsEmptyTitle => '没有找到经典内容';

  @override
  String get classicsErrorTitle => '经典内容加载失败';

  @override
  String get classicsUnavailableDescription => '只有连接 Funnelcake 中继时才能查看经典内容。';

  @override
  String get classicsUnavailableSettingsHint =>
      '在设置中切换到支持 Funnelcake 的中继，即可访问经典存档。';

  @override
  String get classicsUnavailableTitle => '经典内容不可用';

  @override
  String get hashtagFeedEmptySubtitle => '做第一个用这个话题标签发视频的人！';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return '没有找到 #$hashtag 的视频';
  }

  @override
  String get hashtagFeedLoadingSubtitle => '可能需要一会儿';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return '正在加载 #$hashtag 的视频...';
  }

  @override
  String get hashtagInputHint => '添加话题标签... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => '过会儿再来看看新内容';

  @override
  String get newDivinersTabEmptyTitle => '“新 Diviners”里还没有内容';

  @override
  String get latestVideosTabEmptyTitle => '“最近”里还没有内容';

  @override
  String get popularVideosContextTitle => '热门视频';

  @override
  String get popularVideosEmptySubtitle => '过会儿再来看看新内容';

  @override
  String get popularVideosEmptyTitle => '“热门视频”里还没有内容';

  @override
  String get popularVideosErrorTitle => '热门视频加载失败';

  @override
  String get popularVideosFeedSourceLabel => '热门信息流来源';

  @override
  String get trendingHashtagsLoading => '话题标签加载中...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return '查看标记了 $hashtag 的视频';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return '视频作者：$name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return '视频简介：$description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine 的愿景是给你真正的算法选择权。你不必被困在单一的黑盒算法里，而是可以在多种推荐方式中自由选择：';

  @override
  String get forYouAlgorithmChoiceChronological => '你关注的创作者按时间排序的时间线';

  @override
  String get forYouAlgorithmChoiceClosing =>
      '这把注意力的控制权交还给你，而不是交给平台。你应该知道你的信息流是怎么来的，并且随时可以换。';

  @override
  String get forYouAlgorithmChoiceCustomFeeds => '社区创建的主题自定义信息流，比如音乐、喜剧或艺术';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed => '个性化“为你推荐”信息流';

  @override
  String get forYouAlgorithmChoiceTitle => '你的算法，你做主';

  @override
  String get forYouAlgorithmChoiceTrending => '热门和流行内容';

  @override
  String get forYouAlgorithmCommentsDescription => '强信号——你愿意花心思回应';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine 会留意你与内容的互动方式，以此了解你的喜好。你每看一个视频、点一个回应、留一条评论、转发一次，系统都会记下来。';

  @override
  String get forYouAlgorithmHowItWorksTitle => '工作原理';

  @override
  String get forYouAlgorithmInteractionsIntro => '不同的行为代表不同程度的兴趣：';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      '如果你还没有积累观看历史，我们会混合展示当前热门和最新上传的内容，给你一个很好的探索起点。';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      '随着你观看、点赞和互动，推荐会逐渐变得更懂你。慢慢地，你的“为你推荐”会出现一些你自己可能永远发现不了的创作者。';

  @override
  String get forYouAlgorithmNewToDivineTitle => '刚来 Divine？';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      '我们正在构建一个开放系统：开发者可以实现自己的算法，你可以选择用哪一个——或者干脆不用。';

  @override
  String get forYouAlgorithmOpenSourceTitle => '开源且透明';

  @override
  String get forYouAlgorithmReactionsDescription => '中等信号——快速表达喜欢';

  @override
  String get forYouAlgorithmReactionsTitle => '回应';

  @override
  String get forYouAlgorithmRepostsDescription => '最强信号——分享给你的粉丝是最有力的推荐';

  @override
  String get forYouAlgorithmSubtitle => '由开源推荐引擎 Gorse 驱动';

  @override
  String get forYouAlgorithmTitle => 'Divine 算法';

  @override
  String get forYouAlgorithmViewsDescription => '弱信号——表示基本兴趣';

  @override
  String get forYouEmptyDescription => '多看多点赞一些视频，就能获得个性化推荐。';

  @override
  String get forYouEmptyTitle => '还没有推荐';

  @override
  String get forYouErrorTitle => '推荐加载失败';

  @override
  String get forYouUnavailableDescription => '个性化推荐需要连接 Funnelcake。';

  @override
  String get forYouUnavailableTitle => '“为你推荐”不可用';

  @override
  String get inboxConversationOptionsLabel => '选项';

  @override
  String get inboxConversationViewProfileButton => '查看主页';

  @override
  String get inboxMessageRequestsEmpty => '没有消息请求';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '消息请求，$count 条未读',
      zero: '消息请求',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => '消息请求';

  @override
  String get inboxMessagesTab => '消息';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayName 的消息请求';
  }

  @override
  String get inboxRequestTileSubtitle => '发来了消息请求';

  @override
  String get inboxRequestsMarkAllRead => '将所有请求标为已读';

  @override
  String get inboxRequestsRemoveAll => '移除所有请求';

  @override
  String get messageRequestDeclineAndRemoveButton => '拒绝并移除';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return '已拒绝 $displayName 的请求';
  }

  @override
  String get messageRequestLoadFailed => '无法加载此请求。';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count 位粉丝';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count 个视频';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条消息',
      one: '1 条消息',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => '查看消息';

  @override
  String get messageRequestViewProfileButton => '查看主页';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName 想给你发消息，TA 发送了$messageText。';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return '这个群组想给你发消息，他们发送了$messageText。';
  }

  @override
  String get messageRequestGroupMembersHeading => '群组成员';

  @override
  String get deleteAccountAccountChanged =>
      '你切换了账号，因此没有删除任何内容。请为要删除的账号重新打开删除流程。';

  @override
  String get deleteAccountConfirmDeletePrompt => '请输入以下内容确认：';

  @override
  String get deleteAccountConfirmUsernamePrompt => '请输入你的用户名确认：';

  @override
  String get deleteAccountConfirmationHint => '输入 DELETE';

  @override
  String get deleteAccountConfirmationHintUsername => '输入你的用户名';

  @override
  String get deleteAccountDeleteAllContentButton => '删除所有内容';

  @override
  String get accountDeletionRecoveryTitle => '正在删除你的账号';

  @override
  String get accountDeletionRecoveryBody => '我们没能完成账号删除。你的用户名仍为你保留，还可以找回。';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => '找回我的用户名';

  @override
  String get accountDeletionProcessingBody =>
      '删除账号最多可能需要一天。处理完成前，你可以关闭应用或使用其他账号。';

  @override
  String get accountDeletionOverdueBody => '删除账号所需时间比预期更长。请联系客服，我们会帮你完成。';

  @override
  String get accountDeletionOtherAccountPending =>
      '此设备上另一个账号的删除仍在处理中。请等待处理完成后再删除此账号。';

  @override
  String get accountDeletionCancellingBody => '我们正在取消你的删除请求。离开此页面前请再确认一次。';

  @override
  String get accountDeletionRecoveryFailed => '我们还没能找回你的用户名。请检查网络连接后重试。';

  @override
  String get accountDeletionUsernameRestored => '你的用户名已找回，你的账号未被删除。';

  @override
  String get accountDeletionRecoveryStatusFailed => '我们无法查询你的删除状态。请检查网络连接后重试。';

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
  String get deleteAccountDeletionUnavailable => '账号删除功能目前不可用。未删除任何内容。';

  @override
  String get deleteAccountDeletionIncomplete => '我们没能完成账号删除，请重试。';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ 最终确认';

  @override
  String get deleteAccountKeyDeletionWarning =>
      '删除请求已发送，但你的密钥可能未从此设备完全移除。前往“设置 → Nostr 密钥 → 移除密钥”重试。';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      '删除请求已发送且你已退出登录，但部分本地数据无法从此设备移除。';

  @override
  String get deleteAccountPreparingDeletion => '正在准备删除...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total 个事件';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      '这会从此设备移除此账号的本地登录，不会删除你的 Divine 账号或 Nostr 身份。\n\n你的草稿和片段仍会为此账号保存在此设备上。如果这是最后一个本地账号，你将回到登录页。';

  @override
  String get deleteAccountRemoveKeysConfirm => '从设备移除';

  @override
  String get deleteAccountRemoveKeysTitle => '从此设备移除此账号？';

  @override
  String get deleteAccountReauthRequired => '请重新登录后再删除账号。目前还没有删除任何内容。';

  @override
  String get deleteAccountServerDeletionFailed =>
      '你的帖子删除请求已发送，但我们没能完成账号删除。请稍后再试。';

  @override
  String get deleteAccountSuccess =>
      '你的 Divine 账号已删除。我们已为你的 Nostr 帖子发送删除请求，但部分中继、客户端或缓存可能仍会保留副本。';

  @override
  String get deleteAccountSuccessContentUnverified => '账号删除已请求。部分已有帖子无法逐一确认删除。';

  @override
  String get deleteAccountWarningBody =>
      '这会为你的账号和内容发送删除请求，尽可能删除你的 Divine 账号，并在此设备上退出登录。部分中继、客户端和搜索索引可能保留副本。其他已登录设备会保持登录，直到你在那些设备上移除密钥。此账号保存在此设备上的草稿和片段将被删除。';

  @override
  String get findPeopleNoContacts => '没有找到联系人。\n开始关注一些人，他们就会出现在这里。';

  @override
  String get geoBlockedCityLabel => '城市';

  @override
  String get geoBlockedCountryLabel => '国家/地区';

  @override
  String get geoBlockedDefaultReason => '受当地法规限制，该服务在你所在地区不可用。';

  @override
  String get geoBlockedLegalNotice => '我们尊重你当地的法律法规。此限制基于你的 IP 地址所在地。';

  @override
  String get geoBlockedRegionLabel => '地区';

  @override
  String get geoBlockedTitle => '服务不可用';

  @override
  String get uploadFailureSheetRetryingSnackbar => '正在重试上传…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => '存为草稿';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => '已存为草稿';

  @override
  String get uploadFailureSheetTitle => '上传失败';

  @override
  String get uploadFailureSheetTryAgainButton => '再试一次';

  @override
  String get videoEditorAudioImportAudio => '导入音频';

  @override
  String get videoEditorAudioImportFailed => '音频导入失败。';

  @override
  String get publishErrorNotSignedIn => '请登录后再发布视频。';

  @override
  String get publishErrorNoRetry => '没有可重试的上传。';

  @override
  String get publishErrorNoInternet => '没有网络连接。请检查 Wi-Fi 或移动数据后重试。';

  @override
  String get publishErrorServerUnreachable => '连不上服务器，请稍后再试。';

  @override
  String get publishErrorTimeout => '上传超时。试试更好的网络，或更小一点的视频。';

  @override
  String get publishErrorTls => '安全连接失败。检查你的网络——公共 Wi-Fi 可能会阻止上传。';

  @override
  String publishErrorServerNotFound(String serverName) {
    return '媒体服务器（$serverName）不可用。你可以在设置中换一个。';
  }

  @override
  String get publishErrorFileTooLarge => '视频文件对服务器来说太大了。试试剪辑一下或降低画质。';

  @override
  String publishErrorServerInternalError(String serverName) {
    return '媒体服务器（$serverName）内部出错。你可以在设置中换一个。';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return '媒体服务器（$serverName）暂时宕机。请稍后再试，或在设置中换一个。';
  }

  @override
  String get publishErrorForbidden => '你没有权限上传到该服务器。';

  @override
  String get publishErrorFileNotFound => '找不到视频文件，可能已被删除。请重新录制后再试。';

  @override
  String get publishErrorLowStorage => '设备存储空间不足。清理一些空间后再试。';

  @override
  String get publishErrorThumbnailFailed => '视频已上传，但缩略图没能准备好。请重试。';

  @override
  String get publishErrorNostrPublishFailed => '视频已上传，但帖子没能发布。请检查你的中继设置后重试。';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      '视频已上传，但这段音频未开放二次使用。换一段音频再发布吧。';

  @override
  String get publishErrorInterrupted => '上传被中断。要重试吗？';

  @override
  String get publishErrorAccountChanged => '这个视频属于另一个账号。切回那个账号才能发布。';

  @override
  String get publishErrorScheduleRejected => '中继没能把这条帖子留到稍后发布。换个时间，或者现在就发。';

  @override
  String get publishErrorGeneric => '出了点问题，请重试。';

  @override
  String get publishErrorSeriesEpisodeNotAdded => '这一集已发布，但还没加入你的系列。请重试以添加。';

  @override
  String get publishErrorRateLimited => '现在上传太多了。等一会儿再试。';

  @override
  String get publishErrorUploadSessionExpired => '你的上传会话已过期，请重试。';

  @override
  String get publishErrorPermissionDenied => 'Divine 没有上传权限。请在设置中检查应用权限后重试。';

  @override
  String get publishErrorOutOfMemory => '设备内存不足。关掉一些应用后再试。';

  @override
  String get publishErrorOverlaysUnavailable =>
      '这份草稿上的文字和贴纸没能准备好。到编辑器里打开，然后重新发布。';

  @override
  String get publishErrorQuestionStickerRestricted =>
      '你的账号不能发布提问贴纸，因为回答会以私信形式发来。请移除它，然后重新发布。';

  @override
  String get publishErrorRsvpStickerRestricted => '你的账号不能发布活动贴纸。请移除它，然后重新发布。';

  @override
  String get publishErrorTooManyDetachedClips =>
      '你的设备无法一次导出这么多已分离的片段。把其中几个放回时间线后再试。';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      '你的设备无法一次导出这么多已分离的片段。在编辑器里打开草稿，把其中几个放回时间线，然后重新发布。';

  @override
  String get publishErrorUnknownServer => '未知服务器';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return '筛选：$filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return '没有找到“$query”的结果';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return '查看标记了 $tag 的视频';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return '声音：$soundName，来自 $creatorName。点按查看声音详情。';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return '$creatorName 的原声。点按使用这个声音。';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return '声音：$soundName，来自 $creatorName。点按查看详情。';
  }

  @override
  String get soundDetailLoadError => '声音加载失败，请重试。';

  @override
  String get soundDetailNotFoundMessage => '找不到这个声音';

  @override
  String get soundDetailNotFoundTitle => '找不到声音';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 循环 $count 次';
  }

  @override
  String get originalSoundUnavailableBody => '该视频的音频不可单独使用。';

  @override
  String originalSoundByCreator(String creatorName) {
    return '原声 - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      '这个人发过一条原版 Vine，被 Divine 在存档里找到了。这不是账号认证徽章。';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => '个人资料对勾';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine 把这个对勾给团队账号。它与 NIP-05、已验证的账号链接和 OG Viner 状态无关。';

  @override
  String get unfollowConfirmButton => '取消关注';

  @override
  String get videoClipSaveFailed => '片段保存失败';

  @override
  String videoClipSaveTo(String destination) {
    return '保存到$destination';
  }

  @override
  String get videoClipDelete => '删除片段';

  @override
  String get bugReportSendReport => '发送报告';

  @override
  String get supportSubjectRequiredLabel => '主题 *';

  @override
  String get supportPublicSubmissionTitle => '公开的 GitHub 帖子';

  @override
  String get supportPublicSubmissionMessage =>
      '你在这里写的内容会连同手机型号和应用版本等基本设备信息一起发布到 GitHub，方便团队在我们的公开仓库中处理问题。你的账号和应用的诊断日志会保密，只有我们的支持团队可以查看。请不要填写任何你不希望公开的内容。';

  @override
  String get supportRequiredHelper => '必填';

  @override
  String get supportFieldLimitReached => '已达到最大长度。超出的部分未被添加。';

  @override
  String get bugReportSubjectHint => '简要概括问题';

  @override
  String get bugReportDescriptionRequiredLabel => '发生了什么？*';

  @override
  String get bugReportDescriptionHint => '描述你遇到的问题';

  @override
  String get bugReportStepsLabel => '复现步骤';

  @override
  String get bugReportStepsHint => '1. 打开...\n2. 点击...\n3. 出现错误';

  @override
  String get bugReportExpectedBehaviorLabel => '预期行为';

  @override
  String get bugReportExpectedBehaviorHint => '本来应该发生什么？';

  @override
  String get bugReportDiagnosticsNotice => '设备信息和日志会自动附上。';

  @override
  String get bugReportProfileHoldTip => '快捷方式：当底部栏显示时，长按你的头像，就能在任意页面报告 Bug。';

  @override
  String get bugReportSuccessMessage => '谢谢！我们已收到你的报告，会用它来把 Divine 做得更好。';

  @override
  String get bugReportAttachImages => '附加图片';

  @override
  String bugReportImagesCount(int count, int max) {
    return '已选 $count/$max 张图片';
  }

  @override
  String get bugReportRemoveImage => '移除图片';

  @override
  String get bugReportUploadFailed => '所选图片上传失败。重试，或不带图片发送报告。';

  @override
  String get bugReportSendFailed => 'Bug 报告发送失败，请稍后再试。';

  @override
  String get featureRequestSendRequest => '发送请求';

  @override
  String get featureRequestSubjectHint => '简要概括你的想法';

  @override
  String get featureRequestDescriptionRequiredLabel => '你想要什么功能？*';

  @override
  String get featureRequestDescriptionHint => '描述你想要的功能';

  @override
  String get featureRequestUsefulnessLabel => '它会有什么用？';

  @override
  String get featureRequestUsefulnessHint => '说明这个功能会带来什么好处';

  @override
  String get featureRequestWhenLabel => '你会在什么时候用到它？';

  @override
  String get featureRequestWhenHint => '描述一下它会帮上忙的场景';

  @override
  String get featureRequestSuccessMessage => '谢谢！我们已收到你的功能建议，会认真评估。';

  @override
  String get featureRequestSendFailed => '功能建议发送失败，请稍后再试。';

  @override
  String get notificationFollowBack => '回关';

  @override
  String get followingTitle => '关注';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName 的关注';
  }

  @override
  String get followingFailedToLoadList => '关注列表加载失败';

  @override
  String get followingEmptyTitle => '还没有关注任何人';

  @override
  String get followersTitle => '粉丝';

  @override
  String followersTitleForName(String displayName) {
    return '$displayName 的粉丝';
  }

  @override
  String get followersFailedToLoadList => '粉丝列表加载失败';

  @override
  String get followersEmptyTitle => '还没有粉丝';

  @override
  String get followersUpdateFollowFailed => '更新关注状态失败，请重试。';

  @override
  String get followersSortSemanticLabel => '排序粉丝';

  @override
  String get followingSortSemanticLabel => '排序关注';

  @override
  String get followSortTitle => '排序方式';

  @override
  String get followSortSmart => '智能';

  @override
  String get followSortNewest => '最新优先';

  @override
  String get followSortOldest => '最早优先';

  @override
  String get newMessageTitle => '新消息';

  @override
  String get newMessageFindPeople => '找人';

  @override
  String get newMessageNoContacts => '没有找到联系人。\n关注一些人，他们就会出现在这里。';

  @override
  String get newMessageNoUsersFound => '没有找到用户';

  @override
  String get newMessageNewGroup => '新建群聊';

  @override
  String get newMessageStartChat => '开始聊天';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已达上限：算上你最多 $count 人。',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => '账号不可用';

  @override
  String get userNotAvailableBody => '该账号暂时不可用。';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings => '设置保存失败，请重试。';

  @override
  String get blossomValidServerUrl => '请输入有效的服务器 URL（如 https://blossom.band）';

  @override
  String get blossomSettingsSaved => 'Blossom 设置已保存';

  @override
  String get blossomSaveTooltip => '保存';

  @override
  String get blossomAboutTitle => '关于 Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom 是一个去中心化的媒体存储协议，你可以把视频上传到任何兼容的服务器。默认情况下，视频会上传到 Divine 的 Blossom 服务器。开启下方选项即可改用自定义服务器。';

  @override
  String get blossomUseCustomServer => '使用自定义 Blossom 服务器';

  @override
  String get blossomCustomServerEnabledSubtitle => '视频将上传到你的自定义 Blossom 服务器';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      '你的视频当前上传到 Divine 的 Blossom 服务器';

  @override
  String get blossomCustomServerUrl => '自定义 Blossom 服务器 URL';

  @override
  String get blossomCustomServerHelper => '输入你的自定义 Blossom 服务器 URL';

  @override
  String get blossomPopularServers => '热门 Blossom 服务器';

  @override
  String get blossomServerUrlMustUseHttps => 'Blossom 服务器 URL 必须使用 https://';

  @override
  String get blueskyFailedToUpdateCrosspost => '跨平台发布设置更新失败';

  @override
  String get blueskySignInRequired => '登录后即可管理 Bluesky 设置';

  @override
  String get blueskyPublishVideos => '发布视频到 Bluesky';

  @override
  String get blueskyEnabledSubtitle => '你的视频将发布到 Bluesky';

  @override
  String get blueskyDisabledSubtitle => '你的视频不会发布到 Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle => '你以前的视频也会发布';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      '开启后，Divine 会开始把你的旧视频发送到 Bluesky，从最早的视频开始，不会急着用完每日限额。';

  @override
  String get blueskyHandle => 'Bluesky 用户名';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => '状态';

  @override
  String get blueskyStatusReady => '账号已就绪';

  @override
  String get blueskyStatusPending => '账号配置中...';

  @override
  String get blueskyStatusFailed => '账号配置失败';

  @override
  String get blueskyStatusDisabled => '账号已禁用';

  @override
  String get blueskyStatusNotLinked => '未关联 Bluesky 账号';

  @override
  String get blueskyUsernameRequired => '发布到 Bluesky 前，请先设置 divine.video 用户名';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      '发布到 Bluesky 需要一个已注册的 username.divine.video 用户名。';

  @override
  String get blueskyUsernameSyncPending =>
      '你的 Divine 用户名已注册。我们正在将其关联到 Bluesky——请稍后再试。';

  @override
  String get blueskyStatusUnavailableRetry => '无法检查你的 Divine 用户名，请重试。';

  @override
  String get blueskySetUpHandle => '去设置';

  @override
  String get blueskyTemporarilyUnavailable => 'Bluesky 发布暂时不可用，请稍后再试。';

  @override
  String get searchSomethingWentWrong => '出了点问题';

  @override
  String get searchTryAgain => '再试一次';

  @override
  String get searchForLists => '搜索列表';

  @override
  String get searchFindCuratedVideoLists => '寻找策划的视频列表';

  @override
  String get searchEnterQuery => '输入搜索内容';

  @override
  String get searchDiscoverSomethingInteresting => '发现点有意思的东西';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => '用户';

  @override
  String get searchPeopleLoadingLabel => '正在加载用户结果';

  @override
  String get searchTagsSectionHeader => '标签';

  @override
  String get searchTagsLoadingLabel => '正在加载标签结果';

  @override
  String get searchVideosSectionHeader => '视频';

  @override
  String get searchVideosLoadingLabel => '正在加载视频结果';

  @override
  String get searchVideosSortOptionsLabel => '视频结果排序';

  @override
  String get searchVideosSortTrending => '最热';

  @override
  String get searchVideosSortLoops => '循环最多';

  @override
  String get searchVideosSortEngagement => '互动最多';

  @override
  String get searchVideosSortRecent => '最新';

  @override
  String get searchListsSectionHeader => '列表';

  @override
  String get searchListsLoadingLabel => '正在加载列表结果';

  @override
  String get cameraAgeRestriction => '你必须年满 16 岁才能创作内容';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker 中继必须使用 wss://（仅 localhost 允许 ws://）';

  @override
  String get timeNow => '刚刚';

  @override
  String timeShortMinutes(int count) {
    return '$count分钟';
  }

  @override
  String timeShortHours(int count) {
    return '$count小时';
  }

  @override
  String timeShortDays(int count) {
    return '$count天';
  }

  @override
  String timeShortWeeks(int count) {
    return '$count周';
  }

  @override
  String timeShortMonths(int count) {
    return '$count个月';
  }

  @override
  String timeShortYears(int count) {
    return '$count年';
  }

  @override
  String get timeVerboseNow => '刚刚';

  @override
  String timeAgo(String time) {
    return '$time前';
  }

  @override
  String get timeToday => '今天';

  @override
  String get timeYesterday => '昨天';

  @override
  String get timeJustNow => '刚刚';

  @override
  String timeMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String get draftTimeJustNow => '刚刚';

  @override
  String get contentLabelNudity => '裸露';

  @override
  String get contentLabelSexualContent => '性内容';

  @override
  String get contentLabelPornography => '色情内容';

  @override
  String get contentLabelGraphicMedia => '引人不适画面';

  @override
  String get contentLabelViolence => '暴力';

  @override
  String get contentLabelSelfHarm => '自残/自杀';

  @override
  String get contentLabelDrugUse => '药物滥用';

  @override
  String get contentLabelAlcohol => '酒精';

  @override
  String get contentLabelTobacco => '烟草/吸烟';

  @override
  String get contentLabelGambling => '赌博';

  @override
  String get contentLabelProfanity => '粗口';

  @override
  String get contentLabelHateSpeech => '仇恨言论';

  @override
  String get contentLabelHarassment => '骚扰';

  @override
  String get contentLabelFlashingLights => '闪烁灯光';

  @override
  String get contentLabelAiGenerated => 'AI 生成';

  @override
  String get contentLabelDeepfake => '深度伪造';

  @override
  String get contentLabelSpam => '垃圾信息';

  @override
  String get contentLabelScam => '诈骗/欺诈';

  @override
  String get contentLabelSpoiler => '剧透';

  @override
  String get contentLabelMisleading => '误导性内容';

  @override
  String get contentLabelSensitiveContent => '敏感内容';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName 点赞了你的视频';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName 点赞了一个标记了你的视频';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName 点赞了你的评论';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName 点赞了你的评论';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName 评论了你的视频';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName 开始关注你';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName 提到了你';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName 转发了你的视频';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName 发布了新视频';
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
      other: '你的 $count 个 vine',
      one: '你的 vine',
    );
    return '$actorName 将$_temp0添加到了 $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName 回复了你的评论';
  }

  @override
  String get notificationAndConnector => '和';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另外 $count 人',
      one: '另外 1 人',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => '你有一个新的更新';

  @override
  String get commentReplyToPrefix => '回复:';

  @override
  String get commentsErrorLoadFailed => '评论加载失败';

  @override
  String get commentsErrorNotAuthenticatedComment => '请登录后再评论';

  @override
  String get commentsErrorPostCommentFailed => '评论发布失败';

  @override
  String get commentsErrorPostReplyFailed => '回复发布失败';

  @override
  String get commentsErrorEditFailed => '评论编辑失败';

  @override
  String get commentsErrorNotAuthenticatedInteract => '请登录后再互动';

  @override
  String get commentsErrorVoteFailed => '评论投票失败';

  @override
  String get commentsErrorBlockFailed => '屏蔽用户失败';

  @override
  String get commentsErrorDeleteFailed => '评论删除失败';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条评论',
      one: '$count 条评论',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '$count 条新评论';
  }

  @override
  String get commentsVideoReplyPending => '发布中…';

  @override
  String get commentsVideoReplyPendingSemanticLabel => '正在发布你的视频回复';

  @override
  String get commentsSortRecent => '最新';

  @override
  String get commentsSortTop => '最热';

  @override
  String get commentsSortSemanticLabel => '评论排序';

  @override
  String get commentsHiddenToggleSemanticLabel => '显示已隐藏的评论';

  @override
  String get commentsHiddenNotice => '创作者有意隐藏了这些评论。';

  @override
  String get commentsHiddenNoticeOwner =>
      '这些评论是你在 Divine 中隐藏的。其他应用和网站仍可能显示它们，如有有害内容请举报。';

  @override
  String get commentHiddenReportPrompt => '要同时举报这条评论吗？';

  @override
  String get commentHiddenReportAction => '举报';

  @override
  String get commentHiddenByCreator => '已被创作者隐藏';

  @override
  String get commentHiddenByYou => '已被你隐藏';

  @override
  String get commentOptionsHideLabel => '隐藏评论';

  @override
  String get commentOptionsHideSemanticLabel => '在你的视频上隐藏这条评论';

  @override
  String get commentOptionsShowLabel => '显示评论';

  @override
  String get commentOptionsShowSemanticLabel => '在你的视频上重新显示这条评论';

  @override
  String get commentsErrorModerationFailed => '无法更新已隐藏的评论。请重试。';

  @override
  String get commentReply => '回复';

  @override
  String get commentReplySemanticLabel => '回复评论';

  @override
  String get commentUpvoteLabel => '顶这条评论';

  @override
  String get commentRemoveUpvoteLabel => '取消顶';

  @override
  String get commentDownvoteLabel => '踩这条评论';

  @override
  String get commentRemoveDownvoteLabel => '取消踩';

  @override
  String get commentsInputHint => '说点什么...';

  @override
  String get commentsInputHintEdit => '编辑评论...';

  @override
  String get commentsEmptyTitle => '还没有评论';

  @override
  String get commentsEmptySubtitle => '来开个头吧！';

  @override
  String get draftUntitled => '未命名';

  @override
  String get contentWarningNone => '无';

  @override
  String get textBackgroundNone => '无';

  @override
  String get textBackgroundSolid => '纯色';

  @override
  String get textBackgroundHighlight => '高亮';

  @override
  String get textBackgroundTransparent => '透明';

  @override
  String get textAlignLeft => '左对齐';

  @override
  String get textAlignRight => '右对齐';

  @override
  String get textAlignCenter => '居中';

  @override
  String get cameraPermissionWebUnsupportedTitle => '网页版暂不支持相机';

  @override
  String get cameraPermissionWebUnsupportedDescription => '网页版暂时无法拍摄和录制视频。';

  @override
  String get cameraPermissionBackToFeed => '返回信息流';

  @override
  String get cameraCouldNotStart => '无法启动相机';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine 只能用 Mac 自带的摄像头或你的 iPhone 拍摄。\n如果你用的是 MacBook，请打开上盖。如果不是，请把 iPhone 拿近一点，然后重试。';

  @override
  String get cameraUnsupportedPlatform => '此平台暂不支持相机。\n你仍然可以浏览和观看视频。';

  @override
  String get cameraPermissionErrorTitle => '权限错误';

  @override
  String get cameraPermissionErrorDescription => '检查权限时出了点问题。';

  @override
  String get cameraPermissionRetry => '重试';

  @override
  String get cameraPermissionAllowAccessTitle => '允许访问相机和麦克风';

  @override
  String get cameraPermissionAllowAccessDescription =>
      '这样你就能在应用里直接拍摄和剪辑视频，仅此而已。';

  @override
  String get cameraPermissionGoToSettings => '去设置';

  @override
  String get videoRecorderWhySixSecondsTitle => '为什么是六秒？';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      '短片段给即兴发挥留了空间。6 秒的格式帮你捕捉当下真实发生的瞬间。';

  @override
  String get videoRecorderWhySixSecondsButton => '懂了！';

  @override
  String get videoRecorderUploadTitle => '为什么不能上传？';

  @override
  String get videoRecorderUploadBody =>
      '你在 Divine 上看到的一切都是人类创作的：原汁原味、当下捕捉。不像那些允许精修制作或 AI 生成上传的平台，我们把相机直出的真实感放在第一位。';

  @override
  String get videoRecorderUploadBodyDetail =>
      '把创作留在应用内，我们能更好地保证内容是真实、未经剪辑的。为了守护这份真实，尽最大努力让社区远离合成内容，我们目前不会开放外部相册上传。';

  @override
  String get videoRecorderUploadBodyCta => '切换到“拍摄”或“经典”模式，拍点真东西。';

  @override
  String get videoRecorderUploadLearnMore => '了解验证的工作原理';

  @override
  String get videoRecorderAutosaveFoundTitle => '发现有未完成的作品';

  @override
  String get videoRecorderAutosaveFoundSubtitle => '要从上次停下的地方继续吗？';

  @override
  String get videoRecorderAutosaveContinueButton => '好，继续';

  @override
  String get videoRecorderAutosaveDiscardButton => '不了，拍个新的';

  @override
  String get videoRecorderAutosaveRestoreFailure => '无法恢复你的草稿';

  @override
  String get videoRecorderStopRecordingTooltip => '停止录制';

  @override
  String get videoRecorderStartRecordingTooltip => '开始录制';

  @override
  String get videoRecorderRecordingTapToStopLabel => '录制中。点按任意处停止';

  @override
  String get videoRecorderTapToStartLabel => '点按任意处开始录制';

  @override
  String get videoRecorderDeleteLastClipLabel => '删除最后一段';

  @override
  String get videoRecorderSwitchCameraLabel => '切换摄像头';

  @override
  String get videoRecorderToggleDualCameraLabel => '用前后两个摄像头录制';

  @override
  String get videoRecorderDualCameraSwapLabel => '交换摄像头';

  @override
  String get videoRecorderDualCameraShapeHint => '在竖屏和方形之间切换';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return '变焦到 $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => '切换网格';

  @override
  String get videoRecorderSoundLockedHint => '你的片段已与这个声音同步。删除片段即可选择其他声音。';

  @override
  String get videoRecorderClipDeletedMessage => '片段已移入回收站';

  @override
  String get videoRecorderClipUndoLabel => '撤销';

  @override
  String get libraryTrashEmptyTitle => '回收站是空的';

  @override
  String get libraryTrashEmptySubtitle => '删除的片段会在这里保留 30 天，之后彻底删除。';

  @override
  String get libraryTrashRestoreLabel => '恢复';

  @override
  String get libraryTrashDeleteNowLabel => '立即删除';

  @override
  String get libraryTrashEmptyAllLabel => '清空回收站';

  @override
  String get libraryTrashDeleteConfirmTitle => '立即删除片段？';

  @override
  String get libraryTrashDeleteConfirmMessage => '这会立刻把片段从回收站移除。';

  @override
  String get libraryTrashEmptyConfirmTitle => '清空回收站？';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个片段',
      one: '1 个片段',
    );
    return '这会立刻从回收站永久删除$_temp0。';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已恢复 $count 个片段',
      one: '已恢复片段',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已永久删除 $count 个片段',
      one: '已永久删除片段',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => '关闭录像机';

  @override
  String get videoRecorderContinueToEditorLabel => '进入视频编辑器';

  @override
  String get videoRecorderCameraPreviewLabel => '相机预览';

  @override
  String get videoRecorderCameraPreviewFocusHint => '相机对焦';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return '切换到$mode模式';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed => '无法生成视频，请重试。';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还剩 $count 张',
      zero: '没有剩余张数',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => '切换闪光灯';

  @override
  String get videoRecorderCycleTimerLabel => '切换倒计时';

  @override
  String get videoRecorderToggleAspectRatioLabel => '切换宽高比';

  @override
  String get videoRecorderRailFlashLabel => '闪光灯';

  @override
  String get videoRecorderRailFlipLabel => '翻转';

  @override
  String get videoRecorderRailAspectRatioLabel => '宽高比';

  @override
  String get videoRecorderRailTimerLabel => '倒计时';

  @override
  String get videoRecorderRailGhostFrameLabel => '洋葱皮';

  @override
  String get videoRecorderGhostFrameOff => '关闭';

  @override
  String get videoRecorderGhostFrameLastTake => '上一个镜头';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      '查看上一个镜头结束的位置，从那里接着拍。';

  @override
  String get videoRecorderGhostFrameLoopStart => '循环起点';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      '查看视频的第一帧，在这一帧结束，循环就能无缝衔接。';

  @override
  String get videoRecorderRailDualCameraLabel => '双摄像头';

  @override
  String get videoRecorderRailShowOptionsLabel => '显示相机选项';

  @override
  String get videoRecorderRailHideOptionsLabel => '隐藏相机选项';

  @override
  String get videoRecorderOpenCameraSettingsLabel => '打开相机设置';

  @override
  String get videoRecorderRailCameraSettingsLabel => '设置';

  @override
  String get videoRecorderCameraSettingsTitle => '相机设置';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => '取景器';

  @override
  String get videoRecorderCameraSettingsGridLabel => '网格';

  @override
  String get videoRecorderCameraSettingsGridHint => '显示将画面三等分的线条';

  @override
  String get videoRecorderCameraSettingsGridThirds => '三等分';

  @override
  String get videoRecorderCameraSettingsGridHalves => '二等分';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint => '显示穿过画面中央的线条，方便拍分屏';

  @override
  String get videoRecorderCameraSettingsGridQuarters => '四等分';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint => '显示将画面四等分的线条';

  @override
  String get videoRecorderCameraSettingsGridSquares => '方格';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint => '显示由小方格组成的细密网格';

  @override
  String get videoRecorderCameraSettingsLevelLabel => '水平仪';

  @override
  String get videoRecorderCameraSettingsLevelHint => '显示一条线，相机摆正时会变成绿色';

  @override
  String get videoRecorderCameraSettingsExposureSection => '曝光';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => '亮度';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => '锁定曝光';

  @override
  String get videoRecorderCameraSettingsExposureLockHint => '让每段片段的亮度保持一致';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => '弱光增强';

  @override
  String get videoRecorderCameraSettingsLowLightHint => '让暗处更亮，但视频在暗处可能会卡顿';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => '慢动作';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => '正常速度';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => '半速';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => '四分之一速';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => '八分之一速';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed，$fps fps，无声音';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint => '添加音频时不可用';

  @override
  String get videoRecorderCameraSettingsModeAuto => '自动';

  @override
  String get videoRecorderCameraSettingsModeManual => '手动';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel => '手动曝光';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      '自己设置 ISO 和快门速度。亮度、弱光增强和自动闪光灯会关闭。';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => '快门速度';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator 秒';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => '对焦';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => '锁定对焦';

  @override
  String get videoRecorderCameraSettingsFocusLockHint => '将对焦保持在当前距离';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => '手动对焦';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      '自己调节对焦。拖动时清晰的边缘会显示为红色。';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => '距离';

  @override
  String get videoRecorderCameraSettingsFocusNear => '近';

  @override
  String get videoRecorderCameraSettingsFocusFar => '远';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => '白平衡';

  @override
  String get videoRecorderCameraSettingsLightLabel => '光线';

  @override
  String get videoRecorderWhiteBalanceAuto => '自动';

  @override
  String get videoRecorderWhiteBalanceIncandescent => '白炽灯';

  @override
  String get videoRecorderWhiteBalanceFluorescent => '荧光灯';

  @override
  String get videoRecorderWhiteBalanceDaylight => '日光';

  @override
  String get videoRecorderWhiteBalanceCloudy => '阴天';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel => '锁定白平衡';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint => '让每段片段的颜色保持一致';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      '仅在自动模式下可用';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel => '手动白平衡';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint => '自己设置色温和色调。';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => '风格';

  @override
  String get videoRecorderCameraSettingsSharpenHint => '在编辑器中可见，取景器里看不到';

  @override
  String get videoRecorderFilterOriginal => '原图';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => '显示滤镜';

  @override
  String get videoRecorderCameraSettingsFilterHint => '在录制按钮旁选择滤镜，或在取景器上滑动';

  @override
  String get videoRecorderNextFilterAction => '下一个滤镜';

  @override
  String get videoRecorderPreviousFilterAction => '上一个滤镜';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return '滤镜：$name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => '麦克风';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => '自动';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint => '由相机选择麦克风';

  @override
  String get videoRecorderMicrophoneBuiltIn => '手机麦克风';

  @override
  String get videoRecorderMicrophoneWired => '有线';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => '蓝牙';

  @override
  String get videoRecorderMicrophoneBluetoothHint => '蓝牙，录音质量较低';

  @override
  String get videoRecorderCameraSettingsResetLabel => '全部重置';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      '翻转或关闭相机后，曝光、对焦和白平衡会恢复为自动。';

  @override
  String get videoRecorderStabilizationLabel => '防抖';

  @override
  String get videoRecorderStabilizationModeOff => '关闭';

  @override
  String get videoRecorderStabilizationModeStandard => '标准';

  @override
  String get videoRecorderStabilizationModeCinematic => '电影感';

  @override
  String get videoRecorderStabilizationModeCinematicExtended => '增强电影感';

  @override
  String get videoRecorderStabilizationModePreviewOptimized => '预览优化';

  @override
  String get videoRecorderStabilizationModeLowLatency => '低延迟';

  @override
  String get videoRecorderStabilizationModeAuto => '自动';

  @override
  String get videoRecorderFlashValueOff => '关闭';

  @override
  String get videoRecorderFlashValueOn => '开启';

  @override
  String get videoRecorderFlashValueAuto => '自动';

  @override
  String get videoRecorderTimerValueOff => '关闭';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3秒';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5秒';

  @override
  String get videoRecorderTimerValueTenSeconds => '10秒';

  @override
  String get videoRecorderAspectRatioValueSquare => '正方形';

  @override
  String get videoRecorderAspectRatioValueVertical => '竖屏';

  @override
  String get videoRecorderCameraValueFront => '前置摄像头';

  @override
  String get videoRecorderCameraValueBack => '后置摄像头';

  @override
  String get videoRecorderLibraryEmptyLabel => '片段库，没有片段';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: '打开片段库，$clipCount 个片段',
      one: '打开片段库，1 个片段',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: '打开定格动画库，$frameCount 帧',
      one: '打开定格动画库，1 帧',
      zero: '打开定格动画库，0 帧',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => '相机';

  @override
  String get videoEditorOpenCameraSemanticLabel => '打开相机';

  @override
  String get videoEditorLibraryLabel => '作品库';

  @override
  String get videoEditorTextLabel => '文字';

  @override
  String get videoEditorDrawLabel => '涂鸦';

  @override
  String get videoEditorCensorLabel => '打码';

  @override
  String get videoEditorBlurLabel => '模糊';

  @override
  String get videoEditorFilterLabel => '滤镜';

  @override
  String get videoEditorTuneLabel => '调节';

  @override
  String get videoEditorEffectsLabel => '特效';

  @override
  String get videoEditorOpenEffectsSemanticLabel => '打开特效编辑器';

  @override
  String get videoEditorEffectNone => '无';

  @override
  String get videoEditorEffectGlitch => '故障';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => '像素化';

  @override
  String get videoEditorEffectRgbSplit => 'RGB分离';

  @override
  String get videoEditorEffectTvStatic => '雪花';

  @override
  String get videoEditorEffectPixelPulse => '像素脉冲';

  @override
  String get videoEditorEffectOldFilm => '老电影';

  @override
  String get videoEditorEffectStrobe => '频闪';

  @override
  String get videoEditorEffectNegativeFlash => '负片闪烁';

  @override
  String get videoEditorEffectVignette => '暗角';

  @override
  String get videoEditorEffectBlockGlitch => '方块故障';

  @override
  String get videoEditorEffectFilmGrain => '胶片颗粒';

  @override
  String get videoEditorEffectSignalInterference => '信号干扰';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => '抖动';

  @override
  String get videoEditorEffectZoomPulse => '缩放脉冲';

  @override
  String get videoEditorEffectMirror => '镜像';

  @override
  String get videoEditorEffectKaleidoscope => '万花筒';

  @override
  String get videoEditorEffectSplitScreen => '分屏';

  @override
  String get videoEditorEffectWave => '波浪';

  @override
  String get videoEditorEffectGlow => '辉光';

  @override
  String get videoEditorEffectEcho => '残影';

  @override
  String get videoEditorEffectTimeSplit => '时间分色';

  @override
  String get videoEditorEffectTimeMirror => '时间镜像';

  @override
  String get videoEditorEffectLenticular => '光栅卡片';

  @override
  String get videoEditorEffectLongExposure => '长曝光';

  @override
  String get videoEditorEffectMotionOnly => '只留动态';

  @override
  String get videoEditorEffectStutter => '抽帧';

  @override
  String get videoEditorEffectTimeWarp => '时空扭曲';

  @override
  String get videoEditorEffectCloneTrail => '分身拖影';

  @override
  String get videoEditorEffectTapeRewind => '倒带';

  @override
  String get videoEditorEffectDatamosh => '数据融化';

  @override
  String get videoEditorEffectPixelSort => '像素排序';

  @override
  String get videoEditorEffectDeepFried => '油炸风';

  @override
  String get videoEditorEffectPixelStretch => '像素拉伸';

  @override
  String get videoEditorEffectFisheye => '鱼眼';

  @override
  String get videoEditorEffectPinch => '挤压';

  @override
  String get videoEditorEffectDrops => '水滴';

  @override
  String get videoEditorEffectLightLeak => '漏光';

  @override
  String get videoEditorEffectLightRays => '光束';

  @override
  String get videoEditorEffectAnamorphic => '变形镜头';

  @override
  String get videoEditorEffectPrism => '棱镜';

  @override
  String get videoEditorEffectWindowLight => '窗光';

  @override
  String get videoEditorEffectSpotlight => '聚光灯';

  @override
  String get videoEditorEffectDisco => '迪斯科';

  @override
  String get videoEditorEffectLaser => '激光';

  @override
  String get videoEditorEffectLightning => '闪电';

  @override
  String get videoEditorEffectLensFlare => '镜头光晕';

  @override
  String get videoEditorEffectPoliceLights => '警灯';

  @override
  String get videoEditorEffectAurora => '极光';

  @override
  String get videoEditorEffectFirelight => '火光';

  @override
  String get videoEditorEffectBlackLight => '黑光';

  @override
  String get videoEditorEffectInstantPhoto => '一次成像照片';

  @override
  String get videoEditorEffectWebcam => '2005 摄像头';

  @override
  String get videoEditorEffectBrokenScreen => '碎屏';

  @override
  String get videoEditorEffectDigitalRain => '数字雨';

  @override
  String get videoEditorEffectChalkboard => '黑板画';

  @override
  String get videoEditorEffectUnderwater => '水下';

  @override
  String get videoEditorEffectBlackHole => '黑洞';

  @override
  String get videoEditorEffectInsectEye => '昆虫之眼';

  @override
  String get videoEditorEffectStarGlint => '星芒';

  @override
  String get videoEditorEffectTilt3d => '3D 倾斜';

  @override
  String get videoEditorEffectFrozenWindow => '卡死窗口';

  @override
  String get videoEditorEffectPixelDust => '像素尘埃';

  @override
  String get videoEditorEffectRobotVision => '机器人视角';

  @override
  String get videoEditorEffectKnitted => '针织';

  @override
  String get videoEditorEffectLineRelief => '线条浮雕';

  @override
  String get videoEditorEffectFunhouseMirror => '哈哈镜';

  @override
  String get videoEditorEffectMirrorLake => '镜湖';

  @override
  String get videoEditorEffectFrost => '冰花';

  @override
  String get videoEditorEffectNeonFrame => '霓虹边框';

  @override
  String get videoEditorEffectPassingCar => '驶过的车';

  @override
  String get videoEditorEffectPhotoRain => '照片雨';

  @override
  String get videoEditorEffectScratchArt => '刮画';

  @override
  String get videoEditorEffectVinyl => '黑胶唱片';

  @override
  String get videoEditorEffectSandstorm => '沙尘暴';

  @override
  String get videoEditorEffectSnow => '雪花';

  @override
  String get videoEditorEffectConfetti => '彩纸屑';

  @override
  String get videoEditorEffectHearts => '爱心';

  @override
  String get videoEditorEffectSparkles => '闪光';

  @override
  String get videoEditorEffectRain => '雨滴';

  @override
  String get videoEditorEffectLeaves => '落叶';

  @override
  String get videoEditorEffectBlossoms => '樱花';

  @override
  String get videoEditorEffectBubbles => '泡泡';

  @override
  String get videoEditorEffectBokeh => '光斑';

  @override
  String get videoEditorEffectMusicNotes => '音符';

  @override
  String get videoEditorEffectStars => '星星';

  @override
  String get videoEditorEffectFireflies => '萤火虫';

  @override
  String get videoEditorEffectEmbers => '火花';

  @override
  String get videoEditorEffectMoney => '钞票';

  @override
  String get videoEditorEffectBalloons => '气球';

  @override
  String get videoEditorEffectEmojiRain => '表情雨';

  @override
  String get videoEditorEffectFireworks => '烟花';

  @override
  String get videoEditorEffectFog => '雾';

  @override
  String get videoEditorEffectButterflies => '蝴蝶';

  @override
  String get videoEditorEffectFlames => '火焰';

  @override
  String get videoEditorEffectShootingStars => '流星';

  @override
  String get videoEditorEffectPaperPlanes => '纸飞机';

  @override
  String get videoEditorEffectStreamers => '纸彩带';

  @override
  String get videoEditorEffectDandelions => '蒲公英';

  @override
  String get videoEditorEffectBats => '蝙蝠';

  @override
  String get videoEditorEffectStarFlight => '星际飞行';

  @override
  String get videoEditorEffectColorPowder => '彩色粉末';

  @override
  String get videoEditorEffectTiltShift => '移轴';

  @override
  String get videoEditorEffectZoomBlur => '变焦模糊';

  @override
  String get videoEditorEffectSpinBlur => '旋转模糊';

  @override
  String get videoEditorEffectHandheldSway => '手持晃动';

  @override
  String get videoEditorEffectSpeedLines => '速度线';

  @override
  String get videoEditorEffectShockwave => '冲击波';

  @override
  String get videoEditorEffectSubwoofer => '低音炮';

  @override
  String get videoEditorEffectHeartbeat => '心跳';

  @override
  String get videoEditorEffectSlowZoom => '缓慢变焦';

  @override
  String get videoEditorEffectPlasma => '等离子';

  @override
  String get videoEditorEffectEnergyWave => '能量波';

  @override
  String get videoEditorEffectSmokeBurst => '烟雾爆发';

  @override
  String get videoEditorEffectComic => '漫画';

  @override
  String get videoEditorEffectSwirl => '漩涡';

  @override
  String get videoEditorEffectRipple => '涟漪';

  @override
  String get videoEditorEffectFlutedGlass => '长虹玻璃';

  @override
  String get videoEditorEffectFrostedGlass => '磨砂玻璃';

  @override
  String get videoEditorEffectTunnel => '隧道';

  @override
  String get videoEditorEffectSpiralTunnel => '螺旋隧道';

  @override
  String get videoEditorEffectHeatHaze => '热浪';

  @override
  String get videoEditorEffectShatteredGlass => '碎玻璃';

  @override
  String get videoEditorEffectTinyPlanet => '小星球';

  @override
  String get videoEditorEffectEightBit => '8 位';

  @override
  String get videoEditorEffectAnaglyph => '3D 眼镜';

  @override
  String get videoEditorEffectCamcorder => '摄像机';

  @override
  String get videoEditorEffectHandheld => '掌机屏幕';

  @override
  String get videoEditorEffectFilmBurn => '胶片灼烧';

  @override
  String get videoEditorEffectLedWall => 'LED大屏';

  @override
  String get videoEditorEffectCctv => '监控摄像头';

  @override
  String get videoEditorEffectRiso => '孔版印刷';

  @override
  String get videoEditorEffectPopArt => '波普艺术';

  @override
  String get videoEditorEffectPaperCut => '剪纸';

  @override
  String get videoEditorEffectCrossStitch => '十字绣';

  @override
  String get videoEditorEffectBricks => '积木';

  @override
  String get videoEditorEffectWatercolor => '水彩';

  @override
  String get videoEditorEffectOilPaint => '油画';

  @override
  String get videoEditorEffectPencilSketch => '铅笔素描';

  @override
  String get videoEditorEffectNeonEdges => '霓虹描边';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => '彩绘玻璃';

  @override
  String get videoEditorEffectThermal => '热成像';

  @override
  String get videoEditorEffectNightVision => '夜视';

  @override
  String get videoEditorEffectXRay => 'X 光';

  @override
  String get videoEditorEffectHologram => '全息投影';

  @override
  String get videoEditorEffectEmboss => '浮雕';

  @override
  String get videoEditorEffectBlueprint => '蓝图';

  @override
  String get videoEditorEffectTealOrange => '青橙';

  @override
  String get videoEditorEffectWarmFilm => '暖调胶片';

  @override
  String get videoEditorEffectSlideFilm => '反转片';

  @override
  String get videoEditorEffectCoolFilm => '冷调胶片';

  @override
  String get videoEditorEffectMatte => '哑光';

  @override
  String get videoEditorEffectBleachBypass => '留银';

  @override
  String get videoEditorEffectCrossProcess => '交叉冲印';

  @override
  String get videoEditorEffectGoldenHour => '黄金时刻';

  @override
  String get videoEditorEffectMoonlight => '月光';

  @override
  String get videoEditorEffectSilver => '银盐黑白';

  @override
  String get videoEditorEffectInfrared => '红外';

  @override
  String get videoEditorEffectHorror => '恐怖';

  @override
  String get videoEditorEffectColorSplash => '局部留色';

  @override
  String get videoEditorEffectCyberpunk => '赛博朋克';

  @override
  String get videoEditorEffectVaporwave => '蒸汽波';

  @override
  String get videoEditorEffectRainbowCycle => '彩虹循环';

  @override
  String get videoEditorEffectCategoryRetro => '复古';

  @override
  String get videoEditorEffectCategoryArt => '艺术';

  @override
  String get videoEditorEffectCategoryGlitch => '故障';

  @override
  String get videoEditorEffectCategoryDistort => '扭曲';

  @override
  String get videoEditorEffectCategoryLight => '光影';

  @override
  String get videoEditorEffectCategoryMotion => '动感';

  @override
  String get videoEditorEffectCategoryTime => '时光';

  @override
  String get videoEditorEffectCategoryParticles => '粒子';

  @override
  String get videoEditorEffectCategoryLooks => '调色';

  @override
  String get videoEditorEffectCategoryIntro => '开场';

  @override
  String get videoEditorEffectCategoryOutro => '结尾';

  @override
  String get videoEditorEffectCategoryFavorites => '收藏';

  @override
  String get videoEditorEffectCategoryOnVideo => '此视频中';

  @override
  String get videoEditorEffectCategoryRecent => '最近使用';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '将$effect加入收藏';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '将$effect移出收藏';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '已将$effect加入收藏';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '已将$effect移出收藏';
  }

  @override
  String get videoEditorEffectFavoriteFailed => '无法更新收藏，再试一次。';

  @override
  String get videoEditorEffectShapeFadeColor => '淡化颜色，从黑到白';

  @override
  String get videoEditorEffectShapeCircleSoftness => '边缘柔和度';

  @override
  String get videoEditorEffectShapeCinemaBars => '横条数量';

  @override
  String get videoEditorEffectShapeCurtainFolds => '褶皱数量';

  @override
  String get videoEditorEffectShapeFocusBlur => '模糊强度';

  @override
  String get videoEditorEffectShapeTvGlow => '辉光大小';

  @override
  String get videoEditorEffectShapeCountdownWear => '胶片磨损';

  @override
  String get videoEditorEffectShapeGlitchBlocks => '方块形状，从方块到条带';

  @override
  String get videoEditorEffectShapePixelateSize => '像素大小';

  @override
  String get videoEditorEffectShapeShutterBlades => '叶片数量';

  @override
  String get videoEditorEffectShapeBlindsSlats => '叶片数量';

  @override
  String get videoEditorEffectShapeInkDrops => '墨滴数量';

  @override
  String get videoEditorEffectShapeZipperTeeth => '链齿大小';

  @override
  String get videoEditorEffectShapeFogDensity => '雾气浓度';

  @override
  String get videoEditorEffectShapeWipes => '擦拭次数';

  @override
  String get videoEditorEffectShapeFlakeSize => '雪花大小';

  @override
  String get videoEditorEffectShapeCoinSize => '硬币大小';

  @override
  String get videoEditorEffectShapeBalloonSize => '气球大小';

  @override
  String get videoEditorEffectShapeCloudSize => '云朵大小';

  @override
  String get videoEditorEffectShapePetalSize => '花瓣大小';

  @override
  String get videoEditorEffectFadeIn => '淡入';

  @override
  String get videoEditorEffectFadeOut => '淡出';

  @override
  String get videoEditorEffectCircleOpen => '圆形展开';

  @override
  String get videoEditorEffectCircleClose => '圆形收拢';

  @override
  String get videoEditorEffectCinemaOpen => '电影开幕';

  @override
  String get videoEditorEffectCinemaClose => '电影闭幕';

  @override
  String get videoEditorEffectCurtainOpen => '拉开幕布';

  @override
  String get videoEditorEffectCurtainClose => '合上幕布';

  @override
  String get videoEditorEffectFocusIn => '对焦';

  @override
  String get videoEditorEffectFocusOut => '失焦';

  @override
  String get videoEditorEffectTvOn => '电视开机';

  @override
  String get videoEditorEffectTvOff => '电视关机';

  @override
  String get videoEditorEffectCountdown => '倒计时';

  @override
  String get videoEditorEffectGlitchIn => '故障进场';

  @override
  String get videoEditorEffectGlitchOut => '故障退场';

  @override
  String get videoEditorEffectPixelateIn => '像素化进场';

  @override
  String get videoEditorEffectPixelateOut => '像素化退场';

  @override
  String get videoEditorEffectShutterOpen => '快门开启';

  @override
  String get videoEditorEffectShutterClose => '快门关闭';

  @override
  String get videoEditorEffectBlindsOpen => '百叶窗开启';

  @override
  String get videoEditorEffectBlindsClose => '百叶窗关闭';

  @override
  String get videoEditorEffectEyesOpen => '睁眼';

  @override
  String get videoEditorEffectEyesClose => '闭眼';

  @override
  String get videoEditorEffectInkIn => '墨水进场';

  @override
  String get videoEditorEffectInkOut => '墨水退场';

  @override
  String get videoEditorEffectZipperOpen => '拉开拉链';

  @override
  String get videoEditorEffectZipperClose => '拉上拉链';

  @override
  String get videoEditorEffectBurnIn => '燃烧进场';

  @override
  String get videoEditorEffectBurnOut => '燃烧退场';

  @override
  String get videoEditorEffectFoggyGlass => '起雾的玻璃';

  @override
  String get videoEditorEffectFoggedUp => '玻璃起雾';

  @override
  String get videoEditorEffectSnowWiper => '雨刮扫雪';

  @override
  String get videoEditorEffectSnowedIn => '大雪覆盖';

  @override
  String get videoEditorEffectDayNight => '昼夜交替';

  @override
  String get videoEditorEffectFourSeasons => '四季';

  @override
  String get videoEditorEffectCube => '立方体';

  @override
  String get videoEditorEffectBurningMotion => '燃烧动态';

  @override
  String get videoEditorEffectEmojiMosaic => '表情马赛克';

  @override
  String get videoEditorEffectSandDrawing => '沙画';

  @override
  String get videoEditorEffectSnowCover => '积雪';

  @override
  String get videoEditorEffectSparkler => '仙女棒';

  @override
  String get videoEditorEffectGhosts => '小幽灵';

  @override
  String get videoEditorEffectEndlessZoom => '无限变焦';

  @override
  String get videoEditorEffectZoetrope => '走马灯';

  @override
  String get videoEditorEffectDoodleNotebook => '涂鸦本';

  @override
  String get videoEditorEffectHeartBokeh => '爱心光斑';

  @override
  String get videoEditorEffectConfettiCannon => '彩纸炮';

  @override
  String get videoEditorEffectScratchOff => '刮开';

  @override
  String get videoEditorEffectScratchCard => '刮刮卡';

  @override
  String get videoEditorEffectBalloonsAway => '气球飞走';

  @override
  String get videoEditorEffectBalloonWall => '气球墙';

  @override
  String get videoEditorEffectCloudsPart => '云开';

  @override
  String get videoEditorEffectCloudsClose => '云合';

  @override
  String get videoEditorEffectPetalsAway => '花瓣飞散';

  @override
  String get videoEditorEffectRosePetals => '玫瑰花瓣';

  @override
  String get videoEditorFilterCategoryNatural => '自然';

  @override
  String get videoEditorFilterCategoryVibrant => '鲜艳';

  @override
  String get videoEditorFilterCategoryWarm => '暖色';

  @override
  String get videoEditorFilterCategoryCool => '冷色';

  @override
  String get videoEditorFilterCategoryVintage => '怀旧';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => '黑白';

  @override
  String get videoEditorFilterCategoryTints => '色调';

  @override
  String get videoEditorEffectSearchHint => '搜索特效';

  @override
  String get videoEditorEffectSearchNoResults => '未找到特效。试试其他词语。';

  @override
  String get videoEditorFilterSearchHint => '搜索滤镜';

  @override
  String get videoEditorFilterSearchNoResults => '未找到滤镜。试试其他词语。';

  @override
  String get videoEditorPickerSearchClose => '关闭搜索';

  @override
  String get videoEditorFilterSettingsOpen => '滤镜设置';

  @override
  String get videoEditorFilterLightTitle => '光线';

  @override
  String get videoEditorFilterLightReset => '重置光线';

  @override
  String get videoEditorFilterColorReset => '重置颜色';

  @override
  String get videoEditorFilterOverlayTitle => '叠加';

  @override
  String get videoEditorFilterOverlayReset => '重置叠加';

  @override
  String get videoEditorFilterCastTitle => '偏色';

  @override
  String get videoEditorFilterCastReset => '重置偏色';

  @override
  String get videoEditorFilterBalanceTitle => '色彩平衡';

  @override
  String get videoEditorFilterBalanceReset => '重置色彩平衡';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => '数量';

  @override
  String get videoEditorDropsSizeLabel => '大小';

  @override
  String get videoEditorDropsSpeedLabel => '速度';

  @override
  String get videoEditorDropsFrostLabel => '磨砂';

  @override
  String get videoEditorDropsFringesLabel => '色边';

  @override
  String get videoEditorDropsShuffle => '随机排列';

  @override
  String get videoEditorEffectsTimeReplaced =>
      '时光效果和数据融化一次只能用一个。两个叠在一起，导出后会和预览不一样，所以我们在这里替换了另一个。';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      '时光效果和数据融化一次只能用一个。两个叠在一起，导出后会和预览不一样。';

  @override
  String get videoEditorEffectsOnBeat => '卡点';

  @override
  String get videoEditorEffectsOnBeatFinding => '正在识别节拍…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => '这段声音没有稳定的节拍';

  @override
  String get videoEditorEffectsOnBeatNoSound => '添加音乐或打开某个片段的声音';

  @override
  String get videoEditorEffectsFollowSound => '随声音变化';

  @override
  String get videoEditorEffectsFollowSoundOff => '关闭';

  @override
  String get videoEditorEffectsFollowSoundWhole => '全部';

  @override
  String get videoEditorEffectsFollowSoundBass => '低音';

  @override
  String get videoEditorEffectsFollowSoundMids => '中音';

  @override
  String get videoEditorEffectsFollowSoundHighs => '高音';

  @override
  String get videoEditorEffectsFollowSoundListening => '正在分析声音…';

  @override
  String get videoEditorEffectsFollowSoundFailed => '无法读取声音，效果将保持不变';

  @override
  String get videoEditorEffectSettingsOpen => '效果设置';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return '设置：$effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get videoEditorEffectHitDuration => '时长';

  @override
  String get videoEditorEffectHitRepeat => '重复';

  @override
  String get videoEditorEffectHitOnce => '仅一次，在时间轴上效果开始处';

  @override
  String get videoEditorEffectHitInterval => '间隔';

  @override
  String get videoEditorEffectLookTitle => '外观';

  @override
  String get videoEditorEffectHitHorizontal => '水平位置';

  @override
  String get videoEditorEffectHitVertical => '垂直位置';

  @override
  String get videoEditorEffectHitReach => '范围';

  @override
  String get videoEditorEffectHitShake => '震动';

  @override
  String get videoEditorEffectHitPunch => '缩放冲击';

  @override
  String get videoEditorEffectLookReset => '重置外观';

  @override
  String get videoEditorEffectTimingTitle => '时机';

  @override
  String get videoEditorEffectTimingReset => '重置时机';

  @override
  String get videoEditorEffectMotionTitle => '运动';

  @override
  String get videoEditorEffectMotionReset => '重置运动';

  @override
  String get videoEditorEffectSettingFocus => '焦点';

  @override
  String get videoEditorEffectSettingWidth => '宽度';

  @override
  String get videoEditorEffectSettingDirection => '方向';

  @override
  String get videoEditorEffectSettingHorizontal => '水平';

  @override
  String get videoEditorEffectSettingVertical => '垂直';

  @override
  String get videoEditorEffectSettingClockwise => '顺时针';

  @override
  String get videoEditorEffectSettingAnticlockwise => '逆时针';

  @override
  String get videoEditorEffectSettingZoomIn => '放大';

  @override
  String get videoEditorEffectSettingZoomOut => '缩小';

  @override
  String get videoEditorEffectSettingSpacing => '间距';

  @override
  String get videoEditorEffectSettingAngle => '角度';

  @override
  String get videoEditorEffectSettingHue => '色相';

  @override
  String get videoEditorEffectSettingLength => '长度';

  @override
  String get videoEditorEffectSettingSensitivity => '灵敏度';

  @override
  String get videoEditorEffectSettingPosition => '位置';

  @override
  String get videoEditorEffectSettingWind => '风';

  @override
  String get videoEditorEffectSettingDotSize => '圆点大小';

  @override
  String get videoEditorEffectSettingOutline => '轮廓';

  @override
  String get videoEditorEffectSettingDepth => '深度';

  @override
  String get videoEditorEffectSettingLevels => '层级';

  @override
  String get videoEditorEffectSettingPixelSize => '像素大小';

  @override
  String get videoEditorEffectSettingOffset => '偏移';

  @override
  String get videoEditorEffectSettingBrushSize => '笔刷大小';

  @override
  String get videoEditorEffectSettingDensity => '密度';

  @override
  String get videoEditorEffectSettingGrain => '颗粒';

  @override
  String get videoEditorEffectSettingGrid => '网格';

  @override
  String get videoEditorEffectSettingLayers => '层数';

  @override
  String get videoEditorEffectSettingShadow => '阴影';

  @override
  String get videoEditorEffectSettingFirstInk => '第一种油墨';

  @override
  String get videoEditorEffectSettingSecondInk => '第二种油墨';

  @override
  String get videoEditorEffectSettingLeftLight => '左侧灯光';

  @override
  String get videoEditorEffectSettingRightLight => '右侧灯光';

  @override
  String get videoEditorEffectSettingColors => '颜色';

  @override
  String get videoEditorEffectSettingOriginalColors => '原色';

  @override
  String get videoEditorEffectSettingSingleColor => '单色';

  @override
  String get videoEditorEffectSettingDelay => '延迟';

  @override
  String get videoEditorEffectSettingDown => '向下';

  @override
  String get videoEditorEffectSettingUp => '向上';

  @override
  String get videoEditorEffectSettingRight => '向右';

  @override
  String get videoEditorEffectSettingLeft => '向左';

  @override
  String get videoEditorEffectSettingFrequency => '频率';

  @override
  String get videoEditorEffectSettingDistance => '距离';

  @override
  String get videoEditorEffectSettingScanlines => '扫描线';

  @override
  String get videoEditorEffectSettingGrainSize => '颗粒大小';

  @override
  String get videoEditorEffectSettingSepia => '棕褐色';

  @override
  String get videoEditorEffectSettingFlicker => '闪烁';

  @override
  String get videoEditorEffectSettingGlow => '辉光';

  @override
  String get videoEditorEffectSettingVignette => '暗角';

  @override
  String get videoEditorEffectSettingTempo => '节奏';

  @override
  String get videoEditorEffectSettingWavelength => '波长';

  @override
  String get videoEditorEffectSettingRecLight => '闪烁的 REC';

  @override
  String get videoEditorEffectSettingDateStamp => '日期水印';

  @override
  String get videoEditorEffectSettingDate => '日期';

  @override
  String get videoEditorEffectSettingDateFormat => '格式';

  @override
  String get videoEditorEffectSettingTime => '时间';

  @override
  String get videoEditorEffectSettingLightShade => '浅色';

  @override
  String get videoEditorEffectSettingDarkShade => '深色';

  @override
  String get videoEditorEffectSettingRange => '范围';

  @override
  String get videoEditorEffectSettingSoftness => '柔和度';

  @override
  String get videoEditorEffectSettingShape => '形状';

  @override
  String get videoEditorEffectSettingLoop => '无限符号';

  @override
  String get videoEditorEffectSettingEmoji => '表情';

  @override
  String get videoEditorEffectSettingMoreEmoji => '更多表情';

  @override
  String get videoEditorEffectSettingRoll => '倾斜';

  @override
  String get videoEditorEffectSettingStrength => '强度';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect（卡点）';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => '打开调节编辑器';

  @override
  String get videoEditorTuneBrightness => '亮度';

  @override
  String get videoEditorTuneContrast => '对比度';

  @override
  String get videoEditorTuneSaturation => '饱和度';

  @override
  String get videoEditorTuneExposure => '曝光';

  @override
  String get videoEditorTuneHue => '色相';

  @override
  String get videoEditorTuneTemperature => '色温';

  @override
  String get videoEditorTuneTint => '色调';

  @override
  String get videoEditorTuneFade => '褪色';

  @override
  String get videoEditorTuneHighlights => '高光';

  @override
  String get videoEditorTuneShadows => '阴影';

  @override
  String get videoEditorTuneVibrance => '自然饱和度';

  @override
  String get videoEditorTuneSharpen => '锐化';

  @override
  String get videoEditorTuneColor => '颜色';

  @override
  String get videoEditorTuneCurve => '曲线';

  @override
  String get videoEditorTuneLightness => '明亮度';

  @override
  String get videoEditorTuneColorRed => '红色';

  @override
  String get videoEditorTuneColorOrange => '橙色';

  @override
  String get videoEditorTuneColorYellow => '黄色';

  @override
  String get videoEditorTuneColorGreen => '绿色';

  @override
  String get videoEditorTuneColorAqua => '浅绿色';

  @override
  String get videoEditorTuneColorBlue => '蓝色';

  @override
  String get videoEditorTuneColorPurple => '紫色';

  @override
  String get videoEditorTuneColorMagenta => '洋红';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => '黑色色阶';

  @override
  String get videoEditorTuneCurveMidtones => '中间调';

  @override
  String get videoEditorTuneCurveWhites => '白色色阶';

  @override
  String get videoEditorTuneChanged => '已更改';

  @override
  String get videoEditorAudioLabel => '音频';

  @override
  String get videoEditorAddTitle => '添加';

  @override
  String get videoEditorOpenLibrarySemanticLabel => '打开作品库';

  @override
  String get videoEditorOpenAudioSemanticLabel => '打开音频编辑器';

  @override
  String get videoEditorCaptionsLabel => '字幕';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => '打开字幕编辑器';

  @override
  String get videoEditorCaptionsStyleTab => '样式';

  @override
  String get videoEditorCaptionsCcOnly => '仅 CC';

  @override
  String get videoEditorCaptionsCcOnlyHint => '观众可以打开或关闭字幕。';

  @override
  String get videoEditorCaptionsBurnedInHint => '字幕固定在视频中，始终可见。';

  @override
  String get videoEditorCaptionsCueStart => '开始';

  @override
  String get videoEditorCaptionsCueEnd => '结束';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => '视频中的位置';

  @override
  String get videoEditorCaptionsPresetCustom => '自定义';

  @override
  String get videoEditorCaptionsCustomStyleTitle => '自定义样式';

  @override
  String get videoEditorCaptionsCustomApply => '应用';

  @override
  String get videoEditorCaptionsCustomFont => '字体';

  @override
  String get videoEditorCaptionsCustomTextColor => '文字颜色';

  @override
  String get videoEditorCaptionsCustomBackground => '背景';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => '背景颜色';

  @override
  String get videoEditorCaptionsCustomHighlightColor => '高亮颜色';

  @override
  String get videoEditorCaptionsCustomAnimation => '动画';

  @override
  String get videoEditorCaptionsAnimationNone => '无';

  @override
  String get videoEditorCaptionsAnimationFade => '淡入淡出';

  @override
  String get videoEditorCaptionsAnimationPop => '弹出';

  @override
  String get videoEditorCaptionsAnimationSpring => '弹跳';

  @override
  String get videoEditorCaptionsAnimationKaraoke => '卡拉OK';

  @override
  String get videoEditorCaptionsEditTitle => '字幕';

  @override
  String get videoEditorCaptionsGeneratingTitle => '正在识别语音…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle => '正在把你的音频转成字幕建议。';

  @override
  String get videoEditorCaptionsReadyAnnouncement => '字幕已准备好';

  @override
  String get videoEditorCaptionsNoSpeechTitle => '我们没有听到任何语音';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle => '你仍然可以手动写字幕。';

  @override
  String get videoEditorCaptionsUnavailableTitle => '此设备不支持语音识别';

  @override
  String get videoEditorCaptionsUnavailableSubtitle => '你可以手动写字幕。';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle => '语音识别未获授权';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle => '在设置中开启，或手动写字幕。';

  @override
  String get videoEditorCaptionsFailedTitle => '这次转写没成功';

  @override
  String get videoEditorCaptionsFailedSubtitle => '你可以手动写字幕。';

  @override
  String get videoEditorCaptionsStartEmptyButton => '自己写字幕';

  @override
  String get videoEditorCaptionsAddCue => '添加字幕';

  @override
  String get videoEditorCaptionsCueTextHint => '字幕文本';

  @override
  String get videoEditorCaptionsDeleteTrack => '移除所有字幕';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => '移除字幕？';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle => '所有字幕文本和时间轴都会消失。';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => '关闭字幕编辑器';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => '确认字幕';

  @override
  String get videoEditorCaptionsPresetTitle => '字幕样式';

  @override
  String get videoEditorCaptionsPresetSaved => '已保存';

  @override
  String get videoEditorCaptionsSavedStylesTitle => '已保存的样式';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => '保存当前样式';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      '还没有保存任何样式。调好一个自定义样式，保存到这里，下个视频就能直接复用。';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed => '无法加载你保存的样式。';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => '样式名称';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => '保存样式';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => '保存';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => '重命名样式';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => '重命名';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      '已经使用此样式的字幕会保持原样。';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '应用 $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return '$name 的更多选项';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return '拖动以调整 $name 的顺序';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return '已保存为“$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => '无法保存样式。';

  @override
  String get videoEditorTitleStylesLabel => '样式';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel => '此文字可用的已保存样式';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      '还没有保存任何样式。把文字调成你喜欢的样子，保存到这里，下个视频就能直接复用。';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      '已经使用此样式的文字会保持原样。';

  @override
  String get videoEditorEffectStylesTitle => '特效样式';

  @override
  String get videoEditorEffectStylesReadyMade => '现成样式';

  @override
  String get videoEditorEffectStyleHomeVideo => '家庭录像';

  @override
  String get videoEditorEffectStyleSilentMovie => '默片';

  @override
  String get videoEditorEffectStyleDaydream => '白日梦';

  @override
  String get videoEditorEffectStyleSummerEvening => '夏日傍晚';

  @override
  String get videoEditorEffectStyleClubNight => '夜店之夜';

  @override
  String get videoEditorEffectStyleNeonRain => '霓虹雨夜';

  @override
  String get videoEditorEffectStyleHauntedNight => '幽灵之夜';

  @override
  String get videoEditorEffectStyleComicAction => '漫画动作';

  @override
  String get videoEditorEffectStylesSaveCurrent => '保存此视频的特效';

  @override
  String get videoEditorEffectStylesApplyReplaces => '应用样式会替换此视频的特效。点撤销即可恢复。';

  @override
  String get videoEditorEffectStylesNothingToSave => '先给这个视频加一个特效，再在这里保存这个样式。';

  @override
  String get videoEditorEffectStylesEmpty =>
      '还没有保存任何样式。把你的特效组合保存到这里，下个视频一点就能用上同样的效果。';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      '已经使用此样式的视频会保留它们的特效。';

  @override
  String get videoEditorCaptionsPresetClassic => '经典';

  @override
  String get videoEditorCaptionsPresetKaraoke => '卡拉OK';

  @override
  String get videoEditorCaptionsPresetPop => '波普';

  @override
  String get videoEditorCaptionsPresetZoom => '缩放';

  @override
  String get videoEditorCaptionsPresetSpring => '弹跳';

  @override
  String get videoEditorCaptionsPresetMono => '等宽';

  @override
  String get videoEditorCaptionsPresetHeadline => '标题';

  @override
  String get videoEditorCaptionsPresetTypewriter => '打字机';

  @override
  String get videoEditorCaptionsPresetMarker => '马克笔';

  @override
  String get videoEditorCaptionsPresetScript => '手写体';

  @override
  String get videoEditorCaptionsPresetRetro => '复古';

  @override
  String get videoEditorCaptionsPresetElegant => '优雅';

  @override
  String get videoEditorCaptionsPresetBubble => '泡泡';

  @override
  String get videoEditorCaptionsPresetNeon => '霓虹';

  @override
  String get videoEditorCaptionsPresetBold => '粗体';

  @override
  String get videoEditorCaptionsPresetDreamy => '梦幻';

  @override
  String get videoEditorCaptionsPresetOcean => '海洋';

  @override
  String get videoEditorCaptionsPresetSunny => '阳光';

  @override
  String get videoEditorCaptionsPresetHandwritten => '手写';

  @override
  String get videoEditorCaptionsPresetSerif => '衬线';

  @override
  String get videoEditorCaptionsPresetStamp => '印章';

  @override
  String get videoEditorCaptionsPresetOutline => '描边';

  @override
  String get videoEditorCaptionsPresetSpotlight => '聚光灯';

  @override
  String get videoEditorCaptionsPresetHype => '燃爆';

  @override
  String get videoEditorCaptionsPresetMinimal => '极简';

  @override
  String get videoEditorCaptionsPresetHighlighter => '荧光笔';

  @override
  String get videoEditorCaptionsPresetGlow => '发光';

  @override
  String get videoEditorCaptionsPresetComic => '漫画';

  @override
  String get videoEditorCaptionsPresetCandy => '糖果';

  @override
  String get videoEditorCaptionsPresetArcade => '街机';

  @override
  String get videoEditorCaptionsPresetCinema => '电影';

  @override
  String get videoEditorCaptionsPresetWordBox => '单词方框';

  @override
  String get videoEditorCaptionsPresetWordPop => '单词弹出';

  @override
  String get videoEditorCaptionsPresetSingAlong => '跟唱';

  @override
  String get videoEditorCaptionsPresetTeleprompter => '提词器';

  @override
  String get videoEditorCaptionsPresetOneWord => '单个词';

  @override
  String get videoEditorCaptionsPresetTyping => '打字';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => '电影黄';

  @override
  String get videoEditorCaptionsPresetTerminal => '终端';

  @override
  String get videoEditorOpenTextSemanticLabel => '打开文字编辑器';

  @override
  String get videoEditorOpenDrawSemanticLabel => '打开涂鸦编辑器';

  @override
  String get videoEditorOpenBlurSemanticLabel => '模糊或像素化视频的一部分';

  @override
  String get videoEditorOpenFilterSemanticLabel => '打开滤镜编辑器';

  @override
  String get videoEditorOpenStickerSemanticLabel => '打开贴纸编辑器';

  @override
  String get videoEditorAudioVisualizerLabel => '音频可视化';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel => '添加随声音律动的可视化效果';

  @override
  String get videoEditorAudioVisualizerColorLabel => '可视化颜色';

  @override
  String get videoEditorAudioVisualizerStyleBars => '柱状';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => '镜像';

  @override
  String get videoEditorAudioVisualizerStyleWave => '波形';

  @override
  String get videoEditorAudioVisualizerStyleCircle => '圆环';

  @override
  String get videoEditorAudioVisualizerStyleVoice => '语音';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => '方块';

  @override
  String get videoEditorAudioVisualizerStyleBlob => '气泡';

  @override
  String get videoEditorAudioVisualizerAdd => '添加可视化';

  @override
  String get videoEditorAudioVisualizerDensityLabel => '密度';

  @override
  String get videoEditorAudioVisualizerDensityFewer => '更少';

  @override
  String get videoEditorAudioVisualizerDensityMore => '更多';

  @override
  String get videoEditorAudioVisualizerReactionLabel => '反应';

  @override
  String get videoEditorAudioVisualizerReactionCalm => '平缓';

  @override
  String get videoEditorAudioVisualizerReactionLively => '活跃';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => '柱宽';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => '细';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => '宽';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => '示例节拍';

  @override
  String get videoEditorSaveDraftTitle => '保存草稿？';

  @override
  String get videoEditorSaveDraftSubtitle => '把编辑内容留到以后，或丢弃并离开编辑器。';

  @override
  String get videoEditorSaveDraftButton => '保存草稿';

  @override
  String get videoEditorDiscardChangesButton => '丢弃修改';

  @override
  String get videoEditorKeepEditingButton => '继续编辑';

  @override
  String get videoEditorDeleteLayerDropZone => '删除图层放置区';

  @override
  String get videoEditorReleaseToDeleteLayer => '松开删除图层';

  @override
  String get videoEditorDoneLabel => '完成';

  @override
  String get videoEditorPlayPauseSemanticLabel => '播放或暂停视频';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return '分割位置无效。两段都必须至少 ${minDurationMs}ms 长。';
  }

  @override
  String get videoEditorSaveSelectedClip => '保存选中片段';

  @override
  String get videoEditorSaveClip => '保存片段';

  @override
  String get videoEditorClipSavedSuccess => '片段已保存到作品库';

  @override
  String get videoEditorClipSaveFailed => '片段保存失败';

  @override
  String get videoEditorColorPickerSemanticLabel => '取色器';

  @override
  String get videoEditorUndoSemanticLabel => '撤销';

  @override
  String get videoEditorRedoSemanticLabel => '重做';

  @override
  String get videoEditorTextColorSemanticLabel => '文字颜色';

  @override
  String get videoEditorTextAlignmentSemanticLabel => '文字对齐';

  @override
  String get videoEditorTextBackgroundSemanticLabel => '文字背景';

  @override
  String get videoEditorTextDontWrap => '不换行';

  @override
  String get videoEditorTextWrapAtEdges => '在边缘换行';

  @override
  String get videoEditorTextEffectsSemanticLabel => '文字样式';

  @override
  String get videoEditorTextOutline => '描边';

  @override
  String get videoEditorTextOutlineThickness => '描边粗细';

  @override
  String get videoEditorTextOutlineColor => '描边颜色';

  @override
  String get videoEditorTextShadow => '阴影';

  @override
  String get videoEditorTextShadowStrength => '阴影强度';

  @override
  String get videoEditorTextShadowColor => '阴影颜色';

  @override
  String get videoEditorTextLook => '效果';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => '流光';

  @override
  String get videoEditorTextLookHollow => '镂空';

  @override
  String get videoEditorTextLookChrome => '镀铬';

  @override
  String get videoEditorTextLookBreathe => '呼吸';

  @override
  String get videoEditorTextLookEclipse => '日食';

  @override
  String get videoEditorTextLookOnFire => '燃烧';

  @override
  String get videoEditorTextLookGold => '黄金';

  @override
  String get videoEditorTextLookFillUp => '注满';

  @override
  String get videoEditorTextLookDrip => '滴落';

  @override
  String get videoEditorTextLookPixel => '像素';

  @override
  String get videoEditorTextLookJelly => '果冻';

  @override
  String get videoEditorTextLookZoomTrail => '缩放拖影';

  @override
  String get videoEditorTextLookSnowedIn => '积雪';

  @override
  String get videoEditorTextLookDancing => '跳舞';

  @override
  String get videoEditorTextLookScramble => '乱码';

  @override
  String get videoEditorTextLookLava => '熔岩';

  @override
  String get videoEditorTextLookCodeRain => '代码雨';

  @override
  String get videoEditorTextLookSplitFlap => '翻牌';

  @override
  String get videoEditorTextLookEarthquake => '地震';

  @override
  String get videoEditorTextLookShatter => '碎裂';

  @override
  String get videoEditorTextLookCoinFlip => '抛硬币';

  @override
  String get videoEditorTextLookDomino => '多米诺';

  @override
  String get videoEditorTextLookOnStrings => '悬线';

  @override
  String get videoEditorTextLookRansomNote => '剪报字';

  @override
  String get videoEditorTextLookMagnifier => '放大镜';

  @override
  String get videoEditorTextLookLeopard => '豹纹';

  @override
  String get videoEditorTextLookDiscoBall => '迪斯科球';

  @override
  String get videoEditorTextLookSprayPaint => '喷漆';

  @override
  String get videoEditorTextLookSynthwave => '合成波';

  @override
  String get videoEditorTextLookTumble => '掉落';

  @override
  String get videoEditorTextLookBlownAway => '随风而散';

  @override
  String get videoEditorTextLookGooglyEyes => '活动眼珠';

  @override
  String get videoEditorTextLookLittleLegs => '小短腿';

  @override
  String get videoEditorTextLookRedacted => '涂黑';

  @override
  String get videoEditorTextLookClouds => '云朵';

  @override
  String get videoEditorTextLookWordTiles => '字母牌';

  @override
  String get videoEditorTextLookSparkler => '仙女棒';

  @override
  String get videoEditorTextLookContourLines => '等高线';

  @override
  String get videoEditorTextLookSlotMachine => '老虎机';

  @override
  String get videoEditorTextLookPopcorn => '爆米花';

  @override
  String get videoEditorTextLookWhirlwind => '旋风';

  @override
  String get videoEditorTextLookParachutes => '降落伞';

  @override
  String get videoEditorTextLookStrength => '效果强度';

  @override
  String get videoEditorTextLineHeight => '行高';

  @override
  String get videoEditorTextLetterSpacing => '字间距';

  @override
  String get videoEditorTextBold => '粗体';

  @override
  String get videoEditorTextItalic => '斜体';

  @override
  String get videoEditorTextUnderline => '下划线';

  @override
  String get videoEditorTextStrikethrough => '删除线';

  @override
  String get videoEditorTextUppercase => '全部大写';

  @override
  String get videoEditorTextCurve => '弯曲';

  @override
  String get videoEditorTextStyleFormat => '格式';

  @override
  String get videoEditorTextThickness => '粗细';

  @override
  String get videoEditorTextStrength => '强度';

  @override
  String get videoEditorTextStyleInUse => '使用中';

  @override
  String get videoEditorTextFillSolid => '纯色';

  @override
  String get videoEditorTextFillGradient => '渐变';

  @override
  String get videoEditorTextGradientPresets => '预设';

  @override
  String get videoEditorTextGradientColors => '颜色';

  @override
  String get videoEditorTextGradientAddColor => '添加颜色';

  @override
  String get videoEditorTextGradientRemoveColor => '移除最后一种颜色';

  @override
  String get videoEditorTextGradientSunset => '日落';

  @override
  String get videoEditorTextGradientOcean => '海洋';

  @override
  String get videoEditorTextGradientRainbow => '彩虹';

  @override
  String get videoEditorTextGradientMint => '薄荷';

  @override
  String get videoEditorTextGradientCandy => '糖果';

  @override
  String get videoEditorTextGradientAurora => '极光';

  @override
  String get videoEditorTextGradientLeftToRight => '从左到右';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight => '从左上到右下';

  @override
  String get videoEditorTextGradientTopToBottom => '从上到下';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft => '从右上到左下';

  @override
  String get videoEditorTextGradientRightToLeft => '从右到左';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft => '从右下到左上';

  @override
  String get videoEditorTextGradientBottomToTop => '从下到上';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight => '从左下到右上';

  @override
  String get videoEditorFontSemanticLabel => '字体';

  @override
  String get videoEditorFontCategorySans => '无衬线';

  @override
  String get videoEditorFontCategoryHeadline => '标题';

  @override
  String get videoEditorFontCategoryScript => '花体与手写';

  @override
  String get videoEditorFontCategorySerif => '衬线';

  @override
  String get videoEditorFontCategoryEffect => '描边与特效';

  @override
  String get videoEditorFontCategoryMono => '等宽与科技';

  @override
  String get videoEditorFontCategoryThemed => '主题';

  @override
  String get videoEditorFontCategoryOtherScripts => '其他文字';

  @override
  String get videoEditorStickerCategoryParty => '派对与音乐';

  @override
  String get videoEditorStickerCategoryHands => '手势与面孔';

  @override
  String get videoEditorStickerCategoryRetro => '复古与科技';

  @override
  String get videoEditorStickerCategoryTravel => '运动与旅行';

  @override
  String get videoEditorStickerCategorySigns => '标志牌';

  @override
  String get videoEditorStickerCategoryEveryday => '日常与美妆';

  @override
  String get videoEditorNoStickersFound => '没有找到贴纸';

  @override
  String get videoEditorNoStickersAvailable => '暂无贴纸';

  @override
  String get videoEditorFailedLoadStickers => '贴纸加载失败';

  @override
  String get videoEditorVoiceOverLabel => '配音';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return '录音 $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => '录制配音';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => '开始录制';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => '停止录制';

  @override
  String get videoEditorVoiceOverHint => '点按录制。想录几条就录几条。';

  @override
  String get videoEditorCensorHint => '在想要隐藏的地方拖动。';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条录音',
      one: '1 条录音',
      zero: '0 条录音',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => '删除最后一条录音';

  @override
  String get videoEditorVoiceOverPermissionTitle => '需要麦克风权限';

  @override
  String get videoEditorVoiceOverPermissionBody => '允许访问麦克风才能录制配音。';

  @override
  String get videoEditorVoiceOverOpenSettings => '打开设置';

  @override
  String get videoEditorVoiceOverRecordingStarted => '录制已开始';

  @override
  String get videoEditorVoiceOverRecordingSaved => '录音已保存';

  @override
  String get videoEditorVoiceOverTooLong => '录音比你的视频还长';

  @override
  String get videoEditorPlaySemanticLabel => '播放';

  @override
  String get videoEditorPauseSemanticLabel => '暂停';

  @override
  String get videoEditorVolumeSemanticLabel => '调节音量';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return '音量 $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => '滑动调节';

  @override
  String get videoEditorDetachLabel => '分离';

  @override
  String get videoEditorDetachSemanticLabel => '把选中片段从时间线分离';

  @override
  String get videoEditorDetachTitle => '分离片段';

  @override
  String get videoEditorDetachDescription => '片段会移到画布上，你可以随意摆放。时间线上由什么来顶替它的位置？';

  @override
  String get videoEditorDetachReplaceRemove => '无';

  @override
  String get videoEditorDetachReplaceRemoveDetail => '合上空档——后面的一切都会提前开始。';

  @override
  String get videoEditorDetachReplaceColor => '颜色';

  @override
  String get videoEditorDetachReplaceColorDetail => '按片段原来的时长显示一块纯色。';

  @override
  String get videoEditorDetachReplaceImage => '照片';

  @override
  String get videoEditorDetachReplaceImageDetail => '拍一张照片来顶替它的位置。';

  @override
  String get videoEditorDetachedClipLabel => '已分离的片段';

  @override
  String get videoEditorDetachProgressLabel => '正在分离你的片段…';

  @override
  String get videoEditorDetachFailed => '没能分离那个片段。你的时间线没有改动。';

  @override
  String get videoEditorFreezeFrameLabel => '定格';

  @override
  String get videoEditorFreezeFrameSemanticLabel => '定格播放头所在的画面';

  @override
  String get videoEditorFreezeFrameProgressLabel => '正在定格画面…';

  @override
  String get videoEditorFreezeFrameFailed => '没能定格那个画面。你的时间线没有改动。';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip => '把播放头移到选中的片段内才能定格画面。';

  @override
  String get videoEditorDetachImagePickFailed => '这张照片加载不了。';

  @override
  String get videoEditorReattachLabel => '放回时间线';

  @override
  String get videoEditorReattachSemanticLabel => '把选中片段放回时间线';

  @override
  String get videoEditorBackdropLabel => '背景';

  @override
  String get videoEditorBackdropSemanticLabel => '更换占住这个位置的背景';

  @override
  String get videoEditorBackdropTitle => '更换背景';

  @override
  String get videoEditorBackdropDescription => '这个位置会按你分离的片段的时长显示一张静止画面。要显示什么？';

  @override
  String get videoEditorBackdropColorDetail => '选一块纯色，或者调整现在这块。';

  @override
  String get videoEditorBackdropImageDetail => '重新拍一张照片来占住位置。';

  @override
  String get videoEditorBackdropProgressLabel => '正在更换背景…';

  @override
  String get videoEditorBackdropFailed => '没能更换那个背景。这个位置还是原来的背景。';

  @override
  String get videoEditorChromaKeyLabel => '颜色蒙版';

  @override
  String get videoEditorChromaKeyTitle => '颜色蒙版';

  @override
  String get videoEditorChromaKeySemanticLabel => '为这个片段设置颜色蒙版';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel => '放弃颜色蒙版改动';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => '应用颜色蒙版';

  @override
  String get videoEditorOpacityLabel => '不透明度';

  @override
  String get videoEditorOpacitySemanticLabel => '设置所选图层的透明程度';

  @override
  String get videoEditorBlendLabel => '混合';

  @override
  String get videoEditorBlendSemanticLabel => '将所选图层与下方视频混合';

  @override
  String get videoEditorBlendModeNormal => '正常';

  @override
  String get videoEditorBlendModeMultiply => '正片叠底';

  @override
  String get videoEditorBlendModeScreen => '滤色';

  @override
  String get videoEditorBlendModeOverlay => '叠加';

  @override
  String get videoEditorBlendModeSoftLight => '柔光';

  @override
  String get videoEditorBlendModeDarken => '变暗';

  @override
  String get videoEditorBlendModeLighten => '变亮';

  @override
  String get videoEditorBlendModeAdd => '相加';

  @override
  String get videoEditorBlendModeDifference => '差值';

  @override
  String get videoEditorShapeMaskLabel => '形状蒙版';

  @override
  String get videoEditorShapeMaskSemanticLabel => '将所选项目显示在形状内';

  @override
  String get videoEditorShapeMaskHint => '拖动可移动形状。双指捏合可调整大小或旋转，拖动控制点可拉伸形状。';

  @override
  String get videoEditorShapeMaskNone => '无';

  @override
  String get videoEditorShapeMaskCustom => '自定义';

  @override
  String get videoEditorShapeMaskDrawHint => '点按以在区域周围放置点。';

  @override
  String get videoEditorShapeMaskCloseHint => '点按第一个点即可闭合形状。';

  @override
  String get videoEditorShapeMaskPointsHint => '拖动点可移动它。拖动小圆点可添加新的点。';

  @override
  String get videoEditorShapeMaskDeletePoint => '删除点';

  @override
  String get videoEditorShapeMaskCircle => '圆形';

  @override
  String get videoEditorShapeMaskRectangle => '矩形';

  @override
  String get videoEditorShapeMaskHeart => '心形';

  @override
  String get videoEditorShapeMaskStar => '星形';

  @override
  String get videoEditorShapeMaskTriangle => '三角形';

  @override
  String get videoEditorShapeMaskDiamond => '菱形';

  @override
  String get videoEditorShapeMaskHexagon => '六边形';

  @override
  String get videoEditorShapeMaskSpeechBubble => '气泡';

  @override
  String get videoEditorShapeMaskLinear => '线性';

  @override
  String get videoEditorShapeMaskInvert => '反转';

  @override
  String get videoEditorShapeMaskSoftnessLabel => '柔和度';

  @override
  String get videoEditorShapeMaskSoftnessSharp => '锐利';

  @override
  String get videoEditorShapeMaskSoftnessSoft => '柔和';

  @override
  String get videoEditorShapeMaskCornersLabel => '边角';

  @override
  String get videoEditorShapeMaskCornersSquare => '直角';

  @override
  String get videoEditorShapeMaskCornersRound => '圆角';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      '添加关键帧，移动播放头，然后再次打开蒙版来移动、缩放、旋转形状或柔化边缘。形状会在关键帧之间平滑移动。';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel => '编辑形状蒙版关键帧';

  @override
  String get videoEditorShapeMaskBackgroundLabel => '背景';

  @override
  String get videoEditorChromaKeyAutoDetect => '自动识别';

  @override
  String get videoEditorChromaKeyPresetGreen => '绿色';

  @override
  String get videoEditorChromaKeyPresetBlue => '蓝色';

  @override
  String get videoEditorChromaKeyScreenColorLabel => '要抠掉的颜色';

  @override
  String get videoEditorChromaKeyAmountLabel => '强度';

  @override
  String get videoEditorChromaKeyAmountHint => '这个颜色被抠掉多少';

  @override
  String get videoEditorChromaKeyEdgeLabel => '柔化边缘';

  @override
  String get videoEditorChromaKeyEdgeHint => '让抠像边缘更柔和，头发不会毛刺';

  @override
  String get videoEditorChromaKeySpillLabel => '去除色偏';

  @override
  String get videoEditorChromaKeySpillHint => '把这个颜色映在主体上的色偏去掉';

  @override
  String get videoEditorChromaKeyFineTune => '微调';

  @override
  String get videoEditorChromaKeyBackgroundLabel => '替换为';

  @override
  String get videoEditorChromaKeyBackgroundNone => '无';

  @override
  String get videoEditorChromaKeyBackgroundBlack => '黑色';

  @override
  String get videoEditorChromaKeyBackgroundColor => '颜色';

  @override
  String get videoEditorChromaKeyBackgroundImage => '照片';

  @override
  String get videoEditorChromaKeyBackgroundVideo => '片段';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint => '片段后面的内容会透出来。';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      '想换背景？鲜艳的纯色或光线均匀的白墙都可以，只要铺满整个画面，而且你身上没有这个颜色。';

  @override
  String get videoEditorChromaKeyDetectFailed => '画面边缘没找到一种均匀的颜色。可以改为手动选颜色。';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      '读取片段花的时间太长了。再试一次「自动识别」，或者手动选颜色。';

  @override
  String get videoEditorChromaKeyTapToPick => '点按要去掉的颜色';

  @override
  String get videoEditorChromaKeyDetecting => '正在查找要去掉的颜色…';

  @override
  String get videoEditorChromaKeyPickClipTitle => '选个片段';

  @override
  String get videoEditorChromaKeyNoLibraryClips => '作品库是空的。先存一个片段，就能拿它当背景了。';

  @override
  String get videoEditorChromaKeyImagePickFailed => '这张图片加载不了。';

  @override
  String get videoEditorChromaKeyRemove => '移除颜色蒙版';

  @override
  String get videoEditorChromaKeyFailed => '颜色蒙版没能应用。你的片段没有改动。';

  @override
  String get videoEditorChromaKeyRemoveFailed => '颜色蒙版没能移除。你的片段没有改动。';

  @override
  String get videoEditorChromaKeyApplying => '正在应用颜色蒙版…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      '这台设备无法显示实时预览。导出时你的设置仍然生效。';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return '片段 $index';
  }

  @override
  String get videoEditorDeleteLabel => '删除';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => '删除选中项';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => '每图帧数';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 帧',
      one: '1 帧',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => '帧数';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '每图 $count 帧';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return '定格动画第 $position 帧，共 $total 帧';
  }

  @override
  String get videoEditorEditLabel => '编辑';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => '编辑选中项';

  @override
  String get videoEditorDuplicateLabel => '创建副本';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel => '复制选中项';

  @override
  String get videoEditorCombineLabel => '合并';

  @override
  String get videoEditorSeparateLabel => '拆开';

  @override
  String get videoEditorSeparateDrawingSemanticLabel => '把涂鸦拆分为单独的笔画';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel => '把选中的涂鸦合并为一个图层';

  @override
  String get videoEditorSplitLabel => '分割';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => '分割选中片段';

  @override
  String get videoEditorExtractAudioLabel => '提取音频';

  @override
  String get videoEditorClipAudioTitle => '片段音频';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel => '从片段提取音频并静音原声';

  @override
  String get videoEditorExtractAudioNoLocalFile => '无法提取音频：片段不在本地。';

  @override
  String get videoEditorExtractAudioFailed => '无法提取音频，请重试。';

  @override
  String get videoEditorSpeedLabel => '速度';

  @override
  String get videoEditorSetClipSpeedSemanticLabel => '设置选中片段的播放速度';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel => '设置选中声音的播放速度';

  @override
  String get videoEditorReverseLabel => '倒放';

  @override
  String get videoEditorReverseClipSemanticLabel => '切换选中片段的倒放';

  @override
  String get videoEditorReverseProgressLabel => '稍等，正在倒放你的片段';

  @override
  String get videoEditorTransformLabel => '变换';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel => '裁剪、旋转或翻转选中片段';

  @override
  String get videoEditorTransformProgressLabel => '稍等，正在变换你的片段';

  @override
  String get videoEditorTransformFailed => '无法变换片段，请重试。';

  @override
  String get videoEditorTransformNoLocalFile => '无法变换：片段不在本地。';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel => '裁剪、旋转或翻转选中帧';

  @override
  String get videoEditorTransformFrameProgressLabel => '稍等，正在处理你的帧';

  @override
  String get videoEditorTransformFrameFailed => '无法处理该帧，请重试。';

  @override
  String get videoEditorTransformRotateLabel => '旋转';

  @override
  String get videoEditorTransformFlipLabel => '翻转';

  @override
  String get videoEditorTransformResetLabel => '重置';

  @override
  String get videoEditorTransformApplySemanticLabel => '应用变换';

  @override
  String get videoEditorTransformCancelSemanticLabel => '取消变换';

  @override
  String get videoEditorTransformPlayLabel => '播放';

  @override
  String get videoEditorTransformPauseLabel => '暂停';

  @override
  String get videoEditorReverseNoLocalFile => '无法倒放：片段不在本地。';

  @override
  String get videoEditorReverseFailed => '无法倒放片段，请重试。';

  @override
  String get videoEditorBoomerangLabel => '回旋镖';

  @override
  String get videoEditorBoomerangClipSemanticLabel => '切换选中片段的回旋镖效果';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel => '将选中片段做成一个回旋镖';

  @override
  String get videoEditorBoomerangProgressLabel => '稍等，正在制作你的回旋镖';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return '回旋镖会把画面播放两遍。请先剪到 $seconds 秒以内。';
  }

  @override
  String get videoEditorBoomerangNoLocalFile => '无法制作回旋镖：片段不在本地。';

  @override
  String get videoEditorBoomerangOriginalMissing => '原始素材已不存在，因此该片段会保持回旋镖效果。';

  @override
  String get videoEditorBoomerangFailed => '无法制作回旋镖，请重试。';

  @override
  String get videoEditorStabilizeLabel => '防抖';

  @override
  String get videoEditorStabilizeSemanticLabel => '切换选中片段的防抖';

  @override
  String get videoEditorStabilizeProgressLabel => '稍等，正在为你的片段防抖';

  @override
  String get videoEditorStabilizeZoomHint => '会稍微放大画面，让镜头更稳。';

  @override
  String get videoEditorUnstabilizeProgressLabel => '稍等，正在恢复原片';

  @override
  String get videoEditorStabilizeNoLocalFile => '无法防抖：片段不在本地。';

  @override
  String get videoEditorStabilizeFailed => '无法为片段防抖，请重试。';

  @override
  String get videoEditorUnstabilizeOriginalMissing => '原始素材已不存在，因此该片段会保持防抖。';

  @override
  String get videoEditorUnstabilizeFailed => '无法关闭防抖，请重试。';

  @override
  String get videoEditorSpeedSheetTitle => '片段速度';

  @override
  String get videoEditorSoundSpeedSheetTitle => '声音速度';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return '速度 $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => '恒定';

  @override
  String get videoEditorSpeedModeCurve => '曲线';

  @override
  String get videoEditorSpeedSmoothTitle => '流畅慢动作';

  @override
  String get videoEditorSpeedSmoothDescription => '混合相邻画面，让慢动作更流畅。快速动作可能留下重影。';

  @override
  String get videoEditorSpeedSmoothUnavailable => '把片段调到 1× 以下即可使用。';

  @override
  String get videoEditorSpeedCurveCustom => '自定义';

  @override
  String get videoEditorSpeedCurveMontage => '蒙太奇';

  @override
  String get videoEditorSpeedCurveHero => '英雄';

  @override
  String get videoEditorSpeedCurveBullet => '子弹时间';

  @override
  String get videoEditorSpeedCurveFlashIn => '快速进入';

  @override
  String get videoEditorSpeedCurveFlashOut => '快速退出';

  @override
  String get videoEditorSpeedCurveHint => '向上拖动点加速，向下拖动减速';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return '速度点 $index/$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return '时长 $seconds 秒';
  }

  @override
  String get videoEditorFadeLabel => '淡入淡出';

  @override
  String get videoEditorFadeSoundSemanticLabel => '设置选中声音的淡入淡出';

  @override
  String get videoEditorFadeEffectSemanticLabel => '设置选中效果的淡入淡出';

  @override
  String get videoEditorFadeSheetTitle => '淡入淡出';

  @override
  String get videoEditorFadeInLabel => '淡入';

  @override
  String get videoEditorFadeOutLabel => '淡出';

  @override
  String get videoEditorDuckingLabel => '人声避让';

  @override
  String get videoEditorDuckingSemanticLabel => '有人说话时降低所选声音';

  @override
  String get videoEditorFitClipsLabel => '适配片段';

  @override
  String get videoEditorFitClipsSemanticLabel => '让片段适配这个声音';

  @override
  String get videoEditorUnlockClipsSemanticLabel => '解除片段与这个声音的锁定';

  @override
  String get videoEditorClipsFitToSound => '片段已适配声音。修剪其中一个，其余片段会自动调整。';

  @override
  String get videoEditorClipsUnlockedFromSound => '已解除片段与声音的锁定。';

  @override
  String get videoEditorClipsCannotFitSound => '片段太多，无法适配这个声音。';

  @override
  String get videoEditorSoundLockedSemanticLabel => '片段已锁定到这个声音';

  @override
  String get videoEditorDuckingSheetTitle => '给人声让路';

  @override
  String get videoEditorDuckingSwitchLabel => '有人说话时降低音量';

  @override
  String get videoEditorDuckingDescription => '配音说话时自动变小，说完再恢复。';

  @override
  String get videoEditorDuckingNoVoiceOverHint => '录一段配音，你一说话这个声音就会变小。';

  @override
  String get videoEditorDuckingStrengthLabel => '降低多少';

  @override
  String get videoEditorVoiceEffectLabel => '变声';

  @override
  String get videoEditorVoiceEffectSemanticLabel => '为选中的声音添加变声效果';

  @override
  String get videoEditorVoiceEffectSheetTitle => '变声效果';

  @override
  String get videoEditorVoiceEffectOriginal => '原声';

  @override
  String get videoEditorVoiceEffectHighPitch => '花栗鼠';

  @override
  String get videoEditorVoiceEffectLowPitch => '低沉';

  @override
  String get videoEditorVoiceEffectRobot => '机器人';

  @override
  String get videoEditorVoiceEffectEcho => '回声';

  @override
  String get videoEditorVoiceEffectReverb => '混响';

  @override
  String get videoEditorVoiceEffectTelephone => '电话';

  @override
  String get videoEditorVoiceEffectMegaphone => '扩音器';

  @override
  String get videoEditorVoiceEffectUnderwater => '水下';

  @override
  String get videoEditorVoiceEffectSlowedReverb => '慢速 + 混响';

  @override
  String get videoEditorVoiceEffectPitch => '音调';

  @override
  String get videoEditorVoiceEffectOriginalDescription => '保持录制时的样子';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => '又高又尖';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => '低沉有力';

  @override
  String get videoEditorVoiceEffectRobotDescription => '平直的金属声';

  @override
  String get videoEditorVoiceEffectEchoDescription => '一遍又一遍地回弹';

  @override
  String get videoEditorVoiceEffectReverbDescription => '像在大厅里一样回响';

  @override
  String get videoEditorVoiceEffectTelephoneDescription => '单薄，像老式电话';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => '响亮又沙哑';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => '沉闷又摇晃';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription => '缓慢、低沉、如梦似幻';

  @override
  String get videoEditorVoiceEffectLessNoise => '减少噪音';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle => '去除嘶嘶声、风扇声和室内噪音';

  @override
  String get videoEditorVoiceEffectApplying => '正在应用变声效果';

  @override
  String get videoEditorVoiceEffectFailed => '无法更改声音，请重试。';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel => '调整选中片段的低音、中音和高音';

  @override
  String get videoEditorEqualizerSoundSemanticLabel => '调整选中声音的低音、中音和高音';

  @override
  String get videoEditorEqualizerSheetTitle => '均衡器';

  @override
  String get videoEditorEqualizerVoice => '人声清晰';

  @override
  String get videoEditorEqualizerBassy => '低音增强';

  @override
  String get videoEditorEqualizerBright => '明亮';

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
  String get videoEditorEqualizerCurveHint => '上下拖动一个点';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '降低 $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '提高 $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => '转场';

  @override
  String get videoEditorTransitionNone => '无';

  @override
  String get videoEditorTransitionDissolve => '叠化';

  @override
  String get videoEditorTransitionFadeToBlack => '淡入黑场';

  @override
  String get videoEditorTransitionFadeToWhite => '淡入白场';

  @override
  String get videoEditorTransitionSlide => '滑动';

  @override
  String get videoEditorTransitionPush => '推入';

  @override
  String get videoEditorTransitionWipe => '擦除';

  @override
  String get videoEditorTransitionZoomIn => '放大';

  @override
  String get videoEditorTransitionZoomOut => '缩小';

  @override
  String get videoEditorTransitionSpin => '旋转';

  @override
  String get videoEditorTransitionWhipPan => '甩镜';

  @override
  String get videoEditorTransitionBlur => '模糊';

  @override
  String get videoEditorTransitionGlitch => '故障';

  @override
  String get videoEditorTransitionFlash => '闪光';

  @override
  String get videoEditorTransitionIris => '圆形展开';

  @override
  String get videoEditorTransitionStretch => '拉伸';

  @override
  String get videoEditorTransitionLightLeak => '漏光';

  @override
  String get videoEditorTransitionClockWipe => '时钟擦除';

  @override
  String get videoEditorTransitionDiagonalWipe => '斜向擦除';

  @override
  String get videoEditorTransitionFlip => '翻转';

  @override
  String get videoEditorTransitionCube => '立方体';

  @override
  String get videoEditorTransitionInk => '墨水';

  @override
  String get videoEditorTransitionGlass => '碎玻璃';

  @override
  String get videoEditorTransitionWave => '水波';

  @override
  String get videoEditorTransitionSmoke => '烟雾';

  @override
  String get videoEditorTransitionButtonSemanticLabel => '编辑转场';

  @override
  String get videoEditorLoopTransitionSheetTitle => '循环转场';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel => '编辑循环转场';

  @override
  String get videoEditorTransitionDuration => '时长';

  @override
  String get videoEditorTransitionDurationLimitedHint => '已缩短，避免与相邻转场重叠。';

  @override
  String get videoEditorTransitionCurve => '曲线';

  @override
  String get videoEditorTransitionDirection => '方向';

  @override
  String get videoEditorTransitionDirectionLeft => '向左';

  @override
  String get videoEditorTransitionDirectionRight => '向右';

  @override
  String get videoEditorTransitionDirectionUp => '向上';

  @override
  String get videoEditorTransitionDirectionDown => '向下';

  @override
  String get videoEditorTransitionDirectionUpLeft => '向左上';

  @override
  String get videoEditorTransitionDirectionUpRight => '向右上';

  @override
  String get videoEditorTransitionDirectionDownLeft => '向左下';

  @override
  String get videoEditorTransitionDirectionDownRight => '向右下';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return '缓动曲线 $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => '动画';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel => '编辑图层动画';

  @override
  String get videoEditorKeyframeAdd => '添加关键帧';

  @override
  String get videoEditorKeyframeRemove => '移除关键帧';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return '跳到 $time 的关键帧';
  }

  @override
  String get videoEditorKeyframesLabel => '关键帧';

  @override
  String get videoEditorKeyframesButtonSemanticLabel => '编辑图层关键帧';

  @override
  String get videoEditorKeyframesHint =>
      '添加关键帧，移动播放头，然后移动、缩放或旋转图层。图层会在关键帧之间平滑移动。';

  @override
  String get videoEditorClipKeyframesHint =>
      '添加关键帧，移动播放头，然后拖动、缩放或旋转视频。视频会在关键帧之间平滑移动。';

  @override
  String get videoEditorClipKeyframesSemanticLabel => '平移、缩放和旋转片段';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel => '片段中的播放头';

  @override
  String get videoEditorTrackLabel => '跟踪';

  @override
  String get videoEditorTrackButtonSemanticLabel => '让图层跟随移动的物体';

  @override
  String get videoEditorTrackRegionHint => '框选要跟随的对象';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => '调整框的大小';

  @override
  String get videoEditorTrackStartSemanticLabel => '开始跟踪';

  @override
  String get videoEditorTrackProgressLabel => '正在整个片段中跟踪…';

  @override
  String get videoEditorTrackUnavailable => '此片段无法跟踪。';

  @override
  String get videoEditorTrackNotFollowed => '无法跟踪该对象。请框选细节更多的东西。';

  @override
  String get videoEditorTrackFailed => '跟踪失败，请重试。';

  @override
  String get videoEditorTrackLostPartway => '中途跟丢了，从那里起图层保持不动。';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel => '让效果跟随移动的物体';

  @override
  String get videoEditorTrackEffectLostPartway => '中途跟丢了，从那里起效果保持不动。';

  @override
  String get videoEditorEffectFollowsFramed => '跟随你框选的物体';

  @override
  String get videoEditorEffectStopFollowing => '停止跟随';

  @override
  String get videoEditorLoopLabel => '对齐循环';

  @override
  String get videoEditorLoopSemanticLabel => '对齐循环';

  @override
  String get videoEditorLoopAlreadySmooth => '已经循环得很顺滑了。';

  @override
  String get videoEditorLoopFailed => '无法检查循环，请重试。';

  @override
  String get videoEditorLoopUnavailableTitle => '无法对齐此循环';

  @override
  String get videoEditorLoopUnavailableBody => '“对齐循环”会让视频的结尾与开头吻合，重复播放时看不出跳跃。';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      '这里最后的画面和最初的画面相差太大。视频结尾和开头的画面相近时，效果最好。';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      '它需要普通的视频片段，不能有转场、速度曲线、蒙版、关键帧、照片或定格动画。';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return '仅适用于不超过 $seconds 秒的视频。';
  }

  @override
  String get videoEditorLoopUnavailableBusy => '你的上一次编辑仍在处理中。请稍后再试。';

  @override
  String get videoEditorKeyframeEffect => '效果';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return '从关键帧 $from 到 $to 的运动';
  }

  @override
  String get videoEditorLayerAnimationEnter => '入场';

  @override
  String get videoEditorLayerAnimationLeave => '出场';

  @override
  String get videoEditorLayerAnimationFade => '淡入淡出';

  @override
  String get videoEditorLayerAnimationScale => '缩放';

  @override
  String get videoEditorLayerAnimationScaleFrom => '起始缩放';

  @override
  String get videoEditorLayerAnimationZoom => '放大';

  @override
  String get videoEditorLayerAnimationLoop => '循环';

  @override
  String get videoEditorLayerAnimationWiggle => '摇摆';

  @override
  String get videoEditorLayerAnimationBounce => '弹跳';

  @override
  String get videoEditorLayerAnimationTypewriter => '打字机';

  @override
  String get videoEditorLayerAnimationWordByWord => '逐词';

  @override
  String get videoEditorLayerAnimationDrawOn => '逐笔';

  @override
  String get videoEditorLayerAnimationPulse => '脉动';

  @override
  String get videoEditorLayerAnimationPulseTo => '缩小至';

  @override
  String get videoEditorLayerAnimationWiggleAngle => '倾斜度';

  @override
  String get videoEditorLayerAnimationBounceHeight => '高度';

  @override
  String get videoEditorLayerAnimationFlipSideways => '左右';

  @override
  String get videoEditorLayerAnimationFlipOver => '上下';

  @override
  String get videoEditorLayerAnimationCustomPoint => '自定义';

  @override
  String get videoEditorLayerAnimationPointEnterHint => '点按视频中你想让它滑入的位置';

  @override
  String get videoEditorLayerAnimationPointLeaveHint => '点按视频中你想让它滑出的位置';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel => '完成时间线编辑';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => '播放预览';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => '暂停预览';

  @override
  String get videoEditorAudioUntitledSound => '未命名声音';

  @override
  String get videoEditorAudioUseSound => '使用';

  @override
  String get videoEditorAudioOpenSoundDetails => '打开声音详情';

  @override
  String get videoEditorAudioFileMissing => '音频文件已经不在这台设备上了';

  @override
  String get videoEditorAudioUntitled => '未命名';

  @override
  String get videoEditorAudioAddAudio => '添加音频';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => '暂无声音';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle => '创作者分享音频后，声音会显示在这里';

  @override
  String get videoEditorAudioFailedToLoadTitle => '声音加载失败';

  @override
  String get videoEditorAudioSegmentInstruction => '为你的视频选择音频片段';

  @override
  String get videoEditorAudioSnapToBeat => '吸附到节拍';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 拍',
    );
    return '$seconds 秒 · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => '循环长度';

  @override
  String get videoEditorAudioCategoryCommunity => '社区';

  @override
  String get videoEditorAudioCategoryMySounds => '我的声音';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => '音效';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => '橡皮擦工具';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => '马克笔工具';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => '铅笔工具';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => '霓虹工具';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => '彩虹工具';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => '书法工具';

  @override
  String get videoEditorTimelineLabel => '时间线';

  @override
  String get videoEditorVideoLabel => '视频';

  @override
  String get videoEditorFeedPreviewContent => '避免把内容放在这些区域后面。';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine 原创';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return '无法下载$names的动画。';
  }

  @override
  String get videoEditorLookDownloadFailed => '无法下载此视频中的一个特效，预览将不显示它。';

  @override
  String get videoEditorLookBlocked => '此视频中的一个特效已不可用，因此不会显示。';

  @override
  String get videoEditorEffectUnsupported => '此视频中的一个特效无法在此设备上运行，因此不会显示。';

  @override
  String get videoEditorStickersStill => '静态';

  @override
  String get videoEditorStickersAnimated => '动态';

  @override
  String get videoEditorStickersModeSemanticLabel => '静态或动态贴纸';

  @override
  String get videoEditorStickerSearchHint => '搜索贴纸...';

  @override
  String get videoEditorInfoStickersTitle => '信息';

  @override
  String get videoEditorSocialStickersTitle => '社交';

  @override
  String get videoEditorSocialStickerMention => '提及';

  @override
  String get videoEditorSocialStickerHashtag => '话题标签';

  @override
  String get videoEditorSocialStickerSoundCredit => '声音';

  @override
  String get videoEditorSocialStickerMentionSample => '你的名字';

  @override
  String get videoEditorSocialStickerHashtagSample => '话题';

  @override
  String get videoEditorSocialStickerChoosePerson => '选择一个人';

  @override
  String get videoEditorSocialStickerMentionNote => '对方会在你的帖子中被提及，并收到通知。';

  @override
  String get videoEditorSocialStickerCrew => '伙伴';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first和$second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另外$count人',
      one: '另外$count人',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => '小雨';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => '阿杰';

  @override
  String get videoEditorSocialStickerCrewAdd => '添加成员';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '移除$name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return '拖动以调整 $name 的顺序';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => '至少添加两个人。';

  @override
  String get videoEditorSocialStickerCrewFull => '一个贴纸最多只能放这么多人。';

  @override
  String get videoEditorSocialStickerCrewNote => '上面的每个人都会在你的帖子中被提及，并收到通知。';

  @override
  String get videoEditorSocialStickerHashtagHint => '输入话题标签';

  @override
  String get videoEditorSocialStickerHashtagNote => '也会加到你帖子的话题标签里。';

  @override
  String get videoEditorSocialStickerLyricHint => '一句歌词（可选）';

  @override
  String get videoEditorSocialStickerLink => '链接';

  @override
  String get videoEditorSocialStickerLinkUrlHint => '网址';

  @override
  String get videoEditorSocialStickerLinkTitleHint => '标题（可选）';

  @override
  String get videoEditorSocialStickerLinkNote => '网址会添加到你的帖子里。';

  @override
  String get videoEditorSocialStickerLinkInvalid => '这还不是一个网址。';

  @override
  String get videoEditorSocialStickerPlaylist => '播放列表';

  @override
  String get videoEditorSocialStickerPlaylistSample => '我的全部食谱';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => '标题';

  @override
  String get videoEditorSocialStickerPlaylistNote => '选一个你的公开列表。观众点一下贴纸就能打开它。';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      '还没有公开列表。你在个人资料里设为公开的列表会显示在这里。';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      '观众看不到私密列表。在个人资料里把一个列表设为公开，就能在这里选择它。';

  @override
  String get videoEditorSocialStickerChallenge => '挑战';

  @override
  String get videoEditorSocialStickerChallengeNote => '观众点一下就能打开挑战并参加。';

  @override
  String get videoEditorInteractiveStickersTitle => '互动';

  @override
  String get videoEditorSocialStickerCountdown => '倒计时';

  @override
  String get videoEditorSocialStickerCountdownSample => '夏天';

  @override
  String get videoEditorSocialStickerCountdownTitleHint => '你在倒数什么？';

  @override
  String get videoEditorSocialStickerCountdownNote => '观众能看到剩余时间，还可以设置提醒。';

  @override
  String get videoEditorSocialStickerCountdownOver => '这个时间已经过了，选个新的吧。';

  @override
  String get videoEditorSocialStickerRsvp => '报名';

  @override
  String get videoEditorSocialStickerRsvpSample => '滑板聚会';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => '有什么活动？';

  @override
  String get videoEditorSocialStickerRsvpNote => '观众可以报名，并在开始时收到提醒。';

  @override
  String get videoEditorSocialStickerReply => '回复';

  @override
  String get videoEditorSocialStickerReplyNote => '观众点一下就能看到你在回复什么。';

  @override
  String get videoEditorSocialStickerPoll => '投票';

  @override
  String get videoEditorSocialStickerQuiz => '测验';

  @override
  String get videoEditorSocialStickerSlider => '滑块';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => '选哪个？';

  @override
  String get videoEditorSocialStickerPollSampleYes => '是';

  @override
  String get videoEditorSocialStickerPollSampleNo => '否';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine 上线于…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => '你有多饿？';

  @override
  String get videoEditorSocialStickerPollQuestionHint => '提个问题';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return '答案 $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return '移除答案 $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return '将答案 $number 设为正确答案';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => '添加答案';

  @override
  String get videoEditorSocialStickerPollNote => '观众投票后即可看到结果。投票是公开的。';

  @override
  String get videoEditorSocialStickerQuizNote => '勾选正确答案。观众作答后就能看到它。';

  @override
  String get videoEditorSocialStickerSliderNote => '观众拖动表情来作答，并能看到平均落在哪里。';

  @override
  String get videoEditorSocialStickerQuestion => '提问';

  @override
  String get videoEditorSocialStickerAddYours => '轮到你了';

  @override
  String get videoEditorSocialStickerReplies => '回复';

  @override
  String get videoEditorSocialStickerQuestionSample => '随便问我';

  @override
  String get videoEditorSocialStickerAddYoursSample => '晒晒你的桌面布置';

  @override
  String get videoEditorSocialStickerRepliesSample => '用视频回复';

  @override
  String get videoEditorSocialStickerQuestionHint => '你的问题';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint => '想让大家展示什么？';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => '话题标签';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => '标题';

  @override
  String get videoEditorSocialStickerQuestionNote => '回答会以私信的形式发给你。';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      '观众用自己的视频来回应。每个回应都会带上这个话题标签，并链接回你的视频。';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      '显示谁用视频回复了这个视频。观众点一下就能观看这些回复。';

  @override
  String get videoEditorSocialStickerAudienceTitle => '谁可以回应';

  @override
  String get videoEditorSocialStickerAudienceEveryone => '所有人';

  @override
  String get videoEditorSocialStickerAudienceFollowing => '好友';

  @override
  String get videoEditorSocialStickerAudienceCreator => '仅自己';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      '只有你关注的人可以参与。其他人会在有人参与后看到这个贴纸。';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      '贴纸只显示你关注的人发布的视频回复。其他人会在其中有人回复后看到这个贴纸。';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      '只有你可以参与。在你参与之前，其他人看不到这个贴纸。';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      '贴纸只显示你自己的视频回复。在你回复之前，其他人看不到这个贴纸。';

  @override
  String get videoEditorInteractiveCardAreaHint => '这个贴纸会留在这个框内，方便观众点按';

  @override
  String get videoEditorSocialStickerSoundNote => '音符';

  @override
  String get videoEditorSocialStickerSoundVinyl => '黑胶唱片';

  @override
  String get videoEditorSocialStickerSoundCassette => '磁带';

  @override
  String get videoEditorSocialStickerSoundEqualizer => '均衡器';

  @override
  String get videoEditorSocialStickerSoundPlayer => '播放器';

  @override
  String get videoEditorInfoStickerTime => '时间';

  @override
  String get videoEditorInfoStickerDate => '日期';

  @override
  String get videoEditorInfoStickerLocation => '地点';

  @override
  String get videoEditorInfoStickerWeather => '天气';

  @override
  String get videoEditorInfoStickerAltitude => '海拔';

  @override
  String get videoEditorInfoStickerBattery => '电量';

  @override
  String get videoEditorInfoStickerStyleLight => '浅色';

  @override
  String get videoEditorInfoStickerStyleDark => '深色';

  @override
  String get videoEditorInfoStickerStyleBrand => '绿色';

  @override
  String get videoEditorInfoStickerStyleOutline => '描边';

  @override
  String get videoEditorInfoStickerStyleDigital => '数字';

  @override
  String get videoEditorInfoStickerStyleAnalog => '指针';

  @override
  String get videoEditorInfoStickerStyleGlass => '玻璃';

  @override
  String get videoEditorInfoStickerStyleHighlight => '黄色';

  @override
  String get videoEditorInfoStickerStyleNeon => '霓虹';

  @override
  String get videoEditorInfoStickerStylePlain => '简约';

  @override
  String get videoEditorInfoStickerChangePlace => '更换地点';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable => '此设备不支持地点搜索。';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return '拍摄时 · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return '现在 · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return '今天 · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => '天数计数';

  @override
  String get videoEditorInfoStickerSun => '太阳';

  @override
  String get videoEditorInfoStickerMoon => '月亮';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC 计时';

  @override
  String get videoEditorInfoStickerStyleFilm => '胶片';

  @override
  String get videoEditorInfoStickerStyleCamcorder => '摄像机';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return '第 $day 天';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return '第 $day 天 / 共 $total 天';
  }

  @override
  String get videoEditorInfoStickerDayLabel => '天数';

  @override
  String get videoEditorInfoStickerDayTotalLabel => '总天数（可选）';

  @override
  String get videoEditorInfoStickerSymbolPin => '图钉';

  @override
  String get videoEditorInfoStickerSymbolFlag => '国旗';

  @override
  String get videoEditorInfoStickerSymbolGlobe => '地球仪';

  @override
  String get videoEditorInfoStickerSymbolMap => '地图';

  @override
  String get videoEditorInfoStickerMoonNew => '新月';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => '蛾眉月';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => '上弦月';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => '盈凸月';

  @override
  String get videoEditorInfoStickerMoonFull => '满月';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => '亏凸月';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => '下弦月';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => '残月';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => '搜索城市或地点';

  @override
  String get videoEditorInfoStickerPlaceNoResults => '没有找到地点';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed => '无法搜索地点。请再试一次。';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      '视频里只会显示地点名称，绝不会包含你的精确位置。';

  @override
  String get videoEditorInfoStickerLoading => '加载中…';

  @override
  String get videoEditorInfoStickerLoadFailed => '无法加载。请再试一次。';

  @override
  String get videoEditorInfoStickerMetAttribution => '数据来自 MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow => '较早的视频没有天气数据，这里显示的是现在的天气。';

  @override
  String get videoEditorInfoStickerWeatherSunny => '晴';

  @override
  String get videoEditorInfoStickerWeatherClearNight => '晴朗的夜晚';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => '晴间多云';

  @override
  String get videoEditorInfoStickerWeatherCloudy => '多云';

  @override
  String get videoEditorInfoStickerWeatherFog => '雾';

  @override
  String get videoEditorInfoStickerWeatherRain => '雨';

  @override
  String get videoEditorInfoStickerWeatherShowers => '阵雨';

  @override
  String get videoEditorInfoStickerWeatherSnow => '雪';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => '雷雨';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote => '时间按你手机的时区显示。';

  @override
  String get videoEditorInfoStickerTemperatureLabel => '温度';

  @override
  String get videoEditorInfoStickerUnitLabel => '单位';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => '电池电量';

  @override
  String get videoEditorInfoStickerAdd => '添加贴纸';

  @override
  String get videoEditorSelectFontSemanticLabel => '选择字体';

  @override
  String get videoEditorFontUnknown => '未知';

  @override
  String get videoEditorSplitPlayheadOutsideClip => '播放头必须在选中的片段内才能分割。';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => '修剪开头';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => '修剪结尾';

  @override
  String get videoEditorTimelineTrimClipHint => '拖动手柄调整片段时长';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return '正在拖动片段 $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return '片段 $index/$total，$duration 秒';
  }

  @override
  String get videoEditorTimelineClipReorderHint => '长按重新排序';

  @override
  String get videoEditorTimelineClipMoveLeft => '左移';

  @override
  String get videoEditorTimelineClipMoveRight => '右移';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return '片段 $index/$total，已选中';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return '片段 $index/$total，未选中';
  }

  @override
  String get videoEditorMultiSelectLabel => '选择';

  @override
  String get videoEditorMultiSelectSemanticLabel => '选择多个片段';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => '完成片段选择';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选中 $count 个片段',
      one: '已选中 1 个片段',
      zero: '已选中 0 个片段',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel => '完成涂鸦选择';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel => '删除选中涂鸦';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选中 $count 个涂鸦',
      one: '已选中 1 个涂鸦',
      zero: '已选中 0 个涂鸦',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel => '完成贴纸选择';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel => '删除选中贴纸';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选中 $count 个贴纸',
      one: '已选中 1 个贴纸',
      zero: '已选中 0 个贴纸',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel => '把选中的贴纸合并为一个图层';

  @override
  String get videoEditorCopyStyleLabel => '复制样式';

  @override
  String get videoEditorPasteStyleLabel => '粘贴样式';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => '复制此片段的样式';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => '复制此图层的样式';

  @override
  String get videoEditorPasteClipStyleSemanticLabel => '将复制的样式粘贴到此片段';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel => '将复制的样式粘贴到此图层';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel => '将复制的样式粘贴到选中片段';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      '将复制的样式粘贴到选中图层';

  @override
  String get videoEditorStyleCopied => '样式已复制';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个片段没能粘贴颜色蒙版。样式的其余部分已应用。',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选中 $count 个图层',
      zero: '已选中 0 个图层',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel => '删除选中图层';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel => '完成图层选择';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => '选择多个图层';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个贴纸',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => '合并';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel => '合并选中片段';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel => '删除选中片段';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel => '删除选中帧';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel => '倒放选中帧';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel => '复制选中帧';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return '视频至少需要 $seconds 秒——再多拍几帧吧。';
  }

  @override
  String get videoEditorMergeProgressLabel => '稍等，正在合并你的片段';

  @override
  String get videoEditorMergeFailed => '无法合并片段，请重试。';

  @override
  String get videoEditorLibraryImportProgressLabel => '稍等，正在把你的照片变成片段';

  @override
  String get videoEditorLibraryImportFailed => '没能把那些照片变成片段。你的时间线没有改动。';

  @override
  String get videoEditorLibraryImportStillsProgressLabel => '稍等，正在把你的片段变成照片';

  @override
  String get videoEditorLibraryImportStillsFailed => '没能把那个片段变成照片。你的时间线没有改动。';

  @override
  String get videoEditorLibraryImportStillsMissing => '找不到那些照片。你的时间线没有改动。';

  @override
  String get videoEditorTimelineLongPressToDragHint => '长按拖动';

  @override
  String get videoEditorVideoTimelineSemanticLabel => '视频时间线';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes分 $seconds秒';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName，已选中';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => '关闭取色器';

  @override
  String get videoEditorPickColorTitle => '选取颜色';

  @override
  String get videoEditorConfirmColorSemanticLabel => '确认颜色';

  @override
  String get videoEditorEyedropperSemanticLabel => '从视频中取色';

  @override
  String get videoEditorEyedropperHint => '按住并拖动来取色';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => '停止取色';

  @override
  String get videoEditorHueSemanticLabel => '色相';

  @override
  String get videoEditorLevelSemanticLabel => '层级';

  @override
  String get videoEditorBrushSizeSemanticLabel => '画笔大小';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => '动画设置';

  @override
  String get videoEditorDrawFrameSettingsTitle => '动画';

  @override
  String get videoEditorDrawFrameModeLabel => '逐帧涂鸦';

  @override
  String get videoEditorDrawFrameModeDescription =>
      '每幅涂鸦只显示片刻，随后由下一幅接替，就像翻页书一样。';

  @override
  String get videoEditorDrawFrameLengthLabel => '帧长';

  @override
  String get videoEditorDrawFrameLengthToEnd => '直到结尾';

  @override
  String get videoEditorDrawOnionSkinLabel => '显示前几帧';

  @override
  String get videoEditorDrawOnionSkinOff => '关闭';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting：$value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return '第 $current/$total 帧';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return '第 $current 帧，共 $total 帧';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => '上一帧';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => '下一帧';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel => '关闭帖子详情';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel => '关闭帮助对话框';

  @override
  String get videoMetadataGotItButton => '懂了！';

  @override
  String get videoMetadataLimitReachedWarning => '已达 64KB 上限。请删减一些内容再继续。';

  @override
  String get videoMetadataExpirationLabel => '有效期';

  @override
  String get videoMetadataSelectExpirationSemanticLabel => '选择有效期';

  @override
  String get videoMetadataScheduleLabel => '发布时间';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => '选择发布时间';

  @override
  String get videoMetadataScheduleNow => '立即';

  @override
  String videoMetadataScheduleTonight(String time) {
    return '今晚 $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return '明天 $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => '选择日期和时间';

  @override
  String get videoMetadataSchedulePickerTitle => '什么时候发出？';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '至少留 $minutes 分钟。',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '这超过 $days 天了，选个近一点的时间。',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => '定时发布';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return '把这条视频定时到 $time';
  }

  @override
  String get videoAudienceLabel => '可见范围';

  @override
  String get videoAudienceEveryone => '所有人';

  @override
  String get videoAudienceOnlyMe => '仅自己';

  @override
  String get videoAudienceLocalHelp => '仅保存在此设备的草稿中。要发布，请选择“所有人”。';

  @override
  String get videoAudiencePrivateHelp => '视频会上传，但在 Divine 上只有你能看到。你可以稍后将其设为公开。';

  @override
  String get privateVideoUploaded => '你的视频已上传，只有你能看到。在你的个人主页上，它带有锁标记。';

  @override
  String get privateVideoHideTitle => '将此视频设为私密？';

  @override
  String get privateVideoHideMessage =>
      '它会从 Divine 的动态、搜索和你的公开主页中消失。点赞、评论和循环次数会保留，重新公开后会恢复。Divine 以外的副本或他人保存的副本可能仍在网上。';

  @override
  String get privateVideoHideConfirm => '设为私密';

  @override
  String get privateVideoHidden => '现在只有你能在 Divine 上看到此视频。它在你的个人主页上会带有锁形图标。';

  @override
  String get privateVideoHiddenLinkWorks => '视频已在 Divine 上隐藏，但通过直接链接仍可打开文件。';

  @override
  String get privateVideoFileOpenTitle => '视频文件仍可访问';

  @override
  String get privateVideoFileOpenMessage => '帖子已隐藏，但通过直接链接仍可播放文件。';

  @override
  String get privateVideoNotFullyHiddenTitle => '此视频可能尚未完全隐藏';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      '其他人可能仍能看到它，或通过直接链接打开文件。如果重试无效，请等几分钟。';

  @override
  String get privateVideoChangeFailed => '无法更改谁可以看到此视频，请重试。';

  @override
  String get privateVideoLimitReached => '私密视频已达上限，请先公开其中一个。';

  @override
  String get privateVideoNotOnDivine => 'Divine 上没有此视频，因此无法隐藏。如果你刚刚发布，请过几分钟再试。';

  @override
  String get privateVideoShowTitle => '公开此视频？';

  @override
  String get privateVideoShowMessage =>
      '所有人都能再次看到它，以及它的点赞、评论和循环次数。最多可能需要 10 分钟才能在各处显示。';

  @override
  String get privateVideoPostMessage => '视频会立即发布，所有人都能看到。';

  @override
  String get privateVideoShowConfirm => '公开';

  @override
  String get privateVideoPublicAgain => '你的视频已重新公开。最多可能需要 10 分钟才能在各处显示。';

  @override
  String get privateVideoNotice => '在 Divine 上只有你能看到此视频。';

  @override
  String get privateVideoNotFound => '这不是你的私密视频。';

  @override
  String get profilePrivateLabel => '私密';

  @override
  String get profilePrivateLoadFailed => '无法加载你的私密视频';

  @override
  String get videoMetadataTitleLabel => '标题';

  @override
  String get videoMetadataDescriptionLabel => '简介';

  @override
  String get videoMetadataTagsLabel => '标签';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return '删除标签 $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => '添加内容警告';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel => '选择内容警告';

  @override
  String get videoMetadataContentWarningSelectAllThatApply => '选择所有适用项';

  @override
  String get videoMetadataContentWarningRequiredByEffect => '保持开启：你的视频含有闪烁效果';

  @override
  String get videoMetadataContentWarningRequiredByFlashing => '保持开启：你的视频闪烁很快';

  @override
  String get videoMetadataContentWarningCheckingFlashing => '正在检查你的视频是否有闪烁…';

  @override
  String get videoMetadataContentWarningCheckFailed => '保持开启：无法检查你的视频是否有闪烁';

  @override
  String get videoMetadataFlashingNoticeTitle => '我们已添加闪烁灯光警告';

  @override
  String get videoMetadataFlashingNoticeMessage => '你的视频闪烁速度较快，可能会影响对闪烁光线敏感的人。';

  @override
  String get videoMetadataAudioReuseSubtitle => '让其他人保存并二次使用这个视频的音频。';

  @override
  String get videoMetadataVideoReuseTitle => '允许他人使用此视频';

  @override
  String get videoMetadataVideoReuseSubtitle => '他们可以把它加入自己的片段库并发布，同时会注明你。';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle => '此声音的许可不允许再次使用。';

  @override
  String get publishAudioReuseDegradedWarning => '你的视频已发布，但声音未能发布。编辑视频以分享声音。';

  @override
  String get videoMetadataCollaboratorsLabel => '添加协作者';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => '邀请协作者';

  @override
  String get videoMetadataMutualFollowersSearchText => '互相关注的人';

  @override
  String get videoMetadataInspiredByLabel => '添加灵感来源';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => '设置灵感来源';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar => '无法引用该创作者。';

  @override
  String get videoMetadataPostDetailsTitle => '帖子详情';

  @override
  String get videoMetadataSavedToLibrarySnackbar => '已保存到作品库';

  @override
  String get videoMetadataFailedToSaveSnackbar => '保存失败';

  @override
  String get videoMetadataGoToLibraryButton => '前往作品库';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => '稍后发布按钮';

  @override
  String get videoMetadataSavingVideoHint => '正在保存视频...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return '把视频保存到草稿和$destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return '把视频保存到草稿。还没有渲染好的视频，因此不会保存到$destination。';
  }

  @override
  String get videoMetadataSaveForLaterButton => '稍后发布';

  @override
  String get videoMetadataPostSemanticLabel => '发布按钮';

  @override
  String get videoMetadataPublishVideoHint => '发布视频到信息流';

  @override
  String get videoMetadataPostingVideoHint => '正在准备你的视频';

  @override
  String get videoMetadataShareReplyToFeedTitle => '同时分享到我的信息流';

  @override
  String get videoMetadataShareReplyToFeedSubtitle => '关闭后，该视频只出现在评论区内。';

  @override
  String get videoMetadataFormNotReadyHint => '填写表单后即可启用';

  @override
  String get videoMetadataPostButton => '发布';

  @override
  String get videoMetadataOpenPreviewSemanticLabel => '打开帖子预览页';

  @override
  String get videoMetadataShareTitle => '分享';

  @override
  String get videoMetadataVideoDetailsSubtitle => '视频详情';

  @override
  String get videoMetadataClassicDoneButton => '完成';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => '播放预览';

  @override
  String get videoMetadataPausePreviewSemanticLabel => '暂停预览';

  @override
  String get videoMetadataClosePreviewSemanticLabel => '关闭视频预览';

  @override
  String get videoMetadataRemoveSemanticLabel => '移除';

  @override
  String get fullscreenFeedRemovedMessage => '视频已移除';

  @override
  String get fullscreenFeedEmptyMessage => '这里没有可播放的内容了';

  @override
  String get settingsBadgesTitle => '徽章';

  @override
  String get settingsBadgesSubtitle => '接受奖项，查看已发徽章的状态。';

  @override
  String get badgesTitle => '徽章';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => '关注社区';

  @override
  String get badgeSubscribedAction => '已关注社区';

  @override
  String get badgeAcceptedHoldersTitle => '社区成员';

  @override
  String get badgeSubscriptionLoadError => '无法加载你的徽章订阅。请重试。';

  @override
  String get badgesLoadError => '徽章加载失败';

  @override
  String get badgesUpdateError => '徽章更新失败';

  @override
  String get badgesAwardedEmptyTitle => '还没有徽章';

  @override
  String get badgesAwardedEmptySubtitle => '当有人给你颁发 Nostr 徽章时，它会出现在这里。';

  @override
  String get badgesStatusAccepted => '已接受';

  @override
  String get badgesStatusNotAccepted => '未接受';

  @override
  String get badgesActionRemove => '移除';

  @override
  String get badgesActionAccept => '接受';

  @override
  String get badgesActionReject => '拒绝';

  @override
  String get badgesIssuedEmptyTitle => '还没有发出徽章';

  @override
  String get badgesIssuedEmptySubtitle => '你发出的徽章会在这里显示接受状态。';

  @override
  String get badgesIssuedNoRecipients => '没有找到该奖项的获得者。';

  @override
  String get badgesRecipientAcceptedStatus => '对方已接受';

  @override
  String get badgesRecipientWaitingStatus => '等待对方接受';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已隐藏（$count）',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => '恢复';

  @override
  String get badgesHiddenSnackbar => '已隐藏徽章';

  @override
  String get badgesHiddenSnackbarUndo => '撤销';

  @override
  String get badgesTabAwarded => '收到的';

  @override
  String get badgesTabCreated => '创建的';

  @override
  String get badgesTabIssued => '发出的';

  @override
  String get badgesCreateAction => '新徽章';

  @override
  String get badgesCreatedEmptyTitle => '还没做过徽章';

  @override
  String get badgesCreatedEmptySubtitle => '做一个，送给值得的人。';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已颁发给 $count 人',
      zero: '还没颁发',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => '新徽章';

  @override
  String get badgeEditorEditTitle => '编辑徽章';

  @override
  String get badgeEditorNameLabel => '名称';

  @override
  String get badgeEditorNameHint => '抢镜王';

  @override
  String get badgeEditorIdentifierLabel => '标识符';

  @override
  String get badgeEditorIdentifierHelp => '它是徽章地址的一部分，徽章创建后就不能再改。';

  @override
  String get badgeEditorIdentifierTaken =>
      '你已经有使用这个标识符的徽章了。请去编辑那一个——在这里发布会把它替换掉。';

  @override
  String get badgeEditorIdentifierRequired => '每个徽章都需要一个标识符——名称没填上的话，自己输入一个。';

  @override
  String get badgeEditorDescriptionLabel => '描述';

  @override
  String get badgeEditorDescriptionHint => '献给用一段循环就抢走全场的人。';

  @override
  String get badgeEditorArtworkLabel => '图案';

  @override
  String get badgeEditorArtworkAdd => '添加图案';

  @override
  String get badgeEditorArtworkReplace => '替换';

  @override
  String get badgeEditorArtworkError => '这张图片上传失败';

  @override
  String get badgeEditorArtworkRequired => '每个徽章都需要图案。';

  @override
  String get badgeEditorArtworkRemove => '移除图案';

  @override
  String get badgeEditorArtworkSheetTitle => '徽章图案';

  @override
  String get badgeDetailDeleteAction => '删除徽章';

  @override
  String get badgeDetailDeleteTitle => '删除这个徽章？';

  @override
  String get badgeDetailDeleteBody =>
      '这会请求中继删除该徽章以及你颁发过的所有记录。中继可以拒绝，已把它固定在资料页的人也会一直保留，直到自己移除。';

  @override
  String get badgeDetailDeleteConfirm => '删除';

  @override
  String get badgeEditorSaveAction => '发布徽章';

  @override
  String get badgeEditorSaveError => '徽章发布失败';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$relays 没有响应，现在发布可能会覆盖一个我们看不到的徽章，所以什么都没有发布。请重试，或移除没有响应的中继。',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine 的中继没有响应，现在发布可能会覆盖一个我们看不到的徽章，所以什么都没有发布。过一会儿再试。';

  @override
  String get badgeEditorRelaysUnreachable => '你的中继一个都连不上，所以什么都没有发布。请检查网络连接后重试。';

  @override
  String get badgeEditorDefinitionMissing =>
      '这个徽章已经不在你的中继上了，所以没有可更新的内容。它可能已在其他应用中被删除。';

  @override
  String get relaysManageAction => '管理中继';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$relays 没有响应，所以什么都没改。请重试，或移除没有响应的中继。',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine 的中继没有响应，所以什么都没改。过一会儿再试。';

  @override
  String get relaysUnreachableNothingChanged =>
      '你的中继一个都连不上，所以什么都没改。请检查网络连接后重试。';

  @override
  String get badgeEditorLoadError => '无法加载这个徽章';

  @override
  String get badgeDetailTitle => '徽章';

  @override
  String get badgeDetailMadeBy => '创建者';

  @override
  String get badgeDetailWatchSeriesAction => '观看精彩集锦系列';

  @override
  String get badgeDetailRecipientsTitle => '已颁发给';

  @override
  String get badgeDetailNoRecipients => '还没有人拿到。';

  @override
  String get badgeDetailAwardAction => '颁发这个徽章';

  @override
  String get badgeDetailEditAction => '编辑徽章';

  @override
  String get badgeDetailShareAction => '分享';

  @override
  String badgeDetailShareMessage(String link) {
    return '来看看 Divine 上的这个徽章：$link';
  }

  @override
  String get badgeDetailRevokeAction => '收回徽章';

  @override
  String get badgeDetailRevokeTitle => '收回这枚徽章？';

  @override
  String get badgeDetailRevokeBody =>
      '这会请求中继删除你颁发给这个人的记录。中继可以拒绝，如果对方已经把徽章固定在资料页，它会一直留在那里，直到本人移除。无论哪种情况，对方都不会收到通知。';

  @override
  String get badgeDetailRevokeSelfBody =>
      '这会请求中继删除你颁发给自己的记录，并把徽章从你的资料页移除。如果中继拒绝删除，则不会有任何改变。';

  @override
  String get badgeDetailRevokeConfirm => '收回';

  @override
  String get badgeDetailRevokeSuccess => '已收回徽章';

  @override
  String get badgeDetailBlockClaimantsAction => '屏蔽佩戴该徽章的人';

  @override
  String get badgeDetailBlockClaimantsTitle => '屏蔽佩戴该徽章的人';

  @override
  String get badgeDetailBlockClaimantsLoadError => '无法加载佩戴该徽章的人';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle => '目前没有人佩戴这个徽章';

  @override
  String get badgeDetailBlockClaimantsEmptyBody => '我们没有找到可以屏蔽的人。';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '屏蔽 $count 个账号？',
      one: '屏蔽 1 个账号？',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这会屏蔽目前佩戴该徽章的 $count 个账号。对方的帖子不会出现在你的信息流中，也不会收到此操作的通知。',
      one: '这会屏蔽目前佩戴该徽章的账号。对方的帖子不会出现在你的信息流中，也不会收到此操作的通知。',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '屏蔽 $count 个账号',
      one: '屏蔽 1 个账号',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => '屏蔽今后认领此徽章的人';

  @override
  String get badgeAutoBlockHelp =>
      '你返回时，此设备会检查新认领徽章的人。屏蔽记录会在各设备间同步。在“安全”中关闭此功能后，现有的屏蔽仍然有效。';

  @override
  String get badgeAutoBlockEnabled => '已为此徽章开启自动屏蔽。';

  @override
  String get badgeDetailBlockClaimantsSuccess => '已屏蔽佩戴该徽章的人';

  @override
  String get badgeDetailBlockClaimantsFailure => '无法屏蔽佩戴该徽章的人';

  @override
  String get badgeDetailLoadError => '无法加载这个徽章';

  @override
  String get badgeDetailMissing => '我们在任何中继上都找不到这个徽章。';

  @override
  String get badgeDetailActionError => '这次没成功';

  @override
  String get badgeAwardTitle => '颁发徽章';

  @override
  String get badgeAwardPickAction => '选择用户';

  @override
  String get badgeAwardManualLabel => '或粘贴密钥';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => '至少选一个人。';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '颁发给 $count 人',
      zero: '颁发徽章',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => '颁发';

  @override
  String get badgeAwardToProfileAwarded => '已颁发';

  @override
  String get badgeAwardToProfileSuccess => '徽章已颁发';

  @override
  String get profileBadgeAwardedBy => '颁发者';

  @override
  String get profileBadgeRecipients => '获得者';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '还有 $count 人';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name 徽章';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => '徽章';

  @override
  String get profileBadgeFooterBody =>
      '徽章是任何人都可以在 Nostr 上制作的小奖励。送一个给朋友、创作者,或那个让你今天很开心的人。';

  @override
  String get profileBadgeFooterLink => '做一个自己的徽章';

  @override
  String get minorAccountReviewWelcomePageTitle => '家庭指南';

  @override
  String get minorAccountReviewWelcomeTitle => '还没满 16 岁？没关系。';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => '我们还需要一步';

  @override
  String get minorAccountReviewModerationBody =>
      '我们被要求更仔细地审核这个账号，因为它可能属于 16 岁以下的人。这个流程会保护接下来步骤的隐私，并指引你走上适合你年龄的路径。';

  @override
  String get minorAccountReviewRulesTitle => '各地规则不一样';

  @override
  String get minorAccountReviewRulesBody =>
      '不同国家和地区对青少年使用社交媒体的规定不同。所以我们希望家庭放慢脚步，核实情况，一起选择下一步。';

  @override
  String get minorAccountReviewApproachTitle => 'Divine 怎么想';

  @override
  String get minorAccountReviewApproachBody =>
      '我们认为，健康的科技使用习惯来自停下来、想一想、把注意力转向更好的事情，而不是监视孩子，或把家长变成走廊监工。研究也支持这一点。';

  @override
  String get minorAccountReviewLearnMoreTitle => '给家庭的更多内容';

  @override
  String get minorAccountReviewKidsPolicyCta => '阅读 Divine 儿童政策';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      '访问 Divine 家庭指南，获取实用建议、沟通工具和资源，帮助青少年更安全地使用社交媒体。';

  @override
  String get minorAccountReviewFamilyResourcesCta => '获取家庭指南和建议';

  @override
  String get minorAccountReviewFooter =>
      '如果你已满 16 岁却被误送到这里，请联系 Divine 客服，会有真人为你审核。';

  @override
  String get minorAccountReviewTitle => '账号审核';

  @override
  String get minorAccountReviewCheckingStatusTitle => '正在检查账号状态...';

  @override
  String get minorAccountReviewCheckingStatusBody => '请稍候，我们正在确认该账号当前的审核状态。';

  @override
  String get minorAccountReviewDefaultTitle => '需要审核账号';

  @override
  String get minorAccountReviewDefaultBody => '我们需要先审核该账号，它才能正常使用 Divine。';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return '案件编号:$caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => '案件编号';

  @override
  String get minorAccountReviewRestrictionsTitle => '目前受限的功能';

  @override
  String get minorAccountReviewRestrictionPosting => '发帖和发布已暂停';

  @override
  String get minorAccountReviewRestrictionEngagement => '评论、点赞、转发和关注已暂停';

  @override
  String get minorAccountReviewRestrictionMessaging => '发起或回复普通消息已暂停';

  @override
  String get minorAccountReviewRestrictionSupport => '客服和管理消息仍然可用';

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
  String get minorAccountReviewOpenModerationMessage => '打开管理消息';

  @override
  String get minorAccountReviewOpenReviewPage => '打开审核页面';

  @override
  String get minorAccountReviewCheckAgain => '再查一次';

  @override
  String get minorAccountReviewLogOut => '退出登录';

  @override
  String get minorAccountReviewNextStepTitle => '下一步';

  @override
  String get minorAccountReviewNextStepBody => '如果你需要此次审核方面的帮助，请打开帮助中心或你的管理消息。';

  @override
  String get minorAccountReviewInProgressTitle => '审核进行中';

  @override
  String get minorAccountReviewInProgressBody =>
      '我们目前已有所需的材料。我们的团队正在审核这个案件，之后才会恢复账号的正常使用。';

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
  String get minorAccountReviewUnder13Title => '13 岁以下账号';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return '如果该账号属于 13 岁以下的人，家长或监护人必须发送邮件至 $supportEmail，并附上案件编号。';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle => '我们暂时还不能给你账号';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine 不是为 13 岁以下的孩子打造的，世界各地的社交媒体法规也让我们没有办法。\n\n互联网上很多东西都在鼓励你撒谎来得到想要的，我们对此深恶痛绝。这是错误的人生一课，我们不会在这里教给你。';

  @override
  String get minorAccountReviewUnder13FamilyTitle => '你的家人可以怎么做';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      '家长或监护人可以持有账号并负责发布，而你完全可以出现在视频里。我们希望每个家庭都能以适合自己的方式享受 Divine。';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => '等你满 13 岁';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      '根据你所在地的规定，你也许可以回来申请自己的账号。届时，如果你年龄在 13 到 15 岁之间，需要得到家长或监护人的同意。';

  @override
  String get minorAccountReviewUnder13HonestyTitle => '为什么我们不会叫你直接点返回';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      '互联网上的很多东西，都在奖励那些说什么能混过门槛就说什么的人。我们不认为这是好事。没错，你可以回去谎称自己的年龄，但那不诚实，我们也不会教你靠撒谎来得到想要的东西。';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      '我们希望帮助年轻人以健康、积极的方式使用 Divine，对自己和身边的人都有益。我们也必须遵守各地不同的法律。所以，如果你未满 13 岁，答案就是：今天你还不能拥有自己的账号。';

  @override
  String get minorAccountReviewParentSupportInstructions => '家长协助指引';

  @override
  String get minorAccountReviewErrorTitle => '无法加载你的账号审核状态。';

  @override
  String get minorAccountReviewErrorBody => '请稍后再试。';

  @override
  String get minorAccountReviewTryAgain => '再试一次';

  @override
  String get minorAccountReviewBackToReview => '返回账号审核';

  @override
  String get minorAccountReviewUnder13SupportTitle => '家长协助';

  @override
  String get minorAccountReviewUnder13Heading => '家长或监护人必须联系 Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      '对于疑似 13 岁以下的账号，下一步需要家长或监护人通过邮件联系我们。';

  @override
  String get minorAccountReviewSupportEmailLabel => '客服邮箱';

  @override
  String get minorAccountReviewCopySupportEmail => '复制客服邮箱';

  @override
  String get minorAccountReviewSupportEmailCopied => '客服邮箱已复制';

  @override
  String get minorAccountReviewCopyCaseId => '复制案件编号';

  @override
  String get minorAccountReviewCaseIdCopied => '案件编号已复制';

  @override
  String get minorAccountReviewUnavailable => '不可用';

  @override
  String get minorAccountReviewUnder13Instructions =>
      '请家长或监护人在邮件中附上案件编号，并说明他们就此次账号审核联系 Divine。';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return '13 岁以下账号审核，案件编号 $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Divine 客服团队，你们好：\n\n我是一名 13 岁以下儿童的家长或监护人，就账号审核案件 $caseId 与你们联系。\n\n谢谢。';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle => '未成年账号审核模拟';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => '当前状态';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return '受限（$state）';
  }

  @override
  String get devOptionsMinorReviewStateActive => '正常';

  @override
  String get devOptionsMinorReviewStateLoading => '加载中...';

  @override
  String get devOptionsMinorReviewStateError => '状态加载出错';

  @override
  String get devOptionsMinorReviewClearTitle => '清除模拟覆盖';

  @override
  String get devOptionsMinorReviewClearSubtitle => '重新使用后端或默认的正常状态';

  @override
  String get devOptionsMinorReviewTeenTitle => '模拟 13-15 岁审核案件';

  @override
  String get devOptionsMinorReviewTeenSubtitle => '受限账号，走家长联系路径';

  @override
  String get devOptionsMinorReviewUnder13Title => '模拟 13 岁以下协助案件';

  @override
  String get devOptionsMinorReviewUnder13Subtitle => '受限账号，仅有家长邮件指引';

  @override
  String get devOptionsMinorReviewClearedToast => '未成年账号审核模拟已清除';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast => '已启用 13 岁以下协助案件模拟';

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
  String get devOptionsProtectedMinorSimulationTitle => '未成年保护模拟';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => '当前状态';

  @override
  String get devOptionsProtectedMinorStateProtected => '未成年保护（13-15 岁）';

  @override
  String get devOptionsProtectedMinorStateNotProtected => '未保护';

  @override
  String get devOptionsProtectedMinorStateLoading => '加载中…';

  @override
  String get devOptionsProtectedMinorStateError => '状态读取出错';

  @override
  String get devOptionsProtectedMinorOverrideNone => '不覆盖（真实账号状态）';

  @override
  String get devOptionsProtectedMinorOverrideProtected => '覆盖：强制保护';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected => '覆盖：强制不保护';

  @override
  String get devOptionsProtectedMinorSimulateTitle => '模拟未成年保护（13-15 岁）';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      '强制进入未成年保护状态，用于 QA #175/#176 保护';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle => '模拟非未成年';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      '强制不保护（明确的否定，与“不覆盖”不同）';

  @override
  String get devOptionsProtectedMinorClearTitle => '清除覆盖';

  @override
  String get devOptionsProtectedMinorClearSubtitle => '回到由 Keycast 驱动的真实账号状态';

  @override
  String get devOptionsProtectedMinorEnabledToast => '已强制开启未成年保护状态';

  @override
  String get devOptionsProtectedMinorNonMinorToast => '已强制关闭未成年保护状态';

  @override
  String get devOptionsProtectedMinorClearedToast => '未成年保护覆盖已清除';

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
  String get commentsRecordVideoButtonLabel => '录制视频评论';

  @override
  String get commentsOpenVideoLabel => '打开视频评论';

  @override
  String get commentsMuteVideoReplyLabel => '视频回复静音';

  @override
  String get commentsUnmuteVideoReplyLabel => '取消视频回复静音';

  @override
  String get commentsOpenReplyParentLabel => '打开被回复的视频';

  @override
  String get commentsReplyParentSectionTitle => '回复对象';

  @override
  String commentsReplyParentLabel(String target) {
    return '回复 $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => '回复视频';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return '已认证的 $platform 账号：$identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => '已认证账号';

  @override
  String get profileEditGetVerifiedCta => '去认证';

  @override
  String get profileEditGetVerifiedSubtitle => '关联你的社交媒体账号，让大家知道这真的是你。';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return '访问网站:$url';
  }

  @override
  String get profileCouldNotOpenWebsite => '无法打开网站';

  @override
  String get videoMetadataEditCoverTitle => '编辑封面';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel => '放弃封面更改';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel => '将所选帧用作视频封面';

  @override
  String get videoMetadataEditCoverStripSemanticLabel => '拖动进度选择封面帧';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return '第 $number 集，共 $count 集';
  }

  @override
  String get videoEditorSeriesAddCut => '在此剪切';

  @override
  String get videoEditorSeriesRemoveCut => '移除剪切点';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return '第 $first 集与第 $second 集之间的剪切点';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60秒系列';

  @override
  String get videoRecorderSixtySecondsTitle => '一分钟，分集发布';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine 视频最长 6.3 秒，所以你的一分钟会被剪成几集，按顺序作为系列发布。想换个剪法？在编辑器中移动或添加剪切点。';

  @override
  String get videoMetadataTagsPickerSearchHint => '搜索或添加标签';

  @override
  String get videoMetadataTagsPickerEmptyHint => '添加标签，让更多人发现你的视频';

  @override
  String get videoMetadataTagsPickerNoResults => '没有匹配的标签';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '话题标签最多 $max 个字符。',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '最多可以添加 $max 个话题标签。',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '最多可以添加 $max 个话题标签。',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个即可腾出位置。',
    );
    return '$_temp0$_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count/$max 个字符',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '添加“#$tag”';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag，来自视频中的贴纸';
  }

  @override
  String get authUnder16Prefix => '还没满 16 岁？没关系。';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => '原因在这里';

  @override
  String get generalSettingsHoldToRecord => '按住录制';

  @override
  String get generalSettingsHoldToRecordSubtitle => '按住开始录制，松开停止';

  @override
  String get settingsBackUpRecordings => '将录制内容备份到相册';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      '为每段新录制的视频在相册中保存一份副本。其他应用和云端照片备份都能看到它。';

  @override
  String get settingsMirrorFrontCamera => '前置摄像头镜像';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      '按预览中的样子保存前置摄像头片段。画面中的文字会左右颠倒。';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个视频已发布到你的主页',
      one: '1 个视频已发布到你的主页',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => '发送消息';

  @override
  String get emojiPickerSearchHint => '搜索';

  @override
  String get emojiCategoryRecent => '最近使用';

  @override
  String get emojiCategorySmileys => '笑脸与人物';

  @override
  String get emojiCategoryAnimals => '动物与自然';

  @override
  String get emojiCategoryFood => '美食与饮品';

  @override
  String get emojiCategoryActivities => '活动';

  @override
  String get emojiCategoryTravel => '旅行与地点';

  @override
  String get emojiCategoryObjects => '物品';

  @override
  String get emojiCategorySymbols => '符号';

  @override
  String get emojiCategoryFlags => '旗帜';

  @override
  String get videoEditorMarkerLabel => '标记';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel => '添加时间线标记';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel => '移除时间线标记';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      '移除播放头处的标记';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => '删除标记？';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle => '这会从时间线移除该标记，你的编辑不受影响。';

  @override
  String get videoEditorVolumeLongPressHint => '静音或取消静音所有轨道';

  @override
  String get videoEditorSplitFailed => '分割失败，请重试。';

  @override
  String get videoEditEditSubtitles => '编辑字幕';

  @override
  String get subtitleEditorTitle => '编辑字幕';

  @override
  String get subtitleEditorSave => '保存';

  @override
  String get subtitleEditorProcessing => '字幕还在生成中，过会儿再来看看。';

  @override
  String get subtitleEditorNoSpeech => '这个视频里没检测到人声，所以没有可以做字幕的内容。';

  @override
  String get subtitleEditorWriteOwn => '自己写字幕';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      '这个视频已经有字幕了。如果你写新的，保存后会替换掉原来的字幕。';

  @override
  String get subtitleEditorAddCue => '添加一行';

  @override
  String get subtitleEditorRemoveCue => '删除这一行';

  @override
  String get subtitleEditorPreviewUnavailable => '视频现在没法播放，但你仍然可以修改字幕。';

  @override
  String get subtitleEditorPlayPreview => '播放视频';

  @override
  String get subtitleEditorPausePreview => '暂停视频';

  @override
  String get subtitleEditorInvalidHint => '每一行都需要文字，而且结束时间要晚于开始时间。';

  @override
  String get subtitleEditorLoadError => '字幕加载失败，请重试。';

  @override
  String get subtitleEditorSaveSuccess => '字幕已更新';

  @override
  String get subtitleEditorSaveError => '字幕保存失败，请重试。';

  @override
  String get subtitleEditorRetry => '重试';

  @override
  String get subtitleEditorCueHint => '字幕文本';

  @override
  String get imageCropEditorRotateLabel => '旋转';

  @override
  String get imageCropEditorFlipLabel => '翻转';

  @override
  String get imageCropEditorResetLabel => '重置';

  @override
  String get imageCropEditorCloseSemanticLabel => '取消裁剪';

  @override
  String get imageCropEditorDoneSemanticLabel => '应用裁剪';

  @override
  String get imageCropEditorProcessing => '正在应用裁剪…';

  @override
  String get backgroundUploadNotificationTitle => '正在上传视频';

  @override
  String get monetizationSettingsTitle => '创作者支持';

  @override
  String get monetizationSettingsSubtitle => '添加打赏和订阅链接';

  @override
  String get monetizationSettingsIntroTitle => '仅站外链接';

  @override
  String get monetizationSettingsIntroBody =>
      '添加由创作者控制的跳转目标。Divine 不经手任何付款，也不会通过这些链接解锁应用内内容。';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    return '你的主页有 $count 个生效中的链接';
  }

  @override
  String get monetizationSettingsTipSection => '发个打赏';

  @override
  String get monetizationSettingsSubscriptionSection => '订阅 / 支持';

  @override
  String get monetizationSettingsSave => '保存支持链接';

  @override
  String get monetizationSettingsSaving => '保存中...';

  @override
  String get monetizationSettingsSaved => '支持链接已更新';

  @override
  String get monetizationSettingsSaveFailed => '无法保存支持链接。请检查网络连接后重试。';

  @override
  String get monetizationSettingsErrorEmpty => '请添加账号或 URL。';

  @override
  String get monetizationSettingsErrorInvalid => '这个链接看起来不太对。';

  @override
  String get monetizationSettingsErrorWrongProvider => '请使用该平台的链接。';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag 或 cash.app 链接';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me 账号或链接';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo 账号或链接';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon 账号或链接';

  @override
  String get monetizationSettingsHintSubstack => 'Substack 域名或链接';

  @override
  String get monetizationSettingsHintMedium => 'Medium 账号或链接';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective slug 或链接';

  @override
  String get profileSupportSheetTitle => '支持这位创作者';

  @override
  String get profileSupportSheetBody => '这些链接会在 Divine 之外打开。这里的任何内容都不会解锁应用内内容。';

  @override
  String get profileSupportTipSection => '发个打赏';

  @override
  String get profileSupportSubscriptionSection => '订阅 / 支持';

  @override
  String get profileSupportButtonLabel => '支持';

  @override
  String get monetizationTipsSettingsTitle => '打赏';

  @override
  String get monetizationTipsSettingsSubtitle => '添加可选的打赏链接';

  @override
  String get monetizationTipsSettingsIntroTitle => '仅自愿打赏';

  @override
  String get monetizationTipsSettingsIntroBody =>
      '打赏是用户之间自愿的赠予。它不会解锁 Divine 中的内容、订阅、功能、排名、曝光或访问权限。';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    return '你的主页有 $count 个生效中的打赏链接';
  }

  @override
  String get monetizationTipsSettingsSave => '保存打赏链接';

  @override
  String get monetizationTipsSettingsSaved => '打赏链接已更新';

  @override
  String get profileTipButtonLabel => '打赏';

  @override
  String get profileTipSheetTitle => '打赏这位创作者';

  @override
  String get profileTipSheetBody =>
      '打赏会在 Divine 之外完成。它完全自愿，不会解锁 Divine 中的内容、订阅、功能或访问权限。';

  @override
  String get settingsStorageTitle => '存储';

  @override
  String get settingsStorageUsedByDivine => 'Divine 已使用';

  @override
  String get settingsStorageCacheLegend => '缓存';

  @override
  String get settingsStorageOtherLegend => '其他应用和系统';

  @override
  String get settingsStorageFreeLegend => '可用空间';

  @override
  String get settingsStorageFreeUpSpace => '释放空间';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '释放 $size';
  }

  @override
  String get settingsStorageFreeUpHint => '你的片段和草稿会保留。';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '释放 $size？';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      '这会删除缓存的视频、缩略图，以及不再被任何片段或草稿使用的文件。你的片段和草稿会保留。';

  @override
  String get settingsStorageFreeUpConfirmAction => '释放';

  @override
  String settingsStorageFreedUp(String size) {
    return '已释放 $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => '视频缓存';

  @override
  String get settingsStorageVideoCacheDescription => '你看过的视频会保存一段时间，下次可以立即播放。';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return '自动，最多 $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return '最多 $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => '解决问题';

  @override
  String get settingsStorageFixProblemsSubtitle => '检查片段或重置应用数据';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '$count 个片段无法播放';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle => '视频文件丢失。点按即可移除。';

  @override
  String settingsStorageTrashTitle(int count) {
    return '$count 个已删除的片段';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return '仍占用 $size。点按即可清空回收站。';
  }

  @override
  String get settingsStorageTrashOtherAccounts => '其中包括你在此设备上其他账号的片段。';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return '$count 条录像不在你的片段库中';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '已用 $size。点按即可删除。';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return '删除 $count 条录像？';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '没有片段或草稿在用这些录像，但它们仍是你的视频。删除后可腾出 $size。此操作无法撤销。',
      one: '没有片段或草稿在用这条录像，但它仍是你的视频。删除后可腾出 $size。此操作无法撤销。',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => '录像已删除';

  @override
  String get settingsStorageChecking => '正在检查…';

  @override
  String get settingsStorageMeasuring => '正在计算…';

  @override
  String get settingsStorageContentSectionTitle => '你的片段和草稿';

  @override
  String get settingsStorageLibraryDescription => '检查视频文件丢失的损坏片段。';

  @override
  String get settingsStorageScanButton => '检查片段库';

  @override
  String get settingsStorageLibraryHealthy => '没有发现损坏片段';

  @override
  String get settingsStorageBrokenClipsRemoved => '损坏片段已移除';

  @override
  String get settingsStorageError => '出了点问题';

  @override
  String get settingsStorageMaxVideoCacheLabel => '视频缓存上限';

  @override
  String get settingsStorageAutoCacheTitle => '自动调整大小';

  @override
  String get settingsStorageAutoCacheSubtitle => '手机存储空间越满，缓存就越小，帮助保留可用空间。';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return '视频最多使用 $size';
  }

  @override
  String get settingsStorageAutoCacheLowSpace => '你的手机空间不足，因此比平时小';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count 个视频';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => '移除损坏片段？';

  @override
  String get settingsStorageRepairDescription =>
      '如果应用总是崩溃或行为异常，重置本地数据通常能解决。你的片段和草稿会保留。';

  @override
  String get settingsStorageRepairButton => '重置应用数据';

  @override
  String get settingsStorageRepairConfirmTitle => '要重置应用数据吗？';

  @override
  String get settingsStorageRepairConfirmMessage =>
      '这会清除缓存的信息流数据和临时文件。你的片段、草稿、设置和登录状态会保留，但之后需要重启应用。';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '将删除 $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => '重置';

  @override
  String get settingsStorageRepairInProgress => '正在重置…';

  @override
  String get settingsStorageRepairSuccess => '完成 — 重启应用即可生效。';

  @override
  String get settingsStorageRepairFailure => '没能全部重置。重启后再试一次。';

  @override
  String get nostrSettingsSignatureVerification => '签名验证';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      '选择 Divine 何时检查中继事件签名。事件 ID 永远会先验证。';

  @override
  String get nostrSettingsSignatureVerificationAll => '所有中继';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      '最安全。验证每一个中继事件签名。';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => '不受信任的中继';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      '跳过已在你配置池中的中继的检查。';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => '非 Divine 中继';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      '信任 Divine 中继，验证其余中继。';

  @override
  String get settingsCrosspostingTitle => '跨平台发布';

  @override
  String get settingsCrosspostingSubtitle => '把你的视频分享到其他平台';

  @override
  String get crosspostingSignInRequired => '用 Divine 登录来管理跨平台发布';

  @override
  String get crosspostingLoadFailed => '无法加载你的跨平台发布设置';

  @override
  String get crosspostingNoPlatforms => '目前没有可用的跨平台发布平台';

  @override
  String get crosspostingRetry => '重试';

  @override
  String get crosspostingNotConnected => '未连接';

  @override
  String get crosspostingConnected => '已连接';

  @override
  String get crosspostingNeedsReconnect => '需要重新连接';

  @override
  String get crosspostingConnect => '连接';

  @override
  String get crosspostingReconnect => '重新连接';

  @override
  String get crosspostingDisconnect => '断开连接';

  @override
  String get crosspostingModeOff => '关闭';

  @override
  String get crosspostingModeManual => '手动';

  @override
  String get crosspostingModeManualSubtitle => '每个视频你自己决定';

  @override
  String get crosspostingModeAutomatic => '自动';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      '以后的视频会自动发布 —— 只包括你打开这个开关之后发布的视频';

  @override
  String get crosspostingNotConnectedError => '先连接这个平台，才能更改它的发布方式。';

  @override
  String get crosspostingGenericError => '出了点问题，再试一次。';

  @override
  String get crosspostingCallbackTimeoutError =>
      '登录页面一直没有回应。如果你已经在那边连接好了，刷新一下 —— 你的账号可能已经关联了。';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '已连接 $platform';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '无法连接 $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return '已在 $platform 上取消连接';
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
  String get supporterStickerPacks => '支持者可解锁更多用于视频和聊天的贴纸包。';

  @override
  String get supporterJoinLabel => '成为支持者';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name 是 $badge';
  }

  @override
  String get supporterLightboxBadge => 'Divine 支持者';

  @override
  String get supporterLightboxBody => '支持这款独立应用，让互联网更开放、更有创意。';

  @override
  String get supporterLightboxBenefitIndependent => '帮助 Divine 保持独立';

  @override
  String get supporterLightboxBenefitFeatures => '支持令人兴奋的新功能';

  @override
  String get supporterLightboxBenefitCommunity => '助力更有创意的社区';

  @override
  String get supporterLightboxMaybeLater => '以后再说';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine 支持者';

  @override
  String get supporterTileSubtitle => '通过自愿订阅支持 Divine。';

  @override
  String get supporterHeroTitle => '让 Divine 一直转下去';

  @override
  String get supporterActiveBadge => '你是 Divine 支持者。谢谢你让这一切继续。';

  @override
  String get supporterPreparingCheckout => '正在准备结账…';

  @override
  String get supporterPurchasePending => '你的购买正在等待批准。';

  @override
  String get supporterPurchaseConfirming => '正在确认你的支持…';

  @override
  String get supporterStoreChecking => '正在检查商店…';

  @override
  String get supporterUnavailable => '这里暂时无法使用支持者订阅。';

  @override
  String get supporterStoreNotInThisBuild =>
      '此版本的 Divine 只能通过 Google Play 或 App Store 成为会员。更多支持 Divine 的方式即将推出。';

  @override
  String get supporterPricePerMonth => '每月';

  @override
  String get supporterPricePerYear => '每年';

  @override
  String supporterSavePercent(String percent) {
    return '节省 $percent';
  }

  @override
  String get supporterRestorePurchases => '恢复购买';

  @override
  String get supporterTermsOfUse => '使用条款';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      '方案会按显示的价格自动续订，直到你取消为止。你可以随时在 App Store 的订阅设置中取消，但需在下次续订前至少 24 小时操作。';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      '方案会按显示的价格自动续订，直到你取消为止。你可以随时在 Google Play 的订阅设置中取消，但需在下次续订前至少 24 小时操作。';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      '支持者订阅已包含 Divine Confirmation。成为支持者后，请在 App Store 设置中取消单独的 Divine Confirmation 订阅，以免重复付费。';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      '支持者订阅已包含 Divine Confirmation。成为支持者后，请在 Google Play 设置中取消单独的 Divine Confirmation 订阅，以免重复付费。';

  @override
  String get supporterDismissError => '忽略错误';

  @override
  String get supporterErrorStoreUnavailable => '此设备上的商店不可用。';

  @override
  String get supporterErrorPurchaseFailed => '购买未完成。你没有被扣款。';

  @override
  String get supporterErrorOfferChanged => '付款前价格或优惠发生了变化。你没有被扣款。请查看方案后重试。';

  @override
  String get supporterErrorPurchasePending => '你的购买正在等待批准。';

  @override
  String get supporterErrorRestoreFailed => '没有找到可恢复的支持者订阅。';

  @override
  String get supporterErrorOwnershipConflict => '该购买属于另一个 Divine 账号。';

  @override
  String get supporterErrorVerificationUnavailable => 'Divine 暂时无法确认支持者状态。';

  @override
  String get supporterErrorUnknown => '出了点问题，请重试。';

  @override
  String get profileNotifyBellOff => '接收新视频通知';

  @override
  String get profileNotifyBellOn => '停止新视频通知';

  @override
  String get profileNotifyUpdateFailed => '没能保存，再试一次？';

  @override
  String get savedSoundYourLabel => '你的标签';

  @override
  String get savedSoundAddHashtags => '添加话题标签';

  @override
  String get savedSoundDeviceOnly => '已保存在本设备';

  @override
  String get savedSoundDetailsRetry => '无法保存这些信息。点按重试。';

  @override
  String get savedSoundFallbackTitle => '已保存的声音';

  @override
  String get savedSoundPreviewAction => '试听声音';

  @override
  String get savedSoundEditAction => '编辑声音信息';

  @override
  String get savedSoundRemoveAction => '移除已保存的声音';

  @override
  String get savedSoundOpenAction => '打开声音';

  @override
  String get savedSoundReuseUnavailable => '已无法在新视频中使用';

  @override
  String get savedSoundClearHashtagFilter => '清除话题标签筛选';

  @override
  String get soundAllowRemix => '允许他人混剪此声音';

  @override
  String get soundReuseUnavailable => '此声音目前无法混剪。';

  @override
  String get soundPublicCredit => '公开声音署名';

  @override
  String get soundCreditRequired => '发布前请添加公开声音署名。';

  @override
  String get soundSharedAs => '分享为';

  @override
  String get soundOwnWork => '这个声音是我做的';

  @override
  String soundCreatorBy(String creator) {
    return '作者：$creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return '由 $publisher 分享';
  }

  @override
  String get soundRemixingAllowed => '允许混剪';

  @override
  String get soundCreditOnly => '仅署名';

  @override
  String get soundCreditTitleLabel => '声音标题';

  @override
  String get soundCreditCreatorLabel => '创作者';

  @override
  String get soundCreditSourceUrlLabel => '来源 URL';

  @override
  String get soundCreditPublicHashtagsLabel => '公开话题标签';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => '取消标签选择';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel => '应用所选标签';

  @override
  String get userPickerCancelSemanticLabel => '取消用户选择';

  @override
  String get userPickerConfirmSemanticLabel => '确认所选用户';

  @override
  String get userPickerClearSelectionSemanticLabel => '清除用户选择';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      '取消内容警告选择';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      '应用所选内容警告';

  @override
  String get videoEditorCloseEditorSemanticLabel => '关闭视频编辑器';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel => '继续前往帖子详情';

  @override
  String get videoEditorWatermarkLabel => '水印';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return '放弃在$tool中的更改';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return '应用在$tool中的更改';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => '移除音频';

  @override
  String rgbColorSemanticLabel(int red, int green, int blue) {
    return 'RGB $red、$green、$blue';
  }

  @override
  String videoEditorColorPickerSwatchSemanticLabel(
    String picker,
    String color,
  ) {
    return '$picker、$color';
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
  String get verifyTitle => '已验证账号';

  @override
  String get verifySignedOutMessage => '登录后即可关联你的账号。';

  @override
  String get verifyIntro => '把你已经在用的账号关联起来，别人一眼就知道是你本人。';

  @override
  String get verifyLoadFailed => '没能加载你的关联。';

  @override
  String get verifyRetry => '再试一次';

  @override
  String get verifyLinkedSectionTitle => '已关联';

  @override
  String get verifyVerifierUnreachable => '连不上验证服务，所以这些都显示为未核查。';

  @override
  String get verifyAddSectionTitle => '添加账号';

  @override
  String get verifyAllPlatformsLinked => '我们支持的你都关联完了。';

  @override
  String get verifyStatusVerified => '已验证';

  @override
  String get verifyStatusUnverified => '未验证';

  @override
  String get verifyStatusSignInExpired => 'Sign-in expired';

  @override
  String get verifyStatusAccountChanged => 'Account changed';

  @override
  String get verifyStatusNeedsConfirmation => 'Needs Confirmation';

  @override
  String get verifyConfirmationTitle => 'Divine Confirmation';

  @override
  String get verifyConfirmationHeroBody => '在你的主页上获得确认标记，展示已关联的账号。登录各个账号即可关联。';

  @override
  String get verifyConfirmationIncludedTitle => '包含的功能';

  @override
  String get verifyConfirmationIncludedCheckmark => '主页上的确认标记';

  @override
  String get verifyConfirmationIncludedSignIn => '登录并关联账号';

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
  String get verifyGetConfirmation => '获取 Divine Confirmation';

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
    return '解除关联 $platform 账号 $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '解除关联 $platform？';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity 将不再显示在你的资料页上。之后可以重新关联，但需要再登录一次，或者重新发一条证明帖。';
  }

  @override
  String get verifyUnlinkConfirmCta => '解除关联';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return '关联你的 $platform 账号';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => '一键';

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
    return '登录 $platform，剩下的交给我们。不会发布任何内容。';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return '使用 $platform 继续';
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
  String get verifyConnectProofTitle => '或者发一条证明';

  @override
  String get verifyConnectProofExplainer => '在你的账号上发布你的 npub，然后把那条帖子的链接贴进来。';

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
  String get verifyNpubLabel => '你的 npub';

  @override
  String get verifyCopyNpubSemanticLabel => '复制你的 npub';

  @override
  String get verifyNpubCopied => '已复制 npub';

  @override
  String get verifyIdentityLabel => '账号名称';

  @override
  String get verifyProofLabel => '帖子链接';

  @override
  String get verifyConnectProofCta => '核查并关联';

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
  String get verifyErrorVerifierUnreachable => '连不上验证服务。过一会儿再试。';

  @override
  String get verifyErrorOauthFailed => '没成功。再试一次吧。';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => '先填你的 handle。';

  @override
  String get verifyErrorPublishFailed => '验证通过了，但没有中继接受这次更新。再试一次。';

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
  String get verifyErrorOauthUnavailable => '这个还没接一键登录。用下面的证明帖吧。';

  @override
  String get verifyConnectProofExplainerGithub =>
      '建一个公开 gist，把 npub 放在第一个文件里，然后贴上 gist 链接。';

  @override
  String get verifyConnectProofExplainerDiscord =>
      '在我们机器人能读到的 Discord 频道里发你的 npub，然后贴上那条消息的链接。服务器邀请证明不了什么。';

  @override
  String get verifyConnectProofExplainerTwitter =>
      '用那个账号发一条带 npub 的推文，然后贴上推文链接。';

  @override
  String get verifyConnectProofExplainerMastodon =>
      '用那个账号发一条带 npub 的嘟文，然后贴上链接。账号名要带实例 — mastodon.social/@example，不是只写 example。';

  @override
  String get verifyConnectProofExplainerTelegram =>
      '关联的是频道，不是你的 Telegram 账号。频道要先有公开链接（Telegram 新建的默认私密）。在那里发你的 npub，再贴上消息链接。';

  @override
  String get verifyConnectProofExplainerBluesky =>
      '上面登录过了？那就不用再做什么。没有的话，发一条带 npub 的帖子并贴上链接。';

  @override
  String get verifyConnectProofExplainerTiktok => '把 npub 写进视频文案，然后贴上那条视频的链接。';

  @override
  String get verifyConnectProofExplainerYoutube => '把 npub 写进视频简介，然后贴上那条视频的链接。';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform 已关联。';
  }

  @override
  String get verifyErrorTelegramNotPublic => '那是私密频道或邀请链接。先给频道设置公开链接，再贴消息链接。';

  @override
  String get verifyErrorRemoveFailed => '没能解除关联。再试一次。';

  @override
  String get verifyErrorLinksUnreadable => '读不到你现有的关联，所以什么都没改。检查网络后再试一次。';

  @override
  String get verifyChannelLabel => '频道名称';

  @override
  String get verifyHowItWorksTitle => '这是怎么运作的？';

  @override
  String get verifyHowItWorksIntro => '把它想成两个账号之间的握手：';

  @override
  String get verifyHowItWorksYourSide =>
      '你的 Divine 资料说：“我是 Twitter 上的 @example。”';

  @override
  String get verifyHowItWorksOtherSide =>
      '你的 Twitter 账号确认：“是的，那个 Divine 资料是我的。”';

  @override
  String get verifyHowItWorksBothSides =>
      '我们两边都核对。对得上，你就通过了。这没法伪造——名字和照片可以抄，但没法从你真正的账号发帖。';

  @override
  String get verifyHowItWorksOwnership => '这些关联存在你自己的 Nostr 身份里，你随时可以在这里移除。';

  @override
  String get generalSettingsSectionIdentity => '身份';

  @override
  String get libraryFilterAll => '全部';

  @override
  String get libraryFilterArchive => '归档';

  @override
  String get libraryFilterDeleted => '已删除';

  @override
  String get libraryCategoryNewChipLabel => '新建';

  @override
  String get libraryCategoryCreateSemanticLabel => '创建分类';

  @override
  String get libraryCategoryCreateTitle => '新建分类';

  @override
  String get libraryCategoryCreateAction => '创建';

  @override
  String get libraryCategoryRenameTitle => '重命名分类';

  @override
  String get libraryCategoryRenameAction => '重命名';

  @override
  String get libraryCategoryDeleteAction => '删除分类';

  @override
  String get libraryCategoryNameLabel => '分类名称';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage => '片段还在，只是回到“全部”里。';

  @override
  String get libraryCategoryManageSemanticLabel => '重命名或删除此分类';

  @override
  String get libraryCategoryMoveTitle => '移动到';

  @override
  String get libraryCategoryMoveNone => '无分类';

  @override
  String get libraryCategoryMoveNewCategory => '新建分类';

  @override
  String get libraryArchiveAction => '归档';

  @override
  String get libraryUnarchiveAction => '取消归档';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '保留在这些分类中吗？',
      one: '保留在此分类中吗？',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return '保留在$name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => '保留在各自的分类中';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return '从$name中移除';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => '从各自的分类中移除';

  @override
  String get libraryMoveSelectedClipsTooltip => '移动所选片段';

  @override
  String get libraryCategoryEmptyTitle => '这里还没有内容';

  @override
  String get libraryCategoryEmptySubtitle => '选几个片段，把它们移到这个分类里。';

  @override
  String get libraryArchiveEmptyTitle => '归档里还没有内容';

  @override
  String get libraryArchiveEmptySubtitle => '归档的片段在这里等着，不会挤在主素材库里。';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个片段移到 $name',
      one: '已将 1 个片段移到 $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个片段移出分类',
      one: '已将 1 个片段移出分类',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已归档 $count 个片段',
      one: '已归档 1 个片段',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个片段已回到素材库',
      one: '1 个片段已回到素材库',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => '更改邮箱';

  @override
  String get accountSettingsChangeEmailSubtitle => '把账号换到另一个邮箱地址';

  @override
  String get accountSettingsChangePassword => '更改密码';

  @override
  String get accountSettingsChangePasswordSubtitle => '设置一个新的登录密码';

  @override
  String get accountCredentialsNeedsSignIn => '登录状态已过期。请重新登录后再更改。';

  @override
  String get accountCredentialsPasswordNotSet =>
      '你是通过 Google 或 Apple 登录的，所以还没有密码。我们可以给你发一封邮件，里面有设置密码的链接。';

  @override
  String get accountCredentialsPasswordSetupSend => '通过邮件发送链接';

  @override
  String get accountCredentialsPasswordSetupSent => '请查看邮箱，用里面的链接设置密码。';

  @override
  String get accountCredentialsRateLimited => '尝试次数太多，过几分钟再试。';

  @override
  String get accountCredentialsNetwork => '连不上 Divine。检查网络后再试一次。';

  @override
  String get accountCredentialsUnknown => '没成功，请再试一次。';

  @override
  String get changePasswordSubtitle => '输入当前密码，然后设置新密码。';

  @override
  String get changePasswordCurrentLabel => '当前密码';

  @override
  String get changePasswordWrongCurrent => '这不是你的当前密码。';

  @override
  String get changePasswordSuccess => '密码已更改。';

  @override
  String get changeEmailSubtitle => '我们会向你的新邮箱发送链接。如果你的账号已绑定邮箱，我们也会向那个邮箱发送链接。';

  @override
  String changeEmailCurrentAddress(String email) {
    return '账号邮箱：$email';
  }

  @override
  String get changeEmailNewLabel => '新邮箱';

  @override
  String get changeEmailPasswordLabel => '你的密码';

  @override
  String get changeEmailSameAsCurrent => '这已经是你的邮箱地址了。';

  @override
  String get changeEmailWrongPassword => '这不是你的密码。';

  @override
  String get changeEmailSubmit => '请求确认';

  @override
  String get changeEmailSentTitle => '查看你的邮箱';

  @override
  String changeEmailSentMessage(String email) {
    return '打开 $email 收到的链接。如果你的账号已绑定邮箱，也请打开那个邮箱收到的链接。';
  }

  @override
  String get changeEmailSentExpiry => '每条链接在 24 小时后失效。';

  @override
  String get changeEmailSentDone => '知道了';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount 条视频',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => '互相关注';

  @override
  String get socialProofFollowsYou => '关注了你';

  @override
  String get socialProofYouFollow => '已关注';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount 位粉丝',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage => '视频暂时加载不出来。\n是我们的问题，正在修复。';

  @override
  String get feedOfflineMessage => '你当前处于离线状态。\n请检查网络后重试。';

  @override
  String get dbFailureTitle => '无法解锁你的本地数据库';

  @override
  String get dbFailureAdviceResettable =>
      '重启无法解决这个问题。重置下方的本地数据库可以让 Divine 全新开始 — 你的账号会保留。';

  @override
  String get dbFailureAdviceRestart => '解锁设备后重新启动 Divine。如果问题持续出现，请更新应用或联系支持。';

  @override
  String get dbFailureAdviceHotJournal =>
      '请尝试重启一次 Divine。如果问题持续出现，请更新应用或联系支持。你的本地数据仍然保留着。';

  @override
  String dbFailureDiagnostic(String code) {
    return '诊断：$code';
  }

  @override
  String get dbFailureCloseApp => '关闭 Divine';

  @override
  String get dbFailureResetAction => '重置本地数据库';

  @override
  String get dbFailureConfirmTitle => '重置你的本地数据库？';

  @override
  String get dbFailureConfirmBody =>
      '你的账号会保留。保存在此设备上的草稿和片段将被删除 — 消息和信息流会从网络重新获取。';

  @override
  String get dbFailureResetConfirm => '立即重置本地数据库';

  @override
  String get dbFailureCancel => '取消';

  @override
  String get dbFailureResetFailed => '没有成功。请关闭 Divine 后重试。';

  @override
  String get dbFailureResetDoneTitle => '本地数据库已重置';

  @override
  String get dbFailureResetDoneBody => '关闭 Divine 后重新打开 — 下次启动会建立全新的本地数据库。';

  @override
  String get authSignInOptionsInfo => '关于登录选项';

  @override
  String get authShowPassword => '显示密码';

  @override
  String get authHidePassword => '隐藏密码';

  @override
  String get followUserSemanticLabel => '关注用户';

  @override
  String get unfollowUserSemanticLabel => '取消关注用户';

  @override
  String get commentsLoadingSemanticLabel => '正在加载评论';

  @override
  String get analyticsWindowAll => '全部';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return '关注用户 $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return '取消关注用户 $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / 月';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / 年';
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
  String get updateGentleTitle => '全新更新';

  @override
  String updateGentleBody(String version) {
    return '$version 版本刚刚上线';
  }

  @override
  String get updateModerateTitle => '自上次检查后已有新版本';

  @override
  String get updateUrgentTitle => '你缺少重要修复';

  @override
  String get requiredUpdateTitle => '该更新 Divine 了';

  @override
  String get requiredUpdateBody =>
      '这个版本有个问题，我们不能让它继续运行。更新后就能继续使用。你的草稿和片段会保留在此设备上。';

  @override
  String get requiredUpdateUnavailableTitle => '这个版本已无法使用';

  @override
  String get requiredUpdateUnavailableBody =>
      '它有个问题，我们不能让它继续运行，而且暂时还没有找到适合此设备的更新。请稍后再试，或联系客服。不要删除应用，否则你的草稿和片段会丢失。';

  @override
  String get updateNotNow => '暂不';

  @override
  String get updateAction => '更新';

  @override
  String get announcementViewContest => '查看比赛';

  @override
  String get featuredFeedUnavailable => '此精选动态已不可用。';

  @override
  String updateNewIn(String version) {
    return '$version 新增内容：';
  }

  @override
  String get settingsUpdateAvailable => '有可用更新';

  @override
  String get soundUploadChooseFile => '选择音频文件';

  @override
  String get soundUploadSupportedFormats => 'AAC、M4A、MP3、WAV 或 FLAC';

  @override
  String get soundUploadChangeFile => '更换';

  @override
  String get soundUploadReuseNotice => 'Divine 上的任何人都可以在视频里使用这个声音，每次都会署上你的名字。';

  @override
  String get soundUploadShareAction => '分享声音';

  @override
  String get soundUploadShared => '你的声音已发布，并已存入声音库。';

  @override
  String get soundUploadFailed => '无法分享该声音。请重试。';

  @override
  String get soundUploadSignInFirst => '登录后才能分享声音。';

  @override
  String get soundUploadAccountRestricted => '你的账号受到限制，所以无法分享这个声音。';

  @override
  String get savedSoundDeleteConfirmTitle => '要删除这个声音吗？';

  @override
  String get savedSoundDeleteConfirmMessage =>
      '这是你的声音，它会从 Divine 的声音列表和署名中对所有人消失。音频文件本身暂时仍保留在原链接，已经使用它的视频会保留原有音频。';

  @override
  String get savedSoundDeleteForEveryone => '对所有人删除';

  @override
  String get savedSoundRemoveLocallyOnly => '仅从声音库移除';

  @override
  String get savedSoundDeleted => '声音已删除';

  @override
  String get savedSoundDeleteFailed => '无法删除该声音。请重试。';

  @override
  String get savedSoundDeleteFailedNotOwner => '你只能删除自己分享的声音。';

  @override
  String get audioPickerTypeGroup => '音频';

  @override
  String get soundUploadRetrySaveAction => '重新保存到声音库';

  @override
  String get crosspostingBenefitTitle => '把你的循环带到各处';

  @override
  String get crosspostingBenefitBody =>
      '在 Divine 发一次，直接分享到 Instagram。你的人早就在那儿了 —— 去和他们见面吧。你发出的每个循环都带着一个小小的链接回家，让下一位创作者也能找到我们。';

  @override
  String crosspostingBenefitConnect(String platform) {
    return '连接 $platform';
  }

  @override
  String get crosspostingAutoTitle => '设置一次即可';

  @override
  String crosspostingAutoBody(String platform) {
    return '你发布的每个新循环都会替你发到 $platform —— 无需额外点击。仅适用于你开启之后发布的循环。';
  }

  @override
  String get crosspostingAutoEnable => '开启自动';

  @override
  String get settingsAccountTitle => '账号';

  @override
  String get settingsWhatYouSeeTitle => '你看到的内容';

  @override
  String get settingsCreateShareTitle => '创作与分享';

  @override
  String get settingsPrivacySafetyTitle => '隐私与安全';

  @override
  String get settingsAppPreferencesTitle => '应用偏好设置';

  @override
  String get settingsConnectionsTitle => '连接';

  @override
  String get settingsHelpAboutTitle => '帮助与关于 Divine';

  @override
  String get settingsCreatorToolsSection => '创作者工具';

  @override
  String get settingsNostrNetworkSection => 'Nostr 网络';

  @override
  String get settingsAboutDivineSection => '关于 Divine';

  @override
  String get settingsAdvancedSection => '高级';

  @override
  String get settingsAccountSubtitle => '登录、身份、密钥和账号数据';

  @override
  String get settingsWhatYouSeeSubtitle => '语言、字幕、视频布局和过滤器';

  @override
  String get settingsCreateShareSubtitle => '录制、发布和创作者工具';

  @override
  String get settingsPrivacySafetySubtitle => '使用数据、内容审核和已屏蔽账号';

  @override
  String get settingsAppPreferencesSubtitle => '外观、语言、存储和高级选项';

  @override
  String get settingsConnectionsSubtitle => '应用、转发器、媒体服务器和权限';

  @override
  String get settingsHelpAboutSubtitle => '支持、法律信息和应用详情';

  @override
  String get settingsDiscordTitle => '加入我们的 Discord 服务器';

  @override
  String get settingsDiscordSubtitle => '与 Divine 团队和社区交流';

  @override
  String get settingsDiscordOpenError => '无法打开 Discord';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted 次循环',
      one: '$formatted 次循环',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人',
      one: '$count 人',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成员',
      one: '$count 位成员',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => '查看全部';

  @override
  String get peopleListsLoadFailed => '无法加载此列表。';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer => '把人加入列表，他们的最新视频就会汇集到一个任何人都能看的信息流里。';

  @override
  String get peopleListsPublicNotice => '此列表是公开的。任何人都可以看到它的名称、描述和其中的用户。';

  @override
  String get peopleListsPeopleLabel => '用户';

  @override
  String get peopleListsPeopleNone => '尚未添加用户';

  @override
  String get peopleListsSessionChanged => '你的账号或列表访问权限已更改。请重新打开此页面以继续。';

  @override
  String get listMemberNamesSeparator => '、';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name，私密，$count',
        'other': '$name，$count',
      },
    );
    return '$_temp0';
  }

  @override
  String postPublishCrosspostReconnect(int count, String platforms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '在跨平台发布设置中重新连接这些账号，才能继续发布：$platforms。',
      one: '在跨平台发布设置中重新连接 $platforms，才能继续发布。',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => '机器翻译';

  @override
  String get ideasNeedIdeas => '需要灵感？';

  @override
  String get ideasHide => '收起灵感';

  @override
  String get ideasFromVideo => '来自我的视频';

  @override
  String get ideasSurprise => '给我惊喜';

  @override
  String get ideasPrepare => '准备设备端建议';

  @override
  String get ideasUnavailable => '暂时无法从视频生成灵感，试试“给我惊喜”。';

  @override
  String get ideasSourceVideo => '根据你的视频';

  @override
  String get ideasSourceTranscript => '根据你的转录文本';

  @override
  String get ideasSourcePremade => '一点灵感';

  @override
  String get ideasUseBoth => '两个都用';

  @override
  String get ideasMore => '更多灵感';

  @override
  String get ideasGenerateTranscript => '生成转写文本';

  @override
  String get ideasEditTranscript => '编辑转写文本';

  @override
  String get ideasTranscript => '用于灵感的转写文本';

  @override
  String get ideasTranscriptionNotice =>
      '转写使用 Divine 服务，不可用时在设备上处理。文案建议在手机本地生成。这不会为帖子添加字幕。';

  @override
  String get ideasApplied => '已添加灵感，改成你的风格吧。';

  @override
  String get ideasUndo => '撤销';

  @override
  String get ideasTitleOne => '小小的瞬间';

  @override
  String get ideasDescriptionOne => '就是想分享这个。';

  @override
  String get ideasTitleTwo => '来啦';

  @override
  String get ideasDescriptionTwo => '分享我一天中的小片段。';

  @override
  String get ideasTitleThree => '值得循环';

  @override
  String get ideasDescriptionThree => '值得留下的瞬间。';

  @override
  String get ideasTitleFour => '我做的';

  @override
  String get ideasDescriptionFour => '送上一点我的小创作。';

  @override
  String get ideasTitleFive => '无需太多解释';

  @override
  String get ideasDescriptionFive => '只是想分享。';

  @override
  String get ideasTitleSix => '今天的一小段';

  @override
  String get ideasDescriptionSix => '把这个留在这里。';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '聊天室、$displayCount 条未读消息',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount 条新消息',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount 条未读消息',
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
      other: '$displayCount 人',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount 条消息',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => '过去24小时';

  @override
  String get messagesRoomLoading => '正在查看动态…';

  @override
  String get messagesRoomLoadFailed => '无法加载动态。';

  @override
  String get messagesRoomEmpty => '最近没有消息，打个招呼吧。';

  @override
  String get messagesDirect => '私信';

  @override
  String get messagesRooms => '聊天室';

  @override
  String messagesRoomsWithUnread(String badge) {
    return '聊天室 ($badge)';
  }

  @override
  String get messagesPublicTestRooms => '公开测试聊天室';

  @override
  String get messagesPublicTestDisclosure => '这些测试聊天室是公开的。任何有访问权限的人都可以阅读你的消息。';

  @override
  String get messagesNoRooms => '暂无聊天室';

  @override
  String get messagesRoomConnectionError => '无法连接到这个聊天室。请检查网络连接后重试。';

  @override
  String get followedHashtagsTitle => '已关注的话题标签';

  @override
  String get manageHashtags => '管理话题标签';

  @override
  String get followedHashtagsEmpty => '在话题标签页面关注后，即可在这里找到。';

  @override
  String get soundRequestAction => '请求使用此声音';

  @override
  String get soundRequestTitle => '有人想使用你的声音';

  @override
  String get soundRequestDescription => '允许重复使用此视频的声音，让任何人都能用它进行混剪。';

  @override
  String get soundRequestEnable => '允许重复使用声音';

  @override
  String get soundRequestSent => '已请求声音';

  @override
  String get soundReadyTitle => '你请求的声音已准备就绪';

  @override
  String get soundReadyDescription => '在下一个视频中使用它，或保存到你的声音库。';

  @override
  String get soundReadyUse => '使用此声音';

  @override
  String get soundReadySave => '保存到我的声音';

  @override
  String get soundRequestSaved => '已保存';

  @override
  String get inboxRequestsMarkAllReadShort => '全部标为已读';

  @override
  String get inboxRequestsDismissed => '已搁置';

  @override
  String get inboxRequestsDismissedEmpty => '没有已搁置的对话';

  @override
  String get inboxRequestDismiss => '搁置';

  @override
  String get inboxRequestRestore => '恢复';

  @override
  String get inboxThreadMarkRead => '标为已读';

  @override
  String get inboxThreadMarkedRead => '已标为已读';

  @override
  String get videoEditorLayoutLabel => '布局';

  @override
  String get videoEditorOpenLayoutSemanticLabel => '把片段排成分屏';

  @override
  String get videoEditorMakeSquareLabel => '正方形';

  @override
  String get videoEditorMakeVerticalLabel => '竖屏';

  @override
  String get videoEditorMakeSquareSemanticLabel => '把视频改成正方形';

  @override
  String get videoEditorMakeVerticalSemanticLabel => '把视频改成竖屏';

  @override
  String get videoEditorMadeSquareAnnouncement => '视频现在是正方形';

  @override
  String get videoEditorMadeVerticalAnnouncement => '视频现在是竖屏';

  @override
  String get videoEditorLayoutTitle => '布局';

  @override
  String get videoEditorLayoutCloseSemanticLabel => '关闭布局';

  @override
  String get videoEditorLayoutDoneSemanticLabel => '放置布局';

  @override
  String get videoEditorLayoutPresetSideBySide => '左右并排';

  @override
  String get videoEditorLayoutPresetStacked => '上下堆叠';

  @override
  String get videoEditorLayoutPresetThreeStacked => '三行';

  @override
  String get videoEditorLayoutPresetOneOverTwo => '上一下二';

  @override
  String get videoEditorLayoutPresetGrid => '四宫格';

  @override
  String get videoEditorLayoutPresetThreeColumns => '三列并排';

  @override
  String get videoEditorLayoutPresetTwoOverOne => '上二下一';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => '左一右二';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => '左二右一';

  @override
  String get videoEditorLayoutPresetOneOverThree => '上一下三';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft => '画中画，左上';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight => '画中画，右上';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft => '画中画，左下';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight => '画中画，右下';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => '斜线左右';

  @override
  String get videoEditorLayoutPresetSlantedStacked => '斜线上下';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => '斜线三行';

  @override
  String get videoEditorLayoutPresetFourColumns => '四列并排';

  @override
  String get videoEditorLayoutPresetFourStacked => '四行';

  @override
  String get videoEditorLayoutPresetThreeOverOne => '上三下一';

  @override
  String get videoEditorLayoutPresetOneBesideThree => '左一右三';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => '左三右一';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => '圆形窗口，左上';

  @override
  String get videoEditorLayoutPresetCircleTopRight => '圆形窗口，右上';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft => '圆形窗口，左下';

  @override
  String get videoEditorLayoutPresetCircleBottomRight => '圆形窗口，右下';

  @override
  String get videoEditorLayoutPresetTwoCircles => '两个圆形窗口';

  @override
  String get videoEditorLayoutPresetThreeCircles => '三个圆形窗口';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return '格子 $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return '格子 $number，空';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => '替换格子中的片段';

  @override
  String get videoEditorLayoutRemoveClipLabel => '从格子中移除片段';

  @override
  String get videoEditorLayoutGapLabel => '间距';

  @override
  String get videoEditorLayoutBorderColorLabel => '边框颜色';

  @override
  String get videoEditorLayoutApplying => '正在排布你的布局…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return '第 $step 步，共 $count 步';
  }

  @override
  String get videoEditorLayoutFailed => '没能放置布局。再试一次吧。';

  @override
  String get videoEditorLayoutClipsDidNotFit => '有些片段放不下了：所有格子都满了。';

  @override
  String userRowPosted(String time) {
    return '发布于$time';
  }

  @override
  String get inboxActionLeaveGroup => '退出群聊';

  @override
  String get inboxGroupMemberNamesSeparator => '、';

  @override
  String get inboxGroupMembers => '群成员';

  @override
  String get inboxRenameGroup => '修改群聊名称';

  @override
  String get inboxGroupNameLabel => '群聊名称';

  @override
  String get inboxRenameGroupSave => '保存';

  @override
  String get inboxRenameGroupFailed => '无法修改群聊名称，再试一次。';

  @override
  String inboxGroupRenamedByYou(String name) {
    return '你将群聊名称改为“$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender 将群聊名称改为“$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return '群聊名称已改为“$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => '退出群聊？';

  @override
  String get inboxLeaveGroupConfirmBody =>
      '它会从你的收件箱中移除，新消息也不会让它回来。在群里再发一条消息即可重新加入。其他人不会收到通知。';

  @override
  String get inboxLeaveGroupConfirmConfirm => '退出';

  @override
  String get inboxLeftGroup => '已退出群聊';

  @override
  String get listPrivateConversionTooLarge =>
      '此列表太大，无法设为私密。请先移除一些视频。你的修改仍保留在这里，尚未保存。';

  @override
  String get listsDiscoveryLoadingLabel => '正在加载列表';

  @override
  String get listsDiscoveryEmpty => '这次没找到列表。下拉刷新试试。';

  @override
  String get listSearchPeopleUnavailable => '人员列表暂时不可用。';

  @override
  String get listSearchVideosUnavailable => '视频列表暂时不可用。';

  @override
  String get authAccountCleanupFailed => '无法清除上一个账号的数据。请重试。';

  @override
  String get peopleListsAddPeopleSearchHint => '搜索用户';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '把 $name 从列表移除';
  }

  @override
  String get peopleListsMembershipUpdateFailed => '无法更新列表，请重试。';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '把 $name 加入列表';
  }

  @override
  String get listMakePublicLabel => '设为公开';

  @override
  String get listMakePublicSubtitle => '让其他人看到此列表';

  @override
  String get listVideoNotAdded => '你的列表已创建，但未添加此视频。';

  @override
  String get listPrivateCollaboratorsWarning => '将此列表设为私密也会移除其协作者。';

  @override
  String get listVideoPendingSync => '你的列表和视频已保存在此设备上。视频正在等待同步。';

  @override
  String get listRetrySync => '立即同步';

  @override
  String get listRelayBlocked => '中继拒绝了这次更改。你的修改已保存在此设备上。';

  @override
  String get listConflictNotice => '此列表已在其他地方更改。你在此设备上的编辑仍保存在这里。';

  @override
  String get listUseLatestVersion => '使用最新同步的列表';

  @override
  String get listDiscardDraftConfirmation => '这会舍弃你在此设备上的编辑，并替换为最新同步的列表。';

  @override
  String get listDiscardLocalEdits => '舍弃本地编辑';

  @override
  String get listPermissionsUnconfirmed => '无法确认此更改。请重试。';

  @override
  String get listRecoveryPending => '此列表有等待同步的更改。';

  @override
  String get listPermissionsRecoveryPending => '更改已被接受。点击立即同步以完成保存。在此之前，编辑将暂停。';

  @override
  String get listRecoveryReadOnly => '视频列表中保存的部分更改需要恢复。你可以查看视频列表，但编辑已暂停。';

  @override
  String get listAddToLists => '加入列表';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      '你的账号删除请求正在处理中，但我们未能完成退出登录。请重试。';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      '你的 Divine 账号已删除，但你在此设备上仍处于登录状态。请重试。';

  @override
  String get videoEditorLoopRepairSmoothed => '循环已优化';

  @override
  String get videoEditorLoopRepairProgress => '正在对齐循环…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return '循环已优化。已移除 $seconds 秒。';
  }

  @override
  String get notificationFromDivine => '来自 Divine';

  @override
  String get announcementUnavailable => '此公告已不可用。';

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
  String get creatorHighlightLabel => '你的今日亮点';

  @override
  String creatorHighlightCreatedToday(int count) {
    return '你今天创作的视频：$count 个。';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return '本周创作天数：$count 天。继续创作吧。';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '你本周发布的视频截至目前的总播放次数：$countString 次。';
  }

  @override
  String get creatorHighlightTopVideo => '你本周发布的视频中播放次数最多的一条';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '目前播放次数：$countString 次，还在继续。';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '你本周发布的视频截至目前的总点赞数：$countString 个。';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '你本周发布的视频截至目前的总评论数：$countString 条。';
  }

  @override
  String get creatorHighlightAnalytics => '查看你的数据';

  @override
  String get creatorHighlightInvite => '叫上你的朋友';

  @override
  String get inviteFriendsTitle => '叫上你的朋友';

  @override
  String get inviteFriendsMessageLabel => '你的消息';

  @override
  String get inviteFriendsDefaultMessage => '还记得 Vine 吗？它回来了，而且还禁了 AI！';

  @override
  String inviteFriendsLinkNote(String url) {
    return '你的链接会附在末尾：$url';
  }

  @override
  String get inviteFriendsShare => '分享';

  @override
  String get inviteFriendsShareFailed => '无法打开分享。请再试一次。';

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
    return '$chat：$outcome';
  }

  @override
  String get collabRoomInviteDmBody => '一起拍个视频吧！打开 Divine，加入我的房间，拍下你的部分。';

  @override
  String get collabRoomJoinDmBody => '我加入！等不及要拍我的部分了。';

  @override
  String get collabRoomDeclineDmBody => '这次来不了，玩得开心！';

  @override
  String get collabRoomLeaveDmBody => '我已离开我们的视频房间。';

  @override
  String get collabRoomStartedDmBody => '开拍了！打开 Divine，拍下你的部分。';

  @override
  String get collabRoomPostedDmBody => '我们的视频发布啦！谢谢你的参与。';

  @override
  String get collabRoomCancelledDmBody => '我取消了我们的视频房间。';

  @override
  String get collabRoomUpdatedDmBody => '我们的视频房间有变化，打开 Divine 看看。';

  @override
  String get collabRoomCameraMode => '一起拍';

  @override
  String get collabRoomTitle => '一起来拍';

  @override
  String get collabRoomMissing => '这个房间已经不存在了。';

  @override
  String get collabRoomYou => '你';

  @override
  String get collabRoomHost => '房主';

  @override
  String get collabRoomStatusInvited => '已邀请';

  @override
  String get collabRoomStatusJoined => '已加入';

  @override
  String get collabRoomStatusPartIn => '已交片段';

  @override
  String get collabRoomStatusDeclined => '来不了';

  @override
  String get collabRoomStatusLeft => '已离开';

  @override
  String get collabRoomStatusRemoved => '这次不参加';

  @override
  String get collabRoomPickLayout => '选择布局';

  @override
  String get collabRoomStartButton => '开始拍摄';

  @override
  String get collabRoomStartHint => '有人加入后就能开始。到那时还没加入的人这次就不参加了。';

  @override
  String get collabRoomWaitingForHost => '正在等待房主开始拍摄。';

  @override
  String get collabRoomJoinButton => '加入';

  @override
  String get collabRoomLeaveButton => '离开房间';

  @override
  String get collabRoomFilmPartButton => '拍我的部分';

  @override
  String get collabRoomRefilmPartButton => '重新拍';

  @override
  String get collabRoomFilmHint => '每个人拍自己的部分，会按你所在格子的形状裁剪。';

  @override
  String get collabRoomComposeButton => '合成视频';

  @override
  String get collabRoomComposeWaiting => '正在等待所有人的部分。';

  @override
  String get collabRoomSoundHint => '点一个部分即可使用它的声音。';

  @override
  String get collabRoomSoundSemanticLabel => '使用这个部分的声音';

  @override
  String get collabRoomRemoveMember => '移除';

  @override
  String get collabRoomCancelButton => '取消';

  @override
  String get collabRoomCancelConfirmTitle => '取消这个视频？';

  @override
  String get collabRoomCancelConfirmBody => '房间将对所有人关闭。';

  @override
  String get collabRoomPickNewLayout => '有人退出了。请为剩下的人选择一个布局。';

  @override
  String get collabRoomPickLayoutForAll => '有人加入了。请为所有人选择一个布局。';

  @override
  String get collabRoomComposing => '正在合成…';

  @override
  String get collabRoomComposeFailed => '视频合成失败，请重试。';

  @override
  String get collabRoomPosted => '这个视频已发布。大家辛苦了！';

  @override
  String get collabRoomCancelled => '这个房间已取消。';

  @override
  String get collabRoomActionFailed => '发送失败。请检查网络后重试。';

  @override
  String get collabRoomRemovedYou => '这次你不在其中。';

  @override
  String get collabRoomDeclinedYou => '你谢绝了这次邀请。';

  @override
  String get collabRoomPartSent => '你的部分已送达，房主会把所有部分合在一起。';

  @override
  String get collabRoomPartTitle => '你的部分';

  @override
  String get collabRoomPartRendering => '正在准备你的部分…';

  @override
  String get collabRoomPartRenderFailed => '无法准备你的部分。';

  @override
  String get collabRoomPartSendButton => '发送我的部分';

  @override
  String collabRoomPartUploading(String progress) {
    return '正在上传你的部分… $progress';
  }

  @override
  String get collabRoomPartUploaded => '已上传，可以发送了。';

  @override
  String get collabRoomInviteAgain => '再次邀请';

  @override
  String get collabRoomLeaveConfirmTitle => '离开这个房间？';

  @override
  String get collabRoomLeaveConfirmBody => '只有房主能再次邀请你。';

  @override
  String get collabRoomPartSendFailed => '无法发送你的部分，请重试。';

  @override
  String get collabRoomLobbyTitle => '一起拍视频';

  @override
  String get collabRoomLobbyBody => '最多邀请 3 位朋友。每个人拍自己的部分，最后合成一个分屏视频。';

  @override
  String get collabRoomLobbyBodyShort => '最多 3 位朋友，合成一个分屏视频。';

  @override
  String get collabRoomLobbyInvite => '邀请朋友';

  @override
  String get collabRoomInvitePickerTitle => '谁来参加？';

  @override
  String get collabRoomTileHosting => '你创建的房间';

  @override
  String get collabRoomTileGuest => '朋友的房间';

  @override
  String collabRoomTileOwner(String name) {
    return '$name的房间';
  }

  @override
  String get collabRoomTileInvited => '你收到了邀请';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return '正在拍摄各部分 · $done / $total';
  }

  @override
  String get collabRoomPhaseLobby => '正在等人加入';

  @override
  String get collabRoomPhaseReady => '可以开始拍摄了';

  @override
  String get collabRoomPhaseWaitingForHost => '正在等待房主开始拍摄';

  @override
  String get collabRoomCreateFailed => '邀请发送失败，请重试。';

  @override
  String get collabRoomInviteCardTitle => '一起拍个视频吧';

  @override
  String get collabRoomInviteCardBody => '加入房间后，每个人拍自己的部分。';

  @override
  String get collabRoomOpenButton => '打开房间';

  @override
  String get collabRoomCallMute => '静音';

  @override
  String get collabRoomCallUnmute => '取消静音';

  @override
  String get collabRoomCallCameraOn => '打开摄像头';

  @override
  String get collabRoomCallCameraOff => '关闭摄像头';

  @override
  String get collabRoomCallConnecting => '正在连接通话…';

  @override
  String get collabRoomCallFailed => '无法开始通话。请检查 Divine 是否可以使用你的麦克风。';

  @override
  String get collabRoomCallUnreachable => '无法连接到其他人。请检查网络后重试。';

  @override
  String get collabRoomCallJoin => '加入通话';

  @override
  String get collabRoomCallCameraFailed => '无法打开你的摄像头。';

  @override
  String get collabRoomCallMuted => '已静音';

  @override
  String get collabRoomSwapSeatHint => '点按布局中的两个位置即可交换。';

  @override
  String get collabRoomSwapSeatSemanticLabel => '交换这个位置';

  @override
  String get collabRoomArrangementSideBySide => '左右并排';

  @override
  String get collabRoomArrangementSeries => '依次播放';

  @override
  String get collabRoomPartLengthLabel => '每段时长';

  @override
  String get collabRoomSwapOrderHint => '点按两个片段即可交换顺序。';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return '每个人拍自己的部分，最长 $seconds 秒。各部分依次播放。';
  }

  @override
  String get collabRoomSeriesReadyHint => '所有部分都到齐了。合成视频吧！';

  @override
  String get badgeDiscoveryTitle => '徽章让人们相聚';

  @override
  String get badgeDiscoveryBody =>
      '任何人都可以创建和颁发徽章。你可以选择在个人资料中展示哪些徽章。探索一个徽章，了解它的社区，并关注其中的人。';

  @override
  String get badgeDiscoveryMyBadges => '我的徽章';

  @override
  String get badgeDiscoveryEmpty => '暂未找到社区。下拉重试。';

  @override
  String get badgeCommunityFollowHint => '将社区视频添加到你的关注动态中。关注个人需要单独操作。';

  @override
  String get badgeOfficialLabel => '官方';

  @override
  String badgeDiscoveryCardLabel(String badgeName, String issuerName) {
    return '$badgeName，$issuerName';
  }

  @override
  String badgeDiscoveryOfficialCardLabel(
    String badgeName,
    String issuerName,
    String officialLabel,
  ) {
    return '$badgeName，$issuerName，$officialLabel';
  }

  @override
  String badgeDiscoveryWebsiteLabel(String website) {
    return '前往$website了解更多';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return '$badgeName的视频';
  }

  @override
  String get menuBarEdit => '编辑';

  @override
  String get menuBarUndo => '撤销';

  @override
  String get menuBarRedo => '重做';

  @override
  String get menuBarCut => '剪切';

  @override
  String get menuBarCopy => '拷贝';

  @override
  String get menuBarPaste => '粘贴';

  @override
  String get menuBarSelectAll => '全选';

  @override
  String get menuBarView => '显示';

  @override
  String get menuBarVideo => '视频';

  @override
  String get menuBarPreviousVideo => '上一个视频';

  @override
  String get menuBarNextVideo => '下一个视频';

  @override
  String get menuBarPlayPause => '播放/暂停';

  @override
  String get menuBarMute => '静音';

  @override
  String get menuBarUnmute => '取消静音';

  @override
  String get menuBarWindow => '窗口';

  @override
  String get menuBarHelp => '帮助';

  @override
  String get emailConfirmationTitle => '确认你的邮箱';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return '我们已向 $email 发送了一个链接。点击它即可解锁私信，并确保你随时都能回到自己的账号。';
  }

  @override
  String get emailConfirmationResendButton => '重新发送邮件';

  @override
  String emailConfirmationNotice(String email) {
    return '你已加入！去 $email 查收邮件，确认你的账号。';
  }

  @override
  String get emailConfirmationResendSent => '已请求确认。请查看你的收件箱。';

  @override
  String get emailConfirmationResendFailed => '这封没发出去，稍后再试试。';

  @override
  String get emailConfirmationMessagesTitle => '确认邮箱后即可开始发私信';

  @override
  String emailConfirmationMessagesBody(String email) {
    return '点击我们发送到 $email 的链接，私信就全归你啦。';
  }

  @override
  String get emailConfirmationCheckInbox => '请在收件箱中查找确认链接。';

  @override
  String get emailConfirmationDone => '邮箱已确认，私信已解锁。';

  @override
  String get emailConfirmationLinkConfirmed => '邮箱已确认。';

  @override
  String get emailConfirmationAddEmailTitle => '添加邮箱';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      '你的账号目前没有绑定邮箱。添加一个，确保你随时都能回到自己的账号。';

  @override
  String get emailConfirmationAddEmailButton => '添加邮箱';

  @override
  String get emailConfirmationSendBlocked => '确认邮箱后才能发私信。';

  @override
  String get emailConfirmationCapReached => '新账号每小时的上限就是这些。确认邮箱即可解除限制。';

  @override
  String get findPeopleTitle => '寻找用户';

  @override
  String get findPeopleDescription => '关注活跃创作者和已恢复的 Vine 存档。';

  @override
  String get findPeopleSuggested => '为你推荐';

  @override
  String get findPeopleArchive => '已恢复的 Vine 存档';

  @override
  String get findPeopleEmpty => '暂时没有更多推荐。试着搜索某个人吧。';

  @override
  String get findPeopleDismiss => '忽略推荐';

  @override
  String get findPeopleLoadMore => '加载更多';

  @override
  String get findPeopleContinueWatching => '继续观看';

  @override
  String get settingsSearchHint => '搜索设置';

  @override
  String get settingsSearchNoResults => '未找到设置。试试其他词语。';

  @override
  String get settingsSearchTextSizeKeywords => '字体大小 字号 缩放 放大 缩小 大字 小字 无障碍';

  @override
  String get settingsSearchAppearanceKeywords => '主题 深色模式 浅色模式 颜色';

  @override
  String get libraryBackupTitle => '素材库备份';

  @override
  String get settingsStorageBackupDescription =>
      '把你的片段和草稿转移到另一台设备，内容凭证也会一起带过去。';

  @override
  String get settingsStorageBackupButton => '备份或恢复';

  @override
  String get libraryBackupIntro =>
      '把你的片段和草稿保存到一个文件里，然后在另一台设备上恢复。内容凭证会保留在你的片段上。';

  @override
  String get libraryBackupEncryptionNote => '文件已加密，只有你的账号能打开。';

  @override
  String get libraryBackupBackUpButton => '备份素材库';

  @override
  String get libraryBackupRestoreButton => '从备份恢复';

  @override
  String get libraryBackupPreparing => '正在准备你的素材库…';

  @override
  String get libraryBackupWriting => '正在保存备份…';

  @override
  String get libraryBackupReading => '正在打开备份…';

  @override
  String get libraryBackupRestoring => '正在恢复素材库…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get libraryBackupKeepOpen => '完成前请保持 Divine 打开。';

  @override
  String get libraryBackupSavedTitle => '备份已保存';

  @override
  String get libraryBackupRestoredTitle => '素材库已恢复';

  @override
  String get libraryBackupSizeLabel => '大小';

  @override
  String get libraryBackupLeftOutTitle => '部分片段不会备份';

  @override
  String get libraryBackupLeftOutIntro =>
      '备份只包含带内容凭证的片段，以及所有片段都带凭证的草稿，这样恢复的一切仍能证明是用 Divine 拍摄的。以下内容无法加入：';

  @override
  String get libraryBackupLeftOutLabel => '未包含的片段';

  @override
  String get libraryBackupBackUpRestButton => '备份其余内容';

  @override
  String get libraryBackupNothingLeft => '目前还没有可以加入备份的内容。';

  @override
  String get libraryBackupLeftOutMissingFootage => '它的视频文件已不在这台设备上。';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      '暂时无法添加内容凭证，可能是因为你处于离线状态。稍后再备份一次即可加入。';

  @override
  String get libraryBackupLeftOutSigningUnsupported => '此版本的 Divine 无法添加内容凭证。';

  @override
  String get libraryBackupLeftOutStopMotion => '定格动画片段由照片组成，照片无法附带内容凭证。';

  @override
  String get libraryBackupLeftOutNoProof => '它没有内容凭证，Divine 也无法事后添加。';

  @override
  String get libraryBackupLeftOutNotVerified => '它的内容凭证无法确认是用 Divine 拍摄的。';

  @override
  String get libraryBackupLeftOutDraftsLabel => '未包含的草稿';

  @override
  String get libraryBackupLeftOutDraftMissingFootage => '它的一个片段已不在这台设备上。';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      '暂时无法为它的一个片段添加内容凭证，可能是因为你处于离线状态。稍后再备份一次即可加入。';

  @override
  String get libraryBackupLeftOutDraftNoProof => '它的一个片段没有内容凭证，Divine 也无法事后添加。';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      '它的一个片段的内容凭证无法确认是用 Divine 拍摄的。';

  @override
  String get libraryBackupAlreadyHereLabel => '已在这台设备上';

  @override
  String get libraryBackupUnreadableLabel => '已跳过（无法读取）';

  @override
  String get libraryBackupUnprovenLabel => '已跳过（没有有效的内容凭证）';

  @override
  String get libraryBackupDoneButton => '完成';

  @override
  String get libraryBackupUnavailable => '你的账号还没准备好，请稍后再试。';

  @override
  String get libraryBackupNothingToBackUp => '还没有可以备份的内容。';

  @override
  String get libraryBackupSignerFailed => '无法访问你账号的密钥。请检查网络连接后再试。';

  @override
  String get libraryBackupCheckUnavailable => '无法检查内容凭证。请连接网络后再试。';

  @override
  String get libraryBackupWrongAccount => '这个备份属于另一个账号。请用那个账号登录后再恢复。';

  @override
  String get libraryBackupNotABackup => '这个文件不是 Divine 备份。';

  @override
  String get libraryBackupNewerVersion => '这个备份来自更新版本的 Divine。请更新应用后再试。';

  @override
  String get libraryBackupDamaged => '这个备份已损坏，没有恢复任何内容。';

  @override
  String get libraryBackupStorageFailed => '无法读取或写入文件。请确认存储空间足够后再试。';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW 内容设置可在 divine.video 上管理。';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      '此视频受年龄限制。请在 divine.video 上管理成人内容设置。';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice => ' Divine 对不当内容和滥用行为的用户零容忍。';

  @override
  String get cameraTipsOpenLabel => '6秒技巧';

  @override
  String get cameraTipsSheetTitle => '6秒技巧';

  @override
  String get cameraTipsAttribution => '教程来自 @howtodivine';

  @override
  String get cameraTipsRecommendedSection => '适用于此工具';

  @override
  String get cameraTipsMoreSection => '更多6秒技巧';

  @override
  String get cameraTipsAllSection => '观看6秒教程';

  @override
  String get cameraTipsLoadErrorTitle => '无法加载视频教程';

  @override
  String get cameraTipsLoadErrorRetry => '重试';

  @override
  String get cameraTipsEmptyMessage => '请稍后再来看看 @howtodivine 的新6秒教程。';

  @override
  String get cameraTipsPlayVideoLabel => '播放教程';

  @override
  String get cameraTipsPauseVideoLabel => '暂停教程';

  @override
  String get cameraTipsClosePlayerLabel => '关闭教程播放器';

  @override
  String get cameraTipsFullscreenLabel => '全屏观看教程';

  @override
  String get cameraTipsExitFullscreenLabel => '退出全屏';

  @override
  String get cameraTipsLoadingLabel => '正在加载教程';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return '音乐：$author 的 $work';
  }

  @override
  String get cameraTipsCreditCreatorLabel => '创作者';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$source 上的 $author';
  }

  @override
  String get cameraTipsCreditLicenseLabel => '许可';

  @override
  String get cameraTipsCreditEdited => '已为本教程编辑';

  @override
  String get cameraTipsVideoUnavailable => '当前无法预览';

  @override
  String get cameraTipsQuickTipCapture => '轻点或长按快门拍摄最长6秒的片段，然后在编辑器中细调。';

  @override
  String get cameraTipsQuickTipStopMotion => '轻点快门逐帧拍摄，制作循环定格动画。';

  @override
  String get cameraTipsQuickTipTogether => '邀请好友一起拍摄分屏6秒循环视频。';

  @override
  String get cameraTipsQuickTipClassic => '在方形取景框任意位置长按，即可即拍6秒循环视频。';

  @override
  String get cameraTipsQuickTipUpload => '每条 Divine 视频都在应用内拍摄，让动态保持由人类亲手创作。';

  @override
  String get cameraTipsQuickTipEditorMain => '剪辑片段、添加音频、涂鸦或叠加贴纸——探索时你的草稿始终安全。';

  @override
  String get cameraTipsQuickTipEditorText => '自定义文字样式，并拖动到画面的任意位置。';

  @override
  String get cameraTipsQuickTipEditorDraw => '直接在视频上涂鸦、标注精彩瞬间，或遮盖需要隐藏的区域。';

  @override
  String get cameraTipsQuickTipEditorStickers => '添加提及、话题提示或回复贴纸，让更多人加入你的循环。';

  @override
  String get cameraTipsQuickTipEditorAudio => '叠加音乐、自定义音效或配音，并与片段精准对齐。';

  @override
  String get cameraTipsQuickTipEditorLayout => '将片段排成分屏布局，或分离片段作为悬浮画中画。';

  @override
  String get cameraTipsQuickTipEditorEffects => '叠加视觉特效、滤镜或调色，为循环打造专属风格。';

  @override
  String get videoRecorderShutterHintCapture => '轻点或长按即可拍摄';

  @override
  String get videoRecorderShutterHintStopMotion => '轻点拍摄一帧';

  @override
  String get videoRecorderShutterHintClassic => '任意位置轻点并长按即可拍摄';

  @override
  String get walletTitle => '钱包';

  @override
  String get walletSettingsSubtitle => 'Cashu 电子现金与 Zap';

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
  String get walletDisabledMessage => '此账号暂不可使用钱包。';

  @override
  String get walletApprovalNeededTitle => '批准钱包设置';

  @override
  String get walletApprovalNeededBody => '您的签名器需要授权才能设置 Cashu 钱包。';

  @override
  String get walletApprovalNeededAction => '重试';

  @override
  String get walletPendingRecoveryNotice => '正在后台核对上一笔付款。如果余额显示不完整，请刷新。';

  @override
  String get walletRefreshTooltip => '刷新钱包';

  @override
  String get walletDepositAction => '充值';

  @override
  String get walletWithdrawAction => '提现';

  @override
  String get walletReceiveTokenAction => '收取代币';

  @override
  String get walletSendTokenAction => '发送代币';

  @override
  String get walletDepositTitle => '通过 Lightning 充值';

  @override
  String get walletAmountSatsLabel => '金额 (sats)';

  @override
  String get walletCreateInvoiceAction => '创建发票';

  @override
  String get walletInvoiceReadyTitle => 'Lightning 发票';

  @override
  String get walletCopyInvoiceAction => '复制发票';

  @override
  String get walletInvoiceCopied => '发票已复制到剪贴板';

  @override
  String get walletCheckPaymentAction => '检查付款';

  @override
  String get walletDismissAction => '关闭';

  @override
  String get walletWithdrawTitle => '支付 Lightning 发票';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 发票';

  @override
  String get walletPayInvoiceAction => '支付发票';

  @override
  String get walletReceiveTokenTitle => '兑换 Cashu 代币';

  @override
  String get walletTokenInputLabel => 'Cashu 代币 (cashuB...)';

  @override
  String get walletRedeemAction => '兑换';

  @override
  String get walletSendTokenTitle => '创建 Cashu 代币';

  @override
  String get walletExportTokenAction => '创建代币';

  @override
  String get walletExportedTokenTitle => 'Cashu 代币已就绪';

  @override
  String get walletCopyTokenAction => '复制代币';

  @override
  String get walletTokenCopied => '代币已复制到剪贴板';

  @override
  String get walletLightningAddressCopied => 'Lightning 地址已复制';

  @override
  String get walletMintsSectionTitle => '铸币厂';

  @override
  String get walletNoMintsConfigured => '尚未配置铸币厂。';

  @override
  String get walletAddMintAction => '添加铸币厂';

  @override
  String get walletAddMintTitle => '添加 Cashu 铸币厂';

  @override
  String get walletMintUrlLabel => '铸币厂 URL';

  @override
  String get walletHistorySectionTitle => '最近记录';

  @override
  String get walletHistoryEmpty => '暂无钱包记录。';

  @override
  String get walletHistoryReceived => '收入';

  @override
  String get walletHistorySent => '支出';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已向钱包添加 $count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending => '发票尚未支付。请支付后再检查。';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已兑换 $count sats',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已创建 $count sats 代币',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已支付 $count sats',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => '付款正在等待确认。';

  @override
  String get walletFeedbackWithdrawUncertain => '付款状态不确定——资金可能仍在处理中。重试前请先刷新钱包。';

  @override
  String get walletFeedbackMintAdded => '已添加铸币厂';

  @override
  String get walletPaymentInsufficientBalance => '余额不足，无法支付所需金额和手续费。';

  @override
  String get zapRecipientWalletUnavailable => '此接收者无法接收 Zap。';

  @override
  String get walletGenericError => '钱包操作失败';

  @override
  String get walletNotReadyError => '钱包尚未就绪。请在设置中打开钱包以完成配置。';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '向 $recipient 发送 Zap';
  }

  @override
  String get zapSheetTitleFallback => '发送 Zap';

  @override
  String get zapCustomAmountLabel => '自定义金额 (sats)';

  @override
  String get zapCommentLabel => '留言（可能会公开）';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '发送 $count sats Zap',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance => '余额不足。请通过 Lightning 充值 sats 后继续。';

  @override
  String get zapAddSatsAction => '通过 Lightning 充值 sats';

  @override
  String get zapSendingLabel => '正在发送 Zap...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已发送 $count sats Zap',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap 等待确认';

  @override
  String get zapUncertainTitle => 'Zap 状态不确定';

  @override
  String get zapUncertainBody => '此付款可能仍在处理中。请勿盲目重试——先刷新钱包核对状态。';

  @override
  String get zapFailedTitle => 'Zap 失败';

  @override
  String get zapDoneAction => '完成';

  @override
  String get zapRetryAction => '重试';

  @override
  String get zapCancelAction => '取消';

  @override
  String get walletPaymentSendingDisabled => '此账号已禁用发送 Zap。';

  @override
  String get walletPaymentInvalidInput => '请检查发票或代币后重试。';

  @override
  String get walletDeleteAccountBlockedTitle => '请先转移钱包资金';

  @override
  String get walletDeleteAccountBlockedBalance =>
      '你的钱包中仍有 ecash 余额。删除此账号前请先提现或导出余额——已删除的签名密钥无法恢复。';

  @override
  String get walletDeleteAccountBlockedPending =>
      '有一笔钱包支付仍在后台结算中。删除此账号前，请打开钱包并刷新直至完成。';

  @override
  String get walletDeleteAccountBlockedExport =>
      '你有一个已导出但尚未领取的 Cashu 代币。删除此账号前请先检查状态或将其取回。';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      '此设备上存在本地钱包文件，但无法读取其加密密钥。删除此账号前请先检查钱包。';

  @override
  String get walletOpenWalletAction => '打开钱包';

  @override
  String get walletCustodyDisclosure =>
      'ecash 余额由你的 Cashu 铸币厂保管，而非由 Divine 保管。如果铸币厂关闭或停止兑付代币，Divine 无法找回资金。';

  @override
  String get walletWithdrawOnlyNotice => '此账号已禁用发送 Zap 和新的充值，你仍可提现或导出剩余余额。';

  @override
  String get walletTakeBackTokenAction => '取回代币';

  @override
  String get walletReviewPaymentAction => '确认付款详情';

  @override
  String get walletReviewTokenAction => '查看代币详情';

  @override
  String get walletPreviewAmountLabel => '金额';

  @override
  String get walletWithdrawFeeReserveLabel => '最高手续费预留';

  @override
  String get walletPreviewMintLabel => '铸币厂';

  @override
  String get walletEditInputAction => '编辑';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return '此代币来自不熟悉的铸币厂（$mintHost）。请仅兑换你信任的铸币厂发行的代币。';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      '你有一笔尚未过期的活跃 Lightning 充值发票。删除此账号前，请先打开钱包检查支付状态。';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你的钱包中仍有 $count sats。删除此账号前请先提现或导出余额——已删除的签名密钥无法恢复。',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => '仍然删除';

  @override
  String get walletDeleteAccountForfeitTitle => '永久放弃钱包资金？';

  @override
  String get walletDeleteAccountForfeitWarning =>
      '删除此账号将永久删除其签名密钥。任何剩余的 ecash 余额或待处理支付都将永久丢失，Divine 无法找回。';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除此账号将永久删除其签名密钥。你剩余的 $count sats 将永久丢失，Divine 无法找回。',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => '确认删除并放弃资金';

  @override
  String get yearInReviewTitle => '用循环视频回顾 2026';

  @override
  String get yearInReviewUnavailable => '你的年度回顾暂不可用。';

  @override
  String yearInReviewThrough(String date) {
    return '截至 $date';
  }

  @override
  String get yearInReviewIncludeStats => '显示我的数据';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '我获赞最多的 $countString 个视频';
  }

  @override
  String get yearInReviewTagline => '下个循环见。';

  @override
  String get yearInReviewPreview => '制作我的回顾';

  @override
  String get yearInReviewSharePost => '分享帖子';

  @override
  String get yearInReviewPublicPost => '任何人都可以观看和分享此帖子。';

  @override
  String get yearInReviewPost => '发布到 Divine';

  @override
  String get yearInReviewCommunity => '用循环视频回顾 Divine 的这一年';

  @override
  String get yearInReviewPosts => '我发的视频';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return '自 $date 起看过的人';
  }

  @override
  String get yearInReviewClipsUnavailable => '部分视频无法使用，已从本次回顾中省略。';

  @override
  String get watchHistoryTitle => '观看记录';

  @override
  String get watchHistorySettingsSubtitle => '你在这台设备上看过的视频';

  @override
  String get watchHistoryEmptyTitle => '还没有看过视频';

  @override
  String get watchHistoryEmptyMessage => '你看过的视频会显示在这里，方便你再次找到。';

  @override
  String get watchHistoryClearLabel => '清除观看记录';

  @override
  String get watchHistoryClearConfirmTitle => '清除你的观看记录？';

  @override
  String get watchHistoryClearConfirmMessage =>
      '记录会从这台设备上删除，且无法撤销。你看过的视频可能会再次出现在你的信息流中。';

  @override
  String get watchHistoryClearConfirmButton => '清除';

  @override
  String get watchHistoryClearFailed => '无法清除你的观看记录。请重试。';

  @override
  String get desktopRailActivity => '动态';

  @override
  String get desktopRailLibrary => '作品库';

  @override
  String get desktopRailCreate => '创建';

  @override
  String get desktopToggleAutoAdvance => '自动连播';

  @override
  String get desktopToggleReactions => '反应';

  @override
  String get desktopAboutMadeWith => '合作者';

  @override
  String get desktopProvenanceVerified => '已验证';

  @override
  String get desktopProvenanceRecordedInDivine => '用 Divine 相机拍摄，并在设备上签名。';

  @override
  String get desktopProvenanceHowWeVerify => '我们如何验证';

  @override
  String get desktopMenuComment => '评论';

  @override
  String get desktopCopyLink => '复制链接';

  @override
  String get desktopShareTitle => '分享循环';

  @override
  String get desktopShareSendTo => '发送给';

  @override
  String get desktopShareSaveToLibrary => '保存到媒体库';

  @override
  String get desktopShareEscToClose => '按 Esc 关闭';

  @override
  String get desktopCreatorLatestLoops => '最新循环';

  @override
  String get desktopCreatorOpenProfile => '打开主页';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name 已关注';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first 和 $second 已关注';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first、$second 和另外 $count 人已关注';
  }

  @override
  String get profileConfirmedBadgeTitle => '已确认主页';

  @override
  String get profileConfirmedBadgeSemanticHint => '查看此主页的确认方式';

  @override
  String get profileConfirmedSheetSubtitle => '此主页已确认对以下账号的控制权。';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation 仅确认对已关联账号的控制权，而非法律身份。';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '打开 $identity 的 $platform 主页';
  }

  @override
  String get profileLinkedAccountsHeading => '已关联账号';
}
