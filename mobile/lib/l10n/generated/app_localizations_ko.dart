// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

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
  String get homeNewCreator => '신규 크리에이터';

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
    return '이 메시지를 열려면 $account 계정으로 전환할까요?';
  }

  @override
  String get notificationSettingsDirectMessages => '다이렉트 메시지';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      '보낸 사람의 이름과 메시지 내용을 숨기고 알림을 표시합니다.';

  @override
  String get dmNotificationMessageUnavailable => '이 메시지를 볼 수 없습니다.';

  @override
  String get devOptionsClipRecovery => '클립 복구';

  @override
  String get devOptionsClipRecoveryDescription =>
      '다른 계정에 저장된 녹화본과 어떤 항목도 참조하지 않는 동영상 파일을 찾습니다.';

  @override
  String get devOptionsClipRecoveryScan => '검사';

  @override
  String get devOptionsClipRecoveryFailure => '클립 복구에 실패했습니다';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return '현재 표시: 클립 $clips개, 초안 $drafts개';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => '다른 계정에 숨겨짐';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return '클립 $clips개, 초안 $drafts개';
  }

  @override
  String get devOptionsClipRecoveryClaim => '이 계정으로 옮기기';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return '참조되지 않은 파일: $count개 ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => '라이브러리에 복원';

  @override
  String get devOptionsClipRecoveryEmpty => '복구할 항목이 없습니다';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return '클립 $count개를 복구했습니다';
  }

  @override
  String get devOptionsClipRecoveryCopied => '복구 보고서를 복사했습니다';

  @override
  String get devOptionsStorageFootprint => '저장 공간 사용량';

  @override
  String get devOptionsStorageFootprintDescription =>
      '앱이 기록하는 모든 디렉터리입니다. 캐시를 지워도 일부만 확보됩니다.';

  @override
  String get devOptionsStorageFootprintMeasure => '측정';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return '합계: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => '저장 공간 보고서를 복사했습니다';

  @override
  String get devOptionsStorageFootprintFailure => '저장 공간을 측정할 수 없습니다';

  @override
  String get feedTuningMoreLabel => '이런 영상 더 보기';

  @override
  String get feedTuningLessLabel => '이런 영상 덜 보기';

  @override
  String get feedTuningUndo => '되돌리기';

  @override
  String get dmMessageBubbleVideoReplyHint => '참조된 동영상 열기';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsSecureAccount => '계정 보호하기';

  @override
  String get settingsSessionExpired => '세션이 만료됐어요';

  @override
  String get settingsSessionExpiredSubtitle => '다시 로그인해서 전체 접근 권한을 복구해보세요';

  @override
  String get settingsAccountRestoreFailed => '계정 복원 실패';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      '이 기기에서 그 계정의 잠금을 해제하지 못했어요. 다시 로그인하면 지금 사용 중인 계정에서 로그아웃돼요.';

  @override
  String get settingsCreatorAnalytics => '크리에이터 분석';

  @override
  String get settingsSupportCenter => '고객센터';

  @override
  String get settingsNotifications => '알림';

  @override
  String get settingsBlueskyPublishing => 'Bluesky 게시';

  @override
  String get settingsBlueskyPublishingSubtitle => 'Bluesky로의 크로스 포스팅을 관리해요';

  @override
  String get settingsNostrSettings => 'Nostr 설정';

  @override
  String get settingsIntegratedApps => '연동된 앱';

  @override
  String get settingsIntegratedAppsSubtitle => 'Divine 안에서 돌아가는 승인된 서드파티 앱';

  @override
  String get settingsExperimentalFeatures => '실험적 기능';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      '종종 딱굱1거리는 조정들—궁금하면 한번 써보세요.';

  @override
  String get settingsLegal => '법적 고지';

  @override
  String get settingsIntegrationPermissions => '연동 권한';

  @override
  String get settingsIntegrationPermissionsSubtitle => '저장된 연동 승인을 검토하고 취소해보세요';

  @override
  String settingsVersion(String version) {
    return '버전 $version';
  }

  @override
  String get settingsVersionEmpty => '버전';

  @override
  String get settingsDeveloperModeAlreadyEnabled => '개발자 모드가 이미 켜져 있어요';

  @override
  String get settingsDeveloperModeEnabled => '개발자 모드가 켜졌어요!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return '개발자 모드를 켜려면 $count번 더 탭해주세요';
  }

  @override
  String get settingsShareDivine => '친구들과 Divine을 공유해요';

  @override
  String get settingsSwitchAccount => '계정 전환';

  @override
  String get settingsAddAnotherAccount => '다른 계정 추가';

  @override
  String get settingsAccountSwitchFailed => '계정을 전환할 수 없었어요. 다시 시도해 주세요.';

  @override
  String get settingsUnsavedDraftsTitle => '저장되지 않은 초안';

  @override
  String get settingsUploadInProgressTitle => '업로드 중';

  @override
  String settingsUploadInProgressMessage(int count) {
    return '아직 동영상 $count개를 업로드 중이에요. 계정을 바꾸면 업로드가 중단되고, 동영상은 이 계정에 초안으로 남아요.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    return '저장되지 않은 초안이 $count개 있어요. 계정을 바꿔도 초안은 유지되지만, 먼저 게시하거나 검토하는 게 좋아요.';
  }

  @override
  String get settingsCancel => '취소';

  @override
  String get settingsSwitchAnyway => '그래도 전환';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      '그 계정의 세션이 만료됐어요. 다시 로그인하려면 지금 쓰고 있는 계정에서 로그아웃해야 해요.';

  @override
  String get settingsAppVersionLabel => '앱 버전';

  @override
  String get settingsAppLanguage => '앱 언어';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (기기 기본값)';
  }

  @override
  String get settingsAppLanguageTitle => '앱 언어';

  @override
  String get settingsAppLanguageDescription => '앱 인터페이스에서 사용할 언어를 고르세요';

  @override
  String get settingsAppLanguageUseDeviceLanguage => '기기 언어 사용';

  @override
  String get settingsGeneralTitle => '일반 설정';

  @override
  String get settingsContentSafetyTitle => '콘텐츠 및 안전';

  @override
  String get settingsPrivacySubtitle => '공유할 사용 데이터를 선택해요';

  @override
  String get privacySettingsAnalyticsSection => '분석';

  @override
  String get privacySettingsShareUsage => '사용 데이터 공유';

  @override
  String get privacySettingsShareUsageSubtitle =>
      '사람들이 실제로 무엇을 쓰는지 파악하는 데 도움이 돼요. 끄면 이 기기에서 전송을 기다리던 데이터는 삭제돼요. 충돌 보고서는 버그를 고칠 수 있도록 계속 전송돼요.';

  @override
  String get privacySettingsSaveFailed => '저장하지 못했어요. 사용 데이터는 당분간 꺼진 상태예요.';

  @override
  String get privacySettingsMessagesSection => '메시지';

  @override
  String get privacySettingsTypingIndicators => '입력 중 표시';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      '누군가 나에게 메시지를 입력 중일 때 확인할 수 있어요. 업데이트로 Divine이 공유할 수 있게 되면, 내가 입력 중일 때도 상대에게 보여요.';

  @override
  String get privacySettingsTypingSaveFailed => '저장하지 못했어요. 입력 중 표시는 그대로예요.';

  @override
  String get generalSettingsSectionIntegrations => '연동';

  @override
  String get generalSettingsSectionViewing => '시청';

  @override
  String get generalSettingsSectionCreating => '만들기';

  @override
  String get generalSettingsSectionApp => '앱';

  @override
  String get appearanceSettingsTitle => '화면 모드';

  @override
  String get appearanceSettingsSubtitle => '이 기기에서 Divine이 보이는 방식을 선택하세요';

  @override
  String get appearanceSettingsSystem => '시스템 기본값';

  @override
  String get appearanceSettingsLight => '라이트';

  @override
  String get appearanceSettingsDark => '다크';

  @override
  String get appearanceSettingsTextSize => '텍스트 크기';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle => '기기에 설정된 텍스트 크기를 따라요';

  @override
  String get appearanceSettingsTextSizeSmall => '작게';

  @override
  String get appearanceSettingsTextSizeMedium => '보통';

  @override
  String get appearanceSettingsTextSizeLarge => '크게';

  @override
  String get appearanceSettingsTextSizeExtraLarge => '아주 크게';

  @override
  String get generalSettingsClosedCaptions => '자막';

  @override
  String get generalSettingsClosedCaptionsSubtitle => '영상에 자막이 있을 때 보여줘요';

  @override
  String get generalSettingsVideoShapeSquareOnly => '정사각형 영상만';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      '피드를 클래식한 정사각형으로 유지해요';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '루프',
    );
    return '전체 $compactCount $_temp0';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '전체 $compactCount회';
  }

  @override
  String get generalSettingsShowTotalLoops => '전체 루프 수 표시';

  @override
  String get generalSettingsShowTotalLoopsSubtitle => '크리에이터의 모든 동영상에 걸친 루프 수';

  @override
  String get generalSettingsShowVideoLoops => '동영상 루프 수 표시';

  @override
  String get generalSettingsShowVideoLoopsSubtitle => '지금 보는 동영상이 반복 재생된 횟수';

  @override
  String get generalSettingsShowPublishedDate => '게시 날짜 표시';

  @override
  String get generalSettingsShowPublishedDateSubtitle => '지금 보는 동영상이 게시된 날짜';

  @override
  String get contentPreferencesTitle => '콘텐츠 환경설정';

  @override
  String get contentPreferencesContentFilters => '콘텐츠 필터';

  @override
  String get contentPreferencesContentFiltersSubtitle => '콘텐츠 경고 필터를 관리해요';

  @override
  String get contentPreferencesContentLanguage => '콘텐츠 언어';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (기기 기본값)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      '시청자가 콘텐츠를 필터링할 수 있도록 영상에 언어를 태그해주세요.';

  @override
  String get contentPreferencesUseDeviceLanguage => '기기 언어 사용 (기본값)';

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
  String get contentPreferencesAudioSharing => '내 오디오 재사용 허용';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      '켜면 다른 사람들이 내 영상의 오디오를 쓸 수 있어요';

  @override
  String get contentPreferencesMusicMode => '음악 모드';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      '악기 소리를 뭉개는 노이즈 제거를 꺼요. 음악에는 좋고, 목소리에는 조금 거칠어요.';

  @override
  String get contentPreferencesAccountLabels => '계정 라벨';

  @override
  String get contentPreferencesAccountLabelsEmpty => '내 콘텐츠에 스스로 라벨 달기';

  @override
  String get contentPreferencesAccountContentLabels => '계정 콘텐츠 라벨';

  @override
  String get contentPreferencesClearAll => '모두 지우기';

  @override
  String get contentPreferencesSelectAllThatApply => '내 계정에 해당하는 항목을 모두 선택해주세요';

  @override
  String get contentPreferencesDoneNoLabels => '완료 (라벨 없음)';

  @override
  String contentPreferencesDoneCount(int count) {
    return '완료 ($count개 선택)';
  }

  @override
  String get contentFiltersAdultContent => '성인 콘텐츠';

  @override
  String get contentFiltersViolenceGore => '폭력 및 잔혹 묘사';

  @override
  String get contentFiltersSubstances => '약물';

  @override
  String get contentFiltersOther => '기타';

  @override
  String get contentFiltersShow => '보이기';

  @override
  String get contentFiltersWarn => '경고';

  @override
  String get contentFiltersFilterOut => '걸러내기';

  @override
  String get contentFiltersShowDescription => '평소처럼 재생돼요';

  @override
  String get contentFiltersWarnDescription => '먼저 물어봐요';

  @override
  String get contentFiltersFilterOutDescription => '전혀 보이지 않아요';

  @override
  String get contentFiltersAgeGateTitle => '만 18세 이상임을 확인해 주세요';

  @override
  String get contentFiltersAgeGateBody => '자물쇠가 표시된 필터를 사용할 수 있어요.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '$settingsPage 열기';
  }

  @override
  String get profileBlockedAccountNotAvailable => '이 계정은 이용할 수 없어요';

  @override
  String get profileInvalidId => '잘못된 프로필 ID';

  @override
  String profileShareSubject(String displayName) {
    return 'Divine의 $displayName';
  }

  @override
  String get profileShareFailed => '프로필을 공유하지 못했어요. 다시 시도해보세요.';

  @override
  String get profileShowLessForYou => '추천에서 이 계정의 영상 줄이기';

  @override
  String get profileRestoreForYou => '추천에서 이 계정의 영상 빈도 복원하기';

  @override
  String get profileCopyPublicKey => '공개 키 복사 (npub)';

  @override
  String get profileGetEmbedCode => '임베드 코드 가져오기';

  @override
  String get profilePublicKeyCopied => '공개 키를 클립보드에 복사했어요';

  @override
  String get profileEmbedCodeCopied => '임베드 코드를 클립보드에 복사했어요';

  @override
  String get profileMoreTooltip => '더보기';

  @override
  String get profileMoreSemanticLabel => '더 많은 옵션';

  @override
  String get profileAvatarLightboxBarrierLabel => '아바타 닫기';

  @override
  String get profileAvatarLightboxCloseSemanticLabel => '아바타 미리보기 닫기';

  @override
  String get profileFollowingLabel => '팔로잉';

  @override
  String get profileFollowLabel => '팔로우';

  @override
  String get profileBlockedLabel => '차단됨';

  @override
  String get profileFollowersLabel => '팔로워';

  @override
  String get profileFollowingStatLabel => '팔로잉';

  @override
  String get profileVideosLabel => '영상';

  @override
  String get profileCollabsLabel => '콜라보';

  @override
  String get profileLikedLabel => '좋아요함';

  @override
  String get profileRepostsLabel => '리포스트';

  @override
  String get profileListsLabel => '리스트';

  @override
  String get profileCommentsLabel => '댓글';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '보내야 할 콜라보 초대가 $count건 남아 있어요',
      one: '보내야 할 콜라보 초대가 1건 남아 있어요',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      '초대를 대기열에 넣어뒀어요. 여기서 다시 시도해보세요.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return '\"$title\"에 대한 초대예요. 여기서 다시 시도해보세요.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => '다시 시도';

  @override
  String get profileCollaboratorInviteRetryingAction => '다시 시도 중';

  @override
  String get profileSaveFailedTitle => '프로필 변경 사항이 전송되지 않았어요';

  @override
  String get profileSaveFailedDetail => '변경 사항은 보관해 뒀어요. 지금 보내려면 다시 시도해 주세요.';

  @override
  String get profileSaveRetryAction => '다시 시도';

  @override
  String get profileSaveRetryingAction => '다시 시도 중';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays에서 응답이 없어서 프로필에 더 최근 변경 사항이 있는지 확인할 수 없어요. 다시 시도하거나 응답하지 않은 릴레이를 제거해 주세요.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine 릴레이에서 응답이 없어서 프로필에 더 최근 변경 사항이 있는지 확인할 수 없어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      '지금은 콜라보 초대를 다시 보낼 수 없어요.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '보내야 할 콜라보 초대가 $count건 남아 있어요.',
      one: '보내야 할 콜라보 초대가 1건 남아 있어요.',
      zero: '콜라보 초대를 보냈어요.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '콜라보 상대 $count명이 초대를 받을 수 없어요.',
      one: '콜라보 상대 1명이 초대를 받을 수 없어요.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '사용자 $count명';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '$displayName님을 차단할까요?';
  }

  @override
  String get profileBlockExplanation => '사용자를 차단하면:';

  @override
  String get profileBlockBulletHidePosts => '이 사람의 게시물이 내 피드에 나타나지 않아요.';

  @override
  String get profileBlockBulletCantView =>
      '이 사람은 내 프로필을 보거나 팔로우하거나 게시물을 볼 수 없어요.';

  @override
  String get profileBlockBulletNoNotify => '차단은 상대에게 알림으로 전달되지 않아요.';

  @override
  String get profileBlockBulletYouCanView => '당신은 여전히 상대의 프로필을 볼 수 있어요.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '$displayName님 차단';
  }

  @override
  String get profileCancelButton => '취소';

  @override
  String get profileLearnMore => '자세히 알아보기';

  @override
  String profileUnblockTitle(String displayName) {
    return '$displayName님을 차단 해제할까요?';
  }

  @override
  String get profileUnblockExplanation => '이 사용자를 차단 해제하면:';

  @override
  String get profileUnblockBulletShowPosts => '이 사람의 게시물이 다시 내 피드에 나타나요.';

  @override
  String get profileUnblockBulletCanView =>
      '이 사람이 내 프로필을 보거나 팔로우하거나 게시물을 볼 수 있게 돼요.';

  @override
  String get profileUnblockBulletNoNotify => '차단 해제는 상대에게 알림으로 전달되지 않아요.';

  @override
  String get profileLearnMoreAt => '자세히 보기: ';

  @override
  String get profileUnblockButton => '차단 해제';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayName님 언팔로우';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '$displayName님 차단';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '$displayName님 차단 해제';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayName 신고';
  }

  @override
  String get profileCardAwardBadge => '배지 주기';

  @override
  String get profileCardUnwatched => '아직 보지 않은 동영상';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayName에게 배지 주기';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayName을(를) 목록에 추가';
  }

  @override
  String get profileNoCollabsTitle => '아직 콜라보 없음';

  @override
  String get profileCollabsOwnEmpty => '콜라보한 영상이 여기에 나타나요';

  @override
  String get profileCollabsOtherEmpty => '이 사람이 콜라보한 영상이 여기에 나타나요';

  @override
  String get profileErrorLoadingCollabs => '콜라보 영상을 불러오지 못했어요';

  @override
  String get profileNoSavedVideosTitle => '아직 저장한 게 없어요';

  @override
  String get profileSavedOwnEmpty => '공유 시트에서 영상을 북마크하면 여기에 표시돼요.';

  @override
  String get profileErrorLoadingSaved => '저장한 영상을 불러오지 못했어요';

  @override
  String get profileSavedPrivateItemsLocked =>
      '비공개 북마크를 열 수 없어서 일부가 빠져 있을 수 있어요. 아래로 당겨서 다시 시도해 주세요.';

  @override
  String get profileNoCommentsOwnTitle => '아직 댓글 없음';

  @override
  String get profileNoCommentsOtherTitle => '댓글 없음';

  @override
  String get profileCommentsOwnEmpty => '내가 쓴 댓글과 답글이 여기에 나타나요';

  @override
  String get profileCommentsOtherEmpty => '이 사람의 댓글과 답글이 여기에 나타나요';

  @override
  String get profileErrorLoadingComments => '댓글을 불러오지 못했어요';

  @override
  String get profileVideoRepliesSection => '영상 답글';

  @override
  String get profileCommentsSection => '댓글';

  @override
  String get profileEditLabel => '편집';

  @override
  String get profileLibraryLabel => '라이브러리';

  @override
  String get profileNoLikedVideosTitle => '아직 좋아요한 영상 없음';

  @override
  String get profileLikedOwnEmpty => '좋아요한 영상이 여기에 나타나요';

  @override
  String get profileLikedOtherEmpty => '이 사람이 좋아요한 영상이 여기에 나타나요';

  @override
  String get profileErrorLoadingLiked => '좋아요한 영상을 불러오지 못했어요';

  @override
  String get profileNoRepostsTitle => '아직 리포스트 없음';

  @override
  String get profileRepostsOwnEmpty => '리포스트한 영상이 여기에 나타나요';

  @override
  String get profileRepostsOtherEmpty => '이 사람이 리포스트한 영상이 여기에 나타나요';

  @override
  String get profileErrorLoadingReposts => '리포스트 영상을 불러오지 못했어요';

  @override
  String get profileNoVideosTitle => '아직 영상 없음';

  @override
  String get profileVideoSearchLabel => '영상 검색';

  @override
  String get profileVideoSearchOwnTitle => '내 영상 검색';

  @override
  String profileVideoSearchTitle(String name) {
    return '$name님의 영상 검색';
  }

  @override
  String get profileVideoSearchSubtitle => '제목, 설명, 해시태그로 원하는 영상을 찾아보세요.';

  @override
  String get profileNoVideosOwnSubtitle => '첫 영상을 공유하고 여기에서 확인해보세요';

  @override
  String get profileNoVideosOtherSubtitle => '이 사용자는 아직 영상을 공유하지 않았어요';

  @override
  String profileVideoThumbnailLabel(int number) {
    return '영상 썸네일 $number';
  }

  @override
  String get profileVideoPinnedValue => '고정됨';

  @override
  String get profilePinSuccess => '프로필 맨 위에 고정했어요.';

  @override
  String get profileUnpinSuccess => '고정을 해제했어요. 원래 자리로 돌아갔어요.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '영상은 최대 $count개까지 고정할 수 있어요. 하나를 해제해서 자리를 만드세요.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      '네트워크에 연결할 수 없어요. 연결 상태를 확인하고 다시 시도해보세요.';

  @override
  String get profilePinFailed => '영상을 고정하지 못했어요. 다시 시도해 주세요.';

  @override
  String get profileUnpinFailed => '영상 고정을 해제하지 못했어요. 다시 시도해 주세요.';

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
  String get profileShowMore => '더보기';

  @override
  String get profileShowLess => '접기';

  @override
  String get dmMessageDisplayLimitReached => '이 메시지의 나머지 부분은 표시되지 않습니다.';

  @override
  String get profileCompleteYourProfile => '프로필 완성하기';

  @override
  String get profileCompleteSubtitle => '이름, 소개, 사진을 추가해서 시작해보세요';

  @override
  String get profilePleaseTryAgain => '다시 시도해보세요';

  @override
  String get profileSecureYourAccount => '계정 보호하기';

  @override
  String get profileSecureSubtitle => '이메일과 비밀번호를 추가해서 어느 기기에서든 계정을 복구해보세요';

  @override
  String get profileRetryButton => '다시 시도';

  @override
  String get profileSessionExpired => '세션이 만료됐어요';

  @override
  String get profileSignInToRestore => '다시 로그인해서 전체 접근 권한을 복구해보세요';

  @override
  String get profileSignInButton => '로그인';

  @override
  String get profileMaybeLaterLabel => '나중에';

  @override
  String get profileSecurePrimaryButton => '이메일과 비밀번호 추가';

  @override
  String get profileCompletePrimaryButton => '프로필 업데이트';

  @override
  String get profileLoopsLabel => '루프';

  @override
  String get profileLikesLabel => '좋아요';

  @override
  String get profileMyLibraryLabel => '내 라이브러리';

  @override
  String get profileMessageLabel => '메시지';

  @override
  String get profileShareLabel => '프로필 공유';

  @override
  String get profileDeletedAccountName => '삭제된 계정';

  @override
  String get inboxActionReportVanishedAccount => '이 계정 신고';

  @override
  String get inboxActionBlockVanishedAccount => '이 계정 차단';

  @override
  String get inboxActionUnblockVanishedAccount => '이 계정 차단 해제';

  @override
  String get inboxBlockedVanishedAccount => '이 계정을 차단했어요';

  @override
  String get inboxUnblockedVanishedAccount => '이 계정의 차단을 해제했어요';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      '이 대화가 받은 편지함에서 삭제돼요. 상대방이 다시 메시지를 보내면 새 대화가 시작돼요.';

  @override
  String get inboxConversationDeletedAccountSubtitle => '이 계정은 삭제되었습니다';

  @override
  String get profileUserFallback => '사용자';

  @override
  String get profileLinkCopied => '프로필 링크를 복사했어요';

  @override
  String get profileSetupEditProfileTitle => '프로필 편집';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'NIP-05 주소를 추가하기 전에 프로필을 설정하세요.';

  @override
  String get nostrSettingsNip05CreateProfileAction => '프로필 만들기';

  @override
  String get profileSetupBackLabel => '뒤로';

  @override
  String get profileSetupAboutNostr => 'Nostr란?';

  @override
  String get profileSetupProfilePublished => '프로필을 게시했어요!';

  @override
  String get profileSetupUnsavedChangesTitle => '변경사항을 저장할까요?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      '나가기 전에 수정한 내용을 저장하거나, 버리고 계속 진행하세요.';

  @override
  String get profileSetupUnsavedChangesSaveButton => '변경사항 저장';

  @override
  String get profileSetupUnsavedChangesDiscardButton => '변경사항 버리기';

  @override
  String get profileSetupUnsavedChangesKeepButton => '계속 편집';

  @override
  String get profileSetupCreateNewProfile => '새 프로필을 만들까요?';

  @override
  String get profileSetupNoExistingProfile =>
      '릴레이에서 기존 프로필을 찾지 못했어요. 지금 게시하면 새 프로필이 만들어져요. 계속할까요?';

  @override
  String get profileSetupPublishButton => '게시';

  @override
  String get profileSetupUsernameTaken => '이 사용자명은 방금 선점됐어요. 다른 이름을 고르세요.';

  @override
  String get profileSetupClaimFailed => '사용자명을 가져오지 못했어요. 다시 시도해보세요.';

  @override
  String get profileSetupPublishFailed => '프로필을 게시하지 못했어요. 다시 시도해보세요.';

  @override
  String get profileSetupNoRelaysConnected =>
      '네트워크에 연결할 수 없어요. 연결 상태를 확인하고 다시 시도해보세요.';

  @override
  String get profileSetupDisplayNameLabel => '표시 이름';

  @override
  String get profileSetupDisplayNameRequired => '표시 이름을 입력해주세요';

  @override
  String get profileSetupBioLabel => '소개 (선택)';

  @override
  String get profileSetupWebsiteLabel => '웹사이트 (선택)';

  @override
  String get profileSetupPublicKeyLabel => '공개 키 (npub)';

  @override
  String get profileSetupUsernameLabel => '사용자명 (선택)';

  @override
  String get profileSetupUsernameHelper =>
      '영문(a-z), 숫자, 하이픈만 쓸 수 있어요. 사용자명이 내 웹 주소(yourname.divine.video)가 되거든요. 공백과 기호는 \"표시 이름\"에 쓰면 돼요.';

  @override
  String get profileSetupSaveButton => '저장';

  @override
  String get profileSetupSavingButton => '저장 중...';

  @override
  String get profileSetupImageUrlTitle => '이미지 URL 추가';

  @override
  String get profileSetupImageSelectionFailed =>
      '이미지 선택에 실패했어요. 아래에 이미지 URL을 붙여넣어보세요.';

  @override
  String get profileSetupImagesTypeGroup => '이미지';

  @override
  String get cameraPickErrorPermissionDenied =>
      '카메라 접근이 꺼져 있어요. 설정에서 켜면 사진을 찍을 수 있어요.';

  @override
  String get cameraPickErrorPermissionRestricted => '이 기기에서는 카메라 접근이 허용되지 않아요.';

  @override
  String get cameraPickErrorBusy => '선택기가 이미 열려 있어요. 닫고 다시 시도해보세요.';

  @override
  String get cameraPickErrorGeneric => '카메라를 열지 못했어요. 다시 시도해보세요.';

  @override
  String get profileSetupGotItButton => '알겠어요';

  @override
  String get profileSetupUploadFailedGeneric =>
      '이미지를 올리지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get profileSetupUploadNetworkError =>
      '네트워크 오류: 인터넷 연결을 확인하고 다시 시도해주세요.';

  @override
  String get profileSetupUploadAuthError => '인증 오류: 로그아웃 후 다시 로그인해보세요.';

  @override
  String get profileSetupUploadFileTooLarge =>
      '파일이 너무 커요: 더 작은 이미지를 고르세요 (최대 10MB).';

  @override
  String get profileSetupUploadServerError =>
      '이미지를 올리지 못했어요. 서버가 일시적으로 사용할 수 없어요. 잠시 후 다시 시도해주세요.';

  @override
  String get profileSetupBannerClearButton => '배너 지우기';

  @override
  String get profileSetupBannerChangeColor => '배너 색상';

  @override
  String get profileSetupChangeBannerTitle => '배너 변경';

  @override
  String get profileSetupBannerColorPickerTitle => '배너 색상 변경';

  @override
  String get profileSetupBannerColorCustom => '사용자 지정';

  @override
  String get profileSetupBannerColorNone => '색상 없음';

  @override
  String get profileSetupBannerColorLime => '라임';

  @override
  String get profileSetupBannerColorYellow => '노랑';

  @override
  String get profileSetupBannerColorViolet => '바이올렛';

  @override
  String get profileSetupBannerColorPink => '핑크';

  @override
  String get profileSetupBannerColorOrange => '오렌지';

  @override
  String get profileSetupBannerColorPurple => '퍼플';

  @override
  String get profileSetupAvatarClearButton => '사진 삭제';

  @override
  String get profileSetupImageTakePhoto => '사진 촬영';

  @override
  String get profileSetupImageUploadFromCameraRoll => '카메라 롤에서 업로드';

  @override
  String get profileSetupImagePasteLink => '이미지 링크 붙여넣기';

  @override
  String get profileSetupEditAvatarLabel => '프로필 사진 편집';

  @override
  String get profileSetupEditBannerLabel => '배너 편집';

  @override
  String get profileSetupUsernameChecking => '사용 가능 여부 확인 중...';

  @override
  String get profileSetupUsernameAvailable => '사용 가능한 이름이에요!';

  @override
  String get profileSetupUsernameTakenIndicator => '이미 사용 중인 이름이에요';

  @override
  String get profileSetupUsernameReserved => '예약된 이름이에요';

  @override
  String get profileSetupContactSupport => '고객센터 문의';

  @override
  String get profileSetupCheckAgain => '다시 확인';

  @override
  String get profileSetupUsernameBurned => '이 사용자명은 더 이상 사용할 수 없어요';

  @override
  String get profileSetupUsernameInvalidFormat => '영문(a-z), 숫자, 하이픈만 쓸 수 있어요';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      '사용자 이름은 하이픈으로 시작하거나 끝날 수 없어요';

  @override
  String get profileSetupUsernameInvalidLength => '사용자명은 3~63자 사이여야 해요';

  @override
  String get profileSetupUsernameNetworkError =>
      '사용 가능 여부를 확인하지 못했어요. 다시 시도해보세요.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric => '잘못된 사용자명 형식';

  @override
  String get profileSetupUsernameCheckFailed => '사용 가능 여부 확인에 실패했어요';

  @override
  String get profileSetupUsernameReservedTitle => '예약된 이름';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return '$username은(는) 예약된 이름이에요. 왜 당신의 것이어야 하는지 알려주세요.';
  }

  @override
  String get profileSetupUsernameReservedHint => '예: 내 브랜드명, 활동명 등';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      '이미 고객센터에 문의하셨나요? \"다시 확인\"을 눌러 해제되었는지 확인해보세요.';

  @override
  String get profileSetupSupportRequestSent => '요청을 보냈어요! 곷 답변드릴게요.';

  @override
  String get profileSetupCouldntOpenEmail =>
      '이메일을 열지 못했어요. names@divine.video로 보내주세요';

  @override
  String get profileSetupSendRequest => '요청 보내기';

  @override
  String get profileSetupUseOwnNip05 => '내 NIP-05 주소 쓰기';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'you@yourdomain.com처럼 내 Nostr 계정을 가리키는 이름이에요. 내 도메인이 없다면 건너뛰어도 돼요. divine.video 사용자명이 이미 그 역할을 하고 있어요.';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 주소';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      '잘못된 NIP-05 형식이에요 (예: name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'divine.video는 위의 사용자명 필드를 사용해주세요';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 주소';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'divine.video 사용자 이름을 쓰거나, 직접 관리하는 도메인의 NIP-05 주소로 핸들을 연결하세요.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05 저장';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05를 저장했어요';

  @override
  String get nostrSettingsNip05SaveFailed => 'NIP-05를 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get profileSetupNip05ConfirmTitle => '직접 만든 NIP-05를 사용할까요?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05는 you@yourdomain.com 같은 이름을 당신의 Nostr 신원과 연결합니다. 도메인을 관리하고 올바른 경로에 인증 파일을 올려야 해요. 설정이 잘못되면 사람들이 당신을 찾을 수 없고 인증된 핸들도 사라집니다. 이미 설정을 마친 경우에만 계속하세요.';

  @override
  String get profileSetupNip05ConfirmContinue => '계속';

  @override
  String get profileSetupNip05ConfirmCancel => '취소';

  @override
  String get profileSetupProfilePicturePreview => '프로필 사진 미리보기';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine은 Nostr를 기반으로 만들어졌어요,';

  @override
  String get nostrInfoIntroDescription =>
      ' 하나의 회사나 플랫폼에 의존하지 않고 온라인으로 소통할 수 있게 해주는 검열 저항 개방형 프로토콜이에요. ';

  @override
  String get nostrInfoIntroIdentity => 'Divine에 가입하면 새 Nostr 아이덴티티를 받게 돼요.';

  @override
  String get nostrInfoOwnership =>
      'Nostr를 쓰면 내 콘텐츠, 아이덴티티, 소셜 그래프를 소유하고 여러 앱에서 쓸 수 있어요. 더 많은 선택, 적은 종속, 더 건강하고 탄력적인 소셜 인터넷을 만들 수 있죠.';

  @override
  String get nostrInfoLingo => 'Nostr 용어:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' 당신의 공개 Nostr 주소예요. 안전하게 공유할 수 있고, 다른 사람들이 Nostr 앱에서 당신을 찾거나 팔로우하거나 메시지를 보낼 수 있어요.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' 당신의 개인 키이자 소유권 증명이에요. Nostr 아이덴티티를 완전히 통제할 수 있으니까, ';

  @override
  String get nostrInfoNsecWarning => '절대 비밀로 간직하세요!';

  @override
  String get nostrInfoUsernameLabel => 'Nostr 사용자명(NIP-05 주소):';

  @override
  String get nostrInfoUsernameDescription =>
      ' npub에 연결되는 사람이 읽을 수 있는 이름(예: @name.divine.video)이에요. 이메일 주소처럼 Nostr 아이덴티티를 알아보고 인증하기 쉬워져요.';

  @override
  String get nostrInfoLearnMoreAt => '자세히 보기: ';

  @override
  String get nostrInfoGotIt => '알겠어요!';

  @override
  String get videoGridRefreshLabel => '더 많은 영상을 찾는 중';

  @override
  String get videoGridOptionsTitle => '영상 옵션';

  @override
  String get videoGridEditVideo => '영상 편집';

  @override
  String get videoGridPinVideo => '영상 고정';

  @override
  String get videoGridUnpinVideo => '고정 해제';

  @override
  String get videoGridDeleteVideo => '영상 삭제';

  @override
  String get videoGridDeletingContent => '콘텐츠 삭제 중...';

  @override
  String get exploreTabFeatured => '추천';

  @override
  String get exploreTabClassics => '클래식';

  @override
  String get exploreTabLatest => '최신';

  @override
  String get exploreTabNew => '신규';

  @override
  String get exploreTabNewDiviners => '새 Diviners';

  @override
  String get exploreTabPopular => '인기';

  @override
  String get exploreTabCategories => '카테고리';

  @override
  String get exploreTabForYou => '추천';

  @override
  String get exploreTabLists => '리스트';

  @override
  String get exploreTabIntegratedApps => '연동된 앱';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return '$sponsor 협찬';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, 협찬';
  }

  @override
  String get featuredTabEmpty => '아직 아무것도 없어요. 곧 다시 확인해 주세요.';

  @override
  String get featuredTabLoadFailed => '이 컬렉션을 불러오지 못했어요.';

  @override
  String get featuredTabRetry => '다시 시도';

  @override
  String get exploreNoVideosAvailable => '이용 가능한 영상이 없어요';

  @override
  String get exploreErrorLoadingLists => '리스트를 불러오지 못했어요. 다시 시도해보세요.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '새 영상 $count개',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => '영상 재생';

  @override
  String get videoPlayerMute => '영상 음소거';

  @override
  String get videoPlayerUnmute => '영상 음소거 해제';

  @override
  String get videoPlayerTapHint => '탭하여 재생하거나 일시정지하세요. 이중 탭으로 좋아요.';

  @override
  String get videoSettingsMenuOpen => '재생 설정 열기';

  @override
  String get videoSettingsMenuClose => '재생 설정 닫기';

  @override
  String get videoSettingsCaptionsEnable => '자막 사용';

  @override
  String get videoSettingsCaptionsDisable => '자막 사용 안 함';

  @override
  String get videoSettingsAutoAdvanceOn => '자동 넘기기 켜짐';

  @override
  String get videoSettingsAutoAdvanceOff => '자동 넘기기 꺼짐';

  @override
  String get videoSettingsCaptionsOn => '자막 켜짐';

  @override
  String get videoSettingsCaptionsOff => '자막 꺼짐';

  @override
  String get videoSettingsReactionsOn => '반응 켜짐';

  @override
  String get videoSettingsReactionsOff => '반응 꺼짐';

  @override
  String get videoSettingsReactionsEnable => '반응 보기';

  @override
  String get videoSettingsReactionsDisable => '반응 숨기기';

  @override
  String get feedReactionDismiss => '이 반응 숨기기';

  @override
  String get feedReactionOpenComment => '댓글에서 열기';

  @override
  String get contentWarningLabel => '콘텐츠 경고';

  @override
  String get contentWarningNudity => '노출';

  @override
  String get contentWarningSexualContent => '성적 콘텐츠';

  @override
  String get contentWarningPornography => '음란물';

  @override
  String get contentWarningGraphicMedia => '자극적 매체';

  @override
  String get contentWarningViolence => '폭력';

  @override
  String get contentWarningSelfHarm => '자해';

  @override
  String get contentWarningDrugUse => '약물 사용';

  @override
  String get contentWarningAlcohol => '알코올';

  @override
  String get contentWarningTobacco => '담배';

  @override
  String get contentWarningGambling => '도박';

  @override
  String get contentWarningProfanity => '욕설';

  @override
  String get contentWarningFlashingLights => '번짝이는 불빛';

  @override
  String get contentWarningAiGenerated => 'AI 생성';

  @override
  String get contentWarningSpoiler => '스포일러';

  @override
  String get contentWarningSensitiveContent => '민감한 콘텐츠';

  @override
  String get contentWarningDescNudity => '노출 또는 부분 노출을 포함해요';

  @override
  String get contentWarningDescSexual => '성적 콘텐츠를 포함해요';

  @override
  String get contentWarningDescPorn => '노골적인 음란물을 포함해요';

  @override
  String get contentWarningDescGraphicMedia => '자극적이거나 불편한 이미지를 포함해요';

  @override
  String get contentWarningDescViolence => '폭력적인 콘텐츠를 포함해요';

  @override
  String get contentWarningDescSelfHarm => '자해 관련 내용을 포함해요';

  @override
  String get contentWarningDescDrugs => '약물 관련 콘텐츠를 포함해요';

  @override
  String get contentWarningDescAlcohol => '알코올 관련 콘텐츠를 포함해요';

  @override
  String get contentWarningDescTobacco => '담배 관련 콘텐츠를 포함해요';

  @override
  String get contentWarningDescGambling => '도박 관련 콘텐츠를 포함해요';

  @override
  String get contentWarningDescProfanity => '강한 언어를 포함해요';

  @override
  String get contentWarningDescFlashingLights => '번짝이는 불빛을 포함해요 (광과민 주의)';

  @override
  String get contentWarningDescAiGenerated => '이 콘텐츠는 AI로 생성됐어요';

  @override
  String get contentWarningDescSpoiler => '스포일러를 포함해요';

  @override
  String get contentWarningDescContentWarning => '크리에이터가 민감한 콘텐츠로 표시했어요';

  @override
  String get contentWarningDescDefault => '크리에이터가 이 콘텐츠를 표시했어요';

  @override
  String get contentWarningDetailsTitle => '콘텐츠 경고';

  @override
  String get contentWarningDetailsSubtitle => '크리에이터가 적용한 라벨:';

  @override
  String get contentWarningManageFilters => '콘텐츠 필터 관리';

  @override
  String get contentWarningViewAnyway => '그래도 보기';

  @override
  String get contentWarningReportContentTooltip => '콘텐츠 신고';

  @override
  String get contentWarningBlockUserTooltip => '사용자 차단';

  @override
  String get contentWarningBlockedTitle => '콘텐츠가 차단됐어요';

  @override
  String get contentWarningBlockedPolicy => '정책 위반으로 이 콘텐츠가 차단됐어요.';

  @override
  String get contentWarningNoticeTitle => '콘텐츠 안내';

  @override
  String get contentWarningPotentiallyHarmfulTitle => '유해할 수 있는 콘텐츠';

  @override
  String get contentWarningView => '보기';

  @override
  String get contentWarningReportAction => '신고';

  @override
  String get contentWarningHideAllLikeThis => '이런 종류의 콘텐츠 모두 숨기기';

  @override
  String get contentWarningNoFilterYet => '이 경고에 대한 저장된 필터가 아직 없어요.';

  @override
  String get contentWarningHiddenConfirmation => '앞으로 이런 게시물은 숨길게요.';

  @override
  String get communitySuggestTitle => '이 영상의 분류를 도와주세요';

  @override
  String get communitySuggestSubtitle =>
      '콘텐츠 경고가 빠져 있나요? 제안은 공개되고 서명이 붙으며, 되돌릴 수 없어요.';

  @override
  String get communitySuggestSubmit => '제안하기';

  @override
  String get communitySuggestSuccess => '고마워요. 제안을 보냈어요.';

  @override
  String get communitySuggestFailure => '제안을 보내지 못했어요. 다시 시도해주세요.';

  @override
  String get communitySuggestAlready => '이미 제안함';

  @override
  String get videoErrorNotFound => '영상을 찾을 수 없어요';

  @override
  String get videoErrorPlayback => '영상 재생 오류';

  @override
  String get videoErrorAgeRestricted => '연령 제한 콘텐츠';

  @override
  String get videoErrorUnavailable => '영상을 사용할 수 없어요';

  @override
  String get videoErrorUnavailableBody => '이 영상은 지금 사용할 수 없어요.';

  @override
  String get videoErrorRetry => '다시 시도';

  @override
  String get videoErrorContentRestricted => '콘텐츠 제한됨';

  @override
  String get videoErrorContentRestrictedBody => '이 영상은 콘텐츠 규칙 위반으로 삭제되었습니다.';

  @override
  String get videoErrorVerifyAgeBody => '이 영상을 보려면 나이를 인증해주세요.';

  @override
  String get videoErrorSkip => '건너뛰기';

  @override
  String get videoErrorVerifyAgeButton => '나이 인증';

  @override
  String get videoErrorVerifyAgeFailed => '나이를 확인할 수 없습니다. 다시 시도해보세요';

  @override
  String get videoErrorPlaybackStartFailed => '이 동영상을 시작할 수 없습니다. 다시 시도해보세요.';

  @override
  String get videoErrorAdultContentLocked => '이 동영상은 성인만 볼 수 있습니다.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      '확인 시간이 초과되었습니다. 연결을 확인하거나 잠시 후 다시 시도해보세요';

  @override
  String get videoErrorAdultContentHiddenTitle => '성인 콘텐츠가 꺼져 있어요';

  @override
  String get videoErrorAdultContentHiddenBody => '이 영상을 보려면 콘텐츠 필터에서 켜 주세요.';

  @override
  String get videoErrorAdultContentHiddenAction => '콘텐츠 필터 열기';

  @override
  String get videoDetailLoadError => '영상을 불러오지 못했어요';

  @override
  String get videoDetailLoadErrorBody => '오는 길에 뭔가 어긋났어요. 다시 시도해 보세요.';

  @override
  String get videoDetailNotFoundBody =>
      '삭제됐거나, 닿을 수 없는 곳에 있거나, 설정 때문에 숨겨진 걸 수도 있어요.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => '로컬 데이터가 손상됐어요';

  @override
  String get databaseCorruptionBody =>
      'Divine을 껐다가 다시 열어주세요. 자동으로 고쳐드릴게요. 초안과 클립은 최대한 살려볼게요. 나머지는 다시 불러와요.';

  @override
  String get databaseCorruptionCloseButton => 'Divine 닫기';

  @override
  String get videoDetailContextTitle => '공유된 영상';

  @override
  String get videoDetailCloseSemanticLabel => '동영상 플레이어 닫기';

  @override
  String get videoFollowButtonFollow => '팔로우';

  @override
  String get audioAttributionOriginalSound => '오리지널 사운드';

  @override
  String get audioAttributionUnavailableSound => '사운드를 사용할 수 없어요';

  @override
  String videoCollaboratorWithOne(String name) {
    return '@$name님과 함께';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return '@$name님 외 +$count명과 함께';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '콜라보레이터 $count명',
    );
    return '$_temp0. 탭해서 프로필을 보세요.';
  }

  @override
  String get videoCollaboratorPendingDecoration => '대기 중';

  @override
  String get videoCollaboratorPendingSemanticLabel => '대기 중인 공동 작업자';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending명 대기 중)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. 탭하면 프로필을 볼 수 있어요.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. 탭하면 이 해시태그가 달린 영상을 볼 수 있어요.';
  }

  @override
  String get listAttributionFallback => '리스트';

  @override
  String get shareVideoLabel => '영상 공유';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return '$recipientName님에게 보내지 못했어요';
  }

  @override
  String get shareFailedToSend => '영상을 보내지 못했어요';

  @override
  String get shareAddedToBookmarks => '북마크에 추가했어요';

  @override
  String get shareRemovedFromBookmarks => '북마크에서 뺐어요';

  @override
  String get shareFailedToAddBookmark => '북마크 추가에 실패했어요';

  @override
  String get shareFailedToRemoveBookmark => '북마크를 지우지 못했어요';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      '비공개 북마크를 열 수 없어서 아무것도 바뀌지 않았어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get shareActionFailed => '작업에 실패했어요';

  @override
  String get shareWithTitle => '공유 대상';

  @override
  String get shareFindPeople => '사람 찾기';

  @override
  String get shareFindPeopleMultiline => '사람\n찾기';

  @override
  String get shareDeliveryFailed => '아직 보내지 못했어요';

  @override
  String shareDeliveryHeld(String name) {
    return '$name님에게 연결되면 보낼게요';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => '보냄';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$name님 선택됨';
  }

  @override
  String shareRecipientSendTo(String name) {
    return '$name에게 보내기';
  }

  @override
  String get shareRecipientGestureHint => '탭하면 전송돼요. 길게 누르면 메시지를 추가할 수 있어요.';

  @override
  String get shareMessageHint => '메시지 추가 (선택)...';

  @override
  String get videoActionUnlike => '좋아요 취소';

  @override
  String get videoActionLike => '좋아요';

  @override
  String get videoActionAutoLabel => '자동';

  @override
  String get videoActionLikeLabel => '좋아요';

  @override
  String get videoActionRepostLabel => '리포스트';

  @override
  String get videoActionShareLabel => '공유';

  @override
  String get videoActionReportLabel => '신고';

  @override
  String get videoActionReport => '동영상 신고';

  @override
  String get videoActionSave => '동영상 저장';

  @override
  String get videoActionEdit => '동영상 편집';

  @override
  String get videoActionAboutLabel => '정보';

  @override
  String get videoActionEnableAutoAdvance => '자동 넘기기 활성화';

  @override
  String get videoActionDisableAutoAdvance => '자동 넘기기 비활성화';

  @override
  String get videoActionRemoveRepost => '리포스트 취소';

  @override
  String get videoActionRepost => '영상 리포스트';

  @override
  String get videoActionViewComments => '댓글 보기';

  @override
  String get videoActionMoreOptions => '더 많은 옵션';

  @override
  String get videoEngagementLikersTitle => '좋아요한 사용자';

  @override
  String get videoEngagementRepostersTitle => '리포스트한 사용자';

  @override
  String get videoEngagementLikersEmpty => '아직 좋아요가 없습니다';

  @override
  String get videoEngagementRepostersEmpty => '아직 리포스트가 없습니다';

  @override
  String get videoEngagementLoadFailed => '목록을 불러올 수 없습니다';

  @override
  String get videoEngagementListIncomplete => '모두 불러오지 못했습니다';

  @override
  String get videoOverlayOpenMetadataFromTitle => '영상 세부 정보 열기';

  @override
  String get videoOverlayOpenMetadataFromDescription => '영상 세부 정보 열기';

  @override
  String get videoOverlayCommentBarHint => '댓글 달기...';

  @override
  String get videoOverlayCommentBarSemanticLabel => '댓글 달기';

  @override
  String get videoOverlayCommentBarSendLabel => '댓글 보내기';

  @override
  String get videoOverlayCommentPostedSnackbar => '댓글을 남겼어요';

  @override
  String get videoOverlayCommentPostFailedSnackbar => '댓글을 남기지 못했어요';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '루프',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Divine 아님';

  @override
  String get metadataBadgeHumanMade => '사람 제작';

  @override
  String get metadataSoundsLabel => '사운드';

  @override
  String get metadataLinksLabel => '링크';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return '링크 스티커, $url 열기';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return '플레이리스트 스티커, $title 열기';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return '챌린지 스티커, $title 열기';
  }

  @override
  String get videoStickerMentionSemanticLabel => '멘션 스티커, 프로필 열기';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return '해시태그 스티커, #$hashtag 열기';
  }

  @override
  String get videoStickerSoundSemanticLabel => '사운드 스티커, 사운드 열기';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return '위치 스티커, 지도에서 $place 열기';
  }

  @override
  String get videoStickerCountdownSemanticLabel => '카운트다운 스티커, 알림 설정';

  @override
  String get videoStickerReplySemanticLabel => '답글 스티커, 이 동영상이 답하는 대상 열기';

  @override
  String get videoStickerCrewSemanticLabel => '크루 스티커, 이 동영상에 나오는 사람 보기';

  @override
  String get videoStickerCrewSheetTitle => '이 동영상에 나오는 사람';

  @override
  String get videoStickerCrewSheetEmpty => '표시할 사람이 없어요.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet => '알림을 설정했어요. 때가 되면 알려 드릴게요.';

  @override
  String get videoStickerCountdownReminderRemoved => '알림을 삭제했어요.';

  @override
  String get videoStickerCountdownOver => '이 카운트다운은 끝났어요.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      '알림을 받으려면 Divine 알림을 켜 주세요.';

  @override
  String get videoStickerCountdownReminderBody =>
      '시간이 됐어요! 저장한 카운트다운이 방금 끝났어요.';

  @override
  String get videoStickerRsvpButton => '참석할게요';

  @override
  String get videoStickerRsvpGoingButton => '참석 예정';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count명 참석 예정',
      one: '$count명 참석 예정',
      zero: '아직 참석자가 없어요',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count명 참석 예정';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return '참석할게요: $title';
  }

  @override
  String get videoStickerRsvpSignIn => '참석하려면 로그인하세요.';

  @override
  String get videoStickerRsvpUnavailable => '이 계정에서는 이벤트에 참석할 수 없어요.';

  @override
  String get videoStickerRsvpFailed => '전송되지 않았어요. 다시 시도해 주세요.';

  @override
  String get videoStickerRsvpJoined => '참석 완료! 시작할 때 알려 드릴게요.';

  @override
  String get videoStickerRsvpReminderBody => '지금 시작해요. 참석하겠다고 하셨어요.';

  @override
  String get videoStickerQuizRightAnswer => '정답';

  @override
  String get videoStickerQuizWrongAnswer => '오답';

  @override
  String get videoStickerPollSignInToVote => '로그인해야 투표할 수 있어요.';

  @override
  String get videoStickerPollNotReady => '아직 연결 중이에요. 잠시 후 다시 시도해 주세요.';

  @override
  String get videoStickerPollVoteFailed => '투표가 전송되지 않았어요. 다시 시도해 주세요.';

  @override
  String get videoStickerPollVotesArePublic =>
      '투표는 공개돼요. 누구나 내가 고른 답을 볼 수 있어요.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count표',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => '탭해서 답하기';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return '답하기: $question';
  }

  @override
  String get videoStickerAddYoursButton => '나도 참여';

  @override
  String get videoStickerAddYoursWatchSeries => '시리즈 보기';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return '시리즈 보기: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return '$total화 중 $episode화';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return '시리즈 $seriesName, $total화 중 $episode화';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return '$episode화';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return '$episode화';
  }

  @override
  String get seriesStripLabel => '에피소드';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return '$episode화, 시청함';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return '$episode화, 재생 중';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return '$episode화, 아직 안 봄';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return '$episode화, 새 에피소드';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return '$episode화, 볼 수 없음';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted화',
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
  String get seriesSheetSeriesPage => '시리즈 페이지';

  @override
  String get seriesSheetPlaying => '재생 중';

  @override
  String get seriesSheetNew => '신규';

  @override
  String get seriesStripShowAllEpisodes => '모든 에피소드 보기';

  @override
  String seriesStartNudgeMessage(String episode) {
    return '$episode화부터 보는 거예요?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return '$first화부터 보기';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return '$episode화가 나오면 알림 받기';
  }

  @override
  String get seriesNotifyBellSubscribed => '새 에피소드가 나오면 알려 드릴게요.';

  @override
  String get seriesShelfTitle => '시리즈';

  @override
  String get seriesShelfSeeAll => '모두 보기';

  @override
  String seriesShelfProgress(String episode, String total) {
    return '$total화 중 $episode화까지';
  }

  @override
  String get seriesShelfEmpty => '아직 시리즈가 없어요';

  @override
  String get exploreTabSeries => '시리즈';

  @override
  String get seriesDiscoveryEmptyTitle => '아직 시리즈가 없어요';

  @override
  String get seriesDiscoveryEmptyBody => '크리에이터가 에피소드를 올리기 시작하면 여기에 시리즈가 나타나요.';

  @override
  String get seriesDiscoveryErrorTitle => '시리즈를 불러오지 못했어요';

  @override
  String get seriesDiscoveryErrorBody => '연결을 확인하고 다시 시도해 주세요.';

  @override
  String get seriesDiscoveryRetry => '다시 시도';

  @override
  String get seriesDiscoveryLoadingLabel => '시리즈 불러오는 중';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return '$episode화, 다음 차례';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated => '시리즈를 만들지 못했어요. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get videoSeriesPartTooShort => '게시하기 전에 각 에피소드의 길이를 0.5초 이상으로 조정하세요.';

  @override
  String get videoSeriesScheduled =>
      '60초 시리즈는 바로 올라가서 올릴 시간을 정할 수 없어요. 올릴 시간을 \'지금\'으로 바꿔 주세요.';

  @override
  String get videoMetadataSeriesLabel => '시리즈';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => '시리즈 선택';

  @override
  String get videoMetadataSeriesNone => '없음';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · $episode화로 게시';
  }

  @override
  String get videoMetadataSeriesUnnamed => '제목 없는 시리즈';

  @override
  String get videoSeriesPickerTitle => '시리즈에 추가';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count화',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return '이 영상은 $episode화가 돼요';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return '$episode화가 될 거예요';
  }

  @override
  String get videoSeriesPickerNoSeries => '시리즈 없음';

  @override
  String get seriesAddEpisodesAction => '에피소드 추가';

  @override
  String get seriesAddEpisodesHint => '재생할 순서대로 영상을 탭하세요.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count화 추가',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count화를 추가했어요',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '영상 $count개를 추가하지 못했어요. 다시 시도해 주세요.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => '추가할 다른 영상이 없어요';

  @override
  String get seriesCreateNext => '다음';

  @override
  String get seriesCreateSkip => '건너뛰기';

  @override
  String get seriesCreateEmptyTitle => '에피소드를 나중에 추가할까요?';

  @override
  String get seriesCreateEmptyBody =>
      '빈 시리즈는 둘러보기나 공개 프로필에 표시되지 않아요. 링크가 있는 사람은 누구나 열 수 있어요.';

  @override
  String get seriesManageEpisodesTitle => '에피소드 관리';

  @override
  String get seriesManageEpisodesEmpty => '남은 에피소드가 없어요';

  @override
  String get seriesManageEpisodesSuccess => '에피소드를 업데이트했어요';

  @override
  String get seriesManageEpisodesFailure => '변경사항을 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String seriesEpisodePosted(String date) {
    return '$date에 게시됨';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return '$episode화 빼기';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return '$episode화를 뺄까요?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody => '저장하면 시리즈에서 빠져요. 영상은 삭제되지 않아요.';

  @override
  String get seriesRemoveEpisodeConfirmButton => '빼기';

  @override
  String get seriesMoveEpisodesTitle => '이 시리즈로 옮길까요?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '영상 $count개가 다른 시리즈의 에피소드예요. 옮기면 그 시리즈에서 빠져요.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => '옮기기';

  @override
  String get videoSeriesNewSeries => '새 시리즈';

  @override
  String get videoSeriesNameLabel => '시리즈 이름';

  @override
  String get videoSeriesEpisodeTagsLabel => '회차 태그';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      '새 회차는 이 태그로 시작해요. 게시물마다 바꿀 수 있어요.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count명 참여',
      one: '$count명 참여',
      zero: '첫 번째로 참여해 보세요',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count명 참여';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => '참여한 사람 보기';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return '나도 참여: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '답글 $count개',
      one: '답글 $count개',
      zero: '아직 답글이 없어요',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '답글 $count개';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '영상 답글 $count개 보기',
      one: '영상 답글 $count개 보기',
      zero: '영상 답글, 아직 없음',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '영상 답글 $count개 보기';
  }

  @override
  String get videoStickerQuestionSignIn => '로그인해야 답할 수 있어요.';

  @override
  String get videoStickerQuestionUnavailable => '이 계정에서는 질문에 답할 수 없어요.';

  @override
  String get videoStickerQuestionAnswerTitle => '답하기';

  @override
  String get videoStickerQuestionAnswerFieldLabel => '내 답변';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return '$name님만 내 답변을 볼 수 있어요. 내 이름 없이 영상에서 공유될 수도 있어요.';
  }

  @override
  String get videoStickerQuestionAnswerSend => '보내기';

  @override
  String get videoStickerQuestionAnswerSent => '답변을 보냈어요.';

  @override
  String get videoStickerQuestionAnswerTooLong => '답변이 너무 길어서 보낼 수 없어요.';

  @override
  String get videoStickerQuestionAnswerFailed => '답변이 전송되지 않았어요. 다시 시도해 주세요.';

  @override
  String get videoStickerAddYoursSignIn => '로그인해야 참여할 수 있어요.';

  @override
  String get videoStickerRepliesManageTitle => '영상 답글';

  @override
  String get videoStickerRepliesEmpty => '아직 영상 답글이 없어요.';

  @override
  String get videoStickerRepliesLoadFailed => '답글을 불러오지 못했어요.';

  @override
  String get videoStickerRepliesRetry => '다시 시도';

  @override
  String get videoStickerRepliesPin => '고정';

  @override
  String get videoStickerRepliesUnpin => '고정 해제';

  @override
  String get videoStickerRepliesHide => '숨기기';

  @override
  String get videoStickerRepliesShow => '보이기';

  @override
  String get videoStickerRepliesPinned => '고정됨';

  @override
  String get videoStickerRepliesHidden => '숨김';

  @override
  String get videoStickerRepliesSaveFailed => '저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return '$name님의 답글 보기';
  }

  @override
  String get videoStickerLinkSheetBody =>
      '이 링크는 Divine 밖에서 열려요. 이동하기 전에 주소를 확인하세요.';

  @override
  String get metadataOriginalSound => '오리지널 사운드';

  @override
  String get metadataVerificationLabel => '인증';

  @override
  String get metadataDeviceAttestation => '기기 증명';

  @override
  String get metadataPgpSignature => 'PGP 서명';

  @override
  String get metadataC2paCredentials => 'C2PA 콘텐츠 자격 증명';

  @override
  String get metadataProofManifest => '증명 매니페스트';

  @override
  String get metadataVerificationInfoTooltip => '이 검사들은 무슨 뜻인가요?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => '이 검사들의 의미';

  @override
  String get metadataVerificationInfoIntro =>
      '체크 표시는 증명의 해당 부분이 검사를 통과했다는 뜻이에요.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      '유효한 기기 증명은 이 파일을 처리한 것이 진짜 Divine 앱임을 보여줄 수 있어요. 영상이 어떻게 촬영되었는지는 보여주지 않아요.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      '유효한 PGP 서명은 완성된 영상이 서명된 이후 변경되지 않았는지 확인하는 데 도움이 돼요.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      '파일 안에 함께 담겨 이동하는 업계 표준 출처 기록이에요. Divine이 아닌 앱에서도 확인할 수 있어요.';

  @override
  String get metadataVerificationInfoProofManifest =>
      '영상과 함께 게시된 ProofMode 기록: 파일 지문과 그에 딸린 증명이에요.';

  @override
  String get metadataVerificationInfoFootnote =>
      '체크 표시가 없으면 해당 부분을 확인하지 못한 거예요. 동영상이 가짜라는 뜻은 아니에요.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return '자세한 내용은 $url에서 확인하세요';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: 통과';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: 확인되지 않음';
  }

  @override
  String get metadataCreatorLabel => '크리에이터';

  @override
  String get metadataCollaboratorsLabel => '콜라보레이터';

  @override
  String get metadataInspiredByLabel => '영감';

  @override
  String get metadataRepostedByLabel => '리포스트';

  @override
  String get metadataInListsLabel => '포함된 목록';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '외 $count개',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => '모두 보기';

  @override
  String get videoListsTitle => '이 동영상이 포함된 목록';

  @override
  String get videoListsEmpty => '공개 목록이 없습니다';

  @override
  String get videoListsIncomplete => '최근에 업데이트된 목록을 표시합니다.';

  @override
  String metadataMoreReposters(int count) {
    return '외 $count명';
  }

  @override
  String metadataLoopsLabel(int count) {
    return '루프';
  }

  @override
  String get metadataLikesLabel => '좋아요';

  @override
  String get metadataCommentsLabel => '댓글';

  @override
  String get metadataRepostsLabel => '리포스트';

  @override
  String get metadataVineStatsLabel => 'Vine에서';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops 루프 · $likes 좋아요 · $comments 댓글 · $reposts 리포스트';
  }

  @override
  String get metadataDivineStatsLabel => 'Divine에서';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views 조회수 · $likes 좋아요 · $comments 댓글 · $reposts 리포스트';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes 좋아요 · $comments 댓글 · $reposts 리포스트';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return '$date에 게시됨';
  }

  @override
  String get devOptionsTitle => '개발자 옵션';

  @override
  String get devOptionsDisableDeveloperMode => '개발자 모드 비활성화';

  @override
  String get devOptionsDisableDeveloperModeSubtitle => '설정에서 개발자 옵션 숨기기';

  @override
  String get devOptionsDisableDeveloperModeToast => '개발자 모드가 비활성화됨';

  @override
  String get devOptionsShorebirdTitle => 'Shorebird 패치';

  @override
  String get devOptionsShorebirdPatchLabel => '실행 중인 패치';

  @override
  String get devOptionsShorebirdNoPatch => '설치된 패치 없음';

  @override
  String get devOptionsShorebirdUnavailable => '이 빌드에서는 사용할 수 없음';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      '패치는 shorebird release로 만든 빌드에서만 작동합니다.';

  @override
  String get devOptionsShorebirdLoading => '패치 상태를 읽는 중…';

  @override
  String get devOptionsShorebirdNotChecked => '스테이징 트랙을 아직 확인하지 않았습니다.';

  @override
  String get devOptionsShorebirdCheck => '스테이징 트랙 확인';

  @override
  String get devOptionsShorebirdApply => '스테이징 패치 적용';

  @override
  String get devOptionsShorebirdUseStable => '안정 업데이트로 돌아가기';

  @override
  String get devOptionsShorebirdChecking => '스테이징 트랙 확인 중…';

  @override
  String get devOptionsShorebirdUpdateAvailable => '적용할 수 있는 스테이징 패치가 있습니다.';

  @override
  String get devOptionsShorebirdUpToDate => '이 릴리스용 스테이징 패치가 없습니다.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      '다운로드했습니다. 불러오려면 앱을 다시 시작하세요.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      '롤백이 준비되었습니다. 기본 릴리스로 돌아가려면 다시 시작하세요.';

  @override
  String get devOptionsShorebirdApplying => '다운로드 및 설치 중…';

  @override
  String get devOptionsShorebirdApplied => '설치했습니다. 불러오려면 앱을 다시 시작하세요.';

  @override
  String get devOptionsShorebirdUnchanged =>
      '설치된 항목이 없습니다. 스테이징 트랙을 확인하고 다시 시도하세요.';

  @override
  String get devOptionsShorebirdSelectingStableTrack => '안정 트랙 선택 중…';

  @override
  String get devOptionsShorebirdStableRestored =>
      '안정 트랙을 선택했습니다. 안정 패치를 확인하려면 앱을 다시 시작하세요.';

  @override
  String get devOptionsShorebirdFailure => '작동하지 않았습니다. 자세한 내용은 로그를 확인하세요.';

  @override
  String get devOptionsPageLoadTimes => '페이지 로딩 시간';

  @override
  String get devOptionsNoPageLoads =>
      '아직 기록된 페이지 로드가 없어요.\n앱을 둘러보며 타이밍 데이터를 쌓아보세요.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return '표시: ${visibleMs}ms  |  데이터: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => '가장 느린 화면';

  @override
  String get devOptionsVideoPlaybackFormat => '영상 재생 형식';

  @override
  String get devOptionsSwitchEnvironmentTitle => '환경을 전환할까요?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return '$envName으로 전환할까요?\n\n캐시된 영상 데이터가 지워지고 새 릴레이에 다시 연결돼요.';
  }

  @override
  String get devOptionsCancel => '취소';

  @override
  String get devOptionsSwitch => '전환';

  @override
  String devOptionsSwitchedTo(String envName) {
    return '$envName으로 전환했어요';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return '$formatName으로 전환했어요 — 캐시 삭제됨';
  }

  @override
  String get featureFlagTitle => '기능 플래그';

  @override
  String get featureFlagResetAllTooltip => '모든 플래그를 기본값으로 재설정';

  @override
  String get featureFlagError => '오류';

  @override
  String get relaySettingsTitle => '릴레이';

  @override
  String get relaySettingsInfoTitle => 'Divine은 개방형 시스템이에요 - 연결은 당신이 조절해요';

  @override
  String get relaySettingsInfoDescription =>
      '이 릴레이들이 분산형 Nostr 네트워크 전체에 콘텐츠를 전달해요. 원하는 대로 릴레이를 추가하거나 제거할 수 있어요.';

  @override
  String get relaySettingsLearnMoreNostr => 'Nostr에 대해 자세히 보기 →';

  @override
  String get relaySettingsFindPublicRelays => 'nostr.co.uk에서 공개 릴레이 찾기 →';

  @override
  String get relaySettingsAppNotFunctional => '앱이 작동하지 않아요';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine은 영상을 불러오고 콘텐츠를 게시하고 데이터를 동기화하려면 최소 하나의 릴레이가 필요해요.';

  @override
  String get relaySettingsRestoreDefaultRelay => '기본 릴레이 복원';

  @override
  String get relaySettingsAddCustomRelay => '커스텀 릴레이 추가';

  @override
  String get relaySettingsAddRelay => '릴레이 추가';

  @override
  String get relaySettingsRetry => '다시 시도';

  @override
  String get relaySettingsNoStats => '아직 사용 가능한 통계가 없어요';

  @override
  String get relaySettingsConnection => '연결';

  @override
  String get relaySettingsConnected => '연결됨';

  @override
  String get relaySettingsDisconnected => '연결 끊김';

  @override
  String get relaySettingsSessionDuration => '세션 길이';

  @override
  String get relaySettingsLastConnected => '마지막 연결';

  @override
  String get relaySettingsDisconnectedLabel => '연결 끊김';

  @override
  String get relaySettingsReason => '이유';

  @override
  String get relaySettingsActiveSubscriptions => '활성 구독';

  @override
  String get relaySettingsTotalSubscriptions => '전체 구독';

  @override
  String get relaySettingsEventsReceived => '받은 이벤트';

  @override
  String get relaySettingsEventsSent => '보낸 이벤트';

  @override
  String get relaySettingsRequestsThisSession => '이번 세션 요청';

  @override
  String get relaySettingsFailedRequests => '실패한 요청';

  @override
  String get relaySettingsLoadingRelayInfo => '릴레이 정보 불러오는 중...';

  @override
  String get relaySettingsAboutRelay => '릴레이 정보';

  @override
  String get relaySettingsSupportedNips => '지원 NIP';

  @override
  String get relaySettingsSoftware => '소프트웨어';

  @override
  String get relaySettingsViewWebsite => '웹사이트 보기';

  @override
  String get relaySettingsRemoveRelayTitle => '릴레이를 제거할까요?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return '이 릴레이를 정말 제거할까요?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Divine 릴레이를 제거할까요?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Divine 릴레이를 제거하면 앱 사용 경험이 나빠져요. 영상, 게시, 동기화가 불안정해질 수 있어요. Nostr에 익숙한 사용자만 하는 게 좋아요.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => '릴레이 제거';

  @override
  String get relaySettingsCancel => '취소';

  @override
  String get relaySettingsRemove => '제거';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return '릴레이를 제거했어요: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => '릴레이 제거에 실패했어요';

  @override
  String get relaySettingsForcingReconnection => '릴레이 재연결 중...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return '릴레이 $count개에 연결됐어요!';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      '릴레이 연결에 실패했어요. 네트워크 연결을 확인해주세요.';

  @override
  String get relaySettingsStillConnecting => '아직 릴레이에 연결하고 있어요. 잠시만 기다려 주세요.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      '이 기기에 저장됐어요. 게시가 다시 작동하면 계정에 동기화할게요.';

  @override
  String get relaySettingsAddRelayTitle => '릴레이 추가';

  @override
  String get relaySettingsAddRelayPrompt => '추가할 릴레이의 WebSocket URL을 입력해주세요:';

  @override
  String get relaySettingsBrowsePublicRelays => 'nostr.co.uk에서 공개 릴레이 둘러보기';

  @override
  String get relaySettingsAdd => '추가';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return '릴레이를 추가했어요: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      '릴레이 추가에 실패했어요. URL을 확인하고 다시 시도해보세요.';

  @override
  String get relaySettingsInvalidUrl => '릴레이 URL은 wss:// 또는 ws://로 시작해야 해요';

  @override
  String get relaySettingsInsecureUrl =>
      '릴레이 URL은 wss://를 써야 해요 (ws://는 localhost에서만 허용돼요)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return '기본 릴레이를 복원했어요: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      '기본 릴레이 복원에 실패했어요. 네트워크 연결을 확인해주세요.';

  @override
  String get relaySettingsCouldNotOpenBrowser => '브라우저를 열 수 없어요';

  @override
  String get relaySettingsFailedToOpenLink => '링크를 열 수 없어요';

  @override
  String get relaySettingsExternalRelay => '외부 릴레이';

  @override
  String get relaySettingsNotConnected => '연결되지 않음';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return '$duration 전에 연결 끊김';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '구독 $count개';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '이벤트 $count개';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration 전';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine은 분산형 게시를 위해 Nostr 프로토콜을 써요. 콘텐츠는 당신이 고른 릴레이에 저장되고, 키가 곧 당신의 신원이에요.';

  @override
  String get nostrSettingsSectionNetwork => '네트워크';

  @override
  String get nostrSettingsSectionAccount => '계정';

  @override
  String get nostrSettingsSectionDangerZone => '위험 구역';

  @override
  String get nostrSettingsRelays => '릴레이';

  @override
  String get nostrSettingsRelaysSubtitle => 'Nostr 릴레이 연결을 관리해요';

  @override
  String get nostrSettingsRelayDiagnostics => '릴레이 진단';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle => '릴레이 연결과 네트워크 문제를 디버그해요';

  @override
  String get nostrSettingsMediaServers => '미디어 서버';

  @override
  String get nostrSettingsMediaServersSubtitle => 'Blossom 업로드 서버를 설정해요';

  @override
  String get settingsDeveloperOptions => '개발자 옵션';

  @override
  String get settingsDeveloperOptionsSubtitle => '환경 전환과 디버그 설정';

  @override
  String get nostrSettingsKeyManagement => '키 관리';

  @override
  String get nostrSettingsKeyManagementSubtitle => 'Nostr 키를 내보내고, 백업하고, 복원해요';

  @override
  String get nostrSettingsClientAttribution => '클라이언트 표시';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      '게시하는 이벤트에 Divine 클라이언트 태그를 포함해 다른 Nostr 앱이 올바르게 표시할 수 있게 해요. 이게 없으면 보낸 신고는 모더레이터가 검토할 때 비중이 낮아져요. 이게 없이 저장한 리스트는 둘러보기에 표시되지 않아요.';

  @override
  String get nostrSettingsMoveAccount => '계정 옮기기';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      '아카이브를 다운로드하고 게시물과 동영상을 다른 릴레이나 미디어 서버로 옮기세요.';

  @override
  String get nostrSettingsRemoveKeys => '기기에서 키 제거';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      '이 기기에서만 개인 키를 삭제해요. 콘텐츠는 릴레이에 그대로 남지만, 다시 계정에 접근하려면 nsec 백업이 필요해요.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      '이 기기에서 이 계정을 제거하지 못했어요. 다시 시도해주세요.';

  @override
  String get nostrSettingsDeleteAccount => '계정 및 데이터 삭제';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      '콘텐츠 삭제 요청을 보내고 이 기기에서 로그아웃해요. 릴레이, 클라이언트, 검색 색인, 그리고 로그인된 다른 기기에는 사본이 남을 수 있어요.';

  @override
  String get relayDiagnosticTitle => '릴레이 진단';

  @override
  String get relayDiagnosticRefreshTooltip => '진단 새로고침';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return '마지막 새로고침: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => '릴레이 상태';

  @override
  String get relayDiagnosticInitialized => '초기화됨';

  @override
  String get relayDiagnosticReady => '준비 완료';

  @override
  String get relayDiagnosticNotInitialized => '초기화되지 않음';

  @override
  String get relayDiagnosticDatabaseEvents => '데이터베이스 이벤트';

  @override
  String get relayDiagnosticActiveSubscriptions => '활성 구독';

  @override
  String get relayDiagnosticExternalRelays => '외부 릴레이';

  @override
  String get relayDiagnosticConfigured => '구성됨';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '릴레이 $count개';
  }

  @override
  String get relayDiagnosticConnectedLabel => '연결됨';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => '영상 이벤트';

  @override
  String get relayDiagnosticHomeFeed => '홈 피드';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '영상 $count개';
  }

  @override
  String get relayDiagnosticDiscovery => '둘러보기';

  @override
  String get relayDiagnosticLoading => '불러오는 중';

  @override
  String get relayDiagnosticYes => '예';

  @override
  String get relayDiagnosticNo => '아니요';

  @override
  String get relayDiagnosticTestDirectQuery => '직접 쿼리 테스트';

  @override
  String get relayDiagnosticNetworkConnectivity => '네트워크 연결';

  @override
  String get relayDiagnosticRunNetworkTest => '네트워크 테스트 실행';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom 서버';

  @override
  String get relayDiagnosticTestAllEndpoints => '모든 엔드포인트 테스트';

  @override
  String get relayDiagnosticStatus => '상태';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => '오류';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => '기본 URL';

  @override
  String get relayDiagnosticSummary => '요약';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount 정상 (평균 ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => '모두 재테스트';

  @override
  String get relayDiagnosticRetrying => '다시 시도 중...';

  @override
  String get relayDiagnosticRetryConnection => '연결 다시 시도';

  @override
  String get relayDiagnosticTroubleshooting => '문제 해결';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• 초록 상태 = 연결되어 정상 작동 중\n• 적색 상태 = 연결 실패\n• 네트워크 테스트가 실패하면 인터넷 연결을 확인하세요\n• 릴레이가 구성되었는데 연결 안 되면 \"연결 다시 시도\"를 탭해주세요\n• 디버깅을 위해 이 화면을 캡처해두세요';

  @override
  String get relayDiagnosticAllEndpointsHealthy => '모든 REST 엔드포인트가 정상이에요!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      '일부 REST 엔드포인트가 실패했어요 - 위 세부 정보를 확인해주세요';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return '데이터베이스에서 영상 이벤트 $count개를 찾았어요';
  }

  @override
  String get relayDiagnosticQueryFailed => '쿼리 실패. 다시 시도해보세요.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return '릴레이 $count개에 연결됐어요!';
  }

  @override
  String get relayDiagnosticFailedToConnect => '릴레이 연결에 실패했어요';

  @override
  String get relayDiagnosticConnectionRetryFailed => '연결 재시도 실패. 다시 시도해보세요.';

  @override
  String get relayDiagnosticConnectedAuthenticated => '연결 및 인증됨';

  @override
  String get relayDiagnosticConnectedOnly => '연결됨';

  @override
  String get relayDiagnosticNotConnected => '연결되지 않음';

  @override
  String get relayDiagnosticNoRelaysConfigured => '구성된 릴레이가 없어요';

  @override
  String get relayDiagnosticFailed => '실패';

  @override
  String get notificationSettingsTitle => '알림';

  @override
  String get notificationSettingsResetTooltip => '기본값으로 재설정';

  @override
  String get notificationSettingsDelivery => '전달 방식';

  @override
  String get notificationSettingsDeliveryInstant => '즉시';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      '모든 알림을 일어나는 순간 바로 보내요';

  @override
  String get notificationSettingsDeliverySummarized => '요약';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      '알림을 줄여요: 좋아요와 리포스트를 모아 보내고 밤에는 조용히 해요';

  @override
  String get notificationSettingsTypes => '알림 종류';

  @override
  String get notificationSettingsLikes => '좋아요';

  @override
  String get notificationSettingsLikesSubtitle => '누군가 내 영상을 좋아할 때';

  @override
  String get notificationSettingsComments => '댓글';

  @override
  String get notificationSettingsCommentsSubtitle => '누군가 내 영상에 댓글을 달 때';

  @override
  String get notificationSettingsFollows => '팔로우';

  @override
  String get notificationSettingsFollowsSubtitle => '누군가 나를 팔로우할 때';

  @override
  String get notificationSettingsMentions => '멘션';

  @override
  String get notificationSettingsMentionsSubtitle => '멘션될 때';

  @override
  String get notificationSettingsReposts => '리포스트';

  @override
  String get notificationSettingsRepostsSubtitle => '누군가 내 영상을 리포스트할 때';

  @override
  String get notificationSettingsNewPosts => '새 영상';

  @override
  String get notificationSettingsNewPostsSubtitle => '지켜보는 사람이 게시할 때';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle => '새 게시물 활동을 잠금 화면에 표시';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      '게시물의 첫 1시간 동안의 조회수, 좋아요, 댓글';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'iPhone 설정에서 Divine의 실시간 현황이 꺼져 있어요';

  @override
  String get notificationSettingsActions => '작업';

  @override
  String get notificationSettingsMarkAllAsRead => '모두 읽음으로 표시';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle => '모든 알림을 읽음으로 표시';

  @override
  String get notificationSettingsAllMarkedAsRead => '모든 알림을 읽음으로 표시했어요';

  @override
  String get notificationSettingsMarkAllAsReadFailed => '모두 읽음으로 표시하지 못했어요';

  @override
  String get notificationSettingsResetToDefaults => '설정이 기본값으로 되돌아갔어요';

  @override
  String get notificationSettingsAbout => '알림 안내';

  @override
  String get notificationSettingsAboutDescription =>
      '알림은 Nostr 프로토콜로 구동돼요. 실시간 업데이트는 Nostr 릴레이에의 연결에 따라 달라져요. 일부 알림은 지연될 수 있어요.';

  @override
  String get safetySettingsShowDivineHostedOnly => 'Divine이 호스팅하는 영상만 보이기';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      '다른 매체 호스트에서 제공되는 영상은 숨겨요';

  @override
  String get safetySettingsModeration => '조절';

  @override
  String get safetySettingsBlockedUsers => '차단된 사용자';

  @override
  String get safetySettingsAgeVerification => '나이 인증';

  @override
  String get safetySettingsAgeConfirmation => '나는 18세 이상임을 확인해요';

  @override
  String get safetySettingsAgeRequired => '성인 콘텐츠를 보려면 필요해요';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      '음주, 담배, 약물, 욕설, 도박 필터를 사용할 수 있어요. NSFW 콘텐츠 설정은 divine.video에서 관리됩니다.';

  @override
  String get safetySettingsAgeLockedForMinor => '계정을 위해 잠겨 있어요';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      '계정이 아직 확인되지 않아서 이 설정은 보류 중이에요.';

  @override
  String get safetySettingsAgeCheckTryAgain => '다시 시도';

  @override
  String get safetySettingsAgeCheckInProgress => '확인 중...';

  @override
  String get safetySettingsAgeCheckFailed =>
      '지금은 계정을 확인할 수 없어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle => '공식 조절 서비스 (기본 켜짐)';

  @override
  String get safetySettingsPeopleIFollow => '내가 팔로우하는 사람';

  @override
  String get safetySettingsPeopleIFollowSubtitle => '팔로우하는 사람들의 라벨을 구독해요';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => '커스텀 라벨러 추가';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub 입력...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => '커스텀 라벨러 추가';

  @override
  String get safetySettingsRemoveLabeler => '라벨러 제거';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'npub 주소를 입력해주세요';

  @override
  String get safetySettingsNoBlockedUsers => '차단한 사용자가 없어요';

  @override
  String get safetySettingsUnblock => '차단 해제';

  @override
  String get safetySettingsUserUnblocked => '사용자 차단을 해제했어요';

  @override
  String get safetySettingsCancel => '취소';

  @override
  String get safetySettingsAdd => '추가';

  @override
  String get analyticsTitle => '크리에이터 분석';

  @override
  String get analyticsDiagnosticsTooltip => '진단';

  @override
  String get analyticsDiagnosticsSemanticLabel => '진단 토글';

  @override
  String get analyticsRetry => '다시 시도';

  @override
  String get analyticsUnableToLoad => '분석을 불러올 수 없어요.';

  @override
  String get analyticsServerUnavailable =>
      '크리에이터 분석 서버에 문제가 있어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get analyticsConnectionIssue =>
      '크리에이터 분석에 연결하지 못했어요. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get analyticsSignInRequired => '크리에이터 분석을 보려면 로그인해주세요.';

  @override
  String get analyticsViewDataUnavailable =>
      '이 게시물에 대한 조회수는 현재 릴레이에서 제공되지 않아요. 좋아요/댓글/리포스트 지표는 정확해요.';

  @override
  String get analyticsViewDataTitle => '조회 데이터';

  @override
  String get analyticsOlderVideosMissing =>
      '여기에는 최근 영상만 집계돼요. 이전 영상은 불러오지 못했어요.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return '업데이트 $time • 점수는 Funnelcake에서 사용 가능한 경우 좋아요, 댓글, 리포스트, 조회/루프를 사용해요.';
  }

  @override
  String get analyticsVideos => '영상';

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
  String get analyticsViews => '조회수';

  @override
  String get analyticsUniqueViewers => '순 시청자';

  @override
  String get analyticsInteractions => '상호작용';

  @override
  String get analyticsEngagement => '참여도';

  @override
  String get analyticsFollowers => '팔로워';

  @override
  String get analyticsAvgPerPost => '게시물당 평균';

  @override
  String get analyticsInteractionMix => '상호작용 구성';

  @override
  String get analyticsLikes => '좋아요';

  @override
  String get analyticsComments => '댓글';

  @override
  String get analyticsReposts => '리포스트';

  @override
  String get analyticsPerformanceHighlights => '주요 성과';

  @override
  String get analyticsMostViewed => '가장 많이 본 영상';

  @override
  String get analyticsMostDiscussed => '가장 많이 이야기된 영상';

  @override
  String get analyticsMostReposted => '가장 많이 리포스트된 영상';

  @override
  String get analyticsNoVideosYet => '아직 영상이 없어요';

  @override
  String get analyticsViewDataUnavailableShort => '조회 데이터 없음';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '조회수 $count';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '댓글 $count';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '리포스트 $count';
  }

  @override
  String get analyticsTopContent => '인기 콘텐츠';

  @override
  String get analyticsPublishPrompt => '순위를 보려면 영상을 몇 개 게시해보세요.';

  @override
  String get analyticsYourSounds => '내가 만든 사운드';

  @override
  String get analyticsYourSoundsExplainer =>
      '각 사운드를 사용한 영상 수예요(전체 기간). 가장 많이 쓰인 순서로 보여줘요.';

  @override
  String get analyticsYourSoundsEmpty =>
      '아직 사운드가 없어요. 사운드를 업로드하거나 오디오 재사용을 허용하고 얼마나 멀리 퍼지는지 확인해 보세요.';

  @override
  String get analyticsEngagementRateExplainer => '오른쪽 % = 참여율 (상호작용 ÷ 조회수).';

  @override
  String get analyticsEngagementRateNoViews =>
      '참여율은 조회 데이터가 필요해요; 조회수가 제공될 때까지 N/A로 표시돼요.';

  @override
  String get analyticsEngagementLabel => '참여도';

  @override
  String get analyticsViewsUnavailable => '조회수 없음';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '상호작용 $count';
  }

  @override
  String get analyticsPostAnalytics => '게시물 분석';

  @override
  String get analyticsOpenPost => '게시물 열기';

  @override
  String get analyticsStatsOnTheirWay => '통계가 곧 도착해요';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '아직 조회수가 없어요 · 공개 후 $minutes분',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => '이 게시물의 통계를 찾을 수 없어요';

  @override
  String get analyticsViewPost => '게시물 보기';

  @override
  String get analyticsStopLiveActivity => '잠금 화면 활동 중지';

  @override
  String get analyticsRecentDailyInteractions => '최근 일별 상호작용';

  @override
  String get analyticsNoActivityYet => '이 기간에는 아직 활동이 없어요.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      '상호작용 = 게시일 기준 좋아요 + 댓글 + 리포스트.';

  @override
  String get analyticsDailyBarExplainer => '막대 길이는 이 기간의 최고치에 대한 상대적 값이에요.';

  @override
  String get analyticsAudienceSnapshot => '시청자 스냅샷';

  @override
  String analyticsFollowersCount(String count) {
    return '팔로워: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return '팔로잉: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Funnelcake가 시청자 분석 엔드포인트를 추가하면 시청자 소스/지역/시간 분석이 채워져요.';

  @override
  String get analyticsSocialCountsInfoLabel => '팔로워 수에 대해';

  @override
  String get analyticsSocialCountsInfoTitle => '팔로워 수에 대해';

  @override
  String get analyticsFollowerCountsBody =>
      '팔로워 수는 Divine에서 나를 팔로우하는 사람 수를 보여줘요.';

  @override
  String get analyticsSocialCountsLearnMore => '자세히 알아보기';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return '자세한 내용은 $url에서 확인하세요';
  }

  @override
  String get analyticsRetention => '재시청률';

  @override
  String get analyticsRetentionWithViews =>
      'Funnelcake에서 초/버킷별 재시청 데이터가 도착하면 재시청 곡선과 시청 시간 분석이 나타나요.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Funnelcake에서 조회+시청 시간 분석이 반환될 때까지 재시청 데이터는 이용할 수 없어요.';

  @override
  String get analyticsDiagnostics => '진단';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return '전체 영상: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return '조회 데이터 있음: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return '조회 데이터 없음: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return '체워짐 (배치): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return '체워짐 (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return '소스: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return '실패한 소스: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => '고정 데이터 사용';

  @override
  String get analyticsNa => '해당 없음';

  @override
  String get authCreateNewAccount => '새 Divine 계정 만들기';

  @override
  String get authCreateNewAccountShort => '새 계정 만들기';

  @override
  String get authSignInDifferentAccount => '다른 계정으로 로그인';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      '이 키는 이미 Divine 계정에 연결되어 있어요. 계정을 복구하려면 이메일로 로그인하세요.';

  @override
  String get authUseAnotherAccount => '다른 계정 사용';

  @override
  String authContinueAs(String displayName) {
    return '$displayName(으)로 계속';
  }

  @override
  String get authRecoveryDraftsOwner => '임시저장 및 클립이 이 계정에 저장되어 있어요';

  @override
  String get authRecoveryOtherAccountWarning => '여기서 로그인하면 해당 임시저장과 클립이 숨겨져요';

  @override
  String get authWatchClassicsAsGuest => '게스트로 클래식 보기';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => '이용약관';

  @override
  String get authPrivacyPolicy => '개인정보 처리방침';

  @override
  String get authTermsAnd => ', 그리고 ';

  @override
  String get authSafetyStandards => '안전 기준';

  @override
  String get authAmberNotInstalled => 'Amber 앱이 설치되지 않았어요';

  @override
  String get authAmberConnectionFailed => 'Amber와 연결하지 못했어요';

  @override
  String get authPasswordResetSent => '해당 이메일로 가입된 계정이 있으면 비밀번호 재설정 링크를 보냈어요.';

  @override
  String get authSignInTitle => '로그인';

  @override
  String get authEmailLabel => '이메일';

  @override
  String get authPasswordLabel => '비밀번호';

  @override
  String get authConfirmPasswordLabel => '비밀번호 확인';

  @override
  String get authEmailRequired => '이메일을 입력해주세요';

  @override
  String get authEmailInvalid => '올바른 이메일을 입력해주세요';

  @override
  String get authPasswordRequired => '비밀번호를 입력해주세요';

  @override
  String get authConfirmPasswordRequired => '비밀번호를 다시 입력해주세요';

  @override
  String get authPasswordsDoNotMatch => '비밀번호가 일치하지 않아요';

  @override
  String get authForgotPassword => '비밀번호를 잊으셨나요?';

  @override
  String get authImportNostrKey => 'Nostr 키 가져오기';

  @override
  String get authConnectSignerApp => '서명 앱으로 연결';

  @override
  String get authSignInWithAmber => 'Amber로 로그인';

  @override
  String get authSignInWithBrowserExtension => '브라우저 확장 프로그램으로 로그인';

  @override
  String get authNip07ConnectionFailed => '브라우저 확장 프로그램에 연결할 수 없습니다.';

  @override
  String get authNip07ExtensionNotFound =>
      '브라우저 확장 프로그램을 찾을 수 없습니다. Alby, nos2x 또는 다른 NIP-07 호환 확장 프로그램을 설치하세요.';

  @override
  String get authSignInOptionsTitle => '로그인 옵션';

  @override
  String get authInfoEmailPasswordTitle => '이메일 및 비밀번호';

  @override
  String get authInfoEmailPasswordDescription =>
      'Divine 계정으로 로그인하세요. 이메일과 비밀번호로 가입했다면 여기서 쓰면 돼요.';

  @override
  String get authInfoImportNostrKeyDescription =>
      '이미 Nostr 아이덴티티가 있나요? 다른 클라이언트에서 nsec 개인 키를 가져오세요.';

  @override
  String get authInfoSignerAppTitle => '서명 앱';

  @override
  String get authInfoSignerAppDescription =>
      '키 보안 강화를 위해 nsecBunker같은 NIP-46 호환 원격 서명 앱을 쓰세요.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      '안드로이드에서 Amber 서명 앱으로 Nostr 키를 안전하게 관리해보세요.';

  @override
  String get authInfoBrowserExtensionTitle => '브라우저 확장 프로그램';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Alby 또는 nos2x와 같은 NIP-07 브라우저 확장 프로그램으로 로그인하세요. 키는 확장 프로그램에 그대로 유지되며 Divine은 절대 볼 수 없습니다.';

  @override
  String get authSignInErrorInvalidCredentials =>
      '이메일 또는 비밀번호가 잘못되었습니다. 다시 시도해 주세요.';

  @override
  String get authSignInErrorEmailNotVerified =>
      '로그인하기 전에 이메일을 인증하세요 — 받은 편지함에서 링크를 확인하세요.';

  @override
  String get authSignInErrorInvalidEmail => '유효한 이메일 주소가 아닌 것 같습니다.';

  @override
  String get authSignInErrorNetwork => '서버에 연결할 수 없습니다. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get authSignInErrorGeneric => '문제가 발생했습니다. 다시 시도해 주세요.';

  @override
  String get authContinueWithApple => 'Apple로 계속하기';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Google 또는 Apple로 계속하기';

  @override
  String get authContinueWithGoogle => 'Google로 계속하기';

  @override
  String get authContinueWithNostr => 'Nostr로 계속하기';

  @override
  String get authSocialSignInUnavailable => '이 기기에서는 이 로그인 방법을 쓸 수 없어요.';

  @override
  String get authSocialMailboxCodeTitle => '이메일을 확인해 주세요';

  @override
  String get authSocialMailboxCodeBody =>
      '이 주소가 본인 것인지 확인하려고 방금 코드를 보냈어요. 코드를 입력하면 로그인이 완료돼요. 코드는 5분 동안 유효해요.';

  @override
  String get authSocialMailboxCodeLabel => '코드';

  @override
  String get authSocialMailboxCodeSubmit => '계속';

  @override
  String get authSocialMailboxCodeInvalid =>
      '코드가 맞지 않거나 만료됐어요. 다시 확인하거나 돌아가서 처음부터 시작해 주세요.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      '이 이메일로 된 Divine 계정이 이미 있어요. 이메일과 비밀번호로 로그인하세요.';

  @override
  String get authSocialSignInEmailMissing =>
      '계정을 만들려면 이메일이 필요해요. 로그인할 때 공유하거나 이메일과 비밀번호를 사용하세요.';

  @override
  String get authSocialSignInEmailNotVerified =>
      '이 이메일은 아직 인증되지 않았어요. Google이나 Apple에서 먼저 인증한 뒤 다시 시도하세요.';

  @override
  String get authSignInOptionsHintPrefix => '지난번에 어떻게 로그인했는지 기억나지 않나요? ';

  @override
  String get authSignInOptionsHintCta => '모든 로그인 옵션 보기';

  @override
  String get authCreateAccountTitle => '계정 만들기';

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
  String get authContinueWithEmail => '이메일로 계속하기';

  @override
  String get authSkipConfirmTitle => '계정 백업 없음';

  @override
  String get authSkipConfirmRecommendEmail =>
      '이 기기를 잃어버리거나 앱 또는 브라우저 데이터를 지우면 계정에 다시는 접속하지 못할 수 있어요.';

  @override
  String get authRecoveryReminder =>
      '이 기기를 사용할 수 있을 때 설정에서 이메일과 비밀번호를 추가할 수 있어요.';

  @override
  String get authAddEmailPassword => '이메일과 비밀번호 추가';

  @override
  String get authUseThisDeviceOnly => '이 기기에서만 쓰기';

  @override
  String get authCompleteRegistration => '가입 완료하기';

  @override
  String get authVerifying => '인증 중...';

  @override
  String get authVerificationLinkSent => '다음 주소로 인증 링크를 보냈어요:';

  @override
  String get authClickVerificationLink => '이메일의 링크를 클릭해서\n가입을 완료해주세요.';

  @override
  String get authPleaseWaitVerifying => '이메일을 인증하는 동안 기다려주세요...';

  @override
  String get authWaitingForVerification => '인증 대기 중';

  @override
  String get authOpenEmailApp => '이메일 앱 열기';

  @override
  String get authVerificationPinPrompt => '또는 이메일로 받은 6자리 코드를 입력하세요';

  @override
  String get authVerificationPinFieldLabel => '6자리 코드';

  @override
  String get authVerificationPinSubmit => '코드 확인';

  @override
  String get authVerificationResendPrompt => '못 받으셨나요?';

  @override
  String get authVerificationResend => '다시 보내기';

  @override
  String authVerificationResendCooldown(String time) {
    return '$time 후 다시 보내기';
  }

  @override
  String get authVerificationResendFailed => '이메일을 다시 보내지 못했어요. 다시 시도해주세요.';

  @override
  String get authVerificationResendExpired =>
      '해당 가입이 만료되었어요. 새 코드를 받으려면 처음부터 다시 시작하세요.';

  @override
  String get authVerificationResendUnavailable =>
      '지금은 재전송할 수 없어요. 이미 보내드린 이메일의 6자리 코드를 사용하세요.';

  @override
  String get authVerificationPollingStopped =>
      '자동 확인을 중단했어요. 로그인을 마치려면 이메일의 6자리 코드를 입력하세요.';

  @override
  String get authWelcomeToDivine => 'Divine에 오신 걸 환영해요!';

  @override
  String get authEmailVerified => '이메일이 인증됐어요.';

  @override
  String get authSigningYouIn => '로그인 중';

  @override
  String get authErrorTitle => '이런.';

  @override
  String get authVerificationFailed => '이메일 인증에 실패했어요.\n다시 시도해보세요.';

  @override
  String get authStartOver => '처음부터 다시';

  @override
  String get authEmailVerifiedLogin => '이메일 인증 완료! 계속하려면 로그인해주세요.';

  @override
  String get authVerificationLinkExpired => '이 인증 링크는 더 이상 유효하지 않아요.';

  @override
  String get authVerificationConnectionError =>
      '이메일을 인증할 수 없어요. 연결을 확인하고 다시 시도해주세요.';

  @override
  String get authTryAgain => '다시 시도';

  @override
  String get authContactSupport => '고객센터 문의';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email을(를) 열 수 없어요';
  }

  @override
  String get authGeneratingConnection => '연결 생성 중...';

  @override
  String get authConnectedAuthenticating => '연결됨! 인증 중...';

  @override
  String get authConnectionTimedOut => '연결 시간 초과';

  @override
  String get authApproveConnection => '서명 앱에서 연결을 승인했는지 확인해주세요.';

  @override
  String get authConnectionCancelled => '연결이 취소됐어요';

  @override
  String get authConnectionCancelledMessage => '연결이 취소됐어요.';

  @override
  String get authConnectionFailed => '연결 실패';

  @override
  String get authUnknownError => '알 수 없는 오류가 발생했어요.';

  @override
  String get authNostrConnectStartFailed =>
      '서명 앱에 닿지 못했어요. 연결을 확인하고 다시 시도해주세요.';

  @override
  String get authNostrConnectInvalidSession =>
      '이 연결 링크는 더 이상 유효하지 않아요. 새로 시작해주세요.';

  @override
  String get authNostrConnectSetupFailed =>
      '거의 다 왔는데 — 로그인을 마무리하지 못했어요. 다시 시도해주세요.';

  @override
  String get authUrlCopied => 'URL을 클립보드에 복사했어요';

  @override
  String get authConnectToDivine => 'Divine에 연결';

  @override
  String get authPasteBunkerUrl => 'bunker:// URL 붙여넣기';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl => '잘못된 bunker URL이에요. bunker://로 시작해야 해요';

  @override
  String get authScanSignerApp => '서명 앱으로 스캔해서\n연결해주세요.';

  @override
  String authWaitingForConnection(int seconds) {
    return '연결 대기 중... $seconds초';
  }

  @override
  String get authCopyUrl => 'URL 복사';

  @override
  String get authShare => '공유';

  @override
  String get authAddBunker => 'Bunker 추가';

  @override
  String get authCompatibleSignerApps => '호환 서명 앱';

  @override
  String get authFailedToConnect => '연결에 실패했어요';

  @override
  String get authResetPasswordTitle => '비밀번호 재설정';

  @override
  String get authResetPasswordSubtitle => '새 비밀번호를 입력해주세요. 최소 8자 이상이어야 해요.';

  @override
  String get authNewPasswordLabel => '새 비밀번호';

  @override
  String get authConfirmNewPasswordLabel => '새 비밀번호 확인';

  @override
  String get authPasswordTooShort => '비밀번호는 최소 8자 이상이어야 해요';

  @override
  String get authPasswordTooWeak =>
      '추측하기 너무 쉬운 비밀번호예요. 8자 이상으로 만들고 흔한 비밀번호는 피해주세요.';

  @override
  String get authPasswordResetSuccess => '비밀번호를 재설정했어요. 다시 로그인해주세요.';

  @override
  String get authPasswordResetFailed => '비밀번호 재설정에 실패했어요';

  @override
  String get authUnexpectedError => '예상치 못한 오류가 발생했어요. 다시 시도해주세요.';

  @override
  String get authUpdatePassword => '비밀번호 변경';

  @override
  String get authSecureAccountTitle => '계정 보호';

  @override
  String get authUnableToAccessKeys => '키에 접근할 수 없어요. 다시 시도해보세요.';

  @override
  String get authRegistrationFailed => '가입에 실패했어요';

  @override
  String get authRegistrationComplete => '가입이 완료됐어요. 이메일을 확인해주세요.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => '재설정 이메일을 보내지 못했어요.';

  @override
  String get authSending => '보내는 중...';

  @override
  String get authSignInButton => '로그인';

  @override
  String get authVerificationErrorTimeout => '인증 시간이 초과됐어요. 다시 가입해보세요.';

  @override
  String get authVerificationErrorMissingCode => '인증 실패 — 인증 코드가 없어요.';

  @override
  String get authVerificationErrorPollFailed => '인증에 실패했어요. 다시 시도해주세요.';

  @override
  String get authVerificationErrorNetworkExchange =>
      '로그인 중 네트워크 오류가 발생했어요. 다시 시도해주세요.';

  @override
  String get authVerificationErrorOAuthExchange => '인증에 실패했어요. 다시 가입해보세요.';

  @override
  String get authVerificationErrorSignInFailed =>
      '로그인에 실패했어요. 수동으로 로그인을 시도해보세요.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      '이 이메일은 이미 등록되어 있어요. 대신 로그인해 주세요.';

  @override
  String get authVerificationErrorPinInvalid => '코드가 일치하지 않아요. 다시 확인하고 시도해주세요.';

  @override
  String get authVerificationErrorPinExpired =>
      '코드가 만료됐어요. 다시 보내기를 탭해서 새 코드를 받으세요.';

  @override
  String get authVerificationErrorPinLocked =>
      '시도 횟수가 너무 많아요. 다시 보내기를 탭해서 새 코드를 받으세요.';

  @override
  String get authVerificationErrorPinFailed => '코드를 확인할 수 없어요. 다시 시도해주세요.';

  @override
  String get authVerificationErrorPinUnavailable =>
      '지금은 코드 입력을 사용할 수 없어요. 이메일의 링크를 탭하거나 다시 보내기로 새 코드를 받으세요.';

  @override
  String get shareSheetSave => '저장';

  @override
  String get shareSheetRemoveFromSaved => '저장 취소';

  @override
  String get shareSheetSaveToGallery => '갤러리에 저장';

  @override
  String get shareSheetSaveWithWatermark => '워터마크와 함께 저장';

  @override
  String get dmVideoUnavailable => '영상을 열지 못했어요';

  @override
  String get dmVideoSent => '영상을 보냈어요';

  @override
  String get dmVideoSendFailed => '영상을 보내지 못했어요';

  @override
  String get dmVideoSendConnectionLost => '보내는 중에 연결이 끊겼어요. 다시 시도해보세요.';

  @override
  String get dmDraftSendConnectionLost => '초안을 보내는 중에 연결이 끊겼어요. 다시 시도해보세요.';

  @override
  String get dmVideoSendServerError => '서버에 문제가 생겼어요. 잠시 후 다시 시도해보세요.';

  @override
  String get dmDraftSendServerError =>
      '초안을 보내는 중에 서버에 문제가 생겼어요. 잠시 후 다시 시도해보세요.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return '이 동영상은 너무 커서 보낼 수 없어요. ${maxMegabytes}MB 미만의 동영상을 선택하세요';
  }

  @override
  String get dmAttachClipFromLibrary => '보관함의 클립';

  @override
  String get dmAttachVideoFromGallery => '갤러리의 동영상';

  @override
  String get dmAttachDraftFromLibrary => '보관함의 초안';

  @override
  String get dmDraftPickerTitle => '초안 추가';

  @override
  String get dmComposerShowEmoji => '이모지 보기';

  @override
  String get dmComposerShowKeyboard => '키보드 보기';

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
  String get dmAttachRecordVideo => '동영상 촬영';

  @override
  String get dmComposerAttachmentVideo => '동영상';

  @override
  String get dmComposerAttachmentDraft => '초안';

  @override
  String get dmAttachSticker => '스티커 추가';

  @override
  String get dmSticker => '스티커';

  @override
  String dmStickerLabel(String name) {
    return '스티커: $name';
  }

  @override
  String get dmShareNoticeTitle => '보낸 건 상대방이 쓸 수 있어요';

  @override
  String get dmClipBadge => '클립';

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
  String get dmClipChecking => '이 클립이 Divine으로 촬영됐는지 확인하고 있어요…';

  @override
  String get dmClipNotVerified => 'Divine 카메라로 촬영된 것을 확인할 수 없어서 클립에 추가하지 않았어요.';

  @override
  String get dmClipCheckUnavailable => '지금은 이 클립을 확인할 수 없어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get dmPendingVideoWaiting => '대기 중…';

  @override
  String get dmPendingVideoPreparing => '준비 중…';

  @override
  String dmPendingVideoUploading(String percent) {
    return '업로드 중 $percent';
  }

  @override
  String get dmPendingVideoSending => '전송 중…';

  @override
  String get dmPendingVideoRemove => '삭제';

  @override
  String dmPendingVideoSemantics(String percent) {
    return '동영상 전송 중, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => '동영상을 보내지 못했어요';

  @override
  String get dmClipNotVerifiedWarning =>
      '이 클립이 Divine 카메라로 촬영된 것을 확인할 수 없어서 상대방이 자기 클립에 추가할 수 없어요.';

  @override
  String get dmClipSendAnyway => '그래도 보내기';

  @override
  String get dmClipNotVerifiedOutcome =>
      '클립 하나를 확인하지 못했어요. 채팅을 열어 그래도 보낼 수 있어요.';

  @override
  String get dmPendingClipNotVerifiedSemantics => '클립을 아직 보내지 않았어요';

  @override
  String get dmAttachReuseNotice =>
      '보낸 영상은 상대방이 자기 클립에 추가해서 게시할 수 있어요. 이때 회원님이 출처로 표시돼요.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '클립 $total개 중 $sent개를 보냈어요. 나머지는 보내지 못했어요.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => '영상 저장';

  @override
  String get shareSheetAddToClips => '클립에 추가';

  @override
  String get shareSheetNameClipTitle => '이 클립 이름 정하기';

  @override
  String get shareSheetNameClipSubtitle => '라이브러리에서 알아볼 수 있는 이름을 골라주세요.';

  @override
  String get shareSheetClipTitleLabel => '클립 제목';

  @override
  String get shareSheetSaveClip => '클립 저장';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '\"$title\"을(를) 클립에 저장했어요';
  }

  @override
  String get shareSheetUntitledClip => '제목 없는 클립';

  @override
  String get shareSheetAddToClipsFailed => '클립에 추가할 수 없어요';

  @override
  String get remixBlockedByCreator => '이 크리에이터는 리믹스를 허용하지 않아요.';

  @override
  String get remixConsentCheckFailed =>
      '이 영상을 리믹스할 수 있는지 확인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get remixStartFailed => '리믹스를 시작하지 못했어요. 다시 시도해 주세요.';

  @override
  String get remixNoCameraProofTitle => '카메라 증명이 없어요';

  @override
  String get remixNoCameraProofBody =>
      '이 영상이 Divine 카메라로 촬영됐다는 C2PA 증명을 찾지 못했어요. 증명이 없으면 리믹스하거나 클립에 추가할 수 없어요.';

  @override
  String get libraryClipNoCameraProof =>
      '이 클립이 Divine 카메라로 촬영됐다는 C2PA 증명을 찾지 못했어요. 증명이 없으면 사용할 수 없어요. 클립은 라이브러리에 그대로 있어요.';

  @override
  String get libraryClipsNoCameraProof =>
      '일부 클립이 Divine 카메라로 촬영됐다는 C2PA 증명을 찾지 못했어요. 해당 클립은 선택에서 제외했어요. 클립은 라이브러리에 그대로 있어요.';

  @override
  String get remixSettingSaveFailed => '리믹스 설정을 업데이트하지 못했어요. 다시 시도해 주세요.';

  @override
  String get remixSettingAllowTitle => '다른 사람이 내 영상을 리믹스하도록 허용';

  @override
  String get remixSettingAllowSubtitle => '다른 사람들이 내 영상을 자기 게시물의 클립으로 쓸 수 있어요.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return '$name님의 클립 사용';
  }

  @override
  String get metadataRemixAction => '리믹스';

  @override
  String get remixWebAppNudge => '리믹스는 Divine 앱에서 할 수 있어요.';

  @override
  String get remixWebGetTheApp => '앱 받기';

  @override
  String get metadataRemixesLabel => '리믹스';

  @override
  String get metadataReportRemix => '이 리믹스 신고';

  @override
  String get shareSheetAddToList => '리스트에 추가';

  @override
  String get shareSheetCopy => '복사';

  @override
  String get shareSheetShareVia => '다른 곳으로 공유';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => '이벤트 JSON';

  @override
  String get shareSheetEventId => '이벤트 ID';

  @override
  String get shareSheetMoreActions => '더 많은 작업';

  @override
  String get shareSheetCrosspost => '크로스 포스팅';

  @override
  String get crosspostSheetTitle => '이 영상 크로스 포스팅하기';

  @override
  String get crosspostSheetSubtitle => '연결된 플랫폼으로 보내요. 게시까지 몇 분 걸릴 수 있어요.';

  @override
  String get crosspostStarted => '백그라운드에서 다른 플랫폼에 게시 중입니다.';

  @override
  String get crosspostSubmit => '크로스 포스팅';

  @override
  String get crosspostStatusQueued => '대기 중';

  @override
  String get crosspostStatusUploading => '업로드 중';

  @override
  String get crosspostStatusProcessing => '처리 중';

  @override
  String get crosspostStatusPosted => '게시됨';

  @override
  String get crosspostStatusFailed => '실패';

  @override
  String get crosspostStatusSkipped => '건너뜀';

  @override
  String get crosspostStatusNeedsReauth => '재연결 필요';

  @override
  String get crosspostViewPost => '게시물 보기';

  @override
  String crosspostReconnectPrompt(String platform) {
    return '계속 게시하려면 크로스 포스팅 설정에서 $platform 계정을 다시 연결해주세요.';
  }

  @override
  String get crosspostReconnect => '다시 연결';

  @override
  String get crosspostErrorNotOwner => '내 영상만 크로스 포스팅할 수 있어요.';

  @override
  String get crosspostErrorNotEligible => '이 영상은 크로스 포스팅 대상이 아니에요.';

  @override
  String get crosspostErrorNotConnected => '해당 플랫폼이 연결되어 있지 않아요.';

  @override
  String get crosspostErrorUnauthorized => '계정을 다시 연결하고 다시 시도해주세요.';

  @override
  String get crosspostErrorNetwork => '크로스 포스팅 서버에 연결할 수 없어요. 잠시 후 다시 시도해주세요.';

  @override
  String get crosspostFailedGeneric => '크로스 포스팅에 실패했어요.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      '아직 작업 중이에요. 닫아도 괜찮아요 — 게시는 백그라운드에서 계속돼요.';

  @override
  String get crosspostDone => '완료';

  @override
  String get watermarkDownloadSavedToCameraRoll => '카메라 롤에 저장했어요';

  @override
  String get watermarkDownloadShare => '공유';

  @override
  String get watermarkDownloadDone => '완료';

  @override
  String get watermarkDownloadPhotosAccessNeeded => '사진 접근 권한이 필요해요';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      '영상을 저장하려면 설정에서 사진 접근을 허용해주세요.';

  @override
  String get watermarkDownloadOpenSettings => '설정 열기';

  @override
  String get watermarkDownloadNotNow => '다음에';

  @override
  String get watermarkDownloadFailed => '다운로드에 실패했어요';

  @override
  String get watermarkDownloadDismiss => '닫기';

  @override
  String get watermarkDownloadStageDownloading => '영상 다운로드 중';

  @override
  String get watermarkDownloadStageWatermarking => '워터마크 추가 중';

  @override
  String get watermarkDownloadStageSaving => '카메라 롤에 저장 중';

  @override
  String get watermarkDownloadStageDownloadingDesc => '네트워크에서 영상을 가져오는 중...';

  @override
  String get watermarkDownloadStageWatermarkingDesc => 'Divine 워터마크를 적용하는 중...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      '워터마크가 적용된 영상을 카메라 롤에 저장하는 중...';

  @override
  String get instagramStoryShareOpening => 'Instagram 여는 중';

  @override
  String get instagramStoryShareFailed => 'Instagram에 공유하지 못했어요';

  @override
  String get shareMenuBookmarks => '북마크';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return '팔로우 세트 $count개 사용 가능';
  }

  @override
  String get peopleListsAddToList => '목록에 추가';

  @override
  String get peopleListsEmptyTitle => '목록이 없습니다';

  @override
  String get peopleListsEmptySubtitle => '목록을 만들어 사람들을 그룹화하세요.';

  @override
  String get peopleListsNewListTitle => '새 목록';

  @override
  String get peopleListsRouteTitle => '사람 목록';

  @override
  String get peopleListsListNameLabel => '목록 이름';

  @override
  String get peopleListsListNameHint => '친한 친구들';

  @override
  String get peopleListsCreateButton => '만들기';

  @override
  String get peopleListsAddPeopleTitle => '사람 추가';

  @override
  String get peopleListsAddPeopleTooltip => '사람 추가';

  @override
  String get peopleListsAddPeopleSemanticLabel => '목록에 사람 추가';

  @override
  String get peopleListsListNotFoundTitle => '목록을 찾을 수 없음';

  @override
  String get peopleListsListNotFoundSubtitle => '목록을 찾을 수 없습니다. 삭제되었을 수 있습니다.';

  @override
  String get peopleListsListDeletedSubtitle => '이 목록은 삭제되었을 수 있습니다.';

  @override
  String get peopleListsNoPeopleTitle => '이 목록에 사람이 없습니다';

  @override
  String get peopleListsNoPeopleSubtitle => '시작하려면 사람을 추가하세요';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => '아직 동영상 없음';

  @override
  String get peopleListsNoVideosSubtitle => '목록 구성원의 동영상이 여기에 표시됩니다';

  @override
  String get peopleListsFailedToLoadVideos => '동영상을 불러오지 못했습니다';

  @override
  String get peopleListsVideoNotAvailable => '동영상을 사용할 수 없습니다';

  @override
  String get peopleListsErrorLoadingVideos => '동영상 불러오기 오류';

  @override
  String get peopleListsNoPeopleToAdd => '추가할 수 있는 사람이 없습니다.';

  @override
  String peopleListsAddToListName(String name) {
    return '$name에 추가';
  }

  @override
  String get peopleListsAddPeopleError => '사람을 불러올 수 없습니다. 다시 시도해 주세요.';

  @override
  String get peopleListsAddPeopleRetry => '다시 시도';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 목록에 포함',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '$name을(를) 삭제하시겠습니까?';
  }

  @override
  String get peopleListsRemoveConfirmBody => '이 목록에서 삭제됩니다.';

  @override
  String get peopleListsRemove => '삭제';

  @override
  String peopleListsRemovedFromList(String name) {
    return '목록에서 $name 삭제됨';
  }

  @override
  String get peopleListsUndo => '실행 취소';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return '$name의 프로필. 길게 눌러 삭제하세요.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return '$name의 프로필 보기';
  }

  @override
  String get shareMenuEditVideo => '영상 편집';

  @override
  String get shareMenuDeleteVideo => '영상 삭제';

  @override
  String shareMenuVideoCount(int count) {
    return '영상 $count개';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      '이 영상은 Divine에서 영구적으로 삭제됩니다. 다른 릴레이를 사용하는 타사 Nostr 클라이언트에는 계속 표시될 수 있어요.';

  @override
  String get shareMenuCancel => '취소';

  @override
  String get shareMenuDelete => '삭제';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      '삭제 준비가 아직 안 됐어요. 잠시 뒤에 다시 시도해요.';

  @override
  String get shareMenuDeleteFailedNotOwner => '내가 올린 영상만 삭제할 수 있어요.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated => '다시 로그인한 뒤 삭제를 시도해요.';

  @override
  String get shareMenuDeleteFailedCouldNotSign => '삭제 요청에 서명하지 못했어요. 다시 시도해요.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      '릴레이가 이 삭제 요청을 받아들이지 않았어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      '릴레이에 연결하지 못했어요. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      '삭제했어요. 모든 릴레이가 확인한 건 아니라서 다른 앱에는 아직 보일 수 있어요.';

  @override
  String get shareMenuDeleteFailedGeneric => '이 영상을 삭제하지 못했어요. 다시 시도해요.';

  @override
  String get shareMenuUpdate => '업데이트';

  @override
  String get shareMenuChangeCover => '커버 변경';

  @override
  String get shareMenuVideoUpdated => '영상을 업데이트했어요';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '공동 작업자 초대 $count개가 전송되지 않았습니다.',
      one: '공동 작업자 초대 1개가 전송되지 않았습니다.',
    );
    return '동영상이 업데이트되었지만 $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated => '다시 로그인한 다음 시도해보세요.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      '이 영상에는 재생 가능한 소스가 없어서 수정할 수 없어요.';

  @override
  String get videoUpdateErrorCouldNotSign => '업데이트에 서명하지 못했어요. 다시 시도해보세요.';

  @override
  String get videoUpdateErrorPublishRejected =>
      '릴레이가 업데이트를 받지 않았어요. 잠시 후 다시 시도해보세요.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      '이 영상이 다른 기기에서 변경되어 태그나 콜라보레이터가 너무 많아요. 다시 열어서 몇 개를 지워 주세요.';

  @override
  String get videoUpdateErrorGeneric => '이 영상을 업데이트하지 못했어요. 다시 시도해보세요.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => '영상을 삭제할까요?';

  @override
  String get shareMenuDeleteCleanupInProgress => '영상을 삭제하는 중…';

  @override
  String get shareMenuDeleteCleanupConfirmed => '영상을 삭제했어요.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      '영상을 삭제했어요. 모든 곳에서 사라질 때까지 시간이 조금 걸릴 수 있어요.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      '영상이 삭제되었어요. 일부 사본은 여전히 이용할 수 있을 수 있어요.';

  @override
  String get authSessionExpired => '세션이 만료됐어요. 다시 로그인해주세요.';

  @override
  String get authAccountRestoreFailed =>
      '이 기기에서 그 계정의 잠금을 해제하지 못했어요. 다시 로그인해 주세요.';

  @override
  String get authSignInFailed => '로그인에 실패했어요. 다시 시도해주세요.';

  @override
  String get webAuthNotSupportedSecureMode =>
      '보안 모드에서는 웹 인증을 지원하지 않아요. 안전한 키 관리를 위해 모바일 앱을 이용해주세요.';

  @override
  String get webAuthEnterBunkerUri => 'Bunker URI를 입력해주세요';

  @override
  String get webAuthConnectTitle => 'Divine에 연결';

  @override
  String get webAuthChooseMethod => '원하는 Nostr 인증 방법을 고르세요';

  @override
  String get webAuthBrowserExtension => '브라우저 확장';

  @override
  String get webAuthRecommended => '추천';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => '원격 서명자에 연결';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => '클립보드에서 붙여넣기';

  @override
  String get webAuthConnectToBunker => 'Bunker에 연결';

  @override
  String get webAuthNewToNostr => 'Nostr가 처음이세요?';

  @override
  String get webAuthNostrHelp =>
      '가장 쉽게 쓰는 방법은 Alby나 nos2x 같은 브라우저 확장을 설치하거나, 안전한 원격 서명을 위해 nsec bunker를 쓰는 거예요.';

  @override
  String get soundsTitle => '사운드';

  @override
  String get soundsSearchHint => '사운드 검색...';

  @override
  String get soundsSearchResults => '검색 결과';

  @override
  String get soundsNoSoundsFound => '사운드를 찾을 수 없어요';

  @override
  String get soundsNoSoundsFoundDescription => '다른 검색어로 시도해 보세요';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사운드 $count개를 찾았어요',
      zero: '사운드를 찾을 수 없어요',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => '사운드에 저장됨';

  @override
  String get soundsAlreadySavedToLibrary => '이미 사운드에 있음';

  @override
  String get soundsSavedEmptyTitle => '저장된 사운드가 아직 없음';

  @override
  String get soundsSavedEmptyDescription => '동영상의 사운드를 열고 저장을 탭하면 여기에 보관돼요.';

  @override
  String get soundsAddSound => '사운드 추가';

  @override
  String get soundsAddSoundHint => '파일을 가져오거나 직접 녹음해요';

  @override
  String get soundsAddSharePublicly => '공개로 공유';

  @override
  String get soundsAddPromptDescription =>
      '오디오 파일을 고르거나 사운드를 녹음해 주세요. 내 사운드에 비공개로 두거나, Divine의 누구나 쓸 수 있게 공유할 수 있어요.';

  @override
  String get soundsRecordAction => '사운드 녹음';

  @override
  String get soundsRecordAgainAction => '다시 녹음';

  @override
  String soundsRecordingTitle(String dateTime) {
    return '녹음 $dateTime';
  }

  @override
  String get soundsRecordPermissionBody => '사운드를 녹음하려면 마이크 접근을 허용해 주세요.';

  @override
  String get soundsRecordFailed => '녹음하지 못했어요. 다시 시도해 주세요.';

  @override
  String get soundsShareTitleRequiredHint => '공유하려면 사운드 제목을 입력해 주세요.';

  @override
  String get soundsShareCoverLabel => '커버';

  @override
  String get soundsShareCoverDescription =>
      '선택 사항이에요. 사운드를 고를 때 내 사운드 옆에 표시돼요.';

  @override
  String get soundsShareCoverAdd => '커버 추가';

  @override
  String get soundsShareCoverReplace => '교체';

  @override
  String get soundsShareCoverRemove => '커버 삭제';

  @override
  String get soundsShareCoverSheetTitle => '사운드 커버';

  @override
  String get soundsImportUnsupportedFormat =>
      '지원하지 않는 파일 형식이에요. MP3, M4A, AAC, WAV, FLAC 파일을 골라 주세요.';

  @override
  String get soundsImportUnreadable => '그 오디오 파일을 읽을 수 없어요.';

  @override
  String get soundsAddSilent => '이 사운드에는 들리는 소리가 없어서 추가할 수 없어요.';

  @override
  String get soundsImportAccountChanged => '계정을 바꿔서 이 사운드는 추가되지 않았어요.';

  @override
  String get soundsRemoveSavedSound => '사운드 제거';

  @override
  String get savedSoundSaveAction => '저장';

  @override
  String get savedSoundPausePreviewAction => '미리듣기 일시정지';

  @override
  String get savedSoundResumePreviewAction => '미리듣기 재개';

  @override
  String get savedSoundDetailsSheetTitle => '사운드 정보';

  @override
  String get savedSoundRemoveConfirmTitle => '이 사운드를 삭제할까요?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      '라이브러리에서 사라지지만, 이 사운드를 쓴 영상에서 언제든 다시 저장할 수 있어요.';

  @override
  String get soundsRemovedFromLibrary => '사운드에서 제거됨';

  @override
  String get soundsSaveFailed => '해당 사운드를 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get soundsRemoveFailed => '해당 사운드를 삭제하지 못했어요. 다시 시도해 주세요.';

  @override
  String get soundSyncStatusFailed => '사운드를 동기화하지 못했어요. 다시 시도할게요.';

  @override
  String get soundSyncStatusLocked => '이 기기에서는 동기화된 라이브러리를 열 수 없어요.';

  @override
  String get profileTitle => '프로필';

  @override
  String get profileMoreOptions => '더 보기';

  @override
  String profileBlockedUser(String name) {
    return '$name님을 차단했어요';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$name님 차단을 해제했어요';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$name님 팔로우를 해제했어요';
  }

  @override
  String get profileVideosLoadFailedTitle => '내 영상을 불러오지 못했어요';

  @override
  String get profileVideosLoadFailedOtherTitle => '영상을 불러오지 못했어요';

  @override
  String get profileVideosLoadFailedSubtitle => '연결을 확인하고 다시 시도해 주세요.';

  @override
  String get profileVideosLoadFailedRetry => '다시 시도';

  @override
  String get profileFeedLoadMoreError => '영상을 더 불러오지 못했어요. 당겨서 새로고침하세요.';

  @override
  String get notificationsTabAll => '전체';

  @override
  String get notificationsTabLikes => '좋아요';

  @override
  String get notificationsTabComments => '댓글';

  @override
  String get notificationsTabFollows => '팔로우';

  @override
  String get notificationsTabReposts => '리포스트';

  @override
  String get notificationsFailedToLoad => '알림을 불러오지 못했어요';

  @override
  String get notificationsRetry => '다시 시도';

  @override
  String get notificationsRefreshError => '새로고침 실패 — 보유 중인 알림을 표시합니다';

  @override
  String get notificationsUnreadPrefix => '읽지 않은 알림';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '읽지 않은 알림 $count개',
      one: '읽지 않은 알림 1개',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return '$displayName님의 프로필 보기';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => '프로필 보기';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return '$title 동영상 썸네일';
  }

  @override
  String get notificationsVideoThumbnail => '동영상 썸네일';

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
  String get notificationsVideoUnavailable => '영상을 사용할 수 없어요';

  @override
  String get feedFailedToLoadVideos => '영상을 불러오지 못했어요';

  @override
  String get feedRetry => '다시 시도';

  @override
  String get feedNoFollowedUsers => '팔로우한 사용자가 없어요.\n누군가를 팔로우하면 여기에 영상이 표시돼요.';

  @override
  String get feedModeForYou => '추천';

  @override
  String get feedModeNew => '최신';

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
  String get feedModeFollowing => '팔로잉';

  @override
  String get feedModeClassics => '클래식';

  @override
  String feedModeSemanticLabel(String label) {
    return '피드 모드: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return '동영상 작성자: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => '작성자 프로필 사진';

  @override
  String get userAvatarLabel => '프로필 사진';

  @override
  String userAvatarNamedLabel(String name) {
    return '$name님의 프로필 사진';
  }

  @override
  String get feedFilteredTitle => '표시할 영상이 없어요';

  @override
  String get feedHiddenCamera =>
      '카메라로 촬영한 것이 확인된 영상만 표시하도록 설정돼 있어요. 이 영상들은 카메라로 촬영했는지 확인할 수 없었어요.';

  @override
  String get feedHiddenHost =>
      'Divine이 호스팅하는 영상만 표시하도록 설정돼 있어요. 이 영상들은 다른 곳에서 호스팅해요.';

  @override
  String get feedHiddenShape => '정사각형 영상만 표시하도록 설정돼 있어요. 이 영상들은 모양이 달라요.';

  @override
  String get feedHiddenLabels => '콘텐츠 및 안전 필터가 이 피드의 영상을 숨겼어요.';

  @override
  String get feedHiddenBlocked => '차단이나 뮤트 설정으로 숨겨진 영상이 있어요.';

  @override
  String get feedHiddenUnavailable =>
      '이 영상들은 더 이상 볼 수 없거나 이 기기에서 재생할 수 없어요. 다른 피드를 확인해 보세요.';

  @override
  String get feedReviewSettings => '설정 확인';

  @override
  String get feedForYouEmpty =>
      '추천 피드가 비어 있어요.\n동영상을 탐색하고 크리에이터를 팔로우해 피드를 만들어보세요.';

  @override
  String get feedFollowingNothingNew =>
      '팔로우한 사람들의 새 동영상이 없어요.\n마음에 드는 크리에이터를 더 찾아 팔로우해 보세요.';

  @override
  String get feedFollowingAllSeen => '모두 확인했어요.\n팔로우한 사람들의 동영상을 모두 봤어요.';

  @override
  String get feedFollowingShowSeen => '다시 보기';

  @override
  String get feedLatestEmpty => '아직 새로운 동영상이 없어요.\n잠시 후 다시 확인해 주세요.';

  @override
  String get feedClassicEmpty => '아직 클래식 동영상이 없어요.\n잠시 후 다시 확인해 주세요.';

  @override
  String get feedExploreVideos => '영상 둘러보기';

  @override
  String get feedLoadingMore => '영상을 더 불러오는 중…';

  @override
  String get feedRefreshed => '피드를 새로고침했어요';

  @override
  String get uploadUploadingVideo => '영상 업로드 중';

  @override
  String get postPublishConfirmationTitle => '프로필에 게시했어요';

  @override
  String get postPublishConfirmationView => '보기';

  @override
  String get postPublishConfirmationShare => '공유';

  @override
  String get postPublishConfirmationThumbnailLabel => '방금 게시한 영상의 썸네일';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return '이 루프를 $platforms에도 보낼까요?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return '한 번 올리고 $platform에도 나타나요.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return '$platforms에 자동으로 올라가요.';
  }

  @override
  String get userSearchNoResults => '사용자를 찾을 수 없어요';

  @override
  String get userPickerFilterByNameHint => '이름으로 필터링...';

  @override
  String get userPickerSearchByNameHint => '이름으로 검색...';

  @override
  String get userPickerClearSearchSemantics => '검색 지우기';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name 이미 추가됨';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '$name 선택';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '$name 제거';
  }

  @override
  String get userPickerEmptyFollowListTitle => '네 크루는 밖에 있어';

  @override
  String get userPickerEmptyFollowListBody =>
      '잘 맞는 사람들을 팔로우해 보세요. 서로 팔로우하면 함께 협업할 수 있어요.';

  @override
  String get userPickerGoBack => '뒤로 가기';

  @override
  String get userPickerTypeNameToSearch => '검색할 이름을 입력하세요';

  @override
  String get userPickerUnavailable => '사용자 검색을 사용할 수 없습니다. 나중에 다시 시도해 주세요.';

  @override
  String get userPickerSearchFailedTryAgain => '검색에 실패했어요. 다시 시도해 주세요.';

  @override
  String get forgotPasswordTitle => '비밀번호 재설정';

  @override
  String get forgotPasswordDescription => '이메일 주소를 입력하면 비밀번호 재설정 링크를 보내드려요.';

  @override
  String get forgotPasswordEmailLabel => '이메일 주소';

  @override
  String get forgotPasswordCancel => '취소';

  @override
  String get forgotPasswordSendLink => '재설정 링크 이메일 보내기';

  @override
  String get ageVerificationContentWarning => '콘텐츠 경고';

  @override
  String get ageVerificationTitle => '연령 확인';

  @override
  String get ageVerificationAdultDescription =>
      '이 콘텐츠는 성인용 자료를 포함할 가능성이 있어 플래그가 지정됐어요. 시청하려면 만 18세 이상이어야 해요.';

  @override
  String get ageVerificationCreationDescription =>
      '카메라를 사용하고 콘텐츠를 만들려면 만 16세 이상이어야 해요.';

  @override
  String get ageVerificationAdultQuestion => '만 18세 이상이신가요?';

  @override
  String get ageVerificationCreationQuestion => '만 16세 이상이신가요?';

  @override
  String get ageVerificationNo => '아니요';

  @override
  String get ageVerificationYes => '네';

  @override
  String get navHome => '홈';

  @override
  String get navExplore => '둘러보기';

  @override
  String get navInbox => '받은편지함';

  @override
  String get navProfile => '프로필';

  @override
  String get navProfileLongPressHint => '버그 신고';

  @override
  String get navMyProfile => '내 프로필';

  @override
  String get navNotifications => '알림';

  @override
  String get navOpenCamera => '카메라 열기';

  @override
  String get navExploreClassics => '클래식';

  @override
  String get navExploreTrending => '인기';

  @override
  String get navExploreForYou => '추천';

  @override
  String get navExploreLists => '목록';

  @override
  String get routeErrorTitle => '오류';

  @override
  String get routeInvalidHashtag => '잘못된 해시태그예요';

  @override
  String get routeInvalidConversationId => '잘못된 대화 ID예요';

  @override
  String get routeInvalidRequestId => '잘못된 요청 ID예요';

  @override
  String get routeInvalidListId => '잘못된 목록 ID예요';

  @override
  String get routeInvalidUserId => '잘못된 사용자 ID예요';

  @override
  String get routeInvalidVideoId => '잘못된 영상 ID예요';

  @override
  String get routeInvalidSoundId => '잘못된 사운드 ID예요';

  @override
  String get routeInvalidQuestion => '잘못된 질문 링크예요';

  @override
  String get routeInvalidCategory => '잘못된 카테고리예요';

  @override
  String get routeNoVideosToDisplay => '표시할 영상이 없어요';

  @override
  String get routeGoHome => '홈으로 가기';

  @override
  String get routeInvalidProfileId => '잘못된 프로필 ID예요';

  @override
  String get routeUnknownPath => '앱에 없는 화면이에요.';

  @override
  String get routeDefaultListName => '목록';

  @override
  String get supportTitle => '지원 센터';

  @override
  String get supportContactSupport => '지원팀 문의';

  @override
  String get supportAppealEmailSubject => '계정 이의 신청';

  @override
  String get supportAppealEmailBody =>
      '제 계정에 대한 결정을 다시 검토해 주세요.\n\n사용자명 (선택)\n\n어떤 일이 있었는지';

  @override
  String get supportContactSupportSubtitle => '대화를 시작하거나 이전 메시지를 확인해요';

  @override
  String get supportReportBug => '버그 신고';

  @override
  String get supportReportBugSubtitle => '앱의 기술적 문제';

  @override
  String get supportRequestFeature => '기능 요청';

  @override
  String get supportRequestFeatureSubtitle => '개선이나 새로운 기능을 제안해요';

  @override
  String get supportSaveLogs => '로그 저장';

  @override
  String get supportSaveLogsSubtitle => '수동 전송을 위해 로그를 파일로 내보내요';

  @override
  String get supportClearLogs => '로그 지우기';

  @override
  String get supportClearLogsSubtitle => '기록한 로그를 지우고 새로 시작해요';

  @override
  String get supportClearLogsConfirmTitle => '기록한 로그를 지울까요?';

  @override
  String get supportClearLogsConfirmButton => '지우기';

  @override
  String get supportLogsCleared => '로그를 지웠어요';

  @override
  String get supportFaq => '자주 묻는 질문';

  @override
  String get supportFaqSubtitle => '일반적인 질문과 답변';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle => '부모와 청소년이 건강한 온라인 습관을 기르도록 돕기';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => '연령에 따라 계정을 다루는 방식';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => '검증과 진위 확인에 대해 알아보세요';

  @override
  String get supportLoginRequired => '지원팀에 문의하려면 로그인해 주세요';

  @override
  String get supportExportingLogs => '로그 내보내는 중...';

  @override
  String get supportExportLogsFailed => '로그 내보내기에 실패했어요';

  @override
  String get supportNoLogsToExport =>
      '아직 로그가 없어요. 앱을 실행할 때마다 새로 기록해요. 문제를 재현한 다음 앱을 재시작하지 말고 여기로 돌아와 주세요.';

  @override
  String get supportExportLogsUnconfirmed =>
      '로그를 공유할 앱에 전달했어요. 공유한 앱을 확인해 주세요.';

  @override
  String supportLogsSavedTo(String path) {
    return '$path에 로그 저장됨';
  }

  @override
  String get supportRevealLogsAction => '폴더에서 보기';

  @override
  String get supportCouldNotOpenMessages => '지원 메시지를 열 수 없어요';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageName을(를) 열 수 없어요';
  }

  @override
  String get reportWhyReporting => '이 콘텐츠를 왜 신고하시나요?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine은 24시간 이내에 신고된 콘텐츠를 조치하여 콘텐츠를 삭제하고 문제가 된 콘텐츠를 제공한 사용자를 퇴출해요.';

  @override
  String get reportPrivateNotice =>
      '이 신고는 비공개로 Divine 검수팀에 전달돼요. 공개적으로 게시되지 않아요.';

  @override
  String get reportIncludeMessageTitle => '이 메시지 포함하기';

  @override
  String get reportIncludeMessageDescription =>
      'Divine 검수팀이 이 메시지를 보게 돼요. 비공개로 유지되고, 공개적으로 게시되지 않아요.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return '이 메시지는 너무 길어서 포함할 수 없어요. ‘$optionTitle’ 체크를 해제하고 다시 시도해 주세요.';
  }

  @override
  String get reportDetailsTooLong => '자세한 내용이 너무 길어서 보낼 수 없어요. 줄여서 다시 시도해 주세요.';

  @override
  String get reportBlockUser => '이 사용자 차단';

  @override
  String get reportCancel => '취소';

  @override
  String get reportSubmit => '신고';

  @override
  String get reportSelectReason => '이 콘텐츠를 신고하는 이유를 선택해 주세요';

  @override
  String get reportOtherRequiresDetails => '‘기타’를 선택했다면 문제를 설명해 주세요';

  @override
  String get reportDetailsRequired => '문제를 설명해 주세요';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      '텍스트만 입력할 수 있습니다. 여기에는 사진이나 GIF를 첨부할 수 없습니다.';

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
  String get reportReasonSpam => '스팸 또는 원치 않는 콘텐츠';

  @override
  String get reportReasonSpamSubtitle => '원치 않거나 반복되는 콘텐츠';

  @override
  String get reportReasonImpersonation => '사칭';

  @override
  String get reportReasonImpersonationSubtitle => '다른 사람인 척하는 계정';

  @override
  String get reportReasonHarassment => '괴롭힘, 따돌림, 협박';

  @override
  String get reportReasonHarassmentSubtitle => '유해하고 원치 않는 답글 또는 멘션';

  @override
  String get reportReasonViolence => '폭력적이거나 극단적인 콘텐츠';

  @override
  String get reportReasonViolenceSubtitle => '폭력적, 극단적 또는 유해한 콘텐츠';

  @override
  String get reportReasonSexualContent => '성적이거나 성인용 콘텐츠';

  @override
  String get reportReasonSexualContentSubtitle => '노출, 포르노 또는 노골적인 콘텐츠';

  @override
  String get reportReasonCopyright => '저작권 침해';

  @override
  String get reportReasonCopyrightSubtitle => '지적 재산권의 무단 사용';

  @override
  String get reportReasonFalseInfo => '허위 정보';

  @override
  String get reportReasonFalseInfoSubtitle => '오해의 소지가 있거나 허위 주장';

  @override
  String get reportReasonChildSafety => '아동 안전 위반';

  @override
  String get reportReasonChildSafetySubtitle => '미성년자 안전에 대한 전반적인 우려';

  @override
  String get reportReasonCsam => '아동 성적 학대';

  @override
  String get reportReasonCsamSubtitle => '미성년자에 대한 성적 학대를 묘사한 콘텐츠';

  @override
  String get reportReasonUnderageUser => '사용자가 16세 미만으로 보임';

  @override
  String get reportReasonUnderageUserSubtitle => '계정 소유자가 미성년자로 보여요';

  @override
  String get reportReasonAiGenerated => 'AI 생성 콘텐츠';

  @override
  String get reportReasonAiGeneratedSubtitle => 'AI 생성으로 의심되는 콘텐츠';

  @override
  String get reportReasonOther => '기타 정책 위반';

  @override
  String get reportReasonOtherSubtitle => '위에 나열되지 않은 위반';

  @override
  String get reportFailed => '콘텐츠 신고에 실패했어요. 다시 시도해보세요.';

  @override
  String get reportReceivedTitle => '신고가 저장됐어요';

  @override
  String get reportReceivedThankYou => 'Divine을 안전하게 지키는 데 도움을 주셔서 감사해요.';

  @override
  String get reportReceivedReviewNotice =>
      '인터넷에 연결되면 자동으로 보낼게요. 저희 팀이 신고를 검토하고 적절한 조치를 취할 거예요. 다이렉트 메시지로 업데이트를 받을 수 있어요.';

  @override
  String get reportContactModeration => '조절 팀에 메시지 보내기';

  @override
  String get reportLearnMoreAt => '자세한 내용은';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => '닫기';

  @override
  String listVideoCount(int count) {
    return '영상 $count개';
  }

  @override
  String listByAuthor(String name) {
    return '작성자: $name';
  }

  @override
  String get listDone => '완료';

  @override
  String get listErrorLoading => '목록을 불러오는 중 오류 발생';

  @override
  String get listCreateNewList => '새 목록 만들기';

  @override
  String get listTypeSheetTitle => '새 목록';

  @override
  String get listTypeVideoList => '동영상 목록';

  @override
  String get listTypePeopleList => '사람 목록';

  @override
  String get listNewPeopleList => '새 사람 목록';

  @override
  String get listNameLabel => '목록 이름';

  @override
  String get listDescriptionLabel => '설명 (선택)';

  @override
  String get listPrivateListSubtitle =>
      '동영상은 비공개로 유지돼요. 이름, 설명, 태그, 커버는 계속 보여요.';

  @override
  String get listVisibilityPublic => '공개';

  @override
  String get listVisibilityPrivate => '비공개';

  @override
  String get profileListsEmpty => '아직 목록이 없어요. 함께 모아 두고 싶은 루프로 하나 만들어 보세요.';

  @override
  String get seriesCoverLabel => '커버';

  @override
  String get seriesCoverPickerTitle => '커버 선택';

  @override
  String get seriesEditInfoAction => '시리즈 정보 편집';

  @override
  String get seriesNameLabel => '시리즈 이름';

  @override
  String get seriesMakePublicSubtitle => '다른 사람도 이 시리즈를 볼 수 있어요';

  @override
  String get seriesSaveVideoAction => '영상 하나로 저장';

  @override
  String get seriesSaveVideoBody => '모든 에피소드를 이어서 영상 하나로 만들어요.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return '지금은 에피소드 $total개 중 $available개만 이용할 수 있어요. 나머지는 영상에 들어가지 않아요.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return '에피소드 다운로드 중: $done/$total';
  }

  @override
  String get seriesSaveVideoJoining => '에피소드를 이어 붙이는 중';

  @override
  String get seriesSaveVideoKeepOpen => '끝날 때까지 Divine을 열어 두세요.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      '에피소드를 모두 다운로드하지 못했어요. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get seriesSaveVideoFailed => '시리즈를 영상 하나로 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get seriesEditVideoAction => '저장하기 전에 편집';

  @override
  String get seriesEditVideoPreparing => '에피소드를 준비하는 중';

  @override
  String get seriesEditVideoFailed => '시리즈를 편집기에서 열지 못했어요. 다시 시도해 주세요.';

  @override
  String get seriesDeleteAction => '시리즈 삭제';

  @override
  String get seriesDeleteConfirmTitle => '시리즈를 삭제할까요?';

  @override
  String get seriesDeleteConfirmBody => '릴레이에서 시리즈를 지워요. 시리즈에 있는 영상은 삭제되지 않아요.';

  @override
  String get seriesDeleteFailed => '시리즈를 삭제하지 못했어요';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      '저장하면 선택한 커버가 사라져요. 에피소드 목록은 나만 볼 수 있어요. 이름, 설명, 태그는 계속 보여요.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      '저장하면 선택한 커버가 사라져요. 에피소드 목록이 암호화돼서 나만 볼 수 있어요. 이름, 설명, 태그는 계속 보이고, 이미 공유한 사본은 남아 있을 수 있어요.';

  @override
  String get seriesEditTitle => '시리즈 편집';

  @override
  String get listEditTitle => '목록 편집';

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
  String get listShareButton => '공유';

  @override
  String get listManageButton => '관리';

  @override
  String get peopleListsManagePeopleButton => '사람 관리';

  @override
  String get listShareFailed => '이 목록을 공유하지 못했어요. 다시 시도해 주세요.';

  @override
  String get listSave => '저장';

  @override
  String get listContinue => '계속';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => '이 목록을 업데이트하지 못했어요. 다시 시도해 주세요.';

  @override
  String get listMakePrivateTitle => '이 목록을 비공개로 바꿀까요?';

  @override
  String get listMakePrivateWarning =>
      '동영상이 암호화돼서 나만 볼 수 있어요. 이름, 설명, 태그, 커버는 계속 보이고, 이미 공유한 사본은 남아 있을 수 있어요.';

  @override
  String get listMakePublicTitle => '이 목록을 공개로 바꿀까요?';

  @override
  String get listMakePublicWarning => '링크가 있는 사람은 누구나 이 목록과 동영상을 볼 수 있어요.';

  @override
  String listShareSubject(String name) {
    return 'Divine의 $name';
  }

  @override
  String get listCreate => '만들기';

  @override
  String get listCreateFailed => '목록 만들기에 실패했어요';

  @override
  String get keyManagementTitle => 'Nostr 키';

  @override
  String get keyManagementWhatAreKeys => 'Nostr 키란 무엇인가요?';

  @override
  String get keyManagementExplanation =>
      'Nostr 신원은 암호학적 키 쌍이에요:\n\n• 공개 키(npub)는 사용자 이름 같아요 - 자유롭게 공유하세요\n• 개인 키(nsec)는 비밀번호 같아요 - 비밀로 유지하세요!\n\nnsec으로 어떤 Nostr 앱에서든 계정에 접근할 수 있어요.';

  @override
  String get keyManagementImportTitle => '기존 키 가져오기';

  @override
  String get keyManagementImportSubtitle =>
      '이미 Nostr 계정이 있으신가요? 여기에서 접근하려면 개인 키(nsec)를 붙여넣으세요.';

  @override
  String get keyManagementImportButton => '키 가져오기';

  @override
  String get keyManagementImportWarning => '현재 키가 대체돼요!';

  @override
  String get keyManagementBackupTitle => '키 백업';

  @override
  String get keyManagementBackupSubtitle =>
      '다른 Nostr 앱에서 계정을 사용하려면 개인 키(nsec)를 저장해요.';

  @override
  String get keyManagementCopyNsec => '내 개인 키(nsec) 복사';

  @override
  String get keyManagementNeverShare => 'nsec을 절대 다른 사람과 공유하지 마세요!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      '키는 이 기기가 아니라 Divine 로그인 서비스에 보관되어 있습니다. 비밀번호를 확인하면 가져올 수 있습니다.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      '키는 Divine 로그인 서비스가 보관합니다. 계정 비밀번호를 입력하면 가져옵니다.';

  @override
  String get keyManagementKeycastCopyKey => '키 복사';

  @override
  String get keyManagementKeycastCopyBlocked =>
      '기기가 복사를 차단해서 키가 클립보드에 저장되지 않았어요.';

  @override
  String get keyManagementKeycastWrongPassword => '비밀번호가 일치하지 않습니다. 다시 시도하세요.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      '시도가 너무 많아요. 이 창을 닫고 다시 시작해 주세요.';

  @override
  String get keyManagementKeycastRateLimited =>
      '키 요청이 너무 많아요. 몇 분 기다렸다가 다시 시도해 주세요.';

  @override
  String get keyManagementKeycastSignInAgain =>
      '세션이 만료되었습니다. 키를 복사하려면 다시 로그인하세요.';

  @override
  String get keyManagementKeycastEmailUnverified => '키를 복사하기 전에 이메일 주소를 인증하세요.';

  @override
  String get keyManagementKeycastDenied =>
      '이 계정의 키는 Divine이 관리하므로 여기에서 복사할 수 없습니다.';

  @override
  String get keyManagementKeycastNoKey => '이 계정에 등록된 키가 없어요.';

  @override
  String get keyManagementKeycastGenericFailure =>
      '로그인 서비스에 연결할 수 없었어요. 다시 시도해보세요.';

  @override
  String get keyManagementRestrictedTitle => '키는 Divine이 관리합니다';

  @override
  String get keyManagementRestrictedBody =>
      '계정을 안전하게 지키기 위해 키 백업과 다른 키 가져오기는 여기서 제공하지 않아요.';

  @override
  String get keyManagementPasteKey => '개인 키를 붙여넣어 주세요';

  @override
  String get keyManagementInvalidFormat => '잘못된 키 형식이에요. \"nsec1\"로 시작해야 해요';

  @override
  String get keyManagementConfirmImportTitle => '이 키를 가져올까요?';

  @override
  String get keyManagementConfirmImportBody =>
      '현재 신원이 가져온 신원으로 대체돼요.\n\n먼저 백업하지 않으면 현재 키를 잃을 수 있어요.';

  @override
  String get keyManagementImportConfirm => '가져오기';

  @override
  String get keyManagementImportSuccess => '키를 성공적으로 가져왔어요!';

  @override
  String get keyManagementImportFailed => '키 가져오기에 실패했어요. 다시 시도해보세요.';

  @override
  String get keyManagementExportSuccess =>
      '개인 키를 클립보드에 복사했어요!\n\n안전한 곳에 보관하세요.';

  @override
  String get keyManagementExportFailed => '키 내보내기에 실패했어요. 다시 시도해보세요.';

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
  String get keyManagementYourPublicKeyLabel => '공개 키 (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => '공개 키 복사';

  @override
  String get keyManagementPublicKeyCopied => '공개 키를 복사했어요';

  @override
  String get saveOriginalSavedToCameraRoll => '카메라 롤에 저장했어요';

  @override
  String get saveOriginalShare => '공유';

  @override
  String get saveOriginalDone => '완료';

  @override
  String get saveOriginalPhotosAccessNeeded => '사진 접근 권한이 필요해요';

  @override
  String get saveOriginalPhotosAccessMessage =>
      '영상을 저장하려면 설정에서 사진 접근을 허용해 주세요.';

  @override
  String get saveOriginalOpenSettings => '설정 열기';

  @override
  String get saveOriginalNotNow => '나중에';

  @override
  String get saveOriginalDownloadFailed => '다운로드 실패';

  @override
  String get saveOriginalDismiss => '닫기';

  @override
  String get saveOriginalDownloadingVideo => '영상 다운로드 중';

  @override
  String get saveOriginalSavingToCameraRoll => '카메라 롤에 저장 중';

  @override
  String get saveOriginalFetchingVideo => '네트워크에서 영상을 가져오는 중...';

  @override
  String get saveOriginalSavingVideo => '원본 영상을 카메라 롤에 저장하는 중...';

  @override
  String get soundTitle => '사운드';

  @override
  String get soundOriginalSound => '원본 사운드';

  @override
  String get soundSourceVideo => '원본 영상';

  @override
  String get soundNoVideosYet => '아직 영상이 없어요';

  @override
  String get soundBeFirstToUse => '이 사운드를 처음으로 사용해 보세요!';

  @override
  String get soundFailedToLoadVideos => '영상을 불러오지 못했어요';

  @override
  String get soundRetry => '다시 시도';

  @override
  String get soundVideosUnavailable => '영상을 사용할 수 없어요';

  @override
  String get soundCouldNotLoadDetails => '영상 세부 정보를 불러올 수 없어요';

  @override
  String get soundPreview => '미리 듣기';

  @override
  String get soundStop => '정지';

  @override
  String get soundUseSound => '사운드 사용';

  @override
  String get soundNoVideoCount => '아직 영상이 없어요';

  @override
  String get soundOneVideo => '영상 1개';

  @override
  String soundVideoCount(int count) {
    return '영상 $count개';
  }

  @override
  String get soundUnableToPreview => '사운드를 미리 들을 수 없어요 - 오디오가 없어요';

  @override
  String get soundPreviewFailed => '미리 듣기를 재생하지 못했어요. 다시 시도해보세요.';

  @override
  String get soundViewSource => '원본 보기';

  @override
  String get soundCreditEdited => '편집됨';

  @override
  String get soundCloseTooltip => '닫기';

  @override
  String get legalTitle => '법적 고지';

  @override
  String get legalTermsOfService => '서비스 약관';

  @override
  String get legalTermsOfServiceSubtitle => '사용 약관과 조건';

  @override
  String get legalPrivacyPolicy => '개인정보 처리방침';

  @override
  String get legalPrivacyPolicySubtitle => '데이터 처리 방식';

  @override
  String get legalSafetyStandards => '안전 기준';

  @override
  String get legalSafetyStandardsSubtitle => '커뮤니티 가이드라인과 안전';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => '저작권 및 삭제 정책';

  @override
  String get legalOpenSourceLicenses => '오픈 소스 라이선스';

  @override
  String get legalOpenSourceLicensesSubtitle => '서드파티 패키지 저작자 표시';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageName을(를) 열 수 없어요';
  }

  @override
  String get categoryAction => '액션';

  @override
  String get categoryAdventure => '모험';

  @override
  String get categoryAnimals => '동물';

  @override
  String get categoryAnimation => '애니메이션';

  @override
  String get categoryArchitecture => '건축';

  @override
  String get categoryArt => '예술';

  @override
  String get categoryAutomotive => '자동차';

  @override
  String get categoryAwardShow => '시상식';

  @override
  String get categoryAwards => '수상';

  @override
  String get categoryBaseball => '야구';

  @override
  String get categoryBasketball => '농구';

  @override
  String get categoryBeauty => '뷰티';

  @override
  String get categoryBeverage => '음료';

  @override
  String get categoryCars => '자동차';

  @override
  String get categoryCelebration => '축하';

  @override
  String get categoryCelebrities => '연예인';

  @override
  String get categoryCelebrity => '셀럽';

  @override
  String get categoryCityscape => '도시 풍경';

  @override
  String get categoryComedy => '코미디';

  @override
  String get categoryConcert => '콘서트';

  @override
  String get categoryCooking => '요리';

  @override
  String get categoryCostume => '코스튬';

  @override
  String get categoryCrafts => '공예';

  @override
  String get categoryCrime => '범죄';

  @override
  String get categoryCulture => '문화';

  @override
  String get categoryDance => '댄스';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => '드라마';

  @override
  String get categoryEducation => '교육';

  @override
  String get categoryEmotional => '감동';

  @override
  String get categoryEmotions => '감정';

  @override
  String get categoryEntertainment => '엔터테인먼트';

  @override
  String get categoryEvent => '이벤트';

  @override
  String get categoryFamily => '가족';

  @override
  String get categoryFans => '팬';

  @override
  String get categoryFantasy => '판타지';

  @override
  String get categoryFashion => '패션';

  @override
  String get categoryFestival => '축제';

  @override
  String get categoryFilm => '영화';

  @override
  String get categoryFitness => '피트니스';

  @override
  String get categoryFood => '음식';

  @override
  String get categoryFootball => '미식축구';

  @override
  String get categoryFurniture => '가구';

  @override
  String get categoryGaming => '게임';

  @override
  String get categoryGolf => '골프';

  @override
  String get categoryGrooming => '그루밍';

  @override
  String get categoryGuitar => '기타';

  @override
  String get categoryHalloween => '할로윈';

  @override
  String get categoryHealth => '건강';

  @override
  String get categoryHockey => '하키';

  @override
  String get categoryHoliday => '휴일';

  @override
  String get categoryHome => '홈';

  @override
  String get categoryHomeImprovement => '홈 리모델링';

  @override
  String get categoryHorror => '호러';

  @override
  String get categoryHospital => '병원';

  @override
  String get categoryHumor => '유머';

  @override
  String get categoryInteriorDesign => '인테리어';

  @override
  String get categoryInterview => '인터뷰';

  @override
  String get categoryKids => '키즈';

  @override
  String get categoryLifestyle => '라이프스타일';

  @override
  String get categoryMagic => '마술';

  @override
  String get categoryMakeup => '메이크업';

  @override
  String get categoryMedical => '의료';

  @override
  String get categoryMusic => '음악';

  @override
  String get categoryMystery => '미스터리';

  @override
  String get categoryNature => '자연';

  @override
  String get categoryNews => '뉴스';

  @override
  String get categoryOutdoor => '아웃도어';

  @override
  String get categoryParty => '파티';

  @override
  String get categoryPeople => '사람';

  @override
  String get categoryPerformance => '공연';

  @override
  String get categoryPets => '반려동물';

  @override
  String get categoryPolitics => '정치';

  @override
  String get categoryPrank => '장난';

  @override
  String get categoryPranks => '몰카';

  @override
  String get categoryRealityShow => '리얼리티 쇼';

  @override
  String get categoryRelationship => '관계';

  @override
  String get categoryRelationships => '인간관계';

  @override
  String get categoryRomance => '로맨스';

  @override
  String get categorySchool => '학교';

  @override
  String get categoryScienceFiction => 'SF';

  @override
  String get categorySelfie => '셀카';

  @override
  String get categoryShopping => '쇼핑';

  @override
  String get categorySkateboarding => '스케이트보드';

  @override
  String get categorySkincare => '스킨케어';

  @override
  String get categorySoccer => '축구';

  @override
  String get categorySocialGathering => '모임';

  @override
  String get categorySocialMedia => '소셜 미디어';

  @override
  String get categorySports => '스포츠';

  @override
  String get categoryTalkShow => '토크쇼';

  @override
  String get categoryTech => '테크';

  @override
  String get categoryTechnology => '기술';

  @override
  String get categoryTelevision => 'TV';

  @override
  String get categoryToys => '장난감';

  @override
  String get categoryTransportation => '교통';

  @override
  String get categoryTravel => '여행';

  @override
  String get categoryUrban => '도시';

  @override
  String get categoryViolence => '폭력';

  @override
  String get categoryVlog => '브이로그';

  @override
  String get categoryVlogging => '브이로깅';

  @override
  String get categoryWrestling => '레슬링';

  @override
  String get profileSetupUploadStaged => '업로드됐어요 — 적용하려면 저장을 탭하세요';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayName을(를) 차단했어요';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayName의 차단을 해제했어요';
  }

  @override
  String get inboxRemovedConversation => '대화를 삭제했어요';

  @override
  String get inboxRestorePausedTitle => '일부 대화를 아직 다 복구하지 못했어요';

  @override
  String get conversationRestorePausedTitle => '이 대화를 아직 다 복구하지 못했어요';

  @override
  String get inboxRestoreRetryAction => '다시 시도';

  @override
  String get inboxRestoringMessages => '메시지를 복구하는 중…';

  @override
  String get inboxEmptyTitle => '아직 메시지가 없어요';

  @override
  String get inboxEmptySubtitle => '+ 버튼, 물지 않아요.';

  @override
  String get inboxLoadErrorTitle => '메시지를 불러오지 못했어요';

  @override
  String get inboxLoadErrorSubtitle => '연결을 확인하고 다시 시도해 주세요.';

  @override
  String get inboxFilterAll => '전체';

  @override
  String get inboxFilterUnread => '안 읽음';

  @override
  String get dmBlockedThreadTitle => '이 계정을 차단했습니다';

  @override
  String get dmBlockedThreadBody =>
      '메시지는 여기에 남아 있어 읽거나 스크린샷을 찍을 수 있습니다. 답장하려면 차단을 해제하세요.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return '$name 님을 차단했어요';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 그룹에서 $count명을 차단했어요',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      '메시지는 여기에 남아 있어서 읽거나 스크린샷을 찍을 수 있어요. 답장하려면 프로필에서 차단을 해제하세요.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '차단한 사람의 메시지는 여기서 숨겨져요. 차단한 사람도 내가 보내는 메시지를 계속 볼 수 있어요.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '차단한 사람을 제외하고 새 대화 시작',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => '숨겨진 메시지';

  @override
  String get dmHiddenMessageShowAction => '보기';

  @override
  String get dmUnresolvedThreadTitle => '이 대화를 불러오지 못했어요';

  @override
  String get dmUnresolvedThreadBody => '뒤로 가서 다시 열어보세요. 다 불러오면 답장할 수 있어요.';

  @override
  String get inboxFilterBlocked => '차단됨';

  @override
  String get inboxBlockedEmptyTitle => '차단된 대화가 없습니다';

  @override
  String get inboxBlockedEmptySubtitle => '차단한 계정이 여기에 표시됩니다.';

  @override
  String get inboxBlockedNoMessages => '메시지 없음';

  @override
  String get inboxUnreadEmptyTitle => '모두 확인했어요';

  @override
  String get inboxUnreadEmptySubtitle => '읽지 않은 메시지가 없어요.';

  @override
  String get inboxSearchHint => '메시지 검색';

  @override
  String get inboxSupportRowTitle => 'Divine 검수';

  @override
  String get inboxSupportRowSubtitle => '버그, 모더레이션, 계정 문제 — 듣고 있어요.';

  @override
  String get inboxSearchEmptyTitle => '일치하는 항목 없음';

  @override
  String get inboxSearchEmptySubtitle => '다른 이름이나 단어로 시도해 보세요.';

  @override
  String inboxActionReport(String displayName) {
    return '$displayName 신고';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '$displayName 차단';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '$displayName 차단 해제';
  }

  @override
  String get inboxActionRemove => '대화 삭제';

  @override
  String get inboxRemoveConfirmTitle => '대화를 삭제할까요?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return '$displayName와의 대화가 받은 편지함에서 삭제돼요. 상대방이 다시 메시지를 보내면 새 대화가 시작돼요.';
  }

  @override
  String get inboxRemoveConfirmConfirm => '삭제';

  @override
  String get inboxCollabInviteCardTitle => '콜라보 초대';

  @override
  String get inboxCollabInviteCardUntitledVideo => '제목 없는 동영상';

  @override
  String get clickableTextViewVideoLink => '동영상 보기';

  @override
  String get messageExternalLinkDialogTitle => '외부 링크를 열까요?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return '이 링크는 외부 사이트로 이동하며 안전하지 않을 수 있어요:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => '열기';

  @override
  String get inboxCollabInviteCoPostButton => '공동 게시';

  @override
  String get inboxCollabInviteNotMineButton => '내 것이 아니에요';

  @override
  String get inboxCollabInvitePreviewTitle => '공동 게시 초대';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return '$displayName님의 공동 게시 초대';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      '공동 게시하면 이 동영상이 협업으로 내 타임라인에 추가됩니다.';

  @override
  String get inboxCollabInviteAcceptedStatus => '수락됨';

  @override
  String get inboxCollabInviteIgnoredStatus => '무시됨';

  @override
  String get inboxCollabInviteAcceptError => '수락하지 못했어요. 다시 시도해 주세요.';

  @override
  String get inboxCollabInviteSentStatus => '초대를 보냈어요';

  @override
  String get inboxSharedVideoPreview => '동영상을 공유했어요';

  @override
  String get inboxFileMessageFile => '파일';

  @override
  String get inboxFileMessagePhoto => '사진';

  @override
  String get inboxFileMessageUnopenable => '아직 Divine에서 열 수 없어요.';

  @override
  String get inboxFilePreviewFile => '파일을 보냈어요';

  @override
  String get inboxFilePreviewPhoto => '사진을 보냈어요';

  @override
  String get inboxFilePreviewVideo => '동영상을 보냈어요';

  @override
  String get inboxFilePreviewAudio => '오디오 메시지를 보냈어요';

  @override
  String get inboxVoiceMessageLabel => '음성 메시지';

  @override
  String get inboxVoiceMessagePlay => '음성 메시지 재생';

  @override
  String get inboxVoiceMessagePause => '음성 메시지 일시정지';

  @override
  String get inboxVoiceMessageLoading => '음성 메시지 불러오는 중';

  @override
  String get inboxVoiceMessagePosition => '음성 메시지 재생 위치';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$duration 중 $position';
  }

  @override
  String get inboxVoiceMessageFailed => '음성 메시지를 불러오지 못했어요. 재생을 눌러 다시 시도해 주세요.';

  @override
  String get inboxVoiceMessageGone => '이 음성 메시지는 더 이상 이용할 수 없어요.';

  @override
  String get inboxVoiceMessageUnplayable => '이 음성 메시지는 여기서 재생할 수 없어요.';

  @override
  String get inboxConversationCollabInvitePreview => '콜라보 초대';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return '$title 콜라보에 초대받았어요: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return '동영상 콜라보에 초대받았어요: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '콜라보 초대 $count건이 전송되지 않았어요.',
      one: '콜라보 초대 1건이 전송되지 않았어요.',
    );
    return '영상을 올렸지만, $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      '이 대화의 상대를 알 수 없어요. 받은 편지함에서 다시 열어 주세요.';

  @override
  String get dmSendBlockedMessage => '공식 Divine 계정에만 메시지를 보낼 수 있어요';

  @override
  String get dmSendBlockedRetiredMessage =>
      '이 대화는 아무도 읽지 않습니다. 대신 Divine Moderation에 메시지를 보내세요.';

  @override
  String get dmDeleteRefusedMessage => '모두에게서 삭제하지 못했어요.';

  @override
  String get dmDeleteRefusedDetails => '일부 사람에게는 이 메시지가 아직 보일 수 있어요.';

  @override
  String get dmRetiredThreadClosedTitle => '이 대화는 종료되었습니다.';

  @override
  String get dmFormerModerationAccountName => '이전 검수 계정';

  @override
  String get dmNoteToSelfName => '나';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      '이 Divine Moderation 알림은 삭제할 수 없습니다.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Divine Moderation을 새 계정으로 옮겼습니다. 이 계정은 더 이상 아무도 읽지 않습니다.';

  @override
  String get dmRetiredThreadOpenSupport => 'Divine Moderation에 메시지 보내기';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => '메시지를 보내지 못했어요';

  @override
  String get dmResendFailedMessage => '여전히 보내지 못했어요';

  @override
  String get dmSendFailedSubtitle => '지금 다시 보내거나 전송을 중단하세요.';

  @override
  String get dmSendFailedRetry => '다시 시도';

  @override
  String get dmSendPartialMessage => '보냈지만 다른 기기에 동기화되지 않았어요';

  @override
  String get dmConversationLoadError => '메시지를 불러오지 못했어요';

  @override
  String get dmConversationTyping => '입력 중…';

  @override
  String get dmMessageInputHint => '한마디 남겨보세요…';

  @override
  String get dmMessageBubbleSentHint => '보낸 메시지';

  @override
  String get dmMessageBubbleReceivedHint => '받은 메시지';

  @override
  String get dmMessageBubbleLongPressHint => '메시지 작업';

  @override
  String get dmMessageBubbleFailedTapHint => '이 메시지 다시 보내기 또는 삭제';

  @override
  String get dmMessageActionCopyText => '텍스트 복사';

  @override
  String get dmMessageActionCopyVideoUrl => '영상 URL 복사';

  @override
  String get dmMessageActionDeleteForEveryone => '모두에게서 삭제';

  @override
  String get dmMessageActionReport => '신고';

  @override
  String get dmMessageActionRetrySend => '다시 보내기';

  @override
  String get dmMessageActionCancelSend => '전송 중단';

  @override
  String get dmReactionAddCustomA11yLabel => '맞춤 이모지 반응 추가';

  @override
  String dmReelReplyComposerHint(String name) {
    return '$name님에게 메시지…';
  }

  @override
  String get dmReelReplyComposerHintSelf => '나에게 답장…';

  @override
  String get dmReelReplyComposerSemanticLabel => '이 릴스에 답장';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return '내 질문에 답했어요: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return '내가 답한 질문: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => '영상으로 답하기';

  @override
  String get dmReelReplyViewChat => '채팅 보기';

  @override
  String get dmReelReplySentAnnouncement => '답장을 보냈습니다';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return '$emoji 반응함';
  }

  @override
  String get dmReelReplyFailed => '보내지 못했습니다';

  @override
  String get dmReelReplyUnverified => '전송을 확인하지 못했습니다';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return '내 반응: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name님이 $emoji(으)로 반응했어요';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return '반응 보내는 중: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return '$emoji 반응을 보내지 못했어요. 두 번 탭하면 다시 시도해요';
  }

  @override
  String get dmReactionChipRetryAnnouncement => '반응 다시 시도 중';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval => '다른 반응을 추가하기 전에 이전 반응 삭제를 완료하세요.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => '반응';

  @override
  String get dmReactionsViewA11yLabel => '반응한 사람 보기';

  @override
  String get dmReactionRemoveAction => '삭제';

  @override
  String get dmReactionRetryAction => '다시 시도';

  @override
  String get dmFormatBold => '굵게';

  @override
  String get dmFormatItalic => '기울임꼴';

  @override
  String get dmFormatStrikethrough => '취소선';

  @override
  String get dmFormatCode => '코드';

  @override
  String get dmStatusFailed => '보내지 못했어요';

  @override
  String get dmStatusNotSentToEveryone => '모두에게 보내지는 못했어요';

  @override
  String get dmStatusNotSent => '보내지 못했어요';

  @override
  String get inboxConversationActionsSheetLabel => '대화 작업';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '$displayName님과의 대화';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return '안 읽음, $displayName님과의 대화';
  }

  @override
  String get inboxConversationTileLongPressHint => '대화 작업 보기';

  @override
  String get exploreSearchHint => '검색...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '영상 $count개';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      '구독 업데이트에 실패했어요. 다시 시도해보세요.';

  @override
  String get curatedListEmptyTitle => '이 리스트에 영상이 없어요';

  @override
  String get curatedListEmptySubtitle => '영상을 추가해서 시작해보세요';

  @override
  String get curatedListLoadingVideos => '영상 불러오는 중...';

  @override
  String get curatedListFailedToLoad => '리스트를 불러오지 못했어요';

  @override
  String get curatedListVideoNotAvailable => '영상을 사용할 수 없어요';

  @override
  String get curatedListActionsTooltip => '목록 작업';

  @override
  String get curatedListDeleteConfirmTitle => '목록을 삭제할까요?';

  @override
  String get curatedListDeleteConfirmBody =>
      '릴레이에서 목록을 지워요. 목록에 있는 영상은 삭제되지 않아요.';

  @override
  String get curatedListDeletedSnack => '목록을 삭제했어요';

  @override
  String get curatedListDeleteFailed => '목록을 삭제하지 못했어요';

  @override
  String get peopleListsActionsTooltip => '목록 작업';

  @override
  String get listDeleteAction => '목록 삭제';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => '목록을 삭제할까요?';

  @override
  String get peopleListsDeleteConfirmBody =>
      '모두에게서 목록을 지워요. 목록에 있는 사람은 언팔로우되지 않아요.';

  @override
  String get peopleListsDeleteFailed => '목록을 삭제하지 못했어요';

  @override
  String get commonRetry => '다시 시도';

  @override
  String get commonSomethingWentWrong => '문제가 생겼어요';

  @override
  String get commonDelete => '삭제';

  @override
  String get commonCancel => '취소';

  @override
  String get commonBack => '뒤로';

  @override
  String get commonReload => '새로고침';

  @override
  String get commonClose => '닫기';

  @override
  String get commonNotNow => '나중에';

  @override
  String get commonLoading => '불러오는 중';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      '커버를 업데이트하지 못했습니다. 다시 시도하세요.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => '커버 업데이트됨';

  @override
  String get videoMetadataC2paMissingTitle => '콘텐츠 자격 증명 없이 게시할까요?';

  @override
  String get videoMetadataC2paMissingBody =>
      '이 동영상에 콘텐츠 자격 증명을 추가할 수 없었어요. 다시 시도하려면 재생성하거나 그대로 게시하세요.';

  @override
  String get videoMetadataC2paMissingNote => '콘텐츠 자격 증명에는 인터넷 연결이 필요합니다.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      '콘텐츠 자격 증명 서비스가 응답하지 않았어요. 연결 문제가 아닙니다.';

  @override
  String get videoMetadataC2paMissingRegenerate => '재생성';

  @override
  String get videoMetadataC2paMissingSkip => '건너뛰기';

  @override
  String get videoMetadataC2paUnavailableTitle => '이 버전에는 콘텐츠 자격 증명이 없어요';

  @override
  String get videoMetadataC2paUnavailableBody =>
      '이 버전의 Divine은 동영상에 콘텐츠 자격 증명을 넣을 수 없어요. 그래도 평소처럼 게시할 수 있어요.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      '콘텐츠 자격 증명을 추가하려면 Zapstore나 Google Play에서 Divine을 설치하세요.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      '콘텐츠 자격 증명을 추가하려면 App Store에서 Divine을 설치하세요.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle => '애니메이션을 다운로드하지 못했어요';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return '$names 애니메이션을 다운로드하지 못했어요. 다시 시도하거나 정지 버전으로 계속하세요.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill => '정지 버전 사용';

  @override
  String get videoMetadataLooksMissingTitle => '효과를 다운로드하지 못했어요';

  @override
  String get videoMetadataLooksMissingBody =>
      '이 동영상의 효과를 다운로드하지 못했어요. 다시 시도하거나 효과 없이 계속하세요.';

  @override
  String get videoMetadataLooksMissingLeaveOut => '효과 없이 계속';

  @override
  String get videoMetadataGenerationFailed => '생성 실패';

  @override
  String get videoMetadataTags => '태그';

  @override
  String get videoMetadataExpiration => '만료';

  @override
  String get videoMetadataExpirationNotExpire => '만료되지 않음';

  @override
  String get videoMetadataExpirationOneDay => '1일';

  @override
  String get videoMetadataExpirationOneWeek => '1주';

  @override
  String get videoMetadataExpirationOneMonth => '1개월';

  @override
  String get videoMetadataExpirationOneYear => '1년';

  @override
  String get videoMetadataExpirationOneDecade => '10년';

  @override
  String get videoMetadataContentWarnings => '콘텐츠 경고';

  @override
  String get videoEditorStickers => '스티커';

  @override
  String get trendingTitle => '트렌딩';

  @override
  String get libraryDeleteConfirm => '삭제';

  @override
  String get libraryWebUnavailableHeadline => '라이브러리는 모바일 앱에서 이용할 수 있어요';

  @override
  String get libraryWebUnavailableDescription =>
      '임시 저장과 클립은 기기에 저장됩니다. 관리하려면 휴대폰에서 Divine을 열어 주세요.';

  @override
  String get librarySeriesGuideTitle => '시리즈 이용 방법';

  @override
  String get librarySeriesIntro => '시리즈는 다른 사람들이 순서대로 볼 수 있도록 내 영상을 모아 놓은 거예요.';

  @override
  String get librarySeriesVisibility =>
      '첫 에피소드를 추가하기 전에도 누구나 시리즈 이름과 설명을 볼 수 있어요.';

  @override
  String get librarySeriesAddHelp =>
      '이미 올린 영상을 재생할 순서대로 선택하세요. 영상을 다른 시리즈로 옮기면 원래 시리즈에서 빠져요.';

  @override
  String get librarySeriesPostHelp =>
      '‘게시물 세부 정보’에서 시리즈를 선택하세요. 임시 저장한 영상은 게시해야 에피소드가 돼요.';

  @override
  String get librarySeriesManageHelp =>
      '시리즈를 탭하면 세부 정보를 수정할 수 있어요. 시리즈에서 에피소드를 빼도 영상은 프로필에 남아 있어요.';

  @override
  String get librarySeriesOrderHelp =>
      '에피소드 옆의 점 여섯 개를 드래그해 순서를 바꾼 다음 체크 표시를 탭해 변경사항을 저장하세요. 첫 번째 영상이 1화가 돼요.';

  @override
  String get librarySeriesSignIn => '시리즈를 만들고 관리하려면 로그인하세요.';

  @override
  String get librarySeriesEdit => '시리즈 수정';

  @override
  String get libraryNoDraftsForSeries => '추가할 수 있는 임시 저장 영상이 없어요';

  @override
  String get librarySeriesAddDrafts => '임시 저장 영상 추가';

  @override
  String get libraryTabDrafts => '임시 저장';

  @override
  String get libraryTabClips => '클립';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => '다른 사람에게서';

  @override
  String get libraryScheduledSectionTitle => '예약';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$time에 나가요';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => '서버 기다리는 중';

  @override
  String get libraryScheduledBadgeFailed => '안 나갔어요';

  @override
  String get libraryScheduledBadgeUploading => '업로드 중';

  @override
  String get libraryScheduledRemoteTitle => '다른 기기에서 예약했어요';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return '$title 추가 작업';
  }

  @override
  String get libraryScheduledActionReschedule => '시간 바꾸기';

  @override
  String get libraryScheduledActionPublishNow => '지금 올리기';

  @override
  String get libraryScheduledActionRetry => '다시 시도';

  @override
  String get libraryScheduledActionCancel => '예약 취소';

  @override
  String get libraryScheduledCancelTitle => '이 게시물을 취소할까요?';

  @override
  String get libraryScheduledCancelMessage => '임시 저장으로 돌아가요. 아무것도 올라가지 않아요.';

  @override
  String get libraryScheduledCancelConfirm => '네, 취소할게요';

  @override
  String get libraryScheduledCancelKeep => '그대로 둘게요';

  @override
  String get libraryScheduledCancelledSnackbar => '취소했어요. 임시 저장으로 돌아갔어요.';

  @override
  String get libraryScheduledRescheduledSnackbar => '새 시간으로 옮겼어요.';

  @override
  String get libraryScheduledPublishedNowSnackbar => '올렸어요.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => '다시 시도하고 있어요.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar => '늦었어요. 그건 이미 나갔어요.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      '릴레이에 연결하지 못했어요. 잠시 뒤에 다시 시도해 주세요.';

  @override
  String get libraryScheduledActionFailedSnackbar => '잘 안 됐어요. 다시 시도해 주세요.';

  @override
  String get libraryDeleteSelectedClipsTooltip => '선택한 클립 삭제';

  @override
  String get libraryCloseSemanticLabel => '라이브러리 닫기';

  @override
  String get libraryStopSelectingClipsSemanticLabel => '클립 선택 종료';

  @override
  String get librarySelectClipsSemanticLabel => '클립 선택';

  @override
  String get libraryGridSizeLabel => '그리드 크기';

  @override
  String get libraryDisplayOptionsLabel => '정렬 및 그리드 크기';

  @override
  String get libraryMoreActionsSemanticLabel => '라이브러리 추가 작업';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count열',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => '선택';

  @override
  String get librarySortNewestCreation => '최신 생성순';

  @override
  String get librarySortOldestCreation => '오래된 생성순';

  @override
  String get librarySortLongestClip => '긴 클립순';

  @override
  String get librarySortShortestClip => '짧은 클립순';

  @override
  String get librarySortSquareFirst => '정사각형 먼저';

  @override
  String get librarySortVerticalFirst => '세로형 먼저';

  @override
  String get libraryDeleteClipsWarning => '되돌릴 수 없어요.';

  @override
  String get libraryPreparingVideo => '동영상 준비 중...';

  @override
  String libraryCreateVideo(int count) {
    return '동영상 만들기 ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$destination에 클립 $count개 저장됨',
      one: '$destination에 클립 1개 저장됨',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '$successCount개 저장, $failureCount개 실패';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return '$destination에 저장할 수 없어요';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destination 권한이 거부되었어요';
  }

  @override
  String get libraryGalleryImportLabel => '갤러리에서 클립 추가';

  @override
  String get libraryGalleryImportExplainerTitle => '클립 다시 가져오기';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Divine 카메라로 촬영한 클립만 다시 가져올 수 있어요. 다른 영상이 클립에 섞이지 않도록 먼저 C2PA로 하나씩 확인해요.';

  @override
  String get libraryGalleryImportExplainerButton => '클립 선택';

  @override
  String get libraryGalleryImportTitle => '갤러리에서 추가';

  @override
  String get libraryGalleryImportItemWaiting => '대기 중…';

  @override
  String get libraryGalleryImportItemChecking => '확인 중…';

  @override
  String get libraryGalleryImportItemAdded => '클립에 추가했어요';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => '이미 클립에 있어요';

  @override
  String get libraryGalleryImportItemNotVerified => 'Divine으로 촬영된 것을 확인할 수 없어요';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      '지금은 확인할 수 없어요. 나중에 다시 시도해 주세요.';

  @override
  String get libraryGalleryImportDone => '완료';

  @override
  String get librarySaveSelectedClipsTooltip => '선택한 클립을 갤러리에 저장';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개가 증명 없이 저장돼서 클립으로 다시 가져올 수 없어요.',
      one: '클립 1개가 증명 없이 저장돼서 클립으로 다시 가져올 수 없어요.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => '자세히';

  @override
  String get libraryGallerySaveWarningTitle => '증명 없이 저장됨';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Divine으로 촬영했다는 증명이 있는 클립만 갤러리에서 다시 가져올 수 있어요. 이 클립들의 사본은 증명 없이 저장됐어요.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      '오프라인이었던 탓인지 지금은 증명을 추가하지 못했어요. 다시 시도하면 증명이 있는 사본을 저장해요.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      '스톱모션 클립은 사진으로 만들어져서 증명을 담을 수 없어요.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      '이 버전의 Divine은 클립에 증명을 추가할 수 없어요.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      '이 클립에는 증명이 없고, Divine이 나중에 추가할 수도 없어요.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => '증명과 함께 저장됨';

  @override
  String get libraryGallerySaveSigning => '클립에 증명을 추가하는 중…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '클립 $total개 중 $current번째 저장 중…',
      one: '클립을 저장하는 중…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개 삭제됨',
      one: '클립 1개 삭제됨',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => '실행 취소';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: '$daysLeft일 후 자동 삭제됨',
      one: '내일 자동 삭제됨',
      zero: '오늘 자동 삭제됨',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => '임시 저장 영상을 불러올 수 없어요';

  @override
  String get libraryCouldNotLoadClips => '클립을 불러올 수 없어요';

  @override
  String get libraryOpenErrorDescription => '라이브러리를 열 때 문제가 생겼어요. 다시 시도해 주세요.';

  @override
  String get libraryNoDraftsYetTitle => '아직 임시 저장이 없어요';

  @override
  String get libraryNoDraftsYetSubtitle => '임시 저장으로 저장한 동영상이 여기에 표시됩니다';

  @override
  String get libraryNoSavedClipsTitle => '아직 저장한 클립이 없어요';

  @override
  String get libraryNoSavedClipsSubtitle => '다른 사람의 클립을 저장하면 여기에 표시돼요.';

  @override
  String get libraryNoClipsYetTitle => '아직 클립이 없어요';

  @override
  String get libraryNoClipsYetSubtitle => '녹화한 클립이 여기에 표시됩니다';

  @override
  String get libraryDraftDeletedSnackbar => '임시 저장을 삭제했어요';

  @override
  String get libraryDraftDeleteFailedSnackbar => '임시 저장을 삭제하지 못했어요';

  @override
  String get libraryDraftDuplicatedSnackbar => '임시 저장을 복제했어요';

  @override
  String get libraryDraftDuplicateFailedSnackbar => '임시 저장을 복제하지 못했어요';

  @override
  String get libraryDraftInProgressBadge => '진행 중';

  @override
  String get libraryDraftActionPost => '게시';

  @override
  String get libraryDraftActionEdit => '편집';

  @override
  String get libraryDraftActionDuplicate => '복제';

  @override
  String get libraryDraftActionConvertToClip => '클립으로 변환';

  @override
  String get libraryDraftConvertingToClip => '클립으로 변환 중...';

  @override
  String get libraryDraftConvertedToClipSnackbar => '임시 저장을 클립으로 변환했어요';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => '임시 저장을 변환하지 못했어요';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      '이 초안의 텍스트와 스티커를 준비하지 못했어요. 편집기에서 연 다음 다시 시도해주세요.';

  @override
  String get libraryDraftActionShare => '초안 공유';

  @override
  String libraryDraftShareConfirm(String name) {
    return '$name님에게 편집 가능한 초안을 보낼까요?';
  }

  @override
  String get libraryDraftShareNotice =>
      '원본 클립과 편집 기록을 공유해요. 상대방은 잘라낸 부분을 볼 수 있고, 자기 사본을 편집하거나 게시하거나 다시 보낼 수 있어요.';

  @override
  String get libraryDraftShareFailed => '초안을 보내지 못했어요.';

  @override
  String get libraryDraftShareTooLarge => '초안이 너무 커서 보낼 수 없어요.';

  @override
  String get dmSharedDraft => '공유된 초안';

  @override
  String get dmOpenDraft => '가져와서 편집';

  @override
  String get dmDraftImportFailed => '초안을 가져오지 못했어요.';

  @override
  String get libraryDraftSent => '초안을 보냈어요';

  @override
  String get libraryDraftActionDelete => '임시 저장 삭제';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (사본 $number)';
  }

  @override
  String get libraryDeleteDraftTitle => '임시 저장 삭제';

  @override
  String libraryDeleteDraftMessage(String title) {
    return '“$title”을(를) 삭제할까요?';
  }

  @override
  String get libraryDeleteClipTitle => '클립 삭제';

  @override
  String get libraryDeleteClipMessage => '이 클립을 삭제할까요?';

  @override
  String get libraryDeleteClipTrashNote => '클립은 먼저 휴지통으로 이동하므로 아직 복원할 수 있어요.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds초';
  }

  @override
  String get libraryRecordVideo => '동영상 녹화';

  @override
  String videoClipSemanticLabel(String duration) {
    return '동영상 클립, $duration초';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return '보관됨. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return '아직 갤러리에 없어요. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return '콘텐츠 자격 증명 없이 갤러리에 있어요. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return '스톱모션 클립, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return '선택됨, $position번';
  }

  @override
  String get videoClipSemanticValueNotSelected => '선택 안 됨';

  @override
  String get videoClipSemanticHintDisabled => '비활성화됨';

  @override
  String get videoClipSemanticHintSelect => '탭하여 선택';

  @override
  String get videoClipSemanticHintDeselect => '탭하여 선택 해제';

  @override
  String get videoClipSemanticHintPreview => '탭하여 미리보기';

  @override
  String get routerInvalidCreator => '유효하지 않은 크리에이터';

  @override
  String get routerInvalidHashtagRoute => '유효하지 않은 해시태그 경로';

  @override
  String get categoryGalleryCouldNotLoadVideos => '동영상을 불러올 수 없었어요';

  @override
  String get categoryGalleryNoVideosInCategory => '이 카테고리에 영상이 없어요';

  @override
  String get categoryGallerySortOptionsLabel => '카테고리 정렬 옵션';

  @override
  String get categoryGallerySortHot => '인기';

  @override
  String get categoryGallerySortNew => '최신';

  @override
  String get categoryGallerySortClassic => '클래식';

  @override
  String get categoryGallerySortForYou => '추천';

  @override
  String get categoriesCouldNotLoadCategories => '카테고리를 불러올 수 없었어요';

  @override
  String get categoriesNoCategoriesAvailable => '사용할 수 있는 카테고리가 없어요';

  @override
  String get notificationsEmptyTitle => '아직 활동이 없어요';

  @override
  String get notificationsEmptySubtitle => '다른 사람들이 내 콘텐츠에 반응하면 여기에 표시돼요';

  @override
  String get appsPermissionsTitle => '연동 권한';

  @override
  String get appsPermissionsRevoke => '취소';

  @override
  String get appsPermissionsEmptyTitle => '저장된 연동 권한이 없어요';

  @override
  String get appsPermissionsEmptySubtitle => '접근을 승인하고 기억해두면 승인된 연동이 여기에 표시돼요.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName이(가) 승인을 요청해요';
  }

  @override
  String get nostrAppPermissionDescription =>
      '이 앱은 Divine의 검증된 샌드박스를 통해 접근을 요청하고 있어요.';

  @override
  String get nostrAppPermissionOrigin => '출처';

  @override
  String get nostrAppPermissionMethod => '메서드';

  @override
  String get nostrAppPermissionCapability => '권한';

  @override
  String get nostrAppPermissionEventKind => '이벤트 종류';

  @override
  String get nostrAppPermissionAllow => '허용';

  @override
  String get appsDetailDefaultTitle => '연동 앱';

  @override
  String get appsDetailNotFoundTitle => '연동을 찾을 수 없어요';

  @override
  String get appsDetailNotFoundSubtitle => '이 승인된 연동은 더 이상 Divine에서 이용할 수 없어요.';

  @override
  String get appsDetailHowItWorksTitle => '작동 방식';

  @override
  String get appsDetailHowItWorksBody =>
      '이건 Divine 안에서 돌아가는 승인된 서드파티 앱이에요. Divine은 이 연동에 검토된 권한만 부여하고, 승인된 출처 밖으로의 이동을 막아요.';

  @override
  String get appsDetailAboutTitle => '정보';

  @override
  String get appsDetailPrimaryOriginTitle => '기본 출처';

  @override
  String get appsDetailApprovedOriginsTitle => '승인된 출처';

  @override
  String get appsDetailCapabilitiesTitle => '이용 가능한 권한';

  @override
  String get appsDetailAskBeforeTitle => '먼저 물어보기';

  @override
  String get appsDetailOpenButton => '연동 열기';

  @override
  String get appsDetailNoneDeclared => '아직 선언된 항목 없음';

  @override
  String get appsDirectoryTitle => '연동 앱';

  @override
  String get appsDirectoryIntroTitle => '승인된 서드파티 앱';

  @override
  String get appsDirectoryIntroBody => 'Divine 안에서 돌아가는 승인된 서드파티 앱';

  @override
  String get appsDirectoryErrorTitle => '연동 앱을 불러오지 못했어요';

  @override
  String get appsDirectoryErrorSubtitle => '당겨서 승인된 연동을 다시 시도해보세요.';

  @override
  String get appsDirectoryEmptyTitle => '아직 승인된 연동이 없어요';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Divine이 추가하는 대로 승인된 서드파티 앱이 여기에 나타나요.';

  @override
  String get appsDirectoryRefresh => '새로고침';

  @override
  String get appsDirectoryUnsupportedTitle => '연동 앱은 Divine 모바일에서 실행돼요';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      '승인된 연동은 지금은 모바일에서만 이용할 수 있어요.';

  @override
  String get appsSandboxUnavailableTitle => '연동을 이용할 수 없어요';

  @override
  String get appsSandboxUnavailableBody =>
      '연동 앱 탭에서 승인된 연동을 열어야 Divine이 올바른 접근 정책을 적용할 수 있어요.';

  @override
  String get appsSandboxLoadingTitle => '연동 불러오는 중';

  @override
  String get appsSandboxLoadingSubtitle => '실행 전에 승인된 연동을 확인하고 있어요.';

  @override
  String get appsSandboxBlockedTitle => '안전을 위해 차단됨';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return '이 연동이 승인된 출처를 벗어나려고 했어요.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => '게시물 링크를 클립보드에 복사했어요';

  @override
  String get shareCopiedEventJson => 'Nostr 이벤트 JSON을 클립보드에 복사했어요';

  @override
  String get shareCopiedEventId => 'Nostr 이벤트 ID를 클립보드에 복사했어요';

  @override
  String get authHeroTaglineAuthentic => '진짜 순간들.';

  @override
  String get authHeroTaglineHuman => '사람의 창의성.';

  @override
  String get keyImportFailedToImport => '키를 가져오거나 벙커에 연결하지 못했어요';

  @override
  String get keyImportInvalidBunkerUrl => '잘못된 벙커 URL';

  @override
  String get keyImportInvalidFormat =>
      '잘못된 형식이에요. nsec..., hex, ncryptsec1..., 또는 bunker://... 를 사용해주세요';

  @override
  String get keyImportInvalidNsecFormat => '잘못된 nsec 형식이에요. 63자여야 해요';

  @override
  String get keyImportKeyFieldLabel => '개인 키 또는 벙커 URL';

  @override
  String get keyImportKeyRequired => '개인 키 또는 벙커 URL을 입력해주세요';

  @override
  String get keyImportPasswordRequired => '이 암호화된 키의 비밀번호를 입력해주세요';

  @override
  String get keyImportSecurityWarningBody =>
      '개인 키는 절대 누구와도 공유하지 마세요. 이 키는 당신의 Nostr 신원에 대한 전체 접근 권한을 줘요.';

  @override
  String get keyImportSecurityWarningTitle => '개인 키를 안전하게 보관하세요!';

  @override
  String get keyImportSubtitle => '개인 키나 벙커 URL로 기존 Nostr 신원을 가져오세요.';

  @override
  String get keyImportTitle => 'Nostr 신원\n가져오기';

  @override
  String get commentAuthorYouIndicator => '나';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return '$name님의 프로필 보기';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => '댓글 삭제';

  @override
  String get commentOptionsEditSemanticLabel => '댓글 수정';

  @override
  String get commentOptionsFlagContentLabel => '콘텐츠 신고';

  @override
  String get commentOptionsFlagContentSemanticLabel => '이 콘텐츠 신고';

  @override
  String get commentOptionsTitle => '옵션';

  @override
  String get commentsEmptyClassicVineMessage =>
      '아카이브의 옛 댓글을 아직 가져오는 중이에요. 아직 준비되지 않았어요.';

  @override
  String get commentsEmptyClassicVineTitle => '클래식 Vine';

  @override
  String get commentsInputEditingLabel => '수정 중';

  @override
  String get commentsInputSemanticHint => '댓글 달기';

  @override
  String get commentsInputSemanticHintEdit => '댓글 수정';

  @override
  String get commentsInputSemanticHintReply => '답글 달기';

  @override
  String get commentsInputSemanticLabel => '댓글 입력';

  @override
  String get commentsInputSemanticLabelEdit => '수정 입력';

  @override
  String get commentsInputSemanticLabelReply => '답글 입력';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return '$displayName님의 프로필 보기';
  }

  @override
  String get classicsEmptyDescription => '클래식 아카이브를 불러오는 중이에요';

  @override
  String get classicsEmptyTitle => '클래식을 찾을 수 없어요';

  @override
  String get classicsErrorTitle => '클래식을 불러오지 못했어요';

  @override
  String get classicsUnavailableDescription =>
      '클래식은 Funnelcake 릴레이에 연결됐을 때만 이용할 수 있어요.';

  @override
  String get classicsUnavailableSettingsHint =>
      '클래식 아카이브를 이용하려면 설정에서 Funnelcake를 지원하는 릴레이로 전환하세요.';

  @override
  String get classicsUnavailableTitle => '클래식을 이용할 수 없어요';

  @override
  String get hashtagFeedEmptySubtitle => '이 해시태그로 영상을 처음 올려보세요!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return '#$hashtag에 대한 영상이 없어요';
  }

  @override
  String get hashtagFeedLoadingSubtitle => '잠시 걸릴 수 있어요';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return '#$hashtag에 대한 영상을 불러오는 중...';
  }

  @override
  String get hashtagInputHint => '해시태그 추가... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => '새 콘텐츠를 나중에 다시 확인해보세요';

  @override
  String get newDivinersTabEmptyTitle => '새 Diviners에 영상이 없어요';

  @override
  String get latestVideosTabEmptyTitle => '최신에 영상이 없어요';

  @override
  String get popularVideosContextTitle => '인기 영상';

  @override
  String get popularVideosEmptySubtitle => '새 콘텐츠를 나중에 다시 확인해보세요';

  @override
  String get popularVideosEmptyTitle => '인기 영상에 영상이 없어요';

  @override
  String get popularVideosErrorTitle => '인기 급상승 영상을 불러오지 못했어요';

  @override
  String get popularVideosFeedSourceLabel => '인기 피드 소스';

  @override
  String get trendingHashtagsLoading => '해시태그를 불러오는 중...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return '$hashtag이(가) 태그된 영상 보기';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return '영상 작성자: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return '영상 설명: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine의 비전은 당신에게 진정한 알고리즘 선택권을 주는 거예요. 하나의 블랙박스 알고리즘에 갇히는 대신, 여러 추천 방식 중에서 고를 수 있게 될 거예요:';

  @override
  String get forYouAlgorithmChoiceChronological => '팔로우하는 크리에이터의 시간순 타임라인';

  @override
  String get forYouAlgorithmChoiceClosing =>
      '이건 당신의 관심을 플랫폼에 맡기는 대신 당신이 직접 통제하게 해줘요. 피드가 어떻게 큐레이션되는지 알아야 하고, 원할 때 언제든 바꿀 수 있는 힘이 있어야 해요.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      '음악, 코미디, 예술 같은 주제를 위한 커뮤니티가 만든 맞춤 피드';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed => '개인 맞춤 \"추천\" 피드';

  @override
  String get forYouAlgorithmChoiceTitle => '당신의 알고리즘, 당신의 선택';

  @override
  String get forYouAlgorithmChoiceTrending => '인기 급상승 및 인기 콘텐츠';

  @override
  String get forYouAlgorithmCommentsDescription => '강한 신호 — 응답할 만큼 몰입했어요';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine은 당신이 콘텐츠와 어떻게 상호작용하는지 살펴 무엇을 즐기는지 파악해요. 영상을 볼 때마다, 반응을 남길 때마다, 댓글을 달 때마다, 리포스트할 때마다 시스템이 기록해요.';

  @override
  String get forYouAlgorithmHowItWorksTitle => '작동 방식';

  @override
  String get forYouAlgorithmInteractionsIntro => '서로 다른 행동은 서로 다른 관심 수준을 나타내요:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      '아직 시청 기록이 쌓이지 않았다면, 지금 인기 있고 급상승 중인 콘텐츠와 최근 업로드를 섞어서 보여줘요. 탐색을 시작하기에 좋은 출발점이 돼요.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      '영상을 보고, 좋아요를 누르고, 콘텐츠와 어울리다 보면 추천이 점점 더 개인 맞춤형이 돼요. 시간이 지나면 추천 피드가 혼자서는 발견하지 못했을 크리에이터의 영상을 보여줘요.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Divine이 처음이세요?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      '우리는 개발자가 자신만의 알고리즘을 구현할 수 있는 열린 시스템을 만들고 있어요. 그리고 당신은 어떤 걸 쓸지 고르거나, 아예 쓰지 않을 수도 있어요.';

  @override
  String get forYouAlgorithmOpenSourceTitle => '오픈소스 & 투명함';

  @override
  String get forYouAlgorithmReactionsDescription => '중간 신호 — 감사를 표현하는 빠른 방법';

  @override
  String get forYouAlgorithmReactionsTitle => '반응';

  @override
  String get forYouAlgorithmRepostsDescription =>
      '가장 강한 신호 — 팔로워와 공유하는 건 강력한 지지예요';

  @override
  String get forYouAlgorithmSubtitle => '오픈소스 추천 엔진 Gorse로 구동돼요';

  @override
  String get forYouAlgorithmTitle => 'Divine 알고리즘';

  @override
  String get forYouAlgorithmViewsDescription => '약한 신호 — 기본적인 관심을 나타내요';

  @override
  String get forYouEmptyDescription => '영상을 보고 좋아요를 눌러 개인 맞춤 추천을 받아보세요.';

  @override
  String get forYouEmptyTitle => '아직 추천이 없어요';

  @override
  String get forYouErrorTitle => '추천을 불러오지 못했어요';

  @override
  String get forYouUnavailableDescription => '개인 맞춤 추천은 Funnelcake 연결이 필요해요.';

  @override
  String get forYouUnavailableTitle => '추천을 이용할 수 없어요';

  @override
  String get inboxConversationOptionsLabel => '옵션';

  @override
  String get inboxConversationViewProfileButton => '프로필 보기';

  @override
  String get inboxMessageRequestsEmpty => '메시지 요청 없음';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '메시지 요청, 읽지 않음 $count건',
      zero: '메시지 요청',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => '메시지 요청';

  @override
  String get inboxMessagesTab => '메시지';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayName님의 메시지 요청';
  }

  @override
  String get inboxRequestTileSubtitle => '메시지 요청을 보냈어요';

  @override
  String get inboxRequestsMarkAllRead => '모든 요청을 읽음으로 표시';

  @override
  String get inboxRequestsRemoveAll => '모든 요청 삭제';

  @override
  String get messageRequestDeclineAndRemoveButton => '거절하고 삭제';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return '$displayName님의 요청을 거절했어요';
  }

  @override
  String get messageRequestLoadFailed => '이 요청을 불러오지 못했어요.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '팔로워 $count명';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '영상 $count개';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '메시지 $count개',
      one: '메시지 1개',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => '메시지 보기';

  @override
  String get messageRequestViewProfileButton => '프로필 보기';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName님이 메시지를 보내고 싶어 해요. $messageText을(를) 보냈어요.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return '이 그룹이 메시지를 보내고 싶어 해요. $messageText을(를) 보냈어요.';
  }

  @override
  String get messageRequestGroupMembersHeading => '이 그룹의 멤버';

  @override
  String get deleteAccountAccountChanged =>
      '계정이 전환돼서 아무것도 삭제되지 않았어요. 삭제할 계정에서 삭제 화면을 다시 열어주세요.';

  @override
  String get deleteAccountConfirmDeletePrompt => '확인하려면 다음을 입력해주세요:';

  @override
  String get deleteAccountConfirmUsernamePrompt => '확인하려면 사용자명을 입력해주세요:';

  @override
  String get deleteAccountConfirmationHint => 'DELETE 입력';

  @override
  String get deleteAccountConfirmationHintUsername => '사용자명 입력';

  @override
  String get deleteAccountDeleteAllContentButton => '모든 콘텐츠 삭제';

  @override
  String get accountDeletionRecoveryTitle => '계정 삭제 중';

  @override
  String get accountDeletionRecoveryBody =>
      '계정 삭제를 완료하지 못했어요. 사용자명은 그대로 예약돼 있어서 아직 되돌릴 수 있어요.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => '사용자명 되돌리기';

  @override
  String get accountDeletionProcessingBody =>
      '계정 삭제에는 최대 하루가 걸릴 수 있어요. 완료될 때까지 앱을 닫거나 다른 계정을 사용할 수 있어요.';

  @override
  String get accountDeletionOverdueBody =>
      '계정 삭제가 예상보다 오래 걸리고 있어요. 지원팀에 문의하시면 저희가 마무리할게요.';

  @override
  String get accountDeletionOtherAccountPending =>
      '이 기기에서 다른 계정의 삭제가 아직 처리 중이에요. 처리가 완료된 후 이 계정을 삭제해 주세요.';

  @override
  String get accountDeletionCancellingBody =>
      '삭제를 취소하고 있어요. 이 화면을 나가기 전에 다시 확인해 주세요.';

  @override
  String get accountDeletionRecoveryFailed =>
      '사용자명을 아직 되돌리지 못했어요. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get accountDeletionUsernameRestored => '사용자명을 되돌렸어요. 계정은 삭제되지 않았어요.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      '삭제 상태를 확인하지 못했어요. 연결 상태를 확인하고 다시 시도해 주세요.';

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
      '지금은 계정을 삭제할 수 없어요. 삭제된 항목은 없어요.';

  @override
  String get deleteAccountDeletionIncomplete => '계정 삭제를 완료하지 못했어요. 다시 시도해주세요.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ 최종 확인';

  @override
  String get deleteAccountKeyDeletionWarning =>
      '삭제 요청을 보냈지만, 키가 이 기기에서 완전히 제거되지 않았을 수 있어요. 설정 → Nostr 키 → 키 제거로 가서 다시 시도하세요.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      '삭제 요청을 보내고 로그아웃됐지만, 일부 로컬 데이터는 이 기기에서 제거하지 못했어요.';

  @override
  String get deleteAccountPreparingDeletion => '삭제 준비 중...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '이벤트 $current / $total개';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      '이 기기에서 이 계정의 로컬 로그인을 제거해요. Divine 계정이나 Nostr 신원은 삭제되지 않아요.\n\n이 계정의 초안과 클립은 이 기기에 그대로 저장돼 있어요. 이게 마지막 로컬 계정이면 로그인 화면으로 돌아가요.';

  @override
  String get deleteAccountRemoveKeysConfirm => '기기에서 제거';

  @override
  String get deleteAccountRemoveKeysTitle => '이 기기에서 이 계정을 제거할까요?';

  @override
  String get deleteAccountReauthRequired =>
      '계정을 삭제하려면 다시 로그인해 주세요. 아직 삭제된 건 없어요.';

  @override
  String get deleteAccountServerDeletionFailed =>
      '게시물 삭제 요청은 보냈지만 계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get deleteAccountSuccess =>
      'Divine 계정이 삭제됐어요. Nostr 게시물에 대한 삭제 요청도 전송했지만, 일부 릴레이, 클라이언트 또는 캐시에 사본이 남아 있을 수 있어요.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      '계정 삭제를 요청했어요. 기존 게시물 중 일부는 개별적으로 삭제를 확인하지 못했어요.';

  @override
  String get deleteAccountWarningBody =>
      '이건 계정과 콘텐츠의 삭제 요청을 보내고, 가능하면 Divine 계정을 삭제하고, 이 기기에서 로그아웃해요. 일부 릴레이, 클라이언트, 검색 색인에는 사본이 남을 수 있어요. 로그인된 다른 기기는 거기서 키를 제거할 때까지 계속 활성 상태예요. 이 계정으로 이 기기에 저장한 초안과 클립은 삭제돼요.';

  @override
  String get findPeopleNoContacts => '연락처를 찾을 수 없어요.\n사람들을 팔로우하면 여기에 나타나요.';

  @override
  String get geoBlockedCityLabel => '도시';

  @override
  String get geoBlockedCountryLabel => '국가';

  @override
  String get geoBlockedDefaultReason => '현지 규정으로 인해 이 서비스는 당신의 지역에서 이용할 수 없어요.';

  @override
  String get geoBlockedLegalNotice =>
      '우리는 당신 지역의 법과 규정을 존중해요. 이 제한은 당신의 IP 주소 위치를 기반으로 해요.';

  @override
  String get geoBlockedRegionLabel => '지역';

  @override
  String get geoBlockedTitle => '서비스를 이용할 수 없어요';

  @override
  String get uploadFailureSheetRetryingSnackbar => '업로드 다시 시도 중…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => '초안에 저장';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => '초안에 저장했어요';

  @override
  String get uploadFailureSheetTitle => '업로드 실패';

  @override
  String get uploadFailureSheetTryAgainButton => '다시 시도';

  @override
  String get videoEditorAudioImportAudio => '오디오 가져오기';

  @override
  String get videoEditorAudioImportFailed => '오디오 가져오기에 실패했어요.';

  @override
  String get publishErrorNotSignedIn => '영상을 게시하려면 로그인해주세요.';

  @override
  String get publishErrorNoRetry => '다시 시도할 업로드가 없어요.';

  @override
  String get publishErrorNoInternet =>
      '인터넷에 연결되어 있지 않아요. 와이파이나 모바일 데이터를 확인하고 다시 시도해주세요.';

  @override
  String get publishErrorServerUnreachable => '서버에 연결할 수 없어요. 잠시 후 다시 시도해주세요.';

  @override
  String get publishErrorTimeout =>
      '업로드 시간이 초과됐어요. 더 안정적인 연결을 쓰거나 더 작은 영상으로 시도해보세요.';

  @override
  String get publishErrorTls =>
      '보안 연결에 실패했어요. 네트워크를 확인해주세요 — 공용 와이파이는 업로드를 막을 수 있어요.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return '미디어 서버($serverName)를 사용할 수 없어요. 설정에서 다른 서버를 고를 수 있어요.';
  }

  @override
  String get publishErrorFileTooLarge =>
      '영상 파일이 서버에 올리기엔 너무 커요. 영상을 자르거나 화질을 낮춰서 시도해보세요.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return '미디어 서버($serverName)에 내부 오류가 발생했어요. 설정에서 다른 서버를 고를 수 있어요.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return '미디어 서버($serverName)가 일시적으로 다운됐어요. 잠시 후 다시 시도하거나 설정에서 다른 서버를 골라보세요.';
  }

  @override
  String get publishErrorForbidden => '이 서버에 업로드할 권한이 없어요.';

  @override
  String get publishErrorFileNotFound =>
      '영상 파일을 찾을 수 없어요. 삭제됐을 수도 있어요. 다시 녹화하고 시도해주세요.';

  @override
  String get publishErrorLowStorage => '기기에 저장 공간이 부족해요. 공간을 좀 확보하고 다시 시도해주세요.';

  @override
  String get publishErrorThumbnailFailed =>
      '영상은 업로드됐지만 썸네일을 준비하지 못했어요. 다시 시도해주세요.';

  @override
  String get publishErrorNostrPublishFailed =>
      '영상은 업로드됐지만 게시물을 올리지 못했어요. 릴레이 설정을 확인하고 다시 시도해주세요.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      '영상은 업로드됐지만 이 사운드는 재사용이 허용되지 않았어요. 다른 사운드를 골라서 올려주세요.';

  @override
  String get publishErrorInterrupted => '업로드가 중단됐어요. 다시 시도할까요?';

  @override
  String get publishErrorAccountChanged =>
      '이 영상은 다른 계정 거예요. 올리려면 그 계정으로 다시 전환해 주세요.';

  @override
  String get publishErrorScheduleRejected =>
      '릴레이가 이 게시물을 나중까지 보관하지 못했어요. 다른 시간을 고르거나 지금 올려 주세요.';

  @override
  String get publishErrorGeneric => '문제가 생겼어요. 다시 시도해주세요.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      '이 에피소드는 올라갔지만 아직 시리즈에 들어가지 않았어요. 다시 시도해서 추가해 주세요.';

  @override
  String get publishErrorRateLimited => '지금 업로드가 너무 많아요. 잠시 후 다시 시도해주세요.';

  @override
  String get publishErrorUploadSessionExpired => '업로드 세션이 만료됐어요. 다시 시도해주세요.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine에 업로드 권한이 없어요. 설정에서 앱 권한을 확인하고 다시 시도해주세요.';

  @override
  String get publishErrorOutOfMemory => '기기 메모리가 부족해요. 앱을 몇 개 닫고 다시 시도해주세요.';

  @override
  String get publishErrorOverlaysUnavailable =>
      '이 초안의 텍스트와 스티커를 준비하지 못했어요. 편집기에서 연 다음 다시 게시해주세요.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      '이 계정은 질문 스티커를 올릴 수 없어요. 답변이 비공개 메시지로 오기 때문이에요. 스티커를 지운 뒤 다시 올려 주세요.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      '이 계정은 이벤트 스티커를 올릴 수 없어요. 스티커를 지운 뒤 다시 올려 주세요.';

  @override
  String get publishErrorTooManyDetachedClips =>
      '이 기기에서는 분리한 클립을 한 번에 이만큼 내보낼 수 없어요. 몇 개를 타임라인으로 되돌린 뒤 다시 시도해 주세요.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      '이 기기에서는 분리한 클립을 한 번에 이만큼 내보낼 수 없어요. 편집기에서 초안을 열고 몇 개를 타임라인으로 되돌린 뒤 다시 게시해 주세요.';

  @override
  String get publishErrorUnknownServer => '알 수 없는 서버';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return '필터: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return '\"$query\"에 대한 결과가 없어요';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return '$tag이(가) 태그된 영상 보기';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return '사운드: $creatorName님의 $soundName. 탭하면 사운드 세부 정보를 볼 수 있어요.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return '$creatorName님의 오리지널 사운드. 탭하면 이 사운드를 쓸 수 있어요.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return '사운드: $creatorName님의 $soundName. 탭하면 세부 정보를 볼 수 있어요.';
  }

  @override
  String get soundDetailLoadError => '사운드를 불러오지 못했어요. 다시 시도해보세요.';

  @override
  String get soundDetailNotFoundMessage => '이 사운드를 찾을 수 없어요';

  @override
  String get soundDetailNotFoundTitle => '사운드를 찾을 수 없어요';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 루프 $count회';
  }

  @override
  String get originalSoundUnavailableBody => '이 영상의 오디오는 따로 이용할 수 없어요.';

  @override
  String originalSoundByCreator(String creatorName) {
    return '오리지널 사운드 - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      '이 사람은 Divine이 아카이브에서 찾은 오리지널 Vine을 올렸어요. 계정 인증 배지는 아니에요.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => '프로필 체크마크';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine는 이 체크마크를 팀 계정에 부여해요. NIP-05, 인증된 계정 링크, OG Viner 상태와는 별개예요.';

  @override
  String get unfollowConfirmButton => '언팔로우';

  @override
  String get videoClipSaveFailed => '클립을 저장하지 못했어요';

  @override
  String videoClipSaveTo(String destination) {
    return '$destination에 저장';
  }

  @override
  String get videoClipDelete => '클립 삭제';

  @override
  String get bugReportSendReport => '신고 보내기';

  @override
  String get supportSubjectRequiredLabel => '제목 *';

  @override
  String get supportPublicSubmissionTitle => '공개 GitHub 게시물';

  @override
  String get supportPublicSubmissionMessage =>
      '여기에 작성한 내용은 휴대폰 모델과 앱 버전 같은 기본 기기 정보와 함께 GitHub에 게시되어, 팀이 공개 저장소에서 이슈를 처리할 수 있어요. 계정과 앱의 진단 로그는 공개되지 않고 지원팀만 볼 수 있어요. 공개되길 원하지 않는 내용은 포함하지 마세요.';

  @override
  String get supportRequiredHelper => '필수';

  @override
  String get supportFieldLimitReached => '최대 길이예요. 이후 내용은 추가되지 않았어요.';

  @override
  String get bugReportSubjectHint => '문제를 짧게 요약해주세요';

  @override
  String get bugReportDescriptionRequiredLabel => '무슨 일이 있었나요? *';

  @override
  String get bugReportDescriptionHint => '겪은 문제를 설명해주세요';

  @override
  String get bugReportStepsLabel => '재현 단계';

  @override
  String get bugReportStepsHint => '1. ...로 이동\n2. ...을 탭\n3. 오류 발생';

  @override
  String get bugReportExpectedBehaviorLabel => '예상한 동작';

  @override
  String get bugReportExpectedBehaviorHint => '원래 어떻게 됐어야 했나요?';

  @override
  String get bugReportDiagnosticsNotice => '기기 정보와 로그가 자동으로 함께 보내져요.';

  @override
  String get bugReportProfileHoldTip =>
      '바로가기: 하단 바가 보일 때 프로필 사진을 길게 누르면 어느 화면에서든 버그를 신고할 수 있어요.';

  @override
  String get bugReportSuccessMessage =>
      '고마워요! 신고를 받았어요. Divine을 더 좋게 만드는 데 쓸게요.';

  @override
  String get bugReportAttachImages => '이미지 첨부';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$max장 중 $count장 선택됨';
  }

  @override
  String get bugReportRemoveImage => '이미지 삭제';

  @override
  String get bugReportUploadFailed =>
      '선택한 이미지를 업로드하지 못했어요. 다시 시도하거나 이미지 없이 신고를 보내세요.';

  @override
  String get bugReportSendFailed => '버그 신고를 보내지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get featureRequestSendRequest => '요청 보내기';

  @override
  String get featureRequestSubjectHint => '아이디어를 짧게 요약해주세요';

  @override
  String get featureRequestDescriptionRequiredLabel => '어떤 기능을 원하세요? *';

  @override
  String get featureRequestDescriptionHint => '원하는 기능을 설명해주세요';

  @override
  String get featureRequestUsefulnessLabel => '어떻게 도움이 될까요?';

  @override
  String get featureRequestUsefulnessHint => '이 기능이 어떤 도움을 주는지 설명해주세요';

  @override
  String get featureRequestWhenLabel => '언제 사용하실 건가요?';

  @override
  String get featureRequestWhenHint => '이 기능이 도움 될 만한 상황을 설명해주세요';

  @override
  String get featureRequestSuccessMessage => '고마워요! 기능 요청을 받았고 검토할게요.';

  @override
  String get featureRequestSendFailed => '기능 요청을 보내지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get notificationFollowBack => '맞팔로우';

  @override
  String get followingTitle => '팔로잉';

  @override
  String followingTitleForName(String displayName) {
    return '$displayName님의 팔로잉';
  }

  @override
  String get followingFailedToLoadList => '팔로잉 목록을 불러오지 못했어요';

  @override
  String get followingEmptyTitle => '아직 아무도 팔로우하지 않아요';

  @override
  String get followersTitle => '팔로워';

  @override
  String followersTitleForName(String displayName) {
    return '$displayName님의 팔로워';
  }

  @override
  String get followersFailedToLoadList => '팔로워 목록을 불러오지 못했어요';

  @override
  String get followersEmptyTitle => '아직 팔로워가 없어요';

  @override
  String get followersUpdateFollowFailed => '팔로우 상태를 업데이트하지 못했어요. 다시 시도해주세요.';

  @override
  String get followersSortSemanticLabel => '팔로워 정렬';

  @override
  String get followingSortSemanticLabel => '팔로잉 정렬';

  @override
  String get followSortTitle => '정렬 기준';

  @override
  String get followSortSmart => '스마트';

  @override
  String get followSortNewest => '최신순';

  @override
  String get followSortOldest => '오래된순';

  @override
  String get newMessageTitle => '새 메시지';

  @override
  String get newMessageFindPeople => '사람 찾기';

  @override
  String get newMessageNoContacts => '연락처가 없어요.\n사람들을 팔로우하면 여기서 볼 수 있어요.';

  @override
  String get newMessageNoUsersFound => '사용자를 찾지 못했어요';

  @override
  String get newMessageNewGroup => '새 그룹';

  @override
  String get newMessageStartChat => '대화 시작';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '나를 포함해 최대 $count명까지예요.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => '계정을 사용할 수 없어요';

  @override
  String get userNotAvailableBody => '이 계정은 지금 사용할 수 없어요.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings => '설정 저장에 실패했어요. 다시 시도해보세요.';

  @override
  String get blossomValidServerUrl =>
      '올바른 서버 URL을 입력해주세요 (예: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom 설정을 저장했어요';

  @override
  String get blossomSaveTooltip => '저장';

  @override
  String get blossomAboutTitle => 'Blossom 정보';

  @override
  String get blossomAboutDescription =>
      'Blossom은 분산형 미디어 저장 프로토콜이에요. 호환되는 어떤 서버에든 영상을 올릴 수 있어요. 기본적으로 영상은 Divine의 Blossom 서버로 올라가요. 아래 옵션을 켜면 커스텀 서버를 쓸 수 있어요.';

  @override
  String get blossomUseCustomServer => '커스텀 Blossom 서버 사용';

  @override
  String get blossomCustomServerEnabledSubtitle => '커스텀 Blossom 서버로 영상이 올라가요';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      '지금은 Divine의 Blossom 서버로 영상이 올라가고 있어요';

  @override
  String get blossomCustomServerUrl => '커스텀 Blossom 서버 URL';

  @override
  String get blossomCustomServerHelper => '커스텀 Blossom 서버 URL을 입력해주세요';

  @override
  String get blossomPopularServers => '인기 Blossom 서버';

  @override
  String get blossomServerUrlMustUseHttps => 'Blossom 서버 URL은 https://를 써야 해요';

  @override
  String get blueskyFailedToUpdateCrosspost => '크로스포스트 설정 업데이트에 실패했어요';

  @override
  String get blueskySignInRequired => 'Bluesky 설정을 관리하려면 로그인해주세요';

  @override
  String get blueskyPublishVideos => 'Bluesky에 영상 게시';

  @override
  String get blueskyEnabledSubtitle => '영상이 Bluesky에 게시돼요';

  @override
  String get blueskyDisabledSubtitle => '영상이 Bluesky에 게시되지 않아요';

  @override
  String get blueskyBackfillDisclosureTitle => '이전 동영상도 게시됩니다';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      '이 기능을 켜면 Divine이 오래된 동영상부터 Bluesky로 보내기 시작하며, 일일 한도를 무리하게 채우지 않습니다.';

  @override
  String get blueskyHandle => 'Bluesky 핸들';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => '상태';

  @override
  String get blueskyStatusReady => '계정이 준비됐어요';

  @override
  String get blueskyStatusPending => '계정을 준비하는 중...';

  @override
  String get blueskyStatusFailed => '계정 준비에 실패했어요';

  @override
  String get blueskyStatusDisabled => '계정이 비활성화됐어요';

  @override
  String get blueskyStatusNotLinked => '연결된 Bluesky 계정이 없어요';

  @override
  String get blueskyUsernameRequired =>
      'Bluesky에 게시하기 전에 divine.video 핸들을 설정하세요';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Bluesky 게시에는 등록된 username.divine.video 핸들이 필요해요.';

  @override
  String get blueskyUsernameSyncPending =>
      'Divine 핸들이 등록됐어요. Bluesky와 연결 중이니 잠시 후 다시 시도해 주세요.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Divine 핸들을 확인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get blueskySetUpHandle => '설정하기';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Bluesky 게시를 일시적으로 사용할 수 없어요. 다시 시도해 주세요.';

  @override
  String get searchSomethingWentWrong => '문제가 발생했어요';

  @override
  String get searchTryAgain => '다시 시도';

  @override
  String get searchForLists => '목록 검색';

  @override
  String get searchFindCuratedVideoLists => '큐레이션된 동영상 목록 찾기';

  @override
  String get searchEnterQuery => '검색어를 입력하세요';

  @override
  String get searchDiscoverSomethingInteresting => '흥미로운 것을 발견해보세요';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => '사람';

  @override
  String get searchPeopleLoadingLabel => '사람 검색 결과 불러오는 중';

  @override
  String get searchTagsSectionHeader => '태그';

  @override
  String get searchTagsLoadingLabel => '태그 검색 결과 불러오는 중';

  @override
  String get searchVideosSectionHeader => '영상';

  @override
  String get searchVideosLoadingLabel => '영상 검색 결과 불러오는 중';

  @override
  String get searchVideosSortOptionsLabel => '영상 결과 정렬';

  @override
  String get searchVideosSortTrending => '인기';

  @override
  String get searchVideosSortLoops => '루프 많은 순';

  @override
  String get searchVideosSortEngagement => '반응 많은 순';

  @override
  String get searchVideosSortRecent => '최신순';

  @override
  String get searchListsSectionHeader => '목록';

  @override
  String get searchListsLoadingLabel => '목록 결과 불러오는 중';

  @override
  String get cameraAgeRestriction => '콘텐츠를 만들려면 16세 이상이어야 해요';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker 릴레이는 wss://를 써야 해요 (ws://는 localhost에서만 허용돼요)';

  @override
  String get timeNow => '지금';

  @override
  String timeShortMinutes(int count) {
    return '$count분';
  }

  @override
  String timeShortHours(int count) {
    return '$count시간';
  }

  @override
  String timeShortDays(int count) {
    return '$count일';
  }

  @override
  String timeShortWeeks(int count) {
    return '$count주';
  }

  @override
  String timeShortMonths(int count) {
    return '$count개월';
  }

  @override
  String timeShortYears(int count) {
    return '$count년';
  }

  @override
  String get timeVerboseNow => '지금';

  @override
  String timeAgo(String time) {
    return '$time 전';
  }

  @override
  String get timeToday => '오늘';

  @override
  String get timeYesterday => '어제';

  @override
  String get timeJustNow => '방금';

  @override
  String timeMinutesAgo(int count) {
    return '$count분 전';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count시간 전';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count일 전';
  }

  @override
  String get draftTimeJustNow => '방금';

  @override
  String get contentLabelNudity => '노출';

  @override
  String get contentLabelSexualContent => '성적 콘텐츠';

  @override
  String get contentLabelPornography => '포르노';

  @override
  String get contentLabelGraphicMedia => '자극적인 미디어';

  @override
  String get contentLabelViolence => '폭력';

  @override
  String get contentLabelSelfHarm => '자해/자살';

  @override
  String get contentLabelDrugUse => '약물 사용';

  @override
  String get contentLabelAlcohol => '음주';

  @override
  String get contentLabelTobacco => '담배/흡연';

  @override
  String get contentLabelGambling => '도박';

  @override
  String get contentLabelProfanity => '욕설';

  @override
  String get contentLabelHateSpeech => '혐오 발언';

  @override
  String get contentLabelHarassment => '괴롭힘';

  @override
  String get contentLabelFlashingLights => '번쩍이는 빛';

  @override
  String get contentLabelAiGenerated => 'AI 생성';

  @override
  String get contentLabelDeepfake => '딥페이크';

  @override
  String get contentLabelSpam => '스팸';

  @override
  String get contentLabelScam => '사기/사기';

  @override
  String get contentLabelSpoiler => '스포일러';

  @override
  String get contentLabelMisleading => '오해의 소지';

  @override
  String get contentLabelSensitiveContent => '민감한 콘텐츠';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName님이 회원님의 동영상을 좋아해요';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName님이 회원님이 태그된 동영상을 좋아해요';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName님이 회원님의 댓글을 좋아해요';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName님이 회원님의 댓글을 좋아해요';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName님이 회원님의 동영상에 댓글을 남겼어요';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName님이 회원님을 팔로우하기 시작했어요';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName님이 회원님을 언급했어요';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName님이 회원님의 동영상을 리포스트했어요';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName님이 새 영상을 게시했습니다';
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
      other: '바인 $count개',
    );
    return '$actorName님이 내 $_temp0를 $listName에 추가했어요';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName님이 회원님의 댓글에 답글을 남겼습니다';
  }

  @override
  String get notificationAndConnector => '및';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '외 $count명',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => '새로운 업데이트가 있어요';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => '댓글을 불러오지 못했어요';

  @override
  String get commentsErrorNotAuthenticatedComment => '댓글을 쓰려면 로그인하세요';

  @override
  String get commentsErrorPostCommentFailed => '댓글을 올리지 못했어요';

  @override
  String get commentsErrorPostReplyFailed => '답글을 올리지 못했어요';

  @override
  String get commentsErrorEditFailed => '댓글을 수정하지 못했어요';

  @override
  String get commentsErrorNotAuthenticatedInteract => '참여하려면 로그인하세요';

  @override
  String get commentsErrorVoteFailed => '댓글 투표에 실패했어요';

  @override
  String get commentsErrorBlockFailed => '사용자를 차단하지 못했어요';

  @override
  String get commentsErrorDeleteFailed => '댓글을 삭제하지 못했어요';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '댓글 $count개',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '새 댓글 $count개';
  }

  @override
  String get commentsVideoReplyPending => '게시 중…';

  @override
  String get commentsVideoReplyPendingSemanticLabel => '동영상 답글을 게시하는 중입니다';

  @override
  String get commentsSortRecent => '최신순';

  @override
  String get commentsSortTop => '인기순';

  @override
  String get commentsSortSemanticLabel => '댓글 정렬';

  @override
  String get commentsHiddenToggleSemanticLabel => '숨긴 댓글 보기';

  @override
  String get commentsHiddenNotice => '크리에이터가 일부러 이 댓글들을 숨겼어요.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Divine에서 내가 숨긴 댓글이에요. 다른 앱과 사이트에서는 여전히 보일 수 있으니 해로운 내용은 신고해 주세요.';

  @override
  String get commentHiddenReportPrompt => '이 댓글도 신고할까요?';

  @override
  String get commentHiddenReportAction => '신고';

  @override
  String get commentHiddenByCreator => '크리에이터가 숨김';

  @override
  String get commentHiddenByYou => '내가 숨김';

  @override
  String get commentOptionsHideLabel => '댓글 숨기기';

  @override
  String get commentOptionsHideSemanticLabel => '내 동영상에서 이 댓글 숨기기';

  @override
  String get commentOptionsShowLabel => '댓글 보이기';

  @override
  String get commentOptionsShowSemanticLabel => '내 동영상에서 이 댓글 다시 보이기';

  @override
  String get commentsErrorModerationFailed => '숨긴 댓글을 업데이트하지 못했어요. 다시 시도해 주세요.';

  @override
  String get commentReply => '답글';

  @override
  String get commentReplySemanticLabel => '댓글에 답글 달기';

  @override
  String get commentUpvoteLabel => '댓글 추천';

  @override
  String get commentRemoveUpvoteLabel => '추천 취소';

  @override
  String get commentDownvoteLabel => '댓글 비추천';

  @override
  String get commentRemoveDownvoteLabel => '비추천 취소';

  @override
  String get commentsInputHint => '댓글 추가...';

  @override
  String get commentsInputHintEdit => '댓글 수정...';

  @override
  String get commentsEmptyTitle => '아직 댓글이 없어요';

  @override
  String get commentsEmptySubtitle => '첫 댓글을 남겨보세요!';

  @override
  String get draftUntitled => '제목 없음';

  @override
  String get contentWarningNone => '없음';

  @override
  String get textBackgroundNone => '없음';

  @override
  String get textBackgroundSolid => '불투명';

  @override
  String get textBackgroundHighlight => '하이라이트';

  @override
  String get textBackgroundTransparent => '투명';

  @override
  String get textAlignLeft => '왼쪽';

  @override
  String get textAlignRight => '오른쪽';

  @override
  String get textAlignCenter => '가운데';

  @override
  String get cameraPermissionWebUnsupportedTitle => '카메라는 아직 웹에서 지원되지 않습니다';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      '카메라 촬영 및 녹화는 웹 버전에서 아직 사용할 수 없습니다.';

  @override
  String get cameraPermissionBackToFeed => '피드로 돌아가기';

  @override
  String get cameraCouldNotStart => '카메라를 시작할 수 없어요';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine은 Mac 카메라나 iPhone으로만 촬영할 수 있어요.\nMacBook이라면 덮개를 열어 주세요. 아니라면 iPhone을 가까이 가져온 다음 다시 시도해 보세요.';

  @override
  String get cameraUnsupportedPlatform =>
      '이 플랫폼에서는 아직 카메라를 사용할 수 없어요.\n영상 둘러보기와 재생은 계속할 수 있어요.';

  @override
  String get cameraPermissionErrorTitle => '권한 오류';

  @override
  String get cameraPermissionErrorDescription => '권한을 확인하는 중 문제가 발생했습니다.';

  @override
  String get cameraPermissionRetry => '다시 시도';

  @override
  String get cameraPermissionAllowAccessTitle => '카메라 및 마이크 접근 허용';

  @override
  String get cameraPermissionAllowAccessDescription =>
      '이렇게 하면 앱에서 바로 동영상을 촬영하고 편집할 수 있으며, 그 외 용도는 없습니다.';

  @override
  String get cameraPermissionGoToSettings => '설정으로 이동';

  @override
  String get videoRecorderWhySixSecondsTitle => '왜 6초인가요?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      '짧은 클립은 자발성을 위한 공간을 만듭니다. 6초 형식은 순간이 일어나는 그대로 진정성 있는 순간을 포착하는 데 도움이 됩니다.';

  @override
  String get videoRecorderWhySixSecondsButton => '알겠어요!';

  @override
  String get videoRecorderUploadTitle => '왜 업로드가 없나요?';

  @override
  String get videoRecorderUploadBody =>
      'Divine에서 보는 콘텐츠는 사람이 만든 것입니다. 가공되지 않고 그 순간에 촬영된 것이죠. 고도로 제작되거나 AI로 생성된 업로드를 허용하는 플랫폼과는 달리, 우리는 카메라 직촬 경험의 진정성을 우선시합니다.';

  @override
  String get videoRecorderUploadBodyDetail =>
      '제작을 앱 안에서 유지함으로써, 콘텐츠가 실제이며 편집되지 않았음을 더 잘 보장할 수 있습니다. 그 진정성을 보호하고 커뮤니티를 합성 콘텐츠로부터 최대한 자유롭게 유지하기 위해, 현재로서는 외부 갤러리 업로드를 열어두지 않고 있습니다.';

  @override
  String get videoRecorderUploadBodyCta => '진짜를 찍으려면 Capture나 Classic으로 전환하세요.';

  @override
  String get videoRecorderUploadLearnMore => '검증이 어떻게 작동하는지 알아보기';

  @override
  String get videoRecorderAutosaveFoundTitle => '작업 중인 항목을 찾았습니다';

  @override
  String get videoRecorderAutosaveFoundSubtitle => '중단한 부분에서 계속하시겠어요?';

  @override
  String get videoRecorderAutosaveContinueButton => '네, 계속하기';

  @override
  String get videoRecorderAutosaveDiscardButton => '아니요, 새 동영상 시작';

  @override
  String get videoRecorderAutosaveRestoreFailure => '임시저장을 복원할 수 없습니다';

  @override
  String get videoRecorderStopRecordingTooltip => '녹화 중지';

  @override
  String get videoRecorderStartRecordingTooltip => '녹화 시작';

  @override
  String get videoRecorderRecordingTapToStopLabel => '녹화 중. 아무 곳이나 탭하여 중지';

  @override
  String get videoRecorderTapToStartLabel => '아무 곳이나 탭하여 녹화 시작';

  @override
  String get videoRecorderDeleteLastClipLabel => '마지막 클립 삭제';

  @override
  String get videoRecorderSwitchCameraLabel => '카메라 전환';

  @override
  String get videoRecorderToggleDualCameraLabel => '두 카메라로 동시에 촬영';

  @override
  String get videoRecorderDualCameraSwapLabel => '카메라 위치 바꾸기';

  @override
  String get videoRecorderDualCameraShapeHint => '세로형과 정사각형 전환';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return '$zoom×로 확대';
  }

  @override
  String get videoRecorderToggleGridLabel => '그리드 전환';

  @override
  String get videoRecorderSoundLockedHint =>
      '클립이 이 사운드에 맞춰져 있어요. 다른 사운드를 고르려면 클립을 삭제하세요.';

  @override
  String get videoRecorderClipDeletedMessage => '클립이 휴지통으로 이동되었습니다';

  @override
  String get videoRecorderClipUndoLabel => '실행 취소';

  @override
  String get libraryTrashEmptyTitle => '휴지통이 비어 있습니다';

  @override
  String get libraryTrashEmptySubtitle => '삭제된 클립은 영구 삭제되기 전 30일 동안 여기에 보관됩니다.';

  @override
  String get libraryTrashRestoreLabel => '복원';

  @override
  String get libraryTrashDeleteNowLabel => '지금 삭제';

  @override
  String get libraryTrashEmptyAllLabel => '휴지통 비우기';

  @override
  String get libraryTrashDeleteConfirmTitle => '지금 클립을 삭제할까요?';

  @override
  String get libraryTrashDeleteConfirmMessage => '이 작업은 클립을 휴지통에서 바로 삭제합니다.';

  @override
  String get libraryTrashEmptyConfirmTitle => '휴지통을 비울까요?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개',
      one: '클립 1개',
    );
    return '이 작업은 휴지통에서 $_temp0를 바로 영구 삭제합니다.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 복원했어요',
      one: '클립을 복원했어요',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 영구 삭제했어요',
      one: '클립을 영구 삭제했어요',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => '동영상 녹화기 닫기';

  @override
  String get videoRecorderContinueToEditorLabel => '동영상 편집기로 계속';

  @override
  String get videoRecorderCameraPreviewLabel => '카메라 미리보기';

  @override
  String get videoRecorderCameraPreviewFocusHint => '카메라 초점 맞추기';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return '$mode 모드로 전환';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      '동영상을 만들지 못했습니다. 다시 시도해 주세요.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count컷 남음',
      zero: '남은 컷 없음',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => '플래시 전환';

  @override
  String get videoRecorderCycleTimerLabel => '타이머 전환';

  @override
  String get videoRecorderToggleAspectRatioLabel => '화면 비율 전환';

  @override
  String get videoRecorderRailFlashLabel => '플래시';

  @override
  String get videoRecorderRailFlipLabel => '뒤집기';

  @override
  String get videoRecorderRailAspectRatioLabel => '화면 비율';

  @override
  String get videoRecorderRailTimerLabel => '타이머';

  @override
  String get videoRecorderRailGhostFrameLabel => '고스트 프레임';

  @override
  String get videoRecorderGhostFrameOff => '끔';

  @override
  String get videoRecorderGhostFrameLastTake => '마지막 촬영';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      '마지막 촬영이 끝난 지점을 보고 바로 거기서 이어서 찍어요.';

  @override
  String get videoRecorderGhostFrameLoopStart => '루프 시작';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      '영상의 첫 프레임을 보고 거기서 끝내면 루프가 자연스럽게 이어져요.';

  @override
  String get videoRecorderRailDualCameraLabel => '듀얼 카메라';

  @override
  String get videoRecorderRailShowOptionsLabel => '카메라 옵션 표시';

  @override
  String get videoRecorderRailHideOptionsLabel => '카메라 옵션 숨기기';

  @override
  String get videoRecorderOpenCameraSettingsLabel => '카메라 설정 열기';

  @override
  String get videoRecorderRailCameraSettingsLabel => '설정';

  @override
  String get videoRecorderCameraSettingsTitle => '카메라 설정';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => '뷰파인더';

  @override
  String get videoRecorderCameraSettingsGridLabel => '그리드';

  @override
  String get videoRecorderCameraSettingsGridHint => '화면을 3등분하는 선을 보여줘요';

  @override
  String get videoRecorderCameraSettingsGridThirds => '3등분';

  @override
  String get videoRecorderCameraSettingsGridHalves => '2등분';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      '분할 화면을 위해 가운데를 지나는 선을 보여줘요';

  @override
  String get videoRecorderCameraSettingsGridQuarters => '4등분';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint => '화면을 4등분하는 선을 보여줘요';

  @override
  String get videoRecorderCameraSettingsGridSquares => '모눈';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint => '촘촘한 모눈 선을 보여줘요';

  @override
  String get videoRecorderCameraSettingsLevelLabel => '수평계';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      '카메라가 수평이 되면 초록색으로 바뀌는 선을 보여줘요';

  @override
  String get videoRecorderCameraSettingsExposureSection => '노출';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => '밝기';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => '노출 고정';

  @override
  String get videoRecorderCameraSettingsExposureLockHint => '클립마다 밝기를 똑같이 유지해요';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => '저조도 부스트';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      '어두운 장면을 밝게 해 주지만 영상이 끊겨 보일 수 있어요';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => '슬로 모션';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => '보통 속도';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => '절반 속도';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => '4분의 1 속도';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => '8분의 1 속도';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed · ${fps}fps, 소리 없음';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      '오디오를 추가한 동안에는 쓸 수 없어요';

  @override
  String get videoRecorderCameraSettingsModeAuto => '자동';

  @override
  String get videoRecorderCameraSettingsModeManual => '수동';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel => '수동 노출';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ISO와 셔터 속도를 직접 설정해요. 밝기, 저조도 부스트, 자동 플래시는 꺼져요.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => '셔터 속도';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator초';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => '초점';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => '초점 고정';

  @override
  String get videoRecorderCameraSettingsFocusLockHint => '초점을 현재 거리에 유지해요';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => '수동 초점';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      '초점을 직접 맞춰요. 드래그하는 동안 선명한 가장자리가 빨갛게 표시돼요.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => '거리';

  @override
  String get videoRecorderCameraSettingsFocusNear => '가까이';

  @override
  String get videoRecorderCameraSettingsFocusFar => '멀리';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => '화이트 밸런스';

  @override
  String get videoRecorderCameraSettingsLightLabel => '조명';

  @override
  String get videoRecorderWhiteBalanceAuto => '자동';

  @override
  String get videoRecorderWhiteBalanceIncandescent => '백열등';

  @override
  String get videoRecorderWhiteBalanceFluorescent => '형광등';

  @override
  String get videoRecorderWhiteBalanceDaylight => '주광';

  @override
  String get videoRecorderWhiteBalanceCloudy => '흐림';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel => '화이트 밸런스 고정';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      '클립마다 색감을 똑같이 유지해요';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      '자동일 때만 사용할 수 있어요';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel => '수동 화이트 밸런스';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      '색온도와 틴트를 직접 설정해요.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => '스타일';

  @override
  String get videoRecorderCameraSettingsSharpenHint => '뷰파인더가 아닌 편집기에서 보여요';

  @override
  String get videoRecorderFilterOriginal => '원본';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => '필터 표시';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      '녹화 버튼 옆에서 필터를 고르거나 뷰파인더를 스와이프해요';

  @override
  String get videoRecorderNextFilterAction => '다음 필터';

  @override
  String get videoRecorderPreviousFilterAction => '이전 필터';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return '필터: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => '마이크';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => '자동';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      '카메라가 마이크를 골라요';

  @override
  String get videoRecorderMicrophoneBuiltIn => '휴대폰 마이크';

  @override
  String get videoRecorderMicrophoneWired => '유선';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => '블루투스';

  @override
  String get videoRecorderMicrophoneBluetoothHint => '블루투스, 낮은 품질로 녹음돼요';

  @override
  String get videoRecorderCameraSettingsResetLabel => '모두 초기화';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      '카메라를 뒤집거나 닫으면 노출, 초점, 화이트 밸런스가 자동으로 돌아가요.';

  @override
  String get videoRecorderStabilizationLabel => '흔들림 보정';

  @override
  String get videoRecorderStabilizationModeOff => '끔';

  @override
  String get videoRecorderStabilizationModeStandard => '표준';

  @override
  String get videoRecorderStabilizationModeCinematic => '시네마틱';

  @override
  String get videoRecorderStabilizationModeCinematicExtended => '시네마틱 확장';

  @override
  String get videoRecorderStabilizationModePreviewOptimized => '미리보기 최적화';

  @override
  String get videoRecorderStabilizationModeLowLatency => '낮은 지연 시간';

  @override
  String get videoRecorderStabilizationModeAuto => '자동';

  @override
  String get videoRecorderFlashValueOff => '끔';

  @override
  String get videoRecorderFlashValueOn => '켬';

  @override
  String get videoRecorderFlashValueAuto => '자동';

  @override
  String get videoRecorderTimerValueOff => '끔';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3초';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5초';

  @override
  String get videoRecorderTimerValueTenSeconds => '10초';

  @override
  String get videoRecorderAspectRatioValueSquare => '정사각형';

  @override
  String get videoRecorderAspectRatioValueVertical => '세로';

  @override
  String get videoRecorderCameraValueFront => '전면 카메라';

  @override
  String get videoRecorderCameraValueBack => '후면 카메라';

  @override
  String get videoRecorderLibraryEmptyLabel => '클립 보관함, 클립 없음';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: '클립 보관함 열기, $clipCount개 클립',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: '스톱모션 보관함 열기, $frameCount개 프레임',
      zero: '스톱모션 보관함 열기',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => '카메라';

  @override
  String get videoEditorOpenCameraSemanticLabel => '카메라 열기';

  @override
  String get videoEditorLibraryLabel => '라이브러리';

  @override
  String get videoEditorTextLabel => '텍스트';

  @override
  String get videoEditorDrawLabel => '그리기';

  @override
  String get videoEditorCensorLabel => '가리기';

  @override
  String get videoEditorBlurLabel => '흐리게';

  @override
  String get videoEditorFilterLabel => '필터';

  @override
  String get videoEditorTuneLabel => '조정';

  @override
  String get videoEditorEffectsLabel => '효과';

  @override
  String get videoEditorOpenEffectsSemanticLabel => '효과 편집기 열기';

  @override
  String get videoEditorEffectNone => '없음';

  @override
  String get videoEditorEffectGlitch => '글리치';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => '픽셀화';

  @override
  String get videoEditorEffectRgbSplit => 'RGB 분리';

  @override
  String get videoEditorEffectTvStatic => '노이즈';

  @override
  String get videoEditorEffectPixelPulse => '픽셀 펄스';

  @override
  String get videoEditorEffectOldFilm => '오래된 필름';

  @override
  String get videoEditorEffectStrobe => '스트로브';

  @override
  String get videoEditorEffectNegativeFlash => '네거티브 플래시';

  @override
  String get videoEditorEffectVignette => '비네트';

  @override
  String get videoEditorEffectBlockGlitch => '블록 글리치';

  @override
  String get videoEditorEffectFilmGrain => '필름 그레인';

  @override
  String get videoEditorEffectSignalInterference => '신호 간섭';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => '흔들림';

  @override
  String get videoEditorEffectZoomPulse => '줌 펄스';

  @override
  String get videoEditorEffectMirror => '미러';

  @override
  String get videoEditorEffectKaleidoscope => '만화경';

  @override
  String get videoEditorEffectSplitScreen => '분할 화면';

  @override
  String get videoEditorEffectWave => '웨이브';

  @override
  String get videoEditorEffectGlow => '글로우';

  @override
  String get videoEditorEffectEcho => '에코';

  @override
  String get videoEditorEffectTimeSplit => '타임 스플릿';

  @override
  String get videoEditorEffectTimeMirror => '타임 미러';

  @override
  String get videoEditorEffectLenticular => '렌티큘러 카드';

  @override
  String get videoEditorEffectLongExposure => '장노출';

  @override
  String get videoEditorEffectMotionOnly => '움직임만';

  @override
  String get videoEditorEffectStutter => '스터터';

  @override
  String get videoEditorEffectTimeWarp => '타임 워프';

  @override
  String get videoEditorEffectCloneTrail => '클론 트레일';

  @override
  String get videoEditorEffectTapeRewind => '테이프 되감기';

  @override
  String get videoEditorEffectDatamosh => '데이터모시';

  @override
  String get videoEditorEffectPixelSort => '픽셀 정렬';

  @override
  String get videoEditorEffectDeepFried => '딥프라이드';

  @override
  String get videoEditorEffectPixelStretch => '픽셀 늘이기';

  @override
  String get videoEditorEffectFisheye => '피시아이';

  @override
  String get videoEditorEffectPinch => '핀치';

  @override
  String get videoEditorEffectDrops => '물방울';

  @override
  String get videoEditorEffectLightLeak => '빛 번짐';

  @override
  String get videoEditorEffectLightRays => '빛줄기';

  @override
  String get videoEditorEffectAnamorphic => '아나모픽';

  @override
  String get videoEditorEffectPrism => '프리즘';

  @override
  String get videoEditorEffectWindowLight => '창문 빛';

  @override
  String get videoEditorEffectSpotlight => '스포트라이트';

  @override
  String get videoEditorEffectDisco => '디스코';

  @override
  String get videoEditorEffectLaser => '레이저';

  @override
  String get videoEditorEffectLightning => '번개';

  @override
  String get videoEditorEffectLensFlare => '렌즈 플레어';

  @override
  String get videoEditorEffectPoliceLights => '경광등';

  @override
  String get videoEditorEffectAurora => '오로라';

  @override
  String get videoEditorEffectFirelight => '모닥불 빛';

  @override
  String get videoEditorEffectBlackLight => '블랙라이트';

  @override
  String get videoEditorEffectInstantPhoto => '즉석 사진';

  @override
  String get videoEditorEffectWebcam => '웹캠 2005';

  @override
  String get videoEditorEffectBrokenScreen => '깨진 화면';

  @override
  String get videoEditorEffectDigitalRain => '디지털 비';

  @override
  String get videoEditorEffectChalkboard => '칠판';

  @override
  String get videoEditorEffectUnderwater => '물속';

  @override
  String get videoEditorEffectBlackHole => '블랙홀';

  @override
  String get videoEditorEffectInsectEye => '곤충 눈';

  @override
  String get videoEditorEffectStarGlint => '별빛 반짝임';

  @override
  String get videoEditorEffectTilt3d => '3D 기울이기';

  @override
  String get videoEditorEffectFrozenWindow => '멈춘 창';

  @override
  String get videoEditorEffectPixelDust => '픽셀 먼지';

  @override
  String get videoEditorEffectRobotVision => '로봇 시야';

  @override
  String get videoEditorEffectKnitted => '니트';

  @override
  String get videoEditorEffectLineRelief => '라인 릴리프';

  @override
  String get videoEditorEffectFunhouseMirror => '요술 거울';

  @override
  String get videoEditorEffectMirrorLake => '거울 호수';

  @override
  String get videoEditorEffectFrost => '성에';

  @override
  String get videoEditorEffectNeonFrame => '네온 프레임';

  @override
  String get videoEditorEffectPassingCar => '지나가는 자동차';

  @override
  String get videoEditorEffectPhotoRain => '사진 비';

  @override
  String get videoEditorEffectScratchArt => '스크래치 아트';

  @override
  String get videoEditorEffectVinyl => '레코드판';

  @override
  String get videoEditorEffectSandstorm => '모래 폭풍';

  @override
  String get videoEditorEffectSnow => '눈';

  @override
  String get videoEditorEffectConfetti => '색종이';

  @override
  String get videoEditorEffectHearts => '하트';

  @override
  String get videoEditorEffectSparkles => '반짝이';

  @override
  String get videoEditorEffectRain => '비';

  @override
  String get videoEditorEffectLeaves => '낙엽';

  @override
  String get videoEditorEffectBlossoms => '벚꽃';

  @override
  String get videoEditorEffectBubbles => '비눗방울';

  @override
  String get videoEditorEffectBokeh => '보케';

  @override
  String get videoEditorEffectMusicNotes => '음표';

  @override
  String get videoEditorEffectStars => '별';

  @override
  String get videoEditorEffectFireflies => '반딧불이';

  @override
  String get videoEditorEffectEmbers => '불씨';

  @override
  String get videoEditorEffectMoney => '돈';

  @override
  String get videoEditorEffectBalloons => '풍선';

  @override
  String get videoEditorEffectEmojiRain => '이모지 비';

  @override
  String get videoEditorEffectFireworks => '불꽃놀이';

  @override
  String get videoEditorEffectFog => '안개';

  @override
  String get videoEditorEffectButterflies => '나비';

  @override
  String get videoEditorEffectFlames => '불길';

  @override
  String get videoEditorEffectShootingStars => '별똥별';

  @override
  String get videoEditorEffectPaperPlanes => '종이비행기';

  @override
  String get videoEditorEffectStreamers => '종이테이프';

  @override
  String get videoEditorEffectDandelions => '민들레 홀씨';

  @override
  String get videoEditorEffectBats => '박쥐';

  @override
  String get videoEditorEffectStarFlight => '별 비행';

  @override
  String get videoEditorEffectColorPowder => '컬러 파우더';

  @override
  String get videoEditorEffectTiltShift => '틸트 시프트';

  @override
  String get videoEditorEffectZoomBlur => '줌 블러';

  @override
  String get videoEditorEffectSpinBlur => '스핀 블러';

  @override
  String get videoEditorEffectHandheldSway => '핸드헬드 카메라';

  @override
  String get videoEditorEffectSpeedLines => '집중선';

  @override
  String get videoEditorEffectShockwave => '충격파';

  @override
  String get videoEditorEffectSubwoofer => '서브우퍼';

  @override
  String get videoEditorEffectHeartbeat => '심장 박동';

  @override
  String get videoEditorEffectSlowZoom => '슬로 줌';

  @override
  String get videoEditorEffectPlasma => '플라즈마';

  @override
  String get videoEditorEffectEnergyWave => '에너지 파동';

  @override
  String get videoEditorEffectSmokeBurst => '연기 폭발';

  @override
  String get videoEditorEffectComic => '만화';

  @override
  String get videoEditorEffectSwirl => '소용돌이';

  @override
  String get videoEditorEffectRipple => '물결';

  @override
  String get videoEditorEffectFlutedGlass => '플루티드 글라스';

  @override
  String get videoEditorEffectFrostedGlass => '젖빛 유리';

  @override
  String get videoEditorEffectTunnel => '터널';

  @override
  String get videoEditorEffectSpiralTunnel => '나선 터널';

  @override
  String get videoEditorEffectHeatHaze => '아지랑이';

  @override
  String get videoEditorEffectShatteredGlass => '깨진 유리';

  @override
  String get videoEditorEffectTinyPlanet => '리틀 플래닛';

  @override
  String get videoEditorEffectEightBit => '8비트';

  @override
  String get videoEditorEffectAnaglyph => '3D 안경';

  @override
  String get videoEditorEffectCamcorder => '캠코더';

  @override
  String get videoEditorEffectHandheld => '휴대용 게임기 화면';

  @override
  String get videoEditorEffectFilmBurn => '필름 번';

  @override
  String get videoEditorEffectLedWall => 'LED 전광판';

  @override
  String get videoEditorEffectCctv => 'CCTV 화면';

  @override
  String get videoEditorEffectRiso => '리소 인쇄';

  @override
  String get videoEditorEffectPopArt => '팝 아트';

  @override
  String get videoEditorEffectPaperCut => '페이퍼 컷';

  @override
  String get videoEditorEffectCrossStitch => '십자수';

  @override
  String get videoEditorEffectBricks => '블록';

  @override
  String get videoEditorEffectWatercolor => '수채화';

  @override
  String get videoEditorEffectOilPaint => '유화';

  @override
  String get videoEditorEffectPencilSketch => '연필 스케치';

  @override
  String get videoEditorEffectNeonEdges => '네온 엣지';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => '스테인드글라스';

  @override
  String get videoEditorEffectThermal => '열화상';

  @override
  String get videoEditorEffectNightVision => '야간 투시';

  @override
  String get videoEditorEffectXRay => '엑스레이';

  @override
  String get videoEditorEffectHologram => '홀로그램';

  @override
  String get videoEditorEffectEmboss => '엠보싱';

  @override
  String get videoEditorEffectBlueprint => '청사진';

  @override
  String get videoEditorEffectTealOrange => '틸 & 오렌지';

  @override
  String get videoEditorEffectWarmFilm => '웜 필름';

  @override
  String get videoEditorEffectSlideFilm => '슬라이드 필름';

  @override
  String get videoEditorEffectCoolFilm => '쿨 필름';

  @override
  String get videoEditorEffectMatte => '매트';

  @override
  String get videoEditorEffectBleachBypass => '블리치 바이패스';

  @override
  String get videoEditorEffectCrossProcess => '크로스 프로세스';

  @override
  String get videoEditorEffectGoldenHour => '골든 아워';

  @override
  String get videoEditorEffectMoonlight => '달빛';

  @override
  String get videoEditorEffectSilver => '실버';

  @override
  String get videoEditorEffectInfrared => '적외선';

  @override
  String get videoEditorEffectHorror => '호러';

  @override
  String get videoEditorEffectColorSplash => '컬러 포인트';

  @override
  String get videoEditorEffectCyberpunk => '사이버펑크';

  @override
  String get videoEditorEffectVaporwave => '베이퍼웨이브';

  @override
  String get videoEditorEffectRainbowCycle => '무지개 순환';

  @override
  String get videoEditorEffectCategoryRetro => '레트로';

  @override
  String get videoEditorEffectCategoryArt => '아트';

  @override
  String get videoEditorEffectCategoryGlitch => '글리치';

  @override
  String get videoEditorEffectCategoryDistort => '왜곡';

  @override
  String get videoEditorEffectCategoryLight => '빛';

  @override
  String get videoEditorEffectCategoryMotion => '모션';

  @override
  String get videoEditorEffectCategoryTime => '시간';

  @override
  String get videoEditorEffectCategoryParticles => '파티클';

  @override
  String get videoEditorEffectCategoryLooks => '룩';

  @override
  String get videoEditorEffectCategoryIntro => '인트로';

  @override
  String get videoEditorEffectCategoryOutro => '아웃트로';

  @override
  String get videoEditorEffectCategoryFavorites => '즐겨찾기';

  @override
  String get videoEditorEffectCategoryOnVideo => '이 영상에 적용됨';

  @override
  String get videoEditorEffectCategoryRecent => '최근 사용';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effect 즐겨찾기에 추가';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effect 즐겨찾기에서 삭제';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effect 즐겨찾기에 추가됨';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effect 즐겨찾기에서 삭제됨';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      '즐겨찾기를 업데이트하지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorEffectShapeFadeColor => '페이드 색상, 검정에서 흰색';

  @override
  String get videoEditorEffectShapeCircleSoftness => '가장자리 부드러움';

  @override
  String get videoEditorEffectShapeCinemaBars => '막대 개수';

  @override
  String get videoEditorEffectShapeCurtainFolds => '주름 개수';

  @override
  String get videoEditorEffectShapeFocusBlur => '흐림 강도';

  @override
  String get videoEditorEffectShapeTvGlow => '글로우 크기';

  @override
  String get videoEditorEffectShapeCountdownWear => '필름 마모';

  @override
  String get videoEditorEffectShapeGlitchBlocks => '블록 모양, 정사각형에서 줄무늬까지';

  @override
  String get videoEditorEffectShapePixelateSize => '픽셀 크기';

  @override
  String get videoEditorEffectShapeShutterBlades => '날개 개수';

  @override
  String get videoEditorEffectShapeBlindsSlats => '슬랫 개수';

  @override
  String get videoEditorEffectShapeInkDrops => '잉크 방울 개수';

  @override
  String get videoEditorEffectShapeZipperTeeth => '지퍼 이빨 크기';

  @override
  String get videoEditorEffectShapeFogDensity => '김 서림 농도';

  @override
  String get videoEditorEffectShapeWipes => '닦는 횟수';

  @override
  String get videoEditorEffectShapeFlakeSize => '눈송이 크기';

  @override
  String get videoEditorEffectShapeCoinSize => '동전 크기';

  @override
  String get videoEditorEffectShapeBalloonSize => '풍선 크기';

  @override
  String get videoEditorEffectShapeCloudSize => '구름 크기';

  @override
  String get videoEditorEffectShapePetalSize => '꽃잎 크기';

  @override
  String get videoEditorEffectFadeIn => '페이드 인';

  @override
  String get videoEditorEffectFadeOut => '페이드 아웃';

  @override
  String get videoEditorEffectCircleOpen => '원형 열기';

  @override
  String get videoEditorEffectCircleClose => '원형 닫기';

  @override
  String get videoEditorEffectCinemaOpen => '시네마 열기';

  @override
  String get videoEditorEffectCinemaClose => '시네마 닫기';

  @override
  String get videoEditorEffectCurtainOpen => '커튼 열기';

  @override
  String get videoEditorEffectCurtainClose => '커튼 닫기';

  @override
  String get videoEditorEffectFocusIn => '포커스 인';

  @override
  String get videoEditorEffectFocusOut => '포커스 아웃';

  @override
  String get videoEditorEffectTvOn => 'TV 켜기';

  @override
  String get videoEditorEffectTvOff => 'TV 끄기';

  @override
  String get videoEditorEffectCountdown => '카운트다운';

  @override
  String get videoEditorEffectGlitchIn => '글리치 인';

  @override
  String get videoEditorEffectGlitchOut => '글리치 아웃';

  @override
  String get videoEditorEffectPixelateIn => '픽셀화 인';

  @override
  String get videoEditorEffectPixelateOut => '픽셀화 아웃';

  @override
  String get videoEditorEffectShutterOpen => '셔터 열기';

  @override
  String get videoEditorEffectShutterClose => '셔터 닫기';

  @override
  String get videoEditorEffectBlindsOpen => '블라인드 열기';

  @override
  String get videoEditorEffectBlindsClose => '블라인드 닫기';

  @override
  String get videoEditorEffectEyesOpen => '눈 뜨기';

  @override
  String get videoEditorEffectEyesClose => '눈 감기';

  @override
  String get videoEditorEffectInkIn => '잉크 인';

  @override
  String get videoEditorEffectInkOut => '잉크 아웃';

  @override
  String get videoEditorEffectZipperOpen => '지퍼 열기';

  @override
  String get videoEditorEffectZipperClose => '지퍼 닫기';

  @override
  String get videoEditorEffectBurnIn => '번 인';

  @override
  String get videoEditorEffectBurnOut => '번 아웃';

  @override
  String get videoEditorEffectFoggyGlass => '김 서린 유리';

  @override
  String get videoEditorEffectFoggedUp => '김이 서리는 유리';

  @override
  String get videoEditorEffectSnowWiper => '눈 와이퍼';

  @override
  String get videoEditorEffectSnowedIn => '눈에 덮임';

  @override
  String get videoEditorEffectDayNight => '낮과 밤';

  @override
  String get videoEditorEffectFourSeasons => '사계절';

  @override
  String get videoEditorEffectCube => '큐브';

  @override
  String get videoEditorEffectBurningMotion => '불타는 움직임';

  @override
  String get videoEditorEffectEmojiMosaic => '이모지 모자이크';

  @override
  String get videoEditorEffectSandDrawing => '모래 그림';

  @override
  String get videoEditorEffectSnowCover => '쌓이는 눈';

  @override
  String get videoEditorEffectSparkler => '스파클라';

  @override
  String get videoEditorEffectGhosts => '유령';

  @override
  String get videoEditorEffectEndlessZoom => '무한 줌';

  @override
  String get videoEditorEffectZoetrope => '조이트로프';

  @override
  String get videoEditorEffectDoodleNotebook => '낙서장';

  @override
  String get videoEditorEffectHeartBokeh => '하트 보케';

  @override
  String get videoEditorEffectConfettiCannon => '색종이 대포';

  @override
  String get videoEditorEffectScratchOff => '긁어서 보기';

  @override
  String get videoEditorEffectScratchCard => '스크래치 카드';

  @override
  String get videoEditorEffectBalloonsAway => '날아가는 풍선';

  @override
  String get videoEditorEffectBalloonWall => '풍선 벽';

  @override
  String get videoEditorEffectCloudsPart => '걷히는 구름';

  @override
  String get videoEditorEffectCloudsClose => '덮이는 구름';

  @override
  String get videoEditorEffectPetalsAway => '날아가는 꽃잎';

  @override
  String get videoEditorEffectRosePetals => '장미 꽃잎';

  @override
  String get videoEditorFilterCategoryNatural => '내추럴';

  @override
  String get videoEditorFilterCategoryVibrant => '비비드';

  @override
  String get videoEditorFilterCategoryWarm => '웜';

  @override
  String get videoEditorFilterCategoryCool => '쿨';

  @override
  String get videoEditorFilterCategoryVintage => '빈티지';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => '흑백';

  @override
  String get videoEditorFilterCategoryTints => '틴트';

  @override
  String get videoEditorEffectSearchHint => '효과 검색';

  @override
  String get videoEditorEffectSearchNoResults =>
      '효과를 찾을 수 없어요. 다른 단어로 검색해 보세요.';

  @override
  String get videoEditorFilterSearchHint => '필터 검색';

  @override
  String get videoEditorFilterSearchNoResults =>
      '필터를 찾을 수 없어요. 다른 단어로 검색해 보세요.';

  @override
  String get videoEditorPickerSearchClose => '검색 닫기';

  @override
  String get videoEditorFilterSettingsOpen => '필터 설정';

  @override
  String get videoEditorFilterLightTitle => '라이트';

  @override
  String get videoEditorFilterLightReset => '라이트 초기화';

  @override
  String get videoEditorFilterColorReset => '컬러 초기화';

  @override
  String get videoEditorFilterOverlayTitle => '오버레이';

  @override
  String get videoEditorFilterOverlayReset => '오버레이 초기화';

  @override
  String get videoEditorFilterCastTitle => '색조';

  @override
  String get videoEditorFilterCastReset => '색조 초기화';

  @override
  String get videoEditorFilterBalanceTitle => '컬러 밸런스';

  @override
  String get videoEditorFilterBalanceReset => '컬러 밸런스 초기화';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => '개수';

  @override
  String get videoEditorDropsSizeLabel => '크기';

  @override
  String get videoEditorDropsSpeedLabel => '속도';

  @override
  String get videoEditorDropsFrostLabel => '서리 효과';

  @override
  String get videoEditorDropsFringesLabel => '색 번짐';

  @override
  String get videoEditorDropsShuffle => '섞기';

  @override
  String get videoEditorEffectsTimeReplaced =>
      '시간 효과와 데이터모시는 한 번에 하나만 쓸 수 있어요. 두 개를 함께 쓰면 내보낸 뒤 모습이 달라져서 여기서는 다른 효과를 바꿨어요.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      '시간 효과와 데이터모시는 한 번에 하나만 쓸 수 있어요. 두 개를 함께 쓰면 내보낸 뒤 모습이 달라져요.';

  @override
  String get videoEditorEffectsOnBeat => '비트에 맞추기';

  @override
  String get videoEditorEffectsOnBeatFinding => '비트를 찾는 중…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => '이 사운드에는 일정한 비트가 없어요';

  @override
  String get videoEditorEffectsOnBeatNoSound => '음악을 추가하거나 클립 소리를 켜 주세요';

  @override
  String get videoEditorEffectsFollowSound => '소리에 반응';

  @override
  String get videoEditorEffectsFollowSoundOff => '끔';

  @override
  String get videoEditorEffectsFollowSoundWhole => '전체';

  @override
  String get videoEditorEffectsFollowSoundBass => '저음';

  @override
  String get videoEditorEffectsFollowSoundMids => '중음';

  @override
  String get videoEditorEffectsFollowSoundHighs => '고음';

  @override
  String get videoEditorEffectsFollowSoundListening => '소리를 듣는 중…';

  @override
  String get videoEditorEffectsFollowSoundFailed => '소리를 읽지 못해서 효과가 그대로 유지돼요';

  @override
  String get videoEditorEffectSettingsOpen => '효과 설정';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return '설정: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds초';
  }

  @override
  String get videoEditorEffectHitDuration => '길이';

  @override
  String get videoEditorEffectHitRepeat => '반복';

  @override
  String get videoEditorEffectHitOnce => '한 번, 타임라인에서 효과가 시작되는 지점';

  @override
  String get videoEditorEffectHitInterval => '간격';

  @override
  String get videoEditorEffectLookTitle => '모양';

  @override
  String get videoEditorEffectHitHorizontal => '가로 위치';

  @override
  String get videoEditorEffectHitVertical => '세로 위치';

  @override
  String get videoEditorEffectHitReach => '범위';

  @override
  String get videoEditorEffectHitShake => '흔들림';

  @override
  String get videoEditorEffectHitPunch => '줌 펀치';

  @override
  String get videoEditorEffectLookReset => '모양 초기화';

  @override
  String get videoEditorEffectTimingTitle => '타이밍';

  @override
  String get videoEditorEffectTimingReset => '타이밍 초기화';

  @override
  String get videoEditorEffectMotionTitle => '움직임';

  @override
  String get videoEditorEffectMotionReset => '움직임 초기화';

  @override
  String get videoEditorEffectSettingFocus => '초점';

  @override
  String get videoEditorEffectSettingWidth => '너비';

  @override
  String get videoEditorEffectSettingDirection => '방향';

  @override
  String get videoEditorEffectSettingHorizontal => '가로';

  @override
  String get videoEditorEffectSettingVertical => '세로';

  @override
  String get videoEditorEffectSettingClockwise => '시계 방향';

  @override
  String get videoEditorEffectSettingAnticlockwise => '반시계 방향';

  @override
  String get videoEditorEffectSettingZoomIn => '확대';

  @override
  String get videoEditorEffectSettingZoomOut => '축소';

  @override
  String get videoEditorEffectSettingSpacing => '간격';

  @override
  String get videoEditorEffectSettingAngle => '각도';

  @override
  String get videoEditorEffectSettingHue => '색조';

  @override
  String get videoEditorEffectSettingLength => '길이';

  @override
  String get videoEditorEffectSettingSensitivity => '감도';

  @override
  String get videoEditorEffectSettingPosition => '위치';

  @override
  String get videoEditorEffectSettingWind => '바람';

  @override
  String get videoEditorEffectSettingDotSize => '점 크기';

  @override
  String get videoEditorEffectSettingOutline => '윤곽선';

  @override
  String get videoEditorEffectSettingDepth => '깊이';

  @override
  String get videoEditorEffectSettingLevels => '단계';

  @override
  String get videoEditorEffectSettingPixelSize => '픽셀 크기';

  @override
  String get videoEditorEffectSettingOffset => '어긋남';

  @override
  String get videoEditorEffectSettingBrushSize => '붓 크기';

  @override
  String get videoEditorEffectSettingDensity => '밀도';

  @override
  String get videoEditorEffectSettingGrain => '입자';

  @override
  String get videoEditorEffectSettingGrid => '격자';

  @override
  String get videoEditorEffectSettingLayers => '층';

  @override
  String get videoEditorEffectSettingShadow => '그림자';

  @override
  String get videoEditorEffectSettingFirstInk => '첫 번째 잉크';

  @override
  String get videoEditorEffectSettingSecondInk => '두 번째 잉크';

  @override
  String get videoEditorEffectSettingLeftLight => '왼쪽 조명';

  @override
  String get videoEditorEffectSettingRightLight => '오른쪽 조명';

  @override
  String get videoEditorEffectSettingColors => '색상';

  @override
  String get videoEditorEffectSettingOriginalColors => '원본';

  @override
  String get videoEditorEffectSettingSingleColor => '단색';

  @override
  String get videoEditorEffectSettingDelay => '지연';

  @override
  String get videoEditorEffectSettingDown => '아래로';

  @override
  String get videoEditorEffectSettingUp => '위로';

  @override
  String get videoEditorEffectSettingRight => '오른쪽으로';

  @override
  String get videoEditorEffectSettingLeft => '왼쪽으로';

  @override
  String get videoEditorEffectSettingFrequency => '빈도';

  @override
  String get videoEditorEffectSettingDistance => '거리';

  @override
  String get videoEditorEffectSettingScanlines => '주사선';

  @override
  String get videoEditorEffectSettingGrainSize => '입자 크기';

  @override
  String get videoEditorEffectSettingSepia => '세피아';

  @override
  String get videoEditorEffectSettingFlicker => '깜빡임';

  @override
  String get videoEditorEffectSettingGlow => '글로우';

  @override
  String get videoEditorEffectSettingVignette => '비네트';

  @override
  String get videoEditorEffectSettingTempo => '템포';

  @override
  String get videoEditorEffectSettingWavelength => '파장';

  @override
  String get videoEditorEffectSettingRecLight => '깜박이는 REC';

  @override
  String get videoEditorEffectSettingDateStamp => '날짜 표시';

  @override
  String get videoEditorEffectSettingDate => '날짜';

  @override
  String get videoEditorEffectSettingDateFormat => '형식';

  @override
  String get videoEditorEffectSettingTime => '시간';

  @override
  String get videoEditorEffectSettingLightShade => '밝은 색';

  @override
  String get videoEditorEffectSettingDarkShade => '어두운 색';

  @override
  String get videoEditorEffectSettingRange => '범위';

  @override
  String get videoEditorEffectSettingSoftness => '부드러움';

  @override
  String get videoEditorEffectSettingShape => '모양';

  @override
  String get videoEditorEffectSettingLoop => '무한대';

  @override
  String get videoEditorEffectSettingEmoji => '이모지';

  @override
  String get videoEditorEffectSettingMoreEmoji => '이모지 더 보기';

  @override
  String get videoEditorEffectSettingRoll => '기울기';

  @override
  String get videoEditorEffectSettingStrength => '강도';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect (비트)';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => '조정 편집기 열기';

  @override
  String get videoEditorTuneBrightness => '밝기';

  @override
  String get videoEditorTuneContrast => '대비';

  @override
  String get videoEditorTuneSaturation => '채도';

  @override
  String get videoEditorTuneExposure => '노출';

  @override
  String get videoEditorTuneHue => '색조';

  @override
  String get videoEditorTuneTemperature => '색온도';

  @override
  String get videoEditorTuneTint => '틴트';

  @override
  String get videoEditorTuneFade => '페이드';

  @override
  String get videoEditorTuneHighlights => '하이라이트';

  @override
  String get videoEditorTuneShadows => '그림자';

  @override
  String get videoEditorTuneVibrance => '생동감';

  @override
  String get videoEditorTuneSharpen => '선명도';

  @override
  String get videoEditorTuneColor => '컬러';

  @override
  String get videoEditorTuneCurve => '커브';

  @override
  String get videoEditorTuneLightness => '휘도';

  @override
  String get videoEditorTuneColorRed => '빨강';

  @override
  String get videoEditorTuneColorOrange => '주황';

  @override
  String get videoEditorTuneColorYellow => '노랑';

  @override
  String get videoEditorTuneColorGreen => '초록';

  @override
  String get videoEditorTuneColorAqua => '아쿠아';

  @override
  String get videoEditorTuneColorBlue => '파랑';

  @override
  String get videoEditorTuneColorPurple => '보라';

  @override
  String get videoEditorTuneColorMagenta => '마젠타';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => '검정 계열';

  @override
  String get videoEditorTuneCurveMidtones => '중간 톤';

  @override
  String get videoEditorTuneCurveWhites => '흰색 계열';

  @override
  String get videoEditorTuneChanged => '변경됨';

  @override
  String get videoEditorAudioLabel => '오디오';

  @override
  String get videoEditorAddTitle => '추가';

  @override
  String get videoEditorOpenLibrarySemanticLabel => '라이브러리 열기';

  @override
  String get videoEditorOpenAudioSemanticLabel => '오디오 편집기 열기';

  @override
  String get videoEditorCaptionsLabel => '자막';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => '자막 편집기 열기';

  @override
  String get videoEditorCaptionsStyleTab => '스타일';

  @override
  String get videoEditorCaptionsCcOnly => 'CC만';

  @override
  String get videoEditorCaptionsCcOnlyHint => '시청자가 자막을 켜고 끌 수 있어요.';

  @override
  String get videoEditorCaptionsBurnedInHint => '자막이 영상에 포함되어 항상 보여요.';

  @override
  String get videoEditorCaptionsCueStart => '시작';

  @override
  String get videoEditorCaptionsCueEnd => '끝';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => '영상 내 위치';

  @override
  String get videoEditorCaptionsPresetCustom => '사용자';

  @override
  String get videoEditorCaptionsCustomStyleTitle => '사용자 스타일';

  @override
  String get videoEditorCaptionsCustomApply => '적용';

  @override
  String get videoEditorCaptionsCustomFont => '글꼴';

  @override
  String get videoEditorCaptionsCustomTextColor => '글자 색';

  @override
  String get videoEditorCaptionsCustomBackground => '배경';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => '배경색';

  @override
  String get videoEditorCaptionsCustomHighlightColor => '하이라이트 색상';

  @override
  String get videoEditorCaptionsCustomAnimation => '애니메이션';

  @override
  String get videoEditorCaptionsAnimationNone => '없음';

  @override
  String get videoEditorCaptionsAnimationFade => '페이드';

  @override
  String get videoEditorCaptionsAnimationPop => '팝';

  @override
  String get videoEditorCaptionsAnimationSpring => '스프링';

  @override
  String get videoEditorCaptionsAnimationKaraoke => '가라오케';

  @override
  String get videoEditorCaptionsEditTitle => '자막';

  @override
  String get videoEditorCaptionsGeneratingTitle => '음성을 듣고 있어요…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle => '오디오로 자막 제안을 만들고 있어요.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => '자막이 준비됐어요';

  @override
  String get videoEditorCaptionsNoSpeechTitle => '음성이 들리지 않았어요';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle => '자막을 직접 작성할 수도 있어요.';

  @override
  String get videoEditorCaptionsUnavailableTitle => '이 기기에서는 음성 인식을 사용할 수 없어요';

  @override
  String get videoEditorCaptionsUnavailableSubtitle => '자막을 직접 작성할 수 있어요.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle => '음성 인식이 허용되지 않았어요';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      '설정에서 켜거나 자막을 직접 작성하세요.';

  @override
  String get videoEditorCaptionsFailedTitle => '이번에는 변환이 되지 않았어요';

  @override
  String get videoEditorCaptionsFailedSubtitle => '자막을 직접 작성할 수 있어요.';

  @override
  String get videoEditorCaptionsStartEmptyButton => '자막 직접 쓰기';

  @override
  String get videoEditorCaptionsAddCue => '자막 추가';

  @override
  String get videoEditorCaptionsCueTextHint => '자막 텍스트';

  @override
  String get videoEditorCaptionsDeleteTrack => '모든 자막 제거';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => '자막을 제거할까요?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      '모든 텍스트와 타이밍이 사라져요.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => '자막 편집기 닫기';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => '자막 확정';

  @override
  String get videoEditorCaptionsPresetTitle => '자막 스타일';

  @override
  String get videoEditorCaptionsPresetSaved => '저장됨';

  @override
  String get videoEditorCaptionsSavedStylesTitle => '저장한 스타일';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => '현재 스타일 저장';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      '아직 저장된 스타일이 없어요. 커스텀 스타일을 만든 다음 여기에 저장하면 다음 영상에서도 같은 모습으로 쓸 수 있어요.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed => '저장한 스타일을 불러오지 못했어요.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => '스타일 이름';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => '스타일 저장';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => '저장';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => '스타일 이름 바꾸기';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => '이름 바꾸기';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '“$name”을(를) 삭제할까요?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      '이 스타일을 이미 쓰고 있는 자막은 그대로 유지돼요.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name 적용';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return '$name 옵션 더보기';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return '$name 순서를 바꾸려면 드래그하세요';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return '“$name”(으)로 저장했어요';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => '스타일을 저장하지 못했어요.';

  @override
  String get videoEditorTitleStylesLabel => '스타일';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel => '이 텍스트에 쓸 저장된 스타일';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      '아직 저장된 스타일이 없어요. 텍스트를 원하는 모습으로 꾸민 다음 여기에 저장하면 다음 영상에서도 같은 모습으로 쓸 수 있어요.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      '이 스타일을 이미 쓰고 있는 텍스트는 그대로 유지돼요.';

  @override
  String get videoEditorEffectStylesTitle => '효과 스타일';

  @override
  String get videoEditorEffectStylesReadyMade => '바로 쓰는 스타일';

  @override
  String get videoEditorEffectStyleHomeVideo => '홈 비디오';

  @override
  String get videoEditorEffectStyleSilentMovie => '무성 영화';

  @override
  String get videoEditorEffectStyleDaydream => '백일몽';

  @override
  String get videoEditorEffectStyleSummerEvening => '여름 저녁';

  @override
  String get videoEditorEffectStyleClubNight => '클럽의 밤';

  @override
  String get videoEditorEffectStyleNeonRain => '네온 비';

  @override
  String get videoEditorEffectStyleHauntedNight => '유령의 밤';

  @override
  String get videoEditorEffectStyleComicAction => '만화 액션';

  @override
  String get videoEditorEffectStylesSaveCurrent => '이 영상의 효과 저장';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      '스타일을 적용하면 이 영상의 효과가 바뀌어요. 실행 취소로 되돌릴 수 있어요.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      '먼저 이 영상에 효과를 추가한 다음 여기에 저장해 보세요.';

  @override
  String get videoEditorEffectStylesEmpty =>
      '아직 저장된 스타일이 없어요. 효과 조합을 여기에 저장하면 다음 영상에도 한 번의 탭으로 같은 모습을 줄 수 있어요.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      '이 스타일을 이미 쓰고 있는 영상의 효과는 그대로 유지돼요.';

  @override
  String get videoEditorCaptionsPresetClassic => '클래식';

  @override
  String get videoEditorCaptionsPresetKaraoke => '가라오케';

  @override
  String get videoEditorCaptionsPresetPop => '팝';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => '스프링';

  @override
  String get videoEditorCaptionsPresetMono => '모노';

  @override
  String get videoEditorCaptionsPresetHeadline => '헤드라인';

  @override
  String get videoEditorCaptionsPresetTypewriter => '타자기';

  @override
  String get videoEditorCaptionsPresetMarker => '마커';

  @override
  String get videoEditorCaptionsPresetScript => '캘리그래피';

  @override
  String get videoEditorCaptionsPresetRetro => '레트로';

  @override
  String get videoEditorCaptionsPresetElegant => '우아함';

  @override
  String get videoEditorCaptionsPresetBubble => '버블';

  @override
  String get videoEditorCaptionsPresetNeon => '네온';

  @override
  String get videoEditorCaptionsPresetBold => '굵게';

  @override
  String get videoEditorCaptionsPresetDreamy => '몽환';

  @override
  String get videoEditorCaptionsPresetOcean => '오션';

  @override
  String get videoEditorCaptionsPresetSunny => '화창함';

  @override
  String get videoEditorCaptionsPresetHandwritten => '손글씨';

  @override
  String get videoEditorCaptionsPresetSerif => '세리프';

  @override
  String get videoEditorCaptionsPresetStamp => '스탬프';

  @override
  String get videoEditorCaptionsPresetOutline => '외곽선';

  @override
  String get videoEditorCaptionsPresetSpotlight => '스포트라이트';

  @override
  String get videoEditorCaptionsPresetHype => '하이프';

  @override
  String get videoEditorCaptionsPresetMinimal => '미니멀';

  @override
  String get videoEditorCaptionsPresetHighlighter => '형광펜';

  @override
  String get videoEditorCaptionsPresetGlow => '글로우';

  @override
  String get videoEditorCaptionsPresetComic => '코믹';

  @override
  String get videoEditorCaptionsPresetCandy => '캔디';

  @override
  String get videoEditorCaptionsPresetArcade => '아케이드';

  @override
  String get videoEditorCaptionsPresetCinema => '시네마';

  @override
  String get videoEditorCaptionsPresetWordBox => '단어 상자';

  @override
  String get videoEditorCaptionsPresetWordPop => '단어 팝';

  @override
  String get videoEditorCaptionsPresetSingAlong => '따라 부르기';

  @override
  String get videoEditorCaptionsPresetTeleprompter => '프롬프터';

  @override
  String get videoEditorCaptionsPresetOneWord => '한 단어';

  @override
  String get videoEditorCaptionsPresetTyping => '타이핑';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => '시네마 옐로';

  @override
  String get videoEditorCaptionsPresetTerminal => '터미널';

  @override
  String get videoEditorOpenTextSemanticLabel => '텍스트 편집기 열기';

  @override
  String get videoEditorOpenDrawSemanticLabel => '그리기 편집기 열기';

  @override
  String get videoEditorOpenBlurSemanticLabel => '동영상 일부를 흐리게 하거나 픽셀화하기';

  @override
  String get videoEditorOpenFilterSemanticLabel => '필터 편집기 열기';

  @override
  String get videoEditorOpenStickerSemanticLabel => '스티커 편집기 열기';

  @override
  String get videoEditorAudioVisualizerLabel => '비주얼라이저';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      '소리에 맞춰 움직이는 비주얼라이저를 추가해요';

  @override
  String get videoEditorAudioVisualizerColorLabel => '비주얼라이저 색상';

  @override
  String get videoEditorAudioVisualizerStyleBars => '막대';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => '미러';

  @override
  String get videoEditorAudioVisualizerStyleWave => '웨이브';

  @override
  String get videoEditorAudioVisualizerStyleCircle => '원형';

  @override
  String get videoEditorAudioVisualizerStyleVoice => '음성';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => '블록';

  @override
  String get videoEditorAudioVisualizerStyleBlob => '블롭';

  @override
  String get videoEditorAudioVisualizerAdd => '비주얼라이저 추가';

  @override
  String get videoEditorAudioVisualizerDensityLabel => '밀도';

  @override
  String get videoEditorAudioVisualizerDensityFewer => '적게';

  @override
  String get videoEditorAudioVisualizerDensityMore => '많이';

  @override
  String get videoEditorAudioVisualizerReactionLabel => '반응';

  @override
  String get videoEditorAudioVisualizerReactionCalm => '잔잔하게';

  @override
  String get videoEditorAudioVisualizerReactionLively => '역동적으로';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => '막대 너비';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => '가늘게';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => '굵게';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => '샘플 비트';

  @override
  String get videoEditorSaveDraftTitle => '임시저장 하시겠어요?';

  @override
  String get videoEditorSaveDraftSubtitle => '편집 내용을 나중에 저장하거나, 버리고 편집기를 나갑니다.';

  @override
  String get videoEditorSaveDraftButton => '임시저장';

  @override
  String get videoEditorDiscardChangesButton => '변경사항 버리기';

  @override
  String get videoEditorKeepEditingButton => '계속 편집';

  @override
  String get videoEditorDeleteLayerDropZone => '레이어 삭제 드롭 영역';

  @override
  String get videoEditorReleaseToDeleteLayer => '놓아서 레이어 삭제';

  @override
  String get videoEditorDoneLabel => '완료';

  @override
  String get videoEditorPlayPauseSemanticLabel => '동영상 재생 또는 일시 정지';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return '분할 위치가 유효하지 않습니다. 각 클립은 최소 ${minDurationMs}ms 이상이어야 합니다.';
  }

  @override
  String get videoEditorSaveSelectedClip => '선택한 클립 저장';

  @override
  String get videoEditorSaveClip => '클립 저장';

  @override
  String get videoEditorClipSavedSuccess => '클립이 보관함에 저장되었습니다';

  @override
  String get videoEditorClipSaveFailed => '클립 저장 실패';

  @override
  String get videoEditorColorPickerSemanticLabel => '색상 선택기';

  @override
  String get videoEditorUndoSemanticLabel => '실행 취소';

  @override
  String get videoEditorRedoSemanticLabel => '다시 실행';

  @override
  String get videoEditorTextColorSemanticLabel => '텍스트 색상';

  @override
  String get videoEditorTextAlignmentSemanticLabel => '텍스트 정렬';

  @override
  String get videoEditorTextBackgroundSemanticLabel => '텍스트 배경';

  @override
  String get videoEditorTextDontWrap => '줄 바꿈 안 함';

  @override
  String get videoEditorTextWrapAtEdges => '가장자리에서 줄 바꿈';

  @override
  String get videoEditorTextEffectsSemanticLabel => '텍스트 스타일';

  @override
  String get videoEditorTextOutline => '외곽선';

  @override
  String get videoEditorTextOutlineThickness => '외곽선 두께';

  @override
  String get videoEditorTextOutlineColor => '외곽선 색상';

  @override
  String get videoEditorTextShadow => '그림자';

  @override
  String get videoEditorTextShadowStrength => '그림자 강도';

  @override
  String get videoEditorTextShadowColor => '그림자 색상';

  @override
  String get videoEditorTextLook => '효과';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => '샤인';

  @override
  String get videoEditorTextLookHollow => '할로우';

  @override
  String get videoEditorTextLookChrome => '크롬';

  @override
  String get videoEditorTextLookBreathe => '숨쉬기';

  @override
  String get videoEditorTextLookEclipse => '일식';

  @override
  String get videoEditorTextLookOnFire => '불꽃';

  @override
  String get videoEditorTextLookGold => '골드';

  @override
  String get videoEditorTextLookFillUp => '차오름';

  @override
  String get videoEditorTextLookDrip => '흘러내림';

  @override
  String get videoEditorTextLookPixel => '픽셀';

  @override
  String get videoEditorTextLookJelly => '젤리';

  @override
  String get videoEditorTextLookZoomTrail => '줌 잔상';

  @override
  String get videoEditorTextLookSnowedIn => '눈 덮임';

  @override
  String get videoEditorTextLookDancing => '댄스';

  @override
  String get videoEditorTextLookScramble => '스크램블';

  @override
  String get videoEditorTextLookLava => '용암';

  @override
  String get videoEditorTextLookCodeRain => '코드 비';

  @override
  String get videoEditorTextLookSplitFlap => '플립 보드';

  @override
  String get videoEditorTextLookEarthquake => '지진';

  @override
  String get videoEditorTextLookShatter => '산산조각';

  @override
  String get videoEditorTextLookCoinFlip => '동전 던지기';

  @override
  String get videoEditorTextLookDomino => '도미노';

  @override
  String get videoEditorTextLookOnStrings => '줄에 매달림';

  @override
  String get videoEditorTextLookRansomNote => '협박 편지';

  @override
  String get videoEditorTextLookMagnifier => '돋보기';

  @override
  String get videoEditorTextLookLeopard => '표범 무늬';

  @override
  String get videoEditorTextLookDiscoBall => '미러볼';

  @override
  String get videoEditorTextLookSprayPaint => '스프레이';

  @override
  String get videoEditorTextLookSynthwave => '신스웨이브';

  @override
  String get videoEditorTextLookTumble => '와르르';

  @override
  String get videoEditorTextLookBlownAway => '바람에 날림';

  @override
  String get videoEditorTextLookGooglyEyes => '인형 눈알';

  @override
  String get videoEditorTextLookLittleLegs => '짧은 다리';

  @override
  String get videoEditorTextLookRedacted => '검열됨';

  @override
  String get videoEditorTextLookClouds => '구름';

  @override
  String get videoEditorTextLookWordTiles => '글자 타일';

  @override
  String get videoEditorTextLookSparkler => '스파클러';

  @override
  String get videoEditorTextLookContourLines => '등고선';

  @override
  String get videoEditorTextLookSlotMachine => '슬롯머신';

  @override
  String get videoEditorTextLookPopcorn => '팝콘';

  @override
  String get videoEditorTextLookWhirlwind => '회오리바람';

  @override
  String get videoEditorTextLookParachutes => '낙하산';

  @override
  String get videoEditorTextLookStrength => '효과 강도';

  @override
  String get videoEditorTextLineHeight => '줄 높이';

  @override
  String get videoEditorTextLetterSpacing => '자간';

  @override
  String get videoEditorTextBold => '굵게';

  @override
  String get videoEditorTextItalic => '기울임꼴';

  @override
  String get videoEditorTextUnderline => '밑줄';

  @override
  String get videoEditorTextStrikethrough => '취소선';

  @override
  String get videoEditorTextUppercase => '모두 대문자';

  @override
  String get videoEditorTextCurve => '곡선';

  @override
  String get videoEditorTextStyleFormat => '서식';

  @override
  String get videoEditorTextThickness => '두께';

  @override
  String get videoEditorTextStrength => '강도';

  @override
  String get videoEditorTextStyleInUse => '사용 중';

  @override
  String get videoEditorTextFillSolid => '단색';

  @override
  String get videoEditorTextFillGradient => '그라데이션';

  @override
  String get videoEditorTextGradientPresets => '프리셋';

  @override
  String get videoEditorTextGradientColors => '색상';

  @override
  String get videoEditorTextGradientAddColor => '색상 추가';

  @override
  String get videoEditorTextGradientRemoveColor => '마지막 색상 삭제';

  @override
  String get videoEditorTextGradientSunset => '노을';

  @override
  String get videoEditorTextGradientOcean => '바다';

  @override
  String get videoEditorTextGradientRainbow => '무지개';

  @override
  String get videoEditorTextGradientMint => '민트';

  @override
  String get videoEditorTextGradientCandy => '캔디';

  @override
  String get videoEditorTextGradientAurora => '오로라';

  @override
  String get videoEditorTextGradientLeftToRight => '왼쪽에서 오른쪽';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight => '왼쪽 위에서 오른쪽 아래';

  @override
  String get videoEditorTextGradientTopToBottom => '위에서 아래';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft => '오른쪽 위에서 왼쪽 아래';

  @override
  String get videoEditorTextGradientRightToLeft => '오른쪽에서 왼쪽';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft => '오른쪽 아래에서 왼쪽 위';

  @override
  String get videoEditorTextGradientBottomToTop => '아래에서 위';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight => '왼쪽 아래에서 오른쪽 위';

  @override
  String get videoEditorFontSemanticLabel => '폰트';

  @override
  String get videoEditorFontCategorySans => '산세리프';

  @override
  String get videoEditorFontCategoryHeadline => '헤드라인';

  @override
  String get videoEditorFontCategoryScript => '필기체·손글씨';

  @override
  String get videoEditorFontCategorySerif => '세리프';

  @override
  String get videoEditorFontCategoryEffect => '외곽선·효과';

  @override
  String get videoEditorFontCategoryMono => '고정폭·테크';

  @override
  String get videoEditorFontCategoryThemed => '테마';

  @override
  String get videoEditorFontCategoryOtherScripts => '기타 문자';

  @override
  String get videoEditorStickerCategoryParty => '파티 및 음악';

  @override
  String get videoEditorStickerCategoryHands => '손 및 얼굴';

  @override
  String get videoEditorStickerCategoryRetro => '레트로 및 테크';

  @override
  String get videoEditorStickerCategoryTravel => '스포츠 및 여행';

  @override
  String get videoEditorStickerCategorySigns => '표지판';

  @override
  String get videoEditorStickerCategoryEveryday => '일상 및 뷰티';

  @override
  String get videoEditorNoStickersFound => '스티커를 찾을 수 없음';

  @override
  String get videoEditorNoStickersAvailable => '사용 가능한 스티커 없음';

  @override
  String get videoEditorFailedLoadStickers => '스티커 로드 실패';

  @override
  String get videoEditorVoiceOverLabel => '내레이션';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return '녹음 $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => '내레이션 녹음';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => '녹음 시작';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => '녹음 중지';

  @override
  String get videoEditorVoiceOverHint => '탭하여 녹음하세요. 원하는 만큼 테이크를 추가할 수 있어요.';

  @override
  String get videoEditorCensorHint => '숨기고 싶은 부분 위로 드래그하세요.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '녹음 $count개',
      one: '녹음 1개',
      zero: '아직 녹음이 없습니다',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => '마지막 녹음 삭제';

  @override
  String get videoEditorVoiceOverPermissionTitle => '마이크 접근 권한이 필요합니다';

  @override
  String get videoEditorVoiceOverPermissionBody => '내레이션을 녹음하려면 마이크 접근을 허용하세요.';

  @override
  String get videoEditorVoiceOverOpenSettings => '설정 열기';

  @override
  String get videoEditorVoiceOverRecordingStarted => '녹음 시작됨';

  @override
  String get videoEditorVoiceOverRecordingSaved => '녹음 저장됨';

  @override
  String get videoEditorVoiceOverTooLong => '녹음이 동영상보다 깁니다';

  @override
  String get videoEditorPlaySemanticLabel => '재생';

  @override
  String get videoEditorPauseSemanticLabel => '일시 정지';

  @override
  String get videoEditorVolumeSemanticLabel => '볼륨 조절';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return '볼륨 $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => '슬라이드하여 조절';

  @override
  String get videoEditorDetachLabel => '분리';

  @override
  String get videoEditorDetachSemanticLabel => '선택한 클립을 타임라인에서 분리';

  @override
  String get videoEditorDetachTitle => '클립 분리';

  @override
  String get videoEditorDetachDescription =>
      '클립이 캔버스로 옮겨져서 원하는 자리에 놓을 수 있어요. 타임라인에서는 무엇이 그 자리를 채울까요?';

  @override
  String get videoEditorDetachReplaceRemove => '없음';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      '빈자리를 메워요. 뒤에 있는 건 모두 더 일찍 시작해요.';

  @override
  String get videoEditorDetachReplaceColor => '색';

  @override
  String get videoEditorDetachReplaceColorDetail => '클립이 재생되던 만큼 단색을 유지해요.';

  @override
  String get videoEditorDetachReplaceImage => '사진';

  @override
  String get videoEditorDetachReplaceImageDetail => '그 자리를 채울 사진을 찍어요.';

  @override
  String get videoEditorDetachedClipLabel => '분리한 클립';

  @override
  String get videoEditorDetachProgressLabel => '클립을 분리하는 중…';

  @override
  String get videoEditorDetachFailed => '그 클립을 분리하지 못했어요. 타임라인은 그대로예요.';

  @override
  String get videoEditorFreezeFrameLabel => '정지';

  @override
  String get videoEditorFreezeFrameSemanticLabel => '재생 헤드 위치의 프레임 정지';

  @override
  String get videoEditorFreezeFrameProgressLabel => '프레임을 정지하는 중…';

  @override
  String get videoEditorFreezeFrameFailed => '그 프레임을 정지하지 못했어요. 타임라인은 그대로예요.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      '프레임을 정지하려면 재생 헤드를 선택한 클립 안으로 옮기세요.';

  @override
  String get videoEditorDetachImagePickFailed => '그 사진을 불러오지 못했어요.';

  @override
  String get videoEditorReattachLabel => '타임라인으로';

  @override
  String get videoEditorReattachSemanticLabel => '선택한 클립을 타임라인으로 되돌리기';

  @override
  String get videoEditorBackdropLabel => '배경';

  @override
  String get videoEditorBackdropSemanticLabel => '이 자리를 채운 배경 바꾸기';

  @override
  String get videoEditorBackdropTitle => '배경 바꾸기';

  @override
  String get videoEditorBackdropDescription =>
      '이 자리는 분리한 클립이 재생되던 만큼 정지 화면을 유지해요. 무엇을 보여줄까요?';

  @override
  String get videoEditorBackdropColorDetail => '단색을 고르거나 지금 색을 조정해요.';

  @override
  String get videoEditorBackdropImageDetail => '자리를 채울 사진을 새로 찍어요.';

  @override
  String get videoEditorBackdropProgressLabel => '배경을 바꾸는 중…';

  @override
  String get videoEditorBackdropFailed => '그 배경을 바꾸지 못했어요. 자리는 원래 배경 그대로예요.';

  @override
  String get videoEditorChromaKeyLabel => '색상 마스크';

  @override
  String get videoEditorChromaKeyTitle => '색상 마스크';

  @override
  String get videoEditorChromaKeySemanticLabel => '이 클립의 색상 마스크 설정';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel => '색상 마스크 변경 사항 취소';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => '색상 마스크 적용';

  @override
  String get videoEditorOpacityLabel => '불투명도';

  @override
  String get videoEditorOpacitySemanticLabel => '선택한 레이어가 비쳐 보이는 정도 설정';

  @override
  String get videoEditorBlendLabel => '혼합';

  @override
  String get videoEditorBlendSemanticLabel => '선택한 레이어를 아래 동영상과 혼합';

  @override
  String get videoEditorBlendModeNormal => '표준';

  @override
  String get videoEditorBlendModeMultiply => '곱하기';

  @override
  String get videoEditorBlendModeScreen => '스크린';

  @override
  String get videoEditorBlendModeOverlay => '오버레이';

  @override
  String get videoEditorBlendModeSoftLight => '소프트 라이트';

  @override
  String get videoEditorBlendModeDarken => '어둡게 하기';

  @override
  String get videoEditorBlendModeLighten => '밝게 하기';

  @override
  String get videoEditorBlendModeAdd => '더하기';

  @override
  String get videoEditorBlendModeDifference => '차이';

  @override
  String get videoEditorShapeMaskLabel => '모양 마스크';

  @override
  String get videoEditorShapeMaskSemanticLabel => '선택한 항목을 모양 안에 표시';

  @override
  String get videoEditorShapeMaskHint =>
      '드래그해서 모양을 옮기세요. 핀치하면 크기를 바꾸거나 돌릴 수 있고, 핸들을 드래그하면 늘릴 수 있어요.';

  @override
  String get videoEditorShapeMaskNone => '없음';

  @override
  String get videoEditorShapeMaskCustom => '사용자 지정';

  @override
  String get videoEditorShapeMaskDrawHint => '탭해서 영역 둘레에 점을 찍으세요.';

  @override
  String get videoEditorShapeMaskCloseHint => '첫 번째 점을 탭하면 모양이 완성돼요.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      '점을 드래그해서 옮기세요. 작은 원을 드래그하면 점을 추가할 수 있어요.';

  @override
  String get videoEditorShapeMaskDeletePoint => '점 삭제';

  @override
  String get videoEditorShapeMaskCircle => '원';

  @override
  String get videoEditorShapeMaskRectangle => '직사각형';

  @override
  String get videoEditorShapeMaskHeart => '하트';

  @override
  String get videoEditorShapeMaskStar => '별';

  @override
  String get videoEditorShapeMaskTriangle => '삼각형';

  @override
  String get videoEditorShapeMaskDiamond => '마름모';

  @override
  String get videoEditorShapeMaskHexagon => '육각형';

  @override
  String get videoEditorShapeMaskSpeechBubble => '말풍선';

  @override
  String get videoEditorShapeMaskLinear => '선형';

  @override
  String get videoEditorShapeMaskInvert => '반전';

  @override
  String get videoEditorShapeMaskSoftnessLabel => '부드러움';

  @override
  String get videoEditorShapeMaskSoftnessSharp => '선명하게';

  @override
  String get videoEditorShapeMaskSoftnessSoft => '부드럽게';

  @override
  String get videoEditorShapeMaskCornersLabel => '모서리';

  @override
  String get videoEditorShapeMaskCornersSquare => '각지게';

  @override
  String get videoEditorShapeMaskCornersRound => '둥글게';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      '키프레임을 추가하고 재생 헤드를 옮긴 다음 마스크를 다시 열어 모양을 이동하거나 크기를 조절하거나 회전하거나 부드럽게 만드세요. 모양이 키프레임 사이를 부드럽게 움직여요.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel => '모양 마스크 키프레임 편집';

  @override
  String get videoEditorShapeMaskBackgroundLabel => '배경';

  @override
  String get videoEditorChromaKeyAutoDetect => '자동 감지';

  @override
  String get videoEditorChromaKeyPresetGreen => '초록';

  @override
  String get videoEditorChromaKeyPresetBlue => '파랑';

  @override
  String get videoEditorChromaKeyScreenColorLabel => '마스크할 색';

  @override
  String get videoEditorChromaKeyAmountLabel => '강도';

  @override
  String get videoEditorChromaKeyAmountHint => '마스크할 색이 얼마나 지워질지';

  @override
  String get videoEditorChromaKeyEdgeLabel => '부드러운 가장자리';

  @override
  String get videoEditorChromaKeyEdgeHint => '잘린 부분을 부드럽게 해 머리카락이 거칠어지지 않게 합니다';

  @override
  String get videoEditorChromaKeySpillLabel => '색 번짐 제거';

  @override
  String get videoEditorChromaKeySpillHint => '마스크할 색이 피사체에 남긴 색감을 걷어내요';

  @override
  String get videoEditorChromaKeyFineTune => '세부 조정';

  @override
  String get videoEditorChromaKeyBackgroundLabel => '이걸로 바꾸기';

  @override
  String get videoEditorChromaKeyBackgroundNone => '없음';

  @override
  String get videoEditorChromaKeyBackgroundBlack => '검정';

  @override
  String get videoEditorChromaKeyBackgroundColor => '색';

  @override
  String get videoEditorChromaKeyBackgroundImage => '사진';

  @override
  String get videoEditorChromaKeyBackgroundVideo => '클립';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      '클립 뒤에 있는 것이 그대로 비쳐 보여요.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      '배경을 바꾸려면 선명한 단색이나 고르게 비춘 흰 벽이면 돼요. 화면을 가득 채우고, 같은 색 옷은 피하세요.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      '화면 가장자리에서 고른 단색을 찾지 못했어요. 대신 색을 직접 골라 주세요.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      '클립을 읽는 데 시간이 너무 오래 걸렸어요. 자동 감지를 다시 시도하거나, 색을 직접 골라 보세요.';

  @override
  String get videoEditorChromaKeyTapToPick => '지우고 싶은 색을 탭해 주세요';

  @override
  String get videoEditorChromaKeyDetecting => '지울 색을 찾는 중…';

  @override
  String get videoEditorChromaKeyPickClipTitle => '클립 고르기';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      '보관함이 비어 있어요. 클립을 먼저 저장하면 배경으로 쓸 수 있습니다.';

  @override
  String get videoEditorChromaKeyImagePickFailed => '그 이미지를 불러오지 못했습니다.';

  @override
  String get videoEditorChromaKeyRemove => '색상 마스크 제거';

  @override
  String get videoEditorChromaKeyFailed => '색상 마스크를 적용하지 못했어요. 클립은 그대로예요.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      '색상 마스크를 제거하지 못했어요. 클립은 그대로예요.';

  @override
  String get videoEditorChromaKeyApplying => '색상 마스크를 적용하는 중…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      '이 기기에서는 실시간 미리보기를 표시할 수 없습니다. 설정은 내보낼 때 그대로 적용됩니다.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return '클립 $index';
  }

  @override
  String get videoEditorDeleteLabel => '삭제';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => '선택한 항목 삭제';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => '이미지당 프레임';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count프레임',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => '프레임';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '이미지당 $count프레임';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return '스톱모션 프레임 $total개 중 $position개';
  }

  @override
  String get videoEditorEditLabel => '편집';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => '선택한 항목 편집';

  @override
  String get videoEditorDuplicateLabel => '복제';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel => '선택한 항목 복제';

  @override
  String get videoEditorCombineLabel => '합치기';

  @override
  String get videoEditorSeparateLabel => '획 나누기';

  @override
  String get videoEditorSeparateDrawingSemanticLabel => '그림을 획 단위로 나누기';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      '선택한 그림을 하나의 레이어로 합치기';

  @override
  String get videoEditorSplitLabel => '분할';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => '선택한 클립 분할';

  @override
  String get videoEditorExtractAudioLabel => '오디오 추출';

  @override
  String get videoEditorClipAudioTitle => '클립 오디오';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      '클립에서 오디오를 추출하고 원본을 음소거';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      '오디오를 추출할 수 없습니다: 클립이 로컬에서 사용할 수 없습니다.';

  @override
  String get videoEditorExtractAudioFailed => '오디오를 추출할 수 없었습니다. 다시 시도해 주세요.';

  @override
  String get videoEditorSpeedLabel => '속도';

  @override
  String get videoEditorSetClipSpeedSemanticLabel => '선택한 클립의 재생 속도 설정';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel => '선택한 사운드의 재생 속도 설정';

  @override
  String get videoEditorReverseLabel => '역재생';

  @override
  String get videoEditorReverseClipSemanticLabel => '선택한 클립의 역방향 재생 전환';

  @override
  String get videoEditorReverseProgressLabel => '잠시만요. 클립을 역재생으로 변환하고 있어요';

  @override
  String get videoEditorTransformLabel => '변형';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      '선택한 클립 자르기, 회전 또는 뒤집기';

  @override
  String get videoEditorTransformProgressLabel => '잠시만요, 클립을 변형하고 있어요';

  @override
  String get videoEditorTransformFailed => '클립을 변형할 수 없습니다. 다시 시도해 주세요.';

  @override
  String get videoEditorTransformNoLocalFile =>
      '변형할 수 없음: 클립을 로컬에서 사용할 수 없습니다.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      '선택한 프레임 자르기, 회전 또는 뒤집기';

  @override
  String get videoEditorTransformFrameProgressLabel => '잠시만요, 프레임을 변환하고 있어요';

  @override
  String get videoEditorTransformFrameFailed => '프레임을 변환하지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorTransformRotateLabel => '회전';

  @override
  String get videoEditorTransformFlipLabel => '뒤집기';

  @override
  String get videoEditorTransformResetLabel => '재설정';

  @override
  String get videoEditorTransformApplySemanticLabel => '변형 적용';

  @override
  String get videoEditorTransformCancelSemanticLabel => '변형 취소';

  @override
  String get videoEditorTransformPlayLabel => '재생';

  @override
  String get videoEditorTransformPauseLabel => '일시정지';

  @override
  String get videoEditorReverseNoLocalFile =>
      '역재생할 수 없습니다: 클립이 로컬에서 사용할 수 없습니다.';

  @override
  String get videoEditorReverseFailed => '클립을 역재생할 수 없었습니다. 다시 시도해 주세요.';

  @override
  String get videoEditorBoomerangLabel => '부메랑';

  @override
  String get videoEditorBoomerangClipSemanticLabel => '선택한 클립의 부메랑 전환';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      '선택한 클립을 하나의 부메랑으로 만들기';

  @override
  String get videoEditorBoomerangProgressLabel => '잠시만요. 부메랑을 만들고 있어요';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return '부메랑은 영상을 두 번 재생해요. 먼저 $seconds초 이하로 잘라 주세요.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      '부메랑을 만들 수 없어요: 클립을 로컬에서 사용할 수 없어요.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      '원본 영상이 없어서 이 클립은 부메랑으로 유지돼요.';

  @override
  String get videoEditorBoomerangFailed => '부메랑을 만들 수 없었어요. 다시 시도해 주세요.';

  @override
  String get videoEditorStabilizeLabel => '흔들림 보정';

  @override
  String get videoEditorStabilizeSemanticLabel => '선택한 클립의 흔들림 보정 전환';

  @override
  String get videoEditorStabilizeProgressLabel => '잠시만요. 클립의 흔들림을 보정하고 있어요';

  @override
  String get videoEditorStabilizeZoomHint => '화면을 안정시키려고 살짝 확대해요.';

  @override
  String get videoEditorUnstabilizeProgressLabel => '잠시만요. 원본으로 되돌리고 있어요';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      '흔들림을 보정할 수 없어요: 클립을 이 기기에서 사용할 수 없어요.';

  @override
  String get videoEditorStabilizeFailed => '클립의 흔들림을 보정하지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      '원본 영상이 없어서 이 클립은 흔들림 보정 상태로 유지돼요.';

  @override
  String get videoEditorUnstabilizeFailed => '흔들림 보정을 끄지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorSpeedSheetTitle => '클립 속도';

  @override
  String get videoEditorSoundSpeedSheetTitle => '사운드 속도';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return '속도 $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => '일정';

  @override
  String get videoEditorSpeedModeCurve => '곡선';

  @override
  String get videoEditorSpeedSmoothTitle => '부드러운 슬로모션';

  @override
  String get videoEditorSpeedSmoothDescription =>
      '프레임을 섞어 슬로모션을 부드럽게 해요. 빠른 움직임엔 잔상이 남을 수 있어요.';

  @override
  String get videoEditorSpeedSmoothUnavailable => '클립을 1×보다 느리게 하면 쓸 수 있어요.';

  @override
  String get videoEditorSpeedCurveCustom => '사용자 지정';

  @override
  String get videoEditorSpeedCurveMontage => '몽타주';

  @override
  String get videoEditorSpeedCurveHero => '히어로';

  @override
  String get videoEditorSpeedCurveBullet => '불릿 타임';

  @override
  String get videoEditorSpeedCurveFlashIn => '플래시 인';

  @override
  String get videoEditorSpeedCurveFlashOut => '플래시 아웃';

  @override
  String get videoEditorSpeedCurveHint => '점을 위로 끌면 빨라지고 아래로 끌면 느려져요';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return '속도 지점 $index/$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return '$seconds초 동안 재생돼요';
  }

  @override
  String get videoEditorFadeLabel => '페이드';

  @override
  String get videoEditorFadeSoundSemanticLabel => '선택한 사운드의 페이드 인/아웃 설정';

  @override
  String get videoEditorFadeEffectSemanticLabel => '선택한 효과의 페이드 인/아웃 설정';

  @override
  String get videoEditorFadeSheetTitle => '페이드 인/아웃';

  @override
  String get videoEditorFadeInLabel => '페이드 인';

  @override
  String get videoEditorFadeOutLabel => '페이드 아웃';

  @override
  String get videoEditorDuckingLabel => '더킹';

  @override
  String get videoEditorDuckingSemanticLabel => '누군가 말하는 동안 선택한 사운드 낮추기';

  @override
  String get videoEditorFitClipsLabel => '클립 맞추기';

  @override
  String get videoEditorFitClipsSemanticLabel => '클립을 이 사운드에 맞추기';

  @override
  String get videoEditorUnlockClipsSemanticLabel => '클립과 이 사운드의 연결 해제';

  @override
  String get videoEditorClipsFitToSound => '클립을 사운드에 맞췄어요. 하나를 트림하면 나머지가 조정돼요.';

  @override
  String get videoEditorClipsUnlockedFromSound => '클립과 사운드의 연결을 해제했어요.';

  @override
  String get videoEditorClipsCannotFitSound => '이 사운드에 맞추기에는 클립이 너무 많아요.';

  @override
  String get videoEditorSoundLockedSemanticLabel => '클립이 이 사운드에 고정됨';

  @override
  String get videoEditorDuckingSheetTitle => '목소리가 잘 들리게';

  @override
  String get videoEditorDuckingSwitchLabel => '누군가 말하는 동안 낮추기';

  @override
  String get videoEditorDuckingDescription => '내레이션이 말할 때마다 작아졌다가 다시 돌아와요.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      '내레이션을 녹음하면 말할 때마다 이 사운드가 작아져요.';

  @override
  String get videoEditorDuckingStrengthLabel => '얼마나 낮출지';

  @override
  String get videoEditorVoiceEffectLabel => '음성';

  @override
  String get videoEditorVoiceEffectSemanticLabel => '선택한 사운드에 음성 효과 추가';

  @override
  String get videoEditorVoiceEffectSheetTitle => '음성 효과';

  @override
  String get videoEditorVoiceEffectOriginal => '원본';

  @override
  String get videoEditorVoiceEffectHighPitch => '다람쥐';

  @override
  String get videoEditorVoiceEffectLowPitch => '저음';

  @override
  String get videoEditorVoiceEffectRobot => '로봇';

  @override
  String get videoEditorVoiceEffectEcho => '에코';

  @override
  String get videoEditorVoiceEffectReverb => '리버브';

  @override
  String get videoEditorVoiceEffectTelephone => '전화';

  @override
  String get videoEditorVoiceEffectMegaphone => '확성기';

  @override
  String get videoEditorVoiceEffectUnderwater => '물속';

  @override
  String get videoEditorVoiceEffectSlowedReverb => '슬로우 + 리버브';

  @override
  String get videoEditorVoiceEffectPitch => '피치';

  @override
  String get videoEditorVoiceEffectOriginalDescription => '녹음된 그대로';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => '높고 앵앵거리는 소리';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => '낮고 힘 있는 소리';

  @override
  String get videoEditorVoiceEffectRobotDescription => '단조롭고 금속 같은 소리';

  @override
  String get videoEditorVoiceEffectEchoDescription => '계속해서 되돌아오는 소리';

  @override
  String get videoEditorVoiceEffectReverbDescription => '큰 홀에서처럼 울리는 소리';

  @override
  String get videoEditorVoiceEffectTelephoneDescription => '옛날 전화기처럼 얇은 소리';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => '크고 지직거리는 소리';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => '먹먹하고 일렁이는 소리';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription => '느리고 낮고 몽환적인 소리';

  @override
  String get videoEditorVoiceEffectLessNoise => '소음 줄이기';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      '히스 노이즈, 팬 소리, 실내 소음을 없애요';

  @override
  String get videoEditorVoiceEffectApplying => '음성 효과 적용 중';

  @override
  String get videoEditorVoiceEffectFailed => '목소리를 바꾸지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel => '선택한 클립의 저음, 중음, 고음 변경';

  @override
  String get videoEditorEqualizerSoundSemanticLabel => '선택한 사운드의 저음, 중음, 고음 변경';

  @override
  String get videoEditorEqualizerSheetTitle => '이퀄라이저';

  @override
  String get videoEditorEqualizerVoice => '선명한 목소리';

  @override
  String get videoEditorEqualizerBassy => '저음 강조';

  @override
  String get videoEditorEqualizerBright => '밝게';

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
  String get videoEditorEqualizerCurveHint => '점을 위아래로 드래그하세요';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequency 낮추기';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequency 높이기';
  }

  @override
  String get videoEditorTransitionSheetTitle => '전환';

  @override
  String get videoEditorTransitionNone => '없음';

  @override
  String get videoEditorTransitionDissolve => '디졸브';

  @override
  String get videoEditorTransitionFadeToBlack => '검은색으로 페이드';

  @override
  String get videoEditorTransitionFadeToWhite => '흰색으로 페이드';

  @override
  String get videoEditorTransitionSlide => '슬라이드';

  @override
  String get videoEditorTransitionPush => '밀기';

  @override
  String get videoEditorTransitionWipe => '와이프';

  @override
  String get videoEditorTransitionZoomIn => '줌 인';

  @override
  String get videoEditorTransitionZoomOut => '줌 아웃';

  @override
  String get videoEditorTransitionSpin => '회전';

  @override
  String get videoEditorTransitionWhipPan => '휩 팬';

  @override
  String get videoEditorTransitionBlur => '흐리게';

  @override
  String get videoEditorTransitionGlitch => '글리치';

  @override
  String get videoEditorTransitionFlash => '플래시';

  @override
  String get videoEditorTransitionIris => '아이리스';

  @override
  String get videoEditorTransitionStretch => '늘이기';

  @override
  String get videoEditorTransitionLightLeak => '빛 번짐';

  @override
  String get videoEditorTransitionClockWipe => '시계 와이프';

  @override
  String get videoEditorTransitionDiagonalWipe => '대각선 와이프';

  @override
  String get videoEditorTransitionFlip => '뒤집기';

  @override
  String get videoEditorTransitionCube => '큐브';

  @override
  String get videoEditorTransitionInk => '잉크';

  @override
  String get videoEditorTransitionGlass => '깨진 유리';

  @override
  String get videoEditorTransitionWave => '물결';

  @override
  String get videoEditorTransitionSmoke => '연기';

  @override
  String get videoEditorTransitionButtonSemanticLabel => '전환 편집';

  @override
  String get videoEditorLoopTransitionSheetTitle => '루프 전환';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel => '루프 전환 편집';

  @override
  String get videoEditorTransitionDuration => '길이';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      '인접한 전환과 겹치지 않도록 길이가 제한되었습니다.';

  @override
  String get videoEditorTransitionCurve => '커브';

  @override
  String get videoEditorTransitionDirection => '방향';

  @override
  String get videoEditorTransitionDirectionLeft => '왼쪽';

  @override
  String get videoEditorTransitionDirectionRight => '오른쪽';

  @override
  String get videoEditorTransitionDirectionUp => '위';

  @override
  String get videoEditorTransitionDirectionDown => '아래';

  @override
  String get videoEditorTransitionDirectionUpLeft => '왼쪽 위';

  @override
  String get videoEditorTransitionDirectionUpRight => '오른쪽 위';

  @override
  String get videoEditorTransitionDirectionDownLeft => '왼쪽 아래';

  @override
  String get videoEditorTransitionDirectionDownRight => '오른쪽 아래';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return '애니메이션 곡선 $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => '애니메이션';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel => '레이어 애니메이션 편집';

  @override
  String get videoEditorKeyframeAdd => '키프레임 추가';

  @override
  String get videoEditorKeyframeRemove => '키프레임 삭제';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return '$time의 키프레임으로 이동';
  }

  @override
  String get videoEditorKeyframesLabel => '키프레임';

  @override
  String get videoEditorKeyframesButtonSemanticLabel => '레이어 키프레임 편집';

  @override
  String get videoEditorKeyframesHint =>
      '키프레임을 추가하고 재생 헤드를 옮긴 다음 레이어를 이동하거나 크기를 조절하거나 회전하세요. 레이어가 키프레임 사이를 부드럽게 움직여요.';

  @override
  String get videoEditorClipKeyframesHint =>
      '키프레임을 추가하고 재생 헤드를 옮긴 다음 동영상을 드래그하거나 확대하거나 회전하세요. 동영상이 키프레임 사이를 부드럽게 움직여요.';

  @override
  String get videoEditorClipKeyframesSemanticLabel => '클립 이동, 확대, 회전';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel => '클립 안의 재생 헤드';

  @override
  String get videoEditorTrackLabel => '트래킹';

  @override
  String get videoEditorTrackButtonSemanticLabel => '움직이는 대상을 레이어가 따라가게 하기';

  @override
  String get videoEditorTrackRegionHint => '따라갈 대상을 틀로 감싸세요';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => '틀 크기 조절';

  @override
  String get videoEditorTrackStartSemanticLabel => '트래킹 시작';

  @override
  String get videoEditorTrackProgressLabel => '클립 전체에서 따라가는 중…';

  @override
  String get videoEditorTrackUnavailable => '이 클립에서는 트래킹할 수 없어요.';

  @override
  String get videoEditorTrackNotFollowed => '따라갈 수 없었어요. 더 세밀한 대상을 틀로 감싸 보세요.';

  @override
  String get videoEditorTrackFailed => '트래킹하지 못했어요. 다시 시도해 보세요.';

  @override
  String get videoEditorTrackLostPartway => '중간에 놓쳤어요. 그 이후로는 레이어가 멈춰 있어요.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      '움직이는 대상을 효과가 따라가게 하기';

  @override
  String get videoEditorTrackEffectLostPartway =>
      '중간에 놓쳤어요. 그 이후로는 효과가 멈춰 있어요.';

  @override
  String get videoEditorEffectFollowsFramed => '프레임으로 지정한 대상을 따라가요';

  @override
  String get videoEditorEffectStopFollowing => '따라가기 중지';

  @override
  String get videoEditorLoopLabel => '루프 정렬';

  @override
  String get videoEditorLoopSemanticLabel => '루프 정렬';

  @override
  String get videoEditorLoopAlreadySmooth => '이미 매끄럽게 루프돼요.';

  @override
  String get videoEditorLoopFailed => '루프를 확인하지 못했어요. 다시 시도해 보세요.';

  @override
  String get videoEditorLoopUnavailableTitle => '이 루프는 정렬할 수 없어요';

  @override
  String get videoEditorLoopUnavailableBody =>
      '루프 정렬은 동영상의 끝을 시작에 맞춰서 눈에 띄는 끊김 없이 반복되게 해요.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      '이 동영상은 마지막 장면이 첫 장면과 너무 달라요. 동영상이 시작할 때와 비슷한 모습으로 끝나면 가장 잘 돼요.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      '전환, 속도 곡선, 마스크, 키프레임, 사진, 스톱모션이 없는 일반 동영상 클립이 필요해요.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return '최대 $seconds초 길이의 동영상에서만 쓸 수 있어요.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      '마지막 편집을 아직 처리하고 있어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get videoEditorKeyframeEffect => '효과';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return '키프레임 $from에서 $to까지의 움직임';
  }

  @override
  String get videoEditorLayerAnimationEnter => '등장';

  @override
  String get videoEditorLayerAnimationLeave => '퇴장';

  @override
  String get videoEditorLayerAnimationFade => '페이드';

  @override
  String get videoEditorLayerAnimationScale => '크기';

  @override
  String get videoEditorLayerAnimationScaleFrom => '시작 크기';

  @override
  String get videoEditorLayerAnimationZoom => '줌';

  @override
  String get videoEditorLayerAnimationLoop => '반복';

  @override
  String get videoEditorLayerAnimationWiggle => '흔들기';

  @override
  String get videoEditorLayerAnimationBounce => '튕기기';

  @override
  String get videoEditorLayerAnimationTypewriter => '타자기';

  @override
  String get videoEditorLayerAnimationWordByWord => '단어별';

  @override
  String get videoEditorLayerAnimationDrawOn => '한 획씩';

  @override
  String get videoEditorLayerAnimationPulse => '맥박';

  @override
  String get videoEditorLayerAnimationPulseTo => '축소 크기';

  @override
  String get videoEditorLayerAnimationWiggleAngle => '기울기';

  @override
  String get videoEditorLayerAnimationBounceHeight => '높이';

  @override
  String get videoEditorLayerAnimationFlipSideways => '좌우';

  @override
  String get videoEditorLayerAnimationFlipOver => '상하';

  @override
  String get videoEditorLayerAnimationCustomPoint => '사용자 지정';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      '슬라이드가 시작될 위치를 영상에서 탭하세요';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      '슬라이드가 끝날 위치를 영상에서 탭하세요';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel => '타임라인 편집 완료';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => '미리보기 재생';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => '미리보기 일시 정지';

  @override
  String get videoEditorAudioUntitledSound => '제목 없는 사운드';

  @override
  String get videoEditorAudioUseSound => '사용';

  @override
  String get videoEditorAudioOpenSoundDetails => '사운드 정보 열기';

  @override
  String get videoEditorAudioFileMissing => '오디오 파일이 기기에 없어요';

  @override
  String get videoEditorAudioUntitled => '제목 없음';

  @override
  String get videoEditorAudioAddAudio => '오디오 추가';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => '사용 가능한 사운드 없음';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      '크리에이터가 오디오를 공유하면 여기에 표시됩니다';

  @override
  String get videoEditorAudioFailedToLoadTitle => '사운드 로드 실패';

  @override
  String get videoEditorAudioSegmentInstruction => '동영상에 사용할 오디오 구간을 선택하세요';

  @override
  String get videoEditorAudioSnapToBeat => '비트에 스냅';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count박',
    );
    return '$seconds초 · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => '루프 길이';

  @override
  String get videoEditorAudioCategoryCommunity => '커뮤니티';

  @override
  String get videoEditorAudioCategoryMySounds => '내 사운드';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => '효과음';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => '지우개 도구';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => '마커 도구';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => '연필 도구';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => '네온 도구';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => '무지개 도구';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => '캘리그래피 도구';

  @override
  String get videoEditorTimelineLabel => '타임라인';

  @override
  String get videoEditorVideoLabel => '동영상';

  @override
  String get videoEditorFeedPreviewContent => '이 영역 뒤에 콘텐츠를 배치하지 마세요.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine 오리지널';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return '$names 애니메이션을 다운로드하지 못했어요.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      '이 동영상의 효과를 다운로드하지 못했어요. 미리보기는 효과 없이 재생돼요.';

  @override
  String get videoEditorLookBlocked => '이 동영상의 효과는 더 이상 사용할 수 없어서 표시되지 않아요.';

  @override
  String get videoEditorEffectUnsupported =>
      '이 동영상의 효과는 이 기기에서 작동하지 않아서 표시되지 않아요.';

  @override
  String get videoEditorStickersStill => '정지';

  @override
  String get videoEditorStickersAnimated => '움직임';

  @override
  String get videoEditorStickersModeSemanticLabel => '정지 또는 움직이는 스티커';

  @override
  String get videoEditorStickerSearchHint => '스티커 검색...';

  @override
  String get videoEditorInfoStickersTitle => '정보';

  @override
  String get videoEditorSocialStickersTitle => '소셜';

  @override
  String get videoEditorSocialStickerMention => '멘션';

  @override
  String get videoEditorSocialStickerHashtag => '해시태그';

  @override
  String get videoEditorSocialStickerSoundCredit => '사운드';

  @override
  String get videoEditorSocialStickerMentionSample => '이름';

  @override
  String get videoEditorSocialStickerHashtagSample => '해시태그';

  @override
  String get videoEditorSocialStickerChoosePerson => '사람 선택';

  @override
  String get videoEditorSocialStickerMentionNote => '게시물에서 멘션되고 알림을 받아요.';

  @override
  String get videoEditorSocialStickerCrew => '크루';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first, $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '외 $count명',
      one: '외 $count명',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => '지민';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => '하늘';

  @override
  String get videoEditorSocialStickerCrewAdd => '사람 추가';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$name 제거';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return '$name 순서를 바꾸려면 드래그하세요';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => '두 명 이상 추가해 주세요.';

  @override
  String get videoEditorSocialStickerCrewFull => '스티커 하나에 더 이상 추가할 수 없어요.';

  @override
  String get videoEditorSocialStickerCrewNote => '모두 게시물에서 멘션되고 알림을 받아요.';

  @override
  String get videoEditorSocialStickerHashtagHint => '해시태그 입력';

  @override
  String get videoEditorSocialStickerHashtagNote => '게시물 해시태그에도 추가돼요.';

  @override
  String get videoEditorSocialStickerLyricHint => '가사 한 줄 (선택)';

  @override
  String get videoEditorSocialStickerLink => '링크';

  @override
  String get videoEditorSocialStickerLinkUrlHint => '웹 주소';

  @override
  String get videoEditorSocialStickerLinkTitleHint => '제목 (선택)';

  @override
  String get videoEditorSocialStickerLinkNote => '주소가 게시물에 추가돼요.';

  @override
  String get videoEditorSocialStickerLinkInvalid => '아직 웹 주소가 아니에요.';

  @override
  String get videoEditorSocialStickerPlaylist => '플레이리스트';

  @override
  String get videoEditorSocialStickerPlaylistSample => '내 레시피 모음';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => '제목';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      '공개 목록 중 하나를 골라 주세요. 시청자가 스티커를 탭하면 목록이 열려요.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      '아직 공개 목록이 없어요. 프로필에서 공개로 설정한 목록이 여기에 표시돼요.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      '비공개 목록은 시청자에게 보이지 않아요. 여기서 고르려면 프로필에서 목록을 공개로 바꿔 주세요.';

  @override
  String get videoEditorSocialStickerChallenge => '챌린지';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      '시청자가 탭하면 챌린지가 열리고 참여할 수 있어요.';

  @override
  String get videoEditorInteractiveStickersTitle => '인터랙티브';

  @override
  String get videoEditorSocialStickerCountdown => '카운트다운';

  @override
  String get videoEditorSocialStickerCountdownSample => '여름';

  @override
  String get videoEditorSocialStickerCountdownTitleHint => '무엇을 향해 카운트다운하나요?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      '시청자는 남은 시간을 보고 알림을 설정할 수 있어요.';

  @override
  String get videoEditorSocialStickerCountdownOver => '이미 지난 시간이에요. 새로 골라 주세요.';

  @override
  String get videoEditorSocialStickerRsvp => '참석';

  @override
  String get videoEditorSocialStickerRsvpSample => '스케이트 세션';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => '어떤 일정인가요?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      '시청자는 참석 의사를 표시하고 시작할 때 알림을 받을 수 있어요.';

  @override
  String get videoEditorSocialStickerReply => '답글';

  @override
  String get videoEditorSocialStickerReplyNote => '시청자가 탭하면 무엇에 답하는지 볼 수 있어요.';

  @override
  String get videoEditorSocialStickerPoll => '투표';

  @override
  String get videoEditorSocialStickerQuiz => '퀴즈';

  @override
  String get videoEditorSocialStickerSlider => '슬라이더';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => '어떤 게 좋아요?';

  @override
  String get videoEditorSocialStickerPollSampleYes => '네';

  @override
  String get videoEditorSocialStickerPollSampleNo => '아니요';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vine이 출시된 해는…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => '얼마나 배고파요?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => '질문하기';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return '$number번 답변';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return '$number번 답변 삭제';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return '$number번 답변을 정답으로 표시';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => '답변 추가';

  @override
  String get videoEditorSocialStickerPollNote =>
      '시청자는 투표한 뒤 결과를 볼 수 있어요. 투표는 공개돼요.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      '정답에 체크해 주세요. 시청자는 답을 고른 뒤 정답을 볼 수 있어요.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      '시청자는 이모지를 끌어서 답하고 평균 위치를 볼 수 있어요.';

  @override
  String get videoEditorSocialStickerQuestion => '질문';

  @override
  String get videoEditorSocialStickerAddYours => '나도 참여';

  @override
  String get videoEditorSocialStickerReplies => '답글';

  @override
  String get videoEditorSocialStickerQuestionSample => '무엇이든 물어보세요';

  @override
  String get videoEditorSocialStickerAddYoursSample => '책상 셋업을 보여 주세요';

  @override
  String get videoEditorSocialStickerRepliesSample => '영상으로 답글 달기';

  @override
  String get videoEditorSocialStickerQuestionHint => '내 질문';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      '사람들이 무엇을 보여 주면 좋을까요?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => '해시태그';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => '제목';

  @override
  String get videoEditorSocialStickerQuestionNote => '답변은 비공개 메시지로 받아요.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      '시청자는 자기 영상으로 답해요. 모든 답변에 이 해시태그가 붙고 내 영상으로 연결돼요.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      '이 영상에 영상으로 답글을 단 사람을 보여 줘요. 시청자가 탭하면 답글을 볼 수 있어요.';

  @override
  String get videoEditorSocialStickerAudienceTitle => '답할 수 있는 사람';

  @override
  String get videoEditorSocialStickerAudienceEveryone => '모두';

  @override
  String get videoEditorSocialStickerAudienceFollowing => '친구';

  @override
  String get videoEditorSocialStickerAudienceCreator => '나만';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      '내가 팔로우하는 사람만 참여할 수 있어요. 다른 사람에게는 누군가 참여하면 스티커가 보여요.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      '스티커에는 내가 팔로우하는 사람의 영상 답글만 보여요. 다른 사람에게는 그중 누군가 답글을 달면 스티커가 보여요.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      '나만 참여할 수 있어요. 내가 참여하기 전까지 다른 사람에게는 스티커가 보이지 않아요.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      '스티커에는 내 영상 답글만 보여요. 내가 답글을 달기 전까지 다른 사람에게는 스티커가 보이지 않아요.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      '시청자가 탭할 수 있도록 이 스티커는 이 상자 안에 있어요';

  @override
  String get videoEditorSocialStickerSoundNote => '음표';

  @override
  String get videoEditorSocialStickerSoundVinyl => '레코드';

  @override
  String get videoEditorSocialStickerSoundCassette => '카세트';

  @override
  String get videoEditorSocialStickerSoundEqualizer => '이퀄라이저';

  @override
  String get videoEditorSocialStickerSoundPlayer => '플레이어';

  @override
  String get videoEditorInfoStickerTime => '시간';

  @override
  String get videoEditorInfoStickerDate => '날짜';

  @override
  String get videoEditorInfoStickerLocation => '위치';

  @override
  String get videoEditorInfoStickerWeather => '날씨';

  @override
  String get videoEditorInfoStickerAltitude => '고도';

  @override
  String get videoEditorInfoStickerBattery => '배터리';

  @override
  String get videoEditorInfoStickerStyleLight => '라이트';

  @override
  String get videoEditorInfoStickerStyleDark => '다크';

  @override
  String get videoEditorInfoStickerStyleBrand => '그린';

  @override
  String get videoEditorInfoStickerStyleOutline => '윤곽선';

  @override
  String get videoEditorInfoStickerStyleDigital => '디지털';

  @override
  String get videoEditorInfoStickerStyleAnalog => '아날로그';

  @override
  String get videoEditorInfoStickerStyleGlass => '글래스';

  @override
  String get videoEditorInfoStickerStyleHighlight => '옐로';

  @override
  String get videoEditorInfoStickerStyleNeon => '네온';

  @override
  String get videoEditorInfoStickerStylePlain => '심플';

  @override
  String get videoEditorInfoStickerChangePlace => '장소 변경';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      '이 기기에서는 장소 검색을 사용할 수 없어요.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return '촬영 시각 · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return '지금 · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return '오늘 · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => '일수 카운터';

  @override
  String get videoEditorInfoStickerSun => '태양';

  @override
  String get videoEditorInfoStickerMoon => '달';

  @override
  String get videoEditorInfoStickerRecTimer => 'REC 타이머';

  @override
  String get videoEditorInfoStickerStyleFilm => '필름';

  @override
  String get videoEditorInfoStickerStyleCamcorder => '캠코더';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return '$day일째';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return '$total일 중 $day일째';
  }

  @override
  String get videoEditorInfoStickerDayLabel => '일차';

  @override
  String get videoEditorInfoStickerDayTotalLabel => '전체 일수(선택)';

  @override
  String get videoEditorInfoStickerSymbolPin => '핀';

  @override
  String get videoEditorInfoStickerSymbolFlag => '국기';

  @override
  String get videoEditorInfoStickerSymbolGlobe => '지구본';

  @override
  String get videoEditorInfoStickerSymbolMap => '지도';

  @override
  String get videoEditorInfoStickerMoonNew => '삭';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => '초승달';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => '상현달';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => '차가는 달';

  @override
  String get videoEditorInfoStickerMoonFull => '보름달';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => '기우는 달';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => '하현달';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => '그믐달';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => '도시나 장소를 검색해요';

  @override
  String get videoEditorInfoStickerPlaceNoResults => '장소를 찾지 못했어요';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      '장소를 검색하지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      '영상에는 장소 이름만 들어가고, 정확한 위치는 절대 들어가지 않아요.';

  @override
  String get videoEditorInfoStickerLoading => '불러오는 중…';

  @override
  String get videoEditorInfoStickerLoadFailed => '불러오지 못했어요. 다시 시도해 주세요.';

  @override
  String get videoEditorInfoStickerMetAttribution => '데이터 제공: MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      '오래된 동영상의 날씨는 없어서 지금 날씨를 보여 줘요.';

  @override
  String get videoEditorInfoStickerWeatherSunny => '맑음';

  @override
  String get videoEditorInfoStickerWeatherClearNight => '맑은 밤';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => '구름 조금';

  @override
  String get videoEditorInfoStickerWeatherCloudy => '흐림';

  @override
  String get videoEditorInfoStickerWeatherFog => '안개';

  @override
  String get videoEditorInfoStickerWeatherRain => '비';

  @override
  String get videoEditorInfoStickerWeatherShowers => '소나기';

  @override
  String get videoEditorInfoStickerWeatherSnow => '눈';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => '뇌우';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote => '시간은 휴대폰의 시간대로 표시돼요.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => '기온';

  @override
  String get videoEditorInfoStickerUnitLabel => '단위';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => '배터리 잔량';

  @override
  String get videoEditorInfoStickerAdd => '스티커 추가';

  @override
  String get videoEditorSelectFontSemanticLabel => '폰트 선택';

  @override
  String get videoEditorFontUnknown => '알 수 없음';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      '분할하려면 재생 헤드가 선택한 클립 안에 있어야 합니다.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => '시작 트림';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => '끝 트림';

  @override
  String get videoEditorTimelineTrimClipHint => '핸들을 드래그하여 클립 길이 조정';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return '클립 $index 드래그 중';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return '클립 $total개 중 $index번째, $duration초';
  }

  @override
  String get videoEditorTimelineClipReorderHint => '길게 눌러 순서 변경';

  @override
  String get videoEditorTimelineClipMoveLeft => '왼쪽으로 이동';

  @override
  String get videoEditorTimelineClipMoveRight => '오른쪽으로 이동';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return '클립 $index/$total, 선택됨';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return '클립 $index/$total, 선택 안 됨';
  }

  @override
  String get videoEditorMultiSelectLabel => '선택';

  @override
  String get videoEditorMultiSelectSemanticLabel => '여러 클립 선택';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => '선택 완료';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개 선택됨',
      one: '클립 1개 선택됨',
      zero: '선택된 클립 없음',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel => '그림 선택 완료';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel => '선택한 그림 삭제';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '그림 $count개 선택됨',
      one: '그림 1개 선택됨',
      zero: '선택된 그림 없음',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel => '스티커 선택 완료';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel => '선택한 스티커 삭제';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스티커 $count개 선택됨',
      one: '스티커 1개 선택됨',
      zero: '선택된 스티커 없음',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      '선택한 스티커를 하나의 레이어로 합치기';

  @override
  String get videoEditorCopyStyleLabel => '스타일 복사';

  @override
  String get videoEditorPasteStyleLabel => '스타일 붙여넣기';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => '이 클립의 스타일 복사';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => '이 레이어의 스타일 복사';

  @override
  String get videoEditorPasteClipStyleSemanticLabel => '복사한 스타일을 이 클립에 붙여넣기';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel => '복사한 스타일을 이 레이어에 붙여넣기';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      '복사한 스타일을 선택한 클립에 붙여넣기';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      '복사한 스타일을 선택한 레이어에 붙여넣기';

  @override
  String get videoEditorStyleCopied => '스타일을 복사했어요';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개에 색상 마스크를 붙여넣지 못했어요. 나머지 스타일은 적용됐어요.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '레이어 $count개 선택됨',
      zero: '선택된 레이어 없음',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel => '선택한 레이어 삭제';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel => '레이어 선택 완료';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => '여러 레이어 선택';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '스티커 $count개',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => '병합';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel => '선택한 클립 병합';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel => '선택한 클립 삭제';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel => '선택한 프레임 삭제';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel => '선택한 프레임 순서 뒤집기';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel => '선택한 프레임 복제';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return '영상은 최소 $seconds초여야 해요. 프레임을 몇 장 더 찍어 주세요.';
  }

  @override
  String get videoEditorMergeProgressLabel => '잠시만요, 클립을 병합하고 있어요';

  @override
  String get videoEditorMergeFailed => '클립을 병합할 수 없습니다. 다시 시도해 주세요.';

  @override
  String get videoEditorLibraryImportProgressLabel => '잠시만요, 사진을 클립으로 만들고 있어요';

  @override
  String get videoEditorLibraryImportFailed =>
      '사진을 클립으로 만들지 못했어요. 타임라인은 그대로예요.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      '잠시만요, 클립을 사진으로 만들고 있어요';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      '클립을 사진으로 만들지 못했어요. 타임라인은 그대로예요.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      '사진을 찾지 못했어요. 타임라인은 그대로예요.';

  @override
  String get videoEditorTimelineLongPressToDragHint => '길게 눌러 드래그';

  @override
  String get videoEditorVideoTimelineSemanticLabel => '동영상 타임라인';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes분 $seconds초';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, 선택됨';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => '색상 선택기 닫기';

  @override
  String get videoEditorPickColorTitle => '색상 선택';

  @override
  String get videoEditorConfirmColorSemanticLabel => '색상 확인';

  @override
  String get videoEditorEyedropperSemanticLabel => '영상에서 색상 선택';

  @override
  String get videoEditorEyedropperHint => '터치한 채로 드래그해서 색상을 선택하세요';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => '색상 선택 그만하기';

  @override
  String get videoEditorHueSemanticLabel => '색조';

  @override
  String get videoEditorLevelSemanticLabel => '레벨';

  @override
  String get videoEditorBrushSizeSemanticLabel => '브러시 크기';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => '애니메이션 설정';

  @override
  String get videoEditorDrawFrameSettingsTitle => '애니메이션';

  @override
  String get videoEditorDrawFrameModeLabel => '프레임별로 그리기';

  @override
  String get videoEditorDrawFrameModeDescription =>
      '각 그림이 잠깐 보였다가 다음 그림으로 바뀌어요. 플립북처럼요.';

  @override
  String get videoEditorDrawFrameLengthLabel => '프레임 길이';

  @override
  String get videoEditorDrawFrameLengthToEnd => '끝까지';

  @override
  String get videoEditorDrawOnionSkinLabel => '이전 프레임 보기';

  @override
  String get videoEditorDrawOnionSkinOff => '끔';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return '프레임 $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return '프레임 $total개 중 $current번째';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => '이전 프레임';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => '다음 프레임';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel => '게시물 세부 정보 닫기';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel => '도움말 대화상자 닫기';

  @override
  String get videoMetadataGotItButton => '알겠어요!';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KB 제한에 도달했습니다. 계속하려면 일부 콘텐츠를 삭제하세요.';

  @override
  String get videoMetadataExpirationLabel => '만료';

  @override
  String get videoMetadataSelectExpirationSemanticLabel => '만료 시간 선택';

  @override
  String get videoMetadataScheduleLabel => '올릴 시간';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => '올릴 시간 고르기';

  @override
  String get videoMetadataScheduleNow => '지금';

  @override
  String videoMetadataScheduleTonight(String time) {
    return '오늘 밤 $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return '내일 $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => '날짜와 시간 고르기';

  @override
  String get videoMetadataSchedulePickerTitle => '언제 나갈까요?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '최소 $minutes분은 남겨 주세요.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days일보다 먼 시간이에요. 더 가까운 시간을 골라 주세요.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => '예약';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return '이 영상을 $time에 예약해요';
  }

  @override
  String get videoAudienceLabel => '공개 범위';

  @override
  String get videoAudienceEveryone => '모두';

  @override
  String get videoAudienceOnlyMe => '나만';

  @override
  String get videoAudienceLocalHelp =>
      '이 기기의 임시 보관함에만 저장돼요. 게시하려면 ‘모두’를 선택하세요.';

  @override
  String get videoAudiencePrivateHelp =>
      '영상을 업로드하지만 Divine에서 나만 볼 수 있어요. 나중에 공개할 수 있어요.';

  @override
  String get privateVideoUploaded => '영상이 업로드되었고 나만 볼 수 있어요. 프로필에 자물쇠가 표시돼요.';

  @override
  String get privateVideoHideTitle => '이 영상을 비공개로 바꿀까요?';

  @override
  String get privateVideoHideMessage =>
      'Divine의 피드, 검색, 공개 프로필에서 사라져요. 좋아요, 댓글, 루프는 그대로 남아 있고 다시 공개하면 돌아와요. Divine 밖에 있거나 다른 사람이 저장한 사본은 온라인에 남을 수 있어요.';

  @override
  String get privateVideoHideConfirm => '비공개로 바꾸기';

  @override
  String get privateVideoHidden =>
      '이제 Divine에서 나만 이 영상을 볼 수 있어요. 프로필에서는 자물쇠가 표시돼요.';

  @override
  String get privateVideoHiddenLinkWorks =>
      '영상은 Divine에서 숨겨졌지만, 직접 링크가 있으면 파일은 아직 열려요.';

  @override
  String get privateVideoFileOpenTitle => '영상 파일이 아직 열려 있어요';

  @override
  String get privateVideoFileOpenMessage =>
      '게시물은 숨겨졌지만, 직접 링크가 있으면 파일은 아직 재생돼요.';

  @override
  String get privateVideoNotFullyHiddenTitle => '이 영상이 완전히 숨겨지지 않았을 수 있어요';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      '다른 사람이 아직 영상을 보거나 직접 링크로 파일을 열 수 있을지도 몰라요. 다시 시도해도 안 되면 몇 분 기다려 주세요.';

  @override
  String get privateVideoChangeFailed =>
      '이 영상을 볼 수 있는 사람을 바꾸지 못했어요. 다시 시도해 주세요.';

  @override
  String get privateVideoLimitReached => '비공개 영상 한도에 도달했어요. 먼저 하나를 공개해 주세요.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine에 없는 영상이라 숨길 수 없어요. 방금 올렸다면 몇 분 뒤에 다시 시도해 주세요.';

  @override
  String get privateVideoShowTitle => '이 영상을 공개할까요?';

  @override
  String get privateVideoShowMessage =>
      '좋아요, 댓글, 루프와 함께 모두가 다시 볼 수 있어요. 모든 곳에 표시되기까지 최대 10분이 걸릴 수 있어요.';

  @override
  String get privateVideoPostMessage => '지금 게시되며 모두가 볼 수 있어요.';

  @override
  String get privateVideoShowConfirm => '공개로 바꾸기';

  @override
  String get privateVideoPublicAgain =>
      '영상이 다시 공개됐어요. 모든 곳에 표시되기까지 최대 10분이 걸릴 수 있어요.';

  @override
  String get privateVideoNotice => 'Divine에서 나만 볼 수 있는 영상이에요.';

  @override
  String get privateVideoNotFound => '비공개 영상이 아니에요.';

  @override
  String get profilePrivateLabel => '비공개';

  @override
  String get profilePrivateLoadFailed => '비공개 영상을 불러오지 못했어요';

  @override
  String get videoMetadataTitleLabel => '제목';

  @override
  String get videoMetadataDescriptionLabel => '설명';

  @override
  String get videoMetadataTagsLabel => '태그';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return '태그 $tag 삭제';
  }

  @override
  String get videoMetadataContentWarningLabel => '콘텐츠 경고';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel => '콘텐츠 경고 선택';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      '콘텐츠에 해당하는 것을 모두 선택';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      '켜진 상태로 유지돼요: 영상에 깜빡이는 효과가 있어요';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      '켜진 상태로 유지돼요: 영상이 빠르게 깜빡여요';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      '영상이 깜빡이는지 확인하고 있어요…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      '켜진 상태로 유지돼요: 영상의 깜빡임을 확인할 수 없었어요';

  @override
  String get videoMetadataFlashingNoticeTitle => '번쩍이는 빛 경고를 추가했어요';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      '영상이 깜빡이는 빛에 민감한 사람에게 영향을 줄 수 있을 만큼 빠르게 깜빡여요.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      '다른 사람들이 이 동영상의 오디오를 저장하고 재사용할 수 있도록 합니다.';

  @override
  String get videoMetadataVideoReuseTitle => '다른 사람이 이 영상을 사용하도록 허용';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      '상대방이 자기 클립에 추가해서 게시할 수 있어요. 이때 회원님이 출처로 표시돼요.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      '이 사운드의 라이선스는 재사용을 허용하지 않아요.';

  @override
  String get publishAudioReuseDegradedWarning =>
      '영상은 올라갔지만 사운드는 게시되지 않았어요. 공유하려면 영상을 편집하세요.';

  @override
  String get videoMetadataCollaboratorsLabel => '협업자';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => '협업자 추가';

  @override
  String get videoMetadataMutualFollowersSearchText => '맞팔 팔로워';

  @override
  String get videoMetadataInspiredByLabel => '영감 출처';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => '영감 출처 설정';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      '이 크리에이터는 참조할 수 없습니다.';

  @override
  String get videoMetadataPostDetailsTitle => '게시물 세부 정보';

  @override
  String get videoMetadataSavedToLibrarySnackbar => '보관함에 저장되었습니다';

  @override
  String get videoMetadataFailedToSaveSnackbar => '저장 실패';

  @override
  String get videoMetadataGoToLibraryButton => '보관함으로 이동';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => '나중에 저장 버튼';

  @override
  String get videoMetadataSavingVideoHint => '동영상 저장 중...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return '동영상을 임시저장 및 $destination에 저장';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return '동영상을 임시보관함에 저장합니다. 아직 렌더링된 동영상이 없어 $destination에는 복사되지 않습니다.';
  }

  @override
  String get videoMetadataSaveForLaterButton => '나중에 저장';

  @override
  String get videoMetadataPostSemanticLabel => '게시 버튼';

  @override
  String get videoMetadataPublishVideoHint => '피드에 동영상 게시';

  @override
  String get videoMetadataPostingVideoHint => '영상을 준비하고 있어요';

  @override
  String get videoMetadataShareReplyToFeedTitle => '내 피드에도 공유';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      '끔으로 두면 이 동영상은 댓글 스레드에만 남습니다.';

  @override
  String get videoMetadataFormNotReadyHint => '활성화하려면 양식을 작성하세요';

  @override
  String get videoMetadataPostButton => '게시';

  @override
  String get videoMetadataOpenPreviewSemanticLabel => '게시물 미리보기 화면 열기';

  @override
  String get videoMetadataShareTitle => '공유';

  @override
  String get videoMetadataVideoDetailsSubtitle => '동영상 세부 정보';

  @override
  String get videoMetadataClassicDoneButton => '완료';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => '미리보기 재생';

  @override
  String get videoMetadataPausePreviewSemanticLabel => '미리보기 일시 정지';

  @override
  String get videoMetadataClosePreviewSemanticLabel => '동영상 미리보기 닫기';

  @override
  String get videoMetadataRemoveSemanticLabel => '삭제';

  @override
  String get fullscreenFeedRemovedMessage => '동영상이 삭제됐어요';

  @override
  String get fullscreenFeedEmptyMessage => '여기에 재생할 영상이 더 없어요';

  @override
  String get settingsBadgesTitle => '배지';

  @override
  String get settingsBadgesSubtitle => '받은 배지를 수락하고 발급한 배지 상태를 확인해요.';

  @override
  String get badgesTitle => '배지';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => '커뮤니티 팔로우';

  @override
  String get badgeSubscribedAction => '커뮤니티 팔로우 중';

  @override
  String get badgeAcceptedHoldersTitle => '이 커뮤니티의 사람들';

  @override
  String get badgeSubscriptionLoadError => '배지 구독을 불러오지 못했어요. 다시 시도해 주세요.';

  @override
  String get badgesLoadError => '배지를 불러오지 못했어요';

  @override
  String get badgesUpdateError => '배지를 업데이트하지 못했어요';

  @override
  String get badgesAwardedEmptyTitle => '아직 받은 배지가 없어요';

  @override
  String get badgesAwardedEmptySubtitle => '누가 Nostr 배지를 보내면 여기에 표시돼요.';

  @override
  String get badgesStatusAccepted => '수락됨';

  @override
  String get badgesStatusNotAccepted => '수락 안 함';

  @override
  String get badgesActionRemove => '제거';

  @override
  String get badgesActionAccept => '수락';

  @override
  String get badgesActionReject => '거절';

  @override
  String get badgesIssuedEmptyTitle => '아직 발급한 배지가 없어요';

  @override
  String get badgesIssuedEmptySubtitle => '발급한 배지는 여기에서 수락 상태를 보여줘요.';

  @override
  String get badgesIssuedNoRecipients => '이 배지에 대한 수령자를 찾지 못했어요.';

  @override
  String get badgesRecipientAcceptedStatus => '수령자가 수락했어요';

  @override
  String get badgesRecipientWaitingStatus => '수령자를 기다리는 중';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '숨김 ($count)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => '복원';

  @override
  String get badgesHiddenSnackbar => '배지를 숨겼어요';

  @override
  String get badgesHiddenSnackbarUndo => '실행 취소';

  @override
  String get badgesTabAwarded => '받은 배지';

  @override
  String get badgesTabCreated => '만든 배지';

  @override
  String get badgesTabIssued => '준 배지';

  @override
  String get badgesCreateAction => '새 배지';

  @override
  String get badgesCreatedEmptyTitle => '아직 만든 배지가 없어요';

  @override
  String get badgesCreatedEmptySubtitle => '하나 만들어서 받을 자격이 있는 사람에게 주세요.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count명에게 줬어요',
      zero: '아직 준 사람이 없어요',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => '새 배지';

  @override
  String get badgeEditorEditTitle => '배지 수정';

  @override
  String get badgeEditorNameLabel => '이름';

  @override
  String get badgeEditorNameHint => '장면 도둑';

  @override
  String get badgeEditorIdentifierLabel => '식별자';

  @override
  String get badgeEditorIdentifierHelp => '배지 주소의 일부라서, 배지를 만든 뒤에는 바꿀 수 없어요.';

  @override
  String get badgeEditorIdentifierTaken =>
      '이 식별자를 쓰는 배지가 이미 있어요. 여기서 게시하면 덮어쓰니 그 배지를 수정해 주세요.';

  @override
  String get badgeEditorIdentifierRequired =>
      '배지에는 식별자가 필요해요. 이름으로 채워지지 않았다면 직접 입력해 주세요.';

  @override
  String get badgeEditorDescriptionLabel => '설명';

  @override
  String get badgeEditorDescriptionHint => '단 하나의 루프로 시선을 훔친 사람에게.';

  @override
  String get badgeEditorArtworkLabel => '이미지';

  @override
  String get badgeEditorArtworkAdd => '이미지 추가';

  @override
  String get badgeEditorArtworkReplace => '교체';

  @override
  String get badgeEditorArtworkError => '그 이미지를 올리지 못했어요';

  @override
  String get badgeEditorArtworkRequired => '배지에는 이미지가 꼭 필요해요.';

  @override
  String get badgeEditorArtworkRemove => '이미지 삭제';

  @override
  String get badgeEditorArtworkSheetTitle => '배지 이미지';

  @override
  String get badgeDetailDeleteAction => '배지 삭제';

  @override
  String get badgeDetailDeleteTitle => '이 배지를 삭제할까요?';

  @override
  String get badgeDetailDeleteBody =>
      '릴레이에 배지와 당신이 준 모든 수여 기록을 지워 달라고 요청해요. 릴레이는 거절할 수 있고, 프로필에 고정한 사람은 직접 뺄 때까지 계속 갖고 있어요.';

  @override
  String get badgeDetailDeleteConfirm => '삭제';

  @override
  String get badgeEditorSaveAction => '배지 게시';

  @override
  String get badgeEditorSaveError => '배지를 게시하지 못했어요';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays에서 응답이 없었어요. 지금 게시하면 저희가 확인하지 못한 배지를 덮어쓸 수 있어요. 아무것도 게시되지 않았어요. 다시 시도하거나 응답하지 않은 릴레이를 제거해 주세요.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine 릴레이에서 응답이 없었어요. 지금 게시하면 저희가 확인하지 못한 배지를 덮어쓸 수 있어요. 아무것도 게시되지 않았어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get badgeEditorRelaysUnreachable =>
      '어떤 릴레이에도 연결하지 못해서 아무것도 게시되지 않았어요. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get badgeEditorDefinitionMissing =>
      '이 배지가 더 이상 릴레이에 없어서 업데이트할 게 없어요. 다른 앱에서 삭제됐을 수 있어요.';

  @override
  String get relaysManageAction => '릴레이 관리';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$relays에서 응답이 없어서 아무것도 변경되지 않았어요. 다시 시도하거나 응답하지 않은 릴레이를 제거해 주세요.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine 릴레이에서 응답이 없어서 아무것도 변경되지 않았어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get relaysUnreachableNothingChanged =>
      '어떤 릴레이에도 연결하지 못해서 아무것도 변경되지 않았어요. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get badgeEditorLoadError => '이 배지를 불러오지 못했어요';

  @override
  String get badgeDetailTitle => '배지';

  @override
  String get badgeDetailMadeBy => '만든 사람';

  @override
  String get badgeDetailWatchSeriesAction => '하이라이트 시리즈 보기';

  @override
  String get badgeDetailRecipientsTitle => '받은 사람';

  @override
  String get badgeDetailNoRecipients => '아직 아무도 갖고 있지 않아요.';

  @override
  String get badgeDetailAwardAction => '이 배지 주기';

  @override
  String get badgeDetailEditAction => '배지 수정';

  @override
  String get badgeDetailShareAction => '공유';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Divine에서 이 배지를 확인해 보세요: $link';
  }

  @override
  String get badgeDetailRevokeAction => '배지 회수';

  @override
  String get badgeDetailRevokeTitle => '이 배지를 회수할까요?';

  @override
  String get badgeDetailRevokeBody =>
      '이 사람에게 준 수여 기록을 지워 달라고 릴레이에 요청해요. 릴레이는 거절할 수 있고, 이미 프로필에 고정했다면 직접 뺄 때까지 그대로 남아요. 어느 쪽이든 알림은 가지 않아요.';

  @override
  String get badgeDetailRevokeSelfBody =>
      '자기 자신에게 준 수여 기록을 지워 달라고 릴레이에 요청하고, 배지를 프로필에서 내려요. 릴레이가 삭제를 거절하면 아무것도 바뀌지 않아요.';

  @override
  String get badgeDetailRevokeConfirm => '회수';

  @override
  String get badgeDetailRevokeSuccess => '배지를 회수했어요';

  @override
  String get badgeDetailBlockClaimantsAction => '배지 주장 계정 차단';

  @override
  String get badgeDetailBlockClaimantsTitle => '배지 주장 계정 차단';

  @override
  String get badgeDetailBlockClaimantsLoadError => '이 배지를 주장한 계정을 불러올 수 없었습니다';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle => '지금 이 배지를 주장한 사람이 없습니다';

  @override
  String get badgeDetailBlockClaimantsEmptyBody => '차단할 현재 주장 계정을 찾지 못했습니다.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count명을 차단할까요?',
      one: '1명을 차단할까요?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '지금 이 배지를 주장한 $count개 계정을 차단합니다. 해당 게시물은 내 피드에서 사라지고 알림은 가지 않습니다.',
      one: '지금 이 배지를 주장한 계정을 차단합니다. 해당 게시물은 내 피드에서 사라지고 알림은 가지 않습니다.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 계정 차단',
      one: '1개 계정 차단',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => '앞으로 배지를 수락하는 사람 차단';

  @override
  String get badgeAutoBlockHelp =>
      '앱으로 돌아오면 이 기기에서 새로 배지를 수락한 사람을 확인해요. 차단 내역은 기기 간에 동기화돼요. 안전 설정에서 이 기능을 꺼도 기존 차단은 유지돼요.';

  @override
  String get badgeAutoBlockEnabled => '이 배지의 자동 차단이 켜졌어요.';

  @override
  String get badgeDetailBlockClaimantsSuccess => '배지 주장 계정을 차단했습니다';

  @override
  String get badgeDetailBlockClaimantsFailure => '배지 주장 계정을 차단할 수 없었습니다';

  @override
  String get badgeDetailLoadError => '이 배지를 불러오지 못했어요';

  @override
  String get badgeDetailMissing => '어떤 릴레이에서도 이 배지를 찾을 수 없어요.';

  @override
  String get badgeDetailActionError => '처리하지 못했어요';

  @override
  String get badgeAwardTitle => '배지 주기';

  @override
  String get badgeAwardPickAction => '사람 고르기';

  @override
  String get badgeAwardManualLabel => '또는 키 붙여넣기';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => '최소 한 명은 골라 주세요.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count명에게 주기',
      zero: '배지 주기',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => '주기';

  @override
  String get badgeAwardToProfileAwarded => '이미 준 배지';

  @override
  String get badgeAwardToProfileSuccess => '배지를 줬어요';

  @override
  String get profileBadgeAwardedBy => '준 사람';

  @override
  String get profileBadgeRecipients => '받은 사람';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '외 $count명';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name 배지';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => '배지';

  @override
  String get profileBadgeFooterBody =>
      '배지는 Nostr에서 누구나 만들 수 있는 작은 상이에요. 친구나 크리에이터, 오늘 하루를 즐겁게 해준 사람에게 하나 보내보세요.';

  @override
  String get profileBadgeFooterLink => '내 배지 만들기';

  @override
  String get minorAccountReviewWelcomePageTitle => '가족 가이드';

  @override
  String get minorAccountReviewWelcomeTitle => '아직 16세가 아닌가요? 괜찮아요.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => '한 단계가 더 필요해요';

  @override
  String get minorAccountReviewModerationBody =>
      '이 계정이 16세 미만인 분의 것일 수 있어 자세히 살펴봐 달라는 요청을 받았어요. 이 절차는 다음 단계를 비공개로 유지하고, 나이에 맞는 길을 안내합니다.';

  @override
  String get minorAccountReviewRulesTitle => '규칙은 어디서나 같지 않아요';

  @override
  String get minorAccountReviewRulesBody =>
      '나라와 지역마다 청소년의 소셜 미디어 이용을 다르게 다룹니다. 그래서 가족이 잠시 멈추고 사실을 확인한 뒤 다음 단계를 함께 정하시길 부탁드려요.';

  @override
  String get minorAccountReviewApproachTitle => 'Divine의 생각';

  @override
  String get minorAccountReviewApproachBody =>
      '건강한 기술 습관은 잠시 멈추고, 돌아보고, 더 나은 것으로 관심을 돌리는 데서 나온다고 믿어요. 아이를 감시하거나 부모를 감독관으로 만드는 데서 나오지 않습니다. 연구 결과도 이를 뒷받침해요.';

  @override
  String get minorAccountReviewLearnMoreTitle => '가족을 위한 더 많은 정보';

  @override
  String get minorAccountReviewKidsPolicyCta => 'Divine의 어린이 정책 읽기';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      '청소년이 소셜 미디어를 더 안전하게 쓰도록 돕는 실용적인 팁, 대화 도구, 자료는 Divine 가족 가이드에서 확인하세요.';

  @override
  String get minorAccountReviewFamilyResourcesCta => '가족 가이드와 팁 보기';

  @override
  String get minorAccountReviewFooter =>
      '16세 이상인데 실수로 여기까지 오셨다면 Divine 지원팀에 연락해 주세요. 담당자가 직접 확인합니다.';

  @override
  String get minorAccountReviewTitle => '계정 검토';

  @override
  String get minorAccountReviewCheckingStatusTitle => '계정 상태 확인 중...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      '이 계정의 현재 검토 상태를 확인하는 동안 잠시 기다려 주세요.';

  @override
  String get minorAccountReviewDefaultTitle => '계정 검토가 필요해요';

  @override
  String get minorAccountReviewDefaultBody =>
      '이 계정이 Divine을 정상적으로 이용하려면 먼저 검토가 필요합니다.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return '케이스 ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => '케이스 ID';

  @override
  String get minorAccountReviewRestrictionsTitle => '지금 제한된 것';

  @override
  String get minorAccountReviewRestrictionPosting => '게시와 공개가 중단됨';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      '댓글, 좋아요, 리포스트, 팔로우가 중단됨';

  @override
  String get minorAccountReviewRestrictionMessaging => '일반 메시지 보내기와 답장이 중단됨';

  @override
  String get minorAccountReviewRestrictionSupport => '지원과 검수 메시지는 계속 이용 가능';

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
  String get minorAccountReviewOpenModerationMessage => '검수 메시지 열기';

  @override
  String get minorAccountReviewOpenReviewPage => '검토 페이지 열기';

  @override
  String get minorAccountReviewCheckAgain => '다시 확인';

  @override
  String get minorAccountReviewLogOut => '로그아웃';

  @override
  String get minorAccountReviewNextStepTitle => '다음 단계';

  @override
  String get minorAccountReviewNextStepBody =>
      '이 검토에 도움이 필요하면 지원 센터나 검수 메시지를 열어보세요.';

  @override
  String get minorAccountReviewInProgressTitle => '검토 진행 중';

  @override
  String get minorAccountReviewInProgressBody =>
      '지금 필요한 자료는 받았어요. 계정을 정상적으로 되돌리기 전에 팀이 이 케이스를 검토하고 있습니다.';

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
  String get minorAccountReviewUnder13Title => '13세 미만 계정';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return '이 계정이 13세 미만인 분의 것이라면, 부모님이나 보호자가 $supportEmail로 이메일을 보내면서 케이스 ID를 함께 적어주셔야 해요.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle => '아직 계정을 드릴 수 없어요';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine은 13세 미만 어린이를 위해 만들어지지 않았고, 전 세계의 소셜 미디어 규칙도 이를 허용하지 않아요.\n\n인터넷에는 원하는 것을 얻기 위해 거짓말하도록 부추기는 것이 많은데, 우리는 그게 싫습니다. 인생에 잘못된 교훈이고, 여기서 그걸 가르치지는 않을 거예요.';

  @override
  String get minorAccountReviewUnder13FamilyTitle => '대신 가족이 할 수 있는 일';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      '부모님이나 보호자가 계정을 만들어 게시할 수 있고, 여러분도 함께 영상에 나와도 전혀 문제없어요. 가족마다 맞는 방식으로 Divine을 즐기셨으면 합니다.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => '13세가 되면';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      '사는 곳의 규칙에 따라 다시 돌아와 본인 계정을 신청할 수 있어요. 그때 13~15세라면 부모님이나 보호자의 동의가 필요합니다.';

  @override
  String get minorAccountReviewUnder13HonestyTitle => '그냥 뒤로 가라고 하지 않는 이유';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      '인터넷의 많은 곳은 관문을 통과하려고 아무 말이나 하면 보상을 주도록 설계돼 있어요. 우리는 그게 좋다고 생각하지 않아요. 물론 뒤로 가서 실제보다 나이가 많다고 말할 수도 있지만, 그건 정직하지 않고, 우리는 당신이 원하는 걸 얻으려고 거짓말하도록 부추기지 않을 거예요.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      '우리는 젊은 사람들이 자신과 주변 사람들에게 건강하고 긍정적인 방식으로 Divine을 쓰도록 돕고 있어요. 또 우리는 지역마다 다른 법을 따라야 해요. 그래서 13세 미만이라면, 오늘은 본인의 계정을 가질 수 없다는 게 답이에요.';

  @override
  String get minorAccountReviewParentSupportInstructions => '보호자 지원 안내';

  @override
  String get minorAccountReviewErrorTitle => '계정 검토 상태를 불러오지 못했어요.';

  @override
  String get minorAccountReviewErrorBody => '잠시 후 다시 시도해 주세요.';

  @override
  String get minorAccountReviewTryAgain => '다시 시도';

  @override
  String get minorAccountReviewBackToReview => '계정 검토로 돌아가기';

  @override
  String get minorAccountReviewUnder13SupportTitle => '보호자 지원';

  @override
  String get minorAccountReviewUnder13Heading => '부모님 또는 보호자가 Divine에 연락해야 해요';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      '13세 미만으로 보이는 계정은 다음 단계가 부모님 또는 보호자의 이메일 연락입니다.';

  @override
  String get minorAccountReviewSupportEmailLabel => '지원 이메일';

  @override
  String get minorAccountReviewCopySupportEmail => '지원 이메일 복사';

  @override
  String get minorAccountReviewSupportEmailCopied => '지원 이메일을 복사했어요';

  @override
  String get minorAccountReviewCopyCaseId => '케이스 ID 복사';

  @override
  String get minorAccountReviewCaseIdCopied => '케이스 ID를 복사했어요';

  @override
  String get minorAccountReviewUnavailable => '사용할 수 없음';

  @override
  String get minorAccountReviewUnder13Instructions =>
      '부모님이나 보호자에게 케이스 ID를 함께 적고, 이 계정 검토 건으로 Divine에 연락한다는 점을 밝혀 달라고 전해주세요.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return '케이스 $caseId의 13세 미만 계정 검토';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Divine 지원팀께,\n\n13세 미만 아이의 부모 또는 보호자이며, 계정 검토 케이스 $caseId 건으로 연락드립니다.\n\n감사합니다.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle => '미성년자 계정 검토 시뮬레이션';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => '현재 상태';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return '제한됨 ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => '활성';

  @override
  String get devOptionsMinorReviewStateLoading => '불러오는 중...';

  @override
  String get devOptionsMinorReviewStateError => '상태 불러오기 오류';

  @override
  String get devOptionsMinorReviewClearTitle => '시뮬레이션 재정의 해제';

  @override
  String get devOptionsMinorReviewClearSubtitle => '다시 백엔드 또는 기본 활성 상태 사용';

  @override
  String get devOptionsMinorReviewTeenTitle => '13~15세 검토 케이스 시뮬레이션';

  @override
  String get devOptionsMinorReviewTeenSubtitle => '보호자 연락 경로가 있는 제한된 계정';

  @override
  String get devOptionsMinorReviewUnder13Title => '13세 미만 지원 케이스 시뮬레이션';

  @override
  String get devOptionsMinorReviewUnder13Subtitle => '보호자 이메일 안내만 있는 제한된 계정';

  @override
  String get devOptionsMinorReviewClearedToast => '미성년자 계정 검토 시뮬레이션을 해제했어요';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      '13세 미만 지원 케이스 시뮬레이션을 켰어요';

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
  String get devOptionsProtectedMinorSimulationTitle => '보호 대상 미성년자 시뮬레이션';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => '현재 상태';

  @override
  String get devOptionsProtectedMinorStateProtected => '보호 대상 미성년자 (13~15세)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => '보호 대상 아님';

  @override
  String get devOptionsProtectedMinorStateLoading => '불러오는 중…';

  @override
  String get devOptionsProtectedMinorStateError => '상태 읽기 오류';

  @override
  String get devOptionsProtectedMinorOverrideNone => '재정의 없음 (실제 계정 상태)';

  @override
  String get devOptionsProtectedMinorOverrideProtected => '재정의: 보호 대상 강제';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected => '재정의: 보호 대상 아님 강제';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      '보호 대상 미성년자 시뮬레이션 (13~15세)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      '#175/#176 보호 기능을 검증하려고 보호 대상 미성년자 상태를 강제합니다';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle => '성인 시뮬레이션';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      '보호 대상 아님 강제 (명시적 부정으로, 재정의 없음과는 다름)';

  @override
  String get devOptionsProtectedMinorClearTitle => '재정의 해제';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Keycast가 관리하는 실제 계정 상태로 돌아가기';

  @override
  String get devOptionsProtectedMinorEnabledToast => '보호 대상 미성년자 상태를 강제로 켰어요';

  @override
  String get devOptionsProtectedMinorNonMinorToast => '보호 대상 미성년자 상태를 강제로 껐어요';

  @override
  String get devOptionsProtectedMinorClearedToast => '보호 대상 미성년자 재정의를 해제했어요';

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
  String get commentsRecordVideoButtonLabel => '영상 댓글 녹화';

  @override
  String get commentsOpenVideoLabel => '영상 댓글 열기';

  @override
  String get commentsMuteVideoReplyLabel => '영상 답글 음소거';

  @override
  String get commentsUnmuteVideoReplyLabel => '영상 답글 음소거 해제';

  @override
  String get commentsOpenReplyParentLabel => '답글 대상 영상 열기';

  @override
  String get commentsReplyParentSectionTitle => '답글 대상';

  @override
  String commentsReplyParentLabel(String target) {
    return '$target에 답글';
  }

  @override
  String get commentsReplyParentFallbackLabel => '영상에 답글';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return '인증된 $platform 계정: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => '인증된 계정';

  @override
  String get profileEditGetVerifiedCta => '인증 받기';

  @override
  String get profileEditGetVerifiedSubtitle => '소셜 미디어 계정을 연결해서 진짜 너인 걸 알려줘.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return '웹사이트 방문: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => '웹사이트를 열 수 없어요';

  @override
  String get videoMetadataEditCoverTitle => '커버 편집';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel => '커버 변경 사항 취소';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      '선택한 프레임을 동영상 커버로 사용';

  @override
  String get videoMetadataEditCoverStripSemanticLabel => '커버 프레임 선택을 위해 동영상 탐색';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return '$count화 중 $number화';
  }

  @override
  String get videoEditorSeriesAddCut => '여기서 자르기';

  @override
  String get videoEditorSeriesRemoveCut => '자르기 삭제';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return '$first화와 $second화 사이 자르기';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60초 시리즈';

  @override
  String get videoRecorderSixtySecondsTitle => '1분을 여러 화로 나눠서';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divine 영상은 최대 6.3초라서, 1분 영상은 여러 화로 잘려 시리즈로 순서대로 게시돼요. 다르게 자르고 싶다면 편집기에서 자르기를 옮기거나 추가해 보세요.';

  @override
  String get videoMetadataTagsPickerSearchHint => '태그 검색 또는 추가';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      '사람들이 동영상을 발견할 수 있도록 태그를 추가하세요';

  @override
  String get videoMetadataTagsPickerNoResults => '일치하는 태그 없음';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '해시태그는 최대 $max자까지 쓸 수 있어요.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '해시태그는 최대 $max개까지 추가할 수 있어요.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '해시태그는 최대 $max개까지 추가할 수 있어요.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개를 지우면 새로 추가할 수 있어요.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$max자 중 $count자',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '\"#$tag\" 추가';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, 동영상 속 스티커에서';
  }

  @override
  String get authUnder16Prefix => '아직 16세가 아니세요? 괜찮아요. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => '그 이유는';

  @override
  String get generalSettingsHoldToRecord => '길게 눌러서 녹화';

  @override
  String get generalSettingsHoldToRecordSubtitle => '길게 누르면 녹화가 시작되고, 놓으면 멈춰요';

  @override
  String get settingsBackUpRecordings => '녹화본을 갤러리에 백업';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      '새 녹화본마다 갤러리에 사본을 저장해요. 다른 앱과 클라우드 사진 백업에서도 볼 수 있어요.';

  @override
  String get settingsMirrorFrontCamera => '전면 카메라 좌우 반전';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      '전면 카메라 클립을 미리보기에서 보이는 그대로 저장해요. 화면 속 글자는 좌우가 뒤집혀 보여요.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '프로필에 영상 $count개를 게시했어요',
      one: '프로필에 영상을 게시했어요',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => '메시지 보내기';

  @override
  String get emojiPickerSearchHint => '검색';

  @override
  String get emojiCategoryRecent => '최근 사용';

  @override
  String get emojiCategorySmileys => '스마일리 및 사람';

  @override
  String get emojiCategoryAnimals => '동물 및 자연';

  @override
  String get emojiCategoryFood => '음식 및 음료';

  @override
  String get emojiCategoryActivities => '활동';

  @override
  String get emojiCategoryTravel => '여행 및 장소';

  @override
  String get emojiCategoryObjects => '사물';

  @override
  String get emojiCategorySymbols => '기호';

  @override
  String get emojiCategoryFlags => '깃발';

  @override
  String get videoEditorMarkerLabel => '마커';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel => '타임라인 마커 추가';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel => '타임라인 마커 제거';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      '재생 헤드의 마커 제거';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => '마커를 삭제할까요?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      '타임라인에서 마커만 제거합니다. 편집 내용은 그대로 유지됩니다.';

  @override
  String get videoEditorVolumeLongPressHint => '모든 트랙 음소거 또는 해제';

  @override
  String get videoEditorSplitFailed => '분할에 실패했습니다. 다시 시도해 주세요.';

  @override
  String get videoEditEditSubtitles => '자막 편집';

  @override
  String get subtitleEditorTitle => '자막 편집';

  @override
  String get subtitleEditorSave => '저장';

  @override
  String get subtitleEditorProcessing => '자막을 아직 생성하고 있어요. 잠시 후 다시 확인해주세요.';

  @override
  String get subtitleEditorNoSpeech =>
      '이 영상에서는 말소리가 감지되지 않았어요. 자막으로 만들 내용이 없네요.';

  @override
  String get subtitleEditorWriteOwn => '직접 쓰기';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      '이 영상에는 이미 자막이 있어요. 새로 써서 저장하면 기존 자막이 대체돼요.';

  @override
  String get subtitleEditorAddCue => '줄 추가';

  @override
  String get subtitleEditorRemoveCue => '이 줄 삭제';

  @override
  String get subtitleEditorPreviewUnavailable =>
      '지금은 동영상을 재생할 수 없지만 자막은 계속 고칠 수 있어요.';

  @override
  String get subtitleEditorPlayPreview => '동영상 재생';

  @override
  String get subtitleEditorPausePreview => '동영상 일시정지';

  @override
  String get subtitleEditorInvalidHint => '모든 줄에는 텍스트와 시작보다 늦은 종료 시간이 필요해요.';

  @override
  String get subtitleEditorLoadError => '자막을 불러오지 못했어요. 다시 시도해주세요.';

  @override
  String get subtitleEditorSaveSuccess => '자막을 업데이트했어요';

  @override
  String get subtitleEditorSaveError => '자막을 저장하지 못했어요. 다시 시도해주세요.';

  @override
  String get subtitleEditorRetry => '다시 시도';

  @override
  String get subtitleEditorCueHint => '자막 텍스트';

  @override
  String get imageCropEditorRotateLabel => '회전';

  @override
  String get imageCropEditorFlipLabel => '뒤집기';

  @override
  String get imageCropEditorResetLabel => '초기화';

  @override
  String get imageCropEditorCloseSemanticLabel => '자르기 취소';

  @override
  String get imageCropEditorDoneSemanticLabel => '자르기 적용';

  @override
  String get imageCropEditorProcessing => '자르기 적용 중…';

  @override
  String get backgroundUploadNotificationTitle => '동영상 업로드 중';

  @override
  String get monetizationSettingsTitle => '크리에이터 후원';

  @override
  String get monetizationSettingsSubtitle => '팁과 구독 링크 추가';

  @override
  String get monetizationSettingsIntroTitle => '외부 링크만';

  @override
  String get monetizationSettingsIntroBody =>
      '직접 관리하는 링크를 추가하세요. Divine은 결제를 처리하지 않으며, 이 링크로 앱 안의 콘텐츠가 열리지도 않습니다.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '프로필에 활성 링크 $count개',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => '팁 보내기';

  @override
  String get monetizationSettingsSubscriptionSection => '구독 / 후원';

  @override
  String get monetizationSettingsSave => '후원 링크 저장';

  @override
  String get monetizationSettingsSaving => '저장 중...';

  @override
  String get monetizationSettingsSaved => '후원 링크를 업데이트했어요';

  @override
  String get monetizationSettingsSaveFailed =>
      '후원 링크를 저장하지 못했어요. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get monetizationSettingsErrorEmpty => '핸들이나 URL을 추가하세요.';

  @override
  String get monetizationSettingsErrorInvalid => '이 링크는 올바르지 않아 보여요.';

  @override
  String get monetizationSettingsErrorWrongProvider => '이 제공업체에 맞는 링크를 사용하세요.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag 또는 cash.app 링크';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me 핸들 또는 링크';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo 핸들 또는 링크';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon 핸들 또는 링크';

  @override
  String get monetizationSettingsHintSubstack => 'Substack 도메인 또는 링크';

  @override
  String get monetizationSettingsHintMedium => 'Medium 핸들 또는 링크';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective 슬러그 또는 링크';

  @override
  String get profileSupportSheetTitle => '이 크리에이터 후원하기';

  @override
  String get profileSupportSheetBody =>
      '이 링크들은 Divine 밖에서 열립니다. 여기서 앱 안의 콘텐츠가 열리지는 않아요.';

  @override
  String get profileSupportTipSection => '팁 보내기';

  @override
  String get profileSupportSubscriptionSection => '구독 / 후원';

  @override
  String get profileSupportButtonLabel => '후원';

  @override
  String get monetizationTipsSettingsTitle => '팁';

  @override
  String get monetizationTipsSettingsSubtitle => '선택 사항인 팁 링크 추가';

  @override
  String get monetizationTipsSettingsIntroTitle => '선택 사항인 팁만';

  @override
  String get monetizationTipsSettingsIntroBody =>
      '팁은 사용자끼리 주고받는 선택 사항인 선물이에요. Divine에서 콘텐츠, 구독, 기능, 순위, 노출, 접근 권한이 열리지는 않습니다.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '프로필에 활성 팁 링크 $count개',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => '팁 링크 저장';

  @override
  String get monetizationTipsSettingsSaved => '팁 링크를 업데이트했어요';

  @override
  String get profileTipButtonLabel => '팁';

  @override
  String get profileTipSheetTitle => '이 크리에이터에게 팁 보내기';

  @override
  String get profileTipSheetBody =>
      '팁 링크는 Divine 밖에서 열립니다. 선택 사항이며 Divine에서 콘텐츠, 구독, 기능, 접근 권한이 열리지는 않아요.';

  @override
  String get settingsStorageTitle => '저장공간';

  @override
  String get settingsStorageUsedByDivine => 'Divine 사용량';

  @override
  String get settingsStorageCacheLegend => '캐시';

  @override
  String get settingsStorageOtherLegend => '다른 앱 및 시스템';

  @override
  String get settingsStorageFreeLegend => '사용 가능한 공간';

  @override
  String get settingsStorageFreeUpSpace => '공간 확보';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$size 확보';
  }

  @override
  String get settingsStorageFreeUpHint => '클립과 초안은 그대로 유지됩니다.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$size 확보하시겠습니까?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      '캐시된 동영상, 썸네일, 그리고 더 이상 어떤 클립이나 초안에서도 사용하지 않는 파일을 삭제합니다. 클립과 초안은 그대로 유지됩니다.';

  @override
  String get settingsStorageFreeUpConfirmAction => '확보';

  @override
  String settingsStorageFreedUp(String size) {
    return '$size 확보됨';
  }

  @override
  String get settingsStorageVideoCacheTitle => '동영상 캐시';

  @override
  String get settingsStorageVideoCacheDescription =>
      '시청한 동영상은 잠시 저장되어 다음에 바로 재생됩니다.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return '자동, 최대 $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return '최대 $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => '문제 해결';

  @override
  String get settingsStorageFixProblemsSubtitle => '클립 확인 또는 앱 데이터 초기화';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '재생할 수 없는 클립 $count개';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle => '동영상 파일이 없습니다. 탭하여 삭제하세요.';

  @override
  String settingsStorageTrashTitle(int count) {
    return '삭제된 클립 $count개';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return '아직 $size를 차지하고 있어요. 탭하면 휴지통을 비울 수 있어요.';
  }

  @override
  String get settingsStorageTrashOtherAccounts => '이 기기에 있는 다른 계정의 클립도 포함돼요.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return '라이브러리에 없는 녹화 $count개';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size 사용 중. 탭하여 삭제하세요.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return '녹화 $count개를 삭제할까요?';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '이 녹화들을 쓰는 클립이나 초안은 없지만, 여전히 내 동영상이에요. 삭제하면 공간이 $size 늘어나요. 되돌릴 수 없어요.',
      one:
          '이 녹화를 쓰는 클립이나 초안은 없지만, 여전히 내 동영상이에요. 삭제하면 공간이 $size 늘어나요. 되돌릴 수 없어요.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => '녹화를 삭제했어요';

  @override
  String get settingsStorageChecking => '확인 중…';

  @override
  String get settingsStorageMeasuring => '계산 중…';

  @override
  String get settingsStorageContentSectionTitle => '내 클립과 초안';

  @override
  String get settingsStorageLibraryDescription => '동영상 파일이 없는 손상된 클립을 확인합니다.';

  @override
  String get settingsStorageScanButton => '라이브러리 확인';

  @override
  String get settingsStorageLibraryHealthy => '손상된 클립이 없습니다';

  @override
  String get settingsStorageBrokenClipsRemoved => '손상된 클립을 제거했습니다';

  @override
  String get settingsStorageError => '문제가 발생했습니다';

  @override
  String get settingsStorageMaxVideoCacheLabel => '최대 동영상 캐시';

  @override
  String get settingsStorageAutoCacheTitle => '크기 자동 조절';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      '휴대폰 저장 공간이 차면 줄어들어 여유 공간을 확보하는 데 도움을 줘요.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return '동영상에 최대 $size 사용 중';
  }

  @override
  String get settingsStorageAutoCacheLowSpace => '휴대폰 저장 공간이 부족해서 평소보다 작아요';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ 동영상 $count개';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => '손상된 클립을 제거할까요?';

  @override
  String get settingsStorageRepairDescription =>
      '앱이 자꾸 종료되거나 이상하게 작동하면 로컬 데이터를 초기화하면 대개 해결돼요. 클립과 초안은 그대로 남아요.';

  @override
  String get settingsStorageRepairButton => '앱 데이터 초기화';

  @override
  String get settingsStorageRepairConfirmTitle => '앱 데이터를 초기화할까요?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      '캐시된 피드 데이터와 임시 파일이 삭제돼요. 클립, 초안, 설정, 로그인은 남지만 그다음에 앱을 다시 시작해야 해요.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size가 삭제돼요';
  }

  @override
  String get settingsStorageRepairConfirmAction => '초기화';

  @override
  String get settingsStorageRepairInProgress => '초기화 중…';

  @override
  String get settingsStorageRepairSuccess => '완료 — 앱을 다시 시작하면 끝나요.';

  @override
  String get settingsStorageRepairFailure => '전부 초기화하지 못했어요. 다시 시작한 뒤 시도해 주세요.';

  @override
  String get nostrSettingsSignatureVerification => '서명 확인';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Divine이 릴레이 이벤트 서명을 언제 확인할지 선택하세요. 이벤트 ID는 항상 먼저 검증됩니다.';

  @override
  String get nostrSettingsSignatureVerificationAll => '모든 릴레이';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      '가장 안전합니다. 모든 릴레이 이벤트 서명을 확인합니다.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => '신뢰할 수 없는 릴레이';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      '이미 구성된 풀에 있는 릴레이는 확인을 건너뜁니다.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Divine 외 릴레이';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Divine 릴레이는 신뢰하고 나머지는 확인합니다.';

  @override
  String get settingsCrosspostingTitle => '크로스 포스팅';

  @override
  String get settingsCrosspostingSubtitle => '영상을 다른 플랫폼에 공유해요';

  @override
  String get crosspostingSignInRequired => '크로스 포스팅을 관리하려면 Divine으로 로그인해 주세요';

  @override
  String get crosspostingLoadFailed => '크로스 포스팅 설정을 불러오지 못했어요';

  @override
  String get crosspostingNoPlatforms => '지금은 사용할 수 있는 크로스 포스팅 플랫폼이 없어요';

  @override
  String get crosspostingRetry => '다시 시도';

  @override
  String get crosspostingNotConnected => '연결되지 않음';

  @override
  String get crosspostingConnected => '연결됨';

  @override
  String get crosspostingNeedsReconnect => '다시 연결해야 해요';

  @override
  String get crosspostingConnect => '연결';

  @override
  String get crosspostingReconnect => '다시 연결';

  @override
  String get crosspostingDisconnect => '연결 해제';

  @override
  String get crosspostingModeOff => '끔';

  @override
  String get crosspostingModeManual => '수동';

  @override
  String get crosspostingModeManualSubtitle => '영상마다 직접 선택해요';

  @override
  String get crosspostingModeAutomatic => '자동';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      '앞으로 올리는 영상은 자동으로 게시돼요 — 이걸 켠 뒤에 올린 영상만요';

  @override
  String get crosspostingNotConnectedError => '게시 방식을 바꾸려면 이 플랫폼을 먼저 연결해 주세요.';

  @override
  String get crosspostingGenericError => '문제가 생겼어요. 다시 시도해 주세요.';

  @override
  String get crosspostingCallbackTimeoutError =>
      '로그인 페이지에서 응답이 오지 않았어요. 거기서 연결을 마쳤다면 새로 고쳐 보세요 — 이미 계정이 연결되어 있을 수도 있어요.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform 연결됨';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform을(를) 연결하지 못했어요';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return '$platform에서 연결이 취소됐어요';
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
  String get supporterStickerPacks => '서포터가 되면 동영상과 채팅에 쓸 수 있는 스티커 팩이 더 많아져요.';

  @override
  String get supporterJoinLabel => '서포터 되기';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name님은 $badge예요';
  }

  @override
  String get supporterLightboxBadge => 'Divine 서포터';

  @override
  String get supporterLightboxBody => '더 열려 있고 창의적인 인터넷을 위해 독립 앱을 후원하고 있어요.';

  @override
  String get supporterLightboxBenefitIndependent => 'Divine의 독립을 지켜요';

  @override
  String get supporterLightboxBenefitFeatures => '새롭고 신나는 기능을 지원해요';

  @override
  String get supporterLightboxBenefitCommunity => '더 창의적인 커뮤니티에 힘을 보태요';

  @override
  String get supporterLightboxMaybeLater => '나중에';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine 서포터';

  @override
  String get supporterTileSubtitle => '선택형 구독으로 Divine을 후원해요.';

  @override
  String get supporterHeroTitle => 'Divine이 계속 돌아가게 해주세요';

  @override
  String get supporterActiveBadge => 'Divine 서포터예요. 계속 이어가 주셔서 고마워요.';

  @override
  String get supporterPreparingCheckout => '결제를 준비하고 있어요…';

  @override
  String get supporterPurchasePending => '구매가 승인 대기 중이에요.';

  @override
  String get supporterPurchaseConfirming => '후원 확인 중…';

  @override
  String get supporterStoreChecking => '스토어 확인 중…';

  @override
  String get supporterUnavailable => '지금은 여기서 서포터 구독을 사용할 수 없어요.';

  @override
  String get supporterStoreNotInThisBuild =>
      '이 버전의 Divine에서는 멤버십을 Google Play나 App Store로만 이용할 수 있어요. Divine을 응원할 다른 방법도 곧 나와요.';

  @override
  String get supporterPricePerMonth => '월';

  @override
  String get supporterPricePerYear => '년';

  @override
  String supporterSavePercent(String percent) {
    return '$percent 절약';
  }

  @override
  String get supporterRestorePurchases => '구매 복원';

  @override
  String get supporterTermsOfUse => '이용약관';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      '플랜은 해지할 때까지 표시된 가격으로 자동 갱신돼요. 다음 갱신 최소 24시간 전까지 App Store 구독 설정에서 언제든지 해지할 수 있어요.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      '플랜은 해지할 때까지 표시된 가격으로 자동 갱신돼요. 다음 갱신 최소 24시간 전까지 Google Play 구독 설정에서 언제든지 해지할 수 있어요.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      '서포터 멤버십에는 Divine Confirmation이 포함돼요. 서포터가 된 후에는 이중 결제를 피하려면 App Store 설정에서 별도로 가입한 Divine Confirmation 구독을 취소하세요.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      '서포터 멤버십에는 Divine Confirmation이 포함돼요. 서포터가 된 후에는 이중 결제를 피하려면 Google Play 설정에서 별도로 가입한 Divine Confirmation 구독을 취소하세요.';

  @override
  String get supporterDismissError => '오류 닫기';

  @override
  String get supporterErrorStoreUnavailable => '이 기기에서 스토어를 사용할 수 없어요.';

  @override
  String get supporterErrorPurchaseFailed => '구매가 완료되지 않았어요. 결제되지 않았어요.';

  @override
  String get supporterErrorOfferChanged =>
      '결제하기 전에 가격이나 혜택이 바뀌었어요. 결제되지 않았어요. 플랜을 확인하고 다시 시도해주세요.';

  @override
  String get supporterErrorPurchasePending => '구매가 승인 대기 중이에요.';

  @override
  String get supporterErrorRestoreFailed => '복원할 서포터 구독을 찾지 못했어요.';

  @override
  String get supporterErrorOwnershipConflict => '이 구매는 다른 Divine 계정에 속해 있어요.';

  @override
  String get supporterErrorVerificationUnavailable =>
      '지금은 Divine에서 서포터 상태를 확인할 수 없어요.';

  @override
  String get supporterErrorUnknown => '문제가 생겼어요. 다시 시도해주세요.';

  @override
  String get profileNotifyBellOff => '새 영상 알림 받기';

  @override
  String get profileNotifyBellOn => '새 영상 알림 끄기';

  @override
  String get profileNotifyUpdateFailed => '저장하지 못했습니다. 다시 시도할까요?';

  @override
  String get savedSoundYourLabel => '내 라벨';

  @override
  String get savedSoundAddHashtags => '해시태그 추가';

  @override
  String get savedSoundDeviceOnly => '이 기기에 저장됨';

  @override
  String get savedSoundDetailsRetry => '해당 정보를 저장하지 못했어요. 탭해서 다시 시도하세요.';

  @override
  String get savedSoundFallbackTitle => '저장한 사운드';

  @override
  String get savedSoundPreviewAction => '사운드 미리 듣기';

  @override
  String get savedSoundEditAction => '사운드 정보 편집';

  @override
  String get savedSoundRemoveAction => '저장한 사운드 삭제';

  @override
  String get savedSoundOpenAction => '사운드 열기';

  @override
  String get savedSoundReuseUnavailable => '이제 새 영상에는 쓸 수 없어요';

  @override
  String get savedSoundClearHashtagFilter => '해시태그 필터 지우기';

  @override
  String get soundAllowRemix => '다른 사람이 이 사운드를 리믹스하도록 허용';

  @override
  String get soundReuseUnavailable => '이 사운드는 지금 리믹스할 수 없어요.';

  @override
  String get soundPublicCredit => '공개 사운드 크레딧';

  @override
  String get soundCreditRequired => '게시하기 전에 공개 사운드 크레딧을 추가하세요.';

  @override
  String get soundSharedAs => '공유 이름';

  @override
  String get soundOwnWork => '이 사운드는 내가 만들었어요';

  @override
  String soundCreatorBy(String creator) {
    return '제작: $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return '$publisher님이 공유';
  }

  @override
  String get soundRemixingAllowed => '리믹스 허용';

  @override
  String get soundCreditOnly => '크레딧만';

  @override
  String get soundCreditTitleLabel => '사운드 제목';

  @override
  String get soundCreditCreatorLabel => '제작자';

  @override
  String get soundCreditSourceUrlLabel => '출처 URL';

  @override
  String get soundCreditPublicHashtagsLabel => '공개 해시태그';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => '태그 선택 취소';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel => '선택한 태그 적용';

  @override
  String get userPickerCancelSemanticLabel => '사용자 선택 취소';

  @override
  String get userPickerConfirmSemanticLabel => '선택한 사용자 확인';

  @override
  String get userPickerClearSelectionSemanticLabel => '사용자 선택 지우기';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      '콘텐츠 경고 선택 취소';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      '선택한 콘텐츠 경고 적용';

  @override
  String get videoEditorCloseEditorSemanticLabel => '동영상 편집기 닫기';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel => '게시물 세부 정보로 계속';

  @override
  String get videoEditorWatermarkLabel => '워터마크';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return '$tool의 변경 사항 취소';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return '$tool의 변경 사항 적용';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => '오디오 제거';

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
  String get verifyTitle => '인증된 계정';

  @override
  String get verifySignedOutMessage => '계정을 연결하려면 로그인해.';

  @override
  String get verifyIntro => '이미 쓰는 계정을 연결하면 진짜 너라는 걸 바로 알 수 있어.';

  @override
  String get verifyLoadFailed => '연결을 불러오지 못했어.';

  @override
  String get verifyRetry => '다시 시도';

  @override
  String get verifyLinkedSectionTitle => '연결됨';

  @override
  String get verifyVerifierUnreachable => '인증 서비스에 연결하지 못해서 전부 확인 안 됨으로 표시돼.';

  @override
  String get verifyAddSectionTitle => '계정 추가';

  @override
  String get verifyAllPlatformsLinked => '지원하는 건 전부 연결했어.';

  @override
  String get verifyStatusVerified => '인증됨';

  @override
  String get verifyStatusUnverified => '인증 안 됨';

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
      '프로필에서 연결된 계정을 보여 주는 확인 체크 표시를 받을 수 있어요. 각 계정에 로그인해서 연결할 수 있어요.';

  @override
  String get verifyConfirmationIncludedTitle => '포함된 기능';

  @override
  String get verifyConfirmationIncludedCheckmark => '프로필 확인 체크 표시';

  @override
  String get verifyConfirmationIncludedSignIn => '로그인으로 계정 연결';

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
  String get verifyGetConfirmation => 'Divine Confirmation 이용하기';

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
    return '$platform 계정 $identity 연결 해제';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '$platform 연결을 해제할까?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity이(가) 프로필에 더 이상 표시되지 않아. 나중에 다시 연결할 수 있지만, 그때는 다시 로그인하거나 새 증명을 게시해야 해.';
  }

  @override
  String get verifyUnlinkConfirmCta => '연결 해제';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return '$platform 계정 연결';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => '한 번 탭';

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
    return '$platform에 로그인하면 나머지는 우리가 처리해. 아무것도 게시되지 않아.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return '$platform(으)로 계속';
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
  String get verifyConnectProofTitle => '또는 증명을 게시';

  @override
  String get verifyConnectProofExplainer => '그 계정에 npub을 게시하고, 그 게시물 링크를 붙여넣어.';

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
  String get verifyNpubLabel => '내 npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'npub 복사';

  @override
  String get verifyNpubCopied => 'npub 복사됨';

  @override
  String get verifyIdentityLabel => '계정 이름';

  @override
  String get verifyProofLabel => '게시물 링크';

  @override
  String get verifyConnectProofCta => '확인하고 연결';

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
  String get verifyErrorVerifierUnreachable => '인증 서비스에 연결하지 못했어. 잠시 후 다시 시도해.';

  @override
  String get verifyErrorOauthFailed => '잘 안 됐어. 한 번 더 해봐.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => '핸들부터 입력해.';

  @override
  String get verifyErrorPublishFailed => '인증은 됐는데 업데이트를 받아준 릴레이가 없어. 다시 시도해.';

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
      '여기는 아직 원탭 로그인이 준비 안 됐어. 아래 증명 게시물을 써.';

  @override
  String get verifyConnectProofExplainerGithub =>
      '첫 번째 파일에 npub을 넣은 공개 gist를 만들고 그 gist 링크를 붙여넣어.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      '우리 봇이 읽을 수 있는 Discord 채널에 npub을 올리고 그 메시지 링크를 붙여넣어. 서버 초대는 아무것도 증명하지 못해.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      '그 계정에서 npub을 트윗하고, 그 트윗 링크를 붙여넣어.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      '그 계정에서 npub을 올리고 링크를 붙여넣어. 계정 이름에는 인스턴스가 있어야 해 — example이 아니라 mastodon.social/@example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      '연결되는 건 채널이야, 네 텔레그램 계정이 아니라. 먼저 공개 링크가 필요해 (텔레그램은 새 채널을 비공개로 만들어). 거기에 npub을 올리고 메시지 링크를 붙여넣어.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      '위에서 로그인했어? 그럼 더 필요 없어. 안 했으면 npub을 올리고 그 게시물 링크를 붙여넣어.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      '영상 캡션에 npub을 넣고, 그 영상 링크를 붙여넣어.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      '영상 설명에 npub을 넣고, 그 영상 링크를 붙여넣어.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform 연결됐어.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      '그건 비공개 채널이거나 초대 링크야. 채널에 공개 링크를 설정한 다음 메시지 링크를 붙여넣어.';

  @override
  String get verifyErrorRemoveFailed => '연결을 해제하지 못했어. 다시 시도해.';

  @override
  String get verifyErrorLinksUnreadable =>
      '현재 연결을 읽지 못해서 아무것도 바꾸지 않았어. 연결 상태를 확인하고 다시 시도해.';

  @override
  String get verifyChannelLabel => '채널 이름';

  @override
  String get verifyHowItWorksTitle => '어떻게 작동해?';

  @override
  String get verifyHowItWorksIntro => '두 계정이 악수한다고 생각하면 돼:';

  @override
  String get verifyHowItWorksYourSide =>
      '네 Divine 프로필이 말해: “트위터의 @example이 나야.”';

  @override
  String get verifyHowItWorksOtherSide =>
      '네 트위터 계정이 확인해줘: “맞아, 그 Divine 프로필은 내 거야.”';

  @override
  String get verifyHowItWorksBothSides =>
      '우리가 양쪽을 다 확인해. 맞으면 인증 완료. 위조는 못 해 — 이름과 사진은 베낄 수 있어도 네 진짜 계정에서 글을 올릴 수는 없거든.';

  @override
  String get verifyHowItWorksOwnership =>
      '연결은 네 Nostr 신원에 저장되니까 여기서 언제든 지울 수 있어.';

  @override
  String get generalSettingsSectionIdentity => '신원';

  @override
  String get libraryFilterAll => '전체';

  @override
  String get libraryFilterArchive => '보관함';

  @override
  String get libraryFilterDeleted => '삭제됨';

  @override
  String get libraryCategoryNewChipLabel => '새로 만들기';

  @override
  String get libraryCategoryCreateSemanticLabel => '카테고리 만들기';

  @override
  String get libraryCategoryCreateTitle => '새 카테고리';

  @override
  String get libraryCategoryCreateAction => '만들기';

  @override
  String get libraryCategoryRenameTitle => '카테고리 이름 변경';

  @override
  String get libraryCategoryRenameAction => '이름 변경';

  @override
  String get libraryCategoryDeleteAction => '카테고리 삭제';

  @override
  String get libraryCategoryNameLabel => '카테고리 이름';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '“$name”을(를) 삭제할까요?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      '클립은 그대로 남아요. 전체로 돌아갈 뿐이에요.';

  @override
  String get libraryCategoryManageSemanticLabel => '이 카테고리 이름 변경 또는 삭제';

  @override
  String get libraryCategoryMoveTitle => '이동할 위치';

  @override
  String get libraryCategoryMoveNone => '카테고리 없음';

  @override
  String get libraryCategoryMoveNewCategory => '새 카테고리';

  @override
  String get libraryArchiveAction => '보관';

  @override
  String get libraryUnarchiveAction => '보관 취소';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 카테고리들에 유지할까요?',
      one: '이 카테고리에 유지할까요?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return '$name에 유지';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => '카테고리에 유지';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return '$name에서 제거';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => '카테고리에서 제거';

  @override
  String get libraryMoveSelectedClipsTooltip => '선택한 클립 이동';

  @override
  String get libraryCategoryEmptyTitle => '아직 아무것도 없어요';

  @override
  String get libraryCategoryEmptySubtitle => '클립 몇 개를 골라 이 카테고리로 옮겨 보세요.';

  @override
  String get libraryArchiveEmptyTitle => '보관한 항목이 없어요';

  @override
  String get libraryArchiveEmptySubtitle => '보관한 클립은 기본 라이브러리와 떨어져 여기에서 기다려요.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 $name(으)로 옮겼어요',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 카테고리에서 뺐어요',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 보관했어요',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개가 라이브러리로 돌아왔어요',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => '이메일 변경';

  @override
  String get accountSettingsChangeEmailSubtitle => '계정을 다른 주소로 옮기기';

  @override
  String get accountSettingsChangePassword => '비밀번호 변경';

  @override
  String get accountSettingsChangePasswordSubtitle => '로그인에 쓸 새 비밀번호 정하기';

  @override
  String get accountCredentialsNeedsSignIn => '세션이 만료됐어요. 다시 로그인한 뒤 변경해 주세요.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Google이나 Apple로 로그인해서 아직 비밀번호가 없어요. 비밀번호를 설정할 수 있는 링크를 이메일로 보내 드릴 수 있어요.';

  @override
  String get accountCredentialsPasswordSetupSend => '이메일로 링크 받기';

  @override
  String get accountCredentialsPasswordSetupSent => '이메일에서 비밀번호 설정 링크를 확인하세요.';

  @override
  String get accountCredentialsRateLimited => '시도가 너무 많아요. 몇 분 뒤에 다시 해 주세요.';

  @override
  String get accountCredentialsNetwork =>
      'Divine에 연결하지 못했어요. 연결 상태를 확인하고 다시 시도해 주세요.';

  @override
  String get accountCredentialsUnknown => '잘 안 됐어요. 다시 시도해 주세요.';

  @override
  String get changePasswordSubtitle => '현재 비밀번호를 입력한 뒤 새 비밀번호를 정하세요.';

  @override
  String get changePasswordCurrentLabel => '현재 비밀번호';

  @override
  String get changePasswordWrongCurrent => '현재 비밀번호가 아니에요.';

  @override
  String get changePasswordSuccess => '비밀번호를 변경했어요.';

  @override
  String get changeEmailSubtitle =>
      '새 이메일 주소로 링크를 보내 드려요. 계정에 이미 이메일 주소가 등록되어 있으면 그 주소로도 링크를 보내 드려요.';

  @override
  String changeEmailCurrentAddress(String email) {
    return '계정 주소: $email';
  }

  @override
  String get changeEmailNewLabel => '새 이메일';

  @override
  String get changeEmailPasswordLabel => '비밀번호';

  @override
  String get changeEmailSameAsCurrent => '이미 사용 중인 이메일 주소예요.';

  @override
  String get changeEmailWrongPassword => '비밀번호가 아니에요.';

  @override
  String get changeEmailSubmit => '확인 요청';

  @override
  String get changeEmailSentTitle => '이메일을 확인해 주세요';

  @override
  String changeEmailSentMessage(String email) {
    return '$email에 도착한 링크를 열어 주세요. 계정에 이미 이메일 주소가 등록되어 있으면 그 주소에 도착한 링크도 열어 주세요.';
  }

  @override
  String get changeEmailSentExpiry => '각 링크는 24시간 후에 만료돼요.';

  @override
  String get changeEmailSentDone => '알겠어요';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '영상 $formattedCount개',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => '맞팔로우';

  @override
  String get socialProofFollowsYou => '나를 팔로우함';

  @override
  String get socialProofYouFollow => '팔로우 중';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '팔로워 $formattedCount명',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage => '지금 영상을 불러올 수 없어요.\n저희 문제예요. 고치는 중이에요.';

  @override
  String get feedOfflineMessage => '오프라인 상태예요.\n연결을 확인하고 다시 시도해 주세요.';

  @override
  String get dbFailureTitle => '로컬 데이터베이스를 열지 못했습니다';

  @override
  String get dbFailureAdviceResettable =>
      '재시작으로는 해결되지 않습니다. 아래에서 로컬 데이터베이스를 초기화하면 Divine을 깨끗한 상태로 시작할 수 있습니다. 계정은 그대로 유지됩니다.';

  @override
  String get dbFailureAdviceRestart =>
      '기기 잠금을 해제한 뒤 Divine을 다시 실행하세요. 계속 발생하면 앱을 업데이트하거나 고객지원에 문의하세요.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Divine을 한 번 다시 시작해 보세요. 문제가 계속되면 앱을 업데이트하거나 지원팀에 문의하세요. 로컬 데이터는 그대로 보존되어 있습니다.';

  @override
  String dbFailureDiagnostic(String code) {
    return '진단: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divine 닫기';

  @override
  String get dbFailureResetAction => '로컬 데이터베이스 초기화';

  @override
  String get dbFailureConfirmTitle => '로컬 데이터베이스를 초기화할까요?';

  @override
  String get dbFailureConfirmBody =>
      '계정은 그대로 유지됩니다. 이 기기에 저장된 초안과 클립은 삭제됩니다. 메시지와 피드는 네트워크에서 다시 불러옵니다.';

  @override
  String get dbFailureResetConfirm => '지금 로컬 데이터베이스 초기화';

  @override
  String get dbFailureCancel => '취소';

  @override
  String get dbFailureResetFailed => '실패했습니다. Divine을 닫고 다시 시도하세요.';

  @override
  String get dbFailureResetDoneTitle => '로컬 데이터베이스가 초기화되었습니다';

  @override
  String get dbFailureResetDoneBody =>
      'Divine을 닫았다가 다시 여세요. 다음 실행에서 새 로컬 데이터베이스가 만들어집니다.';

  @override
  String get authSignInOptionsInfo => '로그인 옵션 정보';

  @override
  String get authShowPassword => '비밀번호 표시';

  @override
  String get authHidePassword => '비밀번호 숨기기';

  @override
  String get followUserSemanticLabel => '사용자 팔로우';

  @override
  String get unfollowUserSemanticLabel => '사용자 팔로우 취소';

  @override
  String get commentsLoadingSemanticLabel => '댓글 불러오는 중';

  @override
  String get analyticsWindowAll => '전체';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return '사용자 팔로우 $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return '사용자 팔로우 취소 $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / 월';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / 년';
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
  String get updateGentleTitle => '새 업데이트';

  @override
  String updateGentleBody(String version) {
    return '$version 버전이 나왔어요';
  }

  @override
  String get updateModerateTitle => '마지막 확인 이후 업데이트가 나왔어요';

  @override
  String get updateUrgentTitle => '중요한 수정 사항이 빠져 있어요';

  @override
  String get requiredUpdateTitle => 'Divine을 업데이트할 때예요';

  @override
  String get requiredUpdateBody =>
      '이 버전에는 그대로 둘 수 없는 문제가 있어요. 계속하려면 업데이트해 주세요. 초안과 클립은 이 기기에 그대로 남아요.';

  @override
  String get requiredUpdateUnavailableTitle => '이 버전은 더 이상 사용할 수 없어요';

  @override
  String get requiredUpdateUnavailableBody =>
      '그대로 둘 수 없는 문제가 있는데, 이 기기에 맞는 업데이트를 아직 찾지 못했어요. 나중에 다시 시도하거나 고객센터에 문의해 주세요. 앱을 삭제하면 초안과 클립이 사라지니 삭제하지 마세요.';

  @override
  String get updateNotNow => '나중에';

  @override
  String get updateAction => '업데이트';

  @override
  String get announcementViewContest => '콘테스트 보기';

  @override
  String get featuredFeedUnavailable => '이 추천 피드는 더 이상 이용할 수 없어요.';

  @override
  String updateNewIn(String version) {
    return '$version의 새로운 기능:';
  }

  @override
  String get settingsUpdateAvailable => '업데이트 가능';

  @override
  String get soundUploadChooseFile => '오디오 파일 선택';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV 또는 FLAC';

  @override
  String get soundUploadChangeFile => '변경';

  @override
  String get soundUploadReuseNotice =>
      'Divine의 누구나 이 사운드를 자기 영상에 쓸 수 있어요. 쓰일 때마다 내 이름이 표시돼요.';

  @override
  String get soundUploadShareAction => '사운드 공유';

  @override
  String get soundUploadShared => '사운드가 공개됐고 사운드에 저장됐어요.';

  @override
  String get soundUploadFailed => '해당 사운드를 공유하지 못했어요. 다시 시도해 주세요.';

  @override
  String get soundUploadSignInFirst => '사운드를 공유하려면 로그인해 주세요.';

  @override
  String get soundUploadAccountRestricted => '계정이 제한되어 있어서 이 사운드를 공유하지 못했어요.';

  @override
  String get savedSoundDeleteConfirmTitle => '이 사운드를 삭제할까요?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      '내 사운드니까 Divine의 사운드 목록과 크레딧에서 모두에게 사라져요. 오디오 파일 자체는 당분간 링크에 남아 있고, 이미 이 사운드를 쓴 영상의 오디오는 그대로 남아요.';

  @override
  String get savedSoundDeleteForEveryone => '모두에게 삭제';

  @override
  String get savedSoundRemoveLocallyOnly => '사운드에서만 제거';

  @override
  String get savedSoundDeleted => '사운드를 삭제했어요';

  @override
  String get savedSoundDeleteFailed => '해당 사운드를 삭제하지 못했어요. 다시 시도해 주세요.';

  @override
  String get savedSoundDeleteFailedNotOwner => '내가 공유한 사운드만 삭제할 수 있어요.';

  @override
  String get audioPickerTypeGroup => '오디오';

  @override
  String get soundUploadRetrySaveAction => '사운드에 다시 저장';

  @override
  String get crosspostingBenefitTitle => '루프를 어디든 데려가요';

  @override
  String get crosspostingBenefitBody =>
      'Divine에 한 번 올리면 Instagram으로 바로 공유돼요. 사람들은 이미 그곳에 있어요 — 만나러 가요. 보낸 루프마다 작은 링크가 함께 가서, 다음 크리에이터도 우리를 찾을 수 있어요.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return '$platform 연결';
  }

  @override
  String get crosspostingAutoTitle => '한 번만 설정하세요';

  @override
  String crosspostingAutoBody(String platform) {
    return '새로 올리는 루프는 자동으로 $platform에 전송돼요 — 추가 탭 없이요. 이걸 켠 뒤에 공개한 루프에만 적용돼요.';
  }

  @override
  String get crosspostingAutoEnable => '자동 켜기';

  @override
  String get settingsAccountTitle => '계정';

  @override
  String get settingsWhatYouSeeTitle => '표시할 콘텐츠';

  @override
  String get settingsCreateShareTitle => '만들기 및 공유';

  @override
  String get settingsPrivacySafetyTitle => '개인정보 및 안전';

  @override
  String get settingsAppPreferencesTitle => '앱 설정';

  @override
  String get settingsConnectionsTitle => '연결';

  @override
  String get settingsHelpAboutTitle => '도움말 및 Divine 정보';

  @override
  String get settingsCreatorToolsSection => '크리에이터 도구';

  @override
  String get settingsNostrNetworkSection => 'Nostr 네트워크';

  @override
  String get settingsAboutDivineSection => 'Divine 정보';

  @override
  String get settingsAdvancedSection => '고급';

  @override
  String get settingsAccountSubtitle => '로그인, 신원, 키 및 계정 데이터';

  @override
  String get settingsWhatYouSeeSubtitle => '언어, 자막, 동영상 표시 및 필터';

  @override
  String get settingsCreateShareSubtitle => '녹화, 게시 및 크리에이터 도구';

  @override
  String get settingsPrivacySafetySubtitle => '사용 데이터, 콘텐츠 관리 및 차단한 계정';

  @override
  String get settingsAppPreferencesSubtitle => '화면, 언어, 저장 공간 및 고급 옵션';

  @override
  String get settingsConnectionsSubtitle => '앱, 릴레이, 미디어 서버 및 권한';

  @override
  String get settingsHelpAboutSubtitle => '지원, 법률 정보 및 앱 세부 정보';

  @override
  String get settingsDiscordTitle => 'Discord 서버에 참여하기';

  @override
  String get settingsDiscordSubtitle => 'Divine 팀과 커뮤니티 사람들과 이야기해 보세요';

  @override
  String get settingsDiscordOpenError => 'Discord를 열 수 없어요';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '루프 $formatted회',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count명',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '구성원 $count명',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => '전체 보기';

  @override
  String get peopleListsLoadFailed => '이 목록을 불러오지 못했어요.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      '목록에 사람을 추가하면 최신 동영상이 누구나 볼 수 있는 피드 하나에 모여요.';

  @override
  String get peopleListsPublicNotice =>
      '이 목록은 공개됩니다. 누구나 이름, 설명, 목록에 있는 사람을 볼 수 있어요.';

  @override
  String get peopleListsPeopleLabel => '사람';

  @override
  String get peopleListsPeopleNone => '추가된 사람이 없어요';

  @override
  String get peopleListsSessionChanged =>
      '계정 또는 목록 접근 권한이 변경되었어요. 계속하려면 이 페이지를 다시 열어 주세요.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, 비공개, $count',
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
      other: '계속 게시하려면 크로스 포스팅 설정에서 다음 계정을 다시 연결해주세요: $platforms.',
      one: '계속 게시하려면 크로스 포스팅 설정에서 $platforms 계정을 다시 연결해주세요.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => '기계 번역';

  @override
  String get ideasNeedIdeas => '아이디어가 필요해요?';

  @override
  String get ideasHide => '아이디어 숨기기';

  @override
  String get ideasFromVideo => '내 동영상에서';

  @override
  String get ideasSurprise => '추천해 주세요';

  @override
  String get ideasPrepare => '기기 내 추천 준비';

  @override
  String get ideasUnavailable => '지금은 동영상 아이디어를 사용할 수 없어요. 추천해 주세요를 눌러 보세요.';

  @override
  String get ideasSourceVideo => '동영상을 바탕으로';

  @override
  String get ideasSourceTranscript => '음성 전사를 바탕으로';

  @override
  String get ideasSourcePremade => '작은 영감';

  @override
  String get ideasUseBoth => '둘 다 사용';

  @override
  String get ideasMore => '다른 아이디어';

  @override
  String get ideasGenerateTranscript => '대본 생성';

  @override
  String get ideasEditTranscript => '대본 편집';

  @override
  String get ideasTranscript => '아이디어용 대본';

  @override
  String get ideasTranscriptionNotice =>
      '대본 생성은 Divine 서비스를 사용하며, 필요하면 기기에서 처리해요. 문구 추천은 휴대폰 안에서 이루어져요. 게시물에 자막이 추가되지는 않아요.';

  @override
  String get ideasApplied => '아이디어를 추가했어요. 나만의 느낌을 더해 보세요.';

  @override
  String get ideasUndo => '실행 취소';

  @override
  String get ideasTitleOne => '작은 순간';

  @override
  String get ideasDescriptionOne => '이걸 나누고 싶었어요.';

  @override
  String get ideasTitleTwo => '자, 시작';

  @override
  String get ideasDescriptionTwo => '내 하루의 작은 조각.';

  @override
  String get ideasTitleThree => '반복해서 보기';

  @override
  String get ideasDescriptionThree => '간직하고 싶은 순간.';

  @override
  String get ideasTitleFour => '직접 만들었어요';

  @override
  String get ideasDescriptionFour => '내가 전하는 작은 무언가.';

  @override
  String get ideasTitleFive => '긴 설명 없이';

  @override
  String get ideasDescriptionFive => '그냥 나누고 싶었어요.';

  @override
  String get ideasTitleSix => '오늘의 한 조각';

  @override
  String get ideasDescriptionSix => '여기에 남겨 둘게요.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '채팅방, 읽지 않은 메시지 $displayCount개',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '새 메시지 $displayCount개',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '읽지 않은 메시지 $displayCount개',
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
      other: '$displayCount명',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '메시지 $displayCount개',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => '최근 24시간';

  @override
  String get messagesRoomLoading => '활동을 확인하고 있어요…';

  @override
  String get messagesRoomLoadFailed => '활동을 불러오지 못했어요.';

  @override
  String get messagesRoomEmpty => '최근 메시지가 없어요. 인사를 건네 보세요.';

  @override
  String get messagesDirect => '다이렉트';

  @override
  String get messagesRooms => '채팅방';

  @override
  String messagesRoomsWithUnread(String badge) {
    return '채팅방 ($badge)';
  }

  @override
  String get messagesPublicTestRooms => '공개 테스트 채팅방';

  @override
  String get messagesPublicTestDisclosure =>
      '이 테스트 채팅방은 공개되어 있어요. 접근할 수 있는 사람은 누구나 메시지를 읽을 수 있어요.';

  @override
  String get messagesNoRooms => '아직 채팅방이 없어요';

  @override
  String get messagesRoomConnectionError =>
      '이 채팅방에 연결할 수 없어요. 연결 상태를 확인하고 다시 시도해 보세요.';

  @override
  String get followedHashtagsTitle => '팔로우 중인 해시태그';

  @override
  String get manageHashtags => '해시태그 관리';

  @override
  String get followedHashtagsEmpty => '해시태그 페이지에서 팔로우하면 여기에 표시됩니다.';

  @override
  String get soundRequestAction => '이 사운드 요청하기';

  @override
  String get soundRequestTitle => '누군가 내 사운드를 사용하고 싶어 해요';

  @override
  String get soundRequestDescription => '누구나 리믹스할 수 있도록 이 동영상의 사운드 재사용을 허용하세요.';

  @override
  String get soundRequestEnable => '사운드 재사용 허용';

  @override
  String get soundRequestSent => '사운드 요청됨';

  @override
  String get soundReadyTitle => '요청한 사운드가 준비됐어요';

  @override
  String get soundReadyDescription => '다음 동영상에서 사용하거나 사운드 라이브러리에 저장하세요.';

  @override
  String get soundReadyUse => '이 사운드 사용';

  @override
  String get soundReadySave => '내 사운드에 저장';

  @override
  String get soundRequestSaved => '저장됨';

  @override
  String get inboxRequestsMarkAllReadShort => '모두 읽음으로 표시';

  @override
  String get inboxRequestsDismissed => '보류됨';

  @override
  String get inboxRequestsDismissedEmpty => '보류한 대화가 없어요';

  @override
  String get inboxRequestDismiss => '보류';

  @override
  String get inboxRequestRestore => '복원';

  @override
  String get inboxThreadMarkRead => '읽음으로 표시';

  @override
  String get inboxThreadMarkedRead => '읽음으로 표시했어요';

  @override
  String get videoEditorLayoutLabel => '레이아웃';

  @override
  String get videoEditorOpenLayoutSemanticLabel => '클립을 분할 화면으로 배치';

  @override
  String get videoEditorMakeSquareLabel => '정사각형';

  @override
  String get videoEditorMakeVerticalLabel => '세로';

  @override
  String get videoEditorMakeSquareSemanticLabel => '동영상을 정사각형으로 바꾸기';

  @override
  String get videoEditorMakeVerticalSemanticLabel => '동영상을 세로로 바꾸기';

  @override
  String get videoEditorMadeSquareAnnouncement => '이제 동영상이 정사각형이에요';

  @override
  String get videoEditorMadeVerticalAnnouncement => '이제 동영상이 세로예요';

  @override
  String get videoEditorLayoutTitle => '레이아웃';

  @override
  String get videoEditorLayoutCloseSemanticLabel => '레이아웃 닫기';

  @override
  String get videoEditorLayoutDoneSemanticLabel => '레이아웃 넣기';

  @override
  String get videoEditorLayoutPresetSideBySide => '좌우 배치';

  @override
  String get videoEditorLayoutPresetStacked => '상하 배치';

  @override
  String get videoEditorLayoutPresetThreeStacked => '3단';

  @override
  String get videoEditorLayoutPresetOneOverTwo => '위 1개, 아래 2개';

  @override
  String get videoEditorLayoutPresetGrid => '4분할';

  @override
  String get videoEditorLayoutPresetThreeColumns => '좌우 3개';

  @override
  String get videoEditorLayoutPresetTwoOverOne => '위 2개, 아래 1개';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => '왼쪽 1개, 오른쪽 2개';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => '왼쪽 2개, 오른쪽 1개';

  @override
  String get videoEditorLayoutPresetOneOverThree => '위 1개, 아래 3개';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft => '화면 속 화면, 왼쪽 위';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      '화면 속 화면, 오른쪽 위';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      '화면 속 화면, 왼쪽 아래';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      '화면 속 화면, 오른쪽 아래';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => '사선 좌우 배치';

  @override
  String get videoEditorLayoutPresetSlantedStacked => '사선 상하 배치';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => '사선 3단';

  @override
  String get videoEditorLayoutPresetFourColumns => '좌우 4개';

  @override
  String get videoEditorLayoutPresetFourStacked => '4단';

  @override
  String get videoEditorLayoutPresetThreeOverOne => '위 3개, 아래 1개';

  @override
  String get videoEditorLayoutPresetOneBesideThree => '왼쪽 1개, 오른쪽 3개';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => '왼쪽 3개, 오른쪽 1개';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => '원형 창, 왼쪽 위';

  @override
  String get videoEditorLayoutPresetCircleTopRight => '원형 창, 오른쪽 위';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft => '원형 창, 왼쪽 아래';

  @override
  String get videoEditorLayoutPresetCircleBottomRight => '원형 창, 오른쪽 아래';

  @override
  String get videoEditorLayoutPresetTwoCircles => '원형 창 2개';

  @override
  String get videoEditorLayoutPresetThreeCircles => '원형 창 3개';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return '칸 $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return '칸 $number, 비어 있음';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => '칸의 클립 교체';

  @override
  String get videoEditorLayoutRemoveClipLabel => '칸에서 클립 빼기';

  @override
  String get videoEditorLayoutGapLabel => '간격';

  @override
  String get videoEditorLayoutBorderColorLabel => '테두리 색';

  @override
  String get videoEditorLayoutApplying => '레이아웃을 배치하는 중…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return '$count단계 중 $step단계';
  }

  @override
  String get videoEditorLayoutFailed => '레이아웃을 넣지 못했어요. 다시 해 보세요.';

  @override
  String get videoEditorLayoutClipsDidNotFit => '일부 클립이 들어가지 않았어요. 모든 칸이 찼어요.';

  @override
  String userRowPosted(String time) {
    return '$time 게시';
  }

  @override
  String get inboxActionLeaveGroup => '그룹 나가기';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => '그룹 멤버';

  @override
  String get inboxRenameGroup => '그룹 이름 변경';

  @override
  String get inboxGroupNameLabel => '그룹 이름';

  @override
  String get inboxRenameGroupSave => '저장';

  @override
  String get inboxRenameGroupFailed => '그룹 이름을 바꾸지 못했어요. 다시 시도해 주세요.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return '그룹 이름을 ‘$name’(으)로 바꿨어요';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender님이 그룹 이름을 ‘$name’(으)로 바꿨어요';
  }

  @override
  String inboxGroupRenamed(String name) {
    return '그룹 이름이 ‘$name’(으)로 바뀌었어요';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => '그룹에서 나갈까요?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      '받은 편지함에서 사라지고, 새 메시지가 와도 다시 나타나지 않아요. 다시 들어가려면 그룹에 메시지를 보내세요. 다른 멤버에게는 알리지 않아요.';

  @override
  String get inboxLeaveGroupConfirmConfirm => '나가기';

  @override
  String get inboxLeftGroup => '그룹에서 나갔어요';

  @override
  String get listPrivateConversionTooLarge =>
      '이 목록은 너무 커서 비공개로 바꿀 수 없어요. 먼저 동영상을 몇 개 삭제해 주세요. 편집 내용은 여기에 그대로 있지만 아직 저장되지 않았어요.';

  @override
  String get listsDiscoveryLoadingLabel => '목록 불러오는 중';

  @override
  String get listsDiscoveryEmpty => '이번엔 목록이 하나도 안 나왔어요. 당겨서 새로고침하세요.';

  @override
  String get listSearchPeopleUnavailable => '지금은 사용자 목록을 이용할 수 없어요.';

  @override
  String get listSearchVideosUnavailable => '지금은 동영상 목록을 이용할 수 없어요.';

  @override
  String get authAccountCleanupFailed => '이전 계정의 데이터를 지울 수 없어요. 다시 시도해 주세요.';

  @override
  String get peopleListsAddPeopleSearchHint => '사람 검색';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '목록에서 $name 삭제';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      '목록을 업데이트하지 못했어요. 다시 시도해 주세요.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '목록에 $name 추가';
  }

  @override
  String get listMakePublicLabel => '공개로 설정';

  @override
  String get listMakePublicSubtitle => '다른 사람도 이 목록을 볼 수 있어요';

  @override
  String get listVideoNotAdded => '목록은 만들어졌지만 이 동영상은 추가되지 않았어요.';

  @override
  String get listPrivateCollaboratorsWarning => '이 목록을 비공개로 만들면 공동 작업자도 삭제돼요.';

  @override
  String get listVideoPendingSync => '목록과 동영상이 여기에 저장되었어요. 동영상이 동기화를 기다리고 있어요.';

  @override
  String get listRetrySync => '지금 동기화';

  @override
  String get listRelayBlocked => '릴레이가 이 변경을 거부했어요. 수정한 내용은 이 기기에 저장되어 있어요.';

  @override
  String get listConflictNotice =>
      '다른 곳에서 이 목록이 변경되었어요. 이 기기에서 수정한 내용은 여기에 그대로 저장되어 있어요.';

  @override
  String get listUseLatestVersion => '최신 동기화 목록 사용';

  @override
  String get listDiscardDraftConfirmation =>
      '이 기기에서 수정한 내용을 버리고 최신 동기화 목록으로 바꿔요.';

  @override
  String get listDiscardLocalEdits => '이 기기의 수정 내용 버리기';

  @override
  String get listPermissionsUnconfirmed => '이 변경 사항을 확인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get listRecoveryPending => '이 목록에 동기화를 기다리는 변경 사항이 있어요.';

  @override
  String get listPermissionsRecoveryPending =>
      '변경 사항이 승인되었습니다. 지금 동기화를 눌러 저장을 완료하세요. 그때까지 편집이 일시 중지됩니다.';

  @override
  String get listRecoveryReadOnly =>
      '동영상 목록에 저장된 일부 변경 사항을 복구해야 해요. 동영상 목록은 볼 수 있지만 편집은 잠시 중단돼요.';

  @override
  String get listAddToLists => '목록에 추가';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      '계정 삭제는 진행 중이지만 로그아웃을 완료하지 못했어요. 다시 시도해 주세요.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Divine 계정은 삭제됐지만 이 기기에서는 아직 로그인되어 있어요. 다시 시도해 주세요.';

  @override
  String get videoEditorLoopRepairSmoothed => '루프를 부드럽게 다듬었어요';

  @override
  String get videoEditorLoopRepairProgress => '루프를 정렬하는 중…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return '루프를 다듬었어요. $seconds초를 잘라냈어요.';
  }

  @override
  String get notificationFromDivine => 'Divine의 소식';

  @override
  String get announcementUnavailable => '이 공지는 더 이상 볼 수 없습니다.';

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
  String get creatorHighlightLabel => '오늘의 하이라이트';

  @override
  String creatorHighlightCreatedToday(int count) {
    return '오늘 만든 동영상: $count개.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return '이번 주에 창작한 날: $count일. 계속 만들어 봐요.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '이번 주에 올린 동영상의 지금까지 누적 조회수: $countString회.';
  }

  @override
  String get creatorHighlightTopVideo => '이번 주에 올린 동영상 중 가장 많이 시청된 영상';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '지금까지 조회수: $countString회. 계속 늘어나는 중이에요.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '이번 주에 올린 동영상의 지금까지 누적 좋아요: $countString개.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '이번 주에 올린 동영상의 지금까지 누적 댓글: $countString개.';
  }

  @override
  String get creatorHighlightAnalytics => '내 통계 보기';

  @override
  String get creatorHighlightInvite => '친구 초대하기';

  @override
  String get inviteFriendsTitle => '친구 초대하기';

  @override
  String get inviteFriendsMessageLabel => '내 메시지';

  @override
  String get inviteFriendsDefaultMessage => 'Vine 기억나요? 다시 돌아왔는데 이제 AI는 금지래요!';

  @override
  String inviteFriendsLinkNote(String url) {
    return '링크는 끝에 추가돼요: $url';
  }

  @override
  String get inviteFriendsShare => '공유';

  @override
  String get inviteFriendsShareFailed => '공유를 열 수 없어요. 다시 시도해 주세요.';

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
      '같이 영상 만들어요! Divine을 열고 제 방에 들어와서 내 파트를 찍어 주세요.';

  @override
  String get collabRoomJoinDmBody => '저도 할래요! 제 파트 찍는 게 기대돼요.';

  @override
  String get collabRoomDeclineDmBody => '이번엔 못 해요. 재밌게 해요!';

  @override
  String get collabRoomLeaveDmBody => '우리 영상 방에서 나왔어요.';

  @override
  String get collabRoomStartedDmBody => '촬영 시작이에요! Divine을 열고 파트를 찍어 주세요.';

  @override
  String get collabRoomPostedDmBody => '우리 영상이 올라갔어요! 함께해 줘서 고마워요.';

  @override
  String get collabRoomCancelledDmBody => '우리 영상 방을 취소했어요.';

  @override
  String get collabRoomUpdatedDmBody => '우리 영상 방에 변화가 있어요. Divine을 열고 확인해 보세요.';

  @override
  String get collabRoomCameraMode => '함께';

  @override
  String get collabRoomTitle => '함께 만들기';

  @override
  String get collabRoomMissing => '이 방은 더 이상 없어요.';

  @override
  String get collabRoomYou => '나';

  @override
  String get collabRoomHost => '호스트';

  @override
  String get collabRoomStatusInvited => '초대됨';

  @override
  String get collabRoomStatusJoined => '참여 중';

  @override
  String get collabRoomStatusPartIn => '파트 완료';

  @override
  String get collabRoomStatusDeclined => '참여 못 함';

  @override
  String get collabRoomStatusLeft => '나감';

  @override
  String get collabRoomStatusRemoved => '이번엔 빠짐';

  @override
  String get collabRoomPickLayout => '레이아웃 고르기';

  @override
  String get collabRoomStartButton => '촬영 시작';

  @override
  String get collabRoomStartHint =>
      '누군가 들어오면 시작할 수 있어요. 그때까지 들어오지 않은 사람은 이번엔 빠져요.';

  @override
  String get collabRoomWaitingForHost => '호스트가 촬영을 시작하길 기다리고 있어요.';

  @override
  String get collabRoomJoinButton => '참여하기';

  @override
  String get collabRoomLeaveButton => '방 나가기';

  @override
  String get collabRoomFilmPartButton => '내 파트 찍기';

  @override
  String get collabRoomRefilmPartButton => '다시 찍기';

  @override
  String get collabRoomFilmHint => '모두 자기 파트를 찍어요. 파트는 내 칸 모양에 맞게 잘려요.';

  @override
  String get collabRoomComposeButton => '합치기';

  @override
  String get collabRoomComposeWaiting => '모두의 파트를 기다리고 있어요.';

  @override
  String get collabRoomSoundHint => '파트를 탭하면 그 소리를 쓸 수 있어요.';

  @override
  String get collabRoomSoundSemanticLabel => '이 파트의 소리 쓰기';

  @override
  String get collabRoomRemoveMember => '빼기';

  @override
  String get collabRoomCancelButton => '취소하기';

  @override
  String get collabRoomCancelConfirmTitle => '이 영상을 취소할까요?';

  @override
  String get collabRoomCancelConfirmBody => '모두에게 방이 닫혀요.';

  @override
  String get collabRoomPickNewLayout => '누군가 빠졌어요. 남은 사람에게 맞는 레이아웃을 골라 주세요.';

  @override
  String get collabRoomPickLayoutForAll => '누군가 들어왔어요. 모두에게 맞는 레이아웃을 골라 주세요.';

  @override
  String get collabRoomComposing => '합치는 중…';

  @override
  String get collabRoomComposeFailed => '영상을 합치지 못했어요. 다시 해 보세요.';

  @override
  String get collabRoomPosted => '영상이 올라갔어요. 모두 수고했어요!';

  @override
  String get collabRoomCancelled => '이 방은 취소됐어요.';

  @override
  String get collabRoomActionFailed => '보내지 못했어요. 연결을 확인하고 다시 해 보세요.';

  @override
  String get collabRoomRemovedYou => '이번엔 참여하지 않아요.';

  @override
  String get collabRoomDeclinedYou => '이번 초대는 거절했어요.';

  @override
  String get collabRoomPartSent => '파트를 보냈어요. 호스트가 모두 합쳐요.';

  @override
  String get collabRoomPartTitle => '내 파트';

  @override
  String get collabRoomPartRendering => '파트를 준비하는 중…';

  @override
  String get collabRoomPartRenderFailed => '파트를 준비하지 못했어요.';

  @override
  String get collabRoomPartSendButton => '내 파트 보내기';

  @override
  String collabRoomPartUploading(String progress) {
    return '파트를 업로드하는 중… $progress';
  }

  @override
  String get collabRoomPartUploaded => '업로드했어요. 보낼 준비가 됐어요.';

  @override
  String get collabRoomInviteAgain => '다시 초대';

  @override
  String get collabRoomLeaveConfirmTitle => '이 방에서 나갈까요?';

  @override
  String get collabRoomLeaveConfirmBody => '호스트만 다시 초대할 수 있어요.';

  @override
  String get collabRoomPartSendFailed => '파트를 보내지 못했어요. 다시 해 보세요.';

  @override
  String get collabRoomLobbyTitle => '같이 영상 만들기';

  @override
  String get collabRoomLobbyBody =>
      '친구를 최대 3명까지 초대하세요. 모두 자기 파트를 찍고, 하나의 분할 화면 영상으로 합쳐져요.';

  @override
  String get collabRoomLobbyBodyShort => '친구 최대 3명. 분할 화면 영상 하나로 완성돼요.';

  @override
  String get collabRoomLobbyInvite => '친구 초대하기';

  @override
  String get collabRoomInvitePickerTitle => '누가 함께해요?';

  @override
  String get collabRoomTileHosting => '내가 만든 방';

  @override
  String get collabRoomTileGuest => '친구의 방';

  @override
  String collabRoomTileOwner(String name) {
    return '$name님의 방';
  }

  @override
  String get collabRoomTileInvited => '초대를 받았어요';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return '파트 촬영 중 · $done / $total';
  }

  @override
  String get collabRoomPhaseLobby => '참여자를 기다리는 중';

  @override
  String get collabRoomPhaseReady => '촬영 시작 준비 완료';

  @override
  String get collabRoomPhaseWaitingForHost => '호스트가 촬영을 시작하길 기다리고 있어요';

  @override
  String get collabRoomCreateFailed => '초대를 보내지 못했어요. 다시 해 보세요.';

  @override
  String get collabRoomInviteCardTitle => '같이 영상 만들어요';

  @override
  String get collabRoomInviteCardBody => '방에 들어오면 모두 자기 파트를 찍어요.';

  @override
  String get collabRoomOpenButton => '방 열기';

  @override
  String get collabRoomCallMute => '음소거';

  @override
  String get collabRoomCallUnmute => '음소거 해제';

  @override
  String get collabRoomCallCameraOn => '카메라 켜기';

  @override
  String get collabRoomCallCameraOff => '카메라 끄기';

  @override
  String get collabRoomCallConnecting => '통화 연결 중…';

  @override
  String get collabRoomCallFailed =>
      '통화를 시작하지 못했어요. Divine이 마이크를 쓸 수 있는지 확인해 주세요.';

  @override
  String get collabRoomCallUnreachable =>
      '다른 사람들과 연결하지 못했어요. 연결을 확인하고 다시 해 보세요.';

  @override
  String get collabRoomCallJoin => '통화 참여';

  @override
  String get collabRoomCallCameraFailed => '카메라를 켜지 못했어요.';

  @override
  String get collabRoomCallMuted => '음소거됨';

  @override
  String get collabRoomSwapSeatHint => '레이아웃에서 두 자리를 탭하면 서로 바뀌어요.';

  @override
  String get collabRoomSwapSeatSemanticLabel => '이 자리 바꾸기';

  @override
  String get collabRoomArrangementSideBySide => '좌우 배치';

  @override
  String get collabRoomArrangementSeries => '차례대로';

  @override
  String get collabRoomPartLengthLabel => '파트 길이';

  @override
  String get collabRoomSwapOrderHint => '두 파트를 탭하면 순서가 바뀌어요.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return '모두 자기 파트를 최대 $seconds초까지 찍어요. 파트는 차례대로 재생돼요.';
  }

  @override
  String get collabRoomSeriesReadyHint => '모든 파트가 모였어요. 합쳐 보세요!';

  @override
  String get badgeDiscoveryTitle => '배지로 사람들과 연결돼요';

  @override
  String get badgeDiscoveryBody =>
      '누구나 배지를 만들고 수여할 수 있어요. 프로필에 표시할 배지는 직접 선택해요. 배지를 둘러보며 커뮤니티를 알아보고 사람들을 팔로우해 보세요.';

  @override
  String get badgeDiscoveryMyBadges => '내 배지';

  @override
  String get badgeDiscoveryEmpty => '아직 커뮤니티를 찾지 못했어요. 아래로 당겨 다시 시도해 보세요.';

  @override
  String get badgeCommunityFollowHint =>
      '커뮤니티 동영상을 팔로잉 피드에 추가해요. 사람들은 개별적으로 팔로우해요.';

  @override
  String get badgeOfficialLabel => '공식';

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
    return '$website에서 자세히 알아보기';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return '$badgeName의 동영상';
  }

  @override
  String get menuBarEdit => '편집';

  @override
  String get menuBarUndo => '실행 취소';

  @override
  String get menuBarRedo => '실행 복귀';

  @override
  String get menuBarCut => '오려두기';

  @override
  String get menuBarCopy => '복사하기';

  @override
  String get menuBarPaste => '붙여넣기';

  @override
  String get menuBarSelectAll => '전체 선택';

  @override
  String get menuBarView => '보기';

  @override
  String get menuBarVideo => '동영상';

  @override
  String get menuBarPreviousVideo => '이전 동영상';

  @override
  String get menuBarNextVideo => '다음 동영상';

  @override
  String get menuBarPlayPause => '재생/일시 정지';

  @override
  String get menuBarMute => '음소거';

  @override
  String get menuBarUnmute => '음소거 해제';

  @override
  String get menuBarWindow => '윈도우';

  @override
  String get menuBarHelp => '도움말';

  @override
  String get emailConfirmationTitle => '이메일 인증하기';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return '$email 주소로 링크를 보냈어요. 링크를 탭하면 메시지가 열리고, 언제든 계정에 다시 들어올 수 있어요.';
  }

  @override
  String get emailConfirmationResendButton => '이메일 다시 보내기';

  @override
  String emailConfirmationNotice(String email) {
    return '가입 완료! $email 주소로 온 메일에서 계정을 인증해주세요.';
  }

  @override
  String get emailConfirmationResendSent => '확인을 요청했어요. 받은편지함을 확인해 주세요.';

  @override
  String get emailConfirmationResendFailed => '보내지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get emailConfirmationMessagesTitle => '메시지를 보내려면 이메일을 인증해주세요';

  @override
  String emailConfirmationMessagesBody(String email) {
    return '$email 주소로 보낸 링크를 탭해주세요. 그러면 메시지를 마음껏 쓸 수 있어요.';
  }

  @override
  String get emailConfirmationCheckInbox => '받은편지함에서 확인 링크를 찾아보세요.';

  @override
  String get emailConfirmationDone => '이메일 인증 완료. 이제 메시지를 쓸 수 있어요.';

  @override
  String get emailConfirmationLinkConfirmed => '이메일 인증 완료.';

  @override
  String get emailConfirmationAddEmailTitle => '이메일 추가하기';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      '지금은 계정에 이메일이 없어요. 언제든 계정에 다시 들어올 수 있도록 이메일을 추가해주세요.';

  @override
  String get emailConfirmationAddEmailButton => '이메일 추가';

  @override
  String get emailConfirmationSendBlocked => '메시지를 보내려면 이메일을 인증해주세요.';

  @override
  String get emailConfirmationCapReached =>
      '새 계정의 시간당 한도에 도달했어요. 이메일을 인증하면 한도가 풀려요.';

  @override
  String get findPeopleTitle => '사람 찾기';

  @override
  String get findPeopleDescription => '활동 중인 크리에이터와 복원된 Vine 아카이브를 팔로우하세요.';

  @override
  String get findPeopleSuggested => '추천 사용자';

  @override
  String get findPeopleArchive => '복원된 Vine 아카이브';

  @override
  String get findPeopleEmpty => '지금은 더 이상 추천이 없어요. 사람을 검색해 보세요.';

  @override
  String get findPeopleDismiss => '추천 숨기기';

  @override
  String get findPeopleLoadMore => '더 불러오기';

  @override
  String get findPeopleContinueWatching => '계속 시청하기';

  @override
  String get settingsSearchHint => '설정 검색';

  @override
  String get settingsSearchNoResults => '설정을 찾을 수 없어요. 다른 단어로 검색해 보세요.';

  @override
  String get settingsSearchTextSizeKeywords =>
      '글꼴 크기 글자 크기 폰트 확대 축소 큰 글씨 작은 글씨 줌 접근성';

  @override
  String get settingsSearchAppearanceKeywords => '테마 다크 모드 라이트 모드 색상';

  @override
  String get libraryBackupTitle => '라이브러리 백업';

  @override
  String get settingsStorageBackupDescription =>
      '클립과 임시 저장 항목을 다른 기기로 옮길 수 있어요. 콘텐츠 자격 증명도 함께 옮겨져요.';

  @override
  String get settingsStorageBackupButton => '백업 또는 복원';

  @override
  String get libraryBackupIntro =>
      '클립과 임시 저장 항목을 하나의 파일로 저장한 뒤 다른 기기에서 복원하세요. 콘텐츠 자격 증명은 클립에 그대로 남아요.';

  @override
  String get libraryBackupEncryptionNote => '파일은 암호화돼요. 내 계정만 열 수 있어요.';

  @override
  String get libraryBackupBackUpButton => '라이브러리 백업';

  @override
  String get libraryBackupRestoreButton => '백업에서 복원';

  @override
  String get libraryBackupPreparing => '라이브러리를 준비하는 중…';

  @override
  String get libraryBackupWriting => '백업을 저장하는 중…';

  @override
  String get libraryBackupReading => '백업을 여는 중…';

  @override
  String get libraryBackupRestoring => '라이브러리를 복원하는 중…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get libraryBackupKeepOpen => '끝날 때까지 Divine을 열어 두세요.';

  @override
  String get libraryBackupSavedTitle => '백업을 저장했어요';

  @override
  String get libraryBackupRestoredTitle => '라이브러리를 복원했어요';

  @override
  String get libraryBackupSizeLabel => '크기';

  @override
  String get libraryBackupLeftOutTitle => '일부 클립은 백업에서 빠져요';

  @override
  String get libraryBackupLeftOutIntro =>
      '백업에는 콘텐츠 자격 증명이 있는 클립과, 모든 클립에 자격 증명이 있는 임시 저장만 들어가요. 그래야 복원한 것도 Divine으로 촬영했다는 게 계속 증명돼요. 다음 항목은 넣을 수 없어요:';

  @override
  String get libraryBackupLeftOutLabel => '제외된 클립';

  @override
  String get libraryBackupBackUpRestButton => '나머지 백업';

  @override
  String get libraryBackupNothingLeft => '아직 백업에 넣을 수 있는 항목이 없어요.';

  @override
  String get libraryBackupLeftOutMissingFootage => '영상 파일이 더 이상 이 기기에 없어요.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      '지금은 콘텐츠 자격 증명을 추가할 수 없었어요. 오프라인 상태일 수 있어요. 나중에 다시 백업하면 포함할 수 있어요.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      '이 버전의 Divine은 콘텐츠 자격 증명을 추가할 수 없어요.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      '스톱모션 클립은 사진으로 만들어져서 콘텐츠 자격 증명을 담을 수 없어요.';

  @override
  String get libraryBackupLeftOutNoProof =>
      '콘텐츠 자격 증명이 없고, Divine이 나중에 추가할 수도 없어요.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      '콘텐츠 자격 증명으로 Divine에서 촬영했다는 걸 확인할 수 없어요.';

  @override
  String get libraryBackupLeftOutDraftsLabel => '제외된 임시 저장';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      '클립 중 하나가 더 이상 이 기기에 없어요.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      '지금은 클립 중 하나에 콘텐츠 자격 증명을 추가할 수 없었어요. 오프라인 상태일 수 있어요. 나중에 다시 백업하면 포함할 수 있어요.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      '클립 중 하나에 콘텐츠 자격 증명이 없고, Divine이 나중에 추가할 수도 없어요.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      '클립 중 하나의 콘텐츠 자격 증명으로 Divine에서 촬영했다는 걸 확인할 수 없어요.';

  @override
  String get libraryBackupAlreadyHereLabel => '이미 이 기기에 있음';

  @override
  String get libraryBackupUnreadableLabel => '건너뜀(읽을 수 없음)';

  @override
  String get libraryBackupUnprovenLabel => '건너뜀(유효한 콘텐츠 자격 증명 없음)';

  @override
  String get libraryBackupDoneButton => '완료';

  @override
  String get libraryBackupUnavailable => '계정이 아직 준비되지 않았어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get libraryBackupNothingToBackUp => '아직 백업할 항목이 없어요.';

  @override
  String get libraryBackupSignerFailed =>
      '계정 키에 접근할 수 없어요. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get libraryBackupCheckUnavailable =>
      '콘텐츠 자격 증명을 확인할 수 없어요. 인터넷에 연결하고 다시 시도해 주세요.';

  @override
  String get libraryBackupWrongAccount =>
      '이 백업은 다른 계정의 것이에요. 복원하려면 그 계정으로 로그인하세요.';

  @override
  String get libraryBackupNotABackup => '이 파일은 Divine 백업이 아니에요.';

  @override
  String get libraryBackupNewerVersion =>
      '이 백업은 더 새로운 버전의 Divine에서 만들어졌어요. 앱을 업데이트하고 다시 시도해 주세요.';

  @override
  String get libraryBackupDamaged => '이 백업은 손상됐어요. 아무것도 복원되지 않았어요.';

  @override
  String get libraryBackupStorageFailed =>
      '파일을 읽거나 쓸 수 없어요. 저장 공간이 충분한지 확인하고 다시 시도해 주세요.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFW 콘텐츠 설정은 divine.video에서 관리됩니다.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      '이 영상은 연령 제한이 적용되어 있습니다. 성인 콘텐츠 설정은 divine.video에서 관리하세요.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine은 불쾌감을 주는 콘텐츠나 악의적인 사용자를 일절 용납하지 않습니다.';

  @override
  String get cameraTipsOpenLabel => '6초 팁';

  @override
  String get cameraTipsSheetTitle => '6초 팁';

  @override
  String get cameraTipsAttribution => '@howtodivine 튜토리얼';

  @override
  String get cameraTipsRecommendedSection => '이 도구에 맞는 팁';

  @override
  String get cameraTipsMoreSection => '더 많은 6초 팁';

  @override
  String get cameraTipsAllSection => '6초 튜토리얼 보기';

  @override
  String get cameraTipsLoadErrorTitle => '동영상 튜토리얼을 불러올 수 없어요';

  @override
  String get cameraTipsLoadErrorRetry => '다시 시도';

  @override
  String get cameraTipsEmptyMessage => '@howtodivine의 새 6초 튜토리얼이 곧 올라올 예정이에요.';

  @override
  String get cameraTipsPlayVideoLabel => '튜토리얼 재생';

  @override
  String get cameraTipsPauseVideoLabel => '튜토리얼 일시정지';

  @override
  String get cameraTipsClosePlayerLabel => '튜토리얼 플레이어 닫기';

  @override
  String get cameraTipsFullscreenLabel => '튜토리얼 전체 화면으로 보기';

  @override
  String get cameraTipsExitFullscreenLabel => '전체 화면 종료';

  @override
  String get cameraTipsLoadingLabel => '튜토리얼 불러오는 중';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return '음악: $author의 $work';
  }

  @override
  String get cameraTipsCreditCreatorLabel => '제작자';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$source의 $author';
  }

  @override
  String get cameraTipsCreditLicenseLabel => '라이선스';

  @override
  String get cameraTipsCreditEdited => '이 튜토리얼에 맞게 편집함';

  @override
  String get cameraTipsVideoUnavailable => '지금은 미리보기를 재생할 수 없어요';

  @override
  String get cameraTipsQuickTipCapture =>
      '셔터를 탭하거나 길게 눌러 최대 6초 클립을 찍고 편집기에서 다듬어 보세요.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      '셔터를 탭해 한 프레임씩 찍으며 반복 애니메이션을 만들어 보세요.';

  @override
  String get cameraTipsQuickTipTogether => '친구를 초대해 분할 화면 6초 루프를 함께 촬영해 보세요.';

  @override
  String get cameraTipsQuickTipClassic =>
      '정사각형 미리보기 아무 곳이나 길게 눌러 즉시 6초 루프를 촬영하세요.';

  @override
  String get cameraTipsQuickTipUpload =>
      '모든 Divine 영상은 사람이 직접 만든 피드를 지키기 위해 앱 안에서 촬영돼요.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      '클립 자르기, 사운드 추가, 그리기, 스티커 넣기를 둘러보는 동안 초안은 안전하게 유지돼요.';

  @override
  String get cameraTipsQuickTipEditorText =>
      '텍스트 오버레이를 꾸미고 화면 원하는 위치로 드래그해 보세요.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      '영상 위에 직접 그리거나 장면을 강조하고, 가리고 싶은 부분을 덮어 보세요.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      '멘션, 프롬프트, 답장 스티커를 넣어 다른 사람들이 루프에 참여하게 하세요.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      '음악, 커스텀 사운드, 보이스오버를 겹쳐 클립에 맞게 타이밍을 조절하세요.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      '클립을 분할 화면 레이아웃으로 배치하거나 떠 있는 오버레이로 분리해 보세요.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      '시각 효과, 필터, 색상 보정을 조합해 나만의 루프 스타일을 만들어 보세요.';

  @override
  String get videoRecorderShutterHintCapture => '탭하거나 길게 눌러 촬영';

  @override
  String get videoRecorderShutterHintStopMotion => '탭하여 프레임 촬영';

  @override
  String get videoRecorderShutterHintClassic => '아무 곳이나 길게 눌러 촬영';

  @override
  String get walletTitle => '지갑';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash 및 Zap';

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
  String get walletDisabledMessage => '이 계정에서는 지갑을 사용할 수 없습니다.';

  @override
  String get walletApprovalNeededTitle => '지갑 설정 승인';

  @override
  String get walletApprovalNeededBody => 'Cashu 지갑을 설정하려면 서명자의 권한 승인이 필요합니다.';

  @override
  String get walletApprovalNeededAction => '다시 시도';

  @override
  String get walletPendingRecoveryNotice =>
      '이전 결제를 백그라운드에서 확인 중입니다. 잔액이 부족해 보이면 새로고침하세요.';

  @override
  String get walletRefreshTooltip => '지갑 새로고침';

  @override
  String get walletDepositAction => '입금';

  @override
  String get walletWithdrawAction => '출금';

  @override
  String get walletReceiveTokenAction => '토큰 받기';

  @override
  String get walletSendTokenAction => '토큰 보내기';

  @override
  String get walletDepositTitle => 'Lightning으로 입금';

  @override
  String get walletAmountSatsLabel => '금액 (sats)';

  @override
  String get walletCreateInvoiceAction => '인보이스 생성';

  @override
  String get walletInvoiceReadyTitle => 'Lightning 인보이스';

  @override
  String get walletCopyInvoiceAction => '인보이스 복사';

  @override
  String get walletInvoiceCopied => '인보이스가 클립보드에 복사되었습니다';

  @override
  String get walletCheckPaymentAction => '결제 확인';

  @override
  String get walletDismissAction => '닫기';

  @override
  String get walletWithdrawTitle => 'Lightning 인보이스 결제';

  @override
  String get walletInvoiceInputLabel => 'BOLT11 인보이스';

  @override
  String get walletPayInvoiceAction => '인보이스 결제';

  @override
  String get walletReceiveTokenTitle => 'Cashu 토큰 사용';

  @override
  String get walletTokenInputLabel => 'Cashu 토큰 (cashuB...)';

  @override
  String get walletRedeemAction => '받기';

  @override
  String get walletSendTokenTitle => 'Cashu 토큰 생성';

  @override
  String get walletExportTokenAction => '토큰 생성';

  @override
  String get walletExportedTokenTitle => 'Cashu 토큰 준비됨';

  @override
  String get walletCopyTokenAction => '토큰 복사';

  @override
  String get walletTokenCopied => '토큰이 클립보드에 복사되었습니다';

  @override
  String get walletLightningAddressCopied => 'Lightning 주소가 복사되었습니다';

  @override
  String get walletMintsSectionTitle => '민트';

  @override
  String get walletNoMintsConfigured => '설정된 민트가 아직 없습니다.';

  @override
  String get walletAddMintAction => '민트 추가';

  @override
  String get walletAddMintTitle => 'Cashu 민트 추가';

  @override
  String get walletMintUrlLabel => '민트 URL';

  @override
  String get walletHistorySectionTitle => '최근 활동';

  @override
  String get walletHistoryEmpty => '지갑 활동이 아직 없습니다.';

  @override
  String get walletHistoryReceived => '받음';

  @override
  String get walletHistorySent => '보냄';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '지갑에 $count sats가 추가되었습니다',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      '인보이스가 아직 결제되지 않았습니다. 결제 후 다시 확인하세요.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats를 받았습니다',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats 토큰을 생성했습니다',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats를 결제했습니다',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => '결제 확인을 기다리는 중입니다.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      '결제 상태를 확인할 수 없습니다 — 자금이 아직 전송 중일 수 있습니다. 다시 시도하기 전에 지갑을 새로고침하세요.';

  @override
  String get walletFeedbackMintAdded => '민트가 추가되었습니다';

  @override
  String get walletPaymentInsufficientBalance => '금액과 수수료를 내기에 sats가 부족해요.';

  @override
  String get zapRecipientWalletUnavailable => '이 상대는 Zap을 받을 수 없어요.';

  @override
  String get walletGenericError => '지갑 작업에 실패했습니다';

  @override
  String get walletNotReadyError => '지갑이 아직 준비되지 않았습니다. 설정에서 지갑을 열어 설정을 완료하세요.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '$recipient님에게 Zap';
  }

  @override
  String get zapSheetTitleFallback => 'Zap 보내기';

  @override
  String get zapCustomAmountLabel => '직접 입력 (sats)';

  @override
  String get zapCommentLabel => '메모(공개될 수 있어요)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats Zap 보내기',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      '잔액이 부족합니다. 계속하려면 Lightning으로 sats를 입금하세요.';

  @override
  String get zapAddSatsAction => 'Lightning으로 sats 추가';

  @override
  String get zapSendingLabel => 'Zap 전송 중...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats를 Zap했습니다',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap 확인 대기 중';

  @override
  String get zapUncertainTitle => 'Zap 상태 불확실';

  @override
  String get zapUncertainBody =>
      '이 결제가 아직 진행 중일 수 있습니다. 무작정 다시 시도하지 말고 먼저 지갑을 새로고침하여 확인하세요.';

  @override
  String get zapFailedTitle => 'Zap 실패';

  @override
  String get zapDoneAction => '완료';

  @override
  String get zapRetryAction => '다시 시도';

  @override
  String get zapCancelAction => '취소';

  @override
  String get walletPaymentSendingDisabled => '이 계정에서는 Zap 보내기가 비활성화되어 있습니다.';

  @override
  String get walletPaymentInvalidInput => '인보이스 또는 토큰을 확인하고 다시 시도하세요.';

  @override
  String get walletDeleteAccountBlockedTitle => '먼저 지갑 잔액을 옮기세요';

  @override
  String get walletDeleteAccountBlockedBalance =>
      '지갑에 아직 ecash 사토시가 남아 있습니다. 이 계정을 삭제하기 전에 잔액을 출금하거나 내보내세요 — 삭제된 서명 키는 복구할 수 없습니다.';

  @override
  String get walletDeleteAccountBlockedPending =>
      '지갑 결제가 백그라운드에서 아직 정산 중입니다. 계정을 삭제하기 전에 지갑을 열어 완료될 때까지 새로고침하세요.';

  @override
  String get walletDeleteAccountBlockedExport =>
      '아직 수령되지 않은 내보낸 Cashu 토큰이 있습니다. 계정을 삭제하기 전에 상태를 확인하거나 되찾으세요.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      '이 기기에 로컬 지갑 파일이 있지만 암호화 키를 읽을 수 없습니다. 계정을 삭제하기 전에 지갑을 확인하세요.';

  @override
  String get walletOpenWalletAction => '지갑 열기';

  @override
  String get walletCustodyDisclosure =>
      'ecash 잔액은 Divine이 아니라 사용 중인 Cashu 민트가 보관합니다. 민트가 종료되거나 토큰 교환을 중단하면 Divine은 자금을 복구할 수 없습니다.';

  @override
  String get walletWithdrawOnlyNotice =>
      '이 계정에서는 Zap 보내기와 새 입금이 비활성화되어 있습니다. 남은 잔액의 출금 및 내보내기는 계속할 수 있습니다.';

  @override
  String get walletTakeBackTokenAction => '되찾기';

  @override
  String get walletReviewPaymentAction => '결제 검토';

  @override
  String get walletReviewTokenAction => '토큰 검토';

  @override
  String get walletPreviewAmountLabel => '금액';

  @override
  String get walletWithdrawFeeReserveLabel => '최대 수수료 예비금';

  @override
  String get walletPreviewMintLabel => '민트';

  @override
  String get walletEditInputAction => '수정';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return '이 토큰은 익숙하지 않은 민트($mintHost)에서 발행되었습니다. 신뢰하는 민트의 토큰만 수령하세요.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      '아직 만료되지 않은 활성 Lightning 입금 인보이스가 있습니다. 이 계정을 삭제하기 전에 지갑을 열어 결제를 확인하세요.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '지갑에 아직 $count sats가 남아 있습니다. 이 계정을 삭제하기 전에 잔액을 출금하거나 내보내세요 — 삭제된 서명 키는 복구할 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => '그래도 삭제';

  @override
  String get walletDeleteAccountForfeitTitle => '지갑 자금을 영구적으로 포기할까요?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      '이 계정을 삭제하면 서명 키가 영구적으로 삭제됩니다. 남은 ecash 잔액이나 대기 중인 결제는 영구적으로 손실되며 Divine에서 복구할 수 없습니다.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '이 계정을 삭제하면 서명 키가 영구적으로 삭제됩니다. 남은 $count sats는 영구적으로 손실되며 Divine에서 복구할 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => '자금 포기 후 삭제';

  @override
  String get yearInReviewTitle => '루프로 돌아보는 2026년';

  @override
  String get yearInReviewUnavailable => '연말 결산을 볼 수 없어요.';

  @override
  String yearInReviewThrough(String date) {
    return '$date까지';
  }

  @override
  String get yearInReviewIncludeStats => '내 통계 보기';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '좋아요를 가장 많이 받은 내 영상 $countString개';
  }

  @override
  String get yearInReviewTagline => '다음 루프에서 만나요.';

  @override
  String get yearInReviewPreview => '내 결산 만들기';

  @override
  String get yearInReviewSharePost => '게시물 공유';

  @override
  String get yearInReviewPublicPost => '누구나 이 게시물을 보고 공유할 수 있어요.';

  @override
  String get yearInReviewPost => 'Divine에 게시';

  @override
  String get yearInReviewCommunity => '루프로 돌아보는 Divine의 한 해';

  @override
  String get yearInReviewPosts => '내가 올린 영상';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return '$date부터 시청한 사람';
  }

  @override
  String get yearInReviewClipsUnavailable => '일부 동영상을 사용할 수 없어 결산에서 제외했어요.';

  @override
  String get watchHistoryTitle => '시청 기록';

  @override
  String get watchHistorySettingsSubtitle => '이 기기에서 본 영상';

  @override
  String get watchHistoryEmptyTitle => '아직 본 영상이 없어요';

  @override
  String get watchHistoryEmptyMessage => '본 영상이 여기에 표시돼서 다시 찾을 수 있어요.';

  @override
  String get watchHistoryClearLabel => '시청 기록 지우기';

  @override
  String get watchHistoryClearConfirmTitle => '시청 기록을 지울까요?';

  @override
  String get watchHistoryClearConfirmMessage =>
      '이 기기에서 삭제되며 되돌릴 수 없어요. 이미 본 영상이 피드에 다시 나타날 수 있어요.';

  @override
  String get watchHistoryClearConfirmButton => '지우기';

  @override
  String get watchHistoryClearFailed => '시청 기록을 지울 수 없어요. 다시 시도해 주세요.';

  @override
  String get desktopRailActivity => '활동';

  @override
  String get desktopRailLibrary => '라이브러리';

  @override
  String get desktopRailCreate => '만들기';

  @override
  String get desktopToggleAutoAdvance => '자동 넘기기';

  @override
  String get desktopToggleReactions => '반응';

  @override
  String get desktopAboutMadeWith => '함께 만든 사람';

  @override
  String get desktopProvenanceVerified => '확인됨';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Divine 카메라로 촬영하고 기기에서 서명했어요.';

  @override
  String get desktopProvenanceHowWeVerify => '확인 방법';

  @override
  String get desktopMenuComment => '댓글 달기';

  @override
  String get desktopCopyLink => '링크 복사';

  @override
  String get desktopShareTitle => '루프 공유';

  @override
  String get desktopShareSendTo => '보낼 사람';

  @override
  String get desktopShareSaveToLibrary => '라이브러리에 저장';

  @override
  String get desktopShareEscToClose => 'Esc로 닫기';

  @override
  String get desktopCreatorLatestLoops => '최신 루프';

  @override
  String get desktopCreatorOpenProfile => '프로필 열기';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$name님이 팔로우해요';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$first님과 $second님이 팔로우해요';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$first님, $second님 외 $count명이 팔로우해요';
  }

  @override
  String get profileConfirmedBadgeTitle => '확인된 프로필';

  @override
  String get profileConfirmedBadgeSemanticHint => '이 프로필이 어떻게 확인되었는지 봐요';

  @override
  String get profileConfirmedSheetSubtitle => '이 프로필은 아래 계정의 소유 권한을 확인했어요.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation은 연결된 계정의 제어 권한을 확인하는 것이며 법적 신원을 확인하지 않아요.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '$identity의 $platform 프로필 열기';
  }

  @override
  String get profileLinkedAccountsHeading => '연결된 계정';
}
